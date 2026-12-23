extends Node

## Captures the title toggle and the same gameplay scene at 720p, 1080p, and 4K.
## Run windowed: godot --path . res://tests/capture_resolutions.tscn

const OUT_DIR := "/opt/cursor/artifacts"


func _ready() -> void:
	call_deferred("_boot")


func _boot() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	ResolutionSettings.set_resolution(Vector2i(1280, 720), false)
	var game_root: Node = load("res://scenes/game_root.tscn").instantiate()
	get_tree().root.add_child(game_root)
	await get_tree().process_frame
	await get_tree().process_frame
	_run()


func _run() -> void:
	Session.reset_roles()
	var boot_root := get_tree().get_first_node_in_group("game_root")
	if boot_root != null:
		boot_root.show_title()
	await _wait_frames(6)

	for size in ResolutionSettings.RESOLUTIONS:
		ResolutionSettings.set_resolution(size, false)
		await _wait_frames(8)
		await _save_shot("title_%dx%d.png" % [size.x, size.y])

	ResolutionSettings.set_resolution(Vector2i(1280, 720), false)
	await _wait_frames(4)
	await _tap_joy(0, JOY_BUTTON_A)
	await _tap_joy(1, JOY_BUTTON_B)
	await _tap_joy(0, JOY_BUTTON_START)
	await _wait_frames(8)

	Session.forced_floor_kind = "grass"
	Session.play_again()
	await _wait_frames(8)
	await _stage_cast()

	var staged := _snapshot_positions()
	for size in ResolutionSettings.RESOLUTIONS:
		ResolutionSettings.set_resolution(size, false)
		await _wait_frames(8)
		_restore_positions(staged)
		await _wait_frames(4)
		await _save_shot("gameplay_%dx%d.png" % [size.x, size.y])

	get_tree().quit()


func _stage_cast() -> void:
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

	_joy_axis(0, JOY_AXIS_RIGHT_X, 1.0)
	await _wait_seconds(0.22)
	_joy_axis(0, JOY_AXIS_RIGHT_X, 0.0)
	await _wait_frames(2)
	director.set_process(false)
	director.mana = GameConfig.MANA_START
	arena.get_node("HUD").set_mana(GameConfig.MANA_START, GameConfig.MANA_MAX)
	arena.set_process(false)


func _snapshot_positions() -> Dictionary:
	var data := {
		"player": (Session.current_screen().get_node("Player") as Node2D).global_position,
		"enemies": [],
		"objectives": [],
		"powerups": [],
		"bullets": [],
	}
	for enemy in get_tree().get_nodes_in_group("enemies"):
		data["enemies"].append({"node": enemy, "pos": (enemy as Node2D).global_position})
	for node in get_tree().get_nodes_in_group("objectives"):
		data["objectives"].append({"node": node, "pos": (node as Node2D).global_position})
	for node in get_tree().get_nodes_in_group("powerups"):
		data["powerups"].append({"node": node, "pos": (node as Node2D).global_position})
	var bullets := Session.current_screen().get_node_or_null("Bullets")
	if bullets != null:
		for bullet in bullets.get_children():
			data["bullets"].append({"node": bullet, "pos": (bullet as Node2D).global_position})
			(bullet as Node).set_physics_process(false)
	return data


func _restore_positions(data: Dictionary) -> void:
	var player: Node2D = Session.current_screen().get_node("Player")
	player.global_position = data["player"]
	player.set_physics_process(false)
	for item in data["enemies"]:
		if is_instance_valid(item["node"]):
			(item["node"] as Node2D).global_position = item["pos"]
	for item in data["objectives"]:
		if is_instance_valid(item["node"]):
			(item["node"] as Node2D).global_position = item["pos"]
	for item in data["powerups"]:
		if is_instance_valid(item["node"]):
			(item["node"] as Node2D).global_position = item["pos"]
	for item in data["bullets"]:
		if is_instance_valid(item["node"]):
			(item["node"] as Node2D).global_position = item["pos"]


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
	var image := ResolutionSettings.capture_image()
	var path := OUT_DIR.path_join(filename)
	var err := image.save_png(path)
	print("screenshot ", path, " err=", err, " size=", image.get_width(), "x", image.get_height())


func _wait_frames(count: int) -> void:
	for i in range(count):
		await get_tree().process_frame


func _wait_seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
