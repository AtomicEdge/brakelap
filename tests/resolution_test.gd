extends Node

## Resolution toggle, saved setting, and identical gameplay layout checks.
## Run: godot --headless --path . res://tests/resolution_test.tscn

const SETTINGS_PATH := "user://resolution_test_settings.cfg"

var _failed := 0
var _passed := 0


func _ready() -> void:
	call_deferred("_boot")


func _boot() -> void:
	_reset_settings_file()
	ResolutionSettings.settings_path = SETTINGS_PATH
	ResolutionSettings.load_saved()
	ResolutionSettings.set_resolution(ResolutionSettings.DEFAULT_SIZE, false)

	var game_root: Node = load("res://scenes/game_root.tscn").instantiate()
	get_tree().root.add_child(game_root)
	await get_tree().process_frame
	await get_tree().process_frame
	_run()


func _run() -> void:
	print("=== Maze of Mayhem resolution tests ===")
	await _test_default_and_invalid_save()
	await _test_toggle_and_no_role_clash()
	await _test_saved_setting_round_trip()
	await _test_gameplay_layout_identical()
	await _test_window_plan_for_small_monitors()
	print("=== Results: %d passed, %d failed ===" % [_passed, _failed])
	_reset_settings_file()
	get_tree().quit(0 if _failed == 0 else 1)


func _test_default_and_invalid_save() -> void:
	_reset_settings_file()
	ResolutionSettings.load_saved()
	_check(ResolutionSettings.current_size == Vector2i(1280, 720), "missing save falls back to 1280x720")

	_write_raw_settings("nope", "bad")
	ResolutionSettings.load_saved()
	_check(ResolutionSettings.current_size == Vector2i(1280, 720), "invalid save falls back to 1280x720")

	_write_raw_settings(1111, 2222)
	ResolutionSettings.load_saved()
	_check(ResolutionSettings.current_size == Vector2i(1280, 720), "unsupported save falls back to 1280x720")

	ResolutionSettings.set_resolution(Vector2i(1920, 1080))
	_check(ResolutionSettings.current_size == Vector2i(1920, 1080), "supported resolution can be applied")
	ResolutionSettings.set_resolution(Vector2i(1280, 720))


func _test_toggle_and_no_role_clash() -> void:
	await _goto_title()
	_check(ResolutionSettings.current_size == Vector2i(1280, 720), "title starts at 1280x720 for the toggle test")
	var title := Session.current_screen()
	_check(title != null and title.get_node("ResolutionLabel").text.contains("1280"), "title shows the current resolution")

	await _tap_joy(0, JOY_BUTTON_DPAD_RIGHT)
	_check(ResolutionSettings.current_size == Vector2i(1920, 1080), "D-pad right cycles 720p to 1080p")
	_check(Session.player_device == -1 and Session.director_device == -1, "D-pad right does not assign a role")
	_check(title.get_node("ResolutionLabel").text.contains("1920"), "title updates to 1920x1080")

	await _tap_joy(1, JOY_BUTTON_DPAD_RIGHT)
	_check(ResolutionSettings.current_size == Vector2i(3840, 2160), "D-pad right cycles 1080p to 4K")
	_check(title.get_node("ResolutionLabel").text.contains("3840"), "title updates to 3840x2160")

	await _tap_joy(0, JOY_BUTTON_DPAD_RIGHT)
	_check(ResolutionSettings.current_size == Vector2i(1280, 720), "D-pad right wraps from 4K to 720p")

	await _tap_joy(0, JOY_BUTTON_DPAD_LEFT)
	_check(ResolutionSettings.current_size == Vector2i(3840, 2160), "D-pad left cycles backward to 4K")

	await _tap_key(KEY_RIGHT)
	_check(ResolutionSettings.current_size == Vector2i(1280, 720), "keyboard Right cycles the resolution")
	await _tap_key(KEY_LEFT)
	_check(ResolutionSettings.current_size == Vector2i(3840, 2160), "keyboard Left cycles the resolution")

	Session.set_match_mode(Session.MODE_SINGLE)
	await _tap_joy(0, JOY_BUTTON_A)
	_check(Session.player_device == 0, "A still joins as Champion after using the resolution toggle")
	await _tap_joy(1, JOY_BUTTON_B)
	_check(Session.director_device == 1, "B still joins as Overlord after using the resolution toggle")
	await _tap_joy(0, JOY_BUTTON_DPAD_LEFT)
	_check(Session.both_roles_assigned(), "changing resolution does not clear assigned roles")
	_check(ResolutionSettings.current_size == Vector2i(1920, 1080), "toggle still works after roles are assigned")

	await _tap_joy(0, JOY_BUTTON_START)
	await _wait_frames(6)
	_check(_current_scene_name() == "Arena", "Start still begins the round after a resolution change")
	_check(ResolutionSettings.current_size == Vector2i(1920, 1080), "chosen resolution stays in effect during play")
	ResolutionSettings.set_resolution(Vector2i(1280, 720))


func _test_saved_setting_round_trip() -> void:
	ResolutionSettings.settings_path = SETTINGS_PATH
	ResolutionSettings.set_resolution(Vector2i(3840, 2160), true)
	ResolutionSettings.current_size = Vector2i(1280, 720)
	ResolutionSettings.load_saved()
	_check(ResolutionSettings.current_size == Vector2i(3840, 2160), "saved 4K setting is restored")

	ResolutionSettings.set_resolution(Vector2i(1920, 1080), true)
	ResolutionSettings.current_size = Vector2i(1280, 720)
	ResolutionSettings.load_saved()
	_check(ResolutionSettings.current_size == Vector2i(1920, 1080), "saved 1080p setting is restored")
	ResolutionSettings.set_resolution(Vector2i(1280, 720), true)


func _test_gameplay_layout_identical() -> void:
	var snapshots: Array[Dictionary] = []
	for size in ResolutionSettings.RESOLUTIONS:
		ResolutionSettings.set_resolution(size, false)
		await _wait_frames(3)
		await _start_standard_round()
		snapshots.append(_capture_layout_snapshot(size))
		_check(ResolutionSettings.render_viewport() != null, "render viewport exists at %s" % ResolutionSettings.label_for(size))
		_check(ResolutionSettings.render_viewport().size == size, "internal draw size is %s" % ResolutionSettings.label_for(size))
		_check(is_equal_approx(ResolutionSettings.scale_factor(), float(size.x) / 1280.0), "design scale matches %s" % ResolutionSettings.label_for(size))

	var baseline: Dictionary = snapshots[0]
	for i in range(1, snapshots.size()):
		var other: Dictionary = snapshots[i]
		_check(other["arena_size"] == baseline["arena_size"], "arena size stays 1280x720 at %s" % other["label"])
		_check(other["player_spawn"] == baseline["player_spawn"], "Player spawn stays the same at %s" % other["label"])
		_check(other["walls"] == baseline["walls"], "wall positions stay the same at %s" % other["label"])
		_check(other["hud_bar"] == baseline["hud_bar"], "HUD bar layout stays the same at %s" % other["label"])
		_check(other["hud_lives"] == baseline["hud_lives"], "HUD lives position stays the same at %s" % other["label"])
		_check(other["player_radius"] == baseline["player_radius"], "Player collision stays the same at %s" % other["label"])
		_check(other["player_speed"] == baseline["player_speed"], "Player speed stays the same at %s" % other["label"])
		_check(other["floor_world"] == baseline["floor_world"], "floor covers the same arena at %s" % other["label"])

	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = 424242
	var layout_a: Dictionary = PickupPlacer.generate_round_layout(rng_a)
	for size in ResolutionSettings.RESOLUTIONS:
		ResolutionSettings.set_resolution(size, false)
		var rng_b := RandomNumberGenerator.new()
		rng_b.seed = 424242
		var layout_b: Dictionary = PickupPlacer.generate_round_layout(rng_b)
		_check(_layout_signature(layout_a) == _layout_signature(layout_b), "pickup layout seed is identical at %s" % ResolutionSettings.label_for(size))

	ResolutionSettings.set_resolution(Vector2i(1280, 720), false)


func _test_window_plan_for_small_monitors() -> void:
	var decor := Vector2i(16, 40)
	var hd := ResolutionSettings.window_plan(Vector2i(1280, 720), Rect2i(0, 0, 1920, 1040), decor)
	_check(String(hd["mode"]) == "windowed", "720p stays windowed on a 1080p-class work area")

	var same := ResolutionSettings.window_plan(Vector2i(1920, 1080), Rect2i(0, 0, 1920, 1040), decor)
	_check(String(same["mode"]) == "fullscreen", "1080p uses fullscreen when the decorated window cannot fit")

	var uhd := ResolutionSettings.window_plan(Vector2i(3840, 2160), Rect2i(0, 0, 1920, 1040), decor)
	_check(String(uhd["mode"]) == "fullscreen", "4K uses fullscreen on a 1080p monitor")
	_check(uhd["window_size"] == Vector2i(1920, 1040), "4K on a 1080p monitor fits the picture to the work area")

	var large := ResolutionSettings.window_plan(Vector2i(3840, 2160), Rect2i(0, 0, 3840, 2100), decor)
	_check(String(large["mode"]) == "fullscreen", "4K uses fullscreen when a 4K monitor work area is shorter than the decorated window")

	var roomy := ResolutionSettings.window_plan(Vector2i(1920, 1080), Rect2i(0, 0, 3840, 2100), decor)
	_check(String(roomy["mode"]) == "windowed", "1080p stays windowed on a 4K monitor")


func _capture_layout_snapshot(size: Vector2i) -> Dictionary:
	var arena := Session.current_screen()
	var player: Node2D = arena.get_node("Player")
	var floor_sprite: Sprite2D = arena.get_node("Floor")
	var hud_bar: Control = arena.get_node("HUD/Root/Bar")
	var hud_lives: Control = arena.get_node("HUD/Root/Lives")
	var walls: Node = arena.get_node("Walls")
	var shape := player.get_node("CollisionShape2D").shape as CircleShape2D
	return {
		"label": ResolutionSettings.label_for(size),
		"arena_size": GameConfig.ARENA_SIZE,
		"player_spawn": player.global_position,
		"walls": [
			walls.get_node("Top").position,
			walls.get_node("Bottom").position,
			walls.get_node("Left").position,
			walls.get_node("Right").position,
		],
		"hud_bar": Rect2(hud_bar.position, hud_bar.size),
		"hud_lives": Rect2(hud_lives.position, hud_lives.size),
		"player_radius": shape.radius if shape != null else -1.0,
		"player_speed": GameConfig.PLAYER_SPEED,
		"floor_world": floor_sprite.scale * Vector2(floor_sprite.texture.get_width(), floor_sprite.texture.get_height()),
	}


func _layout_signature(layout: Dictionary) -> String:
	var parts: PackedStringArray = []
	for item in layout.get("objectives", []):
		var pos := item as Vector2
		parts.append("%d:%d" % [int(round(pos.x)), int(round(pos.y))])
	var power: Vector2 = layout.get("powerup", Vector2.ZERO)
	parts.append("p%d:%d" % [int(round(power.x)), int(round(power.y))])
	return ",".join(parts)


func _goto_title() -> void:
	get_tree().paused = false
	Session.round_active = false
	Session.reset_roles()
	Session._clear_disconnect_pause()
	var game_root := get_tree().get_first_node_in_group("game_root")
	if game_root != null:
		game_root.show_title()
	await _wait_frames(4)
	await _release_all()


func _start_standard_round() -> void:
	Session.set_match_mode(Session.MODE_SINGLE)
	await _goto_title()
	await _tap_joy(0, JOY_BUTTON_A)
	await _tap_joy(1, JOY_BUTTON_B)
	await _tap_joy(0, JOY_BUTTON_START)
	await _wait_frames(6)
	_check(_current_scene_name() == "Arena", "standard round helper reaches Arena")


func _tap_joy(device: int, button: JoyButton) -> void:
	_joy_button(device, button, true)
	await _wait_frames(3)
	_joy_button(device, button, false)
	await _wait_frames(3)


func _tap_key(keycode: Key) -> void:
	_key(keycode, true)
	await _wait_frames(3)
	_key(keycode, false)
	await _wait_frames(3)


func _joy_button(device: int, button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)


func _key(keycode: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _release_all() -> void:
	for device in [0, 1]:
		for button in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_START, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
			_joy_button(device, button, false)
	_key(KEY_LEFT, false)
	_key(KEY_RIGHT, false)
	await _wait_frames(2)


func _wait_frames(count: int) -> void:
	for i in range(count):
		await get_tree().process_frame


func _current_scene_name() -> String:
	var screen := Session.current_screen()
	if screen == null:
		return ""
	return String(screen.name)


func _write_raw_settings(width, height) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("display", "width", width)
	cfg.set_value("display", "height", height)
	cfg.save(SETTINGS_PATH)


func _reset_settings_file() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))


func _check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS  ", label)
	else:
		_failed += 1
		print("FAIL  ", label)
