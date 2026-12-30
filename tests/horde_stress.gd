extends Node

## Headless Horde stress benchmark.
## Run: godot --headless --path . res://tests/horde_stress.tscn

const EXTRA_ZOMBIES := 40
const DEMON_COUNT := 3
const WARMUP_SEC := 1.0
const MEASURE_SEC := 10.0

var _process_samples: Array[float] = []
var _physics_samples: Array[float] = []


func _ready() -> void:
	call_deferred("_boot")


func _boot() -> void:
	var game_root: Node = load("res://scenes/game_root.tscn").instantiate()
	get_tree().root.add_child(game_root)
	await get_tree().process_frame
	await get_tree().process_frame
	await _run()


func _run() -> void:
	print("=== Maze of Mayhem Horde stress benchmark ===")
	Session.set_match_mode(Session.MODE_SINGLE)
	Session.reset_roles()
	Session.assign_player(0)
	Session.assign_director(1)
	Session.start_round()
	await _wait_frames(10)
	var arena := Session.current_screen()
	var player: Node2D = arena.get_node("Player")
	var director: Node = arena.get_node("Director")
	var abilities: Node = arena.get_node("OverlordAbilities")
	player.set("lives", 99)
	player.set("invuln_left", 999.0)

	abilities.fill_ultimate()
	await _wait_frames(2)
	abilities.try_use(abilities.ABILITY_HORDE)
	await _wait_seconds(GameConfig.HORDE_ARRIVAL_TIME + 0.2)

	for i in range(EXTRA_ZOMBIES):
		var pos := Vector2(180.0 + float(i % 10) * 90.0, 180.0 + float(i / 10) * 110.0)
		director.spawn_free_zombie_at(pos)

	var gems := get_tree().get_nodes_in_group("objectives")
	for i in range(DEMON_COUNT):
		director.mana = GameConfig.MANA_MAX
		director.try_spawn_type("left" if i % 2 == 0 else "right", 1)
		await _wait_frames(2)
		var demon := _latest_demon()
		if demon != null and not gems.is_empty():
			demon.global_position = (gems[i % gems.size()] as Node2D).global_position

	if arena.has_method("leave_kill_splat"):
		for i in range(24):
			arena.leave_kill_splat("zombie", Vector2(200.0 + float(i) * 36.0, 320.0 + float(i % 5) * 40.0))
		arena.leave_player_hit_splat(player.global_position)

	var zombies := 0
	var demons := 0
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if String(enemy.get("character_kind")) == "zombie":
			zombies += 1
		else:
			demons += 1
	print("CAST  zombies=", zombies, " demons=", demons, " splats=", arena.splat_layer.splat_count() if arena.get("splat_layer") != null else 0)

	await _wait_seconds(WARMUP_SEC)
	_process_samples.clear()
	_physics_samples.clear()
	var started := Time.get_ticks_msec()
	while Time.get_ticks_msec() - started < int(MEASURE_SEC * 1000.0):
		await get_tree().process_frame
		_process_samples.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		_physics_samples.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)

	_report("process", _process_samples)
	_report("physics", _physics_samples)
	print("FRAMES  ", _process_samples.size())
	get_tree().quit(0)


func _report(label: String, samples: Array[float]) -> void:
	if samples.is_empty():
		print(label, "  no samples")
		return
	var sorted := samples.duplicate()
	sorted.sort()
	var total := 0.0
	for value in samples:
		total += value
	var idx := clampi(int(ceil(float(sorted.size()) * 0.99)) - 1, 0, sorted.size() - 1)
	print("%s  avg_ms=%.3f  p99_ms=%.3f  worst_ms=%.3f  samples=%d" % [label, total / float(samples.size()), sorted[idx], sorted[sorted.size() - 1], samples.size()])


func _latest_demon() -> Node2D:
	var latest: Node2D = null
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.has_method("is_sitting_on_pickup"):
			latest = enemy
	return latest


func _wait_frames(count: int) -> void:
	for i in range(count):
		await get_tree().process_frame


func _wait_seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
