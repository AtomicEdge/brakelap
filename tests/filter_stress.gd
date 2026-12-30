extends Node

## Headless normal-match benchmark for each video filter.
## Run: godot --headless --path . res://tests/filter_stress.tscn

const WARMUP_SEC := 0.6
const MEASURE_SEC := 3.0


func _ready() -> void:
	call_deferred("_boot")


func _boot() -> void:
	var game_root: Node = load("res://scenes/game_root.tscn").instantiate()
	get_tree().root.add_child(game_root)
	await get_tree().process_frame
	await get_tree().process_frame
	await _run()


func _run() -> void:
	print("=== Maze of Mayhem video filter benchmark ===")
	Session.set_match_mode(Session.MODE_SINGLE)
	Session.reset_roles()
	Session.assign_player(0)
	Session.assign_director(1)
	Session.start_round()
	await _wait_frames(8)
	var arena := Session.current_screen()
	var player: Node2D = arena.get_node("Player")
	player.set("lives", 99)
	player.set("invuln_left", 999.0)
	await _wait_seconds(1.5)
	for filter_id in VideoFilter.FILTERS:
		VideoFilter.set_filter(filter_id, false)
		await _wait_seconds(WARMUP_SEC)
		var samples: Array[float] = []
		var started := Time.get_ticks_msec()
		while Time.get_ticks_msec() - started < int(MEASURE_SEC * 1000.0):
			await get_tree().process_frame
			samples.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		_report(filter_id, samples)
	VideoFilter.set_filter("off", false)
	get_tree().quit(0)


func _report(label: String, samples: Array[float]) -> void:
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
