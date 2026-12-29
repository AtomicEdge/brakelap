extends Node

## Match background music checks.
## Run: godot --headless --path . res://tests/match_music_test.tscn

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
	print("=== Maze of Mayhem match music tests ===")
	await _wait_frames(2)
	await _test_loads_loops_and_level()
	await _test_plays_in_both_modes()
	await _test_position_carries_and_resets()
	await _test_silent_on_result_between_rounds_and_title()
	await _test_maraca_dance_fades_and_returns()
	await _test_round_end_during_dance_stays_silent()
	await _test_disconnect_pause_and_resume()
	await _test_only_one_player_active()
	await _test_full_five_round_match()
	print("=== Results: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _test_loads_loops_and_level() -> void:
	_check(ResourceLoader.exists(GameConfig.MATCH_MUSIC_PATH), "match music file exists")
	var stream: AudioStream = load(GameConfig.MATCH_MUSIC_PATH)
	_check(stream != null, "match music loads as audio")
	_check(is_equal_approx(GameConfig.MATCH_MUSIC_DB, -20.0), "match music level is MATCH_MUSIC_DB")
	await _start_single_round()
	_check(MatchMusic.is_playing(), "match music starts as the round begins")
	_check(MatchMusic.music_is_looping(), "match music loops")
	_check(is_equal_approx(MatchMusic.current_volume_db(), GameConfig.MATCH_MUSIC_DB), "playing match music uses MATCH_MUSIC_DB")
	_check(MatchMusic.playing_player_count() == 1, "exactly one match music player is active at round start")


func _test_plays_in_both_modes() -> void:
	await _start_single_round()
	_check(_current_scene_name() == "Arena", "1v1 round reaches the arena")
	_check(MatchMusic.is_playing(), "match music plays in 1v1 mode")
	await _start_five_round_match()
	_check(_current_scene_name() == "Arena", "five-round match reaches the arena")
	_check(MatchMusic.is_playing(), "match music plays in five-round mode")
	_check(is_equal_approx(MatchMusic.current_volume_db(), GameConfig.MATCH_MUSIC_DB), "five-round match music stays at MATCH_MUSIC_DB")


func _test_position_carries_and_resets() -> void:
	await _start_five_round_match()
	await _wait_seconds(0.55)
	var first_pos := MatchMusic.playback_position()
	_check(first_pos > 0.2, "match music advances during the first five-round round")
	await _win_round_as_champion()
	await _wait_seconds(GameConfig.MATCH_MUSIC_FADE + 0.08)
	_check(not MatchMusic.is_playing(), "match music stops after the round-end fade")
	var held_pos := MatchMusic.playback_position()
	_check(held_pos >= first_pos - 0.05, "round end keeps the track position")
	await _await_between_rounds()
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _wait_frames(6)
	_check(_current_scene_name() == "Arena", "five-round play continues to the next round")
	_check(MatchMusic.is_playing(), "match music resumes in the next five-round round")
	var next_pos := MatchMusic.playback_position()
	_check(next_pos >= held_pos - 0.12, "the next five-round round continues from the saved track position")
	_check(next_pos > 0.2, "the next five-round round does not restart the track")

	await _goto_title()
	await _start_five_round_match()
	_check(MatchMusic.playback_position() < 0.25, "a brand-new five-round match starts from the beginning")

	await _start_single_round()
	await _wait_seconds(0.45)
	_check(MatchMusic.playback_position() > 0.2, "1v1 match music advances")
	await _win_round_as_champion()
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _wait_frames(6)
	_check(_current_scene_name() == "Arena", "1v1 play again starts a new match")
	_check(MatchMusic.is_playing(), "1v1 replay starts match music")
	_check(MatchMusic.playback_position() < 0.25, "a brand-new 1v1 match starts from the beginning")


func _test_silent_on_result_between_rounds_and_title() -> void:
	await _start_five_round_match()
	_check(MatchMusic.is_playing(), "match music is playing before the result screen")
	await _win_round_as_champion()
	_check(_current_scene_name() == "Result", "round end reaches the result screen")
	await _wait_seconds(GameConfig.MATCH_MUSIC_FADE + 0.08)
	_check(not MatchMusic.is_playing(), "match music is silent on the result screen")
	_check(MatchMusic.playing_player_count() == 0, "no match music player stays active under the result screen")
	var root := get_tree().get_first_node_in_group("game_root")
	_check(root != null and root.held_arena != null, "the finished arena stays under the result screen")
	if root != null and root.held_arena != null:
		_check(root.held_arena.process_mode == Node.PROCESS_MODE_DISABLED, "the held arena has processing disabled")
	await _await_between_rounds()
	_check(_current_scene_name() == "BetweenRounds", "five-round play reaches the between-rounds screen")
	_check(not MatchMusic.is_playing(), "match music is silent on the between-rounds screen")

	await _goto_title()
	_check(_current_scene_name() == "Title", "returning from a match reaches the title screen")
	_check(not MatchMusic.is_playing(), "match music is silent on the title screen")
	_check(not IntroAudio.is_music_playing() or not MatchMusic.is_playing(), "match music never overlaps the title music")

	await _start_single_round()
	Session.return_to_title()
	await _wait_frames(6)
	_check(_current_scene_name() == "Title", "leaving a live round returns to the title screen")
	_check(not MatchMusic.is_playing(), "returning to the title screen stops match music")


func _test_maraca_dance_fades_and_returns() -> void:
	Session.forced_powerup_kind = "maraca"
	await _start_single_round()
	Session.forced_powerup_kind = ""
	_check(MatchMusic.is_playing(), "match music plays before the maraca dance")
	await _collect_maraca()
	_check(_party() != null and _party().is_dancing(), "collecting the maraca starts the dance")
	await _wait_seconds(GameConfig.MATCH_MUSIC_FADE + 0.08)
	_check(not MatchMusic.is_playing(), "match music is silent during the maraca dance")
	await _wait_seconds(GameConfig.MARACA_DURATION + 0.12)
	_check(_party() != null and not _party().is_dancing(), "the maraca dance ends")
	await _wait_seconds(GameConfig.MATCH_MUSIC_FADE + 0.08)
	_check(MatchMusic.is_playing(), "match music returns after the maraca dance")
	_check(is_equal_approx(MatchMusic.current_volume_db(), GameConfig.MATCH_MUSIC_DB), "returned match music is back at MATCH_MUSIC_DB")


func _test_round_end_during_dance_stays_silent() -> void:
	Session.forced_powerup_kind = "maraca"
	await _start_single_round()
	Session.forced_powerup_kind = ""
	await _collect_maraca()
	_check(_party() != null and _party().is_dancing(), "dance is active before the mid-dance round end")
	_player().lives = 1
	_player().invuln_left = 0.0
	_player().try_hit(_player().global_position)
	await _wait_seconds(GameConfig.ROUND_END_HOLD + 0.12)
	_check(_current_scene_name() == "Result", "a round can end during the maraca dance")
	await _wait_seconds(GameConfig.MATCH_MUSIC_FADE + GameConfig.MARACA_DURATION)
	_check(not MatchMusic.is_playing(), "a round ending mid-dance does not bring match music back")
	_check(_current_scene_name() == "Result", "the result screen stays up after a mid-dance round end")


func _test_disconnect_pause_and_resume() -> void:
	await _start_single_round()
	await _wait_seconds(0.25)
	_check(MatchMusic.is_playing(), "match music plays before a disconnect pause")
	var before := MatchMusic.playback_position()
	Session.notify_joy_connection(PLAYER_DEV, false)
	await _wait_frames(3)
	_check(Session.disconnect_paused, "disconnect pauses the round")
	_check(get_tree().paused, "scene tree is paused on disconnect")
	_check(not MatchMusic.is_playing(), "match music pauses while a controller is disconnected")
	await _wait_seconds(0.3)
	_check(MatchMusic.playback_position() <= before + 0.08, "paused match music does not keep advancing")
	Session.notify_joy_connection(PLAYER_DEV, true)
	await _wait_frames(3)
	_check(not Session.disconnect_paused, "reconnect resumes the round")
	_check(MatchMusic.is_playing(), "match music resumes after the disconnected controller reconnects")
	_check(is_equal_approx(MatchMusic.current_volume_db(), GameConfig.MATCH_MUSIC_DB), "resumed match music stays at MATCH_MUSIC_DB")


func _test_only_one_player_active() -> void:
	await _start_single_round()
	_check(MatchMusic.player_node_count() == 1, "only one match music player node exists")
	_check(MatchMusic.playing_player_count() == 1, "only one match music player is active")
	MatchMusic.start_round()
	await _wait_frames(2)
	_check(MatchMusic.player_node_count() == 1, "starting match music again does not create a second player")
	_check(MatchMusic.playing_player_count() == 1, "starting match music again never leaves two copies playing")
	await _win_round_as_champion()
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _wait_frames(6)
	_check(MatchMusic.player_node_count() == 1, "replay still uses a single match music player")
	_check(MatchMusic.playing_player_count() == 1, "replay never starts a second match music copy")


func _test_full_five_round_match() -> void:
	await _start_five_round_match()
	for round_index in range(5):
		if round_index > 0:
			await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
			await _wait_frames(6)
		_check(_current_scene_name() == "Arena", "simulated match round %d starts in the arena" % (round_index + 1))
		_check(MatchMusic.is_playing(), "simulated match round %d plays match music" % (round_index + 1))
		_check(MatchMusic.playing_player_count() == 1, "simulated match round %d has one match music copy" % (round_index + 1))
		if round_index % 2 == 0:
			await _win_round_as_champion()
		else:
			await _lose_round_as_champion()
		_check(_current_scene_name() == "Result", "simulated match round %d shows the result screen" % (round_index + 1))
		await _wait_seconds(GameConfig.MATCH_MUSIC_FADE + 0.08)
		_check(not MatchMusic.is_playing(), "simulated match round %d keeps match music silent on the result screen" % (round_index + 1))
		await _await_between_rounds()
		_check(_current_scene_name() == "BetweenRounds", "simulated match round %d reaches between-rounds" % (round_index + 1))
		_check(not MatchMusic.is_playing(), "simulated match round %d keeps match music silent between rounds" % (round_index + 1))
	_check(Session.match_over, "the simulated five-round match finishes")
	await _goto_title()
	_check(not MatchMusic.is_playing(), "match music stays silent after the simulated match returns to title")
	Session.set_match_mode(Session.MODE_SINGLE)


func _start_single_round() -> void:
	Session.set_match_mode(Session.MODE_SINGLE)
	await _goto_title()
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_B)
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_START)
	await _wait_frames(6)
	_check(_current_scene_name() == "Arena", "1v1 helper reaches Arena")


func _start_five_round_match() -> void:
	await _goto_title()
	Session.set_match_mode(Session.MODE_FIVE)
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_B)
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_START)
	await _wait_frames(6)
	_check(_current_scene_name() == "Arena", "five-round helper reaches Arena")


func _win_round_as_champion() -> void:
	for i in range(GameConfig.OBJECTIVE_COUNT):
		_arena().on_objective_collected()
	await _wait_seconds(GameConfig.ROUND_END_HOLD + 0.12)


func _lose_round_as_champion() -> void:
	_player().lives = 1
	_player().invuln_left = 0.0
	_player().try_hit(_player().global_position)
	await _wait_seconds(GameConfig.ROUND_END_HOLD + 0.12)


func _await_between_rounds() -> void:
	var waited := 0.0
	while _current_scene_name() != "BetweenRounds" and waited < 6.0:
		await _wait_seconds(0.05)
		waited += 0.05


func _goto_title() -> void:
	get_tree().paused = false
	Session.round_active = false
	Session.reset_roles()
	Session._clear_disconnect_pause()
	Session.forced_champion_device = -1
	var game_root := get_tree().get_first_node_in_group("game_root")
	if game_root != null:
		game_root.show_title()
	await _wait_frames(4)
	await _release_all()


func _collect_maraca() -> void:
	var maracas := get_tree().get_nodes_in_group("maracas")
	if maracas.is_empty():
		_party().start_dance()
		return
	_player().global_position = (maracas[0] as Node2D).global_position
	await _wait_physics(8)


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


func _party() -> Node:
	var screen := Session.current_screen()
	if screen == null or not screen.has_node("MaracaParty"):
		var root := get_tree().get_first_node_in_group("game_root")
		if root != null and root.held_arena != null and is_instance_valid(root.held_arena) and root.held_arena.has_node("MaracaParty"):
			return root.held_arena.get_node("MaracaParty")
		return null
	return screen.get_node("MaracaParty")


func _check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS  ", label)
	else:
		_failed += 1
		print("FAIL  ", label)
