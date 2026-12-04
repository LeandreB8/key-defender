extends PathFollow2D
class_name Enemy

signal died(enemy: Enemy)

@export var base_speed: float = 90.0
@export var base_gold: int = 10
@export var damage: int = 1

@onready var word_label: RichTextLabel = $PanelContainer/WordLabel
@onready var bg_panel: PanelContainer = $PanelContainer
@onready var visual_sprite: Sprite2D = $VisualSprite

var status_overlay: Sprite2D

var speed: float
var gold_multiplier: float = 1.0
var full_word: String = ""
var typed_index: int = 0
var error_tween: Tween
var is_stunned: bool = false
var is_targeted: bool = false

enum MalwareType { VIRUS, TROJAN, RANSOMWARE }

@export var malware_type: MalwareType = MalwareType.VIRUS

const TEXTURES = {
	MalwareType.VIRUS: preload("res://assets/sprites/enemies/virus.png"),
	MalwareType.TROJAN: preload("res://assets/sprites/enemies/cheval_de_troie.png"),
	MalwareType.RANSOMWARE: preload("res://assets/sprites/enemies/ransomware.png")
}

func _ready() -> void:
	speed = base_speed
	setup_visuals()
	setup_status_overlay()
	if bg_panel:
		bg_panel.z_as_relative = true
		bg_panel.z_index = 2

func _process(delta: float) -> void:
	if not is_stunned:
		progress += speed * delta
		if progress_ratio >= 1.0:
			reach_end()

func set_word(new_word: String) -> void:
	if full_word != "":
		WordBank.release_word(full_word)
	full_word = new_word.to_lower()
	typed_index = 0
	update_label()
	
	if is_inside_tree():
		await get_tree().process_frame
	if bg_panel:
		# Recentre la boîte au-dessus du sprite en fonction de sa nouvelle largeur
		bg_panel.position.x = -bg_panel.size.x * 0.5

func apply_label_offset(index: int) -> void:
	if not bg_panel:
		return
	var heights = [-45.0, -75.0, -105.0]
	bg_panel.position.y = heights[index % heights.size()]
	bg_panel.position.x = -bg_panel.size.x * 0.5

func can_be_targeted() -> bool:
	return true

func receive_letter(letter: String) -> bool:
	if typed_index < full_word.length() and TypingManager.chars_match(full_word[typed_index], letter):
		typed_index += 1
		update_label()
		if typed_index >= full_word.length():
			die_by_typing()
		return true
	else:
		trigger_error_flash()
		return false

func reset_typing() -> void:
	typed_index = 0
	update_label()

func update_label(highlight_error: bool = false) -> void:
	if not word_label:
		return
	var typed_part = full_word.substr(0, typed_index)
	if highlight_error and typed_index < full_word.length():
		var error_letter = full_word[typed_index]
		var remaining_part = full_word.substr(typed_index + 1)
		word_label.text = "[center][color=green]" + typed_part + "[/color][color=red]" + error_letter + "[/color][color=white]" + remaining_part + "[/color][/center]"
	else:
		var remaining_part = full_word.substr(typed_index)
		word_label.text = "[center][color=green]" + typed_part + "[/color][color=white]" + remaining_part + "[/color][/center]"

func trigger_error_flash() -> void:
	if error_tween and error_tween.is_valid():
		error_tween.kill()
	update_label(true)
	error_tween = create_tween()
	error_tween.tween_interval(0.2)
	error_tween.tween_callback(func(): update_label(false))

func set_active_mode(is_combat_active: bool) -> void:
	if bg_panel:
		bg_panel.modulate.a = 1.0 if is_combat_active else 0.35

# --- EFFETS DE TOURS ---

func apply_slow(factor: float, duration: float) -> void:
	speed = base_speed * factor
	show_status_dots(Color("#38bdf8"), duration) # Bleu ciel néon
	
	if visual_sprite:
		var t = create_tween().set_loops(int(duration * 10))
		t.tween_property(visual_sprite, "position:x", 2.0, 0.05)
		t.tween_property(visual_sprite, "position:x", -2.0, 0.05)

	var t_end = create_tween()
	t_end.tween_interval(duration)
	t_end.tween_callback(func():
		speed = base_speed
		if visual_sprite:
			visual_sprite.position.x = 0.0
	)

func apply_bounty(multiplier: float, duration: float) -> void:
	gold_multiplier = multiplier
	show_status_dots(Color("#facc15"), duration) # Or brillant

	var t = create_tween()
	t.tween_interval(duration)
	t.tween_callback(func():
		gold_multiplier = 1.0
	)

func apply_stun(duration: float) -> void:
	is_stunned = true
	show_status_dots(Color("#a855f7"), duration) # Violet électrique
	
	if visual_sprite:
		var tw = create_tween().set_loops(int(duration * 10))
		tw.tween_property(visual_sprite, "rotation_degrees", 12.0, 0.05)
		tw.tween_property(visual_sprite, "rotation_degrees", -12.0, 0.05)

	var t = create_tween()
	t.tween_interval(duration)
	t.tween_callback(func():
		is_stunned = false
		if visual_sprite:
			visual_sprite.rotation_degrees = 0.0
	)

func apply_pushback(distance: float) -> void:
	var target_progress = max(0.0, progress - distance)
	var tw = create_tween()
	tw.tween_property(self, "progress", target_progress, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	if visual_sprite:
		var tw_vis = create_tween()
		tw_vis.tween_property(visual_sprite, "rotation_degrees", -25.0, 0.15)
		tw_vis.tween_property(visual_sprite, "rotation_degrees", 0.0, 0.2)

func die_by_typing() -> void:
	AudioManager.play_sfx("correct_word")
	WordBank.release_word(full_word)
	died.emit(self)

	# Récupère les données nécessaires avant destruction
	var death_pos = global_position
	var total_gold = int(base_gold * gold_multiplier)
	var coin_count = 6 if gold_multiplier > 1.0 else 3

	# Crée un clone visuel éphémère dans le monde pour jouer la disparition sans aucun effet résiduel
	spawn_death_fx(death_pos, visual_sprite.texture)

	# Lance les pièces volantes dans le monde
	spawn_flying_coins(death_pos, coin_count, total_gold)

	# Supprime l'ennemi immédiatement de la boucle de jeu
	queue_free()
	
func spawn_death_fx(pos: Vector2, tex: Texture2D) -> void:
	if not tex:
		return
	var corpse = Sprite2D.new()
	corpse.texture = tex
	corpse.global_position = pos
	corpse.z_index = z_index
	get_tree().current_scene.add_child(corpse)

	var tw = corpse.create_tween().set_parallel(true)
	tw.tween_property(corpse, "scale", Vector2.ZERO, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(corpse, "modulate:a", 0.0, 0.2)
	tw.chain().tween_callback(corpse.queue_free)

func spawn_flying_coins(pos: Vector2, amount: int, total_gold: int) -> void:
	var ui_target_pos = Vector2(60, 30)
	var gold_per_coin = int(float(total_gold) / amount)
	var remainder = total_gold % amount

	for i in range(amount):
		var coin = Sprite2D.new()
		coin.texture = preload("res://assets/sprites/money.png")
		coin.scale = Vector2(0.05, 0.05)
		coin.z_index = 120
		coin.global_position = pos
		get_tree().current_scene.add_child(coin)

		var gold_chunk = gold_per_coin + (remainder if i == 0 else 0)
		var burst_pos = pos + Vector2(randf_range(-35, 35), randf_range(-35, 35))
		var flight_duration = randf_range(0.35, 0.45)

		var tw = coin.create_tween()
		tw.tween_property(coin, "global_position", burst_pos, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(coin, "global_position", ui_target_pos, flight_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(coin, "scale", Vector2(0.01, 0.01), flight_duration)

		tw.tween_callback(func():
			GameManager.add_gold(gold_chunk)
			AudioManager.play_sfx("coin", 0.1)
			coin.queue_free()
		)

func reach_end() -> void:
	WordBank.release_word(full_word)
	
	match malware_type:
		MalwareType.VIRUS:
			GameManager.apply_poison_damage(3, 1, 0.7)
			AudioManager.play_sfx("virus_hit")
		MalwareType.TROJAN:
			GameManager.take_damage(4)
			AudioManager.play_sfx("trojan_horse_damage")
		MalwareType.RANSOMWARE:
			GameManager.take_damage(2)
			trigger_ransomware_lockdown(3.0)
			
	queue_free()
	
func trigger_ransomware_lockdown(duration: float) -> void:
	var tree = get_tree()
	if not tree or not tree.current_scene:
		return

	var typing_mgr = tree.current_scene.find_child("TypingManager", true, false) as TypingManager
	if typing_mgr:
		typing_mgr.lock_typing(duration)

	var hud_node = tree.current_scene.find_child("HUD", true, false)
	if hud_node and hud_node.has_method("show_ransomware_overlay"):
		hud_node.show_ransomware_overlay(duration)

	# Alarme en boucle pendant toute la durée du blocage
	# Répète le bip toutes les 0.45s pendant 'duration'
	var alarm_tween = tree.current_scene.create_tween()
	var repetitions = int(duration / 0.45)
	for i in range(repetitions):
		alarm_tween.tween_callback(func():
			AudioManager.play_sfx("alarme", 0.0)
		)
		alarm_tween.tween_interval(0.45)
	
func setup_visuals() -> void:
	if not visual_sprite:
		return
		
	visual_sprite.texture = TEXTURES[malware_type]
	
	match malware_type:
		MalwareType.VIRUS:
			var tw = create_tween().set_loops()
			tw.tween_property(visual_sprite, "rotation", TAU, 3.0).as_relative()
		MalwareType.TROJAN:
			var tw = create_tween().set_loops()
			tw.tween_property(visual_sprite, "scale", Vector2(0.33, 0.27), 0.3).set_trans(Tween.TRANS_SINE)
			tw.tween_property(visual_sprite, "scale", Vector2(0.27, 0.33), 0.3).set_trans(Tween.TRANS_SINE)
		MalwareType.RANSOMWARE:
			var tw = create_tween().set_loops()
			tw.tween_property(visual_sprite, "modulate", Color(2.0, 0.4, 0.4), 0.4)
			tw.tween_property(visual_sprite, "modulate", Color(1.0, 1.0, 1.0), 0.4)
			
func setup_status_overlay() -> void:
	status_overlay = Sprite2D.new()
	status_overlay.texture = create_dots_texture(48, 48)
	status_overlay.visible = false
	status_overlay.z_index = 1
	add_child(status_overlay)
	
# Génère une trame de petits points réguliers
func create_dots_texture(w: int, h: int) -> ImageTexture:
	var img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(0, h, 4):
		for x in range(0, w, 4):
			img.set_pixel(x, y, Color.WHITE)
			img.set_pixel(x + 1, y, Color.WHITE)
	return ImageTexture.create_from_image(img)

func show_status_dots(color: Color, duration: float) -> void:
	if not status_overlay:
		return
	status_overlay.modulate = color
	status_overlay.visible = true
	var tw = create_tween()
	tw.tween_interval(duration)
	tw.tween_callback(func():
		if is_instance_valid(status_overlay):
			status_overlay.visible = false
	)
