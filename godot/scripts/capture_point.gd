extends Node3D
## Point de capture hexagonal (objectif lettré A/B/C/D).

const Mats = preload("res://scripts/mats.gd")

var letter := "A"
var question: Dictionary = {}
var done := false
var color := Color(1.0, 0.3, 0.35)

var _fill: MeshInstance3D
var _fill_mat: StandardMaterial3D
var _rim_mat: StandardMaterial3D
var _beam: MeshInstance3D
var _label: Label3D
var _light: OmniLight3D
var _t := 0.0


func setup(p_letter: String, p_question: Dictionary, p_color: Color) -> void:
	letter = p_letter
	question = p_question
	color = p_color
	var metal := Mats.pbr(Color(0.16, 0.19, 0.25), 0.35, 0.8, 0.05, 0.3, 1.0)
	var plate := Mats.pbr(Color(0.24, 0.28, 0.36), 0.4, 0.6, 0.05, 0.2, 1.0)
	Mats.cyl(self, 2.9, 3.1, 0.35, metal, Vector3(0, 0.17, 0), false, 6)
	_rim_mat = Mats.emissive(color, 4.0)
	Mats.cyl(self, 2.72, 2.72, 0.06, _rim_mat, Vector3(0, 0.36, 0), false, 6)
	Mats.cyl(self, 2.45, 2.45, 0.08, plate, Vector3(0, 0.38, 0), false, 6)
	_fill_mat = Mats.emissive(color, 2.0, 0.45)
	_fill = Mats.cyl(self, 2.35, 2.35, 0.02, _fill_mat, Vector3(0, 0.44, 0), false, 6)
	_fill.scale = Vector3(0.01, 1, 0.01)
	for k in range(6):
		var a := k / 6.0 * TAU
		var p := Vector3(cos(a) * 2.85, 0, sin(a) * 2.85)
		Mats.box(self, Vector3(0.22, 0.9, 0.22), metal, p + Vector3(0, 0.6, 0))
		Mats.box(self, Vector3(0.24, 0.18, 0.24), _rim_mat, p + Vector3(0, 1.1, 0))
	_beam = Mats.cyl(self, 0.5, 1.6, 18.0, Mats.emissive(color, 1.5, 0.12), Vector3(0, 9, 0), false, 6)
	_label = Label3D.new()
	_label.text = letter
	_label.font_size = 180
	_label.pixel_size = 0.008
	_label.outline_size = 24
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.modulate = color.lightened(0.3)
	_label.position = Vector3(0, 3.4, 0)
	add_child(_label)
	_light = OmniLight3D.new()
	_light.light_color = color
	_light.light_energy = 1.6
	_light.omni_range = 8.0
	_light.position = Vector3(0, 1.2, 0)
	add_child(_light)


func set_progress(p: float) -> void:
	var s: float = clamp(p, 0.01, 1.0)
	_fill.scale = Vector3(s, 1, s)


func set_done(ok: bool) -> void:
	done = true
	var c := Color(0.25, 0.85, 0.6) if ok else Color(1.0, 0.3, 0.33)
	_rim_mat.albedo_color = c
	_rim_mat.emission = c
	_fill_mat.albedo_color = Color(c.r, c.g, c.b, 0.45)
	_fill_mat.emission = c
	_fill.scale = Vector3.ONE
	_beam.visible = false
	_label.modulate = c.lightened(0.3)
	_light.light_color = c


func _process(delta: float) -> void:
	_t += delta
	_label.position.y = 3.4 + sin(_t * 2.0) * 0.15
