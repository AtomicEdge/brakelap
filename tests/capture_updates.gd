extends Node

## Captures the three 720p update screenshots.
## Run windowed: godot --path . res://tests/capture_updates.tscn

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
	ResolutionSettings.set_resolution(Vector2i(1280, 720), false)
	await _wait_frames(4)

	Session.reset_roles()
	Session.set_match_mode(Session.MODE_SINGLE)
	var boot_root := get_tree().get_first_node_in_group("game_root")
	if boot_root != null:
		boot_root.show_title()
	await _wait_frames(6)
	await _tap_joy(0, JOY_BUTTON_A)
	await _tap_joy(1, JOY_BUTTON_B)
	await _wait_frames(4)
	await _save_shot("title_mode_and_overlord_hints.png")

	Session.start_match()
	await _wait_frames(8)
	var arena := Session.current_screen()
	var abilities: Node = arena.get_node("OverlordAbilities")
	abilities.fill_ultimate()
	await _wait_frames(10)
	abilities.try_use("flame")
	await _wait_seconds(0.15)
	# Keep the pop-up visible with the fire strip for the screenshot.
	abilities.fill_ultimate()
	await _wait_frames(12)
	await _save_shot("popup_and_fire_strip.png")

	Session.play_again()
	await _wait_frames(8)
	arena = Session.current_screen()
	var player: Node2D = arena.get_node("Player")
	player.global_position = Vector2(220, 520)
	var director: Node = arena.get_node("Director")
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 1
	director.try_spawn("right")
	await _wait_frames(3)
	var robot: Node2D = null
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.has_method("is_overlapping_gem"):
			robot = enemy
	var gem: Node2D = null
	for node in get_tree().get_nodes_in_group("objectives"):
		if node.has_method("is_collected") and node.is_collected():
			continue
		gem = node
		break
	if robot != null and gem != null:
		robot.global_position = gem.global_position
		if robot.has_method("_try_gem_turret"):
			robot._try_gem_turret()
	await _wait_frames(4)
	await _save_shot("robot_shooting_from_gem.png")
	get_tree().quit()


func _tap_joy(device: int, button: JoyButton) -> void:
	_joy_button(device, button, true)
	await _wait_frames(3)
	_joy_button(device, button, false)
	await _wait_frames(3)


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
