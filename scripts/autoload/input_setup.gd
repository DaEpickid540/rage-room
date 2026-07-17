extends Node

## Registers input actions in code instead of hand-editing the project.godot
## [input] section (easy to typo by hand and hard to review as a diff).
## Runs first among the autoloads, so every action below exists before any
## other node's _ready() needs it.

func _ready() -> void:
	_add_key_action("move_forward", KEY_W)
	_add_key_action("move_back", KEY_S)
	_add_key_action("move_left", KEY_A)
	_add_key_action("move_right", KEY_D)
	_add_key_action("jump", KEY_SPACE)
	_add_key_action("toggle_menu", KEY_E)
	_add_key_action("reset_room", KEY_R)
	_add_key_action("toggle_dark_mode", KEY_L)
	_add_key_action("hotbar_1", KEY_1)
	_add_key_action("hotbar_2", KEY_2)
	_add_key_action("hotbar_3", KEY_3)
	_add_mouse_button_action("use_tool", MOUSE_BUTTON_LEFT)
	_add_mouse_button_action("weapon_next", MOUSE_BUTTON_WHEEL_DOWN)
	_add_mouse_button_action("weapon_prev", MOUSE_BUTTON_WHEEL_UP)

func _add_key_action(action: String, physical_keycode: Key, deadzone: float = 0.5) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, deadzone)
	var ev := InputEventKey.new()
	ev.physical_keycode = physical_keycode
	InputMap.action_add_event(action, ev)

func _add_mouse_button_action(action: String, button_index: MouseButton, deadzone: float = 0.5) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, deadzone)
	var ev := InputEventMouseButton.new()
	ev.button_index = button_index
	InputMap.action_add_event(action, ev)
