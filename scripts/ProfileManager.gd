extends Node

signal credits_changed(new_amount: int)
signal wallpaper_changed(new_path: String)

const SAVE_PATH: String = "user://profile.save"

var profile_data: Dictionary = {
	"username": "ROOT_USER",
	"credits": 0,
	"unlocked_wallpapers": ["res://playerData/fond_d_ecran.jpg"],
	"active_wallpaper": "res://playerData/fond_d_ecran.jpg",
	"window_mode": "borderless",
	"word_language": "fr",
	"levels": {}
}

var last_earned_credits: int = 0

const LEVEL_TARGETS: Dictionary = {
	"1.1_virus.exe": {"time": 120.0, "accuracy": 95.0, "hp": 100},
	"1.2_trojan.exe": {"time": 150.0, "accuracy": 95.0, "hp": 100},
	"1.3_ransom.exe": {"time": 160.0, "accuracy": 95.0, "hp": 100},
	"1.4_total.exe": {"time": 180.0, "accuracy": 95.0, "hp": 100},
	"2.1_dual_path.exe": {"time": 180.0, "accuracy": 95.0, "hp": 100},
	"2.2_tri_path.exe": {"time": 200.0, "accuracy": 95.0, "hp": 100},
	"3.1_kernel_panic.exe": {"time": 240.0, "accuracy": 95.0, "hp": 100},
	"3.2_botnet_overload.exe": {"time": 240.0, "accuracy": 95.0, "hp": 100},
	"3.3_zero_hour.exe": {"time": 270.0, "accuracy": 95.0, "hp": 100}
}

func _ready() -> void:
	load_profile()
	var mode = get_window_mode()
	if mode != "borderless":
		call_deferred("apply_window_mode", mode)
	var lang = get_word_language()
	var wb = get_node_or_null("/root/WordBank") if is_inside_tree() else null
	if wb and wb.has_method("load_language"):
		wb.load_language(lang)

func get_word_language() -> String:
	return profile_data.get("word_language", "fr")

func set_word_language(lang: String) -> void:
	if lang != "fr" and lang != "en":
		lang = "fr"
	profile_data["word_language"] = lang
	save_profile()
	var wb = get_node_or_null("/root/WordBank") if is_inside_tree() else null
	if wb and wb.has_method("load_language"):
		wb.load_language(lang)

func get_window_mode() -> String:
	return profile_data.get("window_mode", "borderless")

func set_window_mode(mode: String) -> void:
	profile_data["window_mode"] = mode
	save_profile()
	apply_window_mode(mode)

func apply_window_mode(mode: String) -> void:
	match mode:
		"borderless":
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		"windowed":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			var screen_size = DisplayServer.screen_get_size()
			var win_size = Vector2i(1152, 648)
			DisplayServer.window_set_size(win_size)
			var pos_x = max(0, (screen_size.x - win_size.x) / 2)
			var pos_y = max(0, (screen_size.y - win_size.y) / 2)
			DisplayServer.window_set_position(Vector2i(pos_x, pos_y))
		"small":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			var screen_size = DisplayServer.screen_get_size()
			var win_size = Vector2i(960, 540)
			DisplayServer.window_set_size(win_size)
			var pos_x = max(0, (screen_size.x - win_size.x) / 2)
			var pos_y = max(0, (screen_size.y - win_size.y) / 2)
			DisplayServer.window_set_position(Vector2i(pos_x, pos_y))

func get_credits() -> int:
	return profile_data.get("credits", 0)

func add_credits(amount: int) -> void:
	if amount <= 0:
		return
	profile_data["credits"] = get_credits() + amount
	save_profile()
	credits_changed.emit(profile_data["credits"])

func set_credits(amount: int) -> void:
	profile_data["credits"] = max(0, amount)
	save_profile()
	credits_changed.emit(profile_data["credits"])

func reset_all_data() -> void:
	var cur_win_mode = get_window_mode()
	var cur_word_lang = get_word_language()
	profile_data = {
		"username": "ROOT_USER",
		"credits": 0,
		"unlocked_wallpapers": ["res://playerData/fond_d_ecran.jpg"],
		"active_wallpaper": "res://playerData/fond_d_ecran.jpg",
		"window_mode": cur_win_mode,
		"word_language": cur_word_lang,
		"levels": {},
		"benchmark": {
			"best_waves": 0,
			"best_time": 0.0,
			"total_runs": 0
		}
	}
	save_profile()
	credits_changed.emit(0)
	wallpaper_changed.emit("res://playerData/fond_d_ecran.jpg")
	var wb = get_node_or_null("/root/WordBank") if is_inside_tree() else null
	if wb and wb.has_method("load_language"):
		wb.load_language(cur_word_lang)

func spend_credits(amount: int) -> bool:
	if amount <= 0:
		return false
	if get_credits() >= amount:
		profile_data["credits"] = get_credits() - amount
		save_profile()
		credits_changed.emit(profile_data["credits"])
		return true
	return false

func get_active_wallpaper() -> String:
	return profile_data.get("active_wallpaper", "res://playerData/fond_d_ecran.jpg")

func set_active_wallpaper(path: String) -> void:
	profile_data["active_wallpaper"] = path
	save_profile()
	wallpaper_changed.emit(path)

func unlock_wallpaper(path: String) -> void:
	var unlocked = profile_data.get("unlocked_wallpapers", [])
	if not unlocked.has(path):
		unlocked.append(path)
		profile_data["unlocked_wallpapers"] = unlocked
		save_profile()

func is_wallpaper_unlocked(path: String) -> bool:
	var unlocked = profile_data.get("unlocked_wallpapers", [])
	return unlocked.has(path)

func calculate_score(time_spent: float, accuracy: float, hp_pct: int, stars_unlocked: int, target_time: float) -> int:
	var time_bonus = maxf(0.0, (target_time - time_spent) * 35.0)
	var score = int(2500.0 + (accuracy * 35.0) + (float(hp_pct) * 25.0) + time_bonus + (stars_unlocked * 500.0))
	return max(0, score)

func get_level_data(level_id: String) -> Dictionary:
	if profile_data["levels"].has(level_id):
		var d = profile_data["levels"][level_id]
		# Rétrocompatibilité : calculer le meilleur score si absent pour une partie déjà gagnée
		if not d.has("best_score") or d["best_score"] == 0:
			if d.get("stars", [false])[0] == true:
				var targets = LEVEL_TARGETS.get(level_id, {"time": 180.0, "accuracy": 95.0, "hp": 100})
				var s_count = d.get("stars", []).count(true)
				d["best_score"] = calculate_score(d.get("best_time", 9999.0), d.get("best_acc", 0.0), d.get("best_hp", 0), s_count, targets["time"])
		return d
	return {
		"stars": [false, false, false, false],
		"best_time": 9999.0,
		"best_acc": 0.0,
		"best_hp": 0,
		"best_score": 0
	}

func submit_run(level_id: String, won: bool, time_spent: float, accuracy: float, remaining_hp_pct: int) -> Array:
	if not profile_data["levels"].has(level_id):
		profile_data["levels"][level_id] = {
			"stars": [false, false, false, false],
			"best_time": 9999.0,
			"best_acc": 0.0,
			"best_hp": 0,
			"best_score": 0
		}
	
	var data = profile_data["levels"][level_id]
	var targets = LEVEL_TARGETS.get(level_id, {"time": 180.0, "accuracy": 95.0, "hp": 100})
	
	if won:
		data["stars"][0] = true
	if won and accuracy >= targets["accuracy"]:
		data["stars"][1] = true
	if won and remaining_hp_pct >= targets["hp"]:
		data["stars"][2] = true
	if won and time_spent <= targets["time"]:
		data["stars"][3] = true

	if won:
		data["best_time"] = min(data.get("best_time", 9999.0), time_spent)
		data["best_acc"] = max(data.get("best_acc", 0.0), accuracy)
		data["best_hp"] = max(data.get("best_hp", 0), remaining_hp_pct)
		var star_count = data["stars"].count(true)
		var run_score = calculate_score(time_spent, accuracy, remaining_hp_pct, star_count, targets["time"])
		data["best_score"] = max(data.get("best_score", 0), run_score)
		
		# Gain de pièces persistant pour la customisation PC
		var earned_credits = 50 + (star_count * 25)
		if accuracy >= 95.0:
			earned_credits += 20
		last_earned_credits = earned_credits
		add_credits(earned_credits)
	else:
		last_earned_credits = 0
	
	save_profile()
	return data["stars"]

func submit_benchmark_run(waves_survived: int, time_spent: float) -> int:
	var earned_credits = max(10, (waves_survived * 35) + int(time_spent * 0.35))
	last_earned_credits = earned_credits
	add_credits(earned_credits)
	
	if not profile_data.has("benchmark"):
		profile_data["benchmark"] = {
			"best_waves": 0,
			"best_time": 0.0,
			"total_runs": 0
		}
	
	var bm = profile_data["benchmark"]
	bm["total_runs"] = bm.get("total_runs", 0) + 1
	bm["best_waves"] = max(bm.get("best_waves", 0), waves_survived)
	bm["best_time"] = max(bm.get("best_time", 0.0), time_spent)
	save_profile()
	
	return earned_credits

func get_benchmark_data() -> Dictionary:
	return profile_data.get("benchmark", {
		"best_waves": 0,
		"best_time": 0.0,
		"total_runs": 0
	})

func get_total_stars() -> int:
	var total: int = 0
	for lvl in profile_data["levels"].values():
		for star in lvl.get("stars", []):
			if star == true:
				total += 1
	return total

func save_profile() -> void:
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		var json_str = JSON.stringify(profile_data, "\t")
		file.store_string(json_str)
		file.close()

func load_profile() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file:
		var json = JSON.new()
		var parse_result = json.parse(file.get_as_text())
		file.close()
		if parse_result == OK and json.data is Dictionary:
			profile_data = json.data
			if not profile_data.has("credits"):
				profile_data["credits"] = 0
			if not profile_data.has("unlocked_wallpapers"):
				profile_data["unlocked_wallpapers"] = ["res://playerData/fond_d_ecran.jpg"]
			if not profile_data.has("active_wallpaper"):
				profile_data["active_wallpaper"] = "res://playerData/fond_d_ecran.jpg"
			if not profile_data.has("levels"):
				profile_data["levels"] = {}
			if not profile_data.has("word_language"):
				profile_data["word_language"] = "fr"
