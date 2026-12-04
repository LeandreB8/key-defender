extends Enemy
class_name BossRootkit

enum State { MOVING, STOPPED }

var state: State = State.MOVING
var stop_points: Array[float] = [0.22, 0.50, 0.78]
var current_stop_idx: int = 0

var words_to_clear: int = 3
var words_cleared: int = 0
var breach_time_limit: float = 7.5
var breach_time_left: float = 0.0

var shield_sprite: Sprite2D = null

func _init() -> void:
	base_speed = 65.0
	speed = 65.0
	base_gold = 180
	damage = 10

func _ready() -> void:
	setup_visuals()
	setup_status_overlay()
	setup_shield_aura()
	update_state_ui()

func can_be_targeted() -> bool:
	return state == State.STOPPED and words_cleared < words_to_clear

func setup_visuals() -> void:
	if not visual_sprite:
		return
	visual_sprite.texture = preload("res://assets/sprites/enemies/boss_rootkit.png")
	visual_sprite.scale = Vector2(0.13, 0.13)
	
	# Pulsation sombre et menaçante
	var tw = create_tween().set_loops()
	tw.tween_property(visual_sprite, "modulate", Color(1.2, 0.7, 1.2), 0.6)
	tw.tween_property(visual_sprite, "modulate", Color(0.9, 0.4, 0.9), 0.6)

func setup_shield_aura() -> void:
	shield_sprite = Sprite2D.new()
	shield_sprite.texture = preload("res://assets/sprites/light_glow.png")
	shield_sprite.scale = Vector2(1.8, 1.8)
	shield_sprite.modulate = Color(0.9, 0.1, 0.4, 0.45)
	shield_sprite.z_index = -1
	add_child(shield_sprite)
	
	var tw = create_tween().set_loops()
	tw.tween_property(shield_sprite, "scale", Vector2(2.1, 2.1), 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(shield_sprite, "scale", Vector2(1.7, 1.7), 0.5).set_trans(Tween.TRANS_SINE)

func _process(delta: float) -> void:
	if state == State.MOVING:
		progress += speed * delta
		if progress_ratio >= 1.0:
			reach_end()
		elif current_stop_idx < stop_points.size() and progress_ratio >= stop_points[current_stop_idx]:
			initiate_stop()
	elif state == State.STOPPED:
		breach_time_left -= delta
		if breach_time_left <= 0.0:
			abort_breach("Temps écoulé !")
		else:
			update_label()

func initiate_stop() -> void:
	state = State.STOPPED
	speed = 0.0
	current_stop_idx += 1
	words_cleared = 0
	breach_time_left = breach_time_limit
	
	if shield_sprite:
		shield_sprite.visible = false
		
	AudioManager.play_sfx("shield_down", 0.05, 2.0)
	set_breach_word()
	update_state_ui()

func set_breach_word() -> void:
	var w = WordBank.get_unique_word(2)
	set_word(w)

func abort_breach(reason: String) -> void:
	AudioManager.play_sfx("shield_up", 0.05, 2.0)
	AudioManager.play_sfx("wrong_letter", 0.0)
	
	# Déverrouille la saisie dans le TypingManager
	if is_inside_tree():
		var tree = get_tree()
		if tree and tree.current_scene:
			var tm = tree.current_scene.find_child("TypingManager", true, false)
			if tm and tm.has_method("cancel_current_target"):
				tm.cancel_current_target()

	if full_word != "":
		WordBank.release_word(full_word)
		full_word = ""

	state = State.MOVING
	speed = base_speed
	words_cleared = 0
	
	if shield_sprite:
		shield_sprite.visible = true
		
	if word_label:
		word_label.text = "[center][color=#ef4444]" + reason + "[/color][/center]"
		
	if is_inside_tree():
		var tw = create_tween()
		tw.tween_interval(0.6)
		tw.tween_callback(func():
			update_state_ui()
		)
	else:
		update_state_ui()

func update_state_ui() -> void:
	if not bg_panel or not word_label:
		return
	if state == State.MOVING:
		word_label.text = "[center][color=#f87171]🛡 Bouclier actif[/color][/center]"
		if is_inside_tree():
			await get_tree().process_frame
		if bg_panel:
			bg_panel.position.x = -bg_panel.size.x * 0.5
	else:
		update_label()

func receive_letter(letter: String) -> bool:
	if state != State.STOPPED:
		return false
		
	if typed_index < full_word.length() and TypingManager.chars_match(full_word[typed_index], letter):
		typed_index += 1
		if typed_index >= full_word.length():
			words_cleared += 1
			if words_cleared >= words_to_clear:
				die_by_typing()
				return true
			else:
				AudioManager.play_sfx("boss_hit", 0.05, 3.0)
				set_breach_word()
				return true
		else:
			update_label()
			return true
	else:
		abort_breach("Erreur !")
		return false

func update_label(_highlight_error: bool = false) -> void:
	if not word_label:
		return
		
	if state == State.MOVING:
		word_label.text = "[center][color=#f87171]🛡 Bouclier actif[/color][/center]"
	else:
		var typed_part = full_word.substr(0, typed_index)
		var remaining_part = full_word.substr(typed_index)
		var timer_col = "#22c55e" if breach_time_left > 2.5 else "#ef4444"
		var header = "[center][color=#38bdf8]%d/%d[/color]  [color=%s]%.1fs[/color]\n" % [
			words_cleared + 1, words_to_clear, timer_col, maxf(0.0, breach_time_left)
		]
		word_label.text = header + "[color=green]" + typed_part + "[/color][color=white]" + remaining_part + "[/color][/center]"

	if bg_panel:
		bg_panel.position.x = -bg_panel.size.x * 0.5

# --- IMMUNITÉ TOTALE AUX TOURS ---

func apply_slow(_factor: float, _duration: float) -> void:
	trigger_immune_flash()

func apply_bounty(_multiplier: float, _duration: float) -> void:
	trigger_immune_flash()

func apply_stun(_duration: float) -> void:
	trigger_immune_flash()

func apply_pushback(_distance: float) -> void:
	trigger_immune_flash()

func trigger_immune_flash() -> void:
	if visual_sprite:
		var tw = create_tween()
		tw.tween_property(visual_sprite, "modulate", Color(2.5, 0.2, 0.4), 0.08)
		tw.tween_property(visual_sprite, "modulate", Color(1.0, 1.0, 1.0), 0.12)

func die_by_typing() -> void:
	AudioManager.play_sfx("boss_defeat", 0.0, 5.0)
	if state == State.STOPPED:
		# Nettoie la cible dans TypingManager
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

