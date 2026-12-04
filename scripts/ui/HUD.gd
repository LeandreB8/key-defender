extends CanvasLayer

@onready var gold_label: Label = $MarginContainer/HBoxContainer/LeftBox/HBoxContainer/GoldLabel
@onready var wave_label: Label = $MarginContainer/HBoxContainer/CenterBox/WaveLabel
@onready var timer_label: Label = $MarginContainer/HBoxContainer/CenterBox/TimerLabel
@onready var mode_label: RichTextLabel = $MarginContainer/HBoxContainer/RightBox/ModeLabel
@onready var wave_banner: Label = $CenterContainer/WaveBanner

var banner_tween: Tween

var displayed_gold: int = 0
var gold_tween: Tween
var current_wave: int = 1
var combat_time: float = 0.0

func _ready() -> void:
	GameManager.gold_changed.connect(_on_gold_changed)
	displayed_gold = GameManager.gold
	gold_label.text = str(displayed_gold)
	
	timer_label.text = ""
	wave_banner.modulate.a = 0.0
	set_mode(false)
	update_wave_display()

func _on_gold_changed(new_gold: int) -> void:
	if gold_tween and gold_tween.is_valid():
		gold_tween.kill()
	
	gold_tween = create_tween()
	# Anime la valeur numérique sur 0.35s
	gold_tween.tween_method(func(val: int):
		displayed_gold = val
		gold_label.text = str(val)
	, displayed_gold, new_gold, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	# Petit effet de punch sur le texte lors du changement
	var punch = create_tween()
	punch.tween_property(gold_label, "scale", Vector2(1.2, 1.2), 0.08)
	punch.tween_property(gold_label, "scale", Vector2.ONE, 0.1)

func set_wave(wave_number: int, _subtitle: String = "") -> void:
	current_wave = wave_number
	update_wave_display()
	
	# Bannière centrale temporaire avec animation fondu
	wave_banner.text = "— VAGUE " + str(wave_number) + " —"
	
	if banner_tween and banner_tween.is_valid():
		banner_tween.kill()
		
	banner_tween = create_tween()
	# Apparition rapide (0.2s)
	banner_tween.tween_property(wave_banner, "modulate:a", 1.0, 0.2)
	# Maintien lisible (1.2s)
	banner_tween.tween_interval(1.2)
	# Disparition progressive en fondu (0.6s)
	banner_tween.tween_property(wave_banner, "modulate:a", 0.0, 0.6)

var current_accuracy: float = 100.0

func update_combat_timer(elapsed_time: float) -> void:
	combat_time = elapsed_time
	update_wave_display()

func update_accuracy(acc: float) -> void:
	current_accuracy = acc
	update_wave_display()

func update_wave_display() -> void:
	var total_sec = int(combat_time)
	var mins: int = floori(float(total_sec) / 60.0)
	var secs = total_sec % 60
	if GameManager and GameManager.current_level_name == "benchmark_infinite.exe":
		wave_label.text = "Vague : %d (Survie)  |  %02d:%02d  |  Précision : %d%%" % [current_wave, mins, secs, int(round(current_accuracy))]
	else:
		wave_label.text = "Vague : %d/10  |  %02d:%02d  |  Précision : %d%%" % [current_wave, mins, secs, int(round(current_accuracy))]

func update_break_timer(time_left: float, is_waiting: bool) -> void:
	if is_waiting:
		timer_label.visible = true
		# Affiche le décompte et l'indication pour forcer le lancement
		timer_label.text = "| Prochaine vague : %02ds [Entrée] |" % int(ceil(time_left))
		timer_label.modulate = Color("#ffd700") # Jaune alerte
	else:
		timer_label.visible = false

func set_mode(is_build_mode: bool) -> void:
	if not mode_label:
		return

	if GameManager and GameManager.current_level_name == "benchmark_infinite.exe":
		mode_label.text = "[right][color=#00f0ff]SURVIE CLAVIER[/color][/right]"
		return

	# Style des voyants et de la touche centrale
	var tab_key = "[color=#64748b][b][TAB][/b][/color]"

	if is_build_mode:
		var combat_off = "[color=#334155]COMBAT ○[/color]"
		var build_on = "[color=#f59e0b]● TOURS[/color]"
		mode_label.text = "[right]" + combat_off + "  " + tab_key + "  " + build_on + "[/right]"
	else:
		var combat_on = "[color=#00f0ff]COMBAT ●[/color]"
		var build_off = "[color=#334155]○ TOURS[/color]"
		mode_label.text = "[right]" + combat_on + "  " + tab_key + "  " + build_off + "[/right]"

func show_ransomware_overlay(duration: float) -> void:
	var overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)

	# Voile rouge translucide d'alerte
	var bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.8, 0.1, 0.1, 0.25)
	overlay.add_child(bg)

	# Conteneur centré pour le cadenas et le texte
	var vbox = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.position = -Vector2(100, 60)
	overlay.add_child(vbox)

	var lock_icon = TextureRect.new()
	lock_icon.texture = preload("res://assets/sprites/enemies/ransomware.png")
	lock_icon.expand_mode = TextureRect.EXPAND_KEEP_SIZE
	lock_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	lock_icon.custom_minimum_size = Vector2(80, 80)
	vbox.add_child(lock_icon)

	var alert_label = Label.new()
	alert_label.text = "SYSTÈME VERROUILLÉ !"
	alert_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	alert_label.modulate = Color("#ef4444")
	vbox.add_child(alert_label)

	# Effet de secousse sur le cadenas
	var shake_tw = create_tween().set_loops(int(duration * 8))
	shake_tw.tween_property(vbox, "position:x", vbox.position.x + 6.0, 0.06)
	shake_tw.tween_property(vbox, "position:x", vbox.position.x - 6.0, 0.06)

	# Disparition en fondu à la fin de la pénalité
	var end_tw = create_tween()
	end_tw.tween_interval(duration - 0.25)
	end_tw.tween_property(overlay, "modulate:a", 0.0, 0.25)
	end_tw.tween_callback(overlay.queue_free)
	
