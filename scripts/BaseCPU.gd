extends Node2D
class_name BaseCPU

@onready var health_bar: ProgressBar = $HealthBar

const MAX_HP: int = 20

var max_hp: int:
	get:
		return MAX_HP

var current_hp: int:
	get:
		return GameManager.base_hp

var original_position: Vector2
var is_shaking: bool = false
var pulse_tween: Tween

func _ready() -> void:
	original_position = position
	GameManager.base_hp_changed.connect(_on_health_changed)
	health_bar.max_value = MAX_HP
	health_bar.value = GameManager.base_hp
	update_bar_style()
	start_idle_pulse()

func set_cpu_position(new_pos: Vector2) -> void:
	position = new_pos
	original_position = new_pos

func start_idle_pulse() -> void:
	pulse_tween = create_tween().set_loops()
	pulse_tween.tween_property(self, "scale", Vector2(1.05, 1.05), 1.2).set_trans(Tween.TRANS_SINE)
	pulse_tween.tween_property(self, "scale", Vector2.ONE, 1.2).set_trans(Tween.TRANS_SINE)

func _on_health_changed(new_hp: int) -> void:
	var tw = create_tween()
	tw.tween_property(health_bar, "value", float(new_hp), 0.25).set_trans(Tween.TRANS_QUAD)
	update_bar_style()
	play_hit_effect()

func play_hit_effect() -> void:
	var flash_tw = create_tween()
	flash_tw.tween_property(self, "modulate", Color("#ef4444"), 0.05)
	flash_tw.tween_property(self, "modulate", Color.WHITE, 0.2)

	if not is_shaking:
		is_shaking = true
		var shake_tw = create_tween()
		for i in range(4):
			var offset = Vector2(randf_range(-5.0, 5.0), randf_range(-5.0, 5.0))
			shake_tw.tween_property(self, "position", original_position + offset, 0.03)
		shake_tw.tween_property(self, "position", original_position, 0.03)
		shake_tw.finished.connect(func(): is_shaking = false)

func update_bar_style() -> void:
	var ratio = float(GameManager.base_hp) / float(MAX_HP)
	if ratio > 0.5:
		health_bar.modulate = Color("#22c55e")
	elif ratio > 0.25:
		health_bar.modulate = Color("#f59e0b")
	else:
		health_bar.modulate = Color("#ef4444")

func trigger_burn_effect() -> void:
	if pulse_tween:
		pulse_tween.kill()
	
	health_bar.visible = false
	
	# Le CPU noircit (brûlé/fondu)
	var tw = create_tween()
	tw.tween_property(self, "modulate", Color("#1e293b"), 1.2)
	
	# Feu local sur le CPU
	var cpu_fire = create_fire_emitter(Vector2.ZERO, Vector2(50, 50), 180, 1.0)
	add_child(cpu_fire)
	
	# Son d'erreur / coupure système
	AudioManager.play_sfx("wrong_letter", 0.0, 6.0)

func create_fire_emitter(offset: Vector2, area_size: Vector2, count: int, life: float) -> GPUParticles2D:
	var particles = GPUParticles2D.new()
	particles.position = offset
	particles.amount = count
	particles.lifetime = life
	particles.explosiveness = 0.05
	
	var mat = ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(area_size.x * 0.5, area_size.y * 0.5, 1.0)
	mat.direction = Vector3(0, -1, 0)
	mat.spread = 35.0
	mat.initial_velocity_min = 60.0
	mat.initial_velocity_max = 140.0
	mat.gravity = Vector3(0, -50, 0)
	mat.scale_min = 4.0
	mat.scale_max = 8.0
	
	var ramp = Gradient.new()
	ramp.set_color(0, Color("#ffffff"))
	ramp.add_point(0.15, Color("#fbbf24"))
	ramp.add_point(0.5, Color("#ef4444"))
	ramp.add_point(0.85, Color("#7f1d1d"))
	ramp.add_point(1.0, Color(0.05, 0.05, 0.05, 0.0))
	
	var grad_tex = GradientTexture1D.new()
	grad_tex.gradient = ramp
	mat.color_ramp = grad_tex
	
	particles.process_material = mat
	return particles
