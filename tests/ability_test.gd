extends Node

## Overlord ultimate bar, D-pad pop-up, and the four abilities.
## Run: godot --headless --path . res://tests/ability_test.tscn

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
	print("=== Maze of Mayhem Overlord ability tests ===")
	await _wait_frames(2)
	await _test_ultimate_starts_empty_and_fills()
	await _test_popup_appears_and_hides()
	await _test_mana_independent_of_ultimate()
	await _test_controller_ownership()
	await _test_keyboard_fallback()
	await _test_freeze_effect_and_expiry()
	await _test_flame_warning_burn_and_expiry()
	await _test_lightning_haste_and_unavailable()
	await _test_horde_wave()
	await _test_unavailable_does_not_spend()
	await _test_pause_and_round_reset()
	await _test_arena_dpad_does_not_change_resolution()
	await _test_flame_and_frozen_hits_leave_splats()
	print("=== Results: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _test_ultimate_starts_empty_and_fills() -> void:
	await _start_standard_round()
	var abilities := _abilities()
	_check(abilities.ultimate < 1.0, "ultimate starts empty each round")
	_check(not abilities.popup_visible, "pop-up stays hidden while the ultimate is charging")
	_check(GameConfig.ULTIMATE_FILL_TIME >= 25.0 and GameConfig.ULTIMATE_FILL_TIME <= 30.0, "ultimate fill time stays around 25-30 seconds")
	var before: float = abilities.ultimate
	await _wait_seconds(1.0)
	var gained: float = abilities.ultimate - before
	_check(gained > 2.5 and gained < 4.2, "ultimate fills steadily toward full in about 28 seconds")
	_check(_director().mana > 0.0, "mana still exists while the ultimate charges")


func _test_popup_appears_and_hides() -> void:
	await _start_standard_round()
	var abilities := _abilities()
	abilities.fill_ultimate()
	await _wait_frames(3)
	_check(abilities.is_ready(), "filled ultimate is ready")
	_check(abilities.popup_visible, "D-pad pop-up appears when the ultimate is full")
	_check(_popup().visible, "HUD shows the D-pad pop-up")
	_check(_hud().ultimate_label.text.contains("READY"), "ultimate bar shows an obvious full state")

	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_DPAD_RIGHT)
	await _wait_frames(3)
	_check(abilities.ultimate < 1.0 and not abilities.is_ready(), "using an ability empties the ultimate bar")
	_check(not abilities.popup_visible, "pop-up hides after an ability is used")
	_check(not _popup().visible, "HUD hides the D-pad pop-up after use")


func _test_mana_independent_of_ultimate() -> void:
	await _start_standard_round()
	var abilities := _abilities()
	var director := _director()
	abilities.fill_ultimate()
	await _wait_frames(2)
	var mana_before: float = director.mana
	director.mana = GameConfig.MANA_MAX
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_A)
	await _wait_physics(2)
	_check(director.mana < GameConfig.MANA_MAX, "normal spawn still spends mana")
	_check(abilities.is_ready(), "spending mana does not empty the ultimate")
	_check(abilities.popup_visible, "normal spawning does not hide the pop-up")
	_check(_enemy_count() >= 1, "Overlord can keep spawning while the pop-up is showing")
	director.mana = mana_before
	var ult_before: float = abilities.ultimate
	await _wait_seconds(0.4)
	_check(is_equal_approx(abilities.ultimate, ult_before) or abilities.is_ready(), "mana recharge does not change a full ultimate")


func _test_controller_ownership() -> void:
	await _start_standard_round()
	var abilities := _abilities()
	abilities.fill_ultimate()
	await _wait_frames(2)
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_DPAD_LEFT)
	await _wait_frames(2)
	_check(abilities.is_ready(), "Champion D-pad does not spend the ultimate")
	_check(not _player().is_frozen(), "Champion D-pad does not freeze the Champion")
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_DPAD_LEFT)
	await _wait_frames(2)
	_check(_player().is_frozen(), "Overlord D-pad left freezes the Champion")
	_check(abilities.ultimate < 1.0 and not abilities.is_ready(), "Overlord freeze spends the ultimate")


func _test_keyboard_fallback() -> void:
	await _goto_title()
	await _tap_key(KEY_1)
	await _tap_key(KEY_2)
	await _tap_key(KEY_ENTER)
	await _wait_frames(6)
	_check(_current_scene_name() == "Arena", "keyboard roles can start a round")
	var abilities := _abilities()
	abilities.fill_ultimate()
	await _wait_frames(2)
	await _tap_key(KEY_F)
	await _wait_frames(2)
	_check(_player().is_frozen(), "keyboard F triggers Overlord freeze")
	_check(abilities.ultimate < 1.0 and not abilities.is_ready(), "keyboard ability spends the ultimate")


func _test_freeze_effect_and_expiry() -> void:
	await _start_standard_round()
	var abilities := _abilities()
	var player := _player()
	abilities.fill_ultimate()
	await _wait_frames(2)
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_DPAD_LEFT)
	await _wait_frames(2)
	_check(player.is_frozen(), "freeze starts")
	var start := player.global_position
	await _set_axis(PLAYER_DEV, JOY_AXIS_LEFT_X, 1.0)
	await _set_axis(PLAYER_DEV, JOY_AXIS_RIGHT_X, 1.0)
	await _wait_physics(12)
	_check(player.global_position.distance_to(start) < 6.0, "frozen Champion cannot move")
	_check(_bullet_count() == 0, "frozen Champion cannot shoot")
	await _set_axis(PLAYER_DEV, JOY_AXIS_LEFT_X, 0.0)
	await _set_axis(PLAYER_DEV, JOY_AXIS_RIGHT_X, 0.0)
	var lives_before: int = player.lives
	player.invuln_left = 0.0
	player.try_hit(player.global_position + Vector2(12, 0))
	_check(player.lives == lives_before - 1, "frozen Champion can still be hurt")

	await _wait_seconds(GameConfig.FREEZE_DURATION + 0.12)
	_check(not player.is_frozen(), "freeze expires")
	_check(player.freeze_immune_left > 0.0, "freeze immunity starts after thaw")
	abilities.fill_ultimate()
	await _wait_frames(3)
	_check(abilities.popup_visible, "pop-up returns when the ultimate is full again")
	_check(not abilities.freeze_available(), "LEFT is unavailable during freeze immunity")
	_check(_hud().ability_popup.get_node("FreezeLabel").text == "Wait", "pop-up shows LEFT as unavailable")
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_DPAD_LEFT)
	await _wait_frames(2)
	_check(abilities.is_ready(), "unavailable freeze does not spend the ultimate")
	_check(not player.is_frozen(), "Champion is not frozen again during immunity")

	await _wait_seconds(GameConfig.FREEZE_IMMUNITY + 0.1)
	_check(abilities.freeze_available(), "freeze becomes available after immunity")


func _test_flame_warning_burn_and_expiry() -> void:
	await _start_standard_round()
	var abilities := _abilities()
	var player := _player()
	player.global_position = Vector2(200, 500)
	abilities.fill_ultimate()
	await _wait_frames(2)
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_DPAD_RIGHT)
	await _wait_frames(3)
	var patches := get_tree().get_nodes_in_group("flame_patches")
	_check(patches.size() == GameConfig.FLAME_STRIP_COUNT, "flames drop a strip of existing blobs")
	var patch: Node2D = patches[0]
	_check(abilities.flame_position_is_fair(patch.global_position), "flame stays fully inside the arena")
	_check(_flame_strip_is_lined_up(patches), "flame blobs sit in a line")
	_check(not patch.is_burning(), "flame starts with a warning marker")
	_check(is_equal_approx(GameConfig.flame_radius() * 2.0, GameConfig.CHAMPION_DRAWN_SIZE * GameConfig.FLAME_SIZE_MULT), "flame is about 4.5 Champion widths across")

	player.global_position = patch.global_position
	player.invuln_left = 0.0
	var lives_before: int = player.lives
	await _wait_seconds(0.35)
	_check(player.lives == lives_before, "warning marker does not hurt the Champion")

	await _wait_seconds(GameConfig.FLAME_WARNING_TIME)
	_check(is_instance_valid(patch) and patch.is_burning(), "warning becomes a burning area")
	_check(player.lives == lives_before - 1, "touching flames costs a heart")
	player.try_hit(patch.global_position)
	_check(player.lives == lives_before - 1, "flame hits use the normal invulnerability")

	var director := _director()
	director.mana = GameConfig.MANA_MAX
	director.try_spawn("left")
	await _wait_frames(2)
	var zombie := _latest_enemy()
	if zombie != null:
		zombie.global_position = patch.global_position
		var hp: int = zombie.health
		await _wait_seconds(0.25)
		_check(is_instance_valid(zombie) and zombie.health == hp, "flames do not hurt enemies")

	await _wait_seconds(GameConfig.FLAME_BURN_TIME + 0.15)
	_check(get_tree().get_nodes_in_group("flame_patches").is_empty(), "burning area expires")


func _test_lightning_haste_and_unavailable() -> void:
	await _start_standard_round()
	var abilities := _abilities()
	abilities.fill_ultimate()
	await _wait_frames(3)
	_check(not abilities.lightning_available(), "UP is unavailable with no enemies on screen")
	_check(_hud().ability_popup.get_node("LightningLabel").text == "No foes", "pop-up shows UP as unavailable")
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_DPAD_UP)
	await _wait_frames(2)
	_check(abilities.is_ready(), "lightning with no enemies does not spend the ultimate")

	var director := _director()
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 0
	director.try_spawn("left")
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 1
	director.try_spawn("right")
	await _wait_frames(3)
	_check(abilities.lightning_available(), "UP becomes available when enemies are on screen")
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_DPAD_UP)
	await _wait_frames(2)
	_check(abilities.ultimate < 1.0 and not abilities.is_ready(), "lightning spends the ultimate when enemies are present")

	var zombie: Node = null
	var robot: Node = null
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.has_method("is_sitting_on_pickup"):
			robot = enemy
		else:
			zombie = enemy
	_check(zombie != null and zombie.haste_left > 4.5, "lightning hastes the Zombie")
	_check(robot != null and robot.haste_left > 4.5, "lightning hastes the Robot")
	_check(is_equal_approx(zombie.current_move_speed(), GameConfig.GOBLIN_SPEED * 1.5), "hasted Zombie moves at 1.5 times speed")
	zombie.apply_lightning_haste()
	_check(is_equal_approx(zombie.current_move_speed(), GameConfig.GOBLIN_SPEED * 1.5), "repeat lightning does not multiply speed")
	_check(zombie.haste_left > 4.8, "repeat lightning restarts the timer")

	await _wait_seconds(GameConfig.LIGHTNING_DURATION + 0.12)
	if is_instance_valid(zombie):
		_check(zombie.haste_left <= 0.05, "lightning haste expires")
		_check(is_equal_approx(zombie.current_move_speed(), GameConfig.GOBLIN_SPEED), "Zombie returns to normal speed")


func _test_horde_wave() -> void:
	await _start_standard_round()
	var abilities := _abilities()
	var director := _director()
	var mana_before: float = director.mana
	abilities.fill_ultimate()
	await _wait_frames(2)
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_DPAD_DOWN)
	await _wait_frames(2)
	_check(_enemy_count() >= 1, "horde starts arriving immediately")
	_check(_enemy_count() < GameConfig.HORDE_COUNT, "horde zombies do not all stack on the first frame")
	_check(abilities.ultimate < 1.0 and not abilities.is_ready(), "horde spends only the ultimate bar")
	await _wait_seconds(GameConfig.HORDE_ARRIVAL_TIME + 0.2)
	_check(_enemy_count() == GameConfig.HORDE_COUNT, "horde spawns exactly 10 Zombies")
	_check(director.mana + 0.2 >= mana_before, "horde costs no mana")
	_check(abilities.last_horde_edge in ["top", "right", "bottom", "left"], "horde records the chosen side")
	_check(abilities.horde_spawn_positions.size() == GameConfig.HORDE_COUNT, "horde records 10 spawn points")
	var same_side := true
	for pos in abilities.horde_spawn_positions:
		if not _spawn_matches_edge(pos, abilities.last_horde_edge):
			same_side = false
	_check(same_side, "all horde Zombies arrive from the same side")
	var small_horde := true
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.has_method("is_sitting_on_pickup"):
			continue
		if not is_equal_approx(float(enemy.draw_scale), GameConfig.ZOMBIE_DRAW_SCALE) or not is_equal_approx(float(enemy.body_radius), GameConfig.GOBLIN_RADIUS):
			small_horde = false
		var horde_shape := enemy.get_node("CollisionShape2D").shape as CircleShape2D
		if horde_shape == null or not is_equal_approx(horde_shape.radius, GameConfig.GOBLIN_RADIUS):
			small_horde = false
	_check(small_horde, "horde Zombies use the same small sprite and collision as A-button Zombies")


func _test_unavailable_does_not_spend() -> void:
	await _start_standard_round()
	var abilities := _abilities()
	abilities.fill_ultimate()
	await _wait_frames(2)
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_DPAD_UP)
	await _wait_frames(2)
	_check(abilities.popup_visible and abilities.is_ready(), "unavailable UP leaves the pop-up and the full bar")


func _test_pause_and_round_reset() -> void:
	await _start_standard_round()
	var abilities := _abilities()
	await _wait_seconds(0.5)
	var charged: float = abilities.ultimate
	_check(charged > 1.0, "ultimate charged a little before pause")
	Session.notify_joy_connection(PLAYER_DEV, false)
	await _wait_frames(3)
	var paused_value: float = abilities.ultimate
	await _wait_seconds(0.6)
	_check(is_equal_approx(abilities.ultimate, paused_value), "ultimate pauses with the game")
	Session.notify_joy_connection(PLAYER_DEV, true)
	await _wait_frames(3)
	await _wait_seconds(0.35)
	_check(abilities.ultimate > paused_value, "ultimate resumes after reconnect")

	abilities.fill_ultimate()
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_DPAD_RIGHT)
	await _wait_frames(2)
	_check(get_tree().get_nodes_in_group("flame_patches").size() == GameConfig.FLAME_STRIP_COUNT, "flame strip is active before the round ends")
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	await _wait_seconds(GameConfig.ROUND_END_HOLD + 0.12)
	_check(_current_scene_name() == "Result", "win clears the round")
	_check(get_tree().get_nodes_in_group("flame_patches").is_empty(), "win clears flame effects")

	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _wait_frames(6)
	_check(_current_scene_name() == "Arena", "replay starts a fresh arena")
	_check(_abilities().ultimate < 1.0, "replay resets the ultimate to empty")
	_check(not _abilities().popup_visible, "replay hides the pop-up")
	_check(get_tree().get_nodes_in_group("flame_patches").is_empty(), "replay has no leftover flames")

	_player().lives = 1
	_player().invuln_left = 0.0
	_player().try_hit(_player().global_position)
	await _wait_seconds(GameConfig.ROUND_END_HOLD + 0.12)
	_check(_current_scene_name() == "Result", "loss reaches the result screen")
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_B)
	await _wait_frames(6)
	_check(_current_scene_name() == "Title", "return to title leaves the arena")

	await _start_standard_round()
	_check(_abilities().ultimate < 1.0, "a new round after title starts with an empty ultimate")


func _test_flame_and_frozen_hits_leave_splats() -> void:
	await _start_standard_round()
	var abilities := _abilities()
	var player := _player()
	var arena := _arena()
	player.global_position = Vector2(280, 480)
	abilities.fill_ultimate()
	await _wait_frames(2)
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_DPAD_RIGHT)
	await _wait_frames(3)
	var patches := get_tree().get_nodes_in_group("flame_patches")
	_check(patches.size() == GameConfig.FLAME_STRIP_COUNT, "flame splat check starts with a strip of blobs")
	var patch: Node2D = patches[0]
	player.global_position = patch.global_position
	player.invuln_left = 0.0
	await _wait_seconds(GameConfig.FLAME_WARNING_TIME + 0.12)
	_check(player.lives == GameConfig.PLAYER_LIVES - 1, "flames cost a heart before the splat check")
	_check(arena.splat_layer.splats_of_kind("player_hit").size() == 1, "a heart lost to flames leaves a red hit splat")
	_check(arena.splat_layer.splats_of_kind("player_death").is_empty(), "a flame hit that leaves a heart does not make a death pool")

	await _start_standard_round()
	player = _player()
	arena = _arena()
	abilities = _abilities()
	abilities.fill_ultimate()
	await _wait_frames(2)
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_DPAD_LEFT)
	await _wait_frames(2)
	_check(player.is_frozen(), "Champion is frozen before the enemy hit")
	var director := _director()
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 0
	director.try_spawn("left")
	await _wait_frames(3)
	var zombie := _latest_enemy()
	_check(zombie != null, "a Zombie is present for the frozen hit")
	if zombie != null:
		player.invuln_left = 0.0
		zombie.global_position = player.global_position
		await _wait_physics(4)
		_check(player.lives == GameConfig.PLAYER_LIVES - 1, "an enemy can hurt the frozen Champion")
		_check(arena.splat_layer.splats_of_kind("player_hit").size() == 1, "a heart lost to an enemy while frozen leaves a red hit splat")

	await _start_standard_round()
	player = _player()
	arena = _arena()
	abilities = _abilities()
	player.lives = 1
	player.global_position = Vector2(300, 500)
	abilities.fill_ultimate()
	await _wait_frames(2)
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_DPAD_RIGHT)
	await _wait_frames(3)
	patches = get_tree().get_nodes_in_group("flame_patches")
	_check(patches.size() == GameConfig.FLAME_STRIP_COUNT, "flame death check starts with a strip of blobs")
	if patches.size() >= 1:
		patch = patches[0]
		player.global_position = patch.global_position
		player.invuln_left = 0.0
		await _wait_seconds(GameConfig.FLAME_WARNING_TIME + 0.12)
		_check(player.lives <= 0, "flames can take the last heart")
		var death_splats: Array = arena.splat_layer.splats_of_kind("player_death")
		_check(death_splats.size() == 1, "a death from flames leaves the big death pool")
		_check(arena.splat_layer.splats_of_kind("player_hit").is_empty(), "a flame death uses the death pool rather than a hit splat")
		if death_splats.size() == 1:
			_check(float(death_splats[0].get_meta("splat_radius")) * 2.0 >= 196.0 * 2.7, "the flame death pool is the wide spreading pool")
		await _wait_seconds(GameConfig.SPLAT_DEATH_SPREAD_TIME + 0.06)
		_check(arena.splat_layer.death_spread_finished(), "the flame death pool finishes spreading")


func _test_arena_dpad_does_not_change_resolution() -> void:
	ResolutionSettings.set_resolution(Vector2i(1280, 720), false)
	await _start_standard_round()
	var before := ResolutionSettings.current_size
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_DPAD_LEFT)
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_DPAD_RIGHT)
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_DPAD_LEFT)
	await _wait_frames(2)
	_check(ResolutionSettings.current_size == before, "arena D-pad does not change output resolution")
	_check(_current_scene_name() == "Arena", "arena stays active after D-pad presses")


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


func _tap_key(keycode: Key) -> void:
	_key(keycode, true)
	await _wait_frames(3)
	_key(keycode, false)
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


func _key(keycode: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _release_all() -> void:
	for device in [PLAYER_DEV, DIRECTOR_DEV]:
		for button in [
			JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START,
			JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER,
			JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN,
		]:
			_joy_button(device, button, false)
		for axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]:
			var event := InputEventJoypadMotion.new()
			event.device = device
			event.axis = axis
			event.axis_value = 0.0
			Input.parse_input_event(event)
	for key in [KEY_1, KEY_2, KEY_ENTER, KEY_F, KEY_T, KEY_G, KEY_H]:
		_key(key, false)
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


func _hud() -> Node:
	return Session.current_screen().get_node("HUD")


func _popup() -> Control:
	return Session.current_screen().get_node("HUD/Root/AbilityPopup")


func _enemy_count() -> int:
	return get_tree().get_nodes_in_group("enemies").size()


func _bullet_count() -> int:
	var screen := Session.current_screen()
	if screen == null or not screen.has_node("Bullets"):
		return 0
	return screen.get_node("Bullets").get_child_count()


func _spawn_matches_edge(pos: Vector2, edge: String) -> bool:
	match edge:
		"left":
			return pos.x < 80.0
		"right":
			return pos.x > 1200.0
		"top":
			return pos.y < 160.0
		"bottom":
			return pos.y > 640.0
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
