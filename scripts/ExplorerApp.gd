extends Control
class_name ExplorerApp

signal window_closed

var is_dragging: bool = false
var drag_offset: Vector2 = Vector2.ZERO

var window_panel: PanelContainer
var tree: Tree
var title_label: Label
var desc_label: RichTextLabel
var launch_button: Button
var launch_prompt: Label

# Conteneur dédié aux quêtes d'étoiles
var stars_container: VBoxContainer
var stars_row: HBoxContainer

var item_metadata: Dictionary = {}
var icons: Dictionary = {}
var current_level_file: String = ""
var last_selected_item: TreeItem = null

func _ready() -> void:
	custom_minimum_size = Vector2(760, 520)
	size = custom_minimum_size
	generate_system_icons()
	build_window_ui()
	setup_tree()
	
	tree.item_selected.connect(_on_item_selected)
	tree.item_activated.connect(_on_item_activated)
	launch_button.pressed.connect(_on_launch_button_pressed)
	
	if tree.get_root().get_first_child():
		tree.get_root().get_first_child().select(0)
		last_selected_item = tree.get_root().get_first_child()
		_on_item_selected()

func build_window_ui() -> void:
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

	# Barre de titre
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

	var win_title = Label.new()
	win_title.text = "Explorateur"
	win_title.size_flags_horizontal = SIZE_EXPAND_FILL
	win_title.modulate = Color("#38bdf8")
	tb_layout.add_child(win_title)

	var close_btn = Button.new()
	close_btn.text = " X "
	close_btn.flat = true
	close_btn.modulate = Color("#ef4444")
	close_btn.pressed.connect(close_window)
	tb_layout.add_child(close_btn)

	# Corps split
	var margin = MarginContainer.new()
	margin.size_flags_vertical = SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	layout.add_child(margin)

	var split = HSplitContainer.new()
	margin.add_child(split)

	# Panneau gauche
	tree = Tree.new()
	tree.custom_minimum_size.x = 260
	tree.size_flags_vertical = SIZE_EXPAND_FILL
	tree.hide_root = true
	split.add_child(tree)

	# Panneau droit
	var right_box = VBoxContainer.new()
	right_box.size_flags_horizontal = SIZE_EXPAND_FILL
	right_box.add_theme_constant_override("separation", 10)
	split.add_child(right_box)

	title_label = Label.new()
	title_label.modulate = Color("#38bdf8")
	right_box.add_child(title_label)

	var sep = HSeparator.new()
	right_box.add_child(sep)

	desc_label = RichTextLabel.new()
	desc_label.custom_minimum_size.y = 52
	desc_label.bbcode_enabled = true
	desc_label.modulate = Color("#cbd5e1")
	right_box.add_child(desc_label)

	# Bloc d'affichage des Quêtes / Étoiles
	stars_container = VBoxContainer.new()
	stars_container.size_flags_vertical = SIZE_EXPAND_FILL
	stars_container.add_theme_constant_override("separation", 6)
	right_box.add_child(stars_container)

	launch_prompt = Label.new()
	launch_prompt.modulate = Color("#64748b")
	right_box.add_child(launch_prompt)

	launch_button = Button.new()
	launch_button.text = "JOUER"
	launch_button.custom_minimum_size.y = 38
	launch_button.modulate = Color("#22c55e")
	right_box.add_child(launch_button)

func setup_tree() -> void:
	var root = tree.create_item()

	var dir_easy = create_dir("Niveaux Faciles", root, "Découvrez les bases de la défense au clavier.")
	create_file("1. Virus", dir_easy, "level", "Ennemis simples et rapides.", "1.1_virus.exe")
	create_file("2. Cheval de Troie", dir_easy, "level", "Ennemis plus lents mais très résistants.", "1.2_trojan.exe")
	create_file("3. Ransomware", dir_easy, "level", "Attention : s'il touche le processeur, il verrouille votre clavier !", "1.3_ransom.exe")
	create_file("4. Attaque Totale", dir_easy, "level", "Tous les types d'ennemis attaquent en même temps.", "1.4_total.exe")

	var dir_med = create_dir("Niveaux Moyens", root, "Plusieurs chemins d'accès à surveiller.")
	create_file("5. Deux Chemins", dir_med, "level", "Les ennemis arrivent par deux chemins différents.", "2.1_dual_path.exe")
	create_file("6. Trois Chemins", dir_med, "level", "Défendez trois chemins d'accès en même temps.", "2.2_tri_path.exe")

	var dir_hard = create_dir("Niveaux Difficiles", root, "Affrontez de redoutables Boss de cyber-attaque.")
	create_file("7. Boss Rootkit", dir_hard, "level", "Boss avec bouclier invulnérable en marche.\nTapez ses mots quand il s'arrête sans faire d'erreur !", "3.1_kernel_panic.exe")
	create_file("8. Boss Titan DDOS", dir_hard, "level", "Boss géant très résistant qui expulse des paquets ultra-rapides vers le processeur.", "3.2_botnet_overload.exe")
	create_file("9. Double Boss", dir_hard, "level", "Le défi ultime : Boss Rootkit à la vague 5 et Boss Titan DDOS à la vague 10 !", "3.3_zero_hour.exe")

	var dir_benchmark = create_dir("Mode Survie", root, "Testez votre endurance face à des vagues infinies.")
	create_file("Survie Infinie", dir_benchmark, "benchmark", "Survivez au maximum de vagues sans tours.\nChaque vague rapporte des pièces pour acheter des fonds d'écran !", "benchmark_infinite.exe")

func create_dir(dir_name: String, parent: TreeItem, desc: String) -> TreeItem:
	var item = tree.create_item(parent)
	item.set_text(0, dir_name)
	item.set_icon(0, icons["folder"])
	item.set_icon_modulate(0, Color("#38bdf8"))
	item.collapsed = false
	item_metadata[item] = {"type": "folder", "desc": desc}
	return item

func create_file(display_name: String, parent: TreeItem, type: String, desc: String, file_name: String = "") -> void:
	var item = tree.create_item(parent)
	item.set_text(0, display_name)
	item.set_icon(0, icons["exe"])
	item.set_icon_modulate(0, Color("#38bdf8") if type == "benchmark" else Color("#22c55e"))
	var actual_file = file_name if file_name != "" else display_name
	item_metadata[item] = {"type": type, "desc": desc, "file": actual_file}

func _on_item_selected() -> void:
	var selected = tree.get_selected()
	if not item_metadata.has(selected):
		return
		
	if last_selected_item != null and selected != last_selected_item:
		AudioManager.play_sfx("menu_navigate", 0.03)
	last_selected_item = selected
	
	var data = item_metadata[selected]
	title_label.text = selected.get_text(0)
	desc_label.text = data["desc"]
	
	var is_lvl = (data["type"] == "level" or data["type"] == "benchmark")
	launch_button.visible = is_lvl
	stars_container.visible = is_lvl
	
	if data["type"] == "benchmark":
		current_level_file = data["file"]
		launch_prompt.text = "> Mode survie prêt"
		launch_prompt.modulate = Color("#38bdf8")
		update_benchmark_ui()
	elif data["type"] == "level":
		current_level_file = data["file"]
		launch_prompt.text = "> Niveau prêt"
		launch_prompt.modulate = Color("#22c55e")
		update_stars_ui(current_level_file)
	else:
		launch_prompt.text = "> Sélectionnez un niveau à jouer"
		launch_prompt.modulate = Color("#64748b")

func update_benchmark_ui() -> void:
	for child in stars_container.get_children():
		child.queue_free()

	var bm_data = ProfileManager.get_benchmark_data()
	var best_waves: int = bm_data.get("best_waves", 0)
	var best_time: float = bm_data.get("best_time", 0.0)
	var total_runs: int = bm_data.get("total_runs", 0)

	var summary_row = HBoxContainer.new()
	summary_row.size_flags_horizontal = SIZE_EXPAND_FILL
	
	var mode_title = Label.new()
	mode_title.text = "⚡ PROTOCOLE DE SURVIE INFINI"
	mode_title.modulate = Color("#38bdf8")
	summary_row.add_child(mode_title)

	var spacer = Control.new()
	spacer.size_flags_horizontal = SIZE_EXPAND_FILL
	summary_row.add_child(spacer)

	var runs_badge = Label.new()
	runs_badge.text = "SESSIONS : %d" % total_runs
	runs_badge.modulate = Color("#94a3b8")
	summary_row.add_child(runs_badge)

	stars_container.add_child(summary_row)

	var card_waves = create_quest_card("Record de vagues", "Survie maximale sans fin", "%d vagues neutralisées" % best_waves if best_waves > 0 else "Aucune session", Color("#22c55e") if best_waves > 0 else Color("#64748b"), best_waves > 0)
	stars_container.add_child(card_waves)

	var card_time = create_quest_card("Endurance du système", "Temps de résistance", "%s de calcul" % format_time_display(best_time) if best_time > 0.0 else "Aucune session", Color("#38bdf8") if best_time > 0.0 else Color("#64748b"), best_time > 0.0)
	stars_container.add_child(card_time)

	var card_rewards = create_quest_card("Récompenses persistantes", "+35 pièces / vague + bonus temps", "Gains continus crédités", Color("#eab308"), true)
	stars_container.add_child(card_rewards)

	var card_rules = create_quest_card("Règles du protocole", "Frappe pure (Pas de tours)", "5s de pause entre les vagues", Color("#f43f5e"), true)
	stars_container.add_child(card_rules)

func update_stars_ui(level_id: String) -> void:
	for child in stars_container.get_children():
		child.queue_free()

	var lvl_data = ProfileManager.get_level_data(level_id)
	var stars: Array = lvl_data.get("stars", [false, false, false, false])
	var targets = ProfileManager.LEVEL_TARGETS.get(level_id, {"time": 180.0, "accuracy": 95.0, "hp": 100})
	var best_score: int = lvl_data.get("best_score", 0)
	var best_time: float = lvl_data.get("best_time", 9999.0)
	var best_acc: float = lvl_data.get("best_acc", 0.0)
	var best_hp: int = lvl_data.get("best_hp", 0)
	var has_played: bool = (stars[0] or best_acc > 0.0 or best_time < 9000.0)

	# 1. En-tête : Étoiles globales + Score record
	var summary_row = HBoxContainer.new()
	summary_row.size_flags_horizontal = SIZE_EXPAND_FILL
	
	var stars_text = ""
	for s in stars:
		stars_text += "★ " if s else "☆ "
	
	var big_stars = Label.new()
	big_stars.text = stars_text.strip_edges()
	big_stars.modulate = Color("#eab308")
	summary_row.add_child(big_stars)

	var count = stars.count(true)
	var count_lbl = Label.new()
	count_lbl.text = " (%d/4 DIRECTIVES)" % count
	count_lbl.modulate = Color("#94a3b8")
	summary_row.add_child(count_lbl)

	var spacer = Control.new()
	spacer.size_flags_horizontal = SIZE_EXPAND_FILL
	summary_row.add_child(spacer)

	var score_badge = Label.new()
	if best_score > 0:
		score_badge.text = "SCORE : " + format_number(best_score) + " PTS"
		score_badge.modulate = Color("#38bdf8")
	else:
		score_badge.text = "SCORE : —"
		score_badge.modulate = Color("#64748b")
	summary_row.add_child(score_badge)

	stars_container.add_child(summary_row)

	# 2. Données et cartes des 4 objectifs
	var victory_record_text = "PURGÉ" if stars[0] else "NON RÉALISÉ"
	var victory_record_color = Color("#22c55e") if stars[0] else Color("#64748b")
	var card_victory = create_quest_card("Secteur purgé (Victoire)", "10/10 vagues neutralisées", victory_record_text, victory_record_color, stars[0])
	stars_container.add_child(card_victory)

	var acc_target_str = "≥ %d%%" % int(targets["accuracy"])
	var acc_record_str = "Record : %.1f%%" % best_acc if best_acc > 0.0 else "Record : —"
	var acc_record_color = Color("#22c55e") if stars[1] else (Color("#f59e0b") if best_acc > 0.0 else Color("#64748b"))
	var card_acc = create_quest_card("Précision de frappe", acc_target_str, acc_record_str, acc_record_color, stars[1])
	stars_container.add_child(card_acc)

	var hp_target_val = int(targets["hp"])
	var hp_target_str = "%d%% PV (Sans dégâts)" % hp_target_val if hp_target_val == 100 else "≥ %d%% PV" % hp_target_val
	var hp_record_str = "Record : %d%% PV" % best_hp if has_played else "Record : —"
	var hp_record_color = Color("#22c55e") if stars[2] else (Color("#f59e0b") if has_played else Color("#64748b"))
	var card_hp = create_quest_card("Intégrité du processeur", hp_target_str, hp_record_str, hp_record_color, stars[2])
	stars_container.add_child(card_hp)

	var time_target_str = "< %s" % format_time_display(targets["time"])
	var time_record_str = "Record : %s" % format_time_display(best_time) if best_time < 9000.0 else "Record : —"
	var time_record_color = Color("#22c55e") if stars[3] else (Color("#f59e0b") if best_time < 9000.0 else Color("#64748b"))
	var card_time = create_quest_card("Vitesse d'intervention", time_target_str, time_record_str, time_record_color, stars[3])
	stars_container.add_child(card_time)

func create_quest_card(title_text: String, target_text: String, record_text: String, record_color: Color, is_done: bool) -> PanelContainer:
	var card = PanelContainer.new()
	var box = StyleBoxFlat.new()
	box.bg_color = Color("#0c1527") if is_done else Color("#080d19")
	box.border_color = Color("#22c55e55") if is_done else Color("#1e293b")
	box.set_border_width_all(1)
	box.set_corner_radius_all(4)
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 4
	box.content_margin_bottom = 4
	card.add_theme_stylebox_override("panel", box)

	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	card.add_child(v)

	# Ligne 1 : Étoile + Intitulé + Badge statut
	var top_row = HBoxContainer.new()
	top_row.size_flags_horizontal = SIZE_EXPAND_FILL

	var star_icon = Label.new()
	star_icon.text = "★ " if is_done else "☆ "
	star_icon.modulate = Color("#22c55e") if is_done else Color("#475569")
	top_row.add_child(star_icon)

	var title_lbl = Label.new()
	title_lbl.text = title_text
	title_lbl.modulate = Color("#f8fafc") if is_done else Color("#cbd5e1")
	top_row.add_child(title_lbl)

	var spacer = Control.new()
	spacer.size_flags_horizontal = SIZE_EXPAND_FILL
	top_row.add_child(spacer)

	var badge = Label.new()
	badge.text = "[VALIDÉ]" if is_done else "[EN COURS]"
	badge.modulate = Color("#22c55e") if is_done else Color("#64748b")
	badge.add_theme_font_size_override("font_size", 11)
	top_row.add_child(badge)
	v.add_child(top_row)

	# Ligne 2 : Objectif cible + Données score enregistrées
	var bot_row = HBoxContainer.new()
	bot_row.size_flags_horizontal = SIZE_EXPAND_FILL

	var target_lbl = Label.new()
	target_lbl.text = "Objectif : " + target_text
	target_lbl.modulate = Color("#64748b")
	target_lbl.add_theme_font_size_override("font_size", 12)
	bot_row.add_child(target_lbl)

	var bot_spacer = Control.new()
	bot_spacer.size_flags_horizontal = SIZE_EXPAND_FILL
	bot_row.add_child(bot_spacer)

	var record_lbl = Label.new()
	record_lbl.text = record_text
	record_lbl.modulate = record_color
	record_lbl.add_theme_font_size_override("font_size", 12)
	bot_row.add_child(record_lbl)
	v.add_child(bot_row)

	return card

func format_time_display(seconds: float) -> String:
	if seconds >= 9000.0 or seconds <= 0.0:
		return "—"
	var total_sec = int(seconds)
	var mins: int = floori(float(total_sec) / 60.0)
	var secs = total_sec % 60
	if mins > 0:
		return "%dm %02ds" % [mins, secs]
	else:
		return "%ds" % secs

func format_number(val: int) -> String:
	var s = str(val)
	var res = ""
	var count = 0
	for i in range(s.length() - 1, -1, -1):
		res = s[i] + res
		count += 1
		if count % 3 == 0 and i > 0:
			res = " " + res
	return res

func _on_item_activated() -> void:
	var selected = tree.get_selected()
	if not item_metadata.has(selected):
		return
	var data = item_metadata[selected]
	
	if data["type"] == "folder":
		selected.collapsed = !selected.collapsed
		AudioManager.play_sfx("open_close_file_folder", 0.04)
	elif data["type"] == "level" or data["type"] == "benchmark":
		current_level_file = data["file"]
		_on_launch_button_pressed()

func _on_launch_button_pressed() -> void:
	AudioManager.play_sfx("open_close_file_folder", 0.05)
	# On transmet l'id du niveau sélectionné à GameManager
	if GameManager:
		GameManager.current_level_name = current_level_file
	get_tree().change_scene_to_file("res://scenes/MainGame.tscn")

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

func generate_system_icons() -> void:
	icons["folder"] = make_icon_texture("folder")
	icons["exe"] = make_icon_texture("exe")

func make_icon_texture(kind: String) -> ImageTexture:
	var s = 16
	var img = Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c = Color.WHITE

	if kind == "folder":
		for x in range(2, 7): img.set_pixel(x, 2, c); img.set_pixel(x, 3, c)
		for x in range(2, 14): img.set_pixel(x, 4, c); img.set_pixel(x, 13, c)
		for y in range(4, 14): img.set_pixel(2, y, c); img.set_pixel(13, y, c)
	elif kind == "exe":
		for x in range(3, 13): img.set_pixel(x, 3, c); img.set_pixel(x, 12, c)
		for y in range(3, 13): img.set_pixel(3, y, c); img.set_pixel(12, y, c)
		for x in range(6, 10):
			for y in range(6, 10): img.set_pixel(x, y, c)

	return ImageTexture.create_from_image(img)
