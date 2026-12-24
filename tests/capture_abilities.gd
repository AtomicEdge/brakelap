extends Node

## Captures the ultimate pop-up and each ability, across floors and resolutions.
## Run windowed: godot --path . res://tests/capture_abilities.tscn

const OUT_DIR := "/opt/cursor/artifacts"


func _ready() -> void:
	call_deferred("_boot")


func _boot() -> void:
	var game_root: Node = load("res://scenes/game_root.tscn").instantiate()
	get_tree().root.add_child(game_root)
	await get_tree().process_frame
	await get_tree().process_frame
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	await _wait_frames(3)
	Session.reset_roles()
	Session.assign_player(0)
	Session.assign_director(1)

	# Popup and each ability on a different floor, at 720p.
	ResolutionSettings.set_resolution(Vector2i(1280, 720), false)
	await _shot_popup("grass", "ability_popup_grass_720.png")
	await _shot_freeze("mud", "ability_freeze_mud_720.png")
	await _shot_flame("sand", "ability_flame_sand_720.png")
	await _shot_lightning("grass", "ability_lightning_grass_720.png")
	await _shot_horde("mud", "ability_horde_mud_720.png")

	# Same beats at 1080p and 4K. Keep at least one 4K shot of the pop-up.
	ResolutionSettings.set_resolution(Vector2i(1920, 1080), false)
	await _shot_popup("sand", "ability_popup_sand_1080.png")
	await _shot_flame("grass", "ability_flame_grass_1080.png")
	await _shot_lightning("mud", "ability_lightning_mud_1080.png")

	ResolutionSettings.set_resolution(Vector2i(3840, 2160), false)
	await _shot_popup("mud", "ability_popup_mud_4k.png")
	await _shot_freeze("sand", "ability_freeze_sand_4k.png")
	await _shot_horde("grass", "ability_horde_grass_4k.png")

	ResolutionSettings.set_resolution(Vector2i(1280, 720), false)
	get_tree().quit()


func _start_floor(kind: String) -> void:
	Session.forced_floor_kind = kind
	Session.start_round()
	await _wait_frames(8)


func _shot_popup(kind: String, filename: String) -> void:
	await _start_floor(kind)
	var abilities: Node = Session.current_screen().get_node("OverlordAbilities")
	abilities.fill_ultimate()
	await _wait_seconds(0.35)
	await _save_shot(filename)


func _shot_freeze(kind: String, filename: String) -> void:
	await _start_floor(kind)
	var arena := Session.current_screen()
	var player: Node2D = arena.get_node("Player")
	player.global_position = Vector2(640, 420)
	var abilities: Node = arena.get_node("OverlordAbilities")
	abilities.fill_ultimate()
	await _wait_frames(2)
	abilities.try_use("freeze")
	await _wait_seconds(0.2)
	await _save_shot(filename)


func _shot_flame(kind: String, filename: String) -> void:
	await _start_floor(kind)
	var arena := Session.current_screen()
	var player: Node2D = arena.get_node("Player")
	player.global_position = Vector2(280, 480)
	var abilities: Node = arena.get_node("OverlordAbilities")
	abilities.fill_ultimate()
	await _wait_frames(2)
	abilities.try_use("flame")
	await _wait_frames(2)
	var patches := get_tree().get_nodes_in_group("flame_patches")
	if not patches.is_empty():
		(patches[0] as Node2D).global_position = Vector2(760, 430)
	await _save_shot(filename.replace(".png", "_warning.png"))
	await _wait_seconds(GameConfig.FLAME_WARNING_TIME + 0.15)
	await _save_shot(filename)


func _shot_lightning(kind: String, filename: String) -> void:
	await _start_floor(kind)
	var arena := Session.current_screen()
	var director: Node = arena.get_node("Director")
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 0
	director.try_spawn("left")
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 1
	director.try_spawn("right")
	await _wait_frames(3)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.has_method("is_sitting_on_pickup"):
			enemy.global_position = Vector2(820, 460)
		else:
			enemy.global_position = Vector2(500, 400)
		enemy.set_physics_process(false)
	var abilities: Node = arena.get_node("OverlordAbilities")
	abilities.fill_ultimate()
	await _wait_frames(2)
	abilities.try_use("lightning")
	await _wait_seconds(0.18)
	await _save_shot(filename)


func _shot_horde(kind: String, filename: String) -> void:
	await _start_floor(kind)
	var arena := Session.current_screen()
	var abilities: Node = arena.get_node("OverlordAbilities")
	abilities.fill_ultimate()
	await _wait_frames(2)
	abilities.try_use("horde")
	await _wait_seconds(GameConfig.HORDE_ARRIVAL_TIME + 0.15)
	await _save_shot(filename)


func _save_shot(filename: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var image := ResolutionSettings.capture_image()
	var path := OUT_DIR.path_join(filename)
	var err := image.save_png(path)
	print("screenshot ", path, " err=", err, " size=", image.get_width(), "x", image.get_height())


func _wait_frames(count: int) -> void:
	for i in range(count):
		await get_tree().process_frame


func _wait_seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
