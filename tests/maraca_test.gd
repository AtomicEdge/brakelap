extends Node

## Maraca power-up is removed. Assets stay in the repo unused.
## Run: godot --headless --path . res://tests/maraca_test.tscn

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
	print("=== Maze of Mayhem maraca removal checks ===")
	_check(ResourceLoader.exists("res://assets/sprites/maraca.png"), "unused maraca sprite stays in the repo")
	_check(ResourceLoader.exists("res://assets/audio/maraca_fiesta.wav"), "unused maraca tune stays in the repo")
	_check(ResourceLoader.exists("res://assets/audio/maraca_shake.wav"), "unused maraca shake stays in the repo")
	_check(PickupPlacer.choose_powerup_kind() == "rapid", "power-up spawns are always the rapid-fire orb")
	_check(not ("forced_powerup_kind" in Session), "there is no forced power-up debug option")
	_check(not ("MARACA_CHANCE" in GameConfig), "maraca spawn config is gone")

	Session.set_match_mode(Session.MODE_SINGLE)
	Session.reset_roles()
	Session.assign_player(0)
	Session.assign_director(1)
	Session.start_round()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	_check(get_tree().get_nodes_in_group("maracas").is_empty(), "no maraca pickup appears")
	_check(get_tree().get_first_node_in_group("maraca_party") == null, "the maraca dance party is not in the round")
	var rapid := false
	for node in get_tree().get_nodes_in_group("powerups"):
		if node.get("kind") == 1:
			rapid = true
	_check(rapid, "the round places a rapid-fire orb")
	print("=== Results: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(ok: bool, label: String) -> void:
	if ok:
		_passed += 1
		print("PASS  ", label)
	else:
		_failed += 1
		print("FAIL  ", label)
