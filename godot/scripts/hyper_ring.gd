extends Node3D
## Hyper-anneau (Mars) : le traverser donne un boost de vitesse.

const Mats = preload("res://scripts/mats.gd")

const RADIUS := 2.2
var cooldown := 0.0
var _mat: StandardMaterial3D
var _ring: MeshInstance3D
var _t := 0.0


func build() -> void:
	_mat = Mats.emissive(Color(1.0, 0.42, 0.78), 4.0)
	var tm := TorusMesh.new()
	tm.inner_radius = RADIUS - 0.14
	tm.outer_radius = RADIUS + 0.06
	tm.rings = 64
	tm.ring_segments = 16
	_ring = Mats.mesh(self, tm, _mat, Vector3.ZERO, Vector3(PI / 2.0, 0, 0))
	var inner := Mats.emissive(Color(1.0, 0.6, 0.9), 1.0, 0.08)
	var disc := CylinderMesh.new()
	disc.top_radius = RADIUS - 0.15
	disc.bottom_radius = RADIUS - 0.15
	disc.height = 0.01
	disc.radial_segments = 48
	Mats.mesh(self, disc, inner, Vector3.ZERO, Vector3(PI / 2.0, 0, 0))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.45, 0.8)
	l.light_energy = 1.5
	l.omni_range = 7.0
	add_child(l)


## Vrai si le point (centre du joueur) traverse l'anneau.
func hit(p: Vector3) -> bool:
	if cooldown > 0.0:
		return false
	var local := to_local(p)
	if abs(local.z) < 0.9 and Vector2(local.x, local.y).length() < RADIUS:
		cooldown = 1.5
		return true
	return false


func _process(delta: float) -> void:
	_t += delta
	cooldown = max(0.0, cooldown - delta)
	var pulse := 4.0 + sin(_t * 3.0) * 1.2
	_mat.emission_energy_multiplier = 9.0 if cooldown > 1.0 else pulse
