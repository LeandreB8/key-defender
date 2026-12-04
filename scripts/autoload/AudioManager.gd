extends Node

const SOUNDS = {
	"correct_letter": preload("res://assets/audio/correct_letter.mp3"),
	"wrong_letter": preload("res://assets/audio/wrong_letter.mp3"),
	"correct_word": preload("res://assets/audio/correct_word.mp3"),
	"coin": preload("res://assets/audio/coin.mp3"),
	"spend": preload("res://assets/audio/spend.mp3"),
	"combat_switch": preload("res://assets/audio/combat_switch.mp3"),
	"construction_switch": preload("res://assets/audio/construction_switch.mp3"),
	"new_wave": preload("res://assets/audio/new_wave.mp3"),
	"wave_victory": preload("res://assets/audio/wave_victory.mp3"),
	"zap": preload("res://assets/audio/zap.mp3"),
	"freeze": preload("res://assets/audio/freeze.mp3"),
	"jackpot": preload("res://assets/audio/jackpot.mp3"),
	"compressed_air": preload("res://assets/audio/compressed_air.mp3"),
	"virus_hit": preload("res://assets/audio/virus_hit.mp3"),
	"trojan_horse_damage": preload("res://assets/audio/trojan_horse_damage.mp3"),
	"alarme": preload("res://assets/audio/alarme.mp3"),
	"waittime": preload("res://assets/audio/waittime.mp3"),
	"menu_navigate": preload("res://assets/audio/menu_navigate.mp3"),
	"open_close_file_folder": preload("res://assets/audio/open_close_file_folder.mp3"),
	"move_slider": preload("res://assets/audio/move_slider.mp3"),
	"boss_spawn": preload("res://assets/audio/boss_spawn.wav"),
	"boss_defeat": preload("res://assets/audio/boss_defeat.wav"),
	"boss_hit": preload("res://assets/audio/boss_hit.wav"),
	"shield_down": preload("res://assets/audio/shield_down.wav"),
	"shield_up": preload("res://assets/audio/shield_up.wav"),
	"packet_spawn": preload("res://assets/audio/packet_spawn.wav")
}

const MUSICS = {
	"combat": preload("res://assets/audio/combat_music.wav"),
	"waittime": preload("res://assets/audio/waittime_music.wav"),
	"menu": preload("res://assets/audio/menu_music.wav")
}

var music_player: AudioStreamPlayer

var timer_loop_player: AudioStreamPlayer

func _ready() -> void:
	# Lecteur pour la musique
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Music"
	add_child(music_player)

	# Lecteur dédié pour le minuteur en boucle
	timer_loop_player = AudioStreamPlayer.new()
	timer_loop_player.bus = "SFX"
	if SOUNDS.has("waittime"):
		timer_loop_player.stream = SOUNDS["waittime"]
	add_child(timer_loop_player)
	
	# Relance automatiquement le son dès qu'il se termine
	timer_loop_player.finished.connect(func():
		if timer_loop_player.playing == false and timer_loop_player.stream != null:
			timer_loop_player.play()
	)

# Déclenche un son court avec une légère variation de pitch pour éviter l'effet robotique
func play_sfx(sound_name: String, pitch_rand: float = 0.05, volume_db: float = 0.0) -> void:
	if not SOUNDS.has(sound_name):
		return

	var player = AudioStreamPlayer.new()
	player.stream = SOUNDS[sound_name]
	player.bus = "Master"
	player.volume_db = volume_db
	if pitch_rand > 0.0:
		player.pitch_scale = randf_range(1.0 - pitch_rand, 1.0 + pitch_rand)

	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)

# Joue une musique en fondu enchaîné simple
func play_music(music_key: String, volume_db: float = 0.0) -> void:
	if not MUSICS.has(music_key):
		return
	if music_player.stream == MUSICS[music_key] and music_player.playing:
		return

	music_player.stream = MUSICS[music_key]
	music_player.volume_db = volume_db
	music_player.play()
	
func start_timer_loop() -> void:
	if timer_loop_player and not timer_loop_player.playing:
		timer_loop_player.play()

func stop_timer_loop() -> void:
	if timer_loop_player and timer_loop_player.playing:
		timer_loop_player.stop()

func stop_music() -> void:
	if music_player and music_player.playing:
		music_player.stop()
