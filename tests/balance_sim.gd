extends Node

## Measures Overlord ability balance without changing the owner's figures.
## Run: godot --headless --path . res://tests/balance_sim.tscn

func _ready() -> void:
	call_deferred("_boot")


func _boot() -> void:
	var game_root: Node = load("res://scenes/game_root.tscn").instantiate()
	get_tree().root.add_child(game_root)
	await get_tree().process_frame
	await get_tree().process_frame
	_run()


func _run() -> void:
	print("=== Maze of Mayhem ability balance simulation ===")
	var mana_empty_to_full := GameConfig.MANA_MAX / GameConfig.MANA_RECHARGE_PER_SEC
	var haste_zombie := GameConfig.GOBLIN_SPEED * GameConfig.LIGHTNING_SPEED_MULT
	var haste_robot := GameConfig.TANK_SPEED * GameConfig.LIGHTNING_SPEED_MULT
	var flame_radius := GameConfig.flame_radius()
	var escape_needed := flame_radius + GameConfig.PLAYER_RADIUS
	var escape_time := escape_needed / GameConfig.PLAYER_SPEED
	print("MEASURED  mana_empty_to_full_sec=%.2f" % mana_empty_to_full)
	print("MEASURED  ultimate_fill_sec=%.2f" % GameConfig.ULTIMATE_FILL_TIME)
	print("MEASURED  champion_speed=%.1f  zombie_speed=%.1f  hasted_zombie=%.1f" % [
		GameConfig.PLAYER_SPEED, GameConfig.GOBLIN_SPEED, haste_zombie
	])
	print("MEASURED  robot_speed=%.1f  hasted_robot=%.1f" % [GameConfig.TANK_SPEED, haste_robot])
	print("MEASURED  flame_diameter=%.1f  escape_distance=%.1f  escape_time=%.2f  warning=%.2f" % [
		flame_radius * 2.0, escape_needed, escape_time, GameConfig.FLAME_WARNING_TIME
	])
	print("MEASURED  freeze=%.2fs  immunity=%.2fs  lightning=%.2fs  horde=%d" % [
		GameConfig.FREEZE_DURATION, GameConfig.FREEZE_IMMUNITY, GameConfig.LIGHTNING_DURATION, GameConfig.HORDE_COUNT
	])

	Session.reset_roles()
	Session.assign_player(0)
	Session.assign_director(1)
	Session.forced_floor_kind = "grass"
	Session.start_round()
	await _wait_frames(8)

	var arena := Session.current_screen()
	var player: CharacterBody2D = arena.get_node("Player")
	var abilities: Node = arena.get_node("OverlordAbilities")
	var director: Node = arena.get_node("Director")

	# Hasted zombie chase: can the Champion outrun a 1.5x zombie in open ground?
	player.global_position = Vector2(640, 420)
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 0
	director.try_spawn("left")
	await _wait_frames(2)
	var zombie: Node2D = get_tree().get_nodes_in_group("enemies")[0]
	zombie.global_position = Vector2(220, 420)
	zombie.apply_lightning_haste()
	var start_gap := player.global_position.distance_to(zombie.global_position)
	# Champion runs right, away from the zombie.
	_axis(0, JOY_AXIS_LEFT_X, 1.0)
	await _wait_seconds(1.2)
	_axis(0, JOY_AXIS_LEFT_X, 0.0)
	var end_gap := player.global_position.distance_to(zombie.global_position) if is_instance_valid(zombie) else -1.0
	print("MEASURED  hasted_chase_start_gap=%.1f  end_gap=%.1f  champion_lives=%d" % [start_gap, end_gap, player.lives])

	# Flame escape: land the warning on the Champion and run immediately.
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.queue_free()
	await _wait_frames(2)
	player.global_position = Vector2(640, 430)
	player.invuln_left = 0.0
	player.lives = GameConfig.PLAYER_LIVES
	abilities.fill_ultimate()
	abilities.try_use("flame")
	await _wait_frames(2)
	var patch: Node2D = get_tree().get_nodes_in_group("flame_patches")[0]
	patch.global_position = player.global_position
	_axis(0, JOY_AXIS_LEFT_X, 1.0)
	await _wait_seconds(GameConfig.FLAME_WARNING_TIME + 0.05)
	_axis(0, JOY_AXIS_LEFT_X, 0.0)
	var escaped := player.global_position.distance_to(patch.global_position) > flame_radius + GameConfig.PLAYER_RADIUS
	print("MEASURED  flame_escape_if_run_immediately=%s  lives=%d  dist=%.1f" % [
		str(escaped), player.lives, player.global_position.distance_to(patch.global_position)
	])

	# Freeze plus a nearby zombie: can the Champion be hit while locked?
	if is_instance_valid(patch):
		patch.queue_free()
	await _wait_seconds(GameConfig.FLAME_BURN_TIME + 0.1)
	player.global_position = Vector2(640, 430)
	player.invuln_left = 0.0
	player.freeze_left = 0.0
	player.freeze_immune_left = 0.0
	player.lives = GameConfig.PLAYER_LIVES
	abilities.fill_ultimate()
	abilities.try_use("freeze")
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 0
	director.try_spawn("left")
	await _wait_frames(2)
	zombie = get_tree().get_nodes_in_group("enemies")[0]
	zombie.global_position = Vector2(600, 430)
	var lives_before: int = player.lives
	await _wait_seconds(0.45)
	print("MEASURED  freeze_plus_zombie_lives_before=%d  after=%d  still_frozen=%s" % [
		lives_before, player.lives, str(player.is_frozen())
	])

	# Horde pressure: 10 zombies, Champion tries to kite for 4 seconds.
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.queue_free()
	await _wait_frames(2)
	player.lives = GameConfig.PLAYER_LIVES
	player.invuln_left = 0.0
	player.freeze_left = 0.0
	player.freeze_immune_left = 0.0
	player.global_position = Vector2(640, 430)
	abilities.fill_ultimate()
	abilities.try_use("horde")
	await _wait_seconds(GameConfig.HORDE_ARRIVAL_TIME + 0.1)
	_axis(0, JOY_AXIS_LEFT_X, 1.0)
	_axis(0, JOY_AXIS_RIGHT_X, -1.0)
	await _wait_seconds(4.0)
	_axis(0, JOY_AXIS_LEFT_X, 0.0)
	_axis(0, JOY_AXIS_RIGHT_X, 0.0)
	print("MEASURED  horde_after_4s_lives=%d  enemies=%d" % [
		player.lives, get_tree().get_nodes_in_group("enemies").size()
	])

	# Combined load: horde + flames + lightning, sample frame times.
	abilities.fill_ultimate()
	abilities.try_use("flame")
	await _wait_frames(2)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.has_method("apply_lightning_haste"):
			enemy.apply_lightning_haste()
	var worst := 0.0
	var total := 0.0
	var samples := 90
	for i in range(samples):
		var t0 := Time.get_ticks_usec()
		await get_tree().process_frame
		var dt := float(Time.get_ticks_usec() - t0) / 1000.0
		worst = maxf(worst, dt)
		total += dt
	print("MEASURED  combo_avg_frame_ms=%.2f  worst_frame_ms=%.2f  enemies=%d" % [
		total / float(samples), worst, get_tree().get_nodes_in_group("enemies").size()
	])
	get_tree().quit()


func _axis(device: int, axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)


func _wait_frames(count: int) -> void:
	for i in range(count):
		await get_tree().process_frame


func _wait_seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
