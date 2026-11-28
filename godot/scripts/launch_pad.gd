extends Node3D
## Plateforme de lancement vers Mars. Éteinte tant que les 4 points ne sont
## pas capturés, puis s'allume (anneaux lumineux + colonne d'étincelles).

const Mats = preload("res://scripts/mats.gd")

const RADIUS := 2.2
var active := false
var _rings: Array[MeshInstance3D] = []
var _glow: StandardMaterial3D
var _beam: GPUParticles3D
var _light: OmniLight3D
var _label: Label3D
var _t := 0.0


func build() -> void:
	var metal := Mats.pbr(Color(0.2, 0.22, 0.27), 0.3, 0.9, 0.04, 0.3, 1.0)
	var trim := Mats.pbr(Color(0.85, 0.86, 0.9), 0.35, 0.6, 0.03)
	Mats.cyl(self, 2.5, 2.7, 0.3, metal, Vector3(0, 0.15, 0), false, 6)
	Mats.cyl(self, 2.25, 2.25, 0.05, trim, Vector3(0, 0.31, 0), false, 6)
	_glow = Mats.emissive(Color(0.95, 0.45, 0.85), 0.2)
	for i in range(3):
		var r := 0.7 + i * 0.6
		var tm := TorusMesh.new()
		tm.inner_radius = r - 0.06
		tm.outer_radius = r
		tm.rings = 48
		var mi := Mats.mesh(self, tm, _glow, Vector3(0, 0.36, 0))
		_rings.append(mi)
	_beam = GPUParticles3D.new()
	_beam.amount = 160
	_beam.lifetime = 1.6
	_beam.emitting = false
	_beam.visibility_aabb = AABB(Vector3(-3, 0, -3), Vector3(6, 14, 6))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = 1.8
	pm.emission_ring_inner_radius = 0.4
	pm.emission_ring_height = 0.1
	pm.direction = Vector3.UP
	pm.spread = 4.0
	pm.initial_velocity_min = 4.0
	pm.initial_velocity_max = 7.0
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.5
	pm.scale_max = 1.0
	_beam.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.08, 0.3)
	var qm := Mats.emissive(Color(1.0, 0.6, 0.9), 4.0, 0.8)
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = qm
	_beam.draw_pass_1 = q
	_beam.position = Vector3(0, 0.4, 0)
	add_child(_beam)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.5, 0.85)
	_light.light_energy = 0.0
	_light.omni_range = 9.0
	_light.position = Vector3(0, 1.5, 0)
	add_child(_light)
	_label = Label3D.new()
	_label.text = "DÉCOLLAGE · MARS"
	_label.font_size = 96
	_label.pixel_size = 0.008
	_label.outline_size = 18
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.modulate = Color(1.0, 0.75, 0.95)
	_label.position = Vector3(0, 3.2, 0)
	_label.visible = false
	add_child(_label)


func activate() -> void:
	active = true
	_glow.emission_energy_multiplier = 4.0
	_beam.emitting = true
	_label.visible = true
	create_tween().tween_property(_light, "light_energy", 2.5, 0.6)


func _process(delta: float) -> void:
	if not active:
		return
	_t += delta
	for i in range(_rings.size()):
		var k := fmod(_t * 0.8 + i / 3.0, 1.0)
		_rings[i].position.y = 0.36 + k * 2.4
		_rings[i].scale = Vector3.ONE * (1.0 - k * 0.4)
	_label.position.y = 3.2 + sin(_t * 2.0) * 0.12
