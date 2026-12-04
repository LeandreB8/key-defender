extends Path2D

func _ready() -> void:
	setup_circuit_trace()

func setup_circuit_trace() -> void:
	var pts = curve.get_baked_points()
	if pts.is_empty():
		return

	# 1. Piste de cuivre large (Bordure dorée/cuivrée nette)
	var copper_base = Line2D.new()
	copper_base.points = pts
	copper_base.width = 16.0
	copper_base.default_color = Color("#b37d14") # Or / Cuivre franc
	copper_base.joint_mode = Line2D.LINE_JOINT_BEVEL
	copper_base.begin_cap_mode = Line2D.LINE_CAP_BOX
	copper_base.end_cap_mode = Line2D.LINE_CAP_BOX
	copper_base.z_index = 0
	add_child(copper_base)

	# 2. Lit isolant central sombre
	var circuit_core = Line2D.new()
	circuit_core.points = pts
	circuit_core.width = 10.0
	circuit_core.default_color = Color("#0b121e") # Bleu nuit carte mère
	circuit_core.joint_mode = Line2D.LINE_JOINT_BEVEL
	circuit_core.z_index = 1
	add_child(circuit_core)

	# 3. Filament de données lumineux (Glow néon)
	var neon_pulse = Line2D.new()
	neon_pulse.points = pts
	neon_pulse.width = 3.0
	neon_pulse.default_color = Color(0.2, 1.8, 2.4, 1.0) # Dépasse 1.0 pour le WorldEnvironment
	neon_pulse.joint_mode = Line2D.LINE_JOINT_BEVEL
	neon_pulse.z_index = 2
	add_child(neon_pulse)

	# Animation de pulsation
	var tw = create_tween().set_loops()
	tw.tween_property(neon_pulse, "modulate:a", 0.4, 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(neon_pulse, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_SINE)

	# 4. Vias UNIQUEMENT sur les points clés du tracé (départ, virages, arrivée)
	var via_tex = create_via_texture()
	for i in range(curve.point_count):
		var via = Sprite2D.new()
		via.texture = via_tex
		via.position = curve.get_point_position(i)
		via.z_index = 3
		add_child(via)

func create_via_texture() -> ImageTexture:
	var size = 20
	var img = Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var center = Vector2(size / 2.0, size / 2.0)
	
	for x in range(size):
		for y in range(size):
			var dist = (Vector2(x, y) - center).length()
			# Anneau doré
			if dist <= 8.5 and dist >= 4.0:
				img.set_pixel(x, y, Color("#ffd700"))
			# Cœur cyan brillant
			elif dist < 4.0:
				img.set_pixel(x, y, Color(0.2, 1.8, 2.4, 1.0))
				
	return ImageTexture.create_from_image(img)
