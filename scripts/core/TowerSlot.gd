extends Node2D
class_name TowerSlot

static var global_built_towers_count: int = 0

@export var tower_scene: PackedScene
@export var base_cost: int = 50

@onready var panel_container: PanelContainer = $PanelContainer
@onready var word_label: RichTextLabel = $PanelContainer/Label
@onready var base_sprite: Sprite2D = $Base
@onready var level_pips_label: Label = $LevelPipsLabel

var assigned_type: Tower.TowerType
var current_tower: Tower = null
var current_word: String = ""
var typed_index: int = 0
var level: int = 0
var error_tween: Tween

const BASE_TEXTURES = {
	Tower.TowerType.FROST: preload("res://assets/sprites/towers/tower_frost_base.png"),
	Tower.TowerType.BOUNTY: preload("res://assets/sprites/towers/tower_bounty_base.png"),
	Tower.TowerType.STUN: preload("res://assets/sprites/towers/tower_stun_base.png"),
	Tower.TowerType.PUSH: preload("res://assets/sprites/towers/tower_push_base.png")
}

func _ready() -> void:
	assigned_type = Tower.TowerType.values().pick_random()
	base_sprite.texture = BASE_TEXTURES[assigned_type]
	GameManager.gold_changed.connect(_on_gold_changed)
	GameManager.tower_count_changed.connect(update_display)
	
	if tower_scene:
		current_tower = tower_scene.instantiate() as Tower
		current_tower.setup_type(assigned_type)
		add_child(current_tower)
		current_tower.set_built(false)
		
	request_new_word()
	_on_gold_changed(GameManager.gold)
	update_level_pips()
	set_active_mode(false)

func get_active_cost() -> int:
	if level == 0:
		return base_cost + (global_built_towers_count * 40)
	return int(base_cost * 1.2 + (level * 35))

func request_new_word() -> void:
	if current_word != "":
		WordBank.release_word(current_word)
	current_word = WordBank.get_unique_word(level + 1)
	typed_index = 0

func _on_gold_changed(_current_gold: int) -> void:
	update_display()

func set_active_mode(is_build_mode: bool) -> void:
	if not is_node_ready() or not panel_container:
		return
	
	# Le panel reste toujours affiché et lisible, modulation d'intensité
	panel_container.visible = true
	panel_container.modulate.a = 1.0 if is_build_mode else 0.75

func receive_letter(letter: String) -> bool:
	if GameManager.gold < get_active_cost():
		return false
		
	if typed_index < current_word.length() and TypingManager.chars_match(current_word[typed_index], letter):
		typed_index += 1
		update_display()
		if typed_index >= current_word.length():
			execute_action()
		return true
	else:
		trigger_error_flash()
		return false

func update_level_pips() -> void:
	if not level_pips_label:
		return
	if level == 0:
		level_pips_label.text = ""
		return
	
	# Ajoute un symbole par niveau (ex: ◆, ◆◆, ◆◆◆)
	var pips = ""
	for i in range(level):
		pips += "◆"
	level_pips_label.text = pips

func update_display(highlight_error: bool = false) -> void:
	var cost = get_active_cost()
	var can_afford = GameManager.gold >= cost
	var price_color = "#ffd700" if can_afford else "#64748b"
	
	# Formatage du mot
	var typed_part = current_word.substr(0, typed_index)
	var formatted_word = ""
	
	if highlight_error and typed_index < current_word.length():
		var error_letter = current_word[typed_index]
		var remaining_part = current_word.substr(typed_index + 1)
		formatted_word = "[color=#22c55e]" + typed_part + "[/color][color=#ef4444]" + error_letter + "[/color][color=#ffffff]" + remaining_part + "[/color]"
	else:
		var remaining_part = current_word.substr(typed_index)
		formatted_word = "[color=#22c55e]" + typed_part + "[/color][color=#ffffff]" + remaining_part + "[/color]"

	var coin_icon = "[img=24x24]res://assets/sprites/money.png[/img]"
	var price_tag = "[color=" + price_color + "]" + coin_icon + " " + str(cost) + "[/color] "
	
	word_label.text = "[center]" + price_tag + formatted_word + "[/center]"
	panel_container.reset_size()
	panel_container.position.x = - (panel_container.size.x / 2.0)
	panel_container.position.y = -90

func trigger_error_flash() -> void:
	if error_tween and error_tween.is_valid():
		error_tween.kill()
	update_display(true)
	error_tween = create_tween()
	error_tween.tween_interval(0.2)
	error_tween.tween_callback(func(): update_display(false))

func execute_action() -> void:
	var cost = get_active_cost()
	if GameManager.spend_gold(cost):
		AudioManager.play_sfx("spend")
		if level == 0:
			current_tower.set_built(true)
			global_built_towers_count += 1
			GameManager.notify_tower_built()
		else:
			current_tower.upgrade()
			
		level += 1
		update_level_pips()
		request_new_word()
		update_display()
		
func reset_typing() -> void:
	typed_index = 0
	update_display()
