extends CanvasLayer
## Interface : menu de départ, HUD, anneau de capture, quiz, bandeaux.

signal start_requested(player_name: String, gender: String)
signal quiz_answered(ok: bool)
signal quiz_closed

const ORANGE := Color(0.976, 0.62, 0.1)
const NAVY := Color(0.08, 0.11, 0.17, 0.92)
const INK := Color(0.95, 0.97, 1.0)
const MUTED := Color(0.62, 0.69, 0.78)

var font: SystemFont
var menu: Control
var hud: Control
var quiz: Control
var banner: Label
var toast: Label
var objective: Label
var map_label: Label
var fps_label: Label
var ring: Ring
var ring_letter: Label

var _gender := ""
var _name_edit: LineEdit
var _play_btn: Button
var _q_label: Label
var _q_tag: Label
var _q_buttons: Array[Button] = []
var _q_feedback: Label
var _q_next: Button
var _q_correct := 0


class Ring extends Control:
	var progress := 0.0
	var col := Color(0.976, 0.62, 0.1)
	func _draw() -> void:
		var c := size / 2.0
		draw_circle(c, 46.0, Color(0.08, 0.11, 0.17, 0.75))
		draw_arc(c, 42.0, 0.0, TAU, 64, Color(1, 1, 1, 0.25), 7.0, true)
		draw_arc(c, 42.0, -PI / 2.0, -PI / 2.0 + TAU * progress, 64, col, 7.0, true)


func _ready() -> void:
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Bahnschrift", "Segoe UI", "Arial"])
	_build_hud()
	_build_menu()
	_build_quiz()
	banner = _label("", 96, ORANGE)
	banner.set_anchors_preset(Control.PRESET_FULL_RECT)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.modulate.a = 0.0
	banner.add_theme_constant_override("outline_size", 14)
	banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	add_child(banner)
	toast = _label("", 30, INK)
	toast.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toast.offset_top = 150
	toast.offset_bottom = 200
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.modulate.a = 0.0
	toast.add_theme_constant_override("outline_size", 10)
	toast.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	add_child(toast)
	fps_label = _label("", 16, MUTED)
	fps_label.position = Vector2(12, 860)
	fps_label.visible = false
	add_child(fps_label)


func _process(_delta: float) -> void:
	if fps_label.visible:
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()


# ---------- outils ----------
func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


func _panel_style(border := true) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = NAVY
	s.set_content_margin_all(26)
	s.corner_radius_top_left = 4
	s.corner_radius_bottom_right = 18
	if border:
		s.border_width_left = 6
		s.border_color = ORANGE
	return s


func _button(text: String, primary := true) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 24)
	var n := StyleBoxFlat.new()
	n.bg_color = ORANGE if primary else Color(1, 1, 1, 0.08)
	n.set_content_margin_all(12)
	n.content_margin_left = 22
	n.content_margin_right = 22
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = ORANGE.lightened(0.2) if primary else Color(0.976, 0.62, 0.1, 0.3)
	var d := n.duplicate() as StyleBoxFlat
	d.bg_color = Color(0.35, 0.39, 0.47)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	b.add_theme_stylebox_override("disabled", d)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", Color(0.08, 0.11, 0.17) if primary else INK)
	b.add_theme_color_override("font_hover_color", Color(0.08, 0.11, 0.17) if primary else INK)
	b.add_theme_color_override("font_disabled_color", Color(0.8, 0.82, 0.86))
	return b


func _centered_panel(width: float) -> PanelContainer:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(width, 0)
	p.add_theme_stylebox_override("panel", _panel_style())
	center.add_child(p)
	return p


# ---------- menu ----------
func _build_menu() -> void:
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(menu)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.1, 0.35)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(dim)
	var p := _centered_panel(680)
	menu.add_child(p.get_parent())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(_label("SECRET SANTA 2026 · ÉDITION 3D", 18, ORANGE))
	v.add_child(_label("DE KANEZAKA", 64, INK))
	v.add_child(_label("JUSQU'À MARS", 64, ORANGE))
	var lead := _label("Capture les points du sanctuaire. Chaque point cache une question sur Kiriko, Juno et Overwatch.", 20, MUTED)
	lead.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(lead)
	v.add_child(_label("TON PSEUDO", 18, MUTED))
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Entre ton nom…"
	_name_edit.max_length = 22
	_name_edit.add_theme_font_override("font", font)
	_name_edit.add_theme_font_size_override("font_size", 24)
	_name_edit.text_changed.connect(func(_t): _check_menu())
	v.add_child(_name_edit)
	v.add_child(_label("TU PRÉFÈRES QU'ON TE GENRE…", 18, MUTED))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	var bf := _button("Au féminin", false)
	var bm := _button("Au masculin", false)
	bf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bf.toggle_mode = true
	bm.toggle_mode = true
	bf.pressed.connect(_set_gender.bind("f", bf, bm))
	bm.pressed.connect(_set_gender.bind("m", bm, bf))
	h.add_child(bf)
	h.add_child(bm)
	_play_btn = _button("JOUER")
	_play_btn.disabled = true
	_play_btn.pressed.connect(func(): start_requested.emit(_name_edit.text.strip_edges(), _gender))
	v.add_child(_play_btn)
	var help := _label("ZQSD / WASD : bouger · Espace : sauter · Shift : élan · Souris : caméra · Molette : zoom · Échap : libérer la souris · F2 : qualité", 15, MUTED)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(help)
	v.add_child(_label("Fan game gratuit, sans but commercial. Overwatch, Kiriko et Juno appartiennent à Blizzard Entertainment.", 13, Color(0.5, 0.56, 0.64)))


func _set_gender(g: String, on: Button, off: Button) -> void:
	_gender = g
	on.button_pressed = true
	off.button_pressed = false
	_check_menu()


func _check_menu() -> void:
	_play_btn.disabled = _name_edit.text.strip_edges() == "" or _gender == ""


func hide_menu() -> void:
	menu.visible = false
	hud.visible = true


# ---------- HUD ----------
func _build_hud() -> void:
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.visible = false
	add_child(hud)
	var box := PanelContainer.new()
	var st := _panel_style()
	st.set_content_margin_all(14)
	box.add_theme_stylebox_override("panel", st)
	box.position = Vector2(20, 18)
	hud.add_child(box)
	var v := VBoxContainer.new()
	box.add_child(v)
	map_label = _label("CARTE 1 · KANEZAKA", 16, ORANGE)
	v.add_child(map_label)
	objective = _label("Capture les points 0/4", 28, INK)
	v.add_child(objective)
	ring = Ring.new()
	ring.custom_minimum_size = Vector2(100, 100)
	ring.size = Vector2(100, 100)
	ring.set_anchors_preset(Control.PRESET_CENTER_TOP)
	ring.offset_left = -50
	ring.offset_right = 50
	ring.offset_top = 20
	ring.offset_bottom = 120
	ring.visible = false
	hud.add_child(ring)
	ring_letter = _label("A", 48, INK)
	ring_letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ring_letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ring_letter.set_anchors_preset(Control.PRESET_FULL_RECT)
	ring.add_child(ring_letter)


func show_capture(letter: String, p: float, col: Color) -> void:
	ring.visible = true
	ring.progress = p
	ring.col = col
	ring_letter.text = letter
	ring.queue_redraw()


func hide_capture() -> void:
	ring.visible = false


func set_objective(text: String, map_name := "") -> void:
	objective.text = text
	if map_name != "":
		map_label.text = map_name


func show_banner(text: String, col := ORANGE) -> void:
	banner.text = text
	banner.add_theme_color_override("font_color", col)
	banner.scale = Vector2(1.4, 1.4)
	banner.pivot_offset = banner.size / 2.0
	var tw := create_tween()
	tw.tween_property(banner, "modulate:a", 1.0, 0.2)
	tw.parallel().tween_property(banner, "scale", Vector2.ONE, 0.25)
	tw.tween_interval(1.2)
	tw.tween_property(banner, "modulate:a", 0.0, 0.4)


func show_toast(text: String) -> void:
	toast.text = text
	var tw := create_tween()
	tw.tween_property(toast, "modulate:a", 1.0, 0.2)
	tw.tween_interval(2.2)
	tw.tween_property(toast, "modulate:a", 0.0, 0.4)


# ---------- quiz ----------
func _build_quiz() -> void:
	var p := _centered_panel(760)
	quiz = p.get_parent()
	quiz.visible = false
	add_child(quiz)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	_q_tag = _label("KIRIKO · POINT A", 18, ORANGE)
	v.add_child(_q_tag)
	_q_label = _label("", 28, INK)
	_q_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_q_label)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	v.add_child(grid)
	for i in range(4):
		var b := _button("", false)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 58)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var idx := i
		b.pressed.connect(func(): _answer(idx))
		grid.add_child(b)
		_q_buttons.append(b)
	_q_feedback = _label("", 20, INK)
	_q_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_q_feedback)
	_q_next = _button("CONTINUER")
	_q_next.size_flags_horizontal = Control.SIZE_SHRINK_END
	_q_next.pressed.connect(_close_quiz)
	v.add_child(_q_next)


func _close_quiz() -> void:
	quiz.visible = false
	quiz_closed.emit()


func open_quiz(q: Dictionary, tag: String) -> void:
	_q_tag.text = tag
	_q_label.text = q["q"]
	var answers: Array = q["a"].duplicate()
	var correct: String = answers[0]
	answers.shuffle()
	_q_correct = answers.find(correct)
	for i in range(4):
		var b := _q_buttons[i]
		b.text = "  " + "ABCD"[i] + "   " + str(answers[i])
		b.disabled = false
		b.modulate = Color.WHITE
	_q_feedback.text = ""
	_q_feedback.set_meta("e", q["e"])
	_q_next.visible = false
	quiz.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _answer(i: int) -> void:
	var ok := i == _q_correct
	for k in range(4):
		_q_buttons[k].disabled = true
		if k == _q_correct:
			_q_buttons[k].modulate = Color(0.55, 1.0, 0.75)
		elif k == i:
			_q_buttons[k].modulate = Color(1.0, 0.55, 0.55)
	var title := "Bien joué ! " if ok else "Raté de peu… "
	_q_feedback.text = title + str(_q_feedback.get_meta("e"))
	_q_feedback.add_theme_color_override("font_color", Color(0.55, 1.0, 0.75) if ok else Color(1.0, 0.6, 0.6))
	_q_next.visible = true
	quiz_answered.emit(ok)
