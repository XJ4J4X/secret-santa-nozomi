extends CharacterBody3D
## Joueur 3e personne : déplacement relatif à la caméra, saut, élan (dash),
## caméra sur bras à ressort (ne traverse pas les murs) avec lissage.
## Si res://assets/robot.glb existe (robot CC0, voir LISEZMOI), il est utilisé
## et animé ; sinon un petit robot est construit par code.

const Mats = preload("res://scripts/mats.gd")
const Settings = preload("res://scripts/settings.gd")
const Sfx = preload("res://scripts/sfx.gd")

## Saut et gravité changent selon la carte (main.gd les règle).
var jump_velocity := 9.0
var gravity := 24.0
var cam_distance := 6.0

var frozen := false
var bound_radius := 37.0
var dash_left := 0.0
var dash_time := 0.0
var boost_t := 0.0

var yaw := 0.0
var pitch := 0.3

var model: Node3D
var anim: AnimationPlayer
var _anim_names := {}
var _cur_anim := ""
var _one_shot := 0.0

var rig: Node3D
var pitch_node: Node3D
var arm: SpringArm3D
var cam: Camera3D


func _ready() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.8
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3(0, 0.9, 0)
	add_child(cs)
	floor_snap_length = 0.3

	model = Node3D.new()
	add_child(model)
	_load_model()

	rig = Node3D.new()
	rig.top_level = true
	add_child(rig)
	pitch_node = Node3D.new()
	rig.add_child(pitch_node)
	arm = SpringArm3D.new()
	arm.spring_length = cam_distance
	arm.margin = 0.3
	var sphere := SphereShape3D.new()
	sphere.radius = 0.25
	arm.shape = sphere
	arm.add_excluded_object(get_rid())
	pitch_node.add_child(arm)
	cam = Camera3D.new()
	cam.fov = float(Settings.v["cam_fov"])
	cam_distance = float(Settings.v["cam_dist"])
	cam.current = true
	arm.add_child(cam)
	rig.global_position = global_position + Vector3(0, 1.6, 0)


func _load_model() -> void:
	var path := "res://assets/robot.glb"
	if ResourceLoader.exists(path):
		var scene: PackedScene = load(path)
		if scene:
			var inst := scene.instantiate()
			model.add_child(inst)
			var aabb := _merged_aabb(inst)
			if aabb.size.y > 0.01:
				var s := 1.8 / aabb.size.y
				inst.scale = Vector3.ONE * s
			var players := inst.find_children("*", "AnimationPlayer", true, false)
			if players.size() > 0:
				anim = players[0]
				for n in anim.get_animation_list():
					_anim_names[String(n).to_lower()] = n
				for loop_name in ["idle", "walking", "running", "dance"]:
					var real := _find_anim(loop_name)
					if real != "":
						anim.get_animation(real).loop_mode = Animation.LOOP_LINEAR
			_play("idle")
			return
	_build_fallback_robot()


func _merged_aabb(root: Node) -> AABB:
	var out := AABB()
	var first := true
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var box: AABB = m.transform * m.get_aabb()
		var p := m.get_parent()
		while p and p != root and p is Node3D:
			box = (p as Node3D).transform * box
			p = p.get_parent()
		if first:
			out = box
			first = false
		else:
			out = out.merge(box)
	return out


func _build_fallback_robot() -> void:
	var white := Mats.pbr(Color(0.92, 0.93, 0.95), 0.35, 0.2, 0.03, 0.1, 1.0)
	var dark := Mats.pbr(Color(0.16, 0.2, 0.28), 0.45, 0.5, 0.03, 0.1, 1.0)
	var visor := Mats.emissive(Color(1.0, 0.62, 0.1), 3.0)
	Mats.cyl(model, 0.42, 0.5, 0.9, white, Vector3(0, 1.0, 0))
	Mats.sphere(model, 0.42, dark, Vector3(0, 0.58, 0)).scale = Vector3(1, 0.55, 1)
	Mats.sphere(model, 0.4, white, Vector3(0, 1.78, 0))
	Mats.box(model, Vector3(0.6, 0.16, 0.18), visor, Vector3(0, 1.8, 0.31))
	Mats.box(model, Vector3(0.55, 0.6, 0.25), dark, Vector3(0, 1.05, -0.48))
	for s in [-1.0, 1.0]:
		Mats.cyl(model, 0.13, 0.12, 0.55, dark, Vector3(s * 0.2, 0.3, 0))
		Mats.cyl(model, 0.11, 0.1, 0.65, dark, Vector3(s * 0.58, 1.05, 0))


func _find_anim(key: String) -> String:
	if _anim_names.has(key):
		return String(_anim_names[key])
	for n in _anim_names.keys():
		if String(n).ends_with(key) or String(n).contains(key):
			return String(_anim_names[n])
	return ""


func _play(key: String, blend := 0.2) -> void:
	if anim == null:
		return
	var real := _find_anim(key)
	if real == "" or real == _cur_anim:
		return
	_cur_anim = real
	anim.play(real, blend)


func play_once(key: String, duration := 1.2) -> void:
	if anim == null:
		return
	_cur_anim = ""
	_play(key, 0.15)
	_one_shot = duration


func _unhandled_input(event: InputEvent) -> void:
	if frozen:
		return
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens: float = 0.0025 * float(Settings.v["cam_sens"])
		yaw -= event.relative.x * sens
		pitch = clamp(pitch + event.relative.y * sens, -0.35, 1.2)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_distance = max(2.5, cam_distance - 0.5)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_distance = min(12.0, cam_distance + 0.5)


func _physics_process(delta: float) -> void:
	dash_left = max(0.0, dash_left - delta)
	dash_time = max(0.0, dash_time - delta)
	boost_t = max(0.0, boost_t - delta)
	_one_shot = max(0.0, _one_shot - delta)

	var input := Vector2.ZERO
	if not frozen:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var basis_yaw := Basis(Vector3.UP, yaw)
	var dir := (basis_yaw * Vector3(input.x, 0, input.y))
	dir.y = 0
	if dir.length() > 1.0:
		dir = dir.normalized()

	if not is_on_floor():
		velocity.y -= gravity * delta
	if not frozen and Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
	if not frozen and Input.is_action_just_pressed("dash") and dash_left <= 0.0:
		var ddir := dir if dir.length() > 0.1 else Vector3(sin(model.rotation.y), 0, cos(model.rotation.y))
		var power: float = Settings.v["dash_power"]
		velocity.x = ddir.normalized().x * power
		velocity.z = ddir.normalized().z * power
		dash_time = 0.18
		dash_left = float(Settings.v["dash_cd"])
		Sfx.play("dash", -4.0)

	var target_speed: float = Settings.v["sprint"] if input.length() > 0.9 else Settings.v["speed"]
	if boost_t > 0.0:
		target_speed *= float(Settings.v["boost_mul"])
	if dash_time <= 0.0:
		var accel := 12.0 if is_on_floor() else 4.0
		velocity.x = lerp(velocity.x, dir.x * target_speed, clamp(accel * delta, 0.0, 1.0))
		velocity.z = lerp(velocity.z, dir.z * target_speed, clamp(accel * delta, 0.0, 1.0))

	move_and_slide()

	var flat := Vector2(global_position.x, global_position.z)
	if flat.length() > bound_radius:
		flat = flat.normalized() * bound_radius
		global_position.x = flat.x
		global_position.z = flat.y

	if dir.length() > 0.1:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(dir.x, dir.z), clamp(delta * 12.0, 0.0, 1.0))

	var hspeed := Vector2(velocity.x, velocity.z).length()
	if _one_shot <= 0.0:
		if not is_on_floor():
			_play("jump", 0.1)
		elif hspeed > 6.0:
			_play("running")
		elif hspeed > 0.6:
			_play("walking")
		else:
			_play("idle", 0.3)


func _process(delta: float) -> void:
	var target := global_position + Vector3(0, 1.6, 0)
	var smooth: float = Settings.v["cam_smooth"]
	rig.global_position = rig.global_position.lerp(target, clamp(delta * smooth, 0.0, 1.0))
	rig.rotation.y = yaw
	pitch_node.rotation.x = -pitch
	arm.spring_length = lerp(arm.spring_length, cam_distance, clamp(delta * 6.0, 0.0, 1.0))
	var fov_target: float = float(Settings.v["cam_fov"]) + (10.0 if dash_time > 0.0 else 0.0) + (8.0 if boost_t > 0.0 else 0.0)
	cam.fov = lerp(cam.fov, fov_target, clamp(delta * 8.0, 0.0, 1.0))


func teleport(pos: Vector3, face_yaw := 0.0) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	yaw = face_yaw
	rig.global_position = pos + Vector3(0, 1.6, 0)


## Propulsion vers le haut (plateforme de lancement).
func launch(power: float) -> void:
	velocity = Vector3(0, power, 0)
	frozen = true


## Fraction de recharge du dash (1 = prêt), pour l'interface.
func dash_ready() -> float:
	var cd: float = Settings.v["dash_cd"]
	return 1.0 - clamp(dash_left / max(cd, 0.01), 0.0, 1.0)
