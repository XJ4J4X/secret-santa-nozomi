extends Node3D
## Bonus à ramasser : ofuda (talisman en papier) à Kanezaka,
## éclat d'étoile sur Mars. Flotte, tourne et brille doucement.

const Mats = preload("res://scripts/mats.gd")

var kind := "ofuda"
var taken := false
var color := Color(1.0, 0.85, 0.6)
var _base_y := 0.0
var _t := 0.0
var _body: Node3D


func setup(p_kind: String) -> void:
	kind = p_kind
	_t = randf() * TAU
	_base_y = position.y
	_body = Node3D.new()
	add_child(_body)
	if kind == "ofuda":
		color = Color(1.0, 0.55, 0.35)
		var paper := Mats.pbr(Color(0.96, 0.92, 0.82), 0.9, 0.0, 0.04)
		paper.cull_mode = BaseMaterial3D.CULL_DISABLED
		paper.emission_enabled = true
		paper.emission = Color(1.0, 0.85, 0.65)
		paper.emission_energy_multiplier = 0.6
		var ink := Mats.emissive(Color(0.85, 0.12, 0.1), 1.6)
		Mats.box(_body, Vector3(0.34, 0.62, 0.015), paper, Vector3.ZERO)
		Mats.box(_body, Vector3(0.06, 0.42, 0.02), ink, Vector3(0, -0.02, 0))
		Mats.box(_body, Vector3(0.22, 0.05, 0.02), ink, Vector3(0, 0.2, 0))
		Mats.sphere(_body, 0.05, ink, Vector3(0, -0.24, 0), 8)
	else:
		color = Color(1.0, 0.86, 0.35)
		var star := Mats.emissive(color, 5.0)
		var sm := SphereMesh.new()
		sm.radius = 0.3
		sm.height = 0.8
		sm.radial_segments = 4
		sm.rings = 2
		Mats.mesh(_body, sm, star)
		var halo := Mats.emissive(Color(1.0, 0.7, 0.4), 1.5, 0.25)
		Mats.sphere(_body, 0.55, halo, Vector3.ZERO, 16)
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = 1.2
	l.omni_range = 3.5
	add_child(l)


func _process(delta: float) -> void:
	if taken:
		return
	_t += delta
	_body.rotation.y += delta * 1.6
	position.y = _base_y + sin(_t * 2.0) * 0.15


func collect() -> void:
	taken = true
	var tw := create_tween()
	tw.tween_property(self, "position:y", position.y + 1.2, 0.35)
	tw.parallel().tween_property(self, "scale", Vector3.ONE * 0.01, 0.35)
	tw.tween_callback(queue_free)
