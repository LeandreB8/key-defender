extends Node

signal language_changed(new_lang: String)

var current_language: String = "fr"

var word_pools: Dictionary = {
	1: [],
	2: [],
	3: [],
	4: []
}

var active_words: Array[String] = []

func _ready() -> void:
	load_language("fr")
	call_deferred("_init_from_profile")

func _init_from_profile() -> void:
	var pm = get_node_or_null("/root/ProfileManager") if is_inside_tree() else null
	if pm and pm.has_method("get_word_language"):
		load_language(pm.get_word_language())

func load_language(lang: String) -> void:
	if lang != "fr" and lang != "en":
		lang = "fr"
	current_language = lang
	
	for level in range(1, 5):
		word_pools[level].clear()
		var lang_path = "res://data/words/%s/level_%d.txt" % [lang, level]
		if FileAccess.file_exists(lang_path):
			load_words(level, lang_path)
		else:
			var fallback_path = "res://data/words/level_%d.txt" % level
			load_words(level, fallback_path)
			
	reset()
	language_changed.emit(current_language)

func load_words(level: int, path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var file = FileAccess.open(path, FileAccess.READ)
	while not file.eof_reached():
		var word = file.get_line().strip_edges().to_lower()
		if word != "" and not word_pools[level].has(word):
			word_pools[level].append(word)

# Tire un mot aléatoire en évitant les doublons et les conflits de première lettre
func get_unique_word(level: int) -> String:
	level = clampi(level, 1, 4)
	var pool: Array = word_pools[level].duplicate()
	pool.shuffle()
	
	for candidate in pool:
		if not is_word_or_initial_active(candidate):
			active_words.append(candidate)
			return candidate
			
	# Si toutes les initiales sont prises, on autorise l'initiale mais pas le mot complet
	for candidate in pool:
		if not active_words.has(candidate):
			active_words.append(candidate)
			return candidate
			
	if not pool.is_empty():
		return pool.pick_random()
		
	return "mot" if current_language == "fr" else "word"

func is_word_or_initial_active(word: String) -> bool:
	if word.is_empty():
		return true
	if active_words.has(word):
		return true
	var first_char = word[0]
	for active in active_words:
		if active.length() > 0 and TypingManager.chars_match(active[0], first_char):
			return true
	return false

func release_word(word: String) -> void:
	active_words.erase(word.to_lower())

func reset() -> void:
	active_words.clear()
