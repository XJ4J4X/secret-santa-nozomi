extends Node3D
## Carte 1 : village au sanctuaire, après-midi. Tout est construit par code
## avec des matériaux réalistes procéduraux (aucun fichier à télécharger).

const Mats = preload("res://scripts/mats.gd")
const LaunchPad = preload("res://scripts/launch_pad.gd")

const POINTS := [Vector3(-10, 0, 6), Vector3(10, 0, 4), Vector3(-9, 0, -8), Vector3(10, 0, -9)]
const SPAWN := Vector3(0, 0.2, 20)
const BOUND := 37.0
const PAD_POS := Vector3(0, 0, -6.5)
## Ofuda à ramasser (certains en hauteur : il faut sauter).
const OFUDA := [
	Vector3(-16, 1.2, 14), Vector3(16, 1.2, 12), Vector3(-4, 2.2, -15), Vector3(-21.8, 2.2, -20),
	Vector3(20, 1.2, -20), Vector3(-20, 1.2, 2), Vector3(0, 3.0, 6.5), Vector3(8, 1.2, 22),
]

var M := {}
var pad: LaunchPad


# ---------- interface utilisée par main.gd ----------
func get_points() -> Array:
	return POINTS


func get_spawn() -> Vector3:
	return SPAWN


func get_bound() -> float:
	return BOUND


func get_pickups() -> Array:
	return OFUDA


func get_rings() -> Array:
	return []


func get_pad():
	return pad


func build() -> void:
	_materials()
	_ground()
	_wall()
	for z in [13.0, 6.5, 0.0]:
		_torii(z, 1.15 - (13.0 - z) * 0.02)
	_shrine(Vector3(0, 0, -17))
	_pagoda(Vector3(-24, 0, -20))
	_houses()
	for z in [16.5, 9.75, 3.25]:
		_lantern_string(z)
	for p in [Vector3(-3.6, 0, -4), Vector3(3.6, 0, -4), Vector3(-3.6, 0, -9), Vector3(3.6, 0, -9)]:
		_stone_lantern(p)
	_trees()
	_bamboo()
	_mountains()
	_petals()
	pad = LaunchPad.new()
	add_child(pad)
	pad.position = PAD_POS
	pad.build()


func _materials() -> void:
	M.grass = Mats.pbr(Color(0.33, 0.52, 0.22), 0.95, 0.0, 0.28, 0.7, 0.35, false, 3)
	M.cobble = Mats.pbr(Color(0.6, 0.56, 0.5), 0.9, 0.0, 0.2, 1.2, 0.45, true, 5)
	M.slab = Mats.pbr(Color(0.74, 0.68, 0.58), 0.85, 0.0, 0.12, 0.6, 0.4, false, 9)
	M.red = Mats.pbr(Color(0.7, 0.09, 0.06), 0.35, 0.0, 0.06, 0.15, 0.6, false, 11)
	M.red.clearcoat_enabled = true
	M.red.clearcoat = 0.5
	M.ink = Mats.pbr(Color(0.07, 0.06, 0.06), 0.4, 0.0, 0.05, 0.2, 0.6, false, 12)
	M.wood = Mats.pbr(Color(0.42, 0.24, 0.13), 0.7, 0.0, 0.22, 0.6, 1.4, false, 13)
	M.wood_dark = Mats.pbr(Color(0.24, 0.13, 0.08), 0.75, 0.0, 0.2, 0.6, 1.4, false, 14)
	M.plaster = Mats.pbr(Color(0.9, 0.87, 0.8), 0.93, 0.0, 0.06, 0.25, 0.6, false, 15)
	M.roof = Mats.pbr(Color(0.16, 0.22, 0.3), 0.5, 0.2, 0.12, 1.0, 1.6, true, 16)
	M.roof.cull_mode = BaseMaterial3D.CULL_DISABLED
	M.roof2 = Mats.pbr(Color(0.22, 0.2, 0.26), 0.55, 0.1, 0.12, 1.0, 1.6, true, 17)
	M.roof2.cull_mode = BaseMaterial3D.CULL_DISABLED
	M.gold = Mats.pbr(Color(0.95, 0.74, 0.3), 0.28, 1.0, 0.04, 0.0, 1.0, false, 18)
	M.stone = Mats.pbr(Color(0.56, 0.54, 0.5), 0.95, 0.0, 0.22, 1.0, 0.8, true, 19)
	M.bark = Mats.pbr(Color(0.24, 0.16, 0.12), 0.95, 0.0, 0.2, 1.0, 1.5, false, 20)
	M.blossom = Mats.pbr(Color(1.0, 0.68, 0.8), 0.85, 0.0, 0.18, 0.4, 1.0, false, 21)
	M.blossom2 = Mats.pbr(Color(0.98, 0.56, 0.72), 0.85, 0.0, 0.18, 0.4, 1.0, false, 22)
	M.bamboo = Mats.pbr(Color(0.42, 0.62, 0.25), 0.5, 0.0, 0.1, 0.2, 1.0, false, 23)
	M.mountain = Mats.pbr(Color(0.4, 0.45, 0.52), 1.0, 0.0, 0.25, 1.0, 0.04, false, 24)
	M.snow = Mats.pbr(Color(0.95, 0.97, 1.0), 0.7, 0.0, 0.05, 0.4, 0.1, false, 25)
	M.lantern = Mats.emissive(Color(1.0, 0.42, 0.18), 2.6)
	M.window = Mats.emissive(Color(1.0, 0.74, 0.42), 1.8)


func _ground() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(500, 500)
	Mats.mesh(self, pm, M.grass)
	var yard := Mats.cyl(self, 36.0, 36.0, 0.1, M.cobble, Vector3(0, 0.0, 0), false, 64)
	yard.position.y = 0.02
	for i in range(24):
		Mats.box(self, Vector3(3.0, 0.14, 1.15), M.slab, Vector3(sin(i * 0.25) * 0.3, 0.09, 22 - i * 1.3))
	var floor_shape := WorldBoundaryShape3D.new()
	Mats.collider(self, floor_shape, Vector3.ZERO)


func _wall() -> void:
	for i in range(60):
		var a := i / 60.0 * TAU
		if abs(a - PI / 2) < 0.12:
			continue
		var g := Node3D.new()
		g.position = Vector3(cos(a) * 39.5, 0, sin(a) * 39.5)
		g.rotation.y = -a + PI / 2
		add_child(g)
		Mats.box(g, Vector3(4.2, 0.5, 0.7), M.stone, Vector3(0, 0.25, 0))
		Mats.box(g, Vector3(4.2, 2.2, 0.6), M.plaster, Vector3(0, 1.1, 0), true)
		Mats.box(g, Vector3(4.4, 0.3, 1.2), M.roof, Vector3(0, 2.35, 0))
		Mats.box(g, Vector3(4.4, 0.25, 0.6), M.roof, Vector3(0, 2.6, 0))
	for x in [-2.6, 2.6]:
		Mats.cyl(self, 0.4, 0.45, 4.2, M.red, Vector3(x, 2.1, 39.5), true)
	Mats.roof(self, 7.0, 2.4, 1.4, 0.8, M.roof, Vector3(0, 4.2, 39.5), M.gold)


func _torii(z: float, s: float) -> void:
	var g := Node3D.new()
	g.position = Vector3(0, 0, z)
	g.scale = Vector3.ONE * s
	add_child(g)
	for x in [-2.4, 2.4]:
		Mats.cyl(g, 0.3, 0.36, 6.2, M.red, Vector3(x, 3.1, 0), true)
		Mats.cyl(g, 0.45, 0.45, 0.5, M.ink, Vector3(x, 0.25, 0))
	Mats.box(g, Vector3(7.4, 0.42, 0.75), M.ink, Vector3(0, 6.55, 0))
	Mats.mesh(g, Mats.roof_mesh(7.4, 0.8, 0.35, 0.3), M.ink, Vector3(0, 6.75, 0))
	Mats.box(g, Vector3(6.6, 0.38, 0.6), M.red, Vector3(0, 6.1, 0))
	Mats.box(g, Vector3(5.9, 0.32, 0.42), M.red, Vector3(0, 5.0, 0))
	Mats.box(g, Vector3(0.7, 1.0, 0.3), M.ink, Vector3(0, 5.55, 0))


func _shrine(pos: Vector3) -> void:
	var g := Node3D.new()
	g.position = pos
	add_child(g)
	Mats.box(g, Vector3(10, 1, 8), M.stone, Vector3(0, 0.5, 0), true)
	for i in range(3):
		var hh := 0.33 * (3 - i)
		Mats.box(g, Vector3(4, hh, 0.7), M.stone, Vector3(0, hh / 2.0, 4.2 + i * 0.7), true)
	Mats.box(g, Vector3(7, 3.8, 5.2), M.plaster, Vector3(0, 2.9, 0), true)
	Mats.box(g, Vector3(7.1, 0.4, 5.3), M.wood, Vector3(0, 4.6, 0))
	for x in [-3.2, -1.1, 1.1, 3.2]:
		Mats.cyl(g, 0.24, 0.26, 3.9, M.red, Vector3(x, 2.95, 2.75))
	Mats.box(g, Vector3(2.4, 2.6, 0.1), M.window, Vector3(0, 2.3, 2.62))
	Mats.roof(g, 8.6, 6.4, 2.8, 1.4, M.roof, Vector3(0, 4.8, 0), M.gold)
	Mats.roof(g, 4.2, 3.4, 1.6, 0.8, M.roof, Vector3(0, 7.2, 0), M.gold)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.65, 0.3)
	l.light_energy = 2.0
	l.omni_range = 12.0
	l.position = Vector3(0, 2.5, 4.0)
	g.add_child(l)


func _pagoda(pos: Vector3) -> void:
	var g := Node3D.new()
	g.position = pos
	add_child(g)
	Mats.box(g, Vector3(6, 1, 6), M.stone, Vector3(0, 0.5, 0), true)
	var y := 1.0
	for i in range(3):
		var w := 4.4 - i * 1.1
		var h := 2.6 - i * 0.3
		Mats.box(g, Vector3(w, h, w), M.plaster if i % 2 == 1 else M.red, Vector3(0, y + h / 2.0, 0), i == 0)
		Mats.roof(g, w + 1.4, w + 1.4, 1.3 - i * 0.15, 1.0, M.roof2, Vector3(0, y + h, 0), M.gold)
		y += h + 1.1
	Mats.cyl(g, 0.08, 0.18, 3.0, M.gold, Vector3(0, y + 1.2, 0), false, 8)


func _houses() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in range(22):
		var a := i / 22.0 * TAU + 0.08
		if abs(a - PI / 2) < 0.25:
			continue
		var d := rng.randf_range(48, 64)
		var g := Node3D.new()
		g.position = Vector3(cos(a) * d, 0, sin(a) * d)
		g.rotation.y = -a + PI / 2
		add_child(g)
		var w := rng.randf_range(5, 9)
		var dp := rng.randf_range(4, 6)
		var h := rng.randf_range(3.2, 5.6)
		Mats.box(g, Vector3(w, h, dp), M.plaster, Vector3(0, h / 2.0, 0))
		Mats.box(g, Vector3(w + 0.2, 0.6, dp + 0.2), M.wood_dark, Vector3(0, 0.3, 0))
		Mats.box(g, Vector3(w + 0.1, 0.3, dp + 0.1), M.wood, Vector3(0, h * 0.55, 0))
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				Mats.box(g, Vector3(0.3, h, 0.3), M.wood, Vector3(sx * w / 2.0, h / 2.0, sz * dp / 2.0))
		var nw := maxi(1, int(w / 2.4))
		for k in range(nw):
			Mats.box(g, Vector3(1.1, 0.9, 0.06), M.window, Vector3(-w / 2.0 + (k + 0.5) * w / nw, h * 0.75, dp / 2.0 + 0.03))
		Mats.roof(g, w, dp, h * 0.55, 1.0, M.roof if i % 2 == 0 else M.roof2, Vector3(0, h, 0))


func _lantern_string(z: float) -> void:
	for x in [-4.3, 4.3]:
		Mats.cyl(self, 0.12, 0.15, 4.8, M.wood_dark, Vector3(x, 2.4, z), true, 10)
	for i in range(1, 5):
		var t := i / 5.0
		var x := -4.3 + 8.6 * t
		var y := 4.6 - sin(t * PI) * 0.7 - 0.45
		Mats.cyl(self, 0.26, 0.26, 0.5, M.lantern, Vector3(x, y, z), false, 16)
		Mats.cyl(self, 0.18, 0.18, 0.08, M.ink, Vector3(x, y + 0.29, z), false, 12)
		if i == 2 or i == 3:
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.5, 0.25)
			l.light_energy = 1.2
			l.omni_range = 6.0
			l.position = Vector3(x, y - 0.2, z)
			add_child(l)
	var rope := Mats.box(self, Vector3(8.6, 0.03, 0.03), M.ink, Vector3(0, 4.25, z))
	rope.scale = Vector3.ONE


func _stone_lantern(p: Vector3) -> void:
	Mats.box(self, Vector3(0.9, 0.3, 0.9), M.stone, p + Vector3(0, 0.15, 0), true)
	Mats.cyl(self, 0.2, 0.26, 1.3, M.stone, p + Vector3(0, 0.95, 0), false, 8)
	Mats.box(self, Vector3(0.8, 0.65, 0.8), M.stone, p + Vector3(0, 1.9, 0))
	Mats.box(self, Vector3(0.5, 0.4, 0.82), M.window, p + Vector3(0, 1.9, 0))
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = 0.8
	c.height = 0.55
	c.radial_segments = 4
	Mats.mesh(self, c, M.stone, p + Vector3(0, 2.5, 0), Vector3(0, PI / 4, 0))


func _trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var placed := 0
	var tries := 0
	while placed < 16 and tries < 400:
		tries += 1
		var a := rng.randf() * TAU
		var r := rng.randf_range(18, 35)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		var ok: bool = abs(p.x) > 6 and p.distance_to(Vector3(-24, 0, -20)) > 7 and p.distance_to(Vector3(0, 0, -17)) > 8
		for q in POINTS:
			if p.distance_to(q) < 5.5:
				ok = false
		if not ok:
			continue
		placed += 1
		var g := Node3D.new()
		g.position = p
		g.rotation.y = rng.randf() * TAU
		g.scale = Vector3.ONE * rng.randf_range(0.9, 1.3)
		add_child(g)
		var t1 := Mats.cyl(g, 0.22, 0.38, 2.4, M.bark, Vector3(0, 1.2, 0), false, 10)
		t1.rotation.z = 0.12
		var t2 := Mats.cyl(g, 0.14, 0.22, 1.8, M.bark, Vector3(0.35, 2.9, 0), false, 8)
		t2.rotation.z = -0.35
		for j in range(7):
			var bp := Vector3(rng.randf_range(-1.4, 1.4), rng.randf_range(3.3, 4.8), rng.randf_range(-1.4, 1.4))
			Mats.sphere(g, rng.randf_range(1.0, 1.7), M.blossom if j % 2 == 0 else M.blossom2, bp, 16)
		var s := CylinderShape3D.new()
		s.radius = 0.5
		s.height = 3.0
		Mats.collider(g, s, Vector3(0, 1.5, 0))


func _bamboo() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for k in range(6):
		var a := k / 6.0 * TAU + 0.4
		for i in range(10):
			var h := rng.randf_range(5, 9)
			var b := Mats.cyl(self, 0.09, 0.11, h, M.bamboo,
				Vector3(cos(a) * 34 + rng.randf_range(-1.5, 1.5), h / 2.0, sin(a) * 34 + rng.randf_range(-1.5, 1.5)), false, 8)
			b.rotation.z = rng.randf_range(-0.08, 0.08)


func _mountains() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in range(12):
		var a := i / 12.0 * TAU + rng.randf() * 0.2
		var h := rng.randf_range(45, 90)
		var r := rng.randf_range(30, 55)
		var d := rng.randf_range(170, 210)
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = r
		c.height = h
		c.radial_segments = 9
		Mats.mesh(self, c, M.mountain, Vector3(cos(a) * d, h / 2.0 - 2, sin(a) * d))
		var sc := CylinderMesh.new()
		sc.top_radius = 0.0
		sc.bottom_radius = r * 0.34
		sc.height = h * 0.34
		sc.radial_segments = 9
		Mats.mesh(self, sc, M.snow, Vector3(cos(a) * d, h - h * 0.17 - 2, sin(a) * d))


func _petals() -> void:
	var p := GPUParticles3D.new()
	p.amount = 600
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.visibility_aabb = AABB(Vector3(-40, -2, -40), Vector3(80, 22, 80))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(35, 1, 35)
	pm.direction = Vector3(0.3, -1, 0.1)
	pm.spread = 25.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 1.0
	pm.gravity = Vector3(0.2, -0.5, 0.0)
	pm.angular_velocity_min = -90.0
	pm.angular_velocity_max = 90.0
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.12, 0.09)
	var qm := StandardMaterial3D.new()
	qm.albedo_color = Color(1.0, 0.72, 0.84)
	qm.cull_mode = BaseMaterial3D.CULL_DISABLED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = qm
	p.draw_pass_1 = q
	p.position = Vector3(0, 16, 0)
	add_child(p)
