extends Node3D
## Chef d'orchestre du jeu : monde, joueur, points de capture, quiz, interface.

const Inputs = preload("res://scripts/inputs.gd")
const EnvBuilder = preload("res://scripts/env_builder.gd")
const Kanezaka = preload("res://scripts/kanezaka.gd")
const Player = preload("res://scripts/player.gd")
const CapturePoint = preload("res://scripts/capture_point.gd")
const Questions = preload("res://scripts/questions.gd")
const UI = preload("res://scripts/ui.gd")

const CAPTURE_TIME := 0.8
const CAPTURE_RADIUS := 2.7
const SPECIAL_NAME := "nozomi"
const KIRIKO_COLOR := Color(1.0, 0.3, 0.36)

var env_info: Dictionary
var high_quality := true
var world: Kanezaka
var player: Player
var ui: UI
var points: Array = []
var results: Array = []
var cap_t := 0.0
var current_point: CapturePoint = null
var state := "menu"
var player_name := ""
var gender := ""
var is_special := false


func _ready() -> void:
	Inputs.setup()
	env_info = EnvBuilder.build(self, high_quality)
	world = Kanezaka.new()
	add_child(world)
	world.build()
	player = Player.new()
	add_child(player)
	player.bound_radius = Kanezaka.BOUND
	player.teleport(Kanezaka.SPAWN, 0.0)
	player.frozen = true
	_build_points()
	ui = UI.new()
	add_child(ui)
	ui.start_requested.connect(_on_start)
	ui.quiz_answered.connect(_on_answer)
	ui.quiz_closed.connect(_on_quiz_closed)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _build_points() -> void:
	var qs: Array = Questions.KIRIKO.duplicate()
	qs.shuffle()
	var letters := ["A", "B", "C", "D"]
	for i in range(Kanezaka.POINTS.size()):
		var cp: CapturePoint = CapturePoint.new()
		world.add_child(cp)
		cp.position = Kanezaka.POINTS[i]
		cp.setup(letters[i], qs[i], KIRIKO_COLOR)
		points.append(cp)


func _g(f: String, m: String) -> String:
	return f if gender == "f" else m


func _on_start(p_name: String, p_gender: String) -> void:
	player_name = p_name
	gender = p_gender
	is_special = p_name.to_lower().strip_edges() == SPECIAL_NAME
	ui.hide_menu()
	state = "play"
	player.frozen = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_objective()
	ui.show_banner("KANEZAKA")
	if is_special:
		ui.show_toast("Joyeux Noël " + player_name + " ! Capture les 4 points du sanctuaire")
	else:
		ui.show_toast(_g("Bienvenue agente ", "Bienvenue agent ") + player_name + " ! Capture les 4 points A, B, C, D")


func _update_objective() -> void:
	var done := 0
	for cp in points:
		if cp.done:
			done += 1
	if done < points.size():
		ui.set_objective("Capture les points %d/%d" % [done, points.size()], "CARTE 1 · KANEZAKA")
	else:
		ui.set_objective("Kanezaka sécurisée !", "CARTE 1 · KANEZAKA")


func _physics_process(delta: float) -> void:
	if state != "play":
		return
	var near: CapturePoint = null
	for cp in points:
		if not cp.done and player.is_on_floor() and player.global_position.distance_to(cp.global_position) < CAPTURE_RADIUS:
			near = cp
			break
	if near:
		cap_t += delta
		near.set_progress(cap_t / CAPTURE_TIME)
		ui.show_capture(near.letter, cap_t / CAPTURE_TIME, near.color)
		if cap_t >= CAPTURE_TIME:
			cap_t = 0.0
			current_point = near
			state = "quiz"
			player.frozen = true
			ui.hide_capture()
			ui.open_quiz(near.question, "KIRIKO · POINT " + near.letter)
	else:
		if cap_t > 0.0:
			for cp in points:
				if not cp.done:
					cp.set_progress(0.0)
		cap_t = 0.0
		ui.hide_capture()


func _on_answer(ok: bool) -> void:
	results.append(ok)
	if current_point:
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
	if all_done:
		state = "free"
		var score := results.count(true)
		ui.show_banner("KANEZAKA SÉCURISÉE !")
		ui.show_toast("%d/%d bonnes réponses · Étape 1 terminée : Mars, le cadeau et l'arène arrivent ensuite" % [score, results.size()])
		player.play_once("dance", 3.0)
	else:
		state = "play"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fps"):
		ui.fps_label.visible = not ui.fps_label.visible
	elif event.is_action_pressed("toggle_quality"):
		high_quality = not high_quality
		EnvBuilder.set_quality(env_info["env"], high_quality)
		ui.show_toast("Qualité : " + ("haute (éclairage global, reflets)" if high_quality else "normale (plus fluide)"))
	elif event.is_action_pressed("wave") and state == "play":
		player.play_once("wave", 1.6)
