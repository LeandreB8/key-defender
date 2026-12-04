extends Node2D
class_name Tower

enum TowerType { FROST, BOUNTY, STUN, PUSH }

@export var type: TowerType = TowerType.FROST
@export var action_interval: float = 1.5

@export var projectile_scene: PackedScene

@onready var timer: Timer = $ShootTimer
@onready var range_area: Area2D = $RangeArea
@onready var pivot: Node2D = $Pivot
@onready var head: Sprite2D = $Pivot/Head

var level: int = 1
var enemies_in_range: Array[Enemy] = []

var is_built: bool = false

const TEXTURES_HEAD = {
	TowerType.FROST: preload("res://assets/sprites/towers/tower_frost_head.png"),
	TowerType.BOUNTY: preload("res://assets/sprites/towers/tower_bounty_head.png"),
	TowerType.STUN: preload("res://assets/sprites/towers/tower_stun_head.png"),
	TowerType.PUSH: preload("res://assets/sprites/towers/tower_push_head.png")
}

var target

func _ready() -> void:
	timer.wait_time = action_interval
	timer.timeout.connect(_on_timer_timeout)
	range_area.area_entered.connect(_on_area_entered)
	range_area.area_exited.connect(_on_area_exited)
	apply_type_visuals()
	set_built(false)
	
func _process(_delta: float) ->void:
	if not is_built:
		return
		
	enemies_in_range = enemies_in_range.filter(func(e): return is_instance_valid(e) and not e.is_queued_for_deletion())
	if not enemies_in_range.is_empty():
		# Vise toujours l'ennemi le plus proche du CPU
		enemies_in_range.sort_custom(func(a, b): return a.progress_ratio > b.progress_ratio)
		target = enemies_in_range[0]
		pivot.look_at(target.global_position)
	else:
		target = null

func setup_type(new_type: TowerType) -> void:
	type = new_type
	apply_type_visuals()

func apply_type_visuals() -> void:
	if not head:
		return
	head.texture = TEXTURES_HEAD[type]

func _on_area_entered(area: Area2D) -> void:
	var enemy = area.get_parent() as Enemy
	if enemy and not enemies_in_range.has(enemy):
		enemies_in_range.append(enemy)

func _on_area_exited(area: Area2D) -> void:
	var enemy = area.get_parent() as Enemy
	if enemy:
		enemies_in_range.erase(enemy)

func _on_timer_timeout() -> void:
	enemies_in_range = enemies_in_range.filter(func(e): return is_instance_valid(e) and not e.is_queued_for_deletion())
	if enemies_in_range.is_empty():
		return
		
	enemies_in_range.sort_custom(func(a, b): return a.progress > b.progress)
	target = enemies_in_range[0]
	trigger_effect()

func trigger_effect() -> void:
	if not is_instance_valid(target):
		return

	match type:
		TowerType.STUN:
			fire_lightning()
			AudioManager.play_sfx("zap")
			target.apply_stun(0.8 + (level * 0.2))
		_:
			if projectile_scene:
				var proj = projectile_scene.instantiate() as Projectile
				proj.type = type
				proj.level = level
				proj.target = target
				proj.z_index = 100 # Passe au-dessus des pistes et des décors

				# On ajoute le projectile d'abord, puis on fixe sa position globale
				var scene = get_tree().current_scene if (is_inside_tree() and get_tree()) else null
				if scene:
					scene.add_child(proj)
					proj.global_position = pivot.global_position
				else:
					proj.queue_free()
			else:
				print_debug("ERREUR : projectile_scene est NULL sur la tour !")

func fire_lightning() -> void:
	var scene = get_tree().current_scene if (is_inside_tree() and get_tree()) else null
	if not scene:
		return
	var lightning = Line2D.new()
	lightning.width = 4.0
	lightning.default_color = Color(1.0, 1.0, 1.0, 1.0) # Cyan électrique
	# Point de départ (tête de la tour) et point d'arrivée (ennemi)
	lightning.add_point(pivot.global_position)
	
	# Ajoute un point central décalé pour faire un effet de zigzag
	var mid_point = (pivot.global_position + target.global_position) / 2.0
	var offset = Vector2(randf_range(-20, 20), randf_range(-20, 20))
	lightning.add_point(mid_point + offset)
	
	lightning.add_point(target.global_position)
	
	scene.add_child(lightning)
	
	# Anime la disparition de l'éclair
	var tw = create_tween()
	tw.tween_property(lightning, "modulate:a", 0.0, 0.2)
	tw.tween_callback(lightning.queue_free)

func upgrade() -> void:
	level += 1
	action_interval = max(0.5, action_interval * 0.85)
	timer.wait_time = action_interval
	play_spawn_bounce()
	
func set_built(built: bool) -> void:
	is_built = built
	head.visible = built

	if is_built:
		timer.start()
		play_spawn_bounce()
	else:
		timer.stop()
		enemies_in_range.clear()

func play_spawn_bounce() -> void:
	if not head:
		return
	# Démarre à taille 0 et monte à 1 avec un léger rebond (overshoot)
	head.scale = Vector2.ZERO
	var tw = create_tween()
	tw.tween_property(head, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
