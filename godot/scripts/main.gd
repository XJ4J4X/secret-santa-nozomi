extends Node3D
## Chef d'orchestre du jeu : menu → briefing → Kanezaka (4 points) →
## plateforme de lancement → Mars (4 points) → fin de mission + diplôme PDF.

const Inputs = preload("res://scripts/inputs.gd")
const Settings = preload("res://scripts/settings.gd")
const Sfx = preload("res://scripts/sfx.gd")
const Fx = preload("res://scripts/fx.gd")
const EnvBuilder = preload("res://scripts/env_builder.gd")
const Kanezaka = preload("res://scripts/kanezaka.gd")
const Mars = preload("res://scripts/mars.gd")
const Player = preload("res://scripts/player.gd")
const CapturePoint = preload("res://scripts/capture_point.gd")
const Pickup = preload("res://scripts/pickup.gd")
const HyperRing = preload("res://scripts/hyper_ring.gd")
const LaunchPad = preload("res://scripts/launch_pad.gd")
const Questions = preload("res://scripts/questions.gd")
const Diploma = preload("res://scripts/diploma.gd")
const Pdf = preload("res://scripts/pdf.gd")
const UI = preload("res://scripts/ui.gd")

const CAPTURE_RADIUS := 2.7
const SPECIAL_NAME := "nozomi"
const SPECIAL_MESSAGE := "Joyeux Secret Santa je ne suis pas tres fort pour les discours mais j'espere que ce petit jeux ta plus"

## Gardés en mémoire quand on clique sur « Rejouer ».
static var last_name := ""
static var last_gender := ""

var env_info: Dictionary
var world: Node3D
var player: Player
var ui: UI
var arrow: Node3D

var map := "k"
var state := "menu"   # menu, intro, play, quiz, launch, end
var points: Array = []
var pickups: Array = []
var rings: Array = []
var pad = null
var current_point: CapturePoint = null
var cap_t := 0.0
var _tick_q := 0

var player_name := ""
var gender := ""
var is_special := false
var results: Array = []   # [{tag, ok}]
var ofuda := 0
var stars := 0
var ofuda_n := 0
var stars_n := 0
var mission_time := 0.0
var diploma_image: Image


func _ready() -> void:
	Settings.load_all()
	Inputs.setup()
	add_child(Sfx.new())
	env_info = EnvBuilder.build(self, Settings.v["high_quality"])
	player = Player.new()
	add_child(player)
	player.frozen = true
	_build_arrow()
	ui = UI.new()
	add_child(ui)
	ui.start_requested.connect(_on_start)
	ui.intro_done.connect(_on_intro_done)
	ui.quiz_answered.connect(_on_answer)
	ui.quiz_closed.connect(_on_quiz_closed)
	ui.pdf_requested.connect(_on_pdf)
	ui.replay_requested.connect(_on_replay)
	ui.mute_toggled.connect(_toggle_mute)
	_load_map("k")
	ui.prefill(last_name, last_gender)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _g(f: String, m: String) -> String:
	return f if gender == "f" else m


static func normalize(s: String) -> String:
	# minuscules, sans accents ni espaces autour (« Nozomí » = « nozomi »)
	var out := ""
	var from := "àáâäãåèéêëìíîïòóôöõùúûüçñÿ"
	var to := "aaaaaaeeeeiiiiooooouuuucny"
	for ch in s.strip_edges().to_lower():
		var i := from.find(ch)
		out += to[i] if i >= 0 else ch
	return out


# ---------- cartes ----------
func _load_map(m: String) -> void:
	map = m
	if world:
		world.queue_free()
	points.clear()
	pickups.clear()
	rings.clear()
	current_point = null
	cap_t = 0.0
	if m == "k":
		world = Kanezaka.new()
	else:
		world = Mars.new()
	add_child(world)
	world.build()
	EnvBuilder.set_map(env_info, m)
	pad = world.get_pad()

	var qs := Questions.pick(m)
	var letters := ["A", "B", "C", "D"]
	var pts: Array = world.get_points()
	for i in range(pts.size()):
		var cp: CapturePoint = CapturePoint.new()
		world.add_child(cp)
		cp.position = pts[i]
		var q: Dictionary = qs[i]
		cp.setup(letters[i], q, Questions.TAG_COLOR[q["tag"]])
		points.append(cp)

	var kind := "ofuda" if m == "k" else "star"
	for pos in world.get_pickups():
		var pk: Pickup = Pickup.new()
		world.add_child(pk)
		pk.position = pos
		pk.setup(kind)
		pickups.append(pk)
	if m == "k":
		ofuda_n = pickups.size()
	else:
		stars_n = pickups.size()

	for rd in world.get_rings():
		var r: HyperRing = HyperRing.new()
		world.add_child(r)
		r.position = rd[0]
		r.rotation_degrees.y = rd[1]
		r.build()
		rings.append(r)

	player.bound_radius = world.get_bound()
	player.jump_velocity = Settings.v["jump_k"] if m == "k" else Settings.v["jump_m"]
	player.gravity = Settings.v["grav_k"] if m == "k" else Settings.v["grav_m"]
	player.teleport(world.get_spawn(), 0.0)
	_update_objective()


# ---------- menu & briefing ----------
func _on_start(p_name: String, p_gender: String) -> void:
	player_name = p_name
	gender = p_gender
	ui.gender = p_gender
	last_name = p_name
	last_gender = p_gender
	is_special = normalize(p_name) == SPECIAL_NAME
	ui.hide_menu()
	ui.hud.visible = false
	state = "intro"
	if is_special:
		ui.show_intro("Joyeux Secret Santa, " + player_name + " !",
			"Ton Secret Santa t'a préparé une mission rien que pour toi : sécurise le sanctuaire de Kanezaka, puis décolle vers Mars sur les traces de tes deux héroïnes préférées. Une récompense légendaire t'attend à la fin.",
			"Mission du jour : GAGNER")
	else:
		ui.show_intro(_g("Bienvenue, agente ", "Bienvenue, agent ") + player_name,
			"Sécurise Kanezaka puis Mars en capturant 4 points sur chaque carte. Réponds juste pour décrocher le meilleur rang. Prêt%s ?" % _g("e", ""))


func _on_intro_done() -> void:
	state = "play"
	ui.hud.visible = true
	player.frozen = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	ui.show_banner("KANEZAKA")
	get_tree().create_timer(1.3).timeout.connect(func(): ui.show_toast("Capture les 4 points A, B, C, D !"))


func _update_objective() -> void:
	if ui == null:
		return
	var done := 0
	for cp in points:
		if cp.done:
			done += 1
	var map_name := "CARTE 1 · KANEZAKA" if map == "k" else "CARTE 2 · MARS"
	if done < points.size():
		ui.set_objective("Capture les points %d/%d" % [done, points.size()], map_name)
	elif map == "k":
		ui.set_objective("Va sur la plateforme !", map_name)
	else:
		ui.set_objective("Mission accomplie !", map_name)


# ---------- boucle de jeu ----------
func _physics_process(delta: float) -> void:
	if state != "play":
		return
	mission_time += delta
	_check_capture(delta)
	_check_pickups()
	_check_rings()
	if pad and pad.active and player.is_on_floor():
		var d := Vector2(player.global_position.x - pad.global_position.x, player.global_position.z - pad.global_position.z)
		if d.length() < LaunchPad.RADIUS:
			_launch_to_mars()


func _check_capture(delta: float) -> void:
	var near: CapturePoint = null
	for cp in points:
		if not cp.done and player.is_on_floor() and player.global_position.distance_to(cp.global_position) < CAPTURE_RADIUS:
			near = cp
			break
	var cap_time: float = Settings.v["cap_time"]
	if near:
		cap_t += delta
		var p := cap_t / cap_time
		var q := int(p * 4.0)
		if q != _tick_q:
			_tick_q = q
			Sfx.play("tick", -8.0)
		near.set_progress(p)
		ui.show_capture(near.letter, p, near.color)
		if cap_t >= cap_time:
			cap_t = 0.0
			_tick_q = 0
			current_point = near
			state = "quiz"
			player.frozen = true
			ui.hide_capture()
			Sfx.play("capture")
			Fx.burst(world, near.global_position + Vector3(0, 0.6, 0), near.color, 80, 6.0)
			var tag: String = near.question["tag"]
			ui.open_quiz(near.question, Questions.TAG_NAME[tag] + " · POINT " + near.letter)
	else:
		if cap_t > 0.0:
			for cp in points:
				if not cp.done:
					cp.set_progress(0.0)
		cap_t = 0.0
		_tick_q = 0
		ui.hide_capture()


func _check_pickups() -> void:
	var center := player.global_position + Vector3(0, 1.0, 0)
	for pk in pickups:
		if not is_instance_valid(pk) or pk.taken:
			continue
		if center.distance_to(pk.global_position) < 1.6:
			pk.collect()
			Sfx.play("pickup", -2.0)
			Fx.burst(world, pk.global_position, pk.color, 50, 4.0)
			if map == "k":
				ofuda += 1
				ui.show_toast("+1 Ofuda (%d/%d)" % [ofuda, ofuda_n], Color(1.0, 0.91, 0.78))
			else:
				stars += 1
				ui.show_toast("+1 Éclat d'étoile (%d/%d)" % [stars, stars_n], Color(1.0, 0.88, 0.54))


func _check_rings() -> void:
	var center := player.global_position + Vector3(0, 1.0, 0)
	for r in rings:
		if r.hit(center):
			player.boost_t = float(Settings.v["boost_time"])
			Sfx.play("ring")
			Fx.burst(world, r.global_position, Color(1.0, 0.48, 0.78), 80, 5.0)
			ui.show_toast("Hyper-anneau ! Vitesse augmentée", Color(1.0, 0.6, 0.84))


func _process(_delta: float) -> void:
	if state == "play" or state == "quiz":
		var bonus_name := "OFUDA" if map == "k" else "ÉTOILES"
		ui.set_stats(mission_time, bonus_name, ofuda if map == "k" else stars, ofuda_n if map == "k" else stars_n, player.dash_ready())
	_update_arrow()


# ---------- flèche d'objectif ----------
func _build_arrow() -> void:
	arrow = Node3D.new()
	arrow.top_level = true
	add_child(arrow)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.98, 0.62, 0.1)
	mat.emission_enabled = true
	mat.emission = Color(0.98, 0.55, 0.1)
	mat.emission_energy_multiplier = 2.0
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.22
	cone.height = 0.55
	cone.radial_segments = 4
	var mi := MeshInstance3D.new()
	mi.mesh = cone
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.rotation.x = -PI / 2.0   # la pointe regarde vers -Z (look_at)
	arrow.add_child(mi)
	arrow.visible = false


func _update_arrow() -> void:
	var target = null
	if state == "play":
		var best := 1e9
		for cp in points:
			if not cp.done:
				var d := player.global_position.distance_to(cp.global_position)
				if d < best:
					best = d
					target = cp.global_position
		if target == null and pad and pad.active:
			target = pad.global_position
	if target == null:
		arrow.visible = false
		return
	arrow.visible = true
	var head := player.global_position + Vector3(0, 2.5 + sin(Time.get_ticks_msec() * 0.004) * 0.06, 0)
	arrow.global_position = head
	var flat := Vector3(target.x, head.y, target.z)
	if flat.distance_to(head) > 0.5:
		arrow.look_at(flat, Vector3.UP)


# ---------- quiz ----------
func _on_answer(ok: bool) -> void:
	results.append({"tag": current_point.question["tag"], "ok": ok})
	current_point.set_done(ok)
	player.play_once("thumbsup" if ok else "no", 1.4)
	_update_objective()


func _on_quiz_closed() -> void:
	current_point = null
	player.frozen = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var all_done := true
	for cp in points:
		if not cp.done:
			all_done = false
	state = "play"
	if not all_done:
		return
	if map == "k":
		pad.activate()
		ui.show_banner("KANEZAKA SÉCURISÉE !")
		ui.show_toast("Direction la plateforme de lancement !", Color(1.0, 0.6, 0.84))
	else:
		_end_mission()


# ---------- décollage vers Mars ----------
func _launch_to_mars() -> void:
	state = "launch"
	Sfx.play("launch")
	player.launch(26.0)
	Fx.burst(world, pad.global_position + Vector3(0, 0.5, 0), Color(1.0, 0.6, 0.9), 120, 8.0)
	await get_tree().create_timer(0.7).timeout
	await ui.fade_to(1.0, 0.5)
	_load_map("m")
	player.frozen = true
	await get_tree().create_timer(0.3).timeout
	await ui.fade_to(0.0, 0.8)
	player.frozen = false
	state = "play"
	ui.show_banner("MARS", Color(1.0, 0.48, 0.78))
	get_tree().create_timer(1.3).timeout.connect(func():
		ui.show_toast("Gravité réduite : saute pour voir ! Traverse les anneaux roses", Color(1.0, 0.82, 0.92)))


# ---------- fin de mission ----------
func _rank(score: int, n: int) -> Array:
	if score == n:
		return ["Légende des supports", "Score parfait ! Ni Kanezaka ni Mars n'ont de secrets pour toi. Tu es officiellement %s avec les honneurs." % _g("diplômée", "diplômé")]
	if score >= n - 3:
		return [_g("Gardienne du sanctuaire", "Gardien du sanctuaire"), "Tes ofuda trouvent toujours leur cible et tes anneaux tombent toujours au bon moment. Tu es %s avec mention." % _g("certifiée", "certifié")]
	if score >= n / 2.0:
		return [_g("Cadette de la mission Red Promise", "Cadet de la mission Red Promise"), "Mission réussie ! Encore quelques heures de jeu et tu décroches les étoiles."]
	return [_g("Apprentie des ofuda", "Apprenti des ofuda"), "Tous les grands supports ont commencé quelque part. L'Académie t'accueille quand même avec tous les honneurs (et un Suzu pour la route)."]


func _diploma_data() -> Dictionary:
	var score := 0
	var k_ok := 0
	var k_n := 0
	var j_ok := 0
	var j_n := 0
	for r in results:
		if r["ok"]:
			score += 1
		if r["tag"] == "kiriko":
			k_n += 1
			k_ok += int(r["ok"])
		elif r["tag"] == "juno":
			j_n += 1
			j_ok += int(r["ok"])
	var rk := _rank(score, results.size())
	return {
		"name": player_name, "gender": gender, "special": is_special,
		"score": score, "total": results.size(), "k_ok": k_ok, "k_n": k_n, "j_ok": j_ok, "j_n": j_n,
		"time": mission_time, "bonus": ofuda + stars, "bonus_n": ofuda_n + stars_n,
		"rank": rk[0], "rank_text": rk[1], "message": SPECIAL_MESSAGE,
	}


func _end_mission() -> void:
	state = "end"
	player.frozen = true
	player.play_once("dance", 30.0)
	var d := _diploma_data()
	Fx.fireworks(world, player.global_position, 6)
	if is_special:
		ui.show_banner("LÉGENDAIRE !", Color(1.0, 0.48, 0.78))
	else:
		ui.show_banner("VICTOIRE !" if d["score"] >= 6 else "MISSION TERMINÉE")
	await get_tree().create_timer(1.8).timeout
	var t := int(d["time"])
	ui.show_end(
		("Bravo " if is_special else _g("Bravo agente ", "Bravo agent ")) + player_name + " !",
		"MAIN KIRIKO & JUNO · CERTIFIÉE LÉGENDAIRE" if is_special else String(d["rank"]).to_upper(),
		d["rank_text"],
		"Score %d/%d   ·   Kiriko %d/%d   ·   Juno %d/%d   ·   Temps %d:%02d   ·   Bonus %d/%d" % [
			d["score"], d["total"], d["k_ok"], d["k_n"], d["j_ok"], d["j_n"], int(t / 60.0), t % 60, d["bonus"], d["bonus_n"]])
	diploma_image = await _render_diploma(d)
	if diploma_image:
		ui.set_diploma_preview(ImageTexture.create_from_image(diploma_image))


## Dessine le diplôme hors écran (2000 x 1414) et renvoie l'image.
func _render_diploma(d: Dictionary) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(2000, 1414)
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var dip: Diploma = Diploma.new()
	dip.data = d
	vp.add_child(dip)
	add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	return img


func _on_pdf() -> void:
	if diploma_image == null:
		ui.set_end_info("Le diplôme n'est pas encore prêt, réessaie dans une seconde.")
		return
	var dir := OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	if dir == "" or not DirAccess.dir_exists_absolute(dir):
		dir = OS.get_user_data_dir()
	var slug := normalize(player_name).replace(" ", "-")
	var path := dir.path_join("diplome-%s.pdf" % (slug if slug != "" else "agent"))
	var err := Pdf.image_to_pdf(diploma_image, path)
	if err != OK:
		path = OS.get_user_data_dir().path_join("diplome.pdf")
		err = Pdf.image_to_pdf(diploma_image, path)
	if err == OK:
		ui.set_end_info("Diplôme enregistré : " + path)
		OS.shell_open(path)
	else:
		ui.set_end_info("Impossible d'enregistrer le PDF (erreur %d)." % err)


func _on_replay() -> void:
	get_tree().reload_current_scene()


# ---------- touches ----------
func _toggle_mute() -> void:
	Settings.v["muted"] = not Settings.v["muted"]
	Settings.save_all()
	ui.refresh_mute()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fps"):
		ui.fps_label.visible = not ui.fps_label.visible
	elif event.is_action_pressed("toggle_quality"):
		Settings.v["high_quality"] = not Settings.v["high_quality"]
		Settings.save_all()
		EnvBuilder.set_quality(env_info["env"], Settings.v["high_quality"])
		ui.show_toast("Qualité : " + ("haute (éclairage global, reflets)" if Settings.v["high_quality"] else "normale (plus fluide)"))
	elif event.is_action_pressed("mute"):
		_toggle_mute()
	elif event.is_action_pressed("wave") and state == "play":
		player.play_once("wave", 1.6)
	elif event.is_action_pressed("dance") and state == "play":
		player.play_once("dance", 3.0)
