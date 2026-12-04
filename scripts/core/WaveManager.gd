extends Node
class_name WaveManager

signal wave_completed(wave_number: int)
signal all_waves_cleared
signal wave_started(wave_number: int)

@export var enemy_scene: PackedScene
@export var enemy_path: Path2D
@export var hud: CanvasLayer

@export var spawn_interval: float = 1.5
@export var time_between_waves: float = 6.0

@export var typing_manager: TypingManager

const MAX_WAVES: int = 10

const BossRootkitScene = preload("res://scenes/enemies/BossRootkit.tscn")
const BossDDOSScene = preload("res://scenes/enemies/BossDDOS.tscn")

var current_wave: int = 0
var enemies_to_spawn: int = 0
var active_enemies: int = 0
var is_spawning: bool = false
var is_waiting_for_wave: bool = false
var is_infinite_mode: bool = false
var boss_spawned_this_wave: bool = false

enum InfiniteStyle {
	SWARM,       # Essaim Viral
	HEAVY,       # Infiltration Blindée
	DISRUPTOR,   # Chiffrement Ransomware
	SPRINT,      # Overclocking Extrême
	AMBUSH,      # Embuscade Multi-Pistes
	CHAOS        # Anomalie Système
}

var current_infinite_style: int = InfiniteStyle.CHAOS
var last_infinite_style: int = -1
var infinite_archetype_title: String = ""

static func get_infinite_style_name(style: int) -> String:
	match style:
		InfiniteStyle.SWARM:
			return "Essaim Viral"
		InfiniteStyle.HEAVY:
			return "Infiltration Blindée"
		InfiniteStyle.DISRUPTOR:
			return "Chiffrement Ransomware"
		InfiniteStyle.SPRINT:
			return "Overclocking Extrême"
		InfiniteStyle.AMBUSH:
			return "Embuscade Multi-Pistes"
		InfiniteStyle.CHAOS:
			return "Anomalie Système"
		_:
			return "Survie"

var active_paths: Array[Path2D] = []
var infinite_current_wave_paths: Array[Path2D] = []
var speed_multiplier: float = 1.0
var path_round_index: int = 0

@onready var spawn_timer: Timer = Timer.new()
@onready var wave_timer: Timer = Timer.new()

func _ready() -> void:
	add_child(spawn_timer)
	add_child(wave_timer)
	
	spawn_timer.timeout.connect(_on_spawn_timer_timeout)
	wave_timer.one_shot = true
	wave_timer.timeout.connect(start_next_wave)
	
	start_wave_countdown(4.0)

func is_wave_active() -> bool:
	return current_wave > 0 and not is_waiting_for_wave

func _process(_delta: float) -> void:
	if is_waiting_for_wave and hud and hud.has_method("update_break_timer"):
		hud.update_break_timer(wave_timer.time_left, true)
	elif not is_waiting_for_wave and not is_spawning and enemies_to_spawn <= 0 and current_wave > 0:
		if active_enemies <= 0 or get_live_enemies_count() <= 0:
			check_wave_completion()

func _unhandled_input(event: InputEvent) -> void:
	# Appui sur Entrée pour forcer le lancement si on attend la vague
	if is_waiting_for_wave and event is InputEventKey and event.is_pressed() and not event.is_echo():
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			get_viewport().set_input_as_handled()
			wave_timer.stop()
			start_next_wave()

func start_wave_countdown(duration: float) -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	if wave_timer == null or not wave_timer.is_inside_tree():
		return
	is_waiting_for_wave = true
	wave_timer.start(duration)
	AudioManager.play_music("waittime", -10)
	AudioManager.start_timer_loop()

func is_boss_wave() -> bool:
	var level_name = "1.1_virus.exe"
	if GameManager and GameManager.current_level_name != "":
		level_name = GameManager.current_level_name

	match level_name:
		"3.1_kernel_panic.exe":
			return current_wave == 10
		"3.2_botnet_overload.exe":
			return current_wave == 10
		"3.3_zero_hour.exe":
			return current_wave == 5 or current_wave == 10
		"benchmark_infinite.exe":
			return current_wave > 0 and (current_wave % 5 == 0)
		_:
			return false

func get_boss_type_for_current_wave() -> String:
	var level_name = "1.1_virus.exe"
	if GameManager and GameManager.current_level_name != "":
		level_name = GameManager.current_level_name

	match level_name:
		"3.1_kernel_panic.exe":
			return "rootkit"
		"3.2_botnet_overload.exe":
			return "ddos"
		"3.3_zero_hour.exe":
			return "rootkit" if current_wave == 5 else "ddos"
		"benchmark_infinite.exe":
			return "rootkit" if (floori(float(current_wave) / 5.0) % 2 == 1) else "ddos"
		_:
			return ""

func start_next_wave() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	if spawn_timer == null or not spawn_timer.is_inside_tree():
		return
	AudioManager.play_music("combat", -10)
	AudioManager.play_sfx("new_wave", 0.05, -5)
	AudioManager.stop_timer_loop()
	is_waiting_for_wave = false
	current_wave += 1
	boss_spawned_this_wave = false

	var level_name = "1.1_virus.exe"
	if GameManager and GameManager.current_level_name != "":
		level_name = GameManager.current_level_name
	
	if is_infinite_mode:
		var all_p = get_active_paths()
		infinite_current_wave_paths.clear()
		
		if is_boss_wave():
			var escort_count = max(2, 1 + int(current_wave * 0.25))
			enemies_to_spawn = 1 + escort_count
			infinite_current_wave_paths = all_p.duplicate() if not all_p.is_empty() else []
		else:
			# Sélection aléatoire du style de vague (varié à chaque relance et vague suivante)
			var available_styles: Array = [
				InfiniteStyle.SWARM,
				InfiniteStyle.HEAVY,
				InfiniteStyle.DISRUPTOR,
				InfiniteStyle.SPRINT,
				InfiniteStyle.AMBUSH,
				InfiniteStyle.CHAOS
			]
			# Pour les vagues d'introduction (1 à 3), styles d'échauffement
			if current_wave <= 3:
				available_styles = [InfiniteStyle.SWARM, InfiniteStyle.CHAOS, InfiniteStyle.SPRINT]
			
			if last_infinite_style in available_styles and available_styles.size() > 1:
				available_styles.erase(last_infinite_style)
				
			current_infinite_style = available_styles.pick_random()
			last_infinite_style = current_infinite_style
			infinite_archetype_title = get_infinite_style_name(current_infinite_style)
			
			# Nombre d'ennemis selon la progression (départ doux pour assurer la survie > 5 min)
			var base_count = 4 + int(current_wave * 0.95)
			match current_infinite_style:
				InfiniteStyle.SWARM:
					enemies_to_spawn = int(base_count * 1.25)
				InfiniteStyle.HEAVY:
					enemies_to_spawn = max(3, int(base_count * 0.70))
				InfiniteStyle.AMBUSH:
					enemies_to_spawn = int(base_count * 1.05)
				InfiniteStyle.SPRINT:
					enemies_to_spawn = int(base_count * 0.90)
				InfiniteStyle.DISRUPTOR:
					enemies_to_spawn = int(base_count * 0.85)
				InfiniteStyle.CHAOS:
					enemies_to_spawn = base_count
					
			# Sélection des pistes selon le style et la vague
			if not all_p.is_empty():
				if current_infinite_style == InfiniteStyle.AMBUSH or current_wave >= 9:
					infinite_current_wave_paths = all_p.duplicate()
				elif current_wave <= 2:
					infinite_current_wave_paths = [all_p[randi() % all_p.size()]]
				elif current_wave <= 5:
					var p1 = all_p[randi() % all_p.size()]
					var rem = all_p.filter(func(p): return p != p1)
					var p2 = rem[randi() % rem.size()] if not rem.is_empty() else p1
					infinite_current_wave_paths = [p1, p2]
				else:
					var shuffled = all_p.duplicate()
					shuffled.shuffle()
					infinite_current_wave_paths = shuffled.slice(0, min(3, shuffled.size()))
	elif is_boss_wave():
		# Vague de Boss scénarisée (Monde 3)
		var escort_count = 6
		match level_name:
			"3.1_kernel_panic.exe":
				escort_count = 6
			"3.2_botnet_overload.exe":
				escort_count = 7
			"3.3_zero_hour.exe":
				escort_count = 5 if current_wave == 5 else 8
			_:
				escort_count = 5
		enemies_to_spawn = 1 + escort_count
	else:
		var all_p = get_active_paths()
		if all_p.size() >= 3:
			enemies_to_spawn = 7 + int(current_wave * 1.2) # 8 à 19 ennemis
		elif all_p.size() == 2:
			enemies_to_spawn = 6 + int(current_wave * 1.1) # 7 à 17 ennemis
		else:
			enemies_to_spawn = 5 + current_wave # 6 à 15 ennemis
		
	active_enemies = 0
	is_spawning = true
	
	if hud:
		if hud.has_method("update_break_timer"):
			hud.update_break_timer(0.0, false)
		if hud.has_method("set_wave"):
			hud.set_wave(current_wave)
			
	wave_started.emit(current_wave)
	
	var dynamic_interval: float
	if is_infinite_mode:
		var base_interval = maxf(0.75, 1.55 - (current_wave * 0.022))
		if is_boss_wave():
			dynamic_interval = maxf(0.90, base_interval * 1.15)
		else:
			match current_infinite_style:
				InfiniteStyle.SWARM:
					dynamic_interval = maxf(0.55, base_interval * 0.75)
				InfiniteStyle.HEAVY:
					dynamic_interval = base_interval * 1.35
				InfiniteStyle.AMBUSH:
					dynamic_interval = maxf(0.65, base_interval * 0.85)
				InfiniteStyle.SPRINT:
					dynamic_interval = maxf(0.65, base_interval * 0.90)
				_:
					dynamic_interval = base_interval
	else:
		dynamic_interval = maxf(0.85, spawn_interval - (current_wave * 0.045))
		
	spawn_timer.start(dynamic_interval)

func _on_spawn_timer_timeout() -> void:
	if enemies_to_spawn > 0:
		spawn_enemy()
		enemies_to_spawn -= 1
		if enemies_to_spawn <= 0:
			spawn_timer.stop()
			is_spawning = false
			call_deferred("check_wave_completion")
	else:
		spawn_timer.stop()
		is_spawning = false
		call_deferred("check_wave_completion")

func register_path(path: Path2D) -> void:
	if path and not active_paths.has(path):
		active_paths.append(path)

func clear_paths() -> void:
	active_paths.clear()
	infinite_current_wave_paths.clear()

func get_active_paths() -> Array[Path2D]:
	if active_paths.is_empty() and enemy_path:
		return [enemy_path]
	return active_paths

func get_enemy_type_for_level() -> Enemy.MalwareType:
	if is_boss_wave():
		var boss_type = get_boss_type_for_current_wave()
		if boss_type == "rootkit":
			# Escorte du Rootkit : Chevaux de Troie solides et Virus rapides
			return Enemy.MalwareType.TROJAN if randf() < 0.60 else Enemy.MalwareType.VIRUS
		else:
			# Escorte du Titan DDOS : Ransomwares perturbateurs et Chevaux de Troie
			return Enemy.MalwareType.RANSOMWARE if randf() < 0.50 else Enemy.MalwareType.TROJAN

	var level_name = "1.1_virus.exe"
	if GameManager and GameManager.current_level_name != "":
		level_name = GameManager.current_level_name

	if is_infinite_mode:
		match current_infinite_style:
			InfiniteStyle.SWARM:
				return Enemy.MalwareType.VIRUS if randf() < 0.80 else Enemy.MalwareType.TROJAN
			InfiniteStyle.HEAVY:
				return Enemy.MalwareType.TROJAN if randf() < 0.75 else Enemy.MalwareType.RANSOMWARE
			InfiniteStyle.DISRUPTOR:
				return Enemy.MalwareType.RANSOMWARE if randf() < 0.70 else Enemy.MalwareType.VIRUS
			InfiniteStyle.SPRINT:
				var r = randf()
				if r < 0.60: return Enemy.MalwareType.VIRUS
				elif r < 0.85: return Enemy.MalwareType.TROJAN
				else: return Enemy.MalwareType.RANSOMWARE
			_: # AMBUSH & CHAOS
				var r = randf()
				if r < 0.38: return Enemy.MalwareType.VIRUS
				elif r < 0.72: return Enemy.MalwareType.TROJAN
				else: return Enemy.MalwareType.RANSOMWARE

	match level_name:
		"1.1_virus.exe":
			return Enemy.MalwareType.VIRUS
		"1.2_trojan.exe":
			return Enemy.MalwareType.TROJAN
		"1.3_ransom.exe":
			return Enemy.MalwareType.RANSOMWARE
		_:
			# Mixte pour 1.4_total, 2.1, 2.2, 3.1, 3.2, 3.3
			var roll = randf()
			if current_wave <= 2:
				if roll < 0.50: return Enemy.MalwareType.VIRUS
				elif roll < 0.75: return Enemy.MalwareType.TROJAN
				else: return Enemy.MalwareType.RANSOMWARE
			elif current_wave <= 6:
				if roll < 0.45: return Enemy.MalwareType.VIRUS
				elif roll < 0.75: return Enemy.MalwareType.TROJAN
				else: return Enemy.MalwareType.RANSOMWARE
			else:
				if roll < 0.35: return Enemy.MalwareType.VIRUS
				elif roll < 0.70: return Enemy.MalwareType.TROJAN
				else: return Enemy.MalwareType.RANSOMWARE

func setup_level_balance(level_name: String, path_count: int) -> void:
	if level_name == "benchmark_infinite.exe":
		is_infinite_mode = true
		time_between_waves = 5.0 # Seulement 5 secondes de pause entre les vagues en infini
		speed_multiplier = 0.85 # Vitesse allégée pour permettre de dépasser facilement 5 minutes
		spawn_interval = 1.6
		return

	is_infinite_mode = false
	time_between_waves = 6.0
	match path_count:
		1:
			speed_multiplier = 1.0
			spawn_interval = 1.4
		2:
			speed_multiplier = 0.88
			spawn_interval = 1.5
		3:
			speed_multiplier = 0.82
			spawn_interval = 1.6
		_:
			speed_multiplier = 1.0
			spawn_interval = 1.4

func spawn_enemy() -> void:
	var paths = infinite_current_wave_paths if (is_infinite_mode and not infinite_current_wave_paths.is_empty()) else get_active_paths()
	if paths.is_empty():
		return

	var chosen_path: Path2D = paths[path_round_index % paths.size()]
	path_round_index += 1

	# Si c'est une vague de Boss et que le Boss n'a pas encore spawn
	if is_boss_wave() and not boss_spawned_this_wave:
		boss_spawned_this_wave = true
		var boss_type = get_boss_type_for_current_wave()
		var boss_scene = BossRootkitScene if boss_type == "rootkit" else BossDDOSScene
		var boss = boss_scene.instantiate() as Enemy
		
		chosen_path.add_child(boss)
		active_enemies += 1
		
		AudioManager.play_sfx("boss_spawn", 0.0, 3.0)
		
		if typing_manager:
			boss.set_active_mode(!typing_manager.is_build_mode)
			
		boss.tree_exited.connect(_on_enemy_removed)
		return

	if not enemy_scene:
		return

	var enemy = enemy_scene.instantiate() as Enemy
	enemy.malware_type = get_enemy_type_for_level()

	# --- VITESSES DE BASE ---
	match enemy.malware_type:
		Enemy.MalwareType.VIRUS:
			enemy.base_speed = 120.0
		Enemy.MalwareType.TROJAN:
			enemy.base_speed = 75.0
		Enemy.MalwareType.RANSOMWARE:
			enemy.base_speed = 95.0

	# Choix de la piste (roulement équitable)
	chosen_path.add_child(enemy)
	active_enemies += 1

	# --- COMPLEXITÉ DES MOTS PROGRESSIVE ---
	var word_level = 1
	var lvl_name = GameManager.current_level_name if GameManager else ""
	var is_hard_level = (lvl_name.begins_with("3.") or paths.size() >= 3 or is_infinite_mode)
	
	if is_infinite_mode:
		var r = randf()
		if current_wave <= 3:
			word_level = 1
		elif current_wave <= 6:
			word_level = 2 if r < 0.35 else 1
		elif current_wave <= 10:
			word_level = 3 if r < 0.15 else (2 if r < 0.65 else 1)
		elif current_wave <= 16:
			word_level = 3 if r < 0.35 else (2 if r < 0.80 else 1)
		elif current_wave <= 24:
			word_level = 4 if r < 0.15 else (3 if r < 0.60 else 2)
		else: # 25+
			word_level = 4 if r < 0.30 else (3 if r < 0.80 else 2)

		# Ajustement du niveau de mot selon le style de vague
		if current_infinite_style == InfiniteStyle.HEAVY:
			word_level = min(4, word_level + 1)
		elif current_infinite_style == InfiniteStyle.SWARM:
			word_level = max(1, word_level - 1)
	elif is_hard_level:
		if current_wave >= 8:
			var r = randf()
			word_level = 3 if r < 0.35 else (2 if r < 0.75 else 1)
		elif current_wave >= 5:
			var r = randf()
			word_level = 3 if r < 0.20 else (2 if r < 0.60 else 1)
		elif current_wave >= 3:
			word_level = 2 if randf() < 0.40 else 1
		else:
			word_level = 1
	elif paths.size() == 2:
		if current_wave >= 7:
			var r = randf()
			word_level = 3 if r < 0.25 else (2 if r < 0.70 else 1)
		elif current_wave >= 4:
			word_level = 2 if randf() < 0.50 else 1
		else:
			word_level = 1
	else:
		# Piste unique (Monde 1)
		if current_wave >= 8:
			var r = randf()
			word_level = 4 if (r < 0.20 and lvl_name == "1.4_total.exe") else (3 if r < 0.50 else 2)
		elif current_wave >= 5:
			word_level = 3 if randf() < 0.35 else 2
		elif current_wave >= 3:
			word_level = 2 if randf() < 0.55 else 1
		else:
			word_level = 2 if randf() < 0.25 else 1

	enemy.set_word(WordBank.get_unique_word(word_level))
	
	# Vitesse adaptée
	if is_infinite_mode:
		var wave_accel = minf(current_wave * 1.5, 55.0)
		if current_infinite_style == InfiniteStyle.SPRINT:
			wave_accel += 18.0
		elif current_infinite_style == InfiniteStyle.SWARM:
			wave_accel += 6.0
		elif current_infinite_style == InfiniteStyle.HEAVY:
			wave_accel -= 18.0
		enemy.speed = (enemy.base_speed * speed_multiplier) + wave_accel
	else:
		var wave_accel = current_wave * 2.5 if paths.size() > 1 else current_wave * 3.5
		enemy.speed = (enemy.base_speed * speed_multiplier) + wave_accel

	if typing_manager:
		enemy.set_active_mode(!typing_manager.is_build_mode)

	enemy.tree_exited.connect(_on_enemy_removed)

func get_live_enemies_count() -> int:
	var count = 0
	for p in get_active_paths():
		if is_instance_valid(p):
			for child in p.get_children():
				if child is Enemy and not child.is_queued_for_deletion():
					count += 1
	return count

func check_wave_completion() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	if is_waiting_for_wave or current_wave == 0:
		return
	if enemies_to_spawn <= 0 and (active_enemies <= 0 or get_live_enemies_count() <= 0):
		spawn_timer.stop()
		is_spawning = false
		is_waiting_for_wave = true
		active_enemies = 0
		AudioManager.play_sfx("wave_victory", 0.05, 10)
		wave_completed.emit(current_wave)
		if current_wave >= MAX_WAVES and not is_infinite_mode:
			all_waves_cleared.emit()
		else:
			start_wave_countdown(time_between_waves)

func _on_enemy_removed() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	active_enemies = max(0, active_enemies - 1)
	call_deferred("check_wave_completion")
