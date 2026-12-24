extends Node

## Plays one full win sequence for movie capture.
## WINNER=player|director godot --path . res://tests/capture_slam.tscn


func _ready() -> void:
	call_deferred("_boot")


func _boot() -> void:
	var winner := OS.get_environment("BRAKELAP_WINNER")
	if winner != "director":
		winner = "player"
	var game_root: Node = load("res://scenes/game_root.tscn").instantiate()
	get_tree().root.add_child(game_root)
	await get_tree().process_frame
	await get_tree().process_frame
	ResolutionSettings.set_resolution(Vector2i(1280, 720), false)
	Session.reset_roles()
	game_root.show_title()
	await _wait_frames(8)
	await _tap_joy(0, JOY_BUTTON_A)
	await _tap_joy(1, JOY_BUTTON_B)
	await _tap_joy(0, JOY_BUTTON_START)
	await _wait_frames(10)
	if winner == "player":
		var arena := Session.current_screen()
		var player: Node2D = arena.get_node("Player")
		for node in get_tree().get_nodes_in_group("objectives"):
			player.global_position = (node as Node2D).global_position
			await get_tree().physics_frame
			await get_tree().physics_frame
			await get_tree().physics_frame
			await get_tree().physics_frame
	else:
		var player := Session.current_screen().get_node("Player")
		player.lives = 1
		player.invuln_left = 0.0
		player.try_hit(player.global_position)
	# Hold through the death/win beat, slam, cheer, and announcer.
	await get_tree().create_timer(GameConfig.ROUND_END_HOLD + 6.0).timeout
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


func _wait_frames(count: int) -> void:
	for i in range(count):
		await get_tree().process_frame
