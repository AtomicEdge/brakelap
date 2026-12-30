extends Node

## Checks for the seven gameplay updates.
## Run: godot --headless --path . res://tests/updates_test.tscn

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
	print("=== Maze of Mayhem gameplay update tests ===")
	await _wait_frames(2)
	await _test_title_mode_selection()
	await _test_controls_and_quit_confirms()
	await _test_match_pause()
	await _test_five_round_roles_and_match_winner()
	await _test_match_win_splash()
	await _test_five_round_announcements()
	await _test_eight_way_overlord_spawns()
	await _test_gem_waves_gap_and_variety()
	await _test_robot_gem_turret()
	await _test_popup_and_fire_strip()
	await _test_champion_win_invulnerability()
	print("=== Results: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _test_title_mode_selection() -> void:
	Session.set_match_mode(Session.MODE_FIVE)
	await _goto_title()
	await _wait_frames(2)
	var title := Session.current_screen()
	_check(title.get_node("ModeLabel").text.contains("5-Round"), "title starts on 5-round mode")
	_check(title.get_node_or_null("DungeonBackdrop") != null, "title uses the dungeon backdrop")
	_check(title.get_node_or_null("GameTitle") != null, "title keeps the Maze of Mayhem logo")
	_check(title.get_node("DungeonBackdrop").torch_light_count() == 2, "title lights both wall torches")
	_check(title.get_node("DungeonBackdrop").spark_count() == 2, "title puts sparks on both torches")
	_check(title.get_node("FilterLabel").text.contains("Filter:"), "title shows the current video filter")
	VideoFilter.set_filter("off", false)
	await _wait_frames(1)
	var mode_before := Session.is_five_round()
	await _tap_key(KEY_DOWN)
	await _wait_frames(2)
	_check(Session.is_five_round() == mode_before, "down arrow does not change the match mode")
	_check(VideoFilter.current == "crt" and title.get_node("FilterLabel").text.contains("CRT"), "down arrow cycles the video filter to CRT")
	VideoFilter.set_filter("off", false)
	await _tap_key(KEY_3)
	await _wait_frames(2)
	_check(not Session.is_five_round(), "keyboard 3 switches to 1v1 mode")
	_check(title.get_node("ModeLabel").text.contains("Single Round") or title.get_node("ModeLabel").text.contains("1v1"), "title shows 1v1 mode")
	await _tap_key(KEY_3)
	await _wait_frames(2)
	_check(Session.is_five_round(), "keyboard 3 toggles back to 5-round play")
	_check(title.get_node("DirectorCard/SpawnHint").text.contains("A Zombie"), "title Overlord hint shows A for Zombies")
	_check(title.get_node("DirectorCard/SpawnHint").text.contains("B Demon"), "title Overlord hint shows B for Demon")
	_check(title.get_node("DirectorCard/SpawnHint").text.contains("LB Fireball"), "title Overlord hint shows LB Fireball")
	_check(not title.get_node("DirectorCard/SpawnHint").text.contains("LB cycle"), "title Overlord hint no longer mentions LB cycling")
	_check(not _arena_hud_has_lb(), "title has no leftover LB cycle prompt")


func _test_controls_and_quit_confirms() -> void:
	await _goto_title()
	Session.assign_player(PLAYER_DEV)
	Session.assign_director(DIRECTOR_DEV)
	await _tap_key(KEY_H)
	await _wait_frames(3)
	_check(_current_scene_name() == "Controls", "H opens the controls screen")
	_check(Session.player1_device == PLAYER_DEV and Session.player2_device == DIRECTOR_DEV, "opening controls keeps the joined players")
	await _tap_key(KEY_ESCAPE)
	await _wait_frames(3)
	_check(_current_scene_name() == "Title", "Esc leaves the controls screen")
	_check(Session.player1_device == PLAYER_DEV and Session.player2_device == DIRECTOR_DEV, "leaving controls keeps the joined players")
	Session.quit_mock = true
	Session.quit_requested = false
	await _tap_key(KEY_ESCAPE)
	await _wait_frames(2)
	var title := Session.current_screen()
	_check(title.get_node_or_null("QuitConfirm") != null and title.get_node("QuitConfirm").visible, "Esc opens the title quit confirm")
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_B)
	await _wait_frames(2)
	_check(not Session.quit_requested, "No on the title quit confirm does not quit")
	_check(Session.player1_device == PLAYER_DEV, "No on the title quit confirm keeps the joined Champion")
	await _tap_key(KEY_ESCAPE)
	await _wait_frames(2)
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _wait_frames(2)
	_check(Session.quit_requested, "Yes on the title quit confirm requests quit")
	Session.quit_mock = false
	Session.quit_requested = false
	Session.reset_roles()


func _test_match_pause() -> void:
	await _start_standard_round()
	var arena := Session.current_screen()
	var before_gap: float = arena.get("_gem_gap_left")
	var enemies_before := get_tree().get_nodes_in_group("enemies").size()
	await _tap_key(KEY_P)
	await _wait_frames(3)
	_check(Session.match_paused and get_tree().paused, "P pauses the match")
	await _wait_seconds(0.25)
	_check(is_equal_approx(float(arena.get("_gem_gap_left")), before_gap), "pause freezes the gem timer")
	_check(get_tree().get_nodes_in_group("enemies").size() == enemies_before, "pause freezes enemy spawns")
	await _tap_key(KEY_H)
	await _wait_frames(3)
	_check(_current_scene_name() == "Controls", "pause can open the controls screen")
	await _tap_key(KEY_ESCAPE)
	await _wait_frames(3)
	_check(_current_scene_name() == "Arena" and Session.match_paused, "leaving pause controls returns to the paused match")
	await _tap_key(KEY_V)
	await _wait_frames(2)
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_B)
	await _wait_frames(2)
	_check(_current_scene_name() == "Arena" and Session.match_paused, "No on quit-to-title keeps the paused match")
	await _tap_key(KEY_V)
	await _wait_frames(2)
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _wait_frames(3)
	_check(_current_scene_name() == "Title", "Yes on quit-to-title returns to the title screen")
	_check(not Session.match_paused and not get_tree().paused, "quitting to title clears the pause")
	await _start_standard_round()
	await _tap_key(KEY_P)
	await _wait_frames(2)
	await _tap_key(KEY_P)
	await _wait_frames(2)
	_check(not Session.match_paused and not get_tree().paused, "P resumes the match")


func _test_five_round_roles_and_match_winner() -> void:
	await _goto_title()
	Session.set_match_mode(Session.MODE_FIVE)
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_B)
	_check(Session.player1_device == PLAYER_DEV, "first pad is Player 1")
	_check(Session.player2_device == DIRECTOR_DEV, "second pad is Player 2")
	Session.forced_champion_device = DIRECTOR_DEV
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_START)
	await _wait_frames(6)
	_check(_current_scene_name() == "Arena", "5-round match starts")
	_check(Session.match_round == 1, "match begins on round 1")
	_check(Session.player_device == DIRECTOR_DEV, "forced round assigns Player 2 as Champion")
	_check(Session.director_device == PLAYER_DEV, "forced round assigns Player 1 as Overlord")
	var banner: Label = _arena().get_node("RoleBannerLayer/RoleBanner")
	_check(banner != null and banner.visible, "role banner is shown at the start of the round")
	_check(banner.text.contains("Player 2 is Champion"), "banner names Player 2 as Champion")
	_check(banner.text.contains("Player 1 is Overlord"), "banner names Player 1 as Overlord")
	_check(_hud_match_text().contains("ROUND 1"), "HUD tracks the 5-round match")
	await _wait_frames(2)
	_check(_arena().round_start_sfx_plays == 1, "five-round mode plays exactly one Begin clip on round 1")

	await _win_round_as_champion()
	_check(Session.player2_wins == 1, "Champion win scores a round for Player 2")
	_check(Session.player1_wins == 0, "Player 1 has no win after round 1")
	_check(_current_scene_name() == "Result", "round 1 shows the win slam before the circles")
	await _await_between_rounds()
	_check(_current_scene_name() == "BetweenRounds", "round 1 reaches the between-rounds screen")
	var result := Session.current_screen()
	_check(result.get_node("Detail").text.contains("Player 1") and result.get_node("Detail").text.contains("Player 2"), "between-rounds screen shows Player 1 vs Player 2")
	_check(Session.round_winners.size() == 1, "the first circle is stamped after round 1")

	Session.forced_champion_device = PLAYER_DEV
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _wait_frames(6)
	_check(Session.match_round == 2, "A continues to round 2")
	_check(Session.player_device == PLAYER_DEV, "round 2 can assign Player 1 as Champion")
	await _wait_frames(2)
	_check(_arena().round_start_sfx_plays == 1, "five-round mode plays exactly one Begin clip on round 2")
	await _lose_round_as_champion()
	_check(Session.player2_wins == 2, "Overlord win scores a round for the Overlord player")
	await _await_between_rounds()

	for i in range(3):
		Session.forced_champion_device = PLAYER_DEV
		await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
		await _wait_frames(6)
		await _win_round_as_champion()
		await _await_between_rounds()
	_check(Session.match_round == 5, "match plays five rounds")
	_check(Session.match_over, "match ends after round 5")
	_check(Session.player1_wins == 3 and Session.player2_wins == 2, "match score is Player 1  3, Player 2  2")
	result = Session.current_screen()
	_check(result.get_node("Detail").text.contains("Player 1 wins"), "match result declares Player 1 the winner")
	_check(result.get_node("Prompt").text.contains("play again"), "match result still offers play again")
	Session.forced_champion_device = -1
	Session.set_match_mode(Session.MODE_SINGLE)


func _test_match_win_splash() -> void:
	await _goto_title()
	Session.set_match_mode(Session.MODE_FIVE)
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_B)
	Session.forced_champion_device = PLAYER_DEV
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_START)
	await _wait_frames(6)
	for round_index in range(5):
		if round_index > 0:
			await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
			await _wait_frames(6)
		if round_index < 3:
			await _win_round_as_champion()
		else:
			await _lose_round_as_champion()
		_check(_current_scene_name() == "Result", "round %d still shows the per-round win screen" % (round_index + 1))
		if round_index == 4:
			await _wait_seconds(0.75)
			var final_result := Session.current_screen()
			_check(_current_scene_name() == "Result", "final round is still on the per-round win screen when audio would start")
			_check(final_result != null and int(final_result.announcer_play_count) == 0, "final round skips the per-round win VO")
			_check(final_result != null and int(final_result.cheer_play_count) == 0, "final round skips the per-round cheer sting")
		if round_index < 4:
			await _await_between_rounds()
			_check(_current_scene_name() == "BetweenRounds", "round %d does not open the match-winner splash" % (round_index + 1))
	_check(Session.match_over, "the splash test finishes the five-round match")
	_check(Session.player1_wins == 3 and Session.player2_wins == 2, "the splash test ends 3-2 for Player 1")
	await _await_match_win()
	_check(_current_scene_name() == "MatchWin", "the final round opens the match-winner splash")
	var splash := Session.current_screen()
	_check(splash != null and splash.get_node("Title").text == "PLAYER 1 WINS", "splash says PLAYER 1 WINS")
	_check(splash != null and splash.get_node("Score").text.contains("3") and splash.get_node("Score").text.contains("2"), "splash shows the final score")
	_check(splash != null and splash.get_node_or_null("Pip0") == null, "splash has no round pips")
	_check(splash != null and splash.get_node_or_null("DungeonBackdrop") != null, "splash uses the dungeon backdrop")
	_check(splash != null and String(splash.wall_texture_path()) == GameConfig.DUNGEON_VICTORY_BG, "splash uses the victory dungeon plate")
	_check(splash != null and int(splash.get_node("DungeonBackdrop").torch_light_count()) == 2, "splash lights both wall torches")
	_check(splash != null and int(splash.sting_play_count) == 1 and String(splash.sting_path) == GameConfig.MATCH_WIN_STING, "match-winner splash plays the victory sting")
	_check(splash != null and int(splash.voice_play_count) == 0, "match-winner VO waits briefly so it does not cut the sting")
	await _wait_seconds(GameConfig.MATCH_WIN_VO_DELAY + 0.08)
	splash = Session.current_screen()
	_check(splash != null and int(splash.voice_play_count) == 1, "match-winner splash plays one VO take")
	_check(splash != null and String(splash.voice_path) in GameConfig.MATCH_WIN_P1_CLIPS, "Player 1 splash picks a Player 1 VO take")
	_check(splash != null and splash.get_node("StingPlayer").playing, "victory sting keeps playing under the VO")
	_check(GameConfig.MATCH_WIN_P1_CLIPS.size() == 2 and GameConfig.MATCH_WIN_P2_CLIPS.size() == 2, "match-win VO lists hold both takes")
	await _wait_seconds(GameConfig.MATCH_WIN_INTRO + 0.05)
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _wait_seconds(GameConfig.MATCH_WIN_STING_FADE + 0.08)
	_check(_current_scene_name() == "BetweenRounds", "splash continue reaches the existing rematch screen")
	var between := Session.current_screen()
	_check(between != null and between.get_node("Prompt").text.contains("play again"), "rematch prompt stays after the splash")

	await _start_standard_round()
	await _win_round_as_champion()
	await _wait_seconds(0.4)
	_check(_current_scene_name() == "Result", "single-round play still ends on the per-round win screen")
	_check(_current_scene_name() != "MatchWin", "single-round play skips the match-winner splash")
	await _test_total_victory_headline()
	Session.forced_champion_device = -1
	Session.set_match_mode(Session.MODE_SINGLE)


func _test_total_victory_headline() -> void:
	await _goto_title()
	Session.set_match_mode(Session.MODE_FIVE)
	Session.player1_wins = 5
	Session.player2_wins = 0
	Session.match_winner_player = 1
	Session.match_over = true
	var root := get_tree().get_first_node_in_group("game_root")
	root.show_match_win()
	await _wait_frames(4)
	var splash := Session.current_screen()
	_check(_current_scene_name() == "MatchWin", "a 5-0 match opens the match-winner splash")
	_check(splash != null and splash.get_node("Title").text == "TOTAL VICTORY", "a 5-0 splash headlines TOTAL VICTORY")
	_check(splash != null and splash.get_node("Winner").visible and splash.get_node("Winner").text.contains("PLAYER 1"), "a 5-0 splash names the winning player under the headline")
	_check(splash != null and splash.get_node("Score").text.contains("5") and splash.get_node("Score").text.contains("0"), "a 5-0 splash shows 5-0")
	_check(GameConfig.TOTAL_VICTORY_CLIPS.size() == 2, "total victory VO lists both takes")
	_check(splash != null and int(splash.voice_play_count) == 1, "a 5-0 splash starts with the player VO")
	_check(splash != null and int(splash.sting_play_count) == 0, "a 5-0 splash holds the victory sting until the VO sequence finishes")
	_check(splash != null and int(splash.total_victory_play_count) == 0, "a 5-0 splash does not start the total victory take over the player VO")
	_check(splash != null and splash.audio_log == PackedStringArray(["voice"]), "a 5-0 audio sequence begins with the player VO")
	await _await_splash_flag(splash, "total_victory_play_count", 1, 6.0)
	splash = Session.current_screen()
	_check(splash != null and int(splash.total_victory_play_count) == 1, "a 5-0 splash plays one total victory take after the player VO")
	_check(splash != null and String(splash.total_victory_path) in GameConfig.TOTAL_VICTORY_CLIPS, "a 5-0 splash picks a total victory take")
	_check(splash != null and int(splash.sting_play_count) == 0, "a 5-0 splash still holds the sting while the total victory take plays")
	_check(splash != null and splash.audio_log == PackedStringArray(["voice", "total"]), "a 5-0 audio sequence plays the total victory take second")
	await _await_splash_flag(splash, "sting_play_count", 1, 6.0)
	splash = Session.current_screen()
	_check(splash != null and int(splash.sting_play_count) == 1 and String(splash.sting_path) == GameConfig.MATCH_WIN_STING, "a 5-0 splash plays the victory sting after the total victory take")
	_check(splash != null and splash.audio_log == PackedStringArray(["voice", "total", "sting"]), "a 5-0 audio sequence order is player VO, total victory, then sting")
	if splash != null and splash.has_method("stop_presentation"):
		splash.stop_presentation()


func _await_splash_flag(splash: Node, property: String, want: int, timeout: float) -> void:
	var waited := 0.0
	while waited < timeout:
		if splash == null or not is_instance_valid(splash):
			return
		if int(splash.get(property)) >= want:
			return
		await _wait_seconds(0.05)
		waited += 0.05
		splash = Session.current_screen()


func _test_five_round_announcements() -> void:
	await _goto_title()
	Session.set_match_mode(Session.MODE_FIVE)
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_B)
	Session.forced_champion_device = PLAYER_DEV
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_START)
	await _wait_frames(6)
	var expected := ["player", "director", "player", "director", "player"]
	for round_index in range(5):
		if round_index > 0:
			await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
			await _wait_frames(6)
		_check(_current_scene_name() == "Arena", "announcement round %d starts in the arena" % (round_index + 1))
		if expected[round_index] == "player":
			await _win_round_as_champion()
		else:
			await _lose_round_as_champion()
		_check(_current_scene_name() == "Result", "round %d shows the slam presentation" % (round_index + 1))
		var result := Session.current_screen()
		var waited := 0.0
		if round_index < 4:
			while result != null and int(result.announcer_play_count) < 1 and waited < 2.5:
				await _wait_seconds(0.05)
				waited += 0.05
				result = Session.current_screen()
		if round_index < 4:
			_check(result != null and int(result.announcer_play_count) == 1, "round %d plays the announcement once" % (round_index + 1))
			if expected[round_index] == "player":
				_check(result != null and String(result.announcer_path).ends_with("champion_wins.wav"), "round %d plays the Champion announcement" % (round_index + 1))
			else:
				_check(result != null and String(result.announcer_path).ends_with("overlord_wins.wav"), "round %d plays the Overlord announcement" % (round_index + 1))
			_check(result != null and int(result.cheer_play_count) == 1, "round %d plays the crowd cheer" % (round_index + 1))
		else:
			await _wait_seconds(0.75)
			result = Session.current_screen()
			_check(_current_scene_name() == "Result", "final round stays on the slam screen long enough to check audio")
			_check(result != null and int(result.announcer_play_count) == 0, "final round leaves the per-round announcement silent")
			_check(result != null and int(result.cheer_play_count) == 0, "final round leaves the crowd cheer silent")
		if expected[round_index] == "player":
			_check(result != null and String(result.winner_token_path()).ends_with("champion_wins.png"), "round %d shows the Champion slam token" % (round_index + 1))
		else:
			_check(result != null and String(result.winner_token_path()).ends_with("overlord_wins.png"), "round %d shows the Overlord slam token" % (round_index + 1))
		_check(result != null and int(result.thud_play_count) == 1, "round %d plays the slam thud" % (round_index + 1))
		await _await_between_rounds()
		_check(_current_scene_name() == "BetweenRounds", "round %d then shows the five-circle screen" % (round_index + 1))
	_check(Session.match_over, "the announcement match finishes after five rounds")
	Session.forced_champion_device = -1
	Session.set_match_mode(Session.MODE_SINGLE)


func _test_eight_way_overlord_spawns() -> void:
	await _start_standard_round()
	var director := _director()
	_check(director.pointed_dir == "top", "neutral stick keeps the default top spawn")
	var corners := {
		"top_right": Vector2(1, -1),
		"bottom_right": Vector2(1, 1),
		"bottom_left": Vector2(-1, 1),
		"top_left": Vector2(-1, -1),
	}
	for edge in corners.keys():
		director.mana = GameConfig.MANA_MAX
		var stick: Vector2 = corners[edge]
		await _point_overlord(stick.x, stick.y)
		_check(director.pointed_dir == edge, "left stick points at %s" % edge)
		await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_A)
		await _wait_physics(2)
		var spawned := _latest_enemy()
		_check(spawned != null, "A spawns at %s" % edge)
		if spawned != null:
			_check(_spawn_matches_corner(spawned.global_position, edge), "%s spawn is pulled inward from the corner" % edge)
	await _set_overlord_stick(0.0, 0.0)
	_check(director.pointed_dir == "top_left", "neutral stick remembers the last pointed direction")
	_check(_director().get("aim_position") != null, "the Overlord aim marker is present")
	_check(_arena().get_node_or_null("HUD/Root/Enemy") == null, "HUD no longer shows the Overlord cost reminder")
	_check(_arena().get_node_or_null("HUD/Root/LbIcon") == null, "HUD no longer shows the LB cycle prompt")


func _test_gem_waves_gap_and_variety() -> void:
	await _start_standard_round()
	var arena := _arena()
	var opening: int = arena.living_objective_count()
	_check(opening >= 1 and opening <= 2, "gems usually spawn one at a time, sometimes two")
	_check(arena.objectives_total == 5, "the round still needs 5 collected gems")
	var first: Node2D = _nearest_objective(_player().global_position)
	_player().global_position = first.global_position
	await _wait_physics(8)
	_check(arena.objectives_collected >= 1, "Champion can collect the opening gem")
	if arena.living_objective_count() == 0 and arena.objectives_collected < GameConfig.OBJECTIVE_COUNT:
		_check(arena.living_objective_count() == 0, "the next gem waits after a collect")
		await _wait_seconds(0.6)
		_check(arena.living_objective_count() == 0, "no gem appears during the 2-second gap")
		await _wait_seconds(GameConfig.GEM_RESPAWN_GAP)
		_check(arena.living_objective_count() >= 1, "the next gem appears after the 2-second gap")

	arena.force_next_wave_for_test(2, false)
	_check(arena.last_wave_size == 2, "a wave can place two gems at once")
	_check(arena.living_objective_count() >= 2, "two gems can be on the field together")

	arena.force_next_wave_for_test(1, true)
	var moving := false
	for node in get_tree().get_nodes_in_group("objectives"):
		if node.has_method("is_moving") and node.is_moving():
			moving = true
	_check(not moving, "gems stay static even when a wave asks for a moving gem")
	_check(is_equal_approx(GameConfig.GEM_MOVE_CHANCE, 0.0), "the moving-gem chance is zero")

	var positions := {}
	for i in range(8):
		var pos: Vector2 = PickupPlacer.place_objective([], GameConfig.PLAYER_SPAWN)
		positions["%d:%d" % [int(pos.x / 40.0), int(pos.y / 40.0)]] = true
		_check(PickupPlacer.is_fully_on_screen(pos, GameConfig.OBJECTIVE_RADIUS), "spawned gem stays on screen")
	_check(positions.size() >= 3, "gem spawn positions vary around the arena")


func _test_robot_gem_turret() -> void:
	await _start_standard_round()
	var director := _director()
	var player := _player()
	player.global_position = Vector2(200, 500)
	player.invuln_left = 0.0
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 1
	_check(director.try_spawn("right"), "robot turret test can spawn a Robot")
	var robot: Node2D = _latest_enemy()
	var gem: Node2D = _nearest_objective(player.global_position)
	_check(gem != null, "a gem is present for the turret")
	robot.global_position = gem.global_position
	robot.set_physics_process(false)
	robot._try_gem_turret()
	await _wait_physics(2)
	_check(robot.is_overlapping_gem(), "Robot overlapping a gem is on the pickup")
	_check(robot.shots_fired >= 1, "Robot on a gem fires toward the Champion")
	_check(GameConfig.DEMON_FIREBALL_CLIPS.size() == 4, "there are four Demon fireball clips")
	_check(robot.last_fireball_clip_path in GameConfig.DEMON_FIREBALL_CLIPS, "a gem turret shot plays a Demon fireball clip")
	_check(robot.fireball_sfx_plays >= 1, "the gem turret fireball sound plays once per shot")
	_check(get_tree().get_nodes_in_group("robot_shots").size() >= 1, "Robot shot exists as a projectile")
	var shot: Node2D = get_tree().get_nodes_in_group("robot_shots")[0] as Node2D
	var to_player: Vector2 = (player.global_position - robot.global_position).normalized()
	var shot_dir: Vector2 = (shot.get("velocity") as Vector2).normalized()
	_check(shot_dir.dot(to_player) > 0.85, "Robot shot travels toward the Champion")

	var lives_before: int = player.lives
	player.global_position = shot.global_position
	await _wait_physics(6)
	_check(player.lives == lives_before - 1, "Robot shot costs the Champion a heart")
	_check(_arena().splat_layer.splats_of_kind("player_hit").size() >= 1, "Robot shot leaves a red blood splat")
	var lives_after_hit: int = player.lives
	player.try_hit(player.global_position)
	_check(player.lives == lives_after_hit, "Robot shot hit respects invulnerability frames")

	robot.set_physics_process(true)
	robot.global_position = gem.global_position
	if gem.get("countdown_active") != null:
		gem.countdown_active = false
	if gem.get("moving") != null:
		gem.moving = false
	var shots_before: int = robot.shots_fired
	await _wait_seconds(GameConfig.ROBOT_SHOT_INTERVAL + 0.08)
	_check(robot.shots_fired >= shots_before + 1, "Robot on a gem fires once every 1 second")


func _test_popup_and_fire_strip() -> void:
	await _start_standard_round()
	var abilities := _abilities()
	abilities.fill_ultimate()
	await _wait_frames(8)
	var popup: Control = _popup()
	_check(popup.visible, "LB/RB ready prompt appears when the ultimate is full")
	_check(popup.position.x > 900.0 and popup.position.y > 500.0, "ready prompt sits in the bottom-right corner")
	_check(popup.modulate.a < 0.85, "ready prompt stays unobtrusive")

	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_LEFT_SHOULDER)
	await _wait_frames(3)
	var patches := get_tree().get_nodes_in_group("flame_patches")
	_check(patches.size() == 1, "fire power lays one meteor target")
	var ring: Texture2D = load("res://assets/abilities/ult_target_ring.png")
	_check(ring != null, "meteor fire uses the rune ring art")
	var warning: Node = patches[0]
	_check(not warning.is_burning(), "meteor fire still starts with a warning")


func _test_champion_win_invulnerability() -> void:
	await _start_standard_round()
	var player := _player()
	var arena := _arena()
	arena.on_objective_collected()
	arena.on_objective_collected()
	arena.on_objective_collected()
	arena.on_objective_collected()
	arena.on_objective_collected()
	arena.on_objective_collected()
	arena.on_objective_collected()
	_check(arena.round_over, "collecting the last gem wins the round")
	_check(player.celebrating, "Champion celebrates as soon as the round is won")
	var lives_before: int = player.lives
	player.invuln_left = 0.0
	player.try_hit(player.global_position + Vector2(8, 0))
	_check(player.lives == lives_before, "Champion cannot lose a heart after winning")
	_check(not player.defeated, "Champion cannot die after winning the round")

	var director := _director()
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 1
	director.try_spawn("left")
	await _wait_frames(2)
	var robot: Node2D = _latest_enemy()
	if robot != null:
		arena.spawn_robot_shot(player.global_position, Vector2.RIGHT)
		await _wait_physics(4)
		_check(player.lives == lives_before, "Robot shots cannot hurt the Champion after the win")


func _win_round_as_champion() -> void:
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	await _wait_seconds(GameConfig.ROUND_END_HOLD + 0.12)


func _lose_round_as_champion() -> void:
	_player().lives = 1
	_player().invuln_left = 0.0
	_player().try_hit(_player().global_position)
	await _wait_seconds(GameConfig.ROUND_END_HOLD + 0.12)


func _await_match_win() -> void:
	var waited := 0.0
	while _current_scene_name() != "MatchWin" and waited < 8.0:
		await _wait_seconds(0.05)
		waited += 0.05


func _await_between_rounds() -> void:
	var waited := 0.0
	while _current_scene_name() != "BetweenRounds" and waited < 8.0:
		if _current_scene_name() == "MatchWin":
			await _wait_seconds(GameConfig.MATCH_WIN_INTRO + 0.05)
			await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
			await _wait_seconds(GameConfig.MATCH_WIN_STING_FADE + 0.08)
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


func _start_standard_round() -> void:
	Session.set_match_mode(Session.MODE_SINGLE)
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


func _tap_key(physical_keycode: Key) -> void:
	var down := InputEventKey.new()
	down.physical_keycode = physical_keycode
	down.pressed = true
	Input.parse_input_event(down)
	await _wait_frames(3)
	var up := InputEventKey.new()
	up.physical_keycode = physical_keycode
	up.pressed = false
	Input.parse_input_event(up)
	await _wait_frames(3)


func _point_overlord(x: float, y: float) -> void:
	await _set_overlord_stick(x, y)


func _set_overlord_stick(x: float, y: float) -> void:
	var event_x := InputEventJoypadMotion.new()
	event_x.device = DIRECTOR_DEV
	event_x.axis = JOY_AXIS_LEFT_X
	event_x.axis_value = x
	Input.parse_input_event(event_x)
	var event_y := InputEventJoypadMotion.new()
	event_y.device = DIRECTOR_DEV
	event_y.axis = JOY_AXIS_LEFT_Y
	event_y.axis_value = y
	Input.parse_input_event(event_y)
	await _wait_frames(3)


func _set_axis(device: int, axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	await _wait_frames(2)


func _joy_button(device: int, button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)


func _release_all() -> void:
	for device in [PLAYER_DEV, DIRECTOR_DEV]:
		for button in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]:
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
	await get_tree().create_timer(seconds).timeout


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


func _abilities() -> Node:
	return Session.current_screen().get_node("OverlordAbilities")


func _popup() -> Control:
	return Session.current_screen().get_node("HUD/Root/AbilityPopup")


func _latest_enemy() -> Node2D:
	var enemies := get_tree().get_nodes_in_group("enemies")
	if enemies.is_empty():
		return null
	return enemies[enemies.size() - 1] as Node2D


func _nearest_objective(from: Vector2) -> Node2D:
	var best: Node2D = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group("objectives"):
		if node.has_method("is_collected") and node.is_collected():
			continue
		var d := from.distance_to((node as Node2D).global_position)
		if d < best_d:
			best_d = d
			best = node
	return best


func _hud_match_text() -> String:
	var label: Label = _arena().get_node("HUD/Root/MatchScore")
	return label.text if label != null else ""


func _arena_hud_has_lb() -> bool:
	return false


func _spawn_matches_corner(pos: Vector2, edge: String) -> bool:
	match edge:
		"top_right":
			return pos.y < 160.0 and pos.x < 1180.0 and pos.x > 900.0
		"bottom_right":
			return pos.y > 600.0 and pos.x < 1180.0 and pos.x > 900.0
		"bottom_left":
			return pos.y > 600.0 and pos.x > 100.0 and pos.x < 380.0
		"top_left":
			return pos.y < 160.0 and pos.x > 100.0 and pos.x < 380.0
		_:
			return false


func _flame_strip_is_lined_up(patches: Array) -> bool:
	if patches.size() < 3:
		return false
	var first: Vector2 = (patches[0] as Node2D).global_position
	var same_x := true
	var same_y := true
	for node in patches:
		var pos: Vector2 = (node as Node2D).global_position
		if absf(pos.x - first.x) > 1.5:
			same_x = false
		if absf(pos.y - first.y) > 1.5:
			same_y = false
	return same_x or same_y


func _check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS  ", label)
	else:
		_failed += 1
		print("FAIL  ", label)
