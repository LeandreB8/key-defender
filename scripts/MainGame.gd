extends Node2D

var cpu: BaseCPU = null
@onready var wave_manager: WaveManager = $WaveManager
@onready var typing_manager: TypingManager = $TypingManager
@onready var hud: CanvasLayer = $HUD
@onready var victory_screen: Control = $VictoryLayer/VictoryScreen

var game_ended: bool = false
var elapsed_time: float = 0.0

const LevelMapScript = preload("res://scripts/core/LevelMap.gd")
var current_map: Node2D = null

func _ready() -> void:
	GameManager.reset_game()
	TowerSlot.global_built_towers_count = 0
	setup_level_map()
	if typing_manager and typing_manager.has_method("reset_stats"):
		typing_manager.reset_stats()
	if typing_manager and hud and hud.has_method("update_accuracy"):
		typing_manager.accuracy_changed.connect(hud.update_accuracy)
	GameManager.game_over.connect(_on_game_over)
	wave_manager.all_waves_cleared.connect(_on_victory)

func setup_level_map() -> void:
	var level_name = GameManager.current_level_name
	var map_scene: PackedScene = null
	
	match level_name:
		"2.1_dual_path.exe":
			map_scene = preload("res://scenes/maps/MapSectorDual.tscn")
		"2.2_tri_path.exe", "3.1_kernel_panic.exe", "3.2_botnet_overload.exe", "3.3_zero_hour.exe":
			map_scene = preload("res://scenes/maps/MapSectorTri.tscn")
		"benchmark_infinite.exe":
			map_scene = preload("res://scenes/maps/MapSectorInfinite.tscn")
		_:
			map_scene = preload("res://scenes/maps/MapSector1.tscn")
			
	# Nettoie les anciens noeuds par défaut s'ils sont présents dans la scène
	if has_node("EnemyPath"):
		$EnemyPath.queue_free()
	if has_node("Slots"):
		$Slots.queue_free()
		
	if map_scene:
		current_map = map_scene.instantiate()
		add_child(current_map)
		# Place la carte sous le HUD
		move_child(current_map, 2)
		
		# Récupère le processeur CPU de la carte
		if current_map.has_method("get_cpu"):
			cpu = current_map.get_cpu()
		if not cpu and current_map.has_node("BaseCPU"):
			cpu = current_map.get_node("BaseCPU") as BaseCPU
			
		# Si la carte a un CPU propre, on supprime l'ancien CPU racine par défaut
		if cpu and has_node("BaseCPU"):
			$BaseCPU.queue_free()
		elif not cpu and has_node("BaseCPU"):
			cpu = $BaseCPU
			
		# Positionne et synchronise le processeur CPU selon la carte
		if cpu and current_map:
			var target_pos = current_map.get_cpu_position() if current_map.has_method("get_cpu_position") else current_map.cpu_position
			if cpu.has_method("set_cpu_position"):
				cpu.set_cpu_position(target_pos)
			else:
				cpu.position = target_pos
				
		# Enregistre les chemins dans WaveManager et TypingManager
		if wave_manager and wave_manager.has_method("clear_paths"):
			wave_manager.clear_paths()
		if typing_manager and typing_manager.has_method("clear_paths"):
			typing_manager.clear_paths()
			
		var paths = current_map.get_paths()
		for path in paths:
			if wave_manager and wave_manager.has_method("register_path"):
				wave_manager.register_path(path)
			if typing_manager and typing_manager.has_method("register_path"):
				typing_manager.register_path(path)
				
		# Transmet les slots à TypingManager
		if typing_manager and current_map.slots_container:
			typing_manager.slots_container = current_map.slots_container
			typing_manager.update_visual_modes()
			
		# Équilibrage de la vitesse et des vagues
		if wave_manager and wave_manager.has_method("setup_level_balance"):
			wave_manager.setup_level_balance(level_name, paths.size())

func _process(delta: float) -> void:
	if not game_ended:
		if wave_manager and wave_manager.current_wave >= 1:
			elapsed_time += delta
			if hud and hud.has_method("update_combat_timer"):
				hud.update_combat_timer(elapsed_time)

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return

	# ÉCHAP : Quitter la game immédiatement sans pause
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx("open_close_file_folder", 0.05)
		
		# Arrête la musique de combat / attente et les timers sonores
		AudioManager.stop_music()
		AudioManager.stop_timer_loop()
		if AudioManager.timer_loop_player:
			AudioManager.timer_loop_player.stop()
			
		if wave_manager:
			wave_manager.set_process(false)
			if wave_manager.spawn_timer:
				wave_manager.spawn_timer.stop()
			if wave_manager.wave_timer:
				wave_manager.wave_timer.stop()
			
		get_tree().change_scene_to_file("res://scenes/Desktop.tscn")
		return

	# ENTRÉE : Revenir au menu après une victoire
	if game_ended and victory_screen.visible and (event.is_action_pressed("ui_accept") or (event is InputEventKey and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER))):
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx("open_close_file_folder", 0.05)
		if wave_manager:
			wave_manager.set_process(false)
			if wave_manager.spawn_timer:
				wave_manager.spawn_timer.stop()
			if wave_manager.wave_timer:
				wave_manager.wave_timer.stop()
		get_tree().change_scene_to_file("res://scenes/Desktop.tscn")
		return

	# RACCOURCIS DE TEST RAPIDE (Mode Admin uniquement) :
	# F1 : Passer immédiatement à la vague suivante
	# F2 : Sauter directement au Boss 1 (Vague 5)
	# F3 : Sauter directement au Boss 2 (Vague 10)
	if not game_ended and GameManager.is_admin_mode and event is InputEventKey:
		if event.keycode == KEY_F1:
			get_viewport().set_input_as_handled()
			_skip_to_next_wave()
			return
		elif event.keycode == KEY_F2:
			get_viewport().set_input_as_handled()
			_jump_to_wave(5)
			return
		elif event.keycode == KEY_F3:
			get_viewport().set_input_as_handled()
			_jump_to_wave(10)
			return

func _skip_to_next_wave() -> void:
	if not wave_manager:
		return
	_clear_all_active_enemies()
	wave_manager.enemies_to_spawn = 0
	wave_manager.spawn_timer.stop()
	wave_manager.is_spawning = false
	wave_manager.wave_timer.stop()
	wave_manager.start_next_wave()

func _jump_to_wave(target_wave: int) -> void:
	if not wave_manager:
		return
	_clear_all_active_enemies()
	wave_manager.enemies_to_spawn = 0
	wave_manager.spawn_timer.stop()
	wave_manager.is_spawning = false
	wave_manager.wave_timer.stop()
	wave_manager.current_wave = target_wave - 1
	wave_manager.start_next_wave()

func _clear_all_active_enemies() -> void:
	if typing_manager:
		typing_manager.cancel_current_target()
	var paths = current_map.get_paths() if current_map else ([get_node("EnemyPath")] if has_node("EnemyPath") else [])
	for p in paths:
		if is_instance_valid(p):
			for c in p.get_children():
				if c is Enemy:
					WordBank.release_word(c.full_word)
					c.queue_free()
	wave_manager.active_enemies = 0

func _on_game_over() -> void:
	if game_ended:
		return
	game_ended = true
	
	# 1. Coupe la saisie et les générateurs de vagues
	typing_manager.set_process_unhandled_input(false)
	wave_manager.spawn_timer.stop()
	wave_manager.wave_timer.stop()
	
	# 2. Coupe immédiatement le décompte sonore et la musique
	AudioManager.stop_timer_loop()
	if AudioManager.timer_loop_player:
		AudioManager.timer_loop_player.stop()

	# 3. Fige tous les ennemis existants sur tous les chemins
	var paths = current_map.get_paths() if current_map else ([get_node("EnemyPath")] if has_node("EnemyPath") else [])
	for p in paths:
		if is_instance_valid(p):
			for child in p.get_children():
				child.set_process(false)
				child.set_physics_process(false)

	# 4. Mode Benchmark : calcul du score et écran de bilan interactif
	if GameManager.current_level_name == "benchmark_infinite.exe":
		var waves_survived = max(0, wave_manager.current_wave - 1)
		var credits = ProfileManager.submit_benchmark_run(waves_survived, elapsed_time)
		AudioManager.play_sfx("wave_victory", 0.0, 8.0)
		if victory_screen and victory_screen.has_method("display_benchmark"):
			victory_screen.display_benchmark(waves_survived, elapsed_time, credits)
			return

	# 5. Le processeur s'embrase (Mode Standard)
	cpu.trigger_burn_effect()

	# 5. Propagation sur toute la carte mère
	await get_tree().create_timer(1.0).timeout
	var viewport_size = get_viewport_rect().size
	var motherboard_fire = cpu.create_fire_emitter(viewport_size * 0.5, viewport_size, 800, 2.0)
	add_child(motherboard_fire)

	# 6. Fondu au noir
	var canvas_modulate = get_node_or_null("CanvasLayer/CanvasModulate") if has_node("CanvasLayer/CanvasModulate") else get_node_or_null("CanvasModulate")
	if canvas_modulate:
		var blackout = create_tween()
		blackout.tween_property(canvas_modulate, "color", Color(0.02, 0.02, 0.02), 2.5)

	await get_tree().create_timer(3.5).timeout
	get_viewport().set_input_as_handled()
	get_tree().change_scene_to_file("res://scenes/Desktop.tscn")

func _on_victory() -> void:
	if game_ended:
		return
	game_ended = true

	typing_manager.set_process_unhandled_input(false)
	AudioManager.stop_timer_loop()
	if AudioManager.timer_loop_player:
		AudioManager.timer_loop_player.stop()
		
	AudioManager.play_sfx("wave_victory", 0.0, 10.0)

	# --- ENREGISTREMENT DES ÉTOILES / PROFIL ---
	var level_name: String = "1.1_virus.exe"
	if "current_level_name" in GameManager and GameManager.current_level_name != "":
		level_name = GameManager.current_level_name

	# Calcul des stats
	var accuracy: float = 100.0
	if typing_manager and typing_manager.has_method("get_accuracy"):
		accuracy = typing_manager.get_accuracy()
	elif typing_manager and "total_keystrokes" in typing_manager and typing_manager.total_keystrokes > 0:
		accuracy = (float(typing_manager.correct_keystrokes) / float(typing_manager.total_keystrokes)) * 100.0

	var max_hp_val: int = cpu.max_hp if (cpu and "max_hp" in cpu and cpu.max_hp > 0) else BaseCPU.MAX_HP
	var current_hp_val: int = GameManager.base_hp
	var hp_pct: int = 100
	if max_hp_val > 0:
		hp_pct = int(clampf((float(current_hp_val) / float(max_hp_val)) * 100.0, 0.0, 100.0))

	# Sauvegarde sur le disque via ProfileManager
	var stars_earned = ProfileManager.submit_run(level_name, true, elapsed_time, accuracy, hp_pct)
	var lvl_data = ProfileManager.get_level_data(level_name)
	var run_score = lvl_data.get("best_score", 0)

	if victory_screen.has_method("display"):
		victory_screen.display(elapsed_time, accuracy, hp_pct, run_score, stars_earned, ProfileManager.last_earned_credits)
	else:
		victory_screen.visible = true
