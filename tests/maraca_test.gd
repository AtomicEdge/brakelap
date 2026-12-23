extends Node

## Maraca dance, music, and Overlord surge checks.
## Run: godot --headless --path . res://tests/maraca_test.tscn

const PLAYER_DEV := 0
const DIRECTOR_DEV := 1

var _failed := 0
var _passed := 0


func _ready() -> void:
	call_deferred("_boot")


func _boot() -> void:
	var game_root: Node = load("res://scenes/game_root.tscn").instantiate()
	get_tree().root.add_child(game_root)
	await get_tree().process_frame
	await get_tree().process_frame
	_run()


func _run() -> void:
	print("=== Brakelap maraca tests ===")
	await _test_spawn_chance()
	await _test_freeze_and_no_contact()
	await _test_kill_dancing_enemy()
	await _test_late_spawn_joins_dance()
	await _test_timer_restart_and_expiry()
	await _test_pause_and_round_reset()
	await _test_music_start_restart_pause_stop()
	await _test_fire_rate_does_not_surge()
	await _test_surge_after_dance_free_spawn_and_mana()
	await _test_second_maraca_during_surge()
	await _test_surge_pause_and_reset()
	await _test_wave_stays_smooth()
	print("=== Results: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _test_spawn_chance() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261223
	var maracas := 0
	var trials := 600
	Session.forced_powerup_kind = ""
	for i in range(trials):
		if PickupPlacer.choose_powerup_kind(rng) == "maraca":
			maracas += 1
	var ratio := float(maracas) / float(trials)
	print("MEASURED  maraca_ratio=%.3f  chance=%.3f" % [ratio, GameConfig.MARACA_CHANCE])
	_check(ratio > 0.10 and ratio < 0.24, "maraca appears in roughly 1 of 6 power-ups")
	Session.forced_powerup_kind = "maraca"
	_check(PickupPlacer.choose_powerup_kind(rng) == "maraca", "forced maraca kind is honoured")
	Session.forced_powerup_kind = "rapid"
	_check(PickupPlacer.choose_powerup_kind(rng) == "rapid", "forced rapid kind is honoured")
	Session.forced_powerup_kind = ""


func _test_freeze_and_no_contact() -> void:
	await _start_maraca_round()
	var player := _player()
	var director := _director()
	player.global_position = Vector2(640, 420)
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 0
	_check(director.try_spawn("left"), "spawn zombie for freeze test")
	var zombie := _latest_enemy()
	zombie.global_position = Vector2(500, 420)
	await _collect_maraca()
	_check(_party().is_dancing(), "collecting the maraca starts the dance")
	var held := zombie.global_position
	var lives_before: int = player.lives
	player.global_position = zombie.global_position
	await _wait_seconds(0.45)
	_check(is_instance_valid(zombie) and zombie.global_position.distance_to(held) < 2.0, "dancing zombie stays frozen in place")
	_check(player.lives == lives_before, "dancing zombie does not hurt on contact")
	_check(String(zombie.current_pose()) in ["jump", "cheer0", "wide", "duck", "cheer1", "show"], "zombie uses a dance pose")


func _test_kill_dancing_enemy() -> void:
	await _start_maraca_round()
	var director := _director()
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 0
	director.try_spawn("right")
	var zombie := _latest_enemy()
	await _collect_maraca()
	_check(_party().is_dancing(), "dance is active before the kill")
	zombie.take_damage(GameConfig.GOBLIN_HEALTH)
	await _wait_seconds(GameConfig.ENEMY_DEFEAT_HOLD + 0.08)
	_check(not is_instance_valid(zombie), "a dancing zombie can still be shot and killed")


func _test_late_spawn_joins_dance() -> void:
	await _start_maraca_round()
	await _collect_maraca()
	var director := _director()
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 1
	_check(director.try_spawn("top"), "spawn robot during the dance")
	await _wait_physics(4)
	var robot := _latest_enemy()
	var held := robot.global_position
	await _wait_seconds(0.35)
	_check(is_instance_valid(robot) and robot.global_position.distance_to(held) < 2.0, "late robot stays frozen")
	_check(String(robot.current_pose()) in ["jump", "cheer0", "wide", "duck", "cheer1", "show"], "late robot joins the dance")
	await _wait_physics(2)
	var pose_a := String(robot.current_pose())
	var step_a: int = _party().dance_step()
	var expected := String(ToonAnim.dance_pose("robot", step_a)["pose"])
	if pose_a != expected:
		await _wait_physics(2)
		pose_a = String(robot.current_pose())
		step_a = _party().dance_step()
		expected = String(ToonAnim.dance_pose("robot", step_a)["pose"])
	_check(pose_a == expected, "late robot pose matches the shared step")


func _test_timer_restart_and_expiry() -> void:
	await _start_maraca_round()
	await _collect_maraca()
	await _wait_seconds(0.6)
	var left_before: float = _party().dance_left
	_check(left_before < GameConfig.MARACA_DURATION - 0.3, "dance timer counts down")
	_party().start_dance()
	_check(_party().dance_left > GameConfig.MARACA_DURATION - 0.15, "second maraca restarts the timer")
	_check(not _party().is_surging(), "restarting the dance does not start a surge")
	await _wait_seconds(GameConfig.MARACA_DURATION + 0.12)
	_check(not _party().is_dancing(), "dance expires after its duration")
	_check(_party().is_surging(), "surge starts only after the dance ends")


func _test_pause_and_round_reset() -> void:
	await _start_maraca_round()
	await _collect_maraca()
	await _wait_seconds(0.25)
	var left: float = _party().dance_left
	Session.notify_joy_connection(PLAYER_DEV, false)
	await _wait_frames(3)
	_check(get_tree().paused, "disconnect pauses the tree during the dance")
	await _wait_seconds(0.35)
	_check(is_equal_approx(_party().dance_left, left) or _party().dance_left > left - 0.05, "dance timer pauses with the game")
	Session.notify_joy_connection(PLAYER_DEV, true)
	await _wait_frames(3)
	_check(not get_tree().paused, "reconnect resumes the dance")

	_player().lives = 1
	_player().invuln_left = 0.0
	_player().try_hit(_player().global_position)
	await _wait_seconds(GameConfig.ROUND_END_HOLD + 0.12)
	_check(_current_scene_name() == "Result", "loss ends the round during a dance")
	_check(get_tree().get_first_node_in_group("maraca_party") == null, "loss clears the maraca party")

	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _wait_frames(6)
	_check(_current_scene_name() == "Arena", "replay starts a fresh arena")
	_check(not _party().is_dancing() and not _party().is_surging(), "replay clears dance and surge")

	await _collect_maraca()
	Session.return_to_title()
	await _wait_frames(6)
	_check(_current_scene_name() == "Title", "return to title leaves the arena")
	_check(get_tree().get_first_node_in_group("maraca_party") == null, "title clears the maraca party")


func _test_music_start_restart_pause_stop() -> void:
	await _start_maraca_round()
	_check(not _party().music_playing(), "music is silent before pickup")
	await _collect_maraca()
	await _wait_frames(2)
	_check(_party().music_playing(), "music starts on maraca pickup")
	_check(_party().shake_playing(), "maraca shake starts with the music")
	_party().start_dance()
	await _wait_frames(2)
	_check(_party().music_playing(), "restart keeps a single music playback")
	_check(_party().get_node("Music") != null, "music player exists once")
	Session.notify_joy_connection(PLAYER_DEV, false)
	await _wait_frames(3)
	_check(get_tree().paused, "pause freezes the dance music with the game")
	Session.notify_joy_connection(PLAYER_DEV, true)
	await _wait_frames(3)
	await _wait_seconds(GameConfig.MARACA_DURATION + 0.15)
	_check(not _party().music_playing(), "music stops when the dance ends")
	_check(not _party().shake_playing(), "shake stops when the dance ends")


func _test_fire_rate_does_not_surge() -> void:
	Session.forced_powerup_kind = "rapid"
	await _start_standard_round()
	Session.forced_powerup_kind = ""
	var powerups := get_tree().get_nodes_in_group("powerups")
	_player().global_position = (powerups[0] as Node2D).global_position
	await _wait_physics(8)
	_check(_player().powerup_left > 0.0, "rapid fire still starts")
	_check(not _party().is_dancing(), "rapid fire does not start a dance")
	_check(not _party().is_surging(), "rapid fire does not trigger a surge")
	await _wait_seconds(0.2)
	_check(not _party().is_surging(), "rapid fire still has no surge after a short wait")


func _test_surge_after_dance_free_spawn_and_mana() -> void:
	await _start_maraca_round()
	var director := _director()
	director.mana = 40.0
	await _collect_maraca()
	_protect_player()
	_check(not _party().is_surging(), "surge does not start during the dance")
	await _wait_seconds(GameConfig.MARACA_DURATION + 0.12)
	_check(_party().is_surging(), "surge starts when the dance ends")
	_check(director.surge_active, "director enters surge mode")
	var mana_at_start: float = director.mana
	_check(mana_at_start >= 40.0, "surge begins from the current mana")
	director.selected_index = 0
	var before := _enemy_count()
	_check(director.try_spawn("left"), "surge spawn succeeds with no mana cost")
	_check(is_equal_approx(director.mana, mana_at_start), "surge spawn does not spend mana")
	_check(_enemy_count() == before + 1, "surge spawn adds an enemy")
	_check(not director.try_spawn("right"), "surge cooldown blocks an immediate second spawn")
	await _wait_seconds(GameConfig.SURGE_SPAWN_COOLDOWN + 0.03)
	_check(director.try_spawn("right"), "surge spawn works again after the cooldown")
	_protect_player()
	await _wait_seconds(GameConfig.SURGE_DURATION + 0.12)
	_check(_current_scene_name() == "Arena", "surge expiry test stays in the arena")
	_check(not _party().is_surging(), "surge expires after its duration")
	_check(not director.surge_active, "director leaves surge mode")
	_check(is_equal_approx(director.mana, mana_at_start) or director.mana >= mana_at_start, "mana returns to normal rules from the surge start level")
	director.mana = 5.0
	_check(not director.try_spawn("top"), "after the surge, empty mana refuses a spawn again")


func _test_second_maraca_during_surge() -> void:
	await _start_maraca_round()
	await _collect_maraca()
	await _wait_seconds(GameConfig.MARACA_DURATION + 0.12)
	_check(_party().is_surging(), "surge is running before the second maraca")
	_party().start_dance()
	_protect_player()
	_check(_party().is_dancing(), "second maraca starts a new dance")
	_check(not _party().is_surging(), "second maraca ends the surge")
	_party().start_dance()
	_check(_party().dance_left > GameConfig.MARACA_DURATION - 0.2, "restarting the dance does not bank extra surges")
	await _wait_seconds(GameConfig.MARACA_DURATION + 0.12)
	_check(_party().is_surging(), "one new surge follows the interrupted dance")
	_check(not _party().is_dancing(), "dance is over when the new surge begins")


func _test_surge_pause_and_reset() -> void:
	await _start_maraca_round()
	await _collect_maraca()
	await _wait_seconds(GameConfig.MARACA_DURATION + 0.12)
	_protect_player()
	_check(_party().is_surging(), "surge is active for the pause test")
	var left: float = _party().surge_left
	Session.notify_joy_connection(DIRECTOR_DEV, false)
	await _wait_frames(3)
	await _wait_seconds(0.3)
	_check(_party().surge_left > left - 0.05, "surge timer pauses with the game")
	Session.notify_joy_connection(DIRECTOR_DEV, true)
	await _wait_frames(3)

	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	await _wait_seconds(GameConfig.ROUND_END_HOLD + 0.12)
	_check(_current_scene_name() == "Result", "win during a surge reaches the result screen")
	_check(get_tree().get_first_node_in_group("maraca_party") == null, "win clears the surge")


func _test_wave_stays_smooth() -> void:
	await _start_maraca_round()
	await _collect_maraca()
	await _wait_seconds(GameConfig.MARACA_DURATION + 0.12)
	_protect_player()
	var director := _director()
	director.selected_index = 0
	var spawned := 0
	while _party() != null and _party().is_surging():
		if director.try_spawn(["top", "right", "bottom", "left"][spawned % 4]):
			spawned += 1
		await get_tree().process_frame
	print("MEASURED  surge_spawns=", spawned, " enemies=", _enemy_count())
	_check(spawned >= 20, "a fast Overlord can flood the arena during the surge")
	var t0 := Time.get_ticks_usec()
	await _wait_physics(30)
	var elapsed_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	print("MEASURED  30 physics frames ms=", elapsed_ms)
	_check(elapsed_ms < 1200.0, "a full surge wave stays smooth enough to play")
	_check(_enemy_count() >= 20, "the wave remains on screen")


func _start_maraca_round() -> void:
	Session.forced_powerup_kind = "maraca"
	await _start_standard_round()
	Session.forced_powerup_kind = ""
	var maracas := get_tree().get_nodes_in_group("maracas")
	_check(maracas.size() == 1, "forced round places a maraca")


func _protect_player() -> void:
	var player := _player()
	if player == null:
		return
	player.lives = 99
	player.invuln_left = 30.0
	player.global_position = Vector2(640, 400)


func _collect_maraca() -> void:
	var maracas := get_tree().get_nodes_in_group("maracas")
	if maracas.is_empty():
		_party().start_dance()
		return
	_player().global_position = (maracas[0] as Node2D).global_position
	await _wait_physics(8)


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
	await _goto_title()
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_B)
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_START)
	await _wait_frames(6)
	_check(_current_scene_name() == "Arena", "standard round helper reaches Arena")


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


func _release_all() -> void:
	for device in [PLAYER_DEV, DIRECTOR_DEV]:
		for button in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
			_joy_button(device, button, false)
		for axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]:
			var event := InputEventJoypadMotion.new()
			event.device = device
			event.axis = axis
			event.axis_value = 0.0
			Input.parse_input_event(event)
	await _wait_frames(2)


func _wait_frames(count: int) -> void:
	for i in range(count):
		await get_tree().process_frame


func _wait_physics(count: int) -> void:
	for i in range(count):
		await get_tree().physics_frame


func _wait_seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _current_scene_name() -> String:
	var screen := Session.current_screen()
	if screen == null:
		return ""
	return String(screen.name)


func _arena() -> Node:
	return Session.current_screen()


func _player() -> CharacterBody2D:
	return Session.current_screen().get_node("Player")


func _director() -> Node:
	return Session.current_screen().get_node("Director")


func _party() -> Node:
	var screen := Session.current_screen()
	if screen == null or not screen.has_node("MaracaParty"):
		return null
	return screen.get_node("MaracaParty")


func _enemy_count() -> int:
	return get_tree().get_nodes_in_group("enemies").size()


func _latest_enemy() -> Node2D:
	var enemies := get_tree().get_nodes_in_group("enemies")
	if enemies.is_empty():
		return null
	return enemies[enemies.size() - 1] as Node2D


func _check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS  ", label)
	else:
		_failed += 1
		print("FAIL  ", label)
