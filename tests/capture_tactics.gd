extends Node

## Captures 720p screenshots of corridor walls, an Overlord barrier, and a gem countdown ring.
## Run windowed: godot --path . res://tests/capture_tactics.tscn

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
	Session.forced_wall_layout = "l_corridors"
	Session.forced_floor_kind = "grass"
	var boot_root := get_tree().get_first_node_in_group("game_root")
	if boot_root != null:
		boot_root.show_title()
	await _wait_frames(6)
	await _save_shot("title_maze_of_mayhem_logo.png")
	await _tap_joy(0, JOY_BUTTON_A)
	await _tap_joy(1, JOY_BUTTON_B)
	Session.start_match()
	await _wait_frames(10)
	var arena := Session.current_screen()
	var banner := arena.get_node_or_null("RoleBannerLayer/RoleBanner")
	if banner != null:
		banner.visible = false
	await _save_shot("corridor_arena_walls.png")

	var director: Node = arena.get_node("Director")
	director.mana = GameConfig.MANA_MAX
	director.pointed_dir = "top"
	director.try_place_barrier("top")
	await _wait_frames(8)
	await _save_shot("overlord_barrier_active.png")

	var gem: Node2D = null
	for node in get_tree().get_nodes_in_group("objectives"):
		if node.has_method("is_collected") and node.is_collected():
			continue
		gem = node
		break
	if gem != null:
		gem.countdown_left = gem.countdown_max * 0.62
		var player: Node2D = arena.get_node("Player")
		player.global_position = gem.global_position + Vector2(-70, 40)
	await _wait_frames(6)
	await _save_shot("gem_countdown_ring.png")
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
