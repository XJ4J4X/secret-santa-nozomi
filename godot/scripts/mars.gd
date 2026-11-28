extends Node3D
## Carte 2 : avant-poste scientifique sur Mars. Terrain en relief (dunes et
## collines), dôme de verre, modules d'habitation, panneaux solaires, fusée.
## Gravité réduite (réglée dans main.gd) et hyper-anneaux qui accélèrent.

const Mats = preload("res://scripts/mats.gd")

const POINTS := [Vector3(-12, 0, 9), Vector3(12, 0, 10), Vector3(-13, 0, -7), Vector3(13, 0, -6)]
const SPAWN := Vector3(0, 0.5, 27)
const BOUND := 46.0
const RINGS := [
	[Vector3(0, 2.4, 16), 0.0], [Vector3(-21, 3.0, 2), 90.0], [Vector3(21, 3.0, 2), 90.0],
	[Vector3(0, 3.4, -17), 0.0], [Vector3(-15, 6.0, -21), 45.0], [Vector3(16, 5.0, 19), -45.0],
]
const STARS := [
	Vector3(-6, 2.5, 21), Vector3(7, 4.5, -15), Vector3(-21, 4.0, -12), Vector3(21, 1.5, -18),
	Vector3(-24, 1.5, 17), Vector3(0, 7.5, 5.9), Vector3(25, 5.2, 7), Vector3(-9, 6.0, -29),
]

const GRID := 241   # points du terrain (1 m d'écart) : 240 m x 240 m

var M := {}
var _noise: FastNoiseLite
var _ripple: FastNoiseLite


# ---------- interface utilisée par main.gd ----------
func get_points() -> Array:
	var out := []
	for p in POINTS:
		out.append(Vector3(p.x, height(p.x, p.z), p.z))
	return out


func get_spawn() -> Vector3:
	return Vector3(SPAWN.x, height(SPAWN.x, SPAWN.z) + 0.5, SPAWN.z)


func get_bound() -> float:
	return BOUND


func get_pickups() -> Array:
	var out := []
	for s in STARS:
		out.append(Vector3(s.x, height(s.x, s.z) + s.y, s.z))
	return out


func get_rings() -> Array:
	return RINGS


func get_pad():
	return null


# ---------- relief ----------
func height(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var k := smoothstep(34.0, 80.0, r)
	var hills := k * (_noise.get_noise_2d(x, z) * 8.0 + 5.0 + (r - 34.0) * 0.22)
	var dunes := _ripple.get_noise_2d(x, z) * (0.12 + 0.6 * k)
	return hills + dunes


func build() -> void:
	_noise = FastNoiseLite.new()
	_noise.seed = 9
	_noise.frequency = 0.018
	_noise.fractal_octaves = 4
	_ripple = FastNoiseLite.new()
	_ripple.seed = 21
	_ripple.frequency = 0.07
	_ripple.fractal_octaves = 2
	_materials()
	_terrain()
	_hub()
	_habitat(Vector3(-25, 0, 6), 0.3)
	_habitat(Vector3(25, 0, 8), -0.4)
	_habitat(Vector3(0, 0, -31), PI / 2.0)
	_solar(Vector3(-24, 0, -22))
	_antenna(Vector3(-10, 0, -31))
	_rocket(Vector3(24, 0, -23))
	_poles()
	_rocks()
	_far_mesas()
	_moons()
	_dust()


func _materials() -> void:
	M.soil = Mats.pbr(Color(0.66, 0.33, 0.18), 0.95, 0.0, 0.22, 1.1, 0.35, false, 31)
	M.soil.vertex_color_use_as_albedo = true
	M.rock = Mats.pbr(Color(0.42, 0.22, 0.14), 0.9, 0.0, 0.25, 1.4, 0.6, true, 32)
	M.panel = Mats.pbr(Color(0.93, 0.94, 0.96), 0.35, 0.25, 0.03, 0.15, 1.2, false, 33)
	M.dark = Mats.pbr(Color(0.16, 0.19, 0.26), 0.45, 0.6, 0.04, 0.2, 1.0, false, 34)
	M.orange = Mats.pbr(Color(0.98, 0.6, 0.1), 0.4, 0.1, 0.04)
	M.pink = Mats.emissive(Color(1.0, 0.45, 0.78), 3.0)
	M.white_glow = Mats.emissive(Color(0.85, 0.95, 1.0), 2.5)
	M.red_glow = Mats.emissive(Color(1.0, 0.15, 0.1), 4.0)
	M.solar = Mats.pbr(Color(0.06, 0.1, 0.25), 0.08, 0.9, 0.0)
	M.glass = StandardMaterial3D.new()
	M.glass.albedo_color = Color(0.75, 0.88, 1.0, 0.18)
	M.glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	M.glass.metallic = 0.6
	M.glass.roughness = 0.03
	M.glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	M.glass.rim_enabled = true
	M.glass.rim = 0.6
	M.plant = Mats.pbr(Color(0.25, 0.6, 0.25), 0.6, 0.0, 0.2)


func _terrain() -> void:
	var half := (GRID - 1) / 2.0
	var heights := PackedFloat32Array()
	heights.resize(GRID * GRID)
	for z in range(GRID):
		for x in range(GRID):
			heights[z * GRID + x] = height(x - half, z - half)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	verts.resize(GRID * GRID)
	norms.resize(GRID * GRID)
	cols.resize(GRID * GRID)
	for z in range(GRID):
		for x in range(GRID):
			var i := z * GRID + x
			var h := heights[i]
			verts[i] = Vector3(x - half, h, z - half)
			var hl := heights[z * GRID + maxi(x - 1, 0)]
			var hr := heights[z * GRID + mini(x + 1, GRID - 1)]
			var hd := heights[maxi(z - 1, 0) * GRID + x]
			var hu := heights[mini(z + 1, GRID - 1) * GRID + x]
			var n := Vector3(hl - hr, 2.0, hd - hu).normalized()
			norms[i] = n
			# pentes plus sombres (roche), creux plus clairs (poussière)
			var shade: float = clamp(n.y * 1.15 - 0.1, 0.55, 1.0)
			cols[i] = Color(shade, shade * 0.97, shade * 0.95)
	var idx := PackedInt32Array()
	idx.resize((GRID - 1) * (GRID - 1) * 6)
	var k := 0
	for z in range(GRID - 1):
		for x in range(GRID - 1):
			var a := z * GRID + x
			var b := a + 1
			var c := a + GRID
			var d := c + 1
			idx[k] = a; idx[k + 1] = b; idx[k + 2] = c
			idx[k + 3] = b; idx[k + 4] = d; idx[k + 5] = c
			k += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	Mats.mesh(self, am, M.soil)
	var shape := HeightMapShape3D.new()
	shape.map_width = GRID
	shape.map_depth = GRID
	shape.map_data = heights
	Mats.collider(self, shape, Vector3.ZERO)
	# sol de secours très bas, au cas où
	var fallback := WorldBoundaryShape3D.new()
	Mats.collider(self, fallback, Vector3(0, -30, 0))


func _hub() -> void:
	var g := Node3D.new()
	add_child(g)
	Mats.cyl(g, 6.0, 6.3, 3.2, M.panel, Vector3(0, 1.6, 0), true, 32)
	Mats.cyl(g, 6.05, 6.05, 0.5, M.orange, Vector3(0, 3.2, 0), false, 32)
	Mats.cyl(g, 6.4, 6.6, 0.4, M.dark, Vector3(0, 0.2, 0), false, 32)
	var dome := SphereMesh.new()
	dome.radius = 5.6
	dome.height = 5.6
	dome.is_hemisphere = true
	dome.radial_segments = 48
	dome.rings = 16
	Mats.mesh(g, dome, M.glass, Vector3(0, 3.4, 0))
	var ds := SphereShape3D.new()
	ds.radius = 5.6
	Mats.collider(g, ds, Vector3(0, 3.4, 0))
	# armature du dôme
	for i in range(8):
		var a := i / 8.0 * TAU
		var arc := TorusMesh.new()
		arc.inner_radius = 5.55
		arc.outer_radius = 5.68
		arc.rings = 48
		var mi := Mats.mesh(g, arc, M.dark, Vector3(0, 3.4, 0))
		mi.rotation = Vector3(0, a, PI / 2.0)
	# serre intérieure
	for i in range(6):
		var a := i / 6.0 * TAU
		Mats.sphere(g, 0.9, M.plant, Vector3(cos(a) * 2.5, 4.0, sin(a) * 2.5), 12)
	var l := OmniLight3D.new()
	l.light_color = Color(0.75, 1.0, 0.8)
	l.light_energy = 2.0
	l.omni_range = 9.0
	l.position = Vector3(0, 5.0, 0)
	g.add_child(l)
	# porte côté arrivée
	Mats.box(g, Vector3(2.4, 2.6, 0.3), M.dark, Vector3(0, 1.3, 6.1))
	Mats.box(g, Vector3(2.0, 0.1, 0.32), M.white_glow, Vector3(0, 2.65, 6.15))
	Mats.box(g, Vector3(1.8, 2.3, 0.05), M.pink, Vector3(0, 1.2, 6.28))
	var label := Label3D.new()
	label.text = "AVANT-POSTE RED PROMISE"
	label.font_size = 64
	label.pixel_size = 0.01
	label.outline_size = 10
	label.modulate = Color(0.1, 0.13, 0.2)
	label.outline_modulate = Color(1, 1, 1, 0.0)
	label.position = Vector3(0, 3.0, 6.36)
	g.add_child(label)


func _habitat(pos: Vector3, yaw: float) -> void:
	var g := Node3D.new()
	g.position = Vector3(pos.x, height(pos.x, pos.z) - 0.1, pos.z)
	g.rotation.y = yaw
	add_child(g)
	var body := Mats.cyl(g, 1.8, 1.8, 8.0, M.panel, Vector3(0, 2.0, 0), false, 24)
	body.rotation.z = PI / 2.0
	for x in [-4.0, 4.0]:
		var cap := Mats.sphere(g, 1.8, M.panel, Vector3(x, 2.0, 0), 20)
		cap.scale = Vector3(0.35, 1, 1)
	for x in [-2.6, 0.0, 2.6]:
		var band := Mats.cyl(g, 1.86, 1.86, 0.25, M.dark, Vector3(x, 2.0, 0), false, 24)
		band.rotation.z = PI / 2.0
		Mats.box(g, Vector3(1.0, 0.5, 0.1), M.white_glow, Vector3(x + 1.3, 2.3, 1.78))
	Mats.box(g, Vector3(7.0, 0.3, 0.3), M.pink, Vector3(0, 0.7, 1.4))
	for x in [-3.0, 3.0]:
		Mats.box(g, Vector3(0.3, 0.6, 2.8), M.dark, Vector3(x, 0.3, 0))
	var s := BoxShape3D.new()
	s.size = Vector3(8.6, 3.6, 3.6)
	Mats.collider(g, s, Vector3(0, 2.0, 0))


func _solar(pos: Vector3) -> void:
	var g := Node3D.new()
	g.position = Vector3(pos.x, height(pos.x, pos.z), pos.z)
	g.rotation.y = 0.5
	add_child(g)
	for row in range(3):
		for col in range(4):
			var p := Vector3(col * 3.4 - 5.1, 0, row * 3.4 - 3.4)
			Mats.cyl(g, 0.08, 0.1, 1.4, M.dark, p + Vector3(0, 0.7, 0), false, 8)
			Mats.box(g, Vector3(3.0, 0.06, 2.0), M.solar, p + Vector3(0, 1.45, 0), true, Vector3(-0.45, 0, 0))
			Mats.box(g, Vector3(3.08, 0.04, 2.08), M.panel, p + Vector3(0, 1.42, 0), false, Vector3(-0.45, 0, 0))


func _antenna(pos: Vector3) -> void:
	var g := Node3D.new()
	g.position = Vector3(pos.x, height(pos.x, pos.z), pos.z)
	add_child(g)
	Mats.cyl(g, 0.25, 0.45, 9.0, M.panel, Vector3(0, 4.5, 0), true, 12)
	var dish := SphereMesh.new()
	dish.radius = 2.2
	dish.height = 2.2
	dish.is_hemisphere = true
	dish.radial_segments = 32
	dish.rings = 8
	var d := Mats.mesh(g, dish, M.panel, Vector3(0, 8.0, 0.6), Vector3(-2.2, 0, 0))
	d.scale = Vector3(1, 0.45, 1)
	var feed := Mats.cyl(g, 0.04, 0.04, 1.6, M.dark, Vector3(0, 8.6, 1.2), false, 6)
	feed.rotation.x = -0.9
	var blink := Mats.sphere(g, 0.18, M.red_glow, Vector3(0, 9.1, 0), 10)
	var tw := blink.create_tween().set_loops()
	tw.tween_property(blink, "scale", Vector3.ONE * 0.3, 0.6)
	tw.tween_property(blink, "scale", Vector3.ONE, 0.6)


func _rocket(pos: Vector3) -> void:
	var g := Node3D.new()
	g.position = Vector3(pos.x, height(pos.x, pos.z), pos.z)
	add_child(g)
	Mats.cyl(g, 4.0, 4.2, 0.3, M.dark, Vector3(0, 0.15, 0), true, 8)
	Mats.cyl(g, 1.3, 1.4, 9.0, M.panel, Vector3(0, 5.0, 0), true, 24)
	Mats.cyl(g, 1.35, 1.35, 0.5, M.orange, Vector3(0, 8.0, 0), false, 24)
	var nose := CylinderMesh.new()
	nose.top_radius = 0.0
	nose.bottom_radius = 1.3
	nose.height = 3.2
	nose.radial_segments = 24
	Mats.mesh(g, nose, M.orange, Vector3(0, 11.1, 0))
	for i in range(4):
		var a := i / 4.0 * TAU
		var fin := Mats.box(g, Vector3(0.15, 2.4, 1.6), M.dark, Vector3(cos(a) * 1.6, 1.6, sin(a) * 1.6))
		fin.rotation.y = -a
	for i in range(3):
		Mats.sphere(g, 0.22, M.white_glow, Vector3(0, 4.0 + i * 1.5, 1.38), 10)


func _poles() -> void:
	for i in range(10):
		var a := i / 10.0 * TAU + 0.31
		var p := Vector3(cos(a) * 19.5, 0, sin(a) * 19.5)
		p.y = height(p.x, p.z)
		Mats.cyl(self, 0.07, 0.1, 3.0, M.dark, p + Vector3(0, 1.5, 0), true, 8)
		Mats.box(self, Vector3(0.5, 0.12, 0.25), M.white_glow, p + Vector3(0, 3.05, 0))
		if i % 2 == 0:
			var l := OmniLight3D.new()
			l.light_color = Color(0.85, 0.92, 1.0)
			l.light_energy = 0.8
			l.omni_range = 7.0
			l.position = p + Vector3(0, 2.8, 0)
			add_child(l)


func _rocks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var placed := 0
	var tries := 0
	while placed < 46 and tries < 900:
		tries += 1
		var a := rng.randf() * TAU
		var r := rng.randf_range(15, 60)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		var ok: bool = absf(p.x) > 4.0 or p.z < 0.0
		for q in POINTS:
			if p.distance_to(q) < 6.0:
				ok = false
		for rd in RINGS:
			var rp: Vector3 = rd[0]
			if Vector2(p.x - rp.x, p.z - rp.z).length() < 4.0:
				ok = false
		if not ok:
			continue
		placed += 1
		var size := rng.randf_range(0.4, 1.8) * (1.0 + float(r > 35.0) * 1.2)
		p.y = height(p.x, p.z) + size * 0.25
		var sm := SphereMesh.new()
		sm.radius = size
		sm.height = size * 2.0
		sm.radial_segments = 7
		sm.rings = 5
		var mi := Mats.mesh(self, sm, M.rock, p, Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU))
		mi.scale = Vector3(rng.randf_range(1.0, 1.6), rng.randf_range(0.55, 0.9), rng.randf_range(0.9, 1.3))
		if size > 0.7:
			var s := SphereShape3D.new()
			s.radius = size * 0.75
			Mats.collider(self, s, p)


func _far_mesas() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var far := Mats.pbr(Color(0.6, 0.32, 0.2), 1.0, 0.0, 0.2, 1.0, 0.05, false, 35)
	for i in range(14):
		var a := i / 14.0 * TAU + rng.randf() * 0.2
		var d := rng.randf_range(150, 210)
		var h := rng.randf_range(25, 60)
		var r := rng.randf_range(25, 50)
		var c := CylinderMesh.new()
		c.top_radius = r * rng.randf_range(0.45, 0.8)
		c.bottom_radius = r
		c.height = h
		c.radial_segments = 10
		Mats.mesh(self, c, far, Vector3(cos(a) * d, h / 2.0 + 15.0, sin(a) * d))


func _moons() -> void:
	var moon := Mats.pbr(Color(0.55, 0.5, 0.45), 1.0, 0.0, 0.25, 1.0, 0.05, true, 36)
	moon.emission_enabled = true
	moon.emission = Color(0.45, 0.4, 0.36)
	moon.emission_energy_multiplier = 0.6
	moon.disable_fog = true
	var phobos := Mats.sphere(self, 14.0, moon, Vector3(-160, 140, -260), 24)
	phobos.scale = Vector3(1.25, 1.0, 1.0)
	phobos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var deimos := Mats.sphere(self, 5.0, moon, Vector3(220, 170, -200), 16)
	deimos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _dust() -> void:
	var p := GPUParticles3D.new()
	p.amount = 500
	p.lifetime = 10.0
	p.preprocess = 10.0
	p.visibility_aabb = AABB(Vector3(-50, -5, -50), Vector3(100, 25, 100))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(45, 4, 45)
	pm.direction = Vector3(1, 0, 0.3)
	pm.spread = 20.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 2.0
	pm.gravity = Vector3(0, -0.05, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.4
	pm.scale_min = 0.5
	pm.scale_max = 1.5
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	var qm := StandardMaterial3D.new()
	qm.albedo_color = Color(1.0, 0.8, 0.6, 0.5)
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = qm
	p.draw_pass_1 = q
	p.position = Vector3(0, 3, 0)
	add_child(p)
