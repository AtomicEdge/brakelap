extends Node

## Plays all four Overlord abilities for a movie capture.
## Run: godot --path . --write-movie /opt/cursor/artifacts/ability_clip.avi --fixed-fps 30 res://tests/ability_clip.tscn

func _ready() -> void:
	call_deferred("_boot")


func _boot() -> void:
	var game_root: Node = load("res://scenes/game_root.tscn").instantiate()
	get_tree().root.add_child(game_root)
	await get_tree().process_frame
	await get_tree().process_frame
	_run()


func _run() -> void:
	Session.reset_roles()
	Session.assign_player(0)
	Session.assign_director(1)
	Session.forced_floor_kind = "grass"
	ResolutionSettings.set_resolution(Vector2i(1280, 720), false)
	Session.start_round()
	await _wait_frames(10)

	var arena := Session.current_screen()
	var player: Node2D = arena.get_node("Player")
	var director: Node = arena.get_node("Director")
	var abilities: Node = arena.get_node("OverlordAbilities")
	player.global_position = Vector2(640, 430)

	# Ready pop-up.
	abilities.fill_ultimate()
	await _wait_seconds(0.7)

	# Freeze.
	abilities.try_use("freeze")
	await _wait_seconds(1.8)

	# Flames, with a warning then burn. Keep the Champion clear.
	player.global_position = Vector2(220, 520)
	abilities.fill_ultimate()
	await _wait_seconds(0.35)
	abilities.try_use("flame")
	await _wait_frames(2)
	var patches := get_tree().get_nodes_in_group("flame_patches")
	if not patches.is_empty():
		(patches[0] as Node2D).global_position = Vector2(780, 430)
	await _wait_seconds(2.2)

	# Lightning on a couple of enemies.
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 0
	director.try_spawn("left")
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 1
	director.try_spawn("right")
	await _wait_frames(4)
	abilities.fill_ultimate()
	await _wait_seconds(0.4)
	abilities.try_use("lightning")
	await _wait_seconds(1.6)

	# Horde from one side.
	abilities.fill_ultimate()
	await _wait_seconds(0.35)
	abilities.try_use("horde")
	await _wait_seconds(1.8)
	get_tree().quit()


func _wait_frames(count: int) -> void:
	for i in range(count):
		await get_tree().process_frame


func _wait_seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
