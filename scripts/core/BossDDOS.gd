extends Enemy
class_name BossDDOS

@export var total_words: int = 5
var words_cleared: int = 0

var spawn_timer: Timer
var spawn_interval: float = 3.6
var minion_scene: PackedScene = preload("res://scenes/enemies/MinionDDOS.tscn")

func _init() -> void:
	base_speed = 28.0
	speed = 28.0
	base_gold = 160
	damage = 8

func _ready() -> void:
	setup_visuals()
	setup_status_overlay()
	
	spawn_timer = Timer.new()
	spawn_timer.wait_time = spawn_interval
	spawn_timer.timeout.connect(_on_spawn_minion)
	add_child(spawn_timer)
	spawn_timer.start()

	var first_word = WordBank.get_unique_word(2)
	set_word(first_word)

func setup_visuals() -> void:
	if not visual_sprite:
		return
	visual_sprite.texture = preload("res://assets/sprites/enemies/boss_ddos.png")
	visual_sprite.scale = Vector2(0.14, 0.14)
	
	# Pulsation de puissance technologique
	var tw = create_tween().set_loops()
	tw.tween_property(visual_sprite, "modulate", Color(0.8, 1.2, 1.5), 0.8)
	tw.tween_property(visual_sprite, "modulate", Color(0.5, 0.8, 1.1), 0.8)

func _on_spawn_minion() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
		
	var path = get_parent() as Path2D
	if not path or not minion_scene:
		return

	var minion = minion_scene.instantiate() as Enemy
	path.add_child(minion)
	minion.progress = max(0.0, progress - 35.0)
	
	# Synchronise avec WaveManager pour le suivi des ennemis de la vague
	var tree = get_tree()
	if tree and tree.current_scene:
		var wm = tree.current_scene.find_child("WaveManager", true, false) as WaveManager
		if wm:
			wm.active_enemies += 1
			minion.tree_exited.connect(wm._on_enemy_removed)
			
	# Effet sonore d'expulsion de paquet
	AudioManager.play_sfx("packet_spawn", 0.1, 0.0)
	
	# Flash visuel sur le boss lors du spawn
	if visual_sprite:
		var tw = create_tween()
		tw.tween_property(visual_sprite, "scale", Vector2(0.155, 0.155), 0.08)
		tw.tween_property(visual_sprite, "scale", Vector2(0.14, 0.14), 0.12)

func receive_letter(letter: String) -> bool:
	if typed_index < full_word.length() and TypingManager.chars_match(full_word[typed_index], letter):
		typed_index += 1
		if typed_index >= full_word.length():
			words_cleared += 1
			if words_cleared >= total_words:
				die_by_typing()
				return true
			else:
				AudioManager.play_sfx("boss_hit", 0.05, 3.0)
				trigger_phase_hit_fx()
				var next_word = WordBank.get_unique_word(2 if words_cleared < 3 else 3)
				set_word(next_word)
				# Relâche la cible pour que le joueur puisse intercepter un minion si urgent
				var tree = get_tree()
				if tree and tree.current_scene:
					var tm = tree.current_scene.find_child("TypingManager", true, false)
					if tm and tm.has_method("clear_target"):
						tm.clear_target()
				return true
		else:
			update_label()
			return true
	else:
		trigger_error_flash()
		return false

func trigger_phase_hit_fx() -> void:
	if visual_sprite:
		var tw = create_tween()
		tw.tween_property(visual_sprite, "modulate", Color(2.5, 1.5, 0.5), 0.08)
		tw.tween_property(visual_sprite, "modulate", Color(0.8, 1.2, 1.5), 0.15)

func die_by_typing() -> void:
	AudioManager.play_sfx("boss_defeat", 0.0, 5.0)
	var tree = get_tree()
	if tree and tree.current_scene:
		var tm = tree.current_scene.find_child("TypingManager", true, false)
		if tm and tm.has_method("clear_target"):
			tm.clear_target()
	super.die_by_typing()

func reach_end() -> void:
	WordBank.release_word(full_word)
	GameManager.take_damage(GameManager.base_hp) # Fin directe : destruction instantanée du CPU !
	AudioManager.play_sfx("boss_hit", 0.0, 6.0)
	queue_free()

func update_label(highlight_error: bool = false) -> void:
	if not word_label:
		return
		
	var typed_part = full_word.substr(0, typed_index)
	var header = "[center][color=#38bdf8]Boss [%d/%d][/color]\n" % [words_cleared + 1, total_words]
	
	if highlight_error and typed_index < full_word.length():
		var error_letter = full_word[typed_index]
		var remaining_part = full_word.substr(typed_index + 1)
		word_label.text = header + "[color=green]" + typed_part + "[/color][color=red]" + error_letter + "[/color][color=white]" + remaining_part + "[/color][/center]"
	else:
		var remaining_part = full_word.substr(typed_index)
		word_label.text = header + "[color=green]" + typed_part + "[/color][color=white]" + remaining_part + "[/color][/center]"

	if bg_panel:
		bg_panel.position.x = -bg_panel.size.x * 0.5

# --- RÉSISTANCE AUX TOURS (CHÂSSIS LOURD) ---

func apply_slow(factor: float, duration: float) -> void:
	super.apply_slow(max(0.65, factor), duration * 0.5)

func apply_stun(duration: float) -> void:
	super.apply_stun(min(0.35, duration * 0.4))

func apply_pushback(distance: float) -> void:
	super.apply_pushback(distance * 0.15)
