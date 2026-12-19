extends Node2D

const MOVE_SPEED := 280.0
const BOOST_MULTIPLIER := 1.9
const BRAKE_MULTIPLIER := 0.32
const ACCEL := 9.0
const TURN_SPEED := 12.0
const ARENA_MARGIN := 28.0
const PULSE_DURATION := 0.35
const BASE_COLOR := Color(0.24, 0.78, 0.88, 1.0)
const FLASH_COLOR := Color(1.0, 0.95, 0.55, 1.0)

@onready var player: Node2D = $Player
@onready var player_shape: Polygon2D = $Player/Shape
@onready var pulse_ring: Polygon2D = $Player/Pulse
@onready var status_label: Label = $HUD/StatusLabel

var velocity := Vector2.ZERO
var pulse_time := 0.0
var controller_id := -1


func _ready() -> void:
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	_refresh_controller()
	player.position = get_viewport_rect().size * 0.5
	_update_hud(Vector2.ZERO, 0.0, 0.0)


func _on_joy_connection_changed(_device: int, _connected: bool) -> void:
	_refresh_controller()


func _refresh_controller() -> void:
	var pads := Input.get_connected_joypads()
	controller_id = int(pads[0]) if pads.size() > 0 else -1


func _physics_process(delta: float) -> void:
	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var boost := Input.get_action_strength("boost")
	var brake := Input.get_action_strength("brake")

	var speed := MOVE_SPEED
	speed *= lerpf(1.0, BOOST_MULTIPLIER, boost)
	speed *= lerpf(1.0, BRAKE_MULTIPLIER, brake)

	var target_velocity := move * speed
	velocity = velocity.lerp(target_velocity, 1.0 - exp(-ACCEL * delta))
	player.position += velocity * delta
	_clamp_player_to_arena()

	if move.length() > 0.08:
		var target_angle := move.angle()
		player.rotation = lerp_angle(player.rotation, target_angle, 1.0 - exp(-TURN_SPEED * delta))

	if Input.is_action_just_pressed("pulse"):
		pulse_time = PULSE_DURATION

	_update_pulse(delta)

	var stick := _read_left_stick()
	var left_trigger := _read_trigger(JOY_AXIS_TRIGGER_LEFT)
	var right_trigger := _read_trigger(JOY_AXIS_TRIGGER_RIGHT)
	_update_hud(stick, left_trigger, right_trigger)


func _clamp_player_to_arena() -> void:
	var size := get_viewport_rect().size
	player.position.x = clampf(player.position.x, ARENA_MARGIN, size.x - ARENA_MARGIN)
	player.position.y = clampf(player.position.y, ARENA_MARGIN, size.y - ARENA_MARGIN)


func _update_pulse(delta: float) -> void:
	if pulse_time > 0.0:
		pulse_time = maxf(pulse_time - delta, 0.0)

	var t := pulse_time / PULSE_DURATION
	player_shape.color = BASE_COLOR.lerp(FLASH_COLOR, t)
	player_shape.scale = Vector2.ONE * (1.0 + 0.28 * t)
	pulse_ring.color = Color(FLASH_COLOR.r, FLASH_COLOR.g, FLASH_COLOR.b, 0.55 * t)
	pulse_ring.scale = Vector2.ONE * (1.0 + 1.4 * (1.0 - t))


func _read_left_stick() -> Vector2:
	if controller_id < 0:
		return Vector2.ZERO
	return Vector2(
		Input.get_joy_axis(controller_id, JOY_AXIS_LEFT_X),
		Input.get_joy_axis(controller_id, JOY_AXIS_LEFT_Y)
	)


func _read_trigger(axis: JoyAxis) -> float:
	if controller_id < 0:
		return 0.0
	var raw := Input.get_joy_axis(controller_id, axis)
	# Godot 4 reports Xbox triggers as 0..1 on most platforms; some stacks use -1..1.
	if raw < 0.0:
		return (raw + 1.0) * 0.5
	return raw


func _pressed_face_buttons() -> String:
	var pressed: PackedStringArray = []
	if _face_pressed(JOY_BUTTON_A, "pulse"):
		pressed.append("A")
	if _face_pressed(JOY_BUTTON_B, "face_b"):
		pressed.append("B")
	if _face_pressed(JOY_BUTTON_X, "face_x"):
		pressed.append("X")
	if _face_pressed(JOY_BUTTON_Y, "face_y"):
		pressed.append("Y")
	if pressed.is_empty():
		return "(none)"
	return ", ".join(pressed)


func _face_pressed(button: JoyButton, action: String) -> bool:
	if controller_id >= 0:
		return Input.is_joy_button_pressed(controller_id, button)
	return Input.is_action_pressed(action)


func _controller_line() -> String:
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		return "Controller: none — keyboard fallback (WASD / arrows / Space)"

	var names: PackedStringArray = []
	for pad in pads:
		names.append("%s [device %d]" % [Input.get_joy_name(int(pad)), int(pad)])
	return "Controller: " + ", ".join(names)


func _update_hud(stick: Vector2, left_trigger: float, right_trigger: float) -> void:
	status_label.text = "\n".join([
		"brakelap  ·  Xbox / keyboard input test",
		_controller_line(),
		"",
		"Left stick:  x=%+.2f   y=%+.2f" % [stick.x, stick.y],
		"Triggers:    LT=%.2f   RT=%.2f" % [left_trigger, right_trigger],
		"Face buttons: %s" % _pressed_face_buttons(),
		"",
		"Move: left stick, D-pad, WASD, or arrows",
		"Boost / brake: RT / LT    Pulse: A or Space",
	])


func _draw() -> void:
	var size := get_viewport_rect().size
	var grid := Color(1, 1, 1, 0.05)
	var step := 64.0
	var x := 0.0
	while x <= size.x:
		draw_line(Vector2(x, 0.0), Vector2(x, size.y), grid, 1.0)
		x += step
	var y := 0.0
	while y <= size.y:
		draw_line(Vector2(0.0, y), Vector2(size.x, y), grid, 1.0)
		y += step
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.24, 0.78, 0.88, 0.28), false, 2.0)
