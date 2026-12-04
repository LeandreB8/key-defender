extends Control

var settings_window_instance: SettingsApp = null
var explorer_window_instance: ExplorerApp = null
var store_window_instance: Control = null

@onready var taskbar: Panel = $Taskbar
@onready var os_menu_button: Button = $Taskbar/TaskbarMargin/TaskbarLayout/OSMenuButton
@onready var os_menu_panel: PanelContainer = $OSMenuPanel
@onready var clock_label: Label = $Taskbar/TaskbarMargin/TaskbarLayout/SystemTray/ClockLabel
@onready var credits_label: Label = $Taskbar/TaskbarMargin/TaskbarLayout/SystemTray/CreditsBox/CreditsLabel
@onready var menu_explorer_btn: Button = $OSMenuPanel/MenuVBox/MenuExplorerBtn
@onready var menu_store_btn: Button = $OSMenuPanel/MenuVBox/MenuStoreBtn
@onready var menu_settings_btn: Button = $OSMenuPanel/MenuVBox/MenuSettingsBtn
@onready var menu_reset_data_btn: Button = $OSMenuPanel/MenuVBox/MenuResetDataBtn
@onready var menu_admin_btn: Button = $OSMenuPanel/MenuVBox/MenuAdminBtn
@onready var menu_admin_money_btn: Button = $OSMenuPanel/MenuVBox/MenuAdminMoneyBtn
@onready var menu_reboot_btn: Button = $OSMenuPanel/MenuVBox/MenuRebootBtn
@onready var menu_shutdown_btn: Button = $OSMenuPanel/MenuVBox/MenuShutdownBtn

var is_menu_open: bool = false
var menu_tween: Tween

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	# Appliquer le fond d'écran actif depuis le profil
	_apply_active_wallpaper()
	ProfileManager.wallpaper_changed.connect(_on_wallpaper_changed)
	
	# Connecter toutes les icônes d'applications de la barre des tâches
	for child in find_children("*", "DesktopIcon", true, false):
		if child is DesktopIcon:
			child.app_opened.connect(_on_app_opened)
			
	# Configuration du menu de l'OS
	if os_menu_button:
		os_menu_button.pressed.connect(toggle_os_menu)
		
	if menu_explorer_btn:
		menu_explorer_btn.pressed.connect(func():
			close_os_menu()
			open_explorer_app()
		)

	if menu_store_btn:
		menu_store_btn.pressed.connect(func():
			close_os_menu()
			open_theme_store_app()
		)
		
	if menu_settings_btn:
		menu_settings_btn.pressed.connect(func():
			close_os_menu()
			open_settings_app()
		)

	if menu_reset_data_btn:
		menu_reset_data_btn.pressed.connect(_on_reset_data_pressed)

	if menu_admin_btn:
		menu_admin_btn.pressed.connect(_on_admin_button_pressed)

	if menu_admin_money_btn:
		menu_admin_money_btn.pressed.connect(_on_admin_money_pressed)

	_update_admin_ui_state()
		
	if menu_reboot_btn:
		menu_reboot_btn.pressed.connect(func():
			AudioManager.play_sfx("menu_navigate", 0.05)
			get_tree().reload_current_scene()
		)

	if menu_shutdown_btn:
		menu_shutdown_btn.pressed.connect(func():
			AudioManager.play_sfx("menu_navigate", 0.05)
			get_tree().quit()
		)
		
	if os_menu_panel:
		os_menu_panel.visible = false
		os_menu_panel.modulate.a = 0.0
		os_menu_panel.pivot_offset = Vector2(0, os_menu_panel.size.y)
		
	# Initialiser et écouter les pièces
	_update_credits(ProfileManager.get_credits())
	ProfileManager.credits_changed.connect(_update_credits)
		
	_update_clock()

func _process(_delta: float) -> void:
	_update_clock()

func _update_clock() -> void:
	if clock_label:
		clock_label.text = Time.get_time_string_from_system()

func _update_credits(amount: int) -> void:
	if credits_label:
		credits_label.text = str(amount)

func _on_wallpaper_changed(_new_path: String) -> void:
	_apply_active_wallpaper()

func _apply_active_wallpaper() -> void:
	var wp_path = ProfileManager.get_active_wallpaper()
	if wp_path != "" and ResourceLoader.exists(wp_path):
		var tex = load(wp_path)
		if tex and has_node("Wallpaper"):
			$Wallpaper.texture = tex

func toggle_os_menu() -> void:
	if is_menu_open:
		close_os_menu()
	else:
		open_os_menu()

func open_os_menu() -> void:
	_update_admin_ui_state()
	is_menu_open = true
	os_menu_panel.visible = true
	os_menu_panel.reset_size()
	os_menu_panel.pivot_offset = Vector2(0, os_menu_panel.size.y)
	AudioManager.play_sfx("menu_navigate", 0.05)
	
	if menu_tween and menu_tween.is_valid():
		menu_tween.kill()
	menu_tween = create_tween().set_parallel(true)
	
	os_menu_panel.scale = Vector2(0.95, 0.95)
	menu_tween.tween_property(os_menu_panel, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	menu_tween.tween_property(os_menu_panel, "modulate:a", 1.0, 0.15)

func close_os_menu() -> void:
	if not is_menu_open:
		return
	is_menu_open = false
	if menu_tween and menu_tween.is_valid():
		menu_tween.kill()
	menu_tween = create_tween().set_parallel(true)
	menu_tween.tween_property(os_menu_panel, "scale", Vector2(0.95, 0.95), 0.12)
	menu_tween.tween_property(os_menu_panel, "modulate:a", 0.0, 0.12)
	menu_tween.chain().tween_callback(func():
		if not is_menu_open:
			os_menu_panel.visible = false
	)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
		var click_pos = event.global_position
		
		# Fermer le menu OS si clic en dehors
		if is_menu_open and os_menu_panel:
			var inside_menu = os_menu_panel.get_global_rect().has_point(click_pos)
			var inside_button = os_menu_button and os_menu_button.get_global_rect().has_point(click_pos)
			if not inside_menu and not inside_button:
				close_os_menu()
				
		_handle_window_click(click_pos)

func _handle_window_click(click_pos: Vector2) -> void:
	# Ne pas gérer le clic de fenêtre si le clic est sur la barre des tâches ou le menu OS
	if taskbar and taskbar.get_global_rect().has_point(click_pos):
		return
	if is_menu_open and os_menu_panel and os_menu_panel.get_global_rect().has_point(click_pos):
		return

	var windows: Array[Control] = []
	if is_instance_valid(explorer_window_instance) and explorer_window_instance.is_inside_tree() and explorer_window_instance.visible:
		windows.append(explorer_window_instance)
	if is_instance_valid(store_window_instance) and store_window_instance.is_inside_tree() and store_window_instance.visible:
		windows.append(store_window_instance)
	if is_instance_valid(settings_window_instance) and settings_window_instance.is_inside_tree() and settings_window_instance.visible:
		windows.append(settings_window_instance)
		
	if windows.is_empty():
		return
		
	# Trier de la fenêtre la plus en avant (index le plus haut) à la plus en arrière
	windows.sort_custom(func(a, b): return a.get_index() > b.get_index())
	
	for win in windows:
		if win.get_global_rect().has_point(click_pos):
			if win != windows[0]:
				bring_window_to_front(win)
			break

func bring_window_to_front(win: Control) -> void:
	if is_instance_valid(win) and win.is_inside_tree():
		win.move_to_front()
		# S'assurer que la taskbar et le menu OS restent au-dessus
		if taskbar:
			taskbar.move_to_front()
		if os_menu_panel:
			os_menu_panel.move_to_front()

func _on_app_opened(app_id: String) -> void:
	match app_id:
		"explorer":
			open_explorer_app()
		"store":
			open_theme_store_app()
		"settings":
			open_settings_app()
		"trash", "browser":
			AudioManager.play_sfx("wrong_letter")

func open_explorer_app() -> void:
	if is_instance_valid(explorer_window_instance):
		bring_window_to_front(explorer_window_instance)
		return
		
	var script = preload("res://scripts/ExplorerApp.gd")
	explorer_window_instance = ExplorerApp.new()
	explorer_window_instance.set_script(script)
	
	var screen_center = get_viewport_rect().size * 0.5
	explorer_window_instance.position = screen_center - Vector2(360, 240)
	
	explorer_window_instance.window_closed.connect(func():
		explorer_window_instance = null
	)
	
	add_child(explorer_window_instance)
	bring_window_to_front(explorer_window_instance)

func open_theme_store_app() -> void:
	if is_instance_valid(store_window_instance):
		bring_window_to_front(store_window_instance)
		return
		
	var script = preload("res://scripts/ThemeStoreApp.gd")
	store_window_instance = script.new()
	
	var screen_center = get_viewport_rect().size * 0.5
	store_window_instance.position = screen_center - Vector2(390, 260)
	
	store_window_instance.window_closed.connect(func():
		store_window_instance = null
	)
	
	add_child(store_window_instance)
	bring_window_to_front(store_window_instance)

func open_settings_app() -> void:
	if is_instance_valid(settings_window_instance):
		bring_window_to_front(settings_window_instance)
		return
		
	var script = preload("res://scripts/SettingsApp.gd")
	settings_window_instance = SettingsApp.new()
	settings_window_instance.set_script(script)
	
	var screen_center = get_viewport_rect().size * 0.5
	settings_window_instance.position = screen_center - Vector2(260, 240)
	
	settings_window_instance.window_closed.connect(func():
		settings_window_instance = null
	)
	
	add_child(settings_window_instance)
	bring_window_to_front(settings_window_instance)

# --- GESTION DU SYSTÈME & MODE ADMIN ---

func _update_admin_ui_state() -> void:
	if not menu_admin_btn:
		return
	if GameManager.is_admin_mode:
		menu_admin_btn.text = "  🔓 Admin [ACTIF] (Désactiver)"
		menu_admin_btn.add_theme_color_override("font_color", Color("#22c55e"))
		if menu_admin_money_btn:
			menu_admin_money_btn.visible = true
	else:
		menu_admin_btn.text = "  🔑 Mode Administrateur"
		menu_admin_btn.add_theme_color_override("font_color", Color("#f59e0b"))
		if menu_admin_money_btn:
			menu_admin_money_btn.visible = false
	if os_menu_panel:
		os_menu_panel.reset_size()

func _on_admin_button_pressed() -> void:
	if GameManager.is_admin_mode:
		GameManager.is_admin_mode = false
		AudioManager.play_sfx("menu_navigate", 0.05)
		_update_admin_ui_state()
	else:
		close_os_menu()
		_show_admin_password_dialog()

func _on_admin_money_pressed() -> void:
	close_os_menu()
	_show_modify_money_dialog()

func _on_reset_data_pressed() -> void:
	close_os_menu()
	_show_reset_data_dialog()

func _create_modal_backdrop() -> ColorRect:
	var overlay = ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.72)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.z_index = 500
	add_child(overlay)
	return overlay

func _create_dialog_button(btn_text: String, bg_color: Color, text_color: Color = Color.WHITE) -> Button:
	var btn = Button.new()
	btn.text = btn_text
	btn.custom_minimum_size = Vector2(90, 32)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	
	var font = preload("res://assets/fonts/ShareTechMono.ttf")
	btn.add_theme_font_override("font", font)
	btn.add_theme_font_size_override("font_size", 12)
	btn.add_theme_color_override("font_color", text_color)
	
	var normal_box = StyleBoxFlat.new()
	normal_box.bg_color = bg_color
	normal_box.set_corner_radius_all(4)
	normal_box.border_color = bg_color.lightened(0.25)
	normal_box.set_border_width_all(1)
	normal_box.content_margin_left = 12
	normal_box.content_margin_right = 12
	normal_box.content_margin_top = 6
	normal_box.content_margin_bottom = 6
	
	var hover_box = normal_box.duplicate()
	hover_box.bg_color = bg_color.lightened(0.18)
	hover_box.border_color = Color.WHITE
	
	btn.add_theme_stylebox_override("normal", normal_box)
	btn.add_theme_stylebox_override("hover", hover_box)
	btn.add_theme_stylebox_override("pressed", hover_box)
	btn.add_theme_stylebox_override("focus", hover_box)
	return btn

func _show_admin_password_dialog() -> void:
	var overlay = _create_modal_backdrop()
	
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	
	var panel = PanelContainer.new()
	var box = StyleBoxFlat.new()
	box.bg_color = Color("#0b1329")
	box.border_color = Color("#f59e0b")
	box.set_border_width_all(2)
	box.set_corner_radius_all(8)
	box.shadow_color = Color(0, 0, 0, 0.7)
	box.shadow_size = 20
	box.content_margin_left = 24
	box.content_margin_right = 24
	box.content_margin_top = 20
	box.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", box)
	panel.custom_minimum_size = Vector2(420, 0)
	center.add_child(panel)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)
	
	var title = Label.new()
	title.text = "AUTHENTIFICATION ADMINISTRATEUR"
	title.add_theme_font_override("font", preload("res://assets/fonts/Audiowide.ttf"))
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color("#f59e0b"))
	vbox.add_child(title)
	
	var hsep = HSeparator.new()
	vbox.add_child(hsep)
	
	var desc = Label.new()
	desc.text = "Entrez le mot de passe d'administration (mdp=67) pour débloquer les commandes de triche (F1, F2, F3) et la gestion des crédits :"
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_override("font", preload("res://assets/fonts/ShareTechMono.ttf"))
	desc.add_theme_font_size_override("font_size", 12)
	desc.add_theme_color_override("font_color", Color("#94a3b8"))
	vbox.add_child(desc)
	
	var line_edit = LineEdit.new()
	line_edit.placeholder_text = "Entrez le code admin..."
	line_edit.secret = false
	line_edit.custom_minimum_size = Vector2(0, 36)
	line_edit.add_theme_font_override("font", preload("res://assets/fonts/ShareTechMono.ttf"))
	line_edit.add_theme_font_size_override("font_size", 13)
	
	var le_box = StyleBoxFlat.new()
	le_box.bg_color = Color("#1e293b")
	le_box.border_color = Color("#f59e0b")
	le_box.set_border_width_all(1)
	le_box.set_corner_radius_all(4)
	le_box.content_margin_left = 10
	le_box.content_margin_right = 10
	line_edit.add_theme_stylebox_override("normal", le_box)
	line_edit.add_theme_stylebox_override("focus", le_box)
	vbox.add_child(line_edit)
	
	var error_lbl = Label.new()
	error_lbl.text = "Mot de passe incorrect !"
	error_lbl.add_theme_font_override("font", preload("res://assets/fonts/ShareTechMono.ttf"))
	error_lbl.add_theme_font_size_override("font_size", 11)
	error_lbl.add_theme_color_override("font_color", Color("#ef4444"))
	error_lbl.visible = false
	vbox.add_child(error_lbl)
	
	var btn_row = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 10)
	vbox.add_child(btn_row)
	
	var cancel_btn = _create_dialog_button("Annuler", Color("#334155"))
	cancel_btn.pressed.connect(func():
		AudioManager.play_sfx("menu_navigate", 0.05)
		overlay.queue_free()
	)
	btn_row.add_child(cancel_btn)
	
	var confirm_btn = _create_dialog_button("Déverrouiller", Color("#d97706"))
	var try_unlock = func():
		if line_edit.text.strip_edges() == GameManager.ADMIN_PASSWORD:
			GameManager.is_admin_mode = true
			AudioManager.play_sfx("stage_clear", 0.0, 5.0)
			_update_admin_ui_state()
			overlay.queue_free()
		else:
			AudioManager.play_sfx("wrong_letter")
			error_lbl.visible = true
			line_edit.text = ""
			line_edit.grab_focus()
	confirm_btn.pressed.connect(try_unlock)
	line_edit.text_submitted.connect(func(_t): try_unlock.call())
	btn_row.add_child(confirm_btn)
	
	line_edit.call_deferred("grab_focus")

func _show_modify_money_dialog() -> void:
	var overlay = _create_modal_backdrop()
	
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	
	var panel = PanelContainer.new()
	var box = StyleBoxFlat.new()
	box.bg_color = Color("#0b1329")
	box.border_color = Color("#38bdf8")
	box.set_border_width_all(2)
	box.set_corner_radius_all(8)
	box.shadow_color = Color(0, 0, 0, 0.7)
	box.shadow_size = 20
	box.content_margin_left = 24
	box.content_margin_right = 24
	box.content_margin_top = 20
	box.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", box)
	panel.custom_minimum_size = Vector2(440, 0)
	center.add_child(panel)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)
	
	var title = Label.new()
	title.text = "MODIFICATION DES CRÉDITS (ADMIN)"
	title.add_theme_font_override("font", preload("res://assets/fonts/Audiowide.ttf"))
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color("#38bdf8"))
	vbox.add_child(title)
	
	var hsep = HSeparator.new()
	vbox.add_child(hsep)
	
	var desc = Label.new()
	desc.text = "Définissez le nombre total de crédits (argent système) :"
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_override("font", preload("res://assets/fonts/ShareTechMono.ttf"))
	desc.add_theme_font_size_override("font_size", 12)
	desc.add_theme_color_override("font_color", Color("#94a3b8"))
	vbox.add_child(desc)
	
	var line_edit = LineEdit.new()
	line_edit.text = str(ProfileManager.get_credits())
	line_edit.custom_minimum_size = Vector2(0, 36)
	line_edit.add_theme_font_override("font", preload("res://assets/fonts/ShareTechMono.ttf"))
	line_edit.add_theme_font_size_override("font_size", 14)
	
	var le_box = StyleBoxFlat.new()
	le_box.bg_color = Color("#1e293b")
	le_box.border_color = Color("#38bdf8")
	le_box.set_border_width_all(1)
	le_box.set_corner_radius_all(4)
	le_box.content_margin_left = 10
	le_box.content_margin_right = 10
	line_edit.add_theme_stylebox_override("normal", le_box)
	line_edit.add_theme_stylebox_override("focus", le_box)
	vbox.add_child(line_edit)
	
	# Boutons d'ajouts rapides
	var quick_row = HBoxContainer.new()
	quick_row.add_theme_constant_override("separation", 8)
	vbox.add_child(quick_row)
	
	var presets = [
		{ "label": "+500", "delta": 500 },
		{ "label": "+2000", "delta": 2000 },
		{ "label": "+10 000", "delta": 10000 },
		{ "label": "0 (Reset)", "delta": -99999999 }
	]
	for p in presets:
		var q_btn = _create_dialog_button(p["label"], Color("#1e293b"), Color("#38bdf8"))
		q_btn.custom_minimum_size = Vector2(0, 26)
		q_btn.pressed.connect(func():
			var cur = int(line_edit.text)
			if p["delta"] < 0:
				line_edit.text = "0"
			else:
				line_edit.text = str(cur + p["delta"])
			AudioManager.play_sfx("coin", 0.05)
		)
		quick_row.add_child(q_btn)
		
	var btn_row = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 10)
	vbox.add_child(btn_row)
	
	var cancel_btn = _create_dialog_button("Annuler", Color("#334155"))
	cancel_btn.pressed.connect(func():
		AudioManager.play_sfx("menu_navigate", 0.05)
		overlay.queue_free()
	)
	btn_row.add_child(cancel_btn)
	
	var apply_btn = _create_dialog_button("Appliquer", Color("#0284c7"))
	var apply_action = func():
		var amount = max(0, int(line_edit.text))
		ProfileManager.set_credits(amount)
		AudioManager.play_sfx("coin", 0.1)
		overlay.queue_free()
	apply_btn.pressed.connect(apply_action)
	line_edit.text_submitted.connect(func(_t): apply_action.call())
	btn_row.add_child(apply_btn)
	
	line_edit.call_deferred("grab_focus")
	line_edit.call_deferred("select_all")

func _show_reset_data_dialog() -> void:
	var overlay = _create_modal_backdrop()
	
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	
	var panel = PanelContainer.new()
	var box = StyleBoxFlat.new()
	box.bg_color = Color("#0b1329")
	box.border_color = Color("#ef4444")
	box.set_border_width_all(2)
	box.set_corner_radius_all(8)
	box.shadow_color = Color(0, 0, 0, 0.7)
	box.shadow_size = 20
	box.content_margin_left = 24
	box.content_margin_right = 24
	box.content_margin_top = 20
	box.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", box)
	panel.custom_minimum_size = Vector2(440, 0)
	center.add_child(panel)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)
	
	var title = Label.new()
	title.text = "RÉINITIALISATION TOTALE DU SYSTÈME"
	title.add_theme_font_override("font", preload("res://assets/fonts/Audiowide.ttf"))
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color("#ef4444"))
	vbox.add_child(title)
	
	var hsep = HSeparator.new()
	vbox.add_child(hsep)
	
	var desc = Label.new()
	desc.text = "ATTENTION : Cette opération est irréversible !\n\nToutes les données enregistrées seront supprimées :\n• Meilleurs scores et étoiles de tous les niveaux\n• Statistiques et records du Benchmark / Survie\n• Total des crédits acquis\n• Tous les fonds d'écran achetés\n\nLe système sera réinitialisé à son état d'origine."
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_override("font", preload("res://assets/fonts/ShareTechMono.ttf"))
	desc.add_theme_font_size_override("font_size", 12)
	desc.add_theme_color_override("font_color", Color("#cbd5e1"))
	vbox.add_child(desc)
	
	var btn_row = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 10)
	vbox.add_child(btn_row)
	
	var cancel_btn = _create_dialog_button("Annuler", Color("#334155"))
	cancel_btn.pressed.connect(func():
		AudioManager.play_sfx("menu_navigate", 0.05)
		overlay.queue_free()
	)
	btn_row.add_child(cancel_btn)
	
	var confirm_btn = _create_dialog_button("🗑 Confirmer la Réinitialisation", Color("#b91c1c"), Color("#fecaca"))
	confirm_btn.pressed.connect(func():
		ProfileManager.reset_all_data()
		AudioManager.play_sfx("boss_defeat", 0.0, 3.0)
		_update_admin_ui_state()
		overlay.queue_free()
	)
	btn_row.add_child(confirm_btn)
