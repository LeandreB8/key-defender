extends Control

var panel: PanelContainer
var title: Label
var status: Label
var prompt: Label

func _ready() -> void:
	visible = false
	build_ui()

func build_ui() -> void:
	set_anchors_preset(PRESET_FULL_RECT)

	# 1. Voile sombre semi-transparent
	var dimmer = ColorRect.new()
	dimmer.set_anchors_preset(PRESET_FULL_RECT)
	dimmer.color = Color(0.02, 0.04, 0.08, 0.85)
	add_child(dimmer)

	# 2. Centrage
	var center = CenterContainer.new()
	center.set_anchors_preset(PRESET_FULL_RECT)
	add_child(center)

	# 3. Panneau principal
	panel = PanelContainer.new()
	var box = StyleBoxFlat.new()
	box.bg_color = Color("#0b1329")
	box.border_color = Color("#38bdf8")
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	box.shadow_color = Color("#38bdf840")
	box.shadow_size = 14
	panel.add_theme_stylebox_override("panel", box)
	center.add_child(panel)

	# 4. Marges
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_top", 32)
	margin.add_theme_constant_override("margin_bottom", 32)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
	panel.add_child(margin)

	# 5. Conteneur vertical
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	margin.add_child(vbox)

	title = Label.new()
	title.text = "CORRUPTION PURGÉE // SYSTÈME SÉCURISÉ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.modulate = Color("#38bdf8")
	vbox.add_child(title)

	var sep = HSeparator.new()
	vbox.add_child(sep)

	status = Label.new()
	status.text = "10/10 vagues neutralisées.\nIntégrité du processeur préservée."
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.modulate = Color("#cbd5e1")
	vbox.add_child(status)

	prompt = Label.new()
	prompt.text = "> APPUYEZ SUR [ENTRÉE] POUR RETOURNER AU TERMINAL <"
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.modulate = Color("#22c55e")
	vbox.add_child(prompt)

	# Clignotement
	var tw = create_tween().set_loops()
	tw.tween_property(prompt, "modulate:a", 0.3, 0.6)
	tw.tween_property(prompt, "modulate:a", 1.0, 0.6)

func display(time_spent: float = 0.0, accuracy: float = 0.0, hp_pct: int = 0, score: int = 0, stars: Array = [], credits_earned: int = 0) -> void:
	if score > 0 or accuracy > 0.0:
		var stars_str = ""
		for s in stars:
			stars_str += "★ " if s else "☆ "
		
		var total_sec = int(time_spent)
		var mins: int = floori(float(total_sec) / 60.0)
		var secs: int = total_sec % 60
		var time_str = "%dm %02ds" % [mins, secs] if total_sec >= 60 else "%.1fs" % time_spent
		
		var credits_str = ""
		if credits_earned > 0:
			credits_str = "\n💰 +%d Pièces de Cyber-Défense obtenues !" % credits_earned
		
		status.text = "10/10 vagues neutralisées.\n" + \
			"Temps : %s  |  Précision : %.1f%%  |  CPU : %d%%\n" % [time_str, accuracy, hp_pct] + \
			"Score : %s pts  |  Directives : %s%s" % [str(score), stars_str.strip_edges(), credits_str]
	else:
		status.text = "10/10 vagues neutralisées.\nIntégrité du processeur préservée."

	visible = true
	modulate.a = 0.0
	var tw = create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.4)

func display_benchmark(waves_survived: int, time_spent: float, credits_earned: int) -> void:
	title.text = "BENCHMARK TERMINÉ // SURVIE DU SYSTÈME"
	title.modulate = Color("#38bdf8")
	
	var total_sec = int(time_spent)
	var mins: int = floori(float(total_sec) / 60.0)
	var secs: int = total_sec % 60
	var time_str = "%dm %02ds" % [mins, secs] if mins > 0 else "%ds" % secs
	
	var bm_data = ProfileManager.get_benchmark_data()
	var best_waves = bm_data.get("best_waves", waves_survived)
	
	status.text = "Vagues neutralisées : %d  (Record : %d vagues)\n" % [waves_survived, best_waves] + \
		"Temps de calcul : %s\n\n" % time_str + \
		"💰 +%d Pièces de Cyber-Défense créditées !" % credits_earned
		
	prompt.text = "> APPUYEZ SUR [ENTRÉE] POUR RETOURNER AU BUREAU <"
	visible = true
	modulate.a = 0.0
	var tw = create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.3)
