extends Node

## Generates many random pickup layouts and checks fairness plus edge bias.
## Run: godot --headless --path . res://tests/layout_test.tscn

const LAYOUT_COUNT := 400

var _failed := 0
var _passed := 0


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== Maze of Mayhem pickup layout tests ===")
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261223

	var total_pickups := 0
	var edge_pickups := 0
	var inner_pickups := 0
	var layouts_with_problem := 0
	var unique_signatures := {}

	for i in range(LAYOUT_COUNT):
		WallLayout.set_layout(GameConfig.WALL_LAYOUTS[i % GameConfig.WALL_LAYOUTS.size()])
		var layout: Dictionary = PickupPlacer.generate_round_layout(rng)
		var objectives: Array = layout.get("objectives", [])
		var powerup: Vector2 = layout.get("powerup", Vector2.ZERO)
		var problems := PickupPlacer.layout_problems(objectives, powerup)
		if not problems.is_empty():
			layouts_with_problem += 1
			if layouts_with_problem <= 5:
				print("FAIL  layout ", i, " ", ", ".join(problems))

		var signature := _signature(objectives, powerup)
		unique_signatures[signature] = true

		for item in objectives:
			total_pickups += 1
			if PickupPlacer.is_near_edge(item as Vector2):
				edge_pickups += 1
			else:
				inner_pickups += 1
		total_pickups += 1
		if PickupPlacer.is_near_edge(powerup):
			edge_pickups += 1
		else:
			inner_pickups += 1

	_check(layouts_with_problem == 0, "all %d layouts stay fair and playable" % LAYOUT_COUNT)
	_check(unique_signatures.size() > LAYOUT_COUNT * 0.9, "layouts vary from round to round")

	var edge_ratio := float(edge_pickups) / float(maxi(total_pickups, 1))
	var inner_ratio := float(inner_pickups) / float(maxi(total_pickups, 1))
	print("MEASURED  pickups=%d  edge=%d (%.1f%%)  inner=%d (%.1f%%)  edge_chance=%.2f" % [
		total_pickups,
		edge_pickups,
		edge_ratio * 100.0,
		inner_pickups,
		inner_ratio * 100.0,
		GameConfig.PICKUP_EDGE_CHANCE,
	])
	_check(is_equal_approx(GameConfig.PICKUP_INSET, 100.0), "pickup inset keeps gems off the screen edge")
	_check(is_equal_approx(GameConfig.PICKUP_EDGE_CHANCE, 0.30), "pickup edge chance is lowered")
	_check(edge_ratio >= 0.12, "pickups still use the arena edge sometimes")
	_check(inner_pickups > 0, "occasional pickups still land further in")
	var too_close := 0
	rng.seed = 20261223
	for i in range(LAYOUT_COUNT):
		WallLayout.set_layout(GameConfig.WALL_LAYOUTS[i % GameConfig.WALL_LAYOUTS.size()])
		var layout: Dictionary = PickupPlacer.generate_round_layout(rng)
		var points: Array = layout.get("objectives", []).duplicate()
		points.append(layout.get("powerup", Vector2.ZERO))
		for item in points:
			var pos := item as Vector2
			if pos.x < GameConfig.PICKUP_INSET or pos.x > GameConfig.ARENA_SIZE.x - GameConfig.PICKUP_INSET:
				too_close += 1
			elif pos.y > GameConfig.ARENA_SIZE.y - GameConfig.PICKUP_INSET:
				too_close += 1
	_check(too_close == 0, "pickups stay at least 100 px in from the screen edge")
	var far_count := 0
	var across_wall := 0
	rng.seed = 20261223
	for i in range(LAYOUT_COUNT):
		WallLayout.set_layout(GameConfig.WALL_LAYOUTS[i % GameConfig.WALL_LAYOUTS.size()])
		var layout: Dictionary = PickupPlacer.generate_round_layout(rng)
		for item in layout.get("objectives", []):
			var pos := item as Vector2
			if pos.distance_to(GameConfig.PLAYER_SPAWN) >= GameConfig.PICKUP_FAR_DISTANCE:
				far_count += 1
			if WallLayout.line_blocked(GameConfig.PLAYER_SPAWN, pos, 6.0):
				across_wall += 1
	var objective_total := LAYOUT_COUNT * GameConfig.OBJECTIVE_COUNT
	print("MEASURED  far=%d/%d  across_wall=%d/%d" % [far_count, objective_total, across_wall, objective_total])
	_check(float(far_count) / float(maxi(objective_total, 1)) >= 0.70, "most gems spawn far from the Champion start")
	_check(across_wall > 0, "some gems spawn across a wall from the Champion start")

	# A live round should expose the same rules on the spawned nodes.
	var game_root: Node = load("res://scenes/game_root.tscn").instantiate()
	get_tree().root.add_child(game_root)
	await get_tree().process_frame
	await get_tree().process_frame
	Session.reset_roles()
	Session.assign_player(0)
	Session.assign_director(1)
	Session.start_round()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame

	var live_objectives: Array[Vector2] = []
	for node in get_tree().get_nodes_in_group("objectives"):
		live_objectives.append((node as Node2D).global_position)
	var live_powerups := get_tree().get_nodes_in_group("powerups")
	_check(live_objectives.size() >= 1 and live_objectives.size() <= 2, "live round opens with one gem, or sometimes two")
	_check(live_powerups.size() == 1, "live round places a power-up")
	if live_powerups.size() == 1:
		var live_problems := _live_pickup_problems(live_objectives, (live_powerups[0] as Node2D).global_position)
		_check(live_problems.is_empty(), "live round layout obeys fairness rules")

	var first_signature := _signature(live_objectives, (live_powerups[0] as Node2D).global_position if live_powerups.size() == 1 else Vector2.ZERO)
	Session.play_again()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().physics_frame
	var replay_objectives: Array[Vector2] = []
	for node in get_tree().get_nodes_in_group("objectives"):
		replay_objectives.append((node as Node2D).global_position)
	var replay_powerups := get_tree().get_nodes_in_group("powerups")
	var replay_power := (replay_powerups[0] as Node2D).global_position if replay_powerups.size() == 1 else Vector2.ZERO
	var replay_signature := _signature(replay_objectives, replay_power)
	_check(replay_signature != first_signature, "replaying a round gives a fresh layout")
	if replay_powerups.size() == 1:
		_check(_live_pickup_problems(replay_objectives, replay_power).is_empty(), "replay layout obeys fairness rules")

	print("=== Results: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _live_pickup_problems(objectives: Array, powerup: Vector2) -> PackedStringArray:
	var problems: PackedStringArray = []
	var points: Array[Vector2] = []
	for item in objectives:
		points.append(item as Vector2)
	points.append(powerup)
	for i in range(points.size()):
		var pos := points[i]
		var radius := GameConfig.POWERUP_RADIUS if i == points.size() - 1 else GameConfig.OBJECTIVE_RADIUS
		if not PickupPlacer.is_fully_on_screen(pos, radius):
			problems.append("pickup %d is not fully on screen" % i)
		if not PickupPlacer.is_clear_of_hud(pos, radius):
			problems.append("pickup %d is hidden under the HUD" % i)
		if PickupPlacer.overlaps_ability_popup(pos, radius):
			problems.append("pickup %d is hidden under the ability pop-up" % i)
		if pos.distance_to(GameConfig.PLAYER_SPAWN) < GameConfig.PICKUP_PLAYER_CLEARANCE:
			problems.append("pickup %d is on the Player start" % i)
		if WallLayout.circle_hits_blocker(pos, radius + GameConfig.WALL_CLEARANCE, false):
			problems.append("pickup %d is trapped in a wall" % i)
		for j in range(i + 1, points.size()):
			if pos.distance_to(points[j]) < GameConfig.PICKUP_MIN_SEPARATION:
				problems.append("pickups %d and %d overlap or clump" % [i, j])
	return problems


func _signature(objectives: Array, powerup: Vector2) -> String:
	var parts: PackedStringArray = []
	for item in objectives:
		var pos := item as Vector2
		parts.append("%d:%d" % [int(round(pos.x)), int(round(pos.y))])
	parts.sort()
	parts.append("p%d:%d" % [int(round(powerup.x)), int(round(powerup.y))])
	return ",".join(parts)


func _check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS  ", label)
	else:
		_failed += 1
		print("FAIL  ", label)
