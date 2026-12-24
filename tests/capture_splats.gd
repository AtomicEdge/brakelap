extends Node

## Captures splat contrast shots, a death pool, and a short gameplay clip.
## Run windowed: godot --path . res://tests/capture_splats.tscn

const OUT_DIR := "/opt/cursor/artifacts"
const FRAME_DIR := "/tmp/brakelap_splat_frames"

var _frame := 0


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
	DirAccess.make_dir_recursive_absolute(FRAME_DIR)
	await _wait_frames(3)

	Session.reset_roles()
	Session.assign_player(0)
	Session.assign_director(1)

	for kind in GameConfig.FLOOR_KINDS:
		await _shot_floor_marks(kind, Vector2i(1280, 720))

	await _shot_floor_marks("grass", Vector2i(1920, 1080))
	await _shot_floor_marks("mud", Vector2i(3840, 2160))
	await _shot_floor_marks("sand", Vector2i(3840, 2160))
	await _check_splat_pixels(Vector2i(1280, 720))
	await _check_splat_pixels(Vector2i(1920, 1080))
	await _check_splat_pixels(Vector2i(3840, 2160))

	for kind in GameConfig.FLOOR_KINDS:
		await _shot_death_pool(kind, Vector2i(1280, 720), false)
	await _shot_death_pool("sand", Vector2i(1280, 720), true)
	await _shot_death_pool("sand", Vector2i(3840, 2160), false)
	await _record_gameplay_clip()
	await _measure_many_splats(Vector2i(1280, 720))
	await _measure_many_splats(Vector2i(3840, 2160))
	ResolutionSettings.set_resolution(ResolutionSettings.DEFAULT_SIZE, false)
	get_tree().quit()


func _shot_floor_marks(kind: String, size: Vector2i) -> void:
	ResolutionSettings.set_resolution(size, false)
	await _wait_frames(4)
	Session.forced_floor_kind = kind
	Session.start_round()
	await _wait_frames(10)
	var arena := Session.current_screen()
	var player: Node2D = arena.get_node("Player")
	player.global_position = Vector2(640, 430)
	_clear_enemies()
	await get_tree().process_frame

	var director: Node = arena.get_node("Director")
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 0
	director.try_spawn("left")
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 1
	director.try_spawn("right")
	await _wait_frames(2)

	var zombie: Node2D = null
	var robot: Node2D = null
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.has_method("is_sitting_on_pickup"):
			robot = enemy
		else:
			zombie = enemy
	if zombie != null:
		zombie.global_position = Vector2(430, 360)
		zombie.take_damage(GameConfig.GOBLIN_HEALTH)
	if robot != null:
		robot.global_position = Vector2(860, 360)
		robot.take_damage(GameConfig.TANK_HEALTH)
	player.invuln_left = 0.0
	player.try_hit(player.global_position + Vector2(18, 0))
	# Let bodies finish falling and knockback clear the hit mark.
	await _wait_seconds(GameConfig.ENEMY_DEFEAT_HOLD + 0.18)
	player.invuln_left = 0.0
	player.global_position = Vector2(640, 500)
	if player.has_method("_update_sprite"):
		player._update_sprite()
	await _wait_frames(3)
	await _save_shot("combined_splat_%s_%dx%d.png" % [kind, size.x, size.y])


func _check_splat_pixels(size: Vector2i) -> void:
	ResolutionSettings.set_resolution(size, false)
	await _wait_frames(4)
	Session.forced_floor_kind = "sand"
	Session.start_round()
	await _wait_frames(8)
	var arena := Session.current_screen()
	_clear_enemies()
	var player: Node2D = arena.get_node("Player")
	player.visible = false
	var spots := {
		"zombie": Vector2(320, 240),
		"robot": Vector2(960, 240),
		"player_hit": Vector2(640, 520),
	}
	for kind in spots.keys():
		arena.splat_layer.add_splat(kind, spots[kind])
	await _wait_seconds(GameConfig.SPLAT_SPLASH_TIME + 0.05)
	await get_tree().process_frame
	await get_tree().process_frame
	var image := ResolutionSettings.capture_image()
	var scale := float(size.x) / 1280.0
	print("pixel_check size=", image.get_width(), "x", image.get_height(), " expected=", size.x, "x", size.y)
	for kind in spots.keys():
		var design: Vector2 = spots[kind]
		var px := int(round(design.x * scale))
		var py := int(round(design.y * scale))
		var sample := image.get_pixel(clampi(px, 0, image.get_width() - 1), clampi(py, 0, image.get_height() - 1))
		print("pixel_check ", kind, " at ", px, ",", py, " rgba=", sample)
	await _save_shot("combined_splat_place_%dx%d.png" % [size.x, size.y])
	player.visible = true


func _shot_death_pool(kind: String, size: Vector2i, result_shot: bool) -> void:
	ResolutionSettings.set_resolution(size, false)
	await _wait_frames(4)
	Session.forced_floor_kind = kind
	Session.start_round()
	await _wait_frames(10)
	var arena := Session.current_screen()
	var player: Node2D = arena.get_node("Player")
	player.global_position = Vector2(640, 400)
	player.invuln_left = 0.0
	player.lives = 1
	player.try_hit(player.global_position + Vector2(10, 0))
	player.knockback = Vector2.ZERO
	player.global_position = Vector2(640, 400)
	await _wait_seconds(GameConfig.SPLAT_DEATH_SPREAD_TIME + 0.04)
	player.knockback = Vector2.ZERO
	player.global_position = Vector2(640, 400)
	if player.has_method("_update_sprite"):
		player._update_sprite()
	await get_tree().process_frame
	if result_shot:
		await _wait_seconds(GameConfig.ROUND_END_HOLD)
		await _save_shot("death_pool_result_%s_%dx%d.png" % [kind, size.x, size.y])
	else:
		await _save_shot("death_pool_%s_%dx%d.png" % [kind, size.x, size.y])


func _record_gameplay_clip() -> void:
	_frame = 0
	ResolutionSettings.set_resolution(Vector2i(1280, 720), false)
	await _wait_frames(4)
	Session.forced_floor_kind = "grass"
	Session.start_round()
	await _wait_frames(8)
	var arena := Session.current_screen()
	var player: Node2D = arena.get_node("Player")
	player.global_position = Vector2(520, 420)
	_clear_enemies()
	await get_tree().process_frame

	var director: Node = arena.get_node("Director")
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 0
	director.try_spawn("left")
	await _wait_frames(2)
	var zombie := _latest_enemy()
	if zombie != null:
		zombie.global_position = Vector2(700, 340)
	await _capture_frames(8)

	if zombie != null and is_instance_valid(zombie):
		zombie.take_damage(GameConfig.GOBLIN_HEALTH)
	await _capture_frames(28)

	director.mana = GameConfig.MANA_MAX
	director.selected_index = 1
	director.try_spawn("right")
	await _wait_frames(2)
	var robot := _latest_enemy()
	if robot != null:
		robot.global_position = Vector2(820, 470)
		robot.take_damage(GameConfig.TANK_HEALTH)
	await _capture_frames(28)

	player.invuln_left = 0.0
	player.try_hit(player.global_position + Vector2(16, 0))
	await _capture_frames(18)

	player.invuln_left = 0.0
	player.lives = 1
	player.try_hit(player.global_position + Vector2(10, 0))
	await _capture_frames(28)
	print("captured ", _frame, " gameplay frames")


func _measure_many_splats(size: Vector2i) -> void:
	ResolutionSettings.set_resolution(size, false)
	await _wait_frames(4)
	Session.forced_floor_kind = "mud"
	Session.start_round()
	await _wait_frames(8)
	var arena := Session.current_screen()
	var layer: Node = arena.get_node("SplatLayer")
	await _wait_frames(8)
	var base_start := Time.get_ticks_usec()
	await _wait_frames(30)
	var base_ms := float(Time.get_ticks_usec() - base_start) / 1000.0 / 30.0
	var start_usec := Time.get_ticks_usec()
	for i in range(400):
		layer.add_splat("zombie" if i % 3 == 0 else ("robot" if i % 3 == 1 else "player_hit"), Vector2(70.0 + float(i % 25) * 46.0, 120.0 + float(i / 25) * 34.0))
	var add_ms := float(Time.get_ticks_usec() - start_usec) / 1000.0
	await _wait_seconds(GameConfig.SPLAT_SPLASH_TIME + 0.08)
	var frame_start := Time.get_ticks_usec()
	await _wait_frames(30)
	var frame_ms := float(Time.get_ticks_usec() - frame_start) / 1000.0 / 30.0
	print("PERF  res=", size.x, "x", size.y, " splats=", arena.splat_count(), " add_ms=", snapped(add_ms, 0.01), " baseline_frame_ms=", snapped(base_ms, 0.01), " avg_frame_ms=", snapped(frame_ms, 0.01))
	await _save_shot("combined_many_marks_%dx%d.png" % [size.x, size.y])


func _clear_enemies() -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.queue_free()


func _latest_enemy() -> Node2D:
	var enemies := get_tree().get_nodes_in_group("enemies")
	if enemies.is_empty():
		return null
	return enemies[enemies.size() - 1] as Node2D


func _capture_frames(count: int) -> void:
	for i in range(count):
		await get_tree().process_frame
		var image := ResolutionSettings.capture_image()
		image.save_png(FRAME_DIR.path_join("frame_%04d.png" % _frame))
		_frame += 1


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
