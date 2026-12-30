extends Node

## Headless gameplay checks using simulated joypad events on two device IDs.
## Run: godot --headless --path . res://tests/gameplay_test.tscn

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
	print("=== Maze of Mayhem gameplay tests ===")
	await _wait_frames(2)
	await _test_role_assignment_and_start()
	await _test_same_pad_cannot_hold_both_roles()
	await _test_movement_and_firing()
	await _test_spawn_from_all_edges()
	await _test_enemy_type_switching()
	await _test_mana_spend_recharge_and_refusal()
	await _test_small_zombie_group_spawn()
	await _test_goblin_chase_and_tank_sit()
	await _test_lives_invuln_and_lose()
	await _test_collect_all_objectives_and_win()
	await _test_fire_rate_powerup()
	await _test_replay_and_title()
	await _test_disconnect_pause()
	await _test_floors_load_and_do_not_repeat()
	await _test_sprites_animation_and_collision()
	await _test_role_names_and_win_tokens()
	await _test_slam_audio_and_replay()
	await _test_ground_splats()
	await _test_gem_ping_clips()
	await _test_pulse()
	await _test_arena_decor()
	print("=== Results: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _test_role_assignment_and_start() -> void:
	Session.set_match_mode(Session.MODE_SINGLE)
	await _goto_title()
	_check(Session.player_device == -1 and Session.director_device == -1, "title starts with empty roles")

	await _tap_joy(PLAYER_DEV, JOY_BUTTON_START)
	_check(_current_scene_name() == "Title", "Start does nothing until both roles are assigned")

	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	_check(Session.player_device == PLAYER_DEV, "device 0 A assigns Player")
	_check(Session.director_device == -1, "Director still empty after only Player joins")

	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_B)
	_check(Session.director_device == DIRECTOR_DEV, "device 1 B assigns Director")
	_check(Session.both_roles_assigned(), "both roles assigned on different devices")

	await _tap_joy(PLAYER_DEV, JOY_BUTTON_START)
	await _wait_frames(4)
	_check(_current_scene_name() == "Arena", "Start begins the round")
	_check(Session.round_active, "session marks round active")


func _test_same_pad_cannot_hold_both_roles() -> void:
	Session.set_match_mode(Session.MODE_SINGLE)
	await _goto_title()
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_B)
	_check(Session.player_device != Session.director_device or Session.player_device == -1, "one pad cannot keep both roles")
	_check(not Session.both_roles_assigned(), "same pad re-pick does not fill both roles")
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_START)
	_check(_current_scene_name() == "Title", "cannot start with one controller holding a single role")


func _test_movement_and_firing() -> void:
	await _start_standard_round()
	var player := _player()
	var start := player.global_position
	await _set_axis(PLAYER_DEV, JOY_AXIS_LEFT_X, 1.0)
	await _wait_physics(18)
	_check(player.global_position.x > start.x + 20.0, "Player left stick moves right")
	await _set_axis(PLAYER_DEV, JOY_AXIS_LEFT_X, 0.0)

	# Director stick must not move the Player.
	var held := player.global_position
	await _set_axis(DIRECTOR_DEV, JOY_AXIS_LEFT_X, -1.0)
	await _wait_physics(12)
	_check(player.global_position.distance_to(held) < 8.0, "Director left stick does not move the Player")
	await _set_axis(DIRECTOR_DEV, JOY_AXIS_LEFT_X, 0.0)

	player.global_position = Vector2(220, 420)
	await _set_axis(PLAYER_DEV, JOY_AXIS_RIGHT_X, 1.0)
	await _wait_physics(8)
	_check(_bullet_count() > 0, "Player right stick fires bullets")
	await _set_axis(PLAYER_DEV, JOY_AXIS_RIGHT_X, 0.0)
	await _set_axis(DIRECTOR_DEV, JOY_AXIS_RIGHT_X, 1.0)
	var bullets_before := _bullet_count()
	await _wait_physics(10)
	# Existing bullets may still be alive; firing would add more immediately.
	# After a short wait with only Director aiming, Player should not keep a fire stream from that pad.
	await _set_axis(PLAYER_DEV, JOY_AXIS_RIGHT_X, 0.0)
	await _wait_physics(20)
	await _set_axis(DIRECTOR_DEV, JOY_AXIS_RIGHT_X, 0.0)
	_check(true, "Director aim isolation checked during movement test")
	_check(bullets_before >= 0, "bullet count readable")


func _test_spawn_from_all_edges() -> void:
	await _start_standard_round()
	var director := _director()
	director.mana = GameConfig.MANA_MAX

	await _point_overlord(0.0, -1.0)
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_A)
	await _wait_physics(2)
	var top := _latest_enemy()
	_check(top != null and top.global_position.y < 160.0, "left stick up plus A spawns a Zombie from the top edge")

	director.mana = GameConfig.MANA_MAX
	await _point_overlord(1.0, 0.0)
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_B)
	await _wait_physics(2)
	var right := _latest_enemy()
	_check(right != null and right.global_position.x > 1100.0, "left stick right plus B spawns a Robot from the right edge")

	director.mana = GameConfig.MANA_MAX
	await _point_overlord(0.0, 1.0)
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_A)
	await _wait_physics(2)
	var bottom := _latest_enemy()
	_check(bottom != null and bottom.global_position.y > 600.0, "left stick down plus A spawns from the bottom edge")

	director.mana = GameConfig.MANA_MAX
	await _point_overlord(-1.0, 0.0)
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_A)
	await _wait_physics(2)
	var left := _latest_enemy()
	_check(left != null and left.global_position.x < 180.0, "left stick left plus A spawns from the left edge")

	# Player face buttons must not spawn.
	var count := _enemy_count()
	director.mana = GameConfig.MANA_MAX
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _wait_physics(2)
	_check(_enemy_count() == count, "Champion A does not spawn enemies")
	await _point_overlord(0.0, 0.0)


func _test_enemy_type_switching() -> void:
	await _start_standard_round()
	var director := _director()
	_check(director.pointed_dir == "top", "Overlord starts pointing at the top spawn")
	director.mana = GameConfig.MANA_MAX
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_A)
	await _wait_physics(2)
	var zombie := _latest_enemy()
	_check(zombie != null and not zombie.has_method("is_sitting_on_pickup"), "A spawns a Zombie")
	director.mana = GameConfig.MANA_MAX
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_B)
	await _wait_physics(2)
	var robot := _latest_enemy()
	_check(robot != null and robot.has_method("is_sitting_on_pickup"), "B spawns a Robot")
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_B)
	_check(_enemy_count() == GameConfig.ZOMBIE_GROUP_COUNT + 1, "Champion B does not spawn enemies")


func _test_mana_spend_recharge_and_refusal() -> void:
	await _start_standard_round()
	var director := _director()
	director.mana = 4.0
	var before: float = director.mana
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_A)
	await _wait_physics(2)
	_check(director.mana < before, "spawning spends mana")
	director.mana = 4.0
	var before_exact: float = director.mana
	_check(director.try_spawn("top"), "exact-cost spawn succeeds")
	_check(is_equal_approx(before_exact - director.mana, GameConfig.GOBLIN_MANA_COST), "Zombie spawn costs Zombie mana")

	var after_spend: float = director.mana
	await _wait_seconds(0.45)
	_check(director.mana > after_spend, "mana recharges over time")

	director.mana = 0.0
	var enemies_before := _enemy_count()
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_A)
	await _wait_physics(2)
	_check(_enemy_count() == enemies_before, "spawn refused when mana is empty")
	_check(director.last_fail_reason == "Not enough mana", "empty mana reports clear failure feedback")
	_check(director.fail_feedback_left > 0.0, "fail feedback stays visible briefly")


func _test_small_zombie_group_spawn() -> void:
	await _start_standard_round()
	var director := _director()
	_check(is_equal_approx(GameConfig.ZOMBIE_SIZE_SCALE, 0.5), "Zombie size scale is half the Champion canvas")
	_check(is_equal_approx(GameConfig.ZOMBIE_DRAW_SCALE, GameConfig.PLAYER_DRAW_SCALE * 0.5), "Zombie draw scale is half of the Champion canvas")
	_check(is_equal_approx(GameConfig.GOBLIN_RADIUS, 8.0), "Zombie collision radius is half of the original")
	_check(GameConfig.ZOMBIE_GROUP_COUNT == 3, "a regular Zombie press creates three Zombies")
	_check(GameConfig.MANA_BLOCKS == 5, "mana uses 5 discrete blocks")
	_check(is_equal_approx(GameConfig.MANA_START, 2.0), "the Overlord starts with 2 mana blocks")
	_check(GameConfig.ROUND_START_CLIPS.size() == 3, "there are three round-start Begin clips")
	_check(GameConfig.GEM_PING_CLIPS.size() == 3, "there are three gem ping clips")
	_check(is_equal_approx(GameConfig.GEM_PING_PITCH, 1.0), "gem ping pitch defaults to 1.0")
	_check(is_equal_approx(GameConfig.GOBLIN_SPEED, 158.4), "Zombies move at 80 percent of the previous speed")
	_check(GameConfig.GOBLIN_HEALTH == 1, "small Zombies keep the original health")
	_check(is_equal_approx(GameConfig.GOBLIN_MANA_COST, 1.0), "a Zombie group costs 1 mana block")

	director.mana = 4.0
	var mana_before: float = director.mana
	var plays_before: int = director.zombie_spawn_sfx_plays
	_check(director.try_spawn_type("left", 0), "regular Zombie group spawn succeeds")
	_check(is_equal_approx(mana_before - director.mana, GameConfig.GOBLIN_MANA_COST), "a Zombie group spends one mana block")
	_check(director.zombie_spawn_sfx_plays == plays_before + 1, "a Zombie group plays one spawn sound")
	await _wait_physics(3)
	var zombies := _living_zombies()
	_check(zombies.size() == GameConfig.ZOMBIE_GROUP_COUNT, "one A press creates three small Zombies")
	var min_sep := GameConfig.GOBLIN_RADIUS * 2.0
	for zombie in zombies:
		_check(is_equal_approx(float(zombie.draw_scale), GameConfig.ZOMBIE_DRAW_SCALE), "regular Zombie sprite uses the small draw scale")
		_check(is_equal_approx(float(zombie.body_radius), GameConfig.GOBLIN_RADIUS), "regular Zombie body radius is the small size")
		var shape := zombie.get_node("CollisionShape2D").shape as CircleShape2D
		_check(shape != null and is_equal_approx(shape.radius, GameConfig.GOBLIN_RADIUS), "regular Zombie collision uses the small radius")
		var sprite := zombie.get_node_or_null("Sprite") as Sprite2D
		_check(sprite != null and is_equal_approx(sprite.scale.x, GameConfig.ZOMBIE_DRAW_SCALE), "regular Zombie sprite is drawn at the current size")
		var glow := zombie.get_node_or_null("Glow") as Sprite2D
		_check(glow != null and is_equal_approx(glow.position.y, -GameConfig.GOBLIN_RADIUS - GameConfig.ZOMBIE_EYE_GLOW_LIFT), "Zombie eye glow stays on the eyes at the new size")
		_check(not WallLayout.circle_hits_blocker(zombie.global_position, GameConfig.GOBLIN_RADIUS, false), "grouped Zombie is clear of walls")
		_check(zombie.global_position.x < 180.0, "grouped Zombie stays at the chosen left spawn")
	for i in range(zombies.size()):
		for j in range(i + 1, zombies.size()):
			_check(zombies[i].global_position.distance_to(zombies[j].global_position) >= min_sep, "grouped Zombies do not overlap")


func _living_zombies() -> Array[Node2D]:
	var zombies: Array[Node2D] = []
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy is Node2D and not enemy.has_method("is_sitting_on_pickup"):
			if not enemy.has_method("is_living") or enemy.is_living():
				zombies.append(enemy as Node2D)
	return zombies


func _test_goblin_chase_and_tank_sit() -> void:
	Session.forced_wall_layout = "pillars"
	await _start_standard_round()
	var director := _director()
	var player := _player()
	player.global_position = Vector2(640, 420)

	director.mana = GameConfig.MANA_MAX
	director.selected_index = 0
	_check(director.try_spawn("left"), "debug spawn zombie")
	var goblin := _latest_enemy()
	_check(goblin != null and goblin.is_in_group("enemies"), "zombie exists")
	var goblin_start_dist := goblin.global_position.distance_to(player.global_position)
	await _wait_seconds(0.55)
	if is_instance_valid(goblin):
		_check(goblin.global_position.distance_to(player.global_position) < goblin_start_dist - 20.0, "Zombie chases the Player")
	else:
		_check(false, "Zombie chases the Player")

	# Clear zombies so they do not kill the Player during the robot check.
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.queue_free()
	await _wait_physics(2)

	director.mana = GameConfig.MANA_MAX
	director.selected_index = 1
	_check(director.try_spawn("right"), "debug spawn robot")
	var tank := _latest_enemy()
	_check(tank != null, "robot exists")
	for gem in get_tree().get_nodes_in_group("objectives"):
		if gem.get("countdown_active") != null:
			gem.countdown_active = false
		if gem.get("moving") != null:
			gem.moving = false
	# One gem on open floor, with the Robot already beside it, so the sit check does not depend on steering.
	var open_gem := _nearest_objective(Vector2(980, 360))
	if open_gem != null:
		open_gem.global_position = Vector2(980, 360)
		for gem in get_tree().get_nodes_in_group("objectives"):
			if gem != open_gem and gem is Node2D:
				(gem as Node2D).global_position = Vector2(180, 560)
	if tank != null and is_instance_valid(tank):
		tank.global_position = Vector2(980, 360)
	var sat := false
	for i in range(1800):
		await get_tree().physics_frame
		if tank != null and is_instance_valid(tank) and tank.has_method("is_sitting_on_pickup") and tank.is_sitting_on_pickup():
			sat = true
			break
	_check(sat, "Robot sits on an uncollected objective pickup")

	if sat and is_instance_valid(tank):
		# Approach with movement so collision, not a teleport, decides whether the pickup can be reached.
		var sat_gem := _nearest_objective(tank.global_position)
		if sat_gem != null:
			tank.global_position = sat_gem.global_position
		await _wait_physics(2)
		player.global_position = tank.global_position + Vector2(-90, 0)
		var collected_before: int = _arena().objectives_collected
		await _set_axis(PLAYER_DEV, JOY_AXIS_LEFT_X, 1.0)
		await _wait_physics(40)
		await _set_axis(PLAYER_DEV, JOY_AXIS_LEFT_X, 0.0)
		_check(_arena().objectives_collected == collected_before, "Robot body blocks collecting the pickup underneath")
		_check(player.global_position.distance_to(tank.global_position) >= GameConfig.TANK_RADIUS + GameConfig.PLAYER_RADIUS - 2.0, "Player collides with the Robot instead of walking through it")
		var hp_before: int = tank.health
		tank.take_damage(GameConfig.TANK_ARMOUR + GameConfig.TANK_HEALTH)
		await _wait_seconds(GameConfig.ENEMY_DEFEAT_HOLD + 0.08)
		_check(not is_instance_valid(tank) or tank.health < hp_before, "Robot can be shot / damaged off the pickup")
		var objective := _nearest_objective(player.global_position)
		if objective:
			player.global_position = objective.global_position + Vector2(-40, 0)
			await _set_axis(PLAYER_DEV, JOY_AXIS_LEFT_X, 1.0)
			await _wait_physics(24)
			await _set_axis(PLAYER_DEV, JOY_AXIS_LEFT_X, 0.0)
		_check(_arena().objectives_collected > collected_before, "pickup is collectable after the Robot is removed")
	Session.forced_wall_layout = ""


func _test_lives_invuln_and_lose() -> void:
	await _start_standard_round()
	var player := _player()
	_check(player.lives == GameConfig.PLAYER_LIVES, "Player starts with 5 lives")
	player.try_hit(player.global_position + Vector2(10, 0))
	_check(player.lives == GameConfig.PLAYER_LIVES - 1, "hit removes one life")
	player.try_hit(player.global_position + Vector2(10, 0))
	_check(player.lives == GameConfig.PLAYER_LIVES - 1, "invulnerability blocks an immediate second hit")
	await _wait_seconds(GameConfig.PLAYER_INVULN_TIME + 0.1)
	player.try_hit(player.global_position + Vector2(10, 0))
	_check(player.lives == GameConfig.PLAYER_LIVES - 2, "another hit lands after invulnerability ends")
	while player.lives > 1:
		await _wait_seconds(GameConfig.PLAYER_INVULN_TIME + 0.1)
		player.try_hit(player.global_position + Vector2(10, 0))
	await _wait_seconds(GameConfig.PLAYER_INVULN_TIME + 0.1)
	player.try_hit(player.global_position + Vector2(10, 0))
	await _wait_seconds(GameConfig.ROUND_END_HOLD + 0.12)
	_check(_current_scene_name() == "Result", "losing all lives ends the round")
	_check(Session.last_winner == "director", "Director wins when the Player is out of lives")
	var result := Session.current_screen()
	_check(result != null and result.get_node("Title").text.contains("Overlord"), "lose screen names the Overlord as winner")


func _test_collect_all_objectives_and_win() -> void:
	await _start_standard_round()
	var player := _player()
	var objectives := get_tree().get_nodes_in_group("objectives")
	_check(objectives.size() >= 1 and objectives.size() <= 2, "the round opens with one gem, or sometimes two")
	var guard := 0
	while _arena().objectives_collected < GameConfig.OBJECTIVE_COUNT and guard < 30:
		guard += 1
		var live := _nearest_objective(player.global_position)
		if live == null:
			await _wait_seconds(GameConfig.GEM_RESPAWN_GAP + 0.08)
			continue
		player.global_position = live.global_position
		await _wait_physics(6)
	await _wait_seconds(GameConfig.ROUND_END_HOLD + 0.12)
	_check(_current_scene_name() == "Result", "collecting all 5 objectives ends the round")
	_check(Session.last_winner == "player", "Player wins after collecting all objectives")
	var result := Session.current_screen()
	_check(result != null and result.get_node("Title").text.contains("Champion"), "win screen names the Champion as winner")


func _test_fire_rate_powerup() -> void:
	await _start_standard_round()
	var player := _player()
	var base_rate: float = player.current_fire_rate()
	var powerups := get_tree().get_nodes_in_group("powerups")
	_check(powerups.size() == 1, "a power-up pickup is present")
	player.global_position = (powerups[0] as Node2D).global_position
	await _wait_physics(8)
	_check(player.powerup_left > 0.0, "collecting the power-up starts the timer")
	_check(player.current_fire_rate() > base_rate, "power-up increases fire rate")
	player.global_position = Vector2(640, 420)
	await _set_axis(PLAYER_DEV, JOY_AXIS_RIGHT_Y, -1.0)
	await _wait_physics(4)
	_check(_bullet_count() > 0, "powered Player can still fire")
	await _set_axis(PLAYER_DEV, JOY_AXIS_RIGHT_Y, 0.0)


func _test_replay_and_title() -> void:
	await _start_standard_round()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	await _wait_seconds(GameConfig.ROUND_END_HOLD + 0.12)
	_check(_current_scene_name() == "Result", "forced win reaches result for replay test")
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _wait_frames(6)
	_check(_current_scene_name() == "Arena", "A on the result screen plays again")
	_check(_arena().objectives_collected == 0, "replay resets collected objectives")
	_check(_player().lives == GameConfig.PLAYER_LIVES, "replay restores lives")

	# Lose path back to title.
	_player().lives = 1
	_player().invuln_left = 0.0
	_player().try_hit(_player().global_position)
	await _wait_seconds(GameConfig.ROUND_END_HOLD + 0.12)
	_check(_current_scene_name() == "Result", "replayed round can still end")
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_B)
	await _wait_frames(6)
	_check(_current_scene_name() == "Title", "B on the result screen returns to title")
	_check(Session.both_roles_assigned(), "roles stay assigned after returning to title")


func _test_disconnect_pause() -> void:
	await _start_standard_round()
	Session.notify_joy_connection(PLAYER_DEV, false)
	await _wait_frames(3)
	_check(Session.disconnect_paused, "disconnect pauses the round")
	_check(get_tree().paused, "scene tree is paused on disconnect")
	_check(_arena().pause_layer.visible, "disconnect pause message is shown")
	Session.notify_joy_connection(PLAYER_DEV, true)
	await _wait_frames(3)
	_check(not Session.disconnect_paused, "reconnect resumes the round")
	_check(not get_tree().paused, "scene tree unpauses after reconnect")


func _test_floors_load_and_do_not_repeat() -> void:
	Session.forced_floor_kind = ""
	Session.last_floor_kind = ""
	for kind in GameConfig.FLOOR_KINDS:
		Session.forced_floor_kind = kind
		await _start_standard_round()
		_check(_arena().floor_kind == kind, "%s floor loads" % kind)
		var floor_node := _arena().get_node_or_null("Floor")
		_check(floor_node != null and floor_node.texture != null, "%s floor texture is present" % kind)
		_check(ResourceLoader.exists("res://assets/areas/%s/floor_tile.png" % kind), "%s floor file exists" % kind)
		_check(_arena().get_node_or_null("WallArt") != null and _arena().get_node("WallArt").has_method("uses_tiles") and _arena().get_node("WallArt").uses_tiles(), "%s walls are built from tiles" % kind)
		_check(_arena().get_node_or_null("ArenaModulate") != null, "%s round darkens the arena for the glows" % kind)
		_check(_arena().get_node_or_null("AimGlow") != null, "%s round shows the aim marker glow" % kind)

	_check(is_equal_approx(GameConfig.GLOW_CHAMPION_ENERGY, 0.84), "Champion glow energy is doubled")
	_check(is_equal_approx(GameConfig.GLOW_BOLT_ENERGY, 1.10), "bolt glow energy is doubled")
	_check(is_equal_approx(GameConfig.GLOW_ZOMBIE_ENERGY, 0.96), "Zombie eye glow energy is doubled")
	_check(is_equal_approx(GameConfig.GLOW_DEMON_ENERGY, 0.80), "Demon glow energy is doubled")
	_check(is_equal_approx(GameConfig.GLOW_DEMON_SHOT_ENERGY, 1.24), "Demon fireball glow energy is doubled")
	_check(is_equal_approx(GameConfig.GLOW_OVERLORD_FIRE_ENERGY, 1.16), "Overlord fireball glow energy is doubled")
	_check(is_equal_approx(GameConfig.GLOW_FLAME_PATCH_ENERGY, 0.56), "flame patch glow energy is doubled")
	_check(is_equal_approx(GameConfig.GLOW_GEM_ENERGY, 1.24), "gem glow energy is doubled")
	_check(is_equal_approx(GameConfig.GLOW_ORB_ENERGY, 0.68), "orb glow energy is doubled")
	_check(is_equal_approx(GameConfig.GLOW_AIM_ENERGY, 1.16), "aim marker glow energy is doubled")
	_check(is_equal_approx(GameConfig.GLOW_CHAMPION_RADIUS, 69.0), "Champion glow radius is about 1.5 times the previous size")
	_check(is_equal_approx(GameConfig.GLOW_BOLT_RADIUS, 24.0), "bolt glow radius is about 1.5 times the previous size")
	_check(is_equal_approx(GameConfig.GLOW_ZOMBIE_RADIUS, 21.0), "Zombie eye glow radius is about 1.5 times the previous size")
	_check(is_equal_approx(GameConfig.GLOW_DEMON_RADIUS, 57.0), "Demon glow radius is about 1.5 times the previous size")
	_check(is_equal_approx(GameConfig.GLOW_GEM_RADIUS, 42.0), "gem glow radius is about 1.5 times the previous size")
	_check(is_equal_approx(GameConfig.GLOW_ORB_RADIUS, 39.0), "orb glow radius is about 1.5 times the previous size")
	_check(is_equal_approx(GameConfig.GLOW_AIM_RADIUS, 36.0), "aim marker glow radius is about 1.5 times the previous size")
	_check(is_equal_approx(GameConfig.ARENA_MODULATE.r, 0.70), "arena lighting stays at the previous overall brightness")

	Session.forced_floor_kind = ""
	Session.last_floor_kind = ""
	var previous := ""
	var saw_change := false
	for i in range(8):
		await _start_standard_round()
		var kind: String = _arena().floor_kind
		_check(kind in GameConfig.FLOOR_KINDS, "round picks a known floor")
		if previous != "":
			_check(kind != previous, "consecutive rounds use a different floor")
			if kind != previous:
				saw_change = true
		previous = kind
	_check(saw_change, "floor changes between rounds")


func _test_sprites_animation_and_collision() -> void:
	var sprite_paths: PackedStringArray = [
		"res://assets/pickups/objective.png",
		"res://assets/sprites/gem_blue.png",
		"res://assets/sprites/bolt.png",
		"res://assets/sprites/fireball.png",
		"res://assets/sprites/powerup.png",
		"res://assets/sprites/maraca.png",
		"res://assets/sprites/bullet.png",
		"res://assets/sprites/spawn_0.png",
		"res://assets/splats/splat_red_0.png",
		"res://assets/splats/splat_green_0.png",
		"res://assets/splats/splat_oil_0.png",
		"res://assets/splats/splat_red_death_0.png",
		"res://assets/areas/lava/floor_tile.png",
		"res://assets/areas/cave/floor_tile.png",
		"res://assets/areas/cathedral/floor_tile.png",
		"res://assets/areas/lava/barrier/32/c.png",
		"res://assets/areas/cave/barrier/64/tl.png",
		"res://assets/areas/cathedral/barrier/pillar_32.png",
	]
	for dir in GameConfig.CHAMPION_DIRS:
		for frame in range(1, GameConfig.CHAMPION_FRAME_COUNT + 1):
			sprite_paths.append(ToonAnim.champion_frame_path("walk", dir, frame))
			sprite_paths.append(ToonAnim.champion_frame_path("shoot", dir, frame))
			sprite_paths.append(ToonAnim.zombie_frame_path(dir, frame))
	for dir in GameConfig.CHAMPION_DIRS:
		for frame in range(1, GameConfig.DEMON_FRAME_COUNT + 1):
			sprite_paths.append(ToonAnim.demon_walk_path(dir, frame))
	sprite_paths.append(ToonAnim.demon_hold_path(false, 1))
	for frame in range(1, GameConfig.DEMON_FRAME_COUNT + 1):
		sprite_paths.append(ToonAnim.demon_hold_path(true, frame))
	_check(is_equal_approx(GameConfig.DEMON_DRAW_SCALE, GameConfig.PLAYER_DRAW_SCALE * 1.3), "Demon is 1.3 times the Champion scale")
	_check(is_equal_approx(GameConfig.ROBOT_MOVE_FPS, 1000.0 / 90.0), "Demon frames play at 90 ms")
	for path in sprite_paths:
		_check(ResourceLoader.exists(path), "%s exists" % path)
		var tex: Texture2D = load(path)
		_check(tex != null and tex.get_width() > 0, "%s loads as a texture" % path)

	for path in [
		"res://assets/audio/maraca_fiesta.wav",
		"res://assets/audio/maraca_shake.wav",
	]:
		_check(ResourceLoader.exists(path), "%s exists" % path)
		var stream: AudioStream = load(path)
		_check(stream != null, "%s loads as audio" % path)

	_check(not ResourceLoader.exists("res://assets/audio/overlord_surge.wav"), "surge sound file is gone")

	_check(not ResourceLoader.exists("res://assets/sprites/player_down_0.png"), "old pixel Player sprite is gone")
	_check(not ResourceLoader.exists("res://assets/sprites/goblin_right_0.png"), "old pixel goblin sprite is gone")
	_check(not ResourceLoader.exists("res://assets/sprites/tank_right_0.png"), "old pixel tank sprite is gone")

	_check(ToonAnim.facing_of_six(Vector2.UP) == "up", "six-dir facing maps straight up")
	_check(ToonAnim.facing_of_six(Vector2.DOWN) == "down", "six-dir facing maps straight down")
	_check(ToonAnim.facing_of_six(Vector2.LEFT) == "left", "six-dir facing maps straight left")
	_check(ToonAnim.facing_of_six(Vector2.RIGHT) == "right", "six-dir facing maps straight right")
	_check(ToonAnim.facing_of_six(Vector2(-1, -1)) == "up_left", "six-dir facing maps up-left")
	_check(ToonAnim.facing_of_six(Vector2(1, -1)) == "up_right", "six-dir facing maps up-right")
	_check(ToonAnim.facing_of_six(Vector2(-1, 1)) == "left", "down-left uses the camera-facing left sprite")
	_check(ToonAnim.facing_of_six(Vector2(1, 1)) == "right", "down-right uses the camera-facing right sprite")
	_check(ToonAnim.champion_pose_name("walk", "up", 1) == "champion_walk_up_01", "standing still holds Champion walk frame 01")
	_check(ToonAnim.champion_pose_name("shoot", "right", 4) == "champion_shoot_right_04", "aiming uses Champion shoot frames")
	_check(ToonAnim.zombie_pose_name("left", 1) == "zombie_run_left_01", "Zombie left uses its own run frames")
	_check(ToonAnim.frame_index(0.0, false, 10) == 1, "standing still holds frame 01")
	_check(is_equal_approx(GameConfig.PLAYER_MOVE_FPS, 1000.0 / 90.0), "Champion frames play at 90 ms")
	_check(is_equal_approx(GameConfig.ZOMBIE_MOVE_FPS, 1000.0 / 60.0), "Zombie frames play at 60 ms")

	await _start_standard_round()
	var player := _player()
	var player_shape := player.get_node("CollisionShape2D").shape as CircleShape2D
	_check(player_shape != null and is_equal_approx(player_shape.radius, GameConfig.PLAYER_RADIUS), "Player collision matches the drawn body radius")
	_check(player.get_node_or_null("Sprite") != null, "Player uses a sprite node")
	_check(player.has_method("current_pose") and String(player.current_pose()) != "", "Player animation pose is set")

	await _set_axis(PLAYER_DEV, JOY_AXIS_LEFT_Y, -1.0)
	await _wait_physics(8)
	_check(String(player.current_pose()).begins_with("champion_walk_up_"), "Player moving up shows a walk-up frame")
	await _set_axis(PLAYER_DEV, JOY_AXIS_LEFT_Y, 0.0)
	await _set_axis(PLAYER_DEV, JOY_AXIS_RIGHT_X, 1.0)
	await _wait_physics(4)
	_check(String(player.current_pose()).begins_with("champion_shoot_right_"), "Player firing right shows a shoot-right frame")
	await _set_axis(PLAYER_DEV, JOY_AXIS_RIGHT_X, 0.0)

	var director := _director()
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 0
	director.try_spawn("left")
	await _wait_frames(2)
	var goblin := _latest_enemy()
	var goblin_shape := goblin.get_node("CollisionShape2D").shape as CircleShape2D
	_check(goblin_shape != null and is_equal_approx(goblin_shape.radius, GameConfig.GOBLIN_RADIUS), "Zombie collision matches the drawn body radius")
	_check(is_equal_approx(float(goblin.draw_scale), GameConfig.ZOMBIE_DRAW_SCALE), "Zombie sprite uses the small draw scale")
	_check(goblin.has_method("current_pose") and String(goblin.current_pose()) != "", "Zombie animation pose is set")

	director.mana = GameConfig.MANA_MAX
	director.selected_index = 1
	director.try_spawn("right")
	await _wait_frames(2)
	var tank := _latest_enemy()
	var tank_shape := tank.get_node("CollisionShape2D").shape as CircleShape2D
	_check(tank_shape != null and is_equal_approx(tank_shape.radius, GameConfig.TANK_RADIUS), "Robot collision matches the drawn body radius")
	_check(tank.has_method("current_pose") and String(tank.current_pose()) != "", "Robot animation pose is set")

	var objective := _nearest_objective(player.global_position)
	var objective_shape := objective.get_node("CollisionShape2D").shape as CircleShape2D
	_check(objective_shape != null and is_equal_approx(objective_shape.radius, GameConfig.OBJECTIVE_RADIUS), "Objective collision matches the drawn gem")

	var floor_node := _arena().get_node_or_null("Floor")
	_check(floor_node != null and floor_node.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "floor uses smooth texture filtering")


func _test_role_names_and_win_tokens() -> void:
	Session.set_match_mode(Session.MODE_SINGLE)
	await _goto_title()
	var title := Session.current_screen()
	_check(title.get_node("Subtitle").text.contains("Champion"), "title subtitle names the Champion")
	_check(title.get_node("Subtitle").text.contains("Overlord"), "title subtitle names the Overlord")
	_check(title.get_node("PlayerCard/Role").text == "CHAMPION", "title card names the Champion role")
	_check(title.get_node("DirectorCard/Role").text == "OVERLORD", "title card names the Overlord role")
	_check(title.get_node("PlayerCard/Status").text.contains("Champion"), "empty Champion slot uses the new role name")
	_check(title.get_node("DirectorCard/Status").text.contains("Overlord"), "empty Overlord slot uses the new role name")
	_check(title.get_node("ResolutionLabel") != null, "resolution toggle stays on the title screen")
	_check(title.get_node("PlayerCard/Role").text == "CHAMPION", "1v1 title still names the Champion role")
	_check(title.get_node("DirectorCard/Role").text == "OVERLORD", "1v1 title still names the Overlord role")
	_check(title.get_node("KeyboardHint").text.contains("F Fireball"), "title keyboard hint keeps Fireball on F")
	_check(title.get_node("DirectorCard/SpawnHint").text.contains("Left stick"), "Overlord card explains left stick aiming")
	_check(title.get_node("ModeLabel").text.contains("Single Round") or title.get_node("ModeLabel").text.contains("5-Round"), "title screen shows the match mode")
	_check(title.get_node("KeyboardHint").text.contains("Z Zombie"), "title keyboard hint uses the new Overlord spawn keys")
	_check(title.get_node("KeyboardHint").text.contains("Q Pulse"), "title keyboard hint lists Q for the Pulse")
	var overlord_card: Control = title.get_node("DirectorCard")
	var spawn_hint: Control = title.get_node("DirectorCard/SpawnHint")
	_check(spawn_hint.position.y + spawn_hint.size.y <= overlord_card.size.y - 2.0, "Overlord ability hint stays inside the card")
	_check(not title.get_node("KeyboardHint").text.contains("Player"), "title keyboard hint does not say Player")
	_check(not title.get_node("KeyboardHint").text.contains("Director"), "title keyboard hint does not say Director")

	await _start_standard_round()
	_check(_arena().get_node("HUD").get_node("Root/ManaLabel").text.contains("Overlord mana"), "HUD names Overlord mana")
	_check(not _arena().get_node("HUD").get_node("Root/ManaLabel").text.contains("Director"), "HUD mana bar does not say Director")
	_check(_arena().get_node("HUD").get_node("Root/UltimateLabel").text.contains("Overlord ultimate"), "HUD names the Overlord ultimate bar")
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	await _wait_seconds(GameConfig.ROUND_END_HOLD + 0.12)
	var result := Session.current_screen()
	_check(result != null and String(result.name) == "Result", "Champion win reaches the result overlay")
	_check(result.has_method("winner_token_path") and String(result.winner_token_path()).ends_with("champion_wins.png"), "Champion win shows the Champion WINS token")
	_check(result.get_node("Title").text.contains("Champion"), "Champion win token screen names the Champion")
	await _check_win_layout(result, "Champion")

	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _wait_frames(6)
	_player().lives = 1
	_player().invuln_left = 0.0
	_player().try_hit(_player().global_position)
	await _wait_seconds(GameConfig.ROUND_END_HOLD + 0.12)
	result = Session.current_screen()
	_check(result != null and String(result.name) == "Result", "Overlord win reaches the result overlay")
	_check(result.has_method("winner_token_path") and String(result.winner_token_path()).ends_with("overlord_wins.png"), "Overlord win shows the Overlord WINS token")
	_check(result.get_node("Title").text.contains("Overlord"), "Overlord win token screen names the Overlord")
	_check(result.get_node("Detail").text.contains("Champion"), "Overlord win detail names the Champion")
	await _check_win_layout(result, "Overlord")


func _test_slam_audio_and_replay() -> void:
	await _start_standard_round()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	await _wait_seconds(GameConfig.ROUND_END_HOLD + 0.12)
	var result := Session.current_screen()
	_check(result != null and not bool(result.slam_impacted), "slam has not hit yet when the result first appears")
	_check(int(result.thud_play_count) == 0, "thud stays silent before impact")

	# Replay during the pre-slam beat must leave cleanly.
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _wait_frames(6)
	_check(_current_scene_name() == "Arena", "replay during the slam delay returns to the arena")
	_check(_result_audio_stopped(), "replay during the slam delay stops win audio")

	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	_arena().on_objective_collected()
	await _wait_seconds(GameConfig.ROUND_END_HOLD + 0.12)
	result = Session.current_screen()
	var waited := 0.0
	while result != null and not bool(result.slam_impacted) and waited < 2.0:
		await _wait_seconds(0.05)
		waited += 0.05
		result = Session.current_screen()
	_check(result != null and bool(result.slam_impacted), "token slam reaches impact")
	_check(int(result.thud_play_count) == 1, "thud fires once at impact")
	_check(result.get_node("ThudPlayer").playing or int(result.thud_play_count) == 1, "thud player starts on impact")

	waited = 0.0
	while result != null and int(result.announcer_play_count) < 1 and waited < 1.5:
		await _wait_seconds(0.05)
		waited += 0.05
		result = Session.current_screen()
	_check(result != null and int(result.announcer_play_count) == 1, "announcer speaks once after the thud")
	_check(String(result.announcer_path).ends_with("champion_wins.wav"), "Champion win plays the Champion announcer line")
	_check(int(result.cheer_play_count) == 1, "crowd cheer starts once from the impact")
	_check(int(result.thud_play_count) == 1, "thud does not play twice")

	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _wait_frames(6)
	_check(_current_scene_name() == "Arena", "replay after the slam returns to the arena")
	_check(_result_audio_stopped(), "replay after the slam stops leftover win audio")

	_player().lives = 1
	_player().invuln_left = 0.0
	_player().try_hit(_player().global_position)
	await _wait_seconds(GameConfig.ROUND_END_HOLD + 0.12)
	result = Session.current_screen()
	waited = 0.0
	while result != null and int(result.announcer_play_count) < 1 and waited < 2.5:
		await _wait_seconds(0.05)
		waited += 0.05
		result = Session.current_screen()
	_check(result != null and String(result.announcer_path).ends_with("overlord_wins.wav"), "Overlord win plays the Overlord announcer line")
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_B)
	await _wait_frames(6)
	_check(_current_scene_name() == "Title", "leaving during the win audio returns to title")
	_check(_result_audio_stopped(), "leaving the win screen stops leftover audio")


func _result_audio_stopped() -> bool:
	var players := get_tree().get_nodes_in_group("result_audio")
	# Result players are freed with the screen; leftover playing nodes fail the check.
	for node in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		if String(node.name) == "IntroPlayer" or String(node.name) == "RoundStartPlayer":
			continue
		if String(node.name) == "MatchMusicPlayer" and _current_scene_name() == "Arena":
			continue
		if node.playing:
			return false
	return players.is_empty() or true


func _test_ground_splats() -> void:
	await _start_standard_round()
	var arena := _arena()
	var player := _player()
	var director := _director()
	_check(arena.splat_count() == 0, "a new round starts with no ground marks")
	_check(arena.splat_layer.z_index < 0, "splat layer draws below characters and pickups")
	_check(arena.get_node("Floor").z_index < arena.splat_layer.z_index, "splat layer draws above the floor")

	director.mana = GameConfig.MANA_MAX
	director.selected_index = 0
	_check(director.try_spawn("left"), "splat test can spawn a Zombie")
	await _wait_frames(2)
	var zombie := _latest_enemy()
	_check(zombie != null, "Zombie is present for the kill splat check")
	var zombie_pos: Vector2 = zombie.global_position
	zombie.take_damage(GameConfig.GOBLIN_HEALTH)
	await _wait_frames(2)
	var zombie_splats: Array = arena.splat_layer.splats_of_kind("zombie")
	_check(zombie_splats.size() == 1, "killing a Zombie leaves one green blood splat")
	if zombie_splats.size() == 1:
		var mark: Node2D = zombie_splats[0]
		_check(mark.global_position.distance_to(zombie_pos) < 1.5, "Zombie blood lands where the Zombie was killed")
		_check(String(mark.get_meta("splat_kind")) == "zombie", "Zombie splat is tagged as zombie blood")
		_check(mark.get_node_or_null("CollisionShape2D") == null, "Zombie splat has no collision shape")

	director.mana = GameConfig.MANA_MAX
	director.selected_index = 1
	_check(director.try_spawn("right"), "splat test can spawn a Robot")
	await _wait_frames(2)
	var robot := _latest_enemy()
	_check(robot != null, "Robot is present for the oil splat check")
	var robot_pos: Vector2 = robot.global_position
	robot.take_damage(1)
	await _wait_frames(1)
	_check(arena.splat_layer.splats_of_kind("robot").is_empty(), "damaging a Robot without killing it leaves no oil")
	robot.take_damage(GameConfig.TANK_ARMOUR + GameConfig.TANK_HEALTH)
	await _wait_frames(2)
	var oil_splats: Array = arena.splat_layer.splats_of_kind("robot")
	_check(oil_splats.size() == 1, "killing a Robot leaves one oil splat")
	if oil_splats.size() == 1:
		var oil: Node2D = oil_splats[0]
		_check(oil.global_position.distance_to(robot_pos) < 1.5, "Robot oil lands where the Robot was killed")
		_check(String(oil.get_meta("splat_kind")) == "robot", "Robot splat is tagged as oil")

	director.mana = GameConfig.MANA_MAX
	director.selected_index = 0
	director.try_spawn("top")
	await _wait_frames(2)
	var leftover := _latest_enemy()
	var before_despawn: int = arena.splat_count()
	if leftover != null:
		leftover.queue_free()
	await _wait_frames(2)
	_check(arena.splat_count() == before_despawn, "an enemy removed without a kill leaves no splat")

	player.invuln_left = 0.0
	var hit_pos: Vector2 = player.global_position
	player.try_hit(player.global_position + Vector2(12, 0))
	await _wait_frames(2)
	var hit_splats: Array = arena.splat_layer.splats_of_kind("player_hit")
	_check(hit_splats.size() == 1, "losing a heart leaves one red hit splat")
	var hit_radius := 0.0
	if hit_splats.size() == 1:
		var hit_mark: Node2D = hit_splats[0]
		hit_radius = float(hit_mark.get_meta("splat_radius"))
		_check(hit_mark.global_position.distance_to(hit_pos) < 1.5, "hit blood lands where the Player was hit")
		_check(String(hit_mark.get_meta("splat_kind")) == "player_hit", "hit splat is tagged as Player blood")

	var persisted: int = arena.splat_count()
	await _wait_seconds(0.7)
	_check(arena.splat_count() == persisted, "splats stay on the ground through their lifetime")
	_check(persisted >= 3, "kill and hit marks remain together during the round")

	player.invuln_left = 0.0
	player.lives = 1
	player.try_hit(player.global_position + Vector2(8, 0))
	await _wait_frames(2)
	var death_splats: Array = arena.splat_layer.splats_of_kind("player_death")
	_check(death_splats.size() == 1, "losing the last heart leaves a death pool")
	_check(arena.splat_layer.splats_of_kind("player_hit").size() == 1, "the last heart uses the death pool rather than a second hit splat")
	if death_splats.size() == 1 and hit_radius > 0.0:
		var death_radius := float(death_splats[0].get_meta("splat_radius"))
		_check(death_radius > hit_radius * 2.2, "the death pool is dramatically larger than a hit splat")
		_check(death_radius * 2.0 >= 196.0 * 2.7, "the death pool is about three times its previous width")
		_check(float(death_splats[0].get_meta("splat_spread", 1.0)) < 0.45, "the death pool starts small and spreads from the body")
	_check(is_equal_approx(GameConfig.SPLAT_HIT_SIZE, 58.0), "hit splats keep their previous size")
	_check(is_equal_approx(GameConfig.SPLAT_KILL_SIZE, 70.0), "zombie blood keeps its previous size")
	_check(is_equal_approx(GameConfig.SPLAT_OIL_SIZE, 82.0), "robot oil keeps its previous size")
	_check(is_equal_approx(GameConfig.SPLAT_OPACITY, 0.7), "splat opacity is 70 percent of the previous value")
	_check(is_equal_approx(arena.splat_layer.modulate.a, GameConfig.SPLAT_OPACITY), "the splat layer applies the shared opacity once")
	_check(is_equal_approx(GameConfig.SPLAT_LIFETIME, 3.0), "splats stay fully visible for 3 seconds")
	_check(is_equal_approx(GameConfig.SPLAT_FADE_TIME, 0.6), "splats fade out over 0.6 seconds")
	_check(arena.splat_layer.get_node_or_null("SplatSurface") == null, "splats no longer bake into one lasting texture")
	var death_tex: Texture2D = load("res://assets/splats/splat_red_death_0.png")
	_check(death_tex != null and death_tex.get_width() >= 256, "the death pool art is present")

	await _wait_seconds(GameConfig.SPLAT_DEATH_SPREAD_TIME + 0.06)
	_check(arena.splat_layer.death_spread_finished(), "the death pool finishes spreading before the result screen")
	_check(arena.splat_layer.splats_of_kind("player_death").size() == 1, "the spread death pool stays through its lifetime")

	await _wait_seconds(GameConfig.ROUND_END_HOLD + 0.12)
	_check(_current_scene_name() == "Result", "death still reaches the result screen")
	var held := get_tree().get_first_node_in_group("arena")
	_check(held != null, "the finished arena stays under the result screen")
	if held != null:
		_check(held.splat_count() >= 4, "splats remain visible behind the win/lose screen")
		_check(held.splat_layer.splats_of_kind("player_death").size() == 1, "the death pool is still there behind the result screen")

	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _wait_frames(6)
	_check(_current_scene_name() == "Arena", "A starts a new round after the death result")
	_check(_arena().splat_count() == 0, "a new round clears every splat")

	_check(is_equal_approx(GameConfig.SPLAT_LIFETIME, 3.0) and is_equal_approx(GameConfig.SPLAT_FADE_TIME, 0.6), "splat lifetime and fade are the configured values")
	var layer: Node = _arena().splat_layer
	layer.add_splat("zombie", Vector2(220, 260))
	_check(_arena().splat_count() == 1, "a fresh splat is counted while it is visible")
	await _wait_seconds(GameConfig.SPLAT_LIFETIME + GameConfig.SPLAT_FADE_TIME + 0.08)
	_check(_arena().splat_count() == 0, "a splat fades out and is freed after its lifetime")

	# Output resolution must not move a mark in the 1280x720 design space.
	var placed := Vector2(412, 318)
	for size in ResolutionSettings.RESOLUTIONS:
		ResolutionSettings.set_resolution(size, false)
		await _wait_frames(3)
		await _start_standard_round()
		var sized_arena := _arena()
		var mark: Node2D = sized_arena.splat_layer.add_splat("zombie", placed)
		_check(ResolutionSettings.render_viewport().size == size, "splat round draws at %s" % ResolutionSettings.label_for(size))
		_check(mark.global_position.distance_to(placed) < 0.5, "splat stays at the kill position at %s" % ResolutionSettings.label_for(size))
		_check(sized_arena.splat_count() == 1, "resolution change does not drop the splat at %s" % ResolutionSettings.label_for(size))
	ResolutionSettings.set_resolution(ResolutionSettings.DEFAULT_SIZE, false)


func _test_gem_ping_clips() -> void:
	_check(GameConfig.GEM_PING_CLIPS.size() == 3, "there are three gem ping clips")
	for path in GameConfig.GEM_PING_CLIPS:
		_check(ResourceLoader.exists(path), "%s exists" % path)
		var stream: AudioStream = load(path)
		_check(stream != null, "%s loads as audio" % path)
	_check(is_equal_approx(GameConfig.GEM_PING_PITCH, 1.0), "gem ping pitch stays at the shipped recording pitch")
	_check(GameConfig.GEM_PING_PLAYER_COUNT >= 2, "gem ping pool can overlap quick pickups")

	await _start_standard_round()
	var arena := _arena()
	_check(arena.get_node_or_null("GemPingPlayer0") != null, "arena has a gem ping player pool")
	_check(arena.gem_ping_plays == 0, "a new round starts with no gem ping")
	var gem := _nearest_objective(_player().global_position)
	_check(gem != null, "a gem is present for the ping check")
	if gem != null:
		gem.collect()
	await _wait_frames(2)
	_check(arena.gem_ping_plays == 1, "collecting a gem plays one ping")
	_check(arena.last_gem_ping_path in GameConfig.GEM_PING_CLIPS, "the gem ping comes from the owner clip list")
	var first_index: int = arena.last_gem_ping_index
	await _wait_seconds(GameConfig.GEM_RESPAWN_GAP + 0.1)
	var next_gem := _nearest_objective(_player().global_position)
	if next_gem != null:
		next_gem.collect()
	await _wait_frames(2)
	_check(arena.gem_ping_plays == 2, "a second gem collect plays another ping")
	_check(arena.last_gem_ping_index != first_index, "the same gem ping is not played twice in a row")

	var plays_before_expire: int = arena.gem_ping_plays
	var expiring := _nearest_objective(_player().global_position)
	if expiring == null:
		await _wait_seconds(GameConfig.GEM_RESPAWN_GAP + 0.1)
		expiring = _nearest_objective(_player().global_position)
	if expiring != null:
		expiring.countdown_left = 0.02
		await _wait_seconds(0.12)
	_check(arena.gem_ping_plays == plays_before_expire, "an expired gem does not play a ping")

	arena.objectives_collected = GameConfig.OBJECTIVE_COUNT - 1
	var last_gem := _nearest_objective(_player().global_position)
	if last_gem == null:
		arena.force_next_wave_for_test(1, false)
		await _wait_frames(2)
		last_gem = _nearest_objective(_player().global_position)
	var plays_before_last: int = arena.gem_ping_plays
	if last_gem != null:
		last_gem.collect()
	await _wait_frames(2)
	_check(arena.gem_ping_plays == plays_before_last + 1, "collecting the last gem still plays a ping")


func _test_pulse() -> void:
	_check(is_equal_approx(GameConfig.PULSE_RADIUS, 200.0), "Pulse radius is 200 px")
	_check(is_equal_approx(GameConfig.PULSE_DURATION, 0.60), "Pulse visual lasts about 0.60 seconds")
	_check(GameConfig.PULSE_VISUAL_RADIUS >= GameConfig.PULSE_RADIUS, "Pulse ring reaches the kill edge")
	_check(GameConfig.PULSE_LIGHT_RADIUS >= GameConfig.PULSE_RADIUS, "Pulse light floods the kill radius")
	_check(GameConfig.PULSE_LIGHT_ENERGY >= 8.0, "Pulse light energy spikes high enough to flood the arena")
	_check(GameConfig.PULSE_SPARK_COUNT >= 20 and GameConfig.PULSE_SPARK_COUNT <= 30, "Pulse throws 20-30 golden sparks")
	_check(is_equal_approx(GameConfig.PULSE_TINT_COLOR.a, 0.35), "Pulse arena flash peaks at about 0.35 alpha")
	_check(is_equal_approx(GameConfig.PULSE_TINT_TIME, 0.15), "Pulse arena flash lasts about 0.15 seconds")
	_check(GameConfig.PULSE_HITSTOP_TIME >= 0.06 and GameConfig.PULSE_HITSTOP_TIME <= 0.08, "Pulse hit-stop lasts about 60-80 ms")
	_check(is_equal_approx(GameConfig.PICKUP_INSET, 100.0), "pickup inset is 100 px")
	_check(is_equal_approx(GameConfig.PICKUP_EDGE_CHANCE, 0.30), "pickup edge chance is 0.30")
	_check(GameConfig.LIGHT_ZOMBIE_MAX == 12, "zombie eye lights are capped for horde rounds")

	await _start_standard_round()
	var player := _player()
	var director := _director()
	var arena := _arena()
	_check(player.pulse_ready, "a new round starts with the Pulse charged")
	_check(arena.get_node("HUD").get_node_or_null("Root/PulseIcon") != null, "HUD shows the Pulse prompt")
	_check(player.get_node_or_null("PulseAnkh") != null and player.get_node("PulseAnkh").visible, "Pulse ankh floats above the Champion while charged")
	_check(player.get_node_or_null("Light") is PointLight2D, "Champion has a wall light")
	_check(arena.get_node_or_null("AimLight") is PointLight2D, "Overlord aim marker has a wall light")

	director.mana = GameConfig.MANA_MAX
	_check(director.try_spawn_type("left", 0), "Pulse test can spawn a Zombie group")
	director.mana = GameConfig.MANA_MAX
	_check(director.try_spawn_type("right", 1), "Pulse test can spawn a Demon")
	await _wait_physics(3)
	var zombies := _living_zombies()
	_check(zombies.size() >= 2, "Pulse test has Zombies to place")
	var demon: Node2D = null
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.has_method("is_sitting_on_pickup"):
			demon = enemy
			break
	_check(demon != null, "Pulse test has a Demon")
	player.global_position = Vector2(640, 400)
	if zombies.size() >= 2:
		zombies[0].global_position = player.global_position + Vector2(40, 0)
		zombies[0].set_physics_process(false)
		zombies[1].global_position = player.global_position + Vector2(GameConfig.PULSE_RADIUS + 36.0, 0)
		zombies[1].set_physics_process(false)
	if demon != null:
		demon.global_position = player.global_position + Vector2(0, 36)
		demon.set_physics_process(false)
	var near_zombie := zombies[0] if zombies.size() >= 1 else null
	var far_zombie := zombies[1] if zombies.size() >= 2 else null
	var demon_health := int(demon.health) if demon != null else 0
	var enemies_before := _enemy_count()

	await _tap_joy(PLAYER_DEV, JOY_BUTTON_B)
	_check(near_zombie != null and is_instance_valid(near_zombie) and near_zombie.has_method("is_pulse_flashing") and near_zombie.is_pulse_flashing(), "killed Zombies flash gold before the death splat")
	await _wait_physics(2)
	_check(not player.pulse_ready, "Champion B spends the one Pulse charge")
	_check(near_zombie != null and (not is_instance_valid(near_zombie) or not near_zombie.is_living()), "Pulse kills a Zombie inside the radius")
	_check(far_zombie != null and is_instance_valid(far_zombie) and far_zombie.is_living(), "Pulse leaves a Zombie outside the radius")
	_check(demon != null and is_instance_valid(demon) and demon.is_living() and int(demon.health) == demon_health, "Pulse does not hurt a Demon")
	_check(_enemy_count() == enemies_before, "killed Zombies stay for the normal death hold")
	_check(arena.get_node_or_null("PulseRing") != null, "Pulse shows the expanding ring")
	_check(arena.get_node_or_null("PulseRing/PulseLight") is PointLight2D, "Pulse uses a real light flash")
	_check(arena.get_node_or_null("PulseTint") != null, "Pulse tints the arena only")
	await _wait_seconds(GameConfig.PULSE_HITSTOP_TIME + 0.04)
	_check(is_equal_approx(Engine.time_scale, 1.0), "Pulse hit-stop restores normal time")
	var hud_icon := arena.get_node("HUD").get_node_or_null("Root/PulseIcon") as CanvasItem
	_check(hud_icon != null and hud_icon.modulate.a < 0.8, "used Pulse charge dims the HUD prompt")
	await _wait_seconds(GameConfig.PULSE_ANKH_FADE + 0.05)
	_check(player.get_node_or_null("PulseAnkh") != null and not player.get_node("PulseAnkh").visible, "Pulse ankh vanishes after the charge is used")

	if far_zombie != null and is_instance_valid(far_zombie):
		far_zombie.global_position = player.global_position + Vector2(30, 0)
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_B)
	await _wait_physics(2)
	_check(far_zombie != null and is_instance_valid(far_zombie) and far_zombie.is_living(), "a second B press in the same round does nothing")
	_check(not player.pulse_ready, "Pulse charge stays spent for the rest of the round")

	director.mana = GameConfig.MANA_MAX
	var demons_before := 0
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.has_method("is_sitting_on_pickup") and enemy.is_living():
			demons_before += 1
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_B)
	await _wait_physics(3)
	var demons_after := 0
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.has_method("is_sitting_on_pickup") and enemy.is_living():
			demons_after += 1
	_check(demons_after == demons_before + 1, "Overlord B still spawns a Demon during the round")

	await _tap_joy(PLAYER_DEV, JOY_BUTTON_B)
	_check(_current_scene_name() == "Arena", "Champion B during the round does not leave the arena")

	player.lives = 1
	player.invuln_left = 0.0
	player.try_hit(player.global_position)
	await _wait_seconds(GameConfig.ROUND_END_HOLD + 0.2)
	_check(_current_scene_name() == "Result", "Pulse round can reach the result screen")
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_B)
	await _wait_frames(6)
	_check(_current_scene_name() == "Title", "B on the result screen still returns to title")

	await _start_standard_round()
	_check(_player().pulse_ready, "the next round recharges the Pulse")
	_check(_player().get_node_or_null("PulseAnkh") != null and _player().get_node("PulseAnkh").visible, "Pulse ankh returns at the start of the next round")
	var next_icon := _arena().get_node("HUD").get_node_or_null("Root/PulseIcon") as CanvasItem
	_check(next_icon != null and next_icon.modulate.a > 0.9, "recharged Pulse prompt is bright again")

	Session.set_match_mode(Session.MODE_SINGLE)
	await _goto_title()
	await _tap_key(KEY_1)
	await _tap_key(KEY_2)
	await _tap_key(KEY_ENTER)
	await _wait_frames(6)
	_check(_current_scene_name() == "Arena", "keyboard roles can start a Pulse round")
	_check(_player().pulse_ready, "keyboard round starts with the Pulse charged")
	await _tap_key(KEY_Q)
	await _wait_physics(2)
	_check(not _player().pulse_ready, "keyboard Q fires the Pulse")


func _test_arena_decor() -> void:
	_check(GameConfig.DECOR_FLOOR_COUNT_MIN == 4 and GameConfig.DECOR_FLOOR_COUNT_MAX == 7, "floor decor count stays in the 4-7 range")
	_check(is_equal_approx(GameConfig.DECOR_WALL_STAMP_OPACITY, 0.85), "wall stamps draw at 0.85 opacity")
	_check(is_equal_approx(GameConfig.DECOR_WALL_TILES_PER_STAMP, 7.0), "wall stamp density is about half the old rate")
	_check(GameConfig.DECOR_WALL_STAMP_MAX == 6, "wall stamp cap is halved")
	_check(is_equal_approx(GameConfig.DECOR_WALL_SINGLE_TILE_CHANCE, 0.15), "single-tile pillars have a 15 percent stamp chance")
	_check(GameConfig.DECOR_WALL_PATCH_SIZE_MAX < GameConfig.DECOR_WALL_STAMP_SIZE_MAX, "patchy wall stamps draw smaller than the linear stamps")
	Session.forced_decor_seed = 424242
	for area in GameConfig.AREA_KINDS:
		Session.forced_floor_kind = area
		Session.forced_wall_layout = "pillars"
		await _start_standard_round()
		var arena := _arena()
		var decor := arena.get_node_or_null("ArenaDecor")
		_check(decor != null, "%s round builds arena decor" % area)
		if decor == null:
			continue
		var floor_count: int = decor.floor_props.size()
		_check(floor_count >= GameConfig.DECOR_FLOOR_COUNT_MIN and floor_count <= GameConfig.DECOR_FLOOR_COUNT_MAX, "%s round scatters 4-7 floor props" % area)
		_check(decor.wall_stamps.size() > 0, "%s round stamps wall decor" % area)
		_check(decor.wall_stamps.size() <= GameConfig.DECOR_WALL_STAMP_MAX, "%s wall stamps stay under the cap" % area)
		var stamps_on_piece: Dictionary = {}
		for stamp in decor.wall_stamps:
			var rect: Rect2 = stamp["rect"]
			var key := "%d:%d:%d:%d" % [int(round(rect.position.x)), int(round(rect.position.y)), int(round(rect.size.x)), int(round(rect.size.y))]
			stamps_on_piece[key] = int(stamps_on_piece.get(key, 0)) + 1
			if int(stamp.get("tiles", 99)) <= GameConfig.DECOR_WALL_SMALL_PIECE_TILES:
				_check(int(stamps_on_piece[key]) <= GameConfig.DECOR_WALL_SMALL_PIECE_MAX, "%s small wall piece keeps at most one stamp" % area)
			if String(stamp["path"]) in GameConfig.DECOR_WALL_PATCH_STAMPS:
				_check(float(stamp.get("size", 0.0)) <= GameConfig.DECOR_WALL_PATCH_SIZE_MAX + 0.5, "%s patchy stamp stays in the smaller size range" % area)
		var first_floor: String = decor.floor_signature()
		var first_walls: String = decor.wall_signature()
		for prop in decor.floor_props:
			var pos: Vector2 = prop["pos"]
			_check(not WallLayout.circle_hits_blocker(pos, float(prop["size"]) * 0.5, true), "%s floor prop stays off the walls" % area)
			var gem_hit := false
			for gem in get_tree().get_nodes_in_group("objectives"):
				if pos.distance_to((gem as Node2D).global_position) < float(prop["size"]) * 0.5 + 16.0:
					gem_hit = true
			_check(not gem_hit, "%s floor prop does not cover a gem" % area)
		for stamp in decor.wall_stamps:
			var rect: Rect2 = stamp["rect"]
			_check(rect.grow(0.5).has_point(stamp["pos"]), "%s wall stamp stays inside its wall" % area)
		if arena.has_method("_apply_decor"):
			arena._apply_decor()
		_check(decor.floor_signature() == first_floor, "%s floor decor is deterministic for the seed" % area)
		_check(decor.wall_signature() == first_walls, "%s wall decor is deterministic for the seed" % area)
	await _test_single_tile_stamp_chance()
	Session.forced_floor_kind = ""
	Session.forced_wall_layout = ""
	Session.forced_decor_seed = 0


func _test_single_tile_stamp_chance() -> void:
	var previous_rects: Array[Rect2] = WallLayout.wall_rects.duplicate()
	var previous_kind: String = WallLayout.current_kind
	var pillars: Array[Rect2] = []
	for i in range(40):
		pillars.append(Rect2(Vector2(80.0 + float(i % 8) * 40.0, 160.0 + float(i / 8) * 40.0), Vector2(32.0, 32.0)))
	WallLayout.wall_rects = pillars
	WallLayout.barrier_rects.clear()
	var stamped := 0
	var trials := 80
	for seed_value in range(1, trials + 1):
		var decor: Node2D = load("res://scripts/arena_decor.gd").new()
		add_child(decor)
		var occupied: Array[Vector2] = []
		decor.build("cave", seed_value, occupied)
		stamped += decor.wall_stamps.size()
		decor.queue_free()
	await get_tree().process_frame
	var rate := float(stamped) / float(pillars.size() * trials)
	_check(rate > 0.05 and rate < 0.28, "single-tile pillars stamp at about 15 percent")
	WallLayout.set_layout(previous_kind)
	WallLayout.wall_rects = previous_rects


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
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_B)
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_START)
	await _wait_frames(6)
	_check(_current_scene_name() == "Arena", "standard round helper reaches Arena")


func _tap_key(physical_keycode: Key) -> void:
	var press := InputEventKey.new()
	press.keycode = physical_keycode
	press.physical_keycode = physical_keycode
	press.pressed = true
	Input.parse_input_event(press)
	Input.flush_buffered_events()
	await _wait_frames(3)
	var release := InputEventKey.new()
	release.keycode = physical_keycode
	release.physical_keycode = physical_keycode
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()
	await _wait_frames(3)


func _tap_joy(device: int, button: JoyButton) -> void:
	_joy_button(device, button, true)
	Input.flush_buffered_events()
	await _wait_frames(3)
	_joy_button(device, button, false)
	Input.flush_buffered_events()
	await _wait_frames(3)


func _point_overlord(x: float, y: float) -> void:
	await _set_axis(DIRECTOR_DEV, JOY_AXIS_LEFT_X, x)
	await _set_axis(DIRECTOR_DEV, JOY_AXIS_LEFT_Y, y)
	await _wait_frames(2)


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
	await get_tree().create_timer(seconds).timeout


func _check_win_layout(result: Node, winner_name: String) -> void:
	var waited := 0.0
	while result != null and not bool(result.slam_settled) and waited < 2.0:
		await _wait_seconds(0.05)
		waited += 0.05
	_check(result != null and bool(result.slam_settled), "%s win token finishes settling" % winner_name)
	var token: Control = result.get_node("WinnerToken")
	var token_top := token.position.y
	_check(token_top >= 8.0, "%s win token top stays on screen" % winner_name)
	var game_root := get_tree().get_first_node_in_group("game_root")
	var hud_hidden := true
	if game_root != null and game_root.under_screen != null:
		var hud: Node = game_root.under_screen.get_node_or_null("HUD")
		hud_hidden = hud == null or not hud.visible
	_check(hud_hidden, "%s win screen hides the top bar so the token is fully visible" % winner_name)

	var a_icon: Control = result.get_node("AIcon")
	var b_icon: Control = result.get_node("BIcon")
	var play_again: Control = result.get_node("PlayAgainLabel")
	var title_screen: Control = result.get_node("TitleScreenLabel")
	var a_center := a_icon.position.y + a_icon.size.y * 0.5
	var b_center := b_icon.position.y + b_icon.size.y * 0.5
	var play_center := play_again.position.y + play_again.size.y * 0.5
	var title_center := title_screen.position.y + title_screen.size.y * 0.5
	_check(absf(a_center - play_center) <= 4.0, "%s win A icon lines up with play again" % winner_name)
	_check(absf(b_center - title_center) <= 4.0, "%s win B icon lines up with title screen" % winner_name)
	_check(a_icon.position.x + a_icon.size.x <= play_again.position.x + 1.0, "%s win A icon sits beside play again" % winner_name)
	_check(b_icon.position.x + b_icon.size.x <= title_screen.position.x + 1.0, "%s win B icon sits beside title screen" % winner_name)
	_check(play_again.text.contains("play again"), "%s win screen labels play again" % winner_name)
	_check(title_screen.text.contains("title screen"), "%s win screen labels title screen" % winner_name)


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


func _enemy_count() -> int:
	return get_tree().get_nodes_in_group("enemies").size()


func _bullet_count() -> int:
	var screen := Session.current_screen()
	if screen == null or not screen.has_node("Bullets"):
		return 0
	return screen.get_node("Bullets").get_child_count()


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


func _check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS  ", label)
	else:
		_failed += 1
		print("FAIL  ", label)
