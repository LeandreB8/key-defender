extends Control
class_name SettingsApp

signal window_closed

var is_dragging: bool = false
var drag_offset: Vector2 = Vector2.ZERO
var window_panel: PanelContainer

func _ready() -> void:
	custom_minimum_size = Vector2(520, 480)
	size = custom_minimum_size
	build_window_ui()

func build_window_ui() -> void:
	# 1. Conteneur principal de la fenêtre
	window_panel = PanelContainer.new()
	window_panel.set_anchors_preset(PRESET_FULL_RECT)
	
	var win_box = StyleBoxFlat.new()
	win_box.bg_color = Color("#0b1329")
	win_box.border_color = Color("#38bdf8")
	win_box.set_border_width_all(2)
	win_box.set_corner_radius_all(6)
	win_box.shadow_color = Color(0, 0, 0, 0.6)
	win_box.shadow_size = 16
	window_panel.add_theme_stylebox_override("panel", win_box)
	add_child(window_panel)

	var layout = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 0)
	window_panel.add_child(layout)

	# 2. Barre de titre (Draggable)
	var titlebar = PanelContainer.new()
	var tb_box = StyleBoxFlat.new()
	tb_box.bg_color = Color("#1e293b")
	tb_box.corner_radius_top_left = 4
	tb_box.corner_radius_top_right = 4
	tb_box.content_margin_left = 12
	tb_box.content_margin_right = 8
	tb_box.content_margin_top = 6
	tb_box.content_margin_bottom = 6
	titlebar.add_theme_stylebox_override("panel", tb_box)
	titlebar.gui_input.connect(_on_titlebar_gui_input)
	layout.add_child(titlebar)

	var tb_layout = HBoxContainer.new()
	titlebar.add_child(tb_layout)

	var title_lbl = Label.new()
	title_lbl.text = "Paramètres"
	title_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
	title_lbl.modulate = Color("#38bdf8")
	tb_layout.add_child(title_lbl)

	var close_btn = Button.new()
	close_btn.text = " X "
	close_btn.flat = true
	close_btn.modulate = Color("#ef4444")
	close_btn.pressed.connect(close_window)
	tb_layout.add_child(close_btn)

	# 3. Corps défilable
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)

	var content = VBoxContainer.new()
	content.size_flags_horizontal = SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 18)
	
	var margin = MarginContainer.new()
	margin.size_flags_horizontal = SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 20)
	margin.add_child(content)
	scroll.add_child(margin)

	# Section Affichage & Fenêtre
	var display_sec = Label.new()
	display_sec.text = "AFFICHAGE & FENÊTRE (RATIO 16:9)"
	display_sec.modulate = Color("#38bdf8")
	content.add_child(display_sec)

	var display_desc = Label.new()
	display_desc.text = "Choisissez votre mode d'affichage. Le format 16:9 est verrouillé : la taille, les positions et les proportions des éléments restent strictement identiques sur tous les écrans."
	display_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	display_desc.modulate = Color("#94a3b8")
	display_desc.add_theme_font_override("font", preload("res://assets/fonts/ShareTechMono.ttf"))
	display_desc.add_theme_font_size_override("font_size", 11)
	content.add_child(display_desc)

	build_display_mode_selector(content)

	var sep_disp = HSeparator.new()
	content.add_child(sep_disp)

	# Section Langue des mots
	var lang_sec = Label.new()
	lang_sec.text = "LANGUE DU VOCABULAIRE (MOTS À TAPER)"
	lang_sec.modulate = Color("#38bdf8")
	content.add_child(lang_sec)

	var lang_desc = Label.new()
	lang_desc.text = "Choisissez la langue des mots générés lors des combats et pour la construction des tourelles. L'interface globale du système reste intégralement en français."
	lang_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lang_desc.modulate = Color("#94a3b8")
	lang_desc.add_theme_font_override("font", preload("res://assets/fonts/ShareTechMono.ttf"))
	lang_desc.add_theme_font_size_override("font_size", 11)
	content.add_child(lang_desc)

	build_language_selector(content)

	var sep_lang = HSeparator.new()
	content.add_child(sep_lang)

	# Section Audio
	var audio_sec = Label.new()
	audio_sec.text = "MIXEUR AUDIO MATÉRIEL"
	audio_sec.modulate = Color("#f59e0b")
	content.add_child(audio_sec)

	build_audio_row(content, "Canal Principal", "Master")
	build_audio_row(content, "Musique Système", "Music")
	build_audio_row(content, "Effets Sonores", "SFX")

	var sep = HSeparator.new()
	content.add_child(sep)

	# Section Commandes Valorant
	var ctrl_sec = Label.new()
	ctrl_sec.text = "MAPPAGE DES COMMANDES"
	ctrl_sec.modulate = Color("#38bdf8")
	content.add_child(ctrl_sec)

	var bindings = [
		{"action": "ATTAQUER", "key": "A - Z"},
		{"action": "CHANGEMENT COMBAT/BUILD", "key": "TAB"},
		{"action": "DÉVERROUILLER LA CIBLE", "key": "RETOUR"},
		{"action": "LANCER LA VAGUE", "key": "ENTRÉE"},
		{"action": "MENU PAUSE", "key": "ÉCHAP"}
	]

	for b in bindings:
		var row = HBoxContainer.new()
		row.size_flags_horizontal = SIZE_EXPAND_FILL
		
		var act_lbl = Label.new()
		act_lbl.text = b["action"]
		act_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
		act_lbl.modulate = Color("#94a3b8")
		row.add_child(act_lbl)

		var badge = PanelContainer.new()
		var b_box = StyleBoxFlat.new()
		b_box.bg_color = Color("#1e293b")
		b_box.border_color = Color("#38bdf8")
		b_box.set_border_width_all(1)
		b_box.set_corner_radius_all(3)
		b_box.content_margin_left = 10
		b_box.content_margin_right = 10
		b_box.content_margin_top = 3
		b_box.content_margin_bottom = 3
		badge.add_theme_stylebox_override("panel", b_box)

		var k_lbl = Label.new()
		k_lbl.text = b["key"]
		k_lbl.modulate = Color("#f8fafc")
		badge.add_child(k_lbl)
		row.add_child(badge)
		content.add_child(row)

	var sep2 = HSeparator.new()
	content.add_child(sep2)

	# Section Gestion des Données
	var data_sec = Label.new()
	data_sec.text = "GESTION DU SYSTÈME & DONNÉES"
	data_sec.modulate = Color("#ef4444")
	content.add_child(data_sec)

	var reset_btn = Button.new()
	reset_btn.text = "🗑 Réinitialiser toutes les données (Scores, Argent, Thèmes)"
	reset_btn.custom_minimum_size = Vector2(0, 34)
	reset_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	reset_btn.modulate = Color("#f87171")
	reset_btn.pressed.connect(func():
		var tree = get_tree()
		if tree and tree.current_scene and tree.current_scene.has_method("_show_reset_data_dialog"):
			tree.current_scene._show_reset_data_dialog()
	)
	content.add_child(reset_btn)

func build_audio_row(parent: Control, label_text: String, bus_name: String) -> void:
	var row = HBoxContainer.new()
	row.size_flags_horizontal = SIZE_EXPAND_FILL

	var name_lbl = Label.new()
	name_lbl.text = label_text
	name_lbl.custom_minimum_size.x = 140
	name_lbl.modulate = Color("#94a3b8")
	row.add_child(name_lbl)

	var slider = HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.size_flags_horizontal = SIZE_EXPAND_FILL
	slider.custom_minimum_size.y = 24

	var percent_lbl = Label.new()
	percent_lbl.custom_minimum_size.x = 50
	percent_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	percent_lbl.modulate = Color("#64748b")

	# Style jauge et curseur
	var grab_idle = make_grabber_texture(Color("#64748b"))
	var grab_act = make_grabber_texture(Color("#38bdf8"))
	slider.add_theme_icon_override("grabber", grab_idle)
	slider.add_theme_icon_override("grabber_highlight", grab_act)

	var bg_bar = StyleBoxFlat.new()
	bg_bar.bg_color = Color("#0f172a")
	bg_bar.content_margin_top = 4
	bg_bar.content_margin_bottom = 4
	bg_bar.set_corner_radius_all(3)
	slider.add_theme_stylebox_override("slider", bg_bar)

	var fill_bar = StyleBoxFlat.new()
	fill_bar.bg_color = Color("#0284c7")
	fill_bar.content_margin_top = 4
	fill_bar.content_margin_bottom = 4
	fill_bar.set_corner_radius_all(3)
	slider.add_theme_stylebox_override("grabber_area", fill_bar)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_bar)

	# Initialisation valeur bus
	var bus_idx = AudioServer.get_bus_index(bus_name)
	var linear_val = 1.0
	if bus_idx != -1:
		linear_val = db_to_linear(AudioServer.get_bus_volume_db(bus_idx))
	slider.value = linear_val
	percent_lbl.text = "%3d%%" % int(linear_val * 100)

	slider.value_changed.connect(func(val: float):
		if bus_idx != -1:
			AudioServer.set_bus_volume_db(bus_idx, linear_to_db(val))
			AudioServer.set_bus_mute(bus_idx, val <= 0.001)
		percent_lbl.text = "%3d%%" % int(val * 100)
		AudioManager.play_sfx("move_slider", 0.05)
	)

	row.add_child(slider)
	row.add_child(percent_lbl)
	parent.add_child(row)

func _on_titlebar_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.is_pressed():
			move_to_front()
			is_dragging = true
			drag_offset = get_global_mouse_position() - global_position
		else:
			is_dragging = false

func _process(_delta: float) -> void:
	if is_dragging:
		global_position = get_global_mouse_position() - drag_offset

func close_window() -> void:
	AudioManager.play_sfx("open_close_file_folder", 0.05)
	window_closed.emit()
	queue_free()

func make_grabber_texture(color: Color) -> ImageTexture:
	var img = Image.create(8, 16, false, Image.FORMAT_RGBA8)
	img.fill(color)
	return ImageTexture.create_from_image(img)

func build_display_mode_selector(parent: Control) -> void:
	var hbox = HBoxContainer.new()
	hbox.size_flags_horizontal = SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 8)

	var modes = [
		{"id": "borderless", "label": "⛶ Plein écran borderless"},
		{"id": "windowed", "label": "🗗 Fenêtré (1152x648)"},
		{"id": "small", "label": "🗖 Petite fenêtre (960x540)"}
	]

	var buttons: Array[Button] = []
	var font = preload("res://assets/fonts/ShareTechMono.ttf")

	var update_styles = func():
		var current_mode = ProfileManager.get_window_mode()
		for i in range(modes.size()):
			var btn = buttons[i]
			var m = modes[i]
			var is_active = (m["id"] == current_mode)
			
			var box = StyleBoxFlat.new()
			box.set_corner_radius_all(4)
			box.content_margin_left = 10
			box.content_margin_right = 10
			box.content_margin_top = 8
			box.content_margin_bottom = 8
			box.set_border_width_all(1)
			
			if is_active:
				box.bg_color = Color("#0369a1")
				box.border_color = Color("#38bdf8")
				btn.add_theme_color_override("font_color", Color.WHITE)
			else:
				box.bg_color = Color("#0f172a")
				box.border_color = Color("#334155")
				btn.add_theme_color_override("font_color", Color("#94a3b8"))

			var hover_box = box.duplicate()
			hover_box.bg_color = box.bg_color.lightened(0.15)
			hover_box.border_color = Color("#38bdf8")

			btn.add_theme_stylebox_override("normal", box)
			btn.add_theme_stylebox_override("hover", hover_box)
			btn.add_theme_stylebox_override("pressed", hover_box)
			btn.add_theme_stylebox_override("focus", hover_box)

	for m in modes:
		var btn = Button.new()
		btn.text = m["label"]
		btn.size_flags_horizontal = SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 34)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_font_override("font", font)
		btn.add_theme_font_size_override("font_size", 11)
		
		var mode_id = m["id"]
		btn.pressed.connect(func():
			ProfileManager.set_window_mode(mode_id)
			AudioManager.play_sfx("menu_navigate", 0.05)
			update_styles.call()
		)
		buttons.append(btn)
		hbox.add_child(btn)

	update_styles.call()
	parent.add_child(hbox)

func build_language_selector(parent: Control) -> void:
	var hbox = HBoxContainer.new()
	hbox.size_flags_horizontal = SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 10)

	var languages = [
		{"id": "fr", "label": "🇫🇷 Français (avec accents)"},
		{"id": "en", "label": "🇬🇧 English"}
	]

	var buttons: Array[Button] = []
	var font = preload("res://assets/fonts/ShareTechMono.ttf")

	var update_styles = func():
		var current_lang = ProfileManager.get_word_language()
		for i in range(languages.size()):
			var btn = buttons[i]
			var l = languages[i]
			var is_active = (l["id"] == current_lang)
			
			var box = StyleBoxFlat.new()
			box.set_corner_radius_all(4)
			box.content_margin_left = 12
			box.content_margin_right = 12
			box.content_margin_top = 8
			box.content_margin_bottom = 8
			box.set_border_width_all(1)
			
			if is_active:
				box.bg_color = Color("#0369a1")
				box.border_color = Color("#38bdf8")
				btn.add_theme_color_override("font_color", Color.WHITE)
			else:
				box.bg_color = Color("#0f172a")
				box.border_color = Color("#334155")
				btn.add_theme_color_override("font_color", Color("#94a3b8"))

			var hover_box = box.duplicate()
			hover_box.bg_color = box.bg_color.lightened(0.15)
			hover_box.border_color = Color("#38bdf8")

			btn.add_theme_stylebox_override("normal", box)
			btn.add_theme_stylebox_override("hover", hover_box)
			btn.add_theme_stylebox_override("pressed", hover_box)
			btn.add_theme_stylebox_override("focus", hover_box)

	for l in languages:
		var btn = Button.new()
		btn.text = l["label"]
		btn.size_flags_horizontal = SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 34)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_font_override("font", font)
		btn.add_theme_font_size_override("font_size", 12)
		
		var lang_id = l["id"]
		btn.pressed.connect(func():
			ProfileManager.set_word_language(lang_id)
			AudioManager.play_sfx("menu_navigate", 0.05)
			update_styles.call()
		)
		buttons.append(btn)
		hbox.add_child(btn)

	update_styles.call()
	parent.add_child(hbox)
