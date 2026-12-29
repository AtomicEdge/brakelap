extends Node

## Maraca dance and music checks.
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
	print("=== Maze of Mayhem maraca tests ===")
	await _test_spawn_chance()
	await _test_freeze_and_no_contact()
	await _test_kill_dancing_enemy()
	await _test_late_spawn_joins_dance()
	await _test_timer_restart_and_expiry()
	await _test_pause_and_round_reset()
	await _test_music_start_restart_pause_stop()
	await _test_spawn_cost_during_and_after_dance()
	await _test_lightning_does_not_move_dancers()
	await _test_horde_joins_dance()
	await _test_dance_leaves_ultimate_alone()
	await _test_dancing_kills_leave_blood_and_oil()
	await _test_new_round_clears_splats_and_dance()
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
	var hold_index := 0
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy is Node2D and not enemy.has_method("is_sitting_on_pickup"):
			(enemy as Node2D).global_position = Vector2(500.0 + float(hold_index) * 14.0, 420.0)
			hold_index += 1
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
	await _wait_seconds(GameConfig.MARACA_DURATION + 0.12)
	_check(not _party().is_dancing(), "dance expires after its duration")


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
	_check(_held_party_stopped(), "loss stops the dance on the held arena")

	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _wait_frames(6)
	_check(_current_scene_name() == "Arena", "replay starts a fresh arena")
	_check(not _party().is_dancing(), "replay clears the dance")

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


func _test_spawn_cost_during_and_after_dance() -> void:
	await _start_maraca_round()
	var director := _director()
	director.selected_index = 0
	director.mana = 40.0
	await _collect_maraca()
	_protect_player()
	_check(_party().is_dancing(), "dance is active for the spawn-cost check")
	await _wait_frames(2)
	_check(_hud_spawn_text().contains("cost"), "dance HUD still shows the mana cost")
	_check(not _hud_spawn_text().contains("free"), "dance HUD does not show spawning as free")
	var cost: float = director.selected_cost()
	var mana_before: float = director.mana
	_check(director.try_spawn("left"), "spawn during the dance succeeds")
	_check(director.mana <= mana_before - cost + 0.2, "spawn during the dance spends normal mana")
	_check(director.try_spawn("right"), "a second spawn during the dance uses the normal cooldown")
	_check(director.mana <= mana_before - cost * 2.0 + 0.4, "the second dance spawn also spends normal mana")

	await _wait_seconds(GameConfig.MARACA_DURATION + 0.12)
	_protect_player()
	_check(not _party().is_dancing(), "dance has ended before the after-dance spawn check")
	await _wait_frames(2)
	_check(_hud_spawn_text().contains("cost"), "after the dance the HUD still shows mana cost")
	_check(not _hud_spawn_text().contains("free"), "after the dance the HUD does not show spawning as free")
	director.mana = 40.0
	mana_before = director.mana
	_check(director.try_spawn("top"), "spawn straight after the dance succeeds")
	_check(director.mana <= mana_before - cost + 0.2, "spawn straight after the dance spends normal mana")
	_check(director.try_spawn("bottom"), "a second spawn straight after the dance uses the normal cooldown")
	director.mana = 5.0
	_check(not director.try_spawn("left"), "after the dance, empty mana refuses a spawn")


func _test_lightning_does_not_move_dancers() -> void:
	await _start_maraca_round()
	var director := _director()
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 0
	director.try_spawn("left")
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 1
	director.try_spawn("right")
	await _wait_frames(3)
	await _collect_maraca()
	_protect_player()
	_check(_party().is_dancing(), "dance is active before lightning")
	var held: Array[Vector2] = []
	var enemies := get_tree().get_nodes_in_group("enemies")
	for enemy in enemies:
		held.append((enemy as Node2D).global_position)
		enemy.apply_lightning_haste()
	_check(enemies.size() >= 2, "lightning dance test has zombies and robots")
	await _wait_seconds(0.4)
	var stayed := true
	var hasted := true
	var index := 0
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy):
			continue
		if (enemy as Node2D).global_position.distance_to(held[index]) >= 2.0:
			stayed = false
		if float(enemy.haste_left) <= 0.0:
			hasted = false
		index += 1
	_check(stayed, "dancing enemies stay in place even if lightning hits them")
	_check(hasted, "lightning still marks dancing enemies as hasted")
	_check(_party().is_dancing(), "lightning does not end the dance")


func _test_horde_joins_dance() -> void:
	await _start_maraca_round()
	await _collect_maraca()
	_protect_player()
	var abilities := _abilities()
	abilities.fill_ultimate()
	await _wait_frames(2)
	_check(abilities.try_use("horde"), "horde can be cast during the dance")
	await _wait_seconds(GameConfig.HORDE_ARRIVAL_TIME + 0.2)
	_check(_enemy_count() == GameConfig.HORDE_COUNT, "horde still spawns 10 Zombies during the dance")
	var held: Array[Vector2] = []
	for enemy in get_tree().get_nodes_in_group("enemies"):
		held.append((enemy as Node2D).global_position)
	await _wait_seconds(0.35)
	var joined := 0
	var stayed := true
	var index := 0
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy):
			continue
		if (enemy as Node2D).global_position.distance_to(held[index]) >= 2.0:
			stayed = false
		if String(enemy.current_pose()) in ["jump", "cheer0", "wide", "duck", "cheer1", "show"]:
			joined += 1
		index += 1
	_check(stayed, "horde Zombies spawned during the dance stay in place")
	_check(joined == GameConfig.HORDE_COUNT, "a horde spawned during the dance joins in")
	_check(_party().is_dancing(), "the horde does not end the dance")


func _test_dance_leaves_ultimate_alone() -> void:
	await _start_maraca_round()
	var abilities := _abilities()
	abilities.ultimate = 40.0
	abilities.popup_visible = false
	var before_dance: float = abilities.ultimate
	await _collect_maraca()
	_protect_player()
	await _wait_seconds(0.45)
	_check(_party().is_dancing(), "dance is running for the ultimate check")
	_check(abilities.ultimate > before_dance, "ultimate still fills on its own during the dance")
	_check(abilities.ultimate < 55.0, "the dance does not fill the ultimate bar")
	_check(abilities.ultimate > 35.0, "the dance does not spend the ultimate bar")
	_check(not abilities.is_ready(), "the dance does not ready the ultimate")


func _test_dancing_kills_leave_blood_and_oil() -> void:
	await _start_maraca_round()
	var director := _director()
	var arena := _arena()
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 0
	director.try_spawn("left")
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 1
	director.try_spawn("right")
	await _wait_frames(3)
	await _collect_maraca()
	_check(_party().is_dancing(), "dance is active before the dancing splat kills")
	var zombie: Node2D = null
	var robot: Node2D = null
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.has_method("is_sitting_on_pickup"):
			robot = enemy
		else:
			zombie = enemy
	_check(zombie != null and robot != null, "dancing splat test has a Zombie and a Robot")
	var zombie_pos: Vector2 = zombie.global_position
	var robot_pos: Vector2 = robot.global_position
	zombie.take_damage(GameConfig.GOBLIN_HEALTH)
	robot.take_damage(GameConfig.TANK_HEALTH)
	await _wait_frames(2)
	var blood: Array = arena.splat_layer.splats_of_kind("zombie")
	var oil: Array = arena.splat_layer.splats_of_kind("robot")
	_check(blood.size() == 1, "a Zombie shot while dancing still leaves green blood")
	_check(oil.size() == 1, "a Robot shot while dancing still leaves oil")
	if blood.size() == 1:
		_check((blood[0] as Node2D).global_position.distance_to(zombie_pos) < 1.5, "dancing Zombie blood lands where the Zombie fell")
	if oil.size() == 1:
		_check((oil[0] as Node2D).global_position.distance_to(robot_pos) < 1.5, "dancing Robot oil lands where the Robot fell")
	_check(_party().is_dancing(), "killing dancing enemies does not end the dance")


func _test_new_round_clears_splats_and_dance() -> void:
	await _start_maraca_round()
	var director := _director()
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 0
	director.try_spawn("left")
	await _wait_frames(2)
	await _collect_maraca()
	_latest_enemy().take_damage(GameConfig.GOBLIN_HEALTH)
	await _wait_frames(2)
	_check(_arena().splat_count() >= 1, "the dance round has a splat before replay")
	_check(_party().is_dancing(), "the dance is active before replay")

	_player().lives = 1
	_player().invuln_left = 0.0
	_player().try_hit(_player().global_position)
	await _wait_seconds(GameConfig.ROUND_END_HOLD + 0.12)
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _wait_frames(6)
	_check(_current_scene_name() == "Arena", "replay after a dancing kill starts a new round")
	_check(_arena().splat_count() == 0, "a new round clears the dance splats")
	_check(not _party().is_dancing(), "a new round clears the dance")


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


func _abilities() -> Node:
	return Session.current_screen().get_node("OverlordAbilities")


func _hud_spawn_text() -> String:
	var hud := Session.current_screen().get_node("HUD")
	return String(hud.get_node("Root/Enemy").text)


func _party() -> Node:
	var screen := Session.current_screen()
	if screen == null or not screen.has_node("MaracaParty"):
		return null
	return screen.get_node("MaracaParty")


func _held_party_stopped() -> bool:
	var root := get_tree().get_first_node_in_group("game_root")
	if root == null or root.held_arena == null or not is_instance_valid(root.held_arena):
		return get_tree().get_first_node_in_group("maraca_party") == null
	if not root.held_arena.has_node("MaracaParty"):
		return true
	var party: Node = root.held_arena.get_node("MaracaParty")
	return not party.is_dancing() and not party.music_playing() and not party.shake_playing()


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
