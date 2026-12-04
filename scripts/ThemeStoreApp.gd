extends Control
class_name ThemeStoreApp

signal window_closed

var is_dragging: bool = false
var drag_offset: Vector2 = Vector2.ZERO

var window_panel: PanelContainer
var credits_label: Label
var items_container: VBoxContainer

# Panneau de détail
var preview_rect: TextureRect
var detail_title: Label
var detail_rarity: Label
var detail_desc: Label
var action_button: Button
var selected_index: int = 0

const WALLPAPERS: Array[Dictionary] = [
	{
		"id": "default",
		"name": "Système par Défaut",
		"path": "res://playerData/fond_d_ecran.jpg",
		"rarity": "STANDARD",
		"rarity_color": "#94a3b8",
		"price": 0,
		"desc": "Le fond d'écran officiel épuré de KeyDefender OS."
	},
	{
		"id": "cpu_core",
		"name": "Processeur Quantique",
		"path": "res://assets/wallpapers/cpu_core.jpg",
		"rarity": "RARE",
		"rarity_color": "#38bdf8",
		"price": 150,
		"desc": "Le microprocesseur central palpitant d'énergie cybernétique au cœur de la carte mère."
	},
	{
		"id": "carte_mere",
		"name": "Carte Mère Haute Fréquence",
		"path": "res://assets/wallpapers/carte_mere.jpg",
		"rarity": "TRÈS RARE",
		"rarity_color": "#06b6d4",
		"price": 250,
		"desc": "Réseau complexe de pistes dorées et turquoise acheminant les données du système."
	},
	{
		"id": "virus_aura",
		"name": "Infection Virale (Aura Pourpre)",
		"path": "res://assets/wallpapers/virus_aura.jpg",
		"rarity": "ÉPIQUE",
		"rarity_color": "#a855f7",
		"price": 350,
		"desc": "Le Virus originel enveloppé d'une aura rougeoyante toxique et de glitchs corrupteurs."
	},
	{
		"id": "trojan_aura",
		"name": "Cheval de Troie (Aura Foudre)",
		"path": "res://assets/wallpapers/trojan_aura.jpg",
		"rarity": "ÉPIQUE",
		"rarity_color": "#22c55e",
		"price": 400,
		"desc": "Titan mécanique cybernétique déchaînant une aura de foudre verte électrisante."
	},
	{
		"id": "ransom_aura",
		"name": "Seigneur Ransomware (Aura Feu)",
		"path": "res://assets/wallpapers/ransom_aura.jpg",
		"rarity": "LÉGENDAIRE",
		"rarity_color": "#f43f5e",
		"price": 600,
		"desc": "L'entité malveillante suprême entourée de cadenas de chiffrement et d'une aura ardente."
	}
]

func _ready() -> void:
	custom_minimum_size = Vector2(780, 520)
	size = custom_minimum_size
	build_ui()
	select_wallpaper(0)
	ProfileManager.credits_changed.connect(_on_credits_changed)

func _on_credits_changed(_amount: int) -> void:
	update_credits_display()
	refresh_catalog_cards()
	update_detail_panel()

func update_credits_display() -> void:
	if credits_label:
		credits_label.text = str(ProfileManager.get_credits()) + " PIÈCES"

func build_ui() -> void:
	# Conteneur principal
	window_panel = PanelContainer.new()
	window_panel.set_anchors_preset(PRESET_FULL_RECT)
	
	var win_box = StyleBoxFlat.new()
	win_box.bg_color = Color("#070d19")
	win_box.border_color = Color("#38bdf8")
	win_box.set_border_width_all(2)
	win_box.set_corner_radius_all(8)
	win_box.shadow_color = Color(0, 0, 0, 0.7)
	win_box.shadow_size = 18
	window_panel.add_theme_stylebox_override("panel", win_box)
	add_child(window_panel)

	var layout = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 0)
	window_panel.add_child(layout)

	# 1. Barre de titre
	var titlebar = PanelContainer.new()
	var tb_box = StyleBoxFlat.new()
	tb_box.bg_color = Color("#0f1b33")
	tb_box.corner_radius_top_left = 6
	tb_box.corner_radius_top_right = 6
	tb_box.content_margin_left = 12
	tb_box.content_margin_right = 10
	tb_box.content_margin_top = 8
	tb_box.content_margin_bottom = 8
	titlebar.add_theme_stylebox_override("panel", tb_box)
	titlebar.gui_input.connect(_on_titlebar_gui_input)
	layout.add_child(titlebar)

	var tb_layout = HBoxContainer.new()
	tb_layout.add_theme_constant_override("separation", 10)
	titlebar.add_child(tb_layout)

	var icon_tex = load("res://assets/textures/icons/store.png")
	if icon_tex:
		var app_icon = TextureRect.new()
		app_icon.custom_minimum_size = Vector2(22, 22)
		app_icon.texture = icon_tex
		app_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		app_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tb_layout.add_child(app_icon)

	var win_title = Label.new()
	win_title.text = "Boutique"
	win_title.size_flags_horizontal = SIZE_EXPAND_FILL
	win_title.add_theme_color_override("font_color", Color("#38bdf8"))
	win_title.add_theme_font_override("font", load("res://assets/fonts/Audiowide.ttf"))
	win_title.add_theme_font_size_override("font_size", 12)
	tb_layout.add_child(win_title)

	# Solde de pièces
	var coin_box = HBoxContainer.new()
	coin_box.add_theme_constant_override("separation", 5)
	
	var coin_icon = TextureRect.new()
	coin_icon.custom_minimum_size = Vector2(18, 18)
	coin_icon.texture = load("res://assets/sprites/money.png")
	coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_box.add_child(coin_icon)

	credits_label = Label.new()
	credits_label.add_theme_color_override("font_color", Color("#ffd700"))
	credits_label.add_theme_font_override("font", load("res://assets/fonts/ShareTechMono.ttf"))
	credits_label.add_theme_font_size_override("font_size", 13)
	coin_box.add_child(credits_label)
	tb_layout.add_child(coin_box)
	update_credits_display()

	var close_btn = Button.new()
	close_btn.text = " ✕ "
	close_btn.flat = true
	close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_btn.add_theme_color_override("font_color", Color("#ef4444"))
	close_btn.pressed.connect(close_window)
	tb_layout.add_child(close_btn)

	# 2. Corps de la boutique (Split : Catalogue à gauche, Détails à droite)
	var margin = MarginContainer.new()
	margin.size_flags_vertical = SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 14)
	layout.add_child(margin)

	var split = HBoxContainer.new()
	split.add_theme_constant_override("separation", 14)
	margin.add_child(split)

	# --- GAUCHE : LISTE DÉROULANTE DES FONDS D'ÉCRAN ---
	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(430, 0)
	scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(scroll)

	items_container = VBoxContainer.new()
	items_container.size_flags_horizontal = SIZE_EXPAND_FILL
	items_container.add_theme_constant_override("separation", 8)
	scroll.add_child(items_container)

	# --- DROITE : PANNEAU DE DÉTAIL & ACTION ---
	var detail_panel = PanelContainer.new()
	detail_panel.custom_minimum_size = Vector2(300, 0)
	detail_panel.size_flags_vertical = SIZE_EXPAND_FILL
	
	var dp_box = StyleBoxFlat.new()
	dp_box.bg_color = Color("#0b1426")
	dp_box.border_color = Color("#1e3a5f")
	dp_box.set_border_width_all(1)
	dp_box.set_corner_radius_all(6)
	dp_box.content_margin_left = 12
	dp_box.content_margin_right = 12
	dp_box.content_margin_top = 12
	dp_box.content_margin_bottom = 12
	detail_panel.add_theme_stylebox_override("panel", dp_box)
	split.add_child(detail_panel)

	var dp_vbox = VBoxContainer.new()
	dp_vbox.add_theme_constant_override("separation", 10)
	detail_panel.add_child(dp_vbox)

	# Grand aperçu
	preview_rect = TextureRect.new()
	preview_rect.custom_minimum_size = Vector2(276, 155)
	preview_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	dp_vbox.add_child(preview_rect)

	# Titre & Rareté
	detail_title = Label.new()
	detail_title.add_theme_color_override("font_color", Color("#f8fafc"))
	detail_title.add_theme_font_override("font", load("res://assets/fonts/Audiowide.ttf"))
	detail_title.add_theme_font_size_override("font_size", 14)
	detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD
	dp_vbox.add_child(detail_title)

	detail_rarity = Label.new()
	detail_rarity.add_theme_font_override("font", load("res://assets/fonts/ShareTechMono.ttf"))
	detail_rarity.add_theme_font_size_override("font_size", 11)
	dp_vbox.add_child(detail_rarity)

	var sep = HSeparator.new()
	dp_vbox.add_child(sep)

	# Description
	detail_desc = Label.new()
	detail_desc.add_theme_color_override("font_color", Color("#94a3b8"))
	detail_desc.add_theme_font_override("font", load("res://assets/fonts/ShareTechMono.ttf"))
	detail_desc.add_theme_font_size_override("font_size", 11)
	detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	detail_desc.size_flags_vertical = SIZE_EXPAND_FILL
	dp_vbox.add_child(detail_desc)

	# Bouton d'action (Acheter / Appliquer)
	action_button = Button.new()
	action_button.custom_minimum_size = Vector2(0, 40)
	action_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	action_button.add_theme_font_override("font", load("res://assets/fonts/ShareTechMono.ttf"))
	action_button.add_theme_font_size_override("font_size", 13)
	action_button.pressed.connect(_on_action_button_pressed)
	dp_vbox.add_child(action_button)

	populate_catalog()

func populate_catalog() -> void:
	for child in items_container.get_children():
		child.queue_free()

	for i in range(WALLPAPERS.size()):
		var item = WALLPAPERS[i]
		var card = create_wallpaper_card(item, i)
		items_container.add_child(card)

func create_wallpaper_card(item: Dictionary, index: int) -> Control:
	var btn = Button.new()
	btn.custom_minimum_size = Vector2(0, 68)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	
	var is_unlocked = ProfileManager.is_wallpaper_unlocked(item["path"]) or item["price"] == 0
	var is_active = ProfileManager.get_active_wallpaper() == item["path"]
	var is_selected = (index == selected_index)

	# Styles visuels selon sélection
	var style_normal = StyleBoxFlat.new()
	style_normal.bg_color = Color("#111e38") if is_selected else Color("#0d1628")
	style_normal.border_color = Color("#38bdf8") if is_selected else Color("#1e293b")
	style_normal.set_border_width_all(2 if is_selected else 1)
	style_normal.set_corner_radius_all(6)
	style_normal.content_margin_left = 6
	style_normal.content_margin_right = 10
	style_normal.content_margin_top = 6
	style_normal.content_margin_bottom = 6

	var style_hover = StyleBoxFlat.new()
	style_hover.bg_color = Color("#172647")
	style_hover.border_color = Color("#67e8f9")
	style_hover.set_border_width_all(1)
	style_hover.set_corner_radius_all(6)
	style_hover.content_margin_left = 6
	style_hover.content_margin_right = 10
	style_hover.content_margin_top = 6
	style_hover.content_margin_bottom = 6

	btn.add_theme_stylebox_override("normal", style_normal)
	btn.add_theme_stylebox_override("hover", style_hover)
	btn.add_theme_stylebox_override("pressed", style_normal)
	btn.add_theme_stylebox_override("focus", style_normal)

	var hbox = HBoxContainer.new()
	hbox.mouse_filter = MOUSE_FILTER_IGNORE
	hbox.set_anchors_preset(PRESET_FULL_RECT)
	hbox.add_theme_constant_override("separation", 10)
	btn.add_child(hbox)

	# Miniature
	var thumb = TextureRect.new()
	thumb.custom_minimum_size = Vector2(96, 54)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb.mouse_filter = MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(item["path"]):
		thumb.texture = load(item["path"])
	hbox.add_child(thumb)

	# Infos texte
	var vbox = VBoxContainer.new()
	vbox.mouse_filter = MOUSE_FILTER_IGNORE
	vbox.size_flags_horizontal = SIZE_EXPAND_FILL
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 2)
	hbox.add_child(vbox)

	var title_lbl = Label.new()
	title_lbl.text = item["name"]
	title_lbl.add_theme_font_override("font", load("res://assets/fonts/Audiowide.ttf"))
	title_lbl.add_theme_font_size_override("font_size", 12)
	title_lbl.add_theme_color_override("font_color", Color("#e2e8f0"))
	title_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	vbox.add_child(title_lbl)

	var rarity_lbl = Label.new()
	rarity_lbl.text = "◆ " + item["rarity"]
	rarity_lbl.add_theme_font_override("font", load("res://assets/fonts/ShareTechMono.ttf"))
	rarity_lbl.add_theme_font_size_override("font_size", 10)
	rarity_lbl.add_theme_color_override("font_color", Color(item["rarity_color"]))
	rarity_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	vbox.add_child(rarity_lbl)

	# Badge de statut (Actif / Possédé / Prix)
	var badge = Label.new()
	badge.mouse_filter = MOUSE_FILTER_IGNORE
	badge.add_theme_font_override("font", load("res://assets/fonts/ShareTechMono.ttf"))
	badge.add_theme_font_size_override("font_size", 11)
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	
	if is_active:
		badge.text = "✔ ACTIF"
		badge.add_theme_color_override("font_color", Color("#22c55e"))
	elif is_unlocked:
		badge.text = "ACQUIS"
		badge.add_theme_color_override("font_color", Color("#38bdf8"))
	else:
		badge.text = str(item["price"]) + " 💰"
		badge.add_theme_color_override("font_color", Color("#ffd700"))
	hbox.add_child(badge)

	btn.pressed.connect(func():
		select_wallpaper(index)
	)

	return btn

func refresh_catalog_cards() -> void:
	populate_catalog()

func select_wallpaper(index: int) -> void:
	selected_index = index
	update_detail_panel()
	populate_catalog()

func update_detail_panel() -> void:
	if selected_index < 0 or selected_index >= WALLPAPERS.size():
		return
	var item = WALLPAPERS[selected_index]

	if ResourceLoader.exists(item["path"]):
		preview_rect.texture = load(item["path"])
	detail_title.text = item["name"]
	detail_rarity.text = "★ RARETÉ : " + item["rarity"]
	detail_rarity.add_theme_color_override("font_color", Color(item["rarity_color"]))
	detail_desc.text = item["desc"]

	var is_unlocked = ProfileManager.is_wallpaper_unlocked(item["path"]) or item["price"] == 0
	var is_active = ProfileManager.get_active_wallpaper() == item["path"]
	var credits = ProfileManager.get_credits()

	if is_active:
		action_button.text = "✔ FOND D'ÉCRAN ACTIF"
		action_button.disabled = true
		apply_button_style(action_button, Color("#0f3822"), Color("#22c55e"), Color("#4ade80"))
	elif is_unlocked:
		action_button.text = "APPLIQUER SUR LE BUREAU"
		action_button.disabled = false
		apply_button_style(action_button, Color("#0c2f54"), Color("#0284c7"), Color("#38bdf8"))
	else:
		if credits >= item["price"]:
			action_button.text = "ACHETER (💰 " + str(item["price"]) + " PIÈCES)"
			action_button.disabled = false
			apply_button_style(action_button, Color("#3a2a07"), Color("#d97706"), Color("#ffd700"))
		else:
			action_button.text = "PIÈCES INSUFFISANTES (" + str(item["price"]) + " 💰)"
			action_button.disabled = true
			apply_button_style(action_button, Color("#1f1414"), Color("#7f1d1d"), Color("#94a3b8"))

func apply_button_style(btn: Button, bg_color: Color, border_color: Color, text_color: Color) -> void:
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_stylebox_override("disabled", sb)
	btn.add_theme_color_override("font_color", text_color)
	btn.add_theme_color_override("font_disabled_color", text_color.darkened(0.3))

func _on_action_button_pressed() -> void:
	if selected_index < 0 or selected_index >= WALLPAPERS.size():
		return
	var item = WALLPAPERS[selected_index]
	var is_unlocked = ProfileManager.is_wallpaper_unlocked(item["path"]) or item["price"] == 0

	if is_unlocked:
		# Appliquer
		ProfileManager.set_active_wallpaper(item["path"])
		AudioManager.play_sfx("menu_navigate", 0.05)
		update_detail_panel()
		populate_catalog()
	else:
		# Acheter
		if ProfileManager.spend_credits(item["price"]):
			ProfileManager.unlock_wallpaper(item["path"])
			ProfileManager.set_active_wallpaper(item["path"])
			AudioManager.play_sfx("jackpot", 0.05, 5)
			update_credits_display()
			update_detail_panel()
			populate_catalog()
		else:
			AudioManager.play_sfx("wrong_letter", 0.05)

func _on_titlebar_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.is_pressed():
			is_dragging = true
			drag_offset = get_global_mouse_position() - position
		else:
			is_dragging = false
	elif event is InputEventMouseMotion and is_dragging:
		position = get_global_mouse_position() - drag_offset

func close_window() -> void:
	AudioManager.play_sfx("open_close_file_folder", 0.05)
	window_closed.emit()
	queue_free()
