extends Node

## Captures title, floor, and result screenshots.
## Run windowed: godot --path . res://tests/capture_screens.tscn

const OUT_DIR := "/opt/cursor/artifacts"


func _ready() -> void:
	call_deferred("_boot")


func _boot() -> void:
	var game_root: Node = load("res://scenes/game_root.tscn").instantiate()
	get_tree().root.add_child(game_root)
	await get_tree().process_frame
	await get_tree().process_frame
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	await _wait_frames(3)

	Session.reset_roles()
	var boot_root := get_tree().get_first_node_in_group("game_root")
	if boot_root != null:
		boot_root.show_title()
	await _wait_frames(6)
	await _tap_joy(0, JOY_BUTTON_A)
	await _tap_joy(1, JOY_BUTTON_B)
	await _wait_frames(4)
	await _save_shot("title_screen.png")

	await _tap_joy(0, JOY_BUTTON_START)
	await _wait_frames(8)

	for kind in GameConfig.FLOOR_KINDS:
		Session.forced_floor_kind = kind
		Session.play_again()
		await _wait_frames(10)
		await _stage_floor_cast()
		await _save_shot("floor_%s.png" % kind)

	Session.forced_floor_kind = ""
	Session.finish_round("player")
	await _wait_frames(8)
	await _save_shot("end_screen.png")
	get_tree().quit()


func _stage_floor_cast() -> void:
	var arena := Session.current_screen()
	var player: Node2D = arena.get_node("Player")
	player.global_position = Vector2(520, 400)

	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.queue_free()
	await get_tree().process_frame

	var director: Node = arena.get_node("Director")
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 0
	director.try_spawn("left")
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 1
	director.try_spawn("right")
	await get_tree().process_frame
	await get_tree().physics_frame

	var zombie: Node2D = null
	var robot: Node2D = null
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.has_method("is_sitting_on_pickup"):
			robot = enemy
		else:
			zombie = enemy
	if zombie != null:
		zombie.global_position = Vector2(700, 360)
		if zombie.has_method("_update_sprite"):
			zombie._update_sprite()
		zombie.set_physics_process(false)
	if robot != null:
		robot.global_position = Vector2(760, 470)
		if robot.has_method("_update_sprite"):
			robot._update_sprite()
		robot.set_physics_process(false)

	# Hold aim so the Player firing pose and a bullet are visible.
	_joy_axis(0, JOY_AXIS_RIGHT_X, 1.0)
	await _wait_seconds(0.22)
	_joy_axis(0, JOY_AXIS_RIGHT_X, 0.0)
	await _wait_frames(2)


func _tap_joy(device: int, button: JoyButton) -> void:
	_joy_button(device, button, true)
	await _wait_frames(3)
	_joy_button(device, button, false)
	await _wait_frames(3)


func _joy_axis(device: int, axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)


func _joy_button(device: int, button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)


func _save_shot(filename: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var image := get_tree().root.get_viewport().get_texture().get_image()
	var path := OUT_DIR.path_join(filename)
	var err := image.save_png(path)
	print("screenshot ", path, " err=", err, " size=", image.get_width(), "x", image.get_height())


func _wait_frames(count: int) -> void:
	for i in range(count):
		await get_tree().process_frame


func _wait_seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
