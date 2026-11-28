extends RefCounted
## Petits effets visuels réutilisables : gerbes d'étincelles, feux d'artifice.


## Gerbe d'étincelles lumineuses qui se détruit toute seule.
static func burst(parent: Node, pos: Vector3, col: Color, amount := 60, speed := 5.0, size := 0.12) -> void:
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.amount = amount
	p.lifetime = 1.1
	p.explosiveness = 0.95
	p.visibility_aabb = AABB(Vector3(-8, -8, -8), Vector3(16, 16, 16))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = speed * 0.4
	pm.initial_velocity_max = speed
	pm.gravity = Vector3(0, -4, 0)
	pm.damping_min = 1.0
	pm.damping_max = 2.0
	pm.scale_min = 0.5
	pm.scale_max = 1.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = curve
	pm.scale_curve = ct
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = col
	m.albedo_texture = _dot_texture()
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 4.0
	q.material = m
	p.draw_pass_1 = q
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)


## Feu d'artifice : plusieurs gerbes colorées en hauteur, échelonnées.
static func fireworks(parent: Node, center: Vector3, count := 6) -> void:
	var cols := [Color(1, 0.35, 0.45), Color(1, 0.75, 0.25), Color(0.5, 0.8, 1), Color(0.95, 0.45, 0.85), Color(0.6, 1, 0.6)]
	var tree := parent.get_tree()
	for i in range(count):
		var pos := center + Vector3(randf_range(-9, 9), randf_range(9, 15), randf_range(-9, 9))
		var c: Color = cols[i % cols.size()]
		tree.create_timer(i * 0.35).timeout.connect(func():
			if is_instance_valid(parent):
				burst(parent, pos, c, 140, 9.0, 0.22)
				var l := OmniLight3D.new()
				l.light_color = c
				l.light_energy = 6.0
				l.omni_range = 18.0
				parent.add_child(l)
				l.global_position = pos
				var tw := l.create_tween()
				tw.tween_property(l, "light_energy", 0.0, 0.8)
				tw.tween_callback(l.queue_free)
		)


static var _dot: Texture2D = null


## Petite texture ronde et floue pour les particules.
static func _dot_texture() -> Texture2D:
	if _dot:
		return _dot
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	_dot = gt
	return _dot
