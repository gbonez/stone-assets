class_name InputSetup
extends RefCounted
## Registers every input action in code so project.godot does not need a hand-written input map.


static func register() -> void:
	_key(&"move_forward", KEY_W)
	_key(&"move_back", KEY_S)
	_key(&"move_left", KEY_A)
	_key(&"move_right", KEY_D)
	_key(&"crouch", KEY_CTRL)
	_key(&"crouch", KEY_C)
	_key(&"inventory", KEY_E)
	_key(&"use", KEY_F)
	_key(&"trick_book", KEY_TAB)
	_key(&"birds_eye", KEY_B)
	for i in range(8):
		_key(StringName("throw_style_%d" % (i + 1)), KEY_1 + i)
	_mouse(&"interact", MOUSE_BUTTON_LEFT)
	_mouse(&"rotate_view", MOUSE_BUTTON_RIGHT)
	_mouse(&"style_prev", MOUSE_BUTTON_WHEEL_UP)
	_mouse(&"style_next", MOUSE_BUTTON_WHEEL_DOWN)


static func _key(action: StringName, keycode: int) -> void:
	_ensure_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = keycode as Key
	InputMap.action_add_event(action, event)


static func _mouse(action: StringName, button: int) -> void:
	_ensure_action(action)
	var event := InputEventMouseButton.new()
	event.button_index = button as MouseButton
	InputMap.action_add_event(action, event)


static func _ensure_action(action: StringName) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
