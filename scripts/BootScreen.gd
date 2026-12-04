extends Control

func _ready() -> void:
	$PowerButton.pressed.connect(_on_power_pressed)

func _on_power_pressed() -> void:
	AudioManager.play_sfx("boot_sound", 0.0)
	$PowerButton.disabled = true
	
	var tw = create_tween().set_parallel(true)
	tw.tween_property($Background, "color", Color.WHITE, 0.5)
	tw.tween_property($PowerButton, "modulate:a", 0.0, 0.4)
	
	tw.chain().tween_callback(func():
		get_tree().change_scene_to_file("res://scenes/Desktop.tscn")
	)
