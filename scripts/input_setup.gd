class_name InputSetup
extends RefCounted
## Registers the input actions at runtime, so the project works without any
## hand-edited InputMap entries. Want to rebind keys? Change the table below (or
## define the same action names in Project Settings > Input Map; the other scripts
## only look the actions up by name).

const KEYS := {
	"move_forward": [KEY_W, KEY_UP],
	"move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"run": [KEY_SHIFT],
	"interact": [KEY_E],
	"drop_box": [KEY_Q],
	"toggle_help": [KEY_H],
	"release_mouse": [KEY_ESCAPE],
}
const MOUSE_BUTTONS := {
	"interact": [MOUSE_BUTTON_LEFT],
}


static func register() -> void:
	if InputMap.has_action("interact"):
		return  # already done
	for action: String in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for keycode: int in KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode as Key
			InputMap.action_add_event(action, event)
	for action: String in MOUSE_BUTTONS:
		for button: int in MOUSE_BUTTONS[action]:
			var event := InputEventMouseButton.new()
			event.button_index = button as MouseButton
			InputMap.action_add_event(action, event)
