extends Node

## Headless normal-match benchmark.
## Run: godot --headless --path . res://tests/match_stress.tscn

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
	print("=== Maze of Mayhem normal-match benchmark ===")
	Session.set_match_mode(Session.MODE_SINGLE)
	Session.reset_roles()
	Session.assign_player(0)
	Session.assign_director(1)
	Session.start_round()
	await _wait_frames(10)
	var arena := Session.current_screen()
	var player: Node2D = arena.get_node("Player")
	var director: Node = arena.get_node("Director")
	player.set("lives", 99)
	player.set("invuln_left", 999.0)
	director.mana = GameConfig.MANA_MAX
	director.try_spawn_type("left", 0)
	director.mana = GameConfig.MANA_MAX
	director.try_spawn_type("right", 1)
	await _wait_seconds(WARMUP_SEC)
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


func _wait_frames(count: int) -> void:
	for i in range(count):
		await get_tree().process_frame


func _wait_seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
