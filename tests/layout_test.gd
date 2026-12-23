extends Node

## Generates many random pickup layouts and checks fairness plus edge bias.
## Run: godot --headless --path . res://tests/layout_test.tscn

const LAYOUT_COUNT := 400

var _failed := 0
var _passed := 0


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== Brakelap pickup layout tests ===")
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261223

	var total_pickups := 0
	var edge_pickups := 0
	var inner_pickups := 0
	var layouts_with_problem := 0
	var unique_signatures := {}

	for i in range(LAYOUT_COUNT):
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
	_check(edge_ratio >= 0.70, "most pickups land near the edge")
	_check(inner_pickups > 0, "occasional pickups still land further in")
	_check(edge_ratio > inner_ratio, "edge placements outnumber inner placements")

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
	_check(live_objectives.size() == 5, "live round places 5 objectives")
	_check(live_powerups.size() == 1, "live round places a power-up")
	if live_powerups.size() == 1:
		var live_problems := PickupPlacer.layout_problems(live_objectives, (live_powerups[0] as Node2D).global_position)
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
		_check(PickupPlacer.layout_problems(replay_objectives, replay_power).is_empty(), "replay layout obeys fairness rules")

	print("=== Results: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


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
