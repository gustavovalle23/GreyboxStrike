extends RefCounted

const KEYS := {
	"move_forward": [KEY_W, KEY_UP],
	"move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"jump": [KEY_SPACE],
	"crouch": [KEY_CTRL, KEY_C],
	"walk": [KEY_SHIFT],
	"reload": [KEY_R],
	"scoreboard": [KEY_TAB],
	"pause": [KEY_ESCAPE],
	"slot_primary": [KEY_1],
	"slot_secondary": [KEY_2],
	"slot_he": [KEY_3],
	"slot_flash": [KEY_4],
	"buy": [KEY_B],
}

const MOUSE := {
	"fire": MOUSE_BUTTON_LEFT,
	"aim": MOUSE_BUTTON_RIGHT,
}


static func ensure() -> void:
	for action in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			for key in KEYS[action]:
				var ev := InputEventKey.new()
				ev.physical_keycode = key
				InputMap.action_add_event(action, ev)
	for action in MOUSE:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE[action]
			InputMap.action_add_event(action, ev)


static func ctrl_click_as_fire(event: InputEvent, active: bool, is_mac: bool) -> InputEventMouseButton:
	if not is_mac or not event is InputEventMouseButton:
		return null
	var mb := event as InputEventMouseButton
	if mb.button_index != MOUSE_BUTTON_RIGHT:
		return null
	if mb.pressed and not mb.ctrl_pressed:
		return null
	if not mb.pressed and not active:
		return null
	var fire := InputEventMouseButton.new()
	fire.button_index = MOUSE_BUTTON_LEFT
	fire.pressed = mb.pressed
	fire.position = mb.position
	fire.global_position = mb.global_position
	return fire
