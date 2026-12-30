extends Node

## Per-device joypad polling. Never uses InputMap joypad actions, so one
## controller cannot drive the other role. Keyboard fallback uses virtual IDs.

const TRACKED_BUTTONS: Array[JoyButton] = [
	JOY_BUTTON_A,
	JOY_BUTTON_B,
	JOY_BUTTON_X,
	JOY_BUTTON_Y,
	JOY_BUTTON_LEFT_SHOULDER,
	JOY_BUTTON_RIGHT_SHOULDER,
	JOY_BUTTON_START,
	JOY_BUTTON_BACK,
	JOY_BUTTON_DPAD_UP,
	JOY_BUTTON_DPAD_DOWN,
	JOY_BUTTON_DPAD_LEFT,
	JOY_BUTTON_DPAD_RIGHT,
]

var _prev_buttons: Dictionary = {}
var _curr_buttons: Dictionary = {}
var _prev_keys: Dictionary = {}
var _curr_keys: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	_prev_buttons = _curr_buttons.duplicate()
	_curr_buttons.clear()
	for device in range(GameConfig.JOYPAD_DEVICE_MAX):
		for button in TRACKED_BUTTONS:
			_curr_buttons[_button_key(device, button)] = Input.is_joy_button_pressed(device, button)

	_prev_keys = _curr_keys.duplicate()
	_curr_keys.clear()
	for key in _tracked_keys():
		_curr_keys[key] = Input.is_physical_key_pressed(key)


func joy_pressed(device: int, button: JoyButton) -> bool:
	if device < 0:
		return false
	return Input.is_joy_button_pressed(device, button)


func joy_just_pressed(device: int, button: JoyButton) -> bool:
	if device < 0:
		return false
	var key := _button_key(device, button)
	return bool(_curr_buttons.get(key, false)) and not bool(_prev_buttons.get(key, false))


func key_pressed(physical_keycode: Key) -> bool:
	return Input.is_physical_key_pressed(physical_keycode)


func key_just_pressed(physical_keycode: Key) -> bool:
	return bool(_curr_keys.get(physical_keycode, false)) and not bool(_prev_keys.get(physical_keycode, false))


func left_stick(device: int) -> Vector2:
	if device == GameConfig.KEYBOARD_PLAYER_DEVICE:
		return _keyboard_player_move()
	if device < 0:
		return Vector2.ZERO
	var raw := Vector2(
		Input.get_joy_axis(device, JOY_AXIS_LEFT_X),
		Input.get_joy_axis(device, JOY_AXIS_LEFT_Y)
	)
	var dpad := Vector2(
		float(joy_pressed(device, JOY_BUTTON_DPAD_RIGHT)) - float(joy_pressed(device, JOY_BUTTON_DPAD_LEFT)),
		float(joy_pressed(device, JOY_BUTTON_DPAD_DOWN)) - float(joy_pressed(device, JOY_BUTTON_DPAD_UP))
	)
	if dpad != Vector2.ZERO:
		raw = dpad
	return _deadzone(raw, GameConfig.PLAYER_MOVE_DEADZONE)


func right_stick(device: int) -> Vector2:
	if device == GameConfig.KEYBOARD_PLAYER_DEVICE:
		return _keyboard_player_aim()
	if device < 0:
		return Vector2.ZERO
	var raw := Vector2(
		Input.get_joy_axis(device, JOY_AXIS_RIGHT_X),
		Input.get_joy_axis(device, JOY_AXIS_RIGHT_Y)
	)
	return _deadzone(raw, GameConfig.PLAYER_AIM_DEADZONE)


func director_just_pressed(device: int, button: JoyButton) -> bool:
	if device == GameConfig.KEYBOARD_DIRECTOR_DEVICE:
		return _keyboard_director_just_pressed(button)
	return joy_just_pressed(device, button)


func director_left_stick(device: int) -> Vector2:
	## Overlord pointing uses the left stick. D-pad is a separate 8-way aim.
	if device == GameConfig.KEYBOARD_DIRECTOR_DEVICE:
		return _keyboard_director_point()
	if device < 0:
		return Vector2.ZERO
	var raw := Vector2(
		Input.get_joy_axis(device, JOY_AXIS_LEFT_X),
		Input.get_joy_axis(device, JOY_AXIS_LEFT_Y)
	)
	return _deadzone(raw, GameConfig.OVERLORD_STICK_DEADZONE)


func director_dpad_vector(device: int) -> Vector2:
	if device == GameConfig.KEYBOARD_DIRECTOR_DEVICE:
		return Vector2.ZERO
	if device < 0:
		return Vector2.ZERO
	var dpad := Vector2(
		float(joy_pressed(device, JOY_BUTTON_DPAD_RIGHT)) - float(joy_pressed(device, JOY_BUTTON_DPAD_LEFT)),
		float(joy_pressed(device, JOY_BUTTON_DPAD_DOWN)) - float(joy_pressed(device, JOY_BUTTON_DPAD_UP))
	)
	if dpad.length() > 1.0:
		dpad = dpad.normalized()
	return dpad


func player_start_just_pressed() -> bool:
	if Session.player_device == GameConfig.KEYBOARD_PLAYER_DEVICE:
		return key_just_pressed(KEY_ENTER)
	if Session.director_device == GameConfig.KEYBOARD_DIRECTOR_DEVICE and Session.player_device < 0:
		return key_just_pressed(KEY_ENTER)
	if Session.player1_device == GameConfig.KEYBOARD_PLAYER_DEVICE or Session.player2_device == GameConfig.KEYBOARD_DIRECTOR_DEVICE:
		if key_just_pressed(KEY_ENTER):
			return true
	return joy_just_pressed(Session.player_device, JOY_BUTTON_START) \
		or joy_just_pressed(Session.director_device, JOY_BUTTON_START) \
		or joy_just_pressed(Session.player1_device, JOY_BUTTON_START) \
		or joy_just_pressed(Session.player2_device, JOY_BUTTON_START) \
		or key_just_pressed(KEY_ENTER)


func any_assigned_start_just_pressed() -> bool:
	return player_start_just_pressed()


func result_play_again_just_pressed() -> bool:
	if joy_just_pressed(Session.player_device, JOY_BUTTON_A) or joy_just_pressed(Session.director_device, JOY_BUTTON_A):
		return true
	if Session.player_device == GameConfig.KEYBOARD_PLAYER_DEVICE or Session.director_device == GameConfig.KEYBOARD_DIRECTOR_DEVICE:
		return key_just_pressed(KEY_ENTER) or key_just_pressed(KEY_SPACE)
	return key_just_pressed(KEY_ENTER)


func result_title_just_pressed() -> bool:
	if joy_just_pressed(Session.player_device, JOY_BUTTON_B) or joy_just_pressed(Session.director_device, JOY_BUTTON_B):
		return true
	return key_just_pressed(KEY_ESCAPE) or key_just_pressed(KEY_BACKSPACE)


func player_pulse_just_pressed() -> bool:
	## Champion B during a round. Result and between-round screens still read B
	## through result_title_just_pressed, and only while those screens are showing.
	if Session.player_device == GameConfig.KEYBOARD_PLAYER_DEVICE:
		return key_just_pressed(KEY_Q)
	return joy_just_pressed(Session.player_device, JOY_BUTTON_B)


func _keyboard_player_move() -> Vector2:
	var v := Vector2(
		float(key_pressed(KEY_D)) - float(key_pressed(KEY_A)),
		float(key_pressed(KEY_S)) - float(key_pressed(KEY_W))
	)
	if v.length() > 1.0:
		v = v.normalized()
	return v


func _keyboard_player_aim() -> Vector2:
	var v := Vector2(
		float(key_pressed(KEY_RIGHT)) - float(key_pressed(KEY_LEFT)),
		float(key_pressed(KEY_DOWN)) - float(key_pressed(KEY_UP))
	)
	if v.length() > 1.0:
		v = v.normalized()
	if v.length() >= GameConfig.PLAYER_AIM_DEADZONE:
		return v
	return Vector2.ZERO


func _keyboard_director_just_pressed(button: JoyButton) -> bool:
	match button:
		JOY_BUTTON_A:
			return key_just_pressed(KEY_Z)
		JOY_BUTTON_B:
			return key_just_pressed(KEY_C)
		JOY_BUTTON_X:
			return key_just_pressed(KEY_X)
		JOY_BUTTON_START:
			return key_just_pressed(KEY_ENTER)
		JOY_BUTTON_LEFT_SHOULDER:
			return key_just_pressed(KEY_F)
		JOY_BUTTON_RIGHT_SHOULDER:
			return key_just_pressed(KEY_G)
		JOY_BUTTON_DPAD_LEFT:
			return false
		JOY_BUTTON_DPAD_RIGHT:
			return false
		JOY_BUTTON_DPAD_UP:
			return false
		JOY_BUTTON_DPAD_DOWN:
			return false
		_:
			return false


func _keyboard_director_point() -> Vector2:
	var v := Vector2(
		float(key_pressed(KEY_L) or key_pressed(KEY_O) or key_pressed(KEY_PERIOD)) \
			- float(key_pressed(KEY_J) or key_pressed(KEY_U) or key_pressed(KEY_COMMA)),
		float(key_pressed(KEY_K) or key_pressed(KEY_COMMA) or key_pressed(KEY_PERIOD)) \
			- float(key_pressed(KEY_I) or key_pressed(KEY_U) or key_pressed(KEY_O))
	)
	if v.length() > 1.0:
		v = v.normalized()
	return v


func overlord_dpad_just_pressed(device: int, button: JoyButton) -> bool:
	## Ability picks use the Overlord pad only. Title-screen resolution still
	## reads D-pad left/right on its own, and only while the title is showing.
	if device == GameConfig.KEYBOARD_DIRECTOR_DEVICE:
		return _keyboard_director_just_pressed(button)
	return joy_just_pressed(device, button)


func _deadzone(raw: Vector2, deadzone: float) -> Vector2:
	var length := raw.length()
	if length < deadzone:
		return Vector2.ZERO
	var scaled := (length - deadzone) / (1.0 - deadzone)
	return raw.normalized() * clampf(scaled, 0.0, 1.0)


func _button_key(device: int, button: JoyButton) -> String:
	return "%d:%d" % [device, int(button)]


func _tracked_keys() -> Array[Key]:
	return [
		KEY_A, KEY_B, KEY_C, KEY_D, KEY_E, KEY_F, KEY_G, KEY_H, KEY_I, KEY_J, KEY_K, KEY_L, KEY_O, KEY_P, KEY_Q, KEY_S, KEY_T, KEY_U, KEY_V, KEY_W, KEY_X, KEY_Z,
		KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ESCAPE, KEY_SPACE, KEY_BACKSPACE,
		KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_COMMA, KEY_PERIOD,
	]
