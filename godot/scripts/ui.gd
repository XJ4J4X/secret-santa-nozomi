extends CanvasLayer
## Interface : menu de départ, HUD, anneau de capture, quiz, bandeaux.

signal start_requested(player_name: String, gender: String)
signal intro_done
signal quiz_answered(ok: bool)
signal quiz_closed
signal pdf_requested
signal replay_requested
signal mute_toggled

const Settings = preload("res://scripts/settings.gd")
const Sfx = preload("res://scripts/sfx.gd")
const Questions = preload("res://scripts/questions.gd")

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
var intro: Control
var end_panel: Control
var fade: ColorRect
var gender := "m"

var _intro_title: Label
var _intro_text: Label
var _intro_mission: Label
var _time_label: Label
var _bonus_label: Label
var _dash_bar: ProgressBar
var _mute_btn: Button
var _end_title: Label
var _end_rank: Label
var _end_text: Label
var _end_stats: Label
var _end_preview: TextureRect
var _end_pdf: Button
var _end_info: Label

var _gender := ""
var _bf: Button
var _bm: Button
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
	_build_intro()
	_build_quiz()
	_build_end()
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
	fps_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	fps_label.offset_top = -30
	fps_label.offset_left = 12
	fps_label.visible = false
	add_child(fps_label)
	fade = ColorRect.new()
	fade.color = Color(1, 0.96, 0.98, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)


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
	_bf = bf
	_bm = bm
	_play_btn = _button("JOUER")
	_play_btn.disabled = true
	_play_btn.pressed.connect(func():
		Sfx.play("click")
		start_requested.emit(_name_edit.text.strip_edges(), _gender))
	v.add_child(_play_btn)
	var help := _label("ZQSD / WASD : bouger · Espace : sauter · Shift : dash · Souris : caméra · Molette : zoom · E : saluer · R : danser · M : son · Échap : libérer la souris · F2 : qualité", 15, MUTED)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(help)
	v.add_child(_label("Fan game gratuit, sans but commercial. Overwatch, Kiriko et Juno appartiennent à Blizzard Entertainment.", 13, Color(0.5, 0.56, 0.64)))


func prefill(p_name: String, p_gender: String) -> void:
	_name_edit.text = p_name
	if p_gender == "f":
		_set_gender("f", _bf, _bm)
	elif p_gender == "m":
		_set_gender("m", _bm, _bf)
	_check_menu()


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
	var right := PanelContainer.new()
	var st2 := _panel_style()
	st2.set_content_margin_all(14)
	right.add_theme_stylebox_override("panel", st2)
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.offset_left = -240
	right.offset_right = -20
	right.offset_top = 18
	hud.add_child(right)
	var rv := VBoxContainer.new()
	right.add_child(rv)
	_time_label = _label("TEMPS 0:00", 22, INK)
	rv.add_child(_time_label)
	_bonus_label = _label("OFUDA 0/8", 22, Color(1.0, 0.85, 0.6))
	rv.add_child(_bonus_label)
	rv.add_child(_label("DASH (SHIFT)", 14, MUTED))
	_dash_bar = ProgressBar.new()
	_dash_bar.show_percentage = false
	_dash_bar.custom_minimum_size = Vector2(190, 8)
	_dash_bar.max_value = 1.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.12)
	var fg := StyleBoxFlat.new()
	fg.bg_color = ORANGE
	_dash_bar.add_theme_stylebox_override("background", bg)
	_dash_bar.add_theme_stylebox_override("fill", fg)
	rv.add_child(_dash_bar)
	_mute_btn = _button("", false)
	_mute_btn.add_theme_font_size_override("font_size", 16)
	_mute_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_mute_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_mute_btn.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_mute_btn.offset_right = -20
	_mute_btn.offset_bottom = -20
	_mute_btn.pressed.connect(func(): mute_toggled.emit())
	add_child(_mute_btn)
	refresh_mute()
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


func refresh_mute() -> void:
	_mute_btn.text = "SON : COUPÉ (M)" if Settings.v["muted"] else "SON : ACTIVÉ (M)"


func set_stats(time_s: float, bonus_name: String, bonus: int, bonus_n: int, dash: float) -> void:
	var t := int(time_s)
	_time_label.text = "TEMPS %d:%02d" % [int(t / 60.0), t % 60]
	_bonus_label.text = "%s %d/%d" % [bonus_name, bonus, bonus_n]
	_dash_bar.value = dash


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
	Sfx.play("banner", -6.0)
	banner.text = text
	banner.add_theme_color_override("font_color", col)
	banner.scale = Vector2(1.4, 1.4)
	banner.pivot_offset = banner.size / 2.0
	var tw := create_tween()
	tw.tween_property(banner, "modulate:a", 1.0, 0.2)
	tw.parallel().tween_property(banner, "scale", Vector2.ONE, 0.25)
	tw.tween_interval(1.2)
	tw.tween_property(banner, "modulate:a", 0.0, 0.4)


var _toast_tw: Tween


func show_toast(text: String, col := INK) -> void:
	toast.text = text
	toast.add_theme_color_override("font_color", col)
	if _toast_tw:
		_toast_tw.kill()
	var tw := create_tween()
	_toast_tw = tw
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
	Sfx.play("click")
	quiz.visible = false
	quiz_closed.emit()


func open_quiz(q: Dictionary, tag: String) -> void:
	_q_tag.text = tag
	_q_tag.add_theme_color_override("font_color", Questions.TAG_COLOR.get(q.get("tag", "ow"), ORANGE))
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
	var yes := ["Point capturé ! ", "Bien joué ! ", "Exactement ! ", "Imparable ! ", "Comme une pro ! " if gender == "f" else "Comme un pro ! "]
	var no := ["Raté de peu ! ", "Pas tout à fait… ", "Presque ! ", "Oups ! "]
	var title: String = yes.pick_random() if ok else no.pick_random()
	Sfx.play("right" if ok else "wrong")
	_q_feedback.text = title + str(_q_feedback.get_meta("e"))
	_q_feedback.add_theme_color_override("font_color", Color(0.55, 1.0, 0.75) if ok else Color(1.0, 0.6, 0.6))
	_q_next.visible = true
	quiz_answered.emit(ok)



# ---------- briefing ----------
func _build_intro() -> void:
	var p := _centered_panel(720)
	intro = p.get_parent()
	intro.visible = false
	add_child(intro)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(_label("BRIEFING DE MISSION", 18, ORANGE))
	_intro_title = _label("", 44, INK)
	_intro_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_intro_title)
	_intro_mission = _label("", 30, ORANGE)
	_intro_mission.visible = false
	v.add_child(_intro_mission)
	_intro_text = _label("", 22, MUTED)
	_intro_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_intro_text)
	var tips := _label("Reste sur un point hexagonal pour le capturer. La flèche au-dessus de ta tête montre le prochain objectif. Bonus : ramasse les ofuda à Kanezaka et les éclats d'étoile sur Mars.", 18, MUTED)
	tips.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(tips)
	var go := _button("C'EST PARTI !")
	go.size_flags_horizontal = Control.SIZE_SHRINK_END
	go.pressed.connect(func():
		Sfx.play("click")
		intro.visible = false
		intro_done.emit())
	v.add_child(go)


func show_intro(title: String, text: String, mission := "") -> void:
	_intro_title.text = title
	_intro_text.text = text
	_intro_mission.text = mission
	_intro_mission.visible = mission != ""
	intro.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


# ---------- fin de mission ----------
func _build_end() -> void:
	var p := _centered_panel(1000)
	end_panel = p.get_parent()
	end_panel.visible = false
	add_child(end_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(_label("MISSION TERMINÉE", 18, ORANGE))
	_end_title = _label("", 46, INK)
	v.add_child(_end_title)
	_end_rank = _label("", 30, ORANGE)
	v.add_child(_end_rank)
	_end_text = _label("", 19, MUTED)
	_end_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_end_text)
	_end_stats = _label("", 22, INK)
	v.add_child(_end_stats)
	_end_preview = TextureRect.new()
	_end_preview.custom_minimum_size = Vector2(560, 396)
	_end_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_end_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	v.add_child(_end_preview)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(h)
	var replay := _button("REJOUER", false)
	replay.pressed.connect(func(): replay_requested.emit())
	h.add_child(replay)
	_end_pdf = _button("ENREGISTRER LE DIPLÔME (PDF)")
	_end_pdf.pressed.connect(func():
		Sfx.play("click")
		pdf_requested.emit())
	h.add_child(_end_pdf)
	_end_info = _label("", 16, MUTED)
	_end_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_end_info)


func show_end(title: String, rank: String, text: String, stats: String) -> void:
	_end_title.text = title
	_end_rank.text = rank
	_end_text.text = text
	_end_stats.text = stats
	_end_info.text = "Ton diplôme se prépare…"
	end_panel.visible = true
	hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func set_diploma_preview(tex: Texture2D) -> void:
	_end_preview.texture = tex
	_end_info.text = ""


func set_end_info(text: String) -> void:
	_end_info.text = text


# ---------- fondu ----------
func fade_to(alpha: float, duration: float) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", alpha, duration)
	await tw.finished
