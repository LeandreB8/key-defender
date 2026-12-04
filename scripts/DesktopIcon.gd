extends Control
class_name DesktopIcon

signal app_opened(app_id: String)

@export var app_id: String = "unknown"
@export var icon_texture: Texture2D
@export var app_name: String = "App"

@onready var icon_rect: TextureRect = $CenterContainer/Icon
@onready var hover_bg: Panel = $HoverBg
@onready var tooltip: PanelContainer = $Tooltip
@onready var tooltip_label: Label = $Tooltip/AppName

var hover_tween: Tween

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	pivot_offset = size / 2.0
	resized.connect(func(): pivot_offset = size / 2.0)
	
	if icon_rect and icon_texture:
		icon_rect.texture = icon_texture
	if tooltip_label:
		tooltip_label.text = app_name
		
	if tooltip:
		tooltip.modulate.a = 0.0
		tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if hover_bg:
		hover_bg.modulate.a = 0.0
		hover_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	
	call_deferred("_update_tooltip_position")

func set_app_name(new_name: String) -> void:
	app_name = new_name
	if tooltip_label:
		tooltip_label.text = app_name
	call_deferred("_update_tooltip_position")

func _update_tooltip_position() -> void:
	if not tooltip:
		return
	tooltip.reset_size()
	# Centrer le badge/tooltip au-dessus de l'icône de la barre des tâches
	tooltip.position.x = (size.x - tooltip.size.x) / 2.0
	tooltip.position.y = -tooltip.size.y - 8.0

func _on_mouse_entered() -> void:
	_update_tooltip_position()
	
	if hover_tween and hover_tween.is_valid():
		hover_tween.kill()
	hover_tween = create_tween().set_parallel(true)
	
	if hover_bg:
		hover_tween.tween_property(hover_bg, "modulate:a", 1.0, 0.12)
	if icon_rect:
		hover_tween.tween_property(icon_rect, "scale", Vector2(1.12, 1.12), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if tooltip:
		var target_y = -tooltip.size.y - 10.0
		tooltip.position.y = -tooltip.size.y - 4.0
		hover_tween.tween_property(tooltip, "modulate:a", 1.0, 0.12)
		hover_tween.tween_property(tooltip, "position:y", target_y, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _on_mouse_exited() -> void:
	if hover_tween and hover_tween.is_valid():
		hover_tween.kill()
	hover_tween = create_tween().set_parallel(true)
	
	if hover_bg:
		hover_tween.tween_property(hover_bg, "modulate:a", 0.0, 0.12)
	if icon_rect:
		hover_tween.tween_property(icon_rect, "scale", Vector2.ONE, 0.12)
	if tooltip:
		hover_tween.tween_property(tooltip, "modulate:a", 0.0, 0.12)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
		AudioManager.play_sfx("open_close_file_folder", 0.05)
		app_opened.emit(app_id)
		
		# Feedback tactile de clic
		var click_tween = create_tween()
		click_tween.tween_property(self, "scale", Vector2(0.92, 0.92), 0.06)
		click_tween.tween_property(self, "scale", Vector2.ONE, 0.08)
