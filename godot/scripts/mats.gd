extends RefCounted
## Matériaux PBR procéduraux (aucune texture à télécharger) et petites aides
## pour poser des formes, des collisions et des toits incurvés.


## Texture de bruit : couleur (dégradé) ou carte de relief (normal map).
static func noise_tex(noise_seed: int, freq: float, cellular: bool, as_normal: bool,
		c1 := Color.BLACK, c2 := Color.WHITE, bump := 6.0) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.seed = noise_seed
	n.frequency = freq
	n.fractal_octaves = 4
	if cellular:
		n.noise_type = FastNoiseLite.TYPE_CELLULAR
		n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	else:
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.noise = n
	if as_normal:
		t.as_normal_map = true
		t.bump_strength = bump
	else:
		var g := Gradient.new()
		g.set_color(0, c1)
		g.set_color(1, c2)
		t.color_ramp = g
	return t


## Matériau réaliste : couleur avec variations, rugosité, métal, relief.
## Projection « triplanaire » en coordonnées monde : pas besoin d'UV.
static func pbr(col: Color, rough := 0.8, metal := 0.0, variation := 0.12,
		relief := 0.0, scale := 0.5, cellular := false, mat_seed := 1) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.roughness = rough
	m.metallic = metal
	if variation > 0.0:
		m.albedo_color = Color.WHITE
		var f := 0.03 if cellular else 0.02
		m.albedo_texture = noise_tex(mat_seed, f, cellular, false,
			col.darkened(variation), col.lightened(variation * 0.6))
	else:
		m.albedo_color = col
	if relief > 0.0:
		m.normal_enabled = true
		m.normal_texture = noise_tex(mat_seed + 7, 0.035, cellular, true)
		m.normal_scale = relief
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	return m


## Matériau lumineux (lampions, néons, faisceaux).
static func emissive(col: Color, energy := 3.0, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func mesh(parent: Node3D, m: Mesh, mat: Material, pos := Vector3.ZERO,
		rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func box(parent: Node3D, size: Vector3, mat: Material, pos: Vector3,
		collide := false, rot := Vector3.ZERO) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	var mi := mesh(parent, bm, mat, pos, rot)
	if collide:
		var s := BoxShape3D.new()
		s.size = size
		collider(parent, s, pos, rot)
	return mi


static func cyl(parent: Node3D, r_top: float, r_bot: float, h: float, mat: Material,
		pos: Vector3, collide := false, seg := 24) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = seg
	var mi := mesh(parent, cm, mat, pos)
	if collide:
		var s := CylinderShape3D.new()
		s.radius = max(r_top, r_bot)
		s.height = h
		collider(parent, s, pos)
	return mi


static func sphere(parent: Node3D, r: float, mat: Material, pos: Vector3,
		seg := 24) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = seg
	sm.rings = int(seg / 2.0)
	return mesh(parent, sm, mat, pos)


static func collider(parent: Node3D, shape: Shape3D, pos: Vector3, rot := Vector3.ZERO) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.rotation = rot
	var cs := CollisionShape3D.new()
	cs.shape = shape
	sb.add_child(cs)
	parent.add_child(sb)


## Toit japonais à deux pans incurvés, avec les bords relevés.
static func roof_mesh(w: float, d: float, h: float, over: float, segs := 16) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_w := w * 0.5 + over
	var half_d := d * 0.5 + over
	var pts: Array[Vector2] = []
	for i in range(segs + 1):
		var t := float(i) / segs
		var y := h * (1.0 - pow(t, 0.55)) + 0.35 * pow(t, 7.0)
		pts.append(Vector2(t * half_w, y))
	for side in [-1.0, 1.0]:
		for i in range(segs):
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var a1 := Vector3(a.x * side, a.y, -half_d)
			var a2 := Vector3(a.x * side, a.y, half_d)
			var b1 := Vector3(b.x * side, b.y, -half_d)
			var b2 := Vector3(b.x * side, b.y, half_d)
			if side > 0.0:
				_quad(st, a1, a2, b2, b1)
			else:
				_quad(st, a1, b1, b2, a2)
	st.index()
	st.generate_normals()
	return st.commit()


static func _quad(st: SurfaceTool, p1: Vector3, p2: Vector3, p3: Vector3, p4: Vector3) -> void:
	st.add_vertex(p1)
	st.add_vertex(p2)
	st.add_vertex(p3)
	st.add_vertex(p1)
	st.add_vertex(p3)
	st.add_vertex(p4)


## Toit complet (deux pans croisés) avec faîtage doré optionnel.
static func roof(parent: Node3D, w: float, d: float, h: float, over: float, mat: Material,
		pos: Vector3, gold: Material = null) -> Node3D:
	var g := Node3D.new()
	g.position = pos
	parent.add_child(g)
	mesh(g, roof_mesh(w, d, h, over), mat)
	mesh(g, roof_mesh(d, w * 0.55, h * 0.92, over), mat, Vector3.ZERO, Vector3(0, PI / 2, 0))
	if gold:
		box(g, Vector3(0.22, 0.22, d + over * 2.0), gold, Vector3(0, h, 0))
	return g
