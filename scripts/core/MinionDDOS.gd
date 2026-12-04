extends Enemy
class_name MinionDDOS

const PACKET_WORDS: Array[String] = [
	"cle", "bit", "bug", "web", "mot", "son", "jeu", "mur", "feu",
	"net", "dos", "bus", "ram", "cpu", "ping", "byte", "zone", "bloc",
	"flux", "port", "code", "syn", "ack", "udp", "tcp"
]

func _init() -> void:
	base_speed = 175.0
	speed = 175.0
	base_gold = 4
	damage = 1

func _ready() -> void:
	setup_visuals()
	setup_status_overlay()
	
	if full_word == "":
		var chosen = ""
		var candidates = PACKET_WORDS.duplicate()
		candidates.shuffle()
		for w in candidates:
			if not WordBank.is_word_or_initial_active(w):
				chosen = w
				break
		if chosen == "":
			chosen = WordBank.get_unique_word(1)
		else:
			WordBank.active_words.append(chosen)
		set_word(chosen)

func reach_end() -> void:
	WordBank.release_word(full_word)
	GameManager.take_damage(damage)
	AudioManager.play_sfx("wrong_letter", 0.2, -4.0)
	queue_free()

func setup_visuals() -> void:
	if not visual_sprite:
		return
	visual_sprite.texture = preload("res://assets/sprites/enemies/minion_ddos.png")
	visual_sprite.scale = Vector2(0.055, 0.055)
	
	# Rapide battement d'ailes / vibrations d'overclocking
	var tw = create_tween().set_loops()
	tw.tween_property(visual_sprite, "scale", Vector2(0.058, 0.050), 0.08).set_trans(Tween.TRANS_SINE)
	tw.tween_property(visual_sprite, "scale", Vector2(0.050, 0.058), 0.08).set_trans(Tween.TRANS_SINE)
