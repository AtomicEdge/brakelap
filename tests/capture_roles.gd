extends Node

## Captures title role states and finished win screens, plus slam movies.
## Run windowed: godot --path . res://tests/capture_roles.tscn

const OUT_DIR := "/opt/cursor/artifacts"


func _ready() -> void:
	call_deferred("_boot")


func _boot() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var game_root: Node = load("res://scenes/game_root.tscn").instantiate()
	get_tree().root.add_child(game_root)
	await get_tree().process_frame
	await get_tree().process_frame
	_run()


func _run() -> void:
	await _capture_titles(Vector2i(1280, 720), "")
	await _capture_titles(Vector2i(3840, 2160), "_4k")
	await _capture_arena(Vector2i(1280, 720), "")
	await _capture_wins(Vector2i(1280, 720), "")
	get_tree().quit()


func _capture_titles(size: Vector2i, suffix: String) -> void:
	ResolutionSettings.set_resolution(size, false)
	await _goto_title()
	await _save_shot("title_roles_none%s.png" % suffix)
	await _tap_joy(0, JOY_BUTTON_A)
	await _wait_frames(4)
	await _save_shot("title_roles_champion%s.png" % suffix)
	await _tap_joy(1, JOY_BUTTON_B)
	await _wait_frames(4)
	await _save_shot("title_roles_both%s.png" % suffix)


func _capture_arena(size: Vector2i, suffix: String) -> void:
	ResolutionSettings.set_resolution(size, false)
	await _goto_title()
	await _tap_joy(0, JOY_BUTTON_A)
	await _tap_joy(1, JOY_BUTTON_B)
	await _tap_joy(0, JOY_BUTTON_START)
	await _wait_frames(10)
	await _save_shot("arena_hud_720p.png" if suffix == "" else "arena_hud%s.png" % suffix)


func _capture_wins(size: Vector2i, suffix: String) -> void:
	ResolutionSettings.set_resolution(size, false)
	await _goto_title()
	await _tap_joy(0, JOY_BUTTON_A)
	await _tap_joy(1, JOY_BUTTON_B)
	await _tap_joy(0, JOY_BUTTON_START)
	await _wait_frames(8)
	await _win_as_champion()
	await _wait_seconds(GameConfig.ROUND_END_HOLD + 1.35)
	await _save_shot("win_champion_720p_clear.png" if suffix == "" else "win_champion%s.png" % suffix)
	await _tap_joy(0, JOY_BUTTON_A)
	await _wait_frames(8)
	await _win_as_overlord()
	await _wait_seconds(GameConfig.ROUND_END_HOLD + 1.35)
	await _save_shot("win_overlord_720p_clear.png" if suffix == "" else "win_overlord%s.png" % suffix)


func _win_as_champion() -> void:
	var arena := Session.current_screen()
	var player: Node2D = arena.get_node("Player")
	for node in get_tree().get_nodes_in_group("objectives"):
		player.global_position = (node as Node2D).global_position
		await get_tree().physics_frame
		await get_tree().physics_frame
		await get_tree().physics_frame
		await get_tree().physics_frame


func _win_as_overlord() -> void:
	var player := Session.current_screen().get_node("Player")
	player.lives = 1
	player.invuln_left = 0.0
	player.try_hit(player.global_position)


func _goto_title() -> void:
	Session.round_active = false
	Session.reset_roles()
	var boot_root := get_tree().get_first_node_in_group("game_root")
	if boot_root != null:
		boot_root.show_title()
	await _wait_frames(6)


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
