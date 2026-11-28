extends Control
## Dessin du diplôme (2000 x 1414 px, format A4 paysage).
## Rendu dans un SubViewport par main.gd, puis exporté en image et en PDF.
## Pseudo « Nozomi » : édition légendaire (cadre arc-en-ciel, titre spécial).

const W := 2000.0
const H := 1414.0
const ORANGE := Color("f99e1a")
const NAVY := Color("141c2b")
const RAINBOW := [Color("d8364a"), Color("f99e1a"), Color("ffe08a"), Color("e85fb8"), Color("9b6bff")]
const MONTHS := ["janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août",
	"septembre", "octobre", "novembre", "décembre"]

var data := {}
var f_title: SystemFont
var f_body: SystemFont
var f_script: SystemFont


func _init() -> void:
	size = Vector2(W, H)
	f_title = _font(["Avenir Next Condensed", "Futura", "Bahnschrift", "DIN Condensed", "Arial Narrow", "Arial"], 700)
	f_body = _font(["Avenir Next", "Segoe UI", "Helvetica Neue", "Arial"], 600)
	f_script = _font(["Snell Roundhand", "Apple Chancery", "Segoe Script", "Brush Script MT", "Georgia"], 400)


func _font(names: Array, weight: int) -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(names)
	f.font_weight = weight
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	return f


func _g(fem: String, masc: String) -> String:
	return fem if data.get("gender", "m") == "f" else masc


func _ctext(text: String, y: float, font: Font, fsize: int, col: Color, x := W / 2.0) -> void:
	draw_string(font, Vector2(x - W / 2.0, y), text, HORIZONTAL_ALIGNMENT_CENTER, W, fsize, col)


func _fit(text: String, font: Font, start: int, max_w: float, min_size: int) -> int:
	var s := start
	while s > min_size and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > max_w:
		s -= 6
	return s


func _chamfer(m: float, cut: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(m + cut, m), Vector2(W - m, m), Vector2(W - m, H - m - cut),
		Vector2(W - m - cut, H - m), Vector2(m, H - m), Vector2(m, m + cut)])


func _skew_rect(x: float, y: float, w: float, h: float, col: Color) -> void:
	var s := h * 0.25
	draw_colored_polygon(PackedVector2Array([Vector2(x + s, y), Vector2(x + w + s, y),
		Vector2(x + w - s, y + h), Vector2(x - s, y + h)]), col)


## Bande horizontale en dégradé (plusieurs couleurs).
func _gradient_band(x: float, y: float, w: float, h: float, cols: Array) -> void:
	var n := cols.size() - 1
	for i in range(n):
		var x0 := x + w * float(i) / n
		var x1 := x + w * float(i + 1) / n
		draw_polygon(PackedVector2Array([Vector2(x0, y), Vector2(x1, y), Vector2(x1, y + h), Vector2(x0, y + h)]),
			PackedColorArray([cols[i], cols[i + 1], cols[i + 1], cols[i]]))


func _draw() -> void:
	var sp: bool = data.get("special", false)
	var score: int = data.get("score", 0)
	var total: int = data.get("total", 8)
	var name_txt: String = data.get("name", "Agent")
	var cx := W / 2.0
	var stripe: Array = RAINBOW if sp else [ORANGE, Color("ffcf7a"), ORANGE]

	# fond et carte
	draw_rect(Rect2(0, 0, W, H), Color("2a1430") if sp else NAVY)
	var card := _chamfer(36, 70)
	var c_top := Color("fffaf2") if sp else Color.WHITE
	var c_bot := Color("f6e3e9") if sp else Color("e2e8f1")
	var cols := PackedColorArray()
	for p in card:
		cols.append(c_top.lerp(c_bot, (p.x / W + p.y / H) * 0.5))
	draw_polygon(card, cols)
	# hexagones décoratifs
	var hex_col := Color(0.85, 0.21, 0.29, 0.08) if sp else Color(0.08, 0.11, 0.17, 0.06)
	for i in range(14):
		var hx := float((i * 173) % int(W))
		var hy := 200.0 + float((i * 389) % 1000)
		var hr := 40.0 + (i % 4) * 25.0
		var pts := PackedVector2Array()
		for k in range(7):
			var a := k / 6.0 * TAU
			pts.append(Vector2(hx + hr * cos(a), hy + hr * sin(a)))
		draw_polyline(pts, hex_col, 3.0, true)
	_gradient_band(36, 36, W - 72, 22, stripe)
	var border := _chamfer(70, 50)
	border.append(border[0])
	if sp:
		var n := border.size() - 1
		for i in range(n):
			draw_line(border[i], border[i + 1], RAINBOW[i % RAINBOW.size()], 8.0, true)
	else:
		draw_polyline(border, ORANGE, 5.0, true)

	var y := 172.0
	if sp:
		var t := "✦ ÉDITION LÉGENDAIRE ✦"
		var tw := f_title.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x + 60
		_skew_rect(cx - tw / 2.0, 108, tw, 52, ORANGE)
		_ctext(t, 148, f_title, 40, NAVY)
		y = 212.0
	_ctext("SECRET SANTA 2026 · KANEZAKA × RED PROMISE" if sp else "ACADÉMIE DES SUPPORTS", y, f_title, 44,
		Color("b8202f") if sp else Color("8a5a10"))
	y += 132.0
	_ctext("DIPLÔME LÉGENDAIRE" if sp else "DIPLÔME OFFICIEL", y, f_title, 140 if sp else 150,
		Color("b8202f") if sp else NAVY)
	y += 58.0
	_ctext("est fièrement décerné à notre héroïne" if sp else "est décerné à", y, f_body, 40, Color("5a6478"))

	# pseudo
	if sp:
		var s := _fit(name_txt, f_script, 200, 1300, 90)
		y += 165.0
		_ctext(name_txt, y, f_script, s, Color("2a1640"))
	else:
		var up := name_txt.to_upper()
		var s2 := _fit(up, f_title, 180, 1400, 80)
		y += 170.0
		_ctext(up, y, f_title, s2, NAVY)

	# rang
	y += 34.0
	var rk: String = "MAIN KIRIKO & JUNO · CERTIFIÉE LÉGENDAIRE" if sp else String(data.get("rank", "")).to_upper()
	var rw := f_title.get_string_size(rk, HORIZONTAL_ALIGNMENT_LEFT, -1, 56).x + 90
	if sp:
		_skew_rect(cx - rw / 2.0, y, rw, 74, Color("c2304a"))
	else:
		_skew_rect(cx - rw / 2.0, y, rw, 74, NAVY)
	_ctext(rk, y + 56, f_title, 56, Color.WHITE if sp else ORANGE)
	y += 74.0

	# texte
	var body := ""
	if sp:
		body = "Mission « De Kanezaka jusqu'à Mars » accomplie avec %d/%d. Rang obtenu : %s." % [score, total, data.get("rank", "")]
	else:
		var pl := "s" if score > 1 else ""
		body = "Pour avoir mené la mission « De Kanezaka jusqu'à Mars » avec %d bonne%s réponse%s sur %d. %s" % [score, pl, pl, total, data.get("rank_text", "")]
	var bw := 1500.0 if sp else 1400.0
	var bsize := 34 if sp else 36
	y += 62.0
	draw_multiline_string(f_body, Vector2(cx - bw / 2.0, y), body, HORIZONTAL_ALIGNMENT_CENTER, bw, bsize, -1, Color("2b3446"))
	var bh := f_body.get_multiline_string_size(body, HORIZONTAL_ALIGNMENT_CENTER, bw, bsize).y
	y += bh - bsize + 20.0

	# statistiques
	y += 36.0
	var stats := [
		["%d/%d" % [score, total], "SCORE"],
		["%d/%d" % [data.get("k_ok", 0), data.get("k_n", 0)], "KIRIKO"],
		["%d/%d" % [data.get("j_ok", 0), data.get("j_n", 0)], "JUNO"],
		[_fmt_time(data.get("time", 0.0)), "TEMPS"],
		["%d/%d" % [data.get("bonus", 0), data.get("bonus_n", 0)], "BONUS"],
	]
	var box_w := 230.0
	var box_h := 96.0 if sp else 104.0
	var gap := 26.0
	var bx := cx - (stats.size() * box_w + (stats.size() - 1) * gap) / 2.0
	for st in stats:
		_skew_rect(bx, y, box_w, box_h, NAVY)
		_ctext(st[0], y + (60 if sp else 64), f_title, 62 if sp else 68, ORANGE, bx + box_w / 2.0)
		_ctext(st[1], y + box_h - 14, f_body, 20, Color("9fb0c8"), bx + box_w / 2.0)
		bx += box_w + gap
	y += box_h

	# lettre (Nozomi)
	if sp:
		y += 40.0
		var msg: String = data.get("message", "")
		draw_multiline_string(f_script, Vector2(cx - 725, y + 40), msg, HORIZONTAL_ALIGNMENT_CENTER, 1450, 50, 2, Color("6e1a3a"))

	# signatures
	var fy := H - 200.0
	for sig in [[W * 0.25, "Sanctuaire de Kanezaka", "MAÎTRISE DES OFUDA"], [W * 0.75, "Mission Red Promise", "CONTRÔLE ORBITAL · MARS"]]:
		var x: float = sig[0]
		_ctext(sig[1], fy, f_script, 54, NAVY, x)
		draw_line(Vector2(x - 220, fy + 18), Vector2(x + 220, fy + 18), Color("9aa6b8"), 2.0, true)
		_ctext(sig[2], fy + 52, f_body, 22, Color("6a7488"), x)

	# sceau
	var sx := cx
	var sy := H - 212.0
	var star := PackedVector2Array()
	for i in range(48):
		var a := i / 48.0 * TAU
		var r := 78.0 if i % 2 == 1 else 90.0
		star.append(Vector2(sx + r * cos(a), sy + r * sin(a)))
	draw_colored_polygon(star, Color("e85fb8") if sp else ORANGE)
	draw_circle(Vector2(sx, sy), 70, NAVY)
	draw_arc(Vector2(sx, sy), 58, 0, TAU, 64, ORANGE, 3.0, true)
	_ctext("%d/%d" % [score, total], sy + 14, f_title, 56, ORANGE, sx)
	_ctext("LÉGENDAIRE" if sp else _g("CERTIFIÉE", "CERTIFIÉ"), sy + 42, f_title, 22, Color.WHITE, sx)

	var d := Time.get_date_dict_from_system()
	_ctext("Remis le %d %s %d" % [d["day"], MONTHS[d["month"] - 1], d["year"]], H - 92, f_body, 28, Color("6a7488"))
	_ctext("Fan game gratuit · Overwatch, Kiriko et Juno appartiennent à Blizzard Entertainment", H - 56, f_body, 18, Color("9aa6b8"))


static func _fmt_time(t: float) -> String:
	var s := int(t)
	return "%d:%02d" % [int(s / 60.0), s % 60]
