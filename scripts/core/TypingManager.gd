extends Node
class_name TypingManager

@export var enemy_path: Path2D
@export var slots_container: Node2D
@export var hud: CanvasLayer

signal accuracy_changed(new_accuracy: float)

var is_build_mode: bool = false
var current_target: Object = null

var is_locked: bool = false

var total_keystrokes: int = 0
var correct_keystrokes: int = 0
var errors_count: int = 0

func reset_stats() -> void:
	total_keystrokes = 0
	correct_keystrokes = 0
	errors_count = 0
	accuracy_changed.emit(100.0)

func get_accuracy() -> float:
	if total_keystrokes == 0:
		return 100.0
	return clampf((float(correct_keystrokes) / float(total_keystrokes)) * 100.0, 0.0, 100.0)

func _ready() -> void:
	update_visual_modes()

func _process(_delta: float) -> void:
	if is_instance_valid(current_target) and current_target is Node and current_target.is_queued_for_deletion():
		clear_target()
	update_enemies_depth_and_visibility()

func _unhandled_input(event: InputEvent) -> void:
	if is_locked:
		return
		
	if not (event is InputEventKey and event.is_pressed() and not event.is_echo()):
		return

	# Basculer le mode Combat / Construction
	if event.keycode == KEY_TAB:
		if GameManager and GameManager.current_level_name == "benchmark_infinite.exe":
			return
		if slots_container == null or slots_container.get_child_count() == 0:
			return
		toggle_mode()
		get_viewport().set_input_as_handled()
		if is_build_mode:
			AudioManager.play_sfx("construction_switch")
		else:
			AudioManager.play_sfx("combat_switch")
		return

	# Touche Retour arrière pour déverrouiller la cible en cas d'erreur de mot
	if event.keycode == KEY_BACKSPACE:
		cancel_current_target()
		get_viewport().set_input_as_handled()
		return

	var unicode: int = event.unicode
	if unicode == 0:
		return
		
	var input_char: String = char(unicode).to_lower()

	# Ignorer les touches mortes seules (^, ¨, ~, `) pour éviter de casser le rythme ou de compter une erreur
	if input_char in ["^", "¨", "`", "~"]:
		get_viewport().set_input_as_handled()
		return

	if is_instance_valid(current_target):
		var success: bool = current_target.receive_letter(input_char)
		total_keystrokes += 1
		if success:
			correct_keystrokes += 1
			AudioManager.play_sfx("correct_letter", 0.08, 5)
			if current_target is Enemy and current_target.typed_index >= current_target.full_word.length():
				clear_target()
			elif current_target is TowerSlot and current_target.typed_index == 0:
				clear_target()
		else:
			errors_count += 1
			AudioManager.play_sfx("wrong_letter", 0.0)
	else:
		find_new_target(input_char)
		
	accuracy_changed.emit(get_accuracy())

static func strip_accent(c: String) -> String:
	match c:
		"é", "è", "ê", "ë":
			return "e"
		"à", "â", "ä":
			return "a"
		"î", "ï":
			return "i"
		"ô", "ö":
			return "o"
		"ù", "û", "ü":
			return "u"
		"ç":
			return "c"
		_:
			return c

static func chars_match(expected: String, input: String) -> bool:
	if expected == input:
		return true
	return strip_accent(expected) == strip_accent(input)

func cancel_current_target() -> void:
	if is_instance_valid(current_target):
		if current_target.has_method("reset_typing"):
			current_target.reset_typing()
		clear_target()

func clear_target() -> void:
	if is_instance_valid(current_target):
		if current_target is Enemy:
			current_target.is_targeted = false
		if current_target is CanvasItem:
			current_target.scale = Vector2.ONE
			if current_target is TowerSlot:
				current_target.z_index = 40
	current_target = null

func set_new_target(target: Object) -> void:
	clear_target()
	current_target = target
	
	if current_target is Enemy:
		current_target.is_targeted = true
		
	if current_target is CanvasItem:
		current_target.z_index = 105 if current_target is Enemy else 50
		var tw = create_tween()
		tw.tween_property(current_target, "scale", Vector2(1.12, 1.12), 0.1)

var active_paths: Array[Path2D] = []

func register_path(path: Path2D) -> void:
	if path and not active_paths.has(path):
		active_paths.append(path)

func clear_paths() -> void:
	active_paths.clear()

func get_active_paths() -> Array[Path2D]:
	if active_paths.is_empty() and enemy_path:
		return [enemy_path]
	return active_paths

func update_enemies_depth_and_visibility() -> void:
	var paths = get_active_paths()
	if paths.is_empty():
		return
		
	var enemies: Array[Enemy] = []
	for p in paths:
		if is_instance_valid(p):
			for child in p.get_children():
				if child is Enemy and not child.is_queued_for_deletion():
					enemies.append(child)
			
	# Trie les monstres : les plus avancés vers le CPU en premier
	enemies.sort_custom(func(a: Enemy, b: Enemy): return a.progress_ratio > b.progress_ratio)
	
	var non_target_rank: int = 0
	for i in range(enemies.size()):
		var enemy = enemies[i]
		
		# Garde le sprite de l'ennemi toujours à 100% opaque et éclatant
		enemy.modulate.a = 1.0
		
		if enemy == current_target:
			# L'ennemi ciblé et son texte se placent sur le premier plan devant tous les autres ennemis
			enemy.z_index = 105
			if enemy.bg_panel:
				enemy.bg_panel.modulate.a = 1.0
			continue
			
		# Profondeur en escalier pour les ennemis non ciblés (le plus avancé au-dessus des suivants)
		enemy.z_index = max(2, 50 - non_target_rank * 2)
		
		# Gère l'opacité uniquement sur le texte (bg_panel)
		if enemy.bg_panel:
			if is_build_mode:
				# En mode construction, tous les textes des monstres sont atténués
				enemy.bg_panel.modulate.a = 0.35
			else:
				# En mode combat : le 1er est à 100%, ceux derrière s'estompent doucement
				var depth_alpha = clampf(1.0 - (float(non_target_rank) * 0.08), 0.55, 1.0)
				# Si un ennemi est actuellement ciblé par la frappe, on atténue les textes des autres ennemis pour maximiser la lisibilité
				if is_instance_valid(current_target) and current_target is Enemy:
					depth_alpha *= 0.65
				enemy.bg_panel.modulate.a = depth_alpha
		non_target_rank += 1

func toggle_mode() -> void:
	is_build_mode = !is_build_mode
	cancel_current_target()
	update_visual_modes()

func update_visual_modes() -> void:
	if hud and hud.has_method("set_mode"):
		hud.set_mode(is_build_mode)
	if slots_container:
		for slot in slots_container.get_children():
			if slot is TowerSlot:
				slot.set_active_mode(is_build_mode)

func find_new_target(first_letter: String) -> void:
	total_keystrokes += 1
	if is_build_mode:
		if slots_container:
			for slot in slots_container.get_children():
				if slot is TowerSlot and GameManager.gold >= slot.get_active_cost():
					if slot.current_word.length() > 0 and chars_match(slot.current_word[0], first_letter):
						set_new_target(slot)
						slot.receive_letter(first_letter)
						correct_keystrokes += 1
						AudioManager.play_sfx("correct_letter", 0.08, 5)
						if slot.typed_index == 0:
							clear_target()
						return
		# Aucune tour/slot achetable ne commence par cette lettre
		errors_count += 1
		AudioManager.play_sfx("wrong_letter", 0.0)
	else:
		var paths = get_active_paths()
		var enemy_candidates: Array[Enemy] = []
		for p in paths:
			if is_instance_valid(p):
				for child in p.get_children():
					if child is Enemy and child.can_be_targeted() and child.full_word.length() > 0 and chars_match(child.full_word[0], first_letter):
						enemy_candidates.append(child)
					
		if not enemy_candidates.is_empty():
			enemy_candidates.sort_custom(func(a: Enemy, b: Enemy): return a.progress_ratio > b.progress_ratio)
			set_new_target(enemy_candidates[0])
			current_target.receive_letter(first_letter)
			correct_keystrokes += 1
			AudioManager.play_sfx("correct_letter", 0.08, 5)
			if current_target is Enemy and current_target.typed_index >= current_target.full_word.length():
				clear_target()
		else:
			# Aucun ennemi à l'écran ne commence par cette lettre
			errors_count += 1
			AudioManager.play_sfx("wrong_letter", 0.0)

func lock_typing(duration: float) -> void:
	is_locked = true
	cancel_current_target()
	var tw = create_tween()
	tw.tween_interval(duration)
	tw.tween_callback(func():
		is_locked = false
	)
