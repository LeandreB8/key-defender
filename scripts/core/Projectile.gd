extends Node2D
class_name Projectile

var target: Enemy
var type: int
var level: int = 1
var speed: float = 450.0

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	z_index = 40
	if sprite.texture == null:
		sprite.texture = generate_temp_icon(type)
		sprite.scale = Vector2(1.5, 1.5)

func _process(delta: float) -> void:
	if not is_instance_valid(target) or target.is_queued_for_deletion():
		queue_free()
		return

	var direction = (target.global_position - global_position).normalized()
	global_position += direction * speed * delta
	rotation += 12.0 * delta

	if global_position.distance_to(target.global_position) < 12.0:
		apply_effect_and_die()

func apply_effect_and_die() -> void:
	match type:
		0: # FROST
			var slow_factor = max(0.3, 0.6 - (level * 0.05))
			target.apply_slow(slow_factor, 2.0)
			AudioManager.play_sfx("freeze")
		1: # BOUNTY
			var mult = 1.5 + (level * 0.25)
			target.apply_bounty(mult, 2.5)
			AudioManager.play_sfx("jackpot")
		3: # PUSH
			target.apply_pushback(40.0 + (level * 15.0))
			AudioManager.play_sfx("compressed_air")

	queue_free()

func generate_temp_icon(proj_type: int) -> ImageTexture:
	var size = 16
	var img = Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	match proj_type:
		0: # Flocon (croix en cyan)
			var col = Color("#38bdf8")
			var half = int(size / 2.0) # Résout le warning de division
			for i in range(size):
				img.set_pixel(i, half, col)
				img.set_pixel(half, i, col)
				img.set_pixel(i, i, col)
				img.set_pixel(i, size - 1 - i, col)
		1: # Pièce (disque doré)
			var col = Color("#eab308")
			var center = Vector2(size / 2.0, size / 2.0)
			for x in range(size):
				for y in range(size):
					if (Vector2(x, y) - center).length() <= 6.0:
						img.set_pixel(x, y, col)
		3: # Vent (lignes claires horizontales décalées)
			var col = Color("#f1f5f9")
			for x in range(2, 14):
				img.set_pixel(x, 4, col)
				img.set_pixel(x, 8, col)
				img.set_pixel(x, 12, col)

	return ImageTexture.create_from_image(img)
