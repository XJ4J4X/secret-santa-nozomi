extends RefCounted
## Touches du jeu. On utilise les positions physiques des touches :
## ZQSD (AZERTY) et WASD (QWERTY) marchent tous les deux sans rien changer.

static func setup() -> void:
	_add("move_forward", [KEY_W, KEY_UP])
	_add("move_back", [KEY_S, KEY_DOWN])
	_add("move_left", [KEY_A, KEY_LEFT])
	_add("move_right", [KEY_D, KEY_RIGHT])
	_add("jump", [KEY_SPACE])
	_add("dash", [KEY_SHIFT])
	_add("wave", [KEY_E])
	_add("dance", [KEY_R])
	_add("mute", [KEY_M])
	# M est à une autre place sur un clavier AZERTY : on accepte aussi la lettre M.
	var ev := InputEventKey.new()
	ev.keycode = KEY_M
	InputMap.action_add_event("mute", ev)
	_add("toggle_fps", [KEY_F1])
	_add("toggle_quality", [KEY_F2])


static func _add(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)
