extends Node

## Checks for corridor walls, Overlord barriers, anti-spam tuning, gem countdowns, and round pacing.
## Run: godot --headless --path . res://tests/tactics_test.tscn

const PLAYER_DEV := 0
const DIRECTOR_DEV := 1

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
	print("=== Maze of Mayhem tactics and pacing tests ===")
	await _wait_frames(2)
	_test_layout_geometry()
	await _test_corridor_round_and_collision()
	await _test_enemy_steers_around_walls()
	await _test_wall_building_removed()
	await _test_anti_spam_and_horde()
	await _test_gem_countdown_pressure()
	await _test_round_pacing()
	await _test_champion_hurt_clips()
	await _test_champion_shot_clips()
	await _test_zombie_spawn_clips()
	await _test_demon_spawn_clips()
	await _test_overlord_power_clips()
	await _test_intro_clips()
	print("=== Results: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _test_layout_geometry() -> void:
	_check(GameConfig.WALL_LAYOUTS.size() >= 6, "open layouts plus at least three denser mazes are available")
	_check(WallLayout.rects_for("cross_halls").size() > WallLayout.rects_for("pillars").size(), "cross_halls is denser than the open pillars layout")
	_check(WallLayout.rects_for("ring_maze").size() > WallLayout.rects_for("l_corridors").size(), "ring_maze is denser than the open L corridors")
	_check(WallLayout.rects_for("offset_lanes").size() >= WallLayout.rects_for("central_block").size(), "offset_lanes adds more walls than the central block")
	for kind in GameConfig.WALL_LAYOUTS:
		_check(WallLayout.rects_for(kind).size() >= 4, "%s has several colour-block walls" % kind)
		_check(WallLayout.layout_is_symmetric(kind), "%s is symmetrical" % kind)
		_check(WallLayout.layout_is_loopable(kind), "%s stays loopable with no dead ends" % kind)
		WallLayout.set_layout(kind)
		_check(not WallLayout.circle_hits_blocker(GameConfig.PLAYER_SPAWN, GameConfig.PLAYER_RADIUS + 4.0, false), "%s leaves the Champion start clear of walls" % kind)


func _test_corridor_round_and_collision() -> void:
	Session.forced_wall_layout = "pillars"
	Session.forced_floor_kind = "lava"
	await _start_standard_round()
	var arena := _arena()
	_check(arena.wall_layout == "pillars", "forced pillars layout is used for the round")
	_check(arena.get_node_or_null("CorridorWalls") != null, "corridor walls node is present")
	_check(get_tree().get_nodes_in_group("arena_walls").size() == WallLayout.rects_for("pillars").size(), "each pillar is a colour-block wall")
	var wall: Node = get_tree().get_nodes_in_group("arena_walls")[0]
	_check(wall.has_method("world_rect"), "walls expose their colour-block rect")
	_check(wall.get_script() != null, "walls are drawn in script rather than from a new sprite")

	var player := _player()
	var pillar: Rect2 = WallLayout.wall_rects[0]
	player.global_position = Vector2(pillar.position.x - 28.0, pillar.position.y + pillar.size.y * 0.5)
	var start_x := player.global_position.x
	await _set_axis(PLAYER_DEV, JOY_AXIS_LEFT_X, 1.0)
	await _wait_physics(18)
	await _set_axis(PLAYER_DEV, JOY_AXIS_LEFT_X, 0.0)
	_check(player.global_position.x < pillar.position.x + 4.0, "Champion cannot walk through a corridor wall")
	_check(player.global_position.x >= start_x - 2.0, "Champion still moved toward the wall")

	player.global_position = Vector2(pillar.position.x - 40.0, pillar.position.y + pillar.size.y * 0.5)
	arena.spawn_bullet(player.global_position, Vector2.RIGHT)
	await _wait_physics(16)
	var bullets_alive := 0
	for node in arena.get_node("Bullets").get_children():
		if is_instance_valid(node):
			bullets_alive += 1
	_check(bullets_alive == 0, "Champion shots stop on corridor walls")

	for node in get_tree().get_nodes_in_group("objectives"):
		var gem := node as Node2D
		_check(not WallLayout.circle_hits_blocker(gem.global_position, GameConfig.OBJECTIVE_RADIUS + 4.0, false), "spawned gem is not trapped in a wall")
	for node in get_tree().get_nodes_in_group("powerups"):
		_check(not WallLayout.circle_hits_blocker((node as Node2D).global_position, GameConfig.POWERUP_RADIUS + 4.0, false), "power-up is not trapped in a wall")

	_check(is_equal_approx(GameConfig.GEM_MOVE_CHANCE, 0.0), "moving gems are turned off")
	arena.force_next_wave_for_test(1, true)
	var mover: Node2D = null
	for node in get_tree().get_nodes_in_group("objectives"):
		if node.has_method("is_moving") and node.is_moving():
			mover = node
	_check(mover == null, "a forced wave still leaves every gem static")
	_check(not PickupPlacer.choose_moving_gem(), "the moving-gem roll stays off")

	var director := _director()
	director.mana = GameConfig.MANA_MAX
	_check(director.try_spawn("left"), "Zombie can still spawn with walls in the arena")
	var spawned := _latest_enemy()
	_check(spawned != null and not WallLayout.circle_hits_blocker(spawned.global_position, GameConfig.GOBLIN_RADIUS, false), "spawned Zombie is not trapped in a wall")

	Session.forced_wall_layout = ""
	Session.forced_floor_kind = ""


func _test_enemy_steers_around_walls() -> void:
	Session.forced_wall_layout = "pillars"
	await _start_standard_round()
	var player := _player()
	var director := _director()
	var pillar: Rect2 = WallLayout.wall_rects[1]
	player.global_position = Vector2(pillar.end.x + 70.0, pillar.position.y + pillar.size.y * 0.5)
	director.mana = GameConfig.MANA_MAX
	director.try_spawn("left")
	var zombie := _latest_enemy()
	_check(zombie != null, "steering test spawned a Zombie")
	if zombie != null:
		zombie.global_position = Vector2(pillar.position.x - 50.0, pillar.position.y + pillar.size.y * 0.5)
		var start_dist := zombie.global_position.distance_to(player.global_position)
		await _wait_seconds(1.15)
		_check(is_instance_valid(zombie), "Zombie stays alive while steering")
		if is_instance_valid(zombie):
			_check(not WallLayout.circle_hits_blocker(zombie.global_position, GameConfig.GOBLIN_RADIUS - 1.0, false), "Zombie does not remain stuck inside a wall")
			_check(zombie.global_position.distance_to(player.global_position) < start_dist - 12.0, "Zombie steers around the wall toward the Champion")

	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.queue_free()
	await _wait_physics(2)
	director.mana = GameConfig.MANA_MAX
	director.selected_index = 1
	director.try_spawn("right")
	var robot := _latest_enemy()
	_check(robot != null, "steering test spawned a Robot")
	if robot != null:
		robot.global_position = Vector2(pillar.position.x - 56.0, pillar.position.y + pillar.size.y * 0.5)
		var gem := _nearest_objective(player.global_position)
		if gem != null:
			gem.global_position = Vector2(pillar.end.x + 80.0, pillar.position.y + pillar.size.y * 0.5)
			if gem.get("countdown_active") != null:
				gem.countdown_active = false
			if gem.get("moving") != null:
				gem.moving = false
		var robot_start := robot.global_position.distance_to(gem.global_position) if gem != null else 0.0
		await _wait_seconds(1.4)
		if is_instance_valid(robot) and gem != null:
			_check(not WallLayout.circle_hits_blocker(robot.global_position, GameConfig.TANK_RADIUS - 2.0, false), "Robot does not remain stuck inside a wall")
			_check(robot.global_position.distance_to(gem.global_position) < robot_start - 8.0 or robot.is_sitting_on_pickup(), "Robot steers around the wall toward the gem")
	Session.forced_wall_layout = ""


func _test_wall_building_removed() -> void:
	await _start_standard_round()
	var director := _director()
	director.mana = GameConfig.MANA_MAX
	var mana_before: float = director.mana
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_X)
	await _wait_frames(3)
	_check(get_tree().get_nodes_in_group("overlord_barriers").is_empty(), "X does not place a wall")
	_check(is_equal_approx(director.mana, mana_before), "X does not spend mana")
	_check(not director.try_place_barrier("top"), "wall placement stays disabled")
	await _tap_key(KEY_X)
	await _wait_frames(2)
	_check(get_tree().get_nodes_in_group("overlord_barriers").is_empty(), "keyboard X does not place a wall")


func _test_anti_spam_and_horde() -> void:
	_check(is_equal_approx(GameConfig.GOBLIN_MANA_COST, 1.0), "a Zombie cluster costs 1 mana block")
	_check(is_equal_approx(GameConfig.TANK_MANA_COST, 3.0), "a Robot costs 3 mana blocks")
	_check(is_equal_approx(GameConfig.MANA_START, 2.0), "Overlord starts with 2 mana blocks")
	_check(is_equal_approx(GameConfig.MANA_RECHARGE_PER_SEC, 0.5), "mana refills about one block every 2 seconds")
	_check(GameConfig.MANA_BLOCKS == 5, "mana is shown as 5 discrete blocks")

	await _start_standard_round()
	var director := _director()
	director.mana = GameConfig.MANA_MAX
	for i in range(4):
		director.mana = GameConfig.MANA_MAX
		_check(director.try_spawn("top" if i % 2 == 0 else "bottom"), "normal spawn %d succeeds while mana remains" % (i + 1))
	_check(get_tree().get_nodes_in_group("enemies").size() > 7, "A/B spawns continue well past 7 enemies when mana allows")
	director.mana = 0.0
	_check(not director.try_spawn("left"), "normal spawn is still refused when mana is empty")
	_check(director.last_fail_reason == "Not enough mana", "empty mana remains the spawn limit")

	var abilities := _abilities()
	abilities.fill_ultimate()
	_check(abilities.try_use("horde"), "D-pad horde still works as the ultimate burst")
	await _wait_seconds(GameConfig.HORDE_ARRIVAL_TIME + 0.15)
	_check(get_tree().get_nodes_in_group("enemies").size() >= 4 * GameConfig.ZOMBIE_GROUP_COUNT + GameConfig.HORDE_COUNT, "horde still delivers the 10-Zombie burst")


func _test_gem_countdown_pressure() -> void:
	Session.forced_wall_layout = "pillars"
	await _start_standard_round()
	var player := _player()
	player.global_position = Vector2(640, 500)
	var gem := _nearest_objective(player.global_position)
	_check(gem != null, "opening gem is present for the countdown")
	if gem != null:
		gem.global_position = Vector2(180, 200)
		if gem.get("moving") != null:
			gem.moving = false
	_check(gem.has_method("countdown_ratio"), "gem exposes a countdown ring")
	_check(gem.countdown_max >= GameConfig.GEM_COUNTDOWN_MIN and gem.countdown_max <= GameConfig.GEM_COUNTDOWN_MAX, "gem countdown sits between 12 and 15 seconds")
	_check(gem.countdown_ratio() > 0.9, "new gem countdown starts nearly full")
	var start_ratio: float = gem.countdown_ratio()
	await _wait_seconds(0.4)
	_check(gem.countdown_ratio() < start_ratio, "countdown ring shrinks over time")

	player.invuln_left = 0.0
	var lives_before: int = player.lives
	var old_pos: Vector2 = gem.global_position
	gem.countdown_left = 0.05
	await _wait_seconds(0.12)
	_check(player.lives == lives_before - 1, "expired gem costs the Champion a heart")
	_check(_arena().splat_layer.splats_of_kind("player_hit").size() >= 1, "expired gem leaves a blood splat")
	var moved := _nearest_objective(player.global_position)
	_check(moved != null, "expired gem relocates instead of vanishing")
	if moved != null:
		_check(moved.global_position.distance_to(old_pos) > 1.0, "relocated gem appears at a new valid spot")
		_check(not WallLayout.circle_hits_blocker(moved.global_position, GameConfig.OBJECTIVE_RADIUS + 4.0, false), "relocated gem is not trapped in a wall")
		_check(PickupPlacer.playable_rect().has_point(moved.global_position), "relocated gem stays inside the playable arena")
		_check(moved.countdown_ratio() > 0.9, "relocated gem starts a fresh countdown")
	Session.forced_wall_layout = ""

	for i in range(GameConfig.OBJECTIVE_COUNT):
		_arena().on_objective_collected()
	_check(_arena().round_over, "collecting every gem still wins the round")
	_check(player.is_win_invulnerable(), "Champion is win-invulnerable before a late countdown")
	var lives_won: int = player.lives
	player.invuln_left = 0.0
	player.try_hit(player.global_position)
	_check(player.lives == lives_won, "win invulnerability still blocks a heart loss")


func _test_round_pacing() -> void:
	_check(GameConfig.OBJECTIVE_COUNT == 5, "round objective is 5 gems")
	_check(GameConfig.PLAYER_LIVES == 5, "Champion starts with 5 hearts")
	_check(GameConfig.ULTIMATE_FILL_TIME >= 25.0 and GameConfig.ULTIMATE_FILL_TIME <= 30.0, "ultimate bar stays around 25-30 seconds")
	_check(GameConfig.GEM_COUNTDOWN_MIN >= 12.0 and GameConfig.GEM_COUNTDOWN_MAX <= 15.0, "gem countdown stays in the 12-15 second band")

	Session.set_match_mode(Session.MODE_SINGLE)
	await _goto_title()
	var title := Session.current_screen()
	_check(title.get_node("PlayerCard/MoveHint").text.contains("5"), "title Champion hint asks for 5 pickups")
	_check(not title.get_node("DirectorCard/SpawnHint").text.contains("X Wall") and not title.get_node("DirectorCard/SpawnHint").text.contains("X Barrier"), "title Overlord hint no longer shows wall building")
	_check(not title.get_node("KeyboardHint").text.contains("X Wall") and not title.get_node("KeyboardHint").text.contains("X Barrier"), "title keyboard hint no longer includes wall building")

	await _start_standard_round()
	_check(_player().lives == 5, "live round starts the Champion on 5 hearts")
	_check(_arena().objectives_total == 5, "live round needs 5 gems")
	_check(_arena().get_node_or_null("HUD/Root/Lives") == null, "HUD no longer shows a Lives label")
	_check(_arena().get_node_or_null("HUD/Root/Objectives") == null, "HUD no longer shows an Objectives label")
	_check(_arena().get_node("HUD/Root/Gems").text == "GEMS", "HUD shows the Gems label")
	_check(_arena().get_node_or_null("HUD/Root/GemSlot0") != null, "HUD shows gem slots")
	_check(_arena().get_node_or_null("HUD/Root/GemSlot4") != null, "HUD shows five gem slots")
	_check(_player().get_node_or_null("ChampionHearts") != null, "Champion hearts sit under the feet")
	var gem := _nearest_objective(_player().global_position)
	if gem != null:
		_check(gem.global_position.distance_to(_player().global_position) >= GameConfig.PICKUP_PLAYER_CLEARANCE, "opening gem stays clear of the Champion")
		_check(gem.global_position.distance_to(GameConfig.PLAYER_SPAWN) > 160.0, "opening gem is a meaningful push from the start")


func _test_champion_hurt_clips() -> void:
	_check(GameConfig.CHAMPION_HURT_CLIPS.size() == 5, "there are five Champion hurt clips")
	for path in GameConfig.CHAMPION_HURT_CLIPS:
		_check(ResourceLoader.exists(path), "%s exists" % path)
		var stream: AudioStream = load(path)
		_check(stream != null, "%s loads as audio" % path)

	await _start_standard_round()
	var player := _player()
	player.invuln_left = 0.0
	player.try_hit(player.global_position + Vector2(10, 0))
	_check(player.last_hurt_clip_path in GameConfig.CHAMPION_HURT_CLIPS, "taking damage selects a clip from the hurt pool")
	_check(player.last_hurt_clip_index >= 0 and player.last_hurt_clip_index < 5, "hurt clip index stays inside the pool")
	var first_index: int = player.last_hurt_clip_index
	await _wait_seconds(GameConfig.PLAYER_INVULN_TIME + 0.08)
	player.try_hit(player.global_position + Vector2(10, 0))
	_check(player.last_hurt_clip_path in GameConfig.CHAMPION_HURT_CLIPS, "a second hit still selects a pool clip")
	_check(player.last_hurt_clip_index != first_index, "the same hurt clip is not played twice in a row")


func _test_champion_shot_clips() -> void:
	_check(GameConfig.CHAMPION_SHOT_CLIPS.size() == 7, "Champion shots use seven crossbow takes")
	_check(is_equal_approx(GameConfig.CHAMPION_SHOT_DB, -8.0), "crossbow shots play at a moderate -8 dB")
	_check(GameConfig.CHAMPION_SHOT_PLAYER_COUNT == 2, "crossbow shots allow at most two overlapping voices")
	_check(not ResourceLoader.exists("res://assets/audio/champion_shot_01.wav"), "old Champion shot clip is gone")
	for path in GameConfig.CHAMPION_SHOT_CLIPS:
		_check(ResourceLoader.exists(path), "%s exists" % path)
		var stream: AudioStream = load(path)
		_check(stream != null, "%s loads as audio" % path)

	await _start_standard_round()
	var player := _player()
	_check(player.get_node_or_null("ShotPlayer0") != null, "Champion keeps the shot-sound hook")
	_check(player.get_node_or_null("ShotPlayer1") != null, "Champion shot pool has two overlapping players")
	_check(player.get_node_or_null("ShotPlayer2") == null, "Champion shot pool does not keep a third voice")
	await _set_axis(PLAYER_DEV, JOY_AXIS_RIGHT_X, 1.0)
	await _wait_physics(2)
	await _set_axis(PLAYER_DEV, JOY_AXIS_RIGHT_X, 0.0)
	_check(player.last_shot_clip_path in GameConfig.CHAMPION_SHOT_CLIPS, "firing selects a crossbow take")
	_check(player.last_shot_clip_index >= 0 and player.last_shot_clip_index < 7, "shot clip index stays inside the pool")
	var first_index: int = player.last_shot_clip_index
	var shot_playing := false
	var shot_db := 0.0
	var shot_pitch := 1.0
	for child in player.get_children():
		if child is AudioStreamPlayer and String(child.name).begins_with("ShotPlayer") and (child as AudioStreamPlayer).playing:
			shot_playing = true
			shot_db = (child as AudioStreamPlayer).volume_db
			shot_pitch = (child as AudioStreamPlayer).pitch_scale
	_check(shot_playing, "Champion shots play a crossbow sound")
	_check(is_equal_approx(shot_db, GameConfig.CHAMPION_SHOT_DB), "a shot uses the moderate crossbow level")
	_check(shot_pitch >= 1.0 - GameConfig.CHAMPION_SHOT_PITCH - 0.001 and shot_pitch <= 1.0 + GameConfig.CHAMPION_SHOT_PITCH + 0.001, "a shot uses a slight random pitch")
	var arena := Session.current_screen()
	var bullets: Array = []
	if arena != null and arena.has_node("Bullets"):
		bullets = arena.get_node("Bullets").get_children()
	_check(bullets.size() > 0, "a shot still spawns a bolt")
	if bullets.size() > 0:
		var bolt := bullets[bullets.size() - 1] as Node2D
		# Two physics frames of travel stay well under the old muzzle offset.
		_check(bolt.global_position.distance_to(player.global_position) < 28.0, "bolts spawn from the Champion centre")
		_check(absf(bolt.rotation - Vector2.RIGHT.angle()) < 0.05, "bolts stay rotated to their travel direction")
	await _wait_seconds(1.0 / GameConfig.PLAYER_FIRE_RATE + 0.02)
	await _set_axis(PLAYER_DEV, JOY_AXIS_RIGHT_X, 1.0)
	await _wait_physics(2)
	await _set_axis(PLAYER_DEV, JOY_AXIS_RIGHT_X, 0.0)
	_check(player.last_shot_clip_index != first_index, "the same crossbow take is not played twice in a row")


func _test_zombie_spawn_clips() -> void:
	_check(GameConfig.ZOMBIE_SPAWN_CLIPS.size() == 6, "there are six Zombie spawn clips")
	for path in GameConfig.ZOMBIE_SPAWN_CLIPS:
		_check(ResourceLoader.exists(path), "%s exists" % path)
		var stream: AudioStream = load(path)
		_check(stream != null, "%s loads as audio" % path)

	await _start_standard_round()
	var director := _director()
	_check(director.get_node_or_null("ZombieSpawnPlayer0") != null, "Overlord has a pool of Zombie spawn audio players")
	_check(director.get_node_or_null("ZombieSpawnPlayer5") != null, "Zombie spawn pool has six overlapping players")
	_check(GameConfig.ZOMBIE_SPAWN_PLAYER_COUNT >= GameConfig.HORDE_SPAWN_SFX_COUNT_MAX, "Zombie spawn pool can overlap a full horde voice burst")
	_check(GameConfig.HORDE_SPAWN_SFX_COUNT_MIN == 5 and GameConfig.HORDE_SPAWN_SFX_COUNT_MAX == 6, "horde spawn voices are tuned to 5 or 6")
	director.mana = GameConfig.MANA_MAX
	var plays_before_group: int = director.zombie_spawn_sfx_plays
	_check(director.try_spawn_type("top", 0), "Zombie spawn succeeds for the audio check")
	_check(director.zombie_spawn_sfx_plays == plays_before_group + 1, "a three-Zombie press plays one spawn clip")
	_check(director.last_zombie_spawn_clip_path in GameConfig.ZOMBIE_SPAWN_CLIPS, "spawning a Zombie selects a clip from the pool")
	_check(director.last_zombie_spawn_clip_index >= 0 and director.last_zombie_spawn_clip_index < 6, "Zombie spawn clip index stays inside the pool")
	var first_index: int = director.last_zombie_spawn_clip_index
	director.mana = GameConfig.MANA_MAX
	_check(director.try_spawn_type("bottom", 0), "second Zombie spawn succeeds for the audio check")
	_check(director.last_zombie_spawn_clip_index != first_index, "the same Zombie spawn clip is not played twice in a row")
	var plays_before_robot: int = director.zombie_spawn_sfx_plays
	director.mana = GameConfig.MANA_MAX
	_check(director.try_spawn_type("left", 1), "Robot spawn still works")
	_check(director.zombie_spawn_sfx_plays == plays_before_robot, "Robot spawn does not play a Zombie spawn clip")

	var abilities := _abilities()
	var plays_before_horde: int = director.zombie_spawn_sfx_plays
	abilities.fill_ultimate()
	_check(abilities.try_use("horde"), "horde can start for the spawn-audio cap check")
	await _wait_seconds(GameConfig.HORDE_ARRIVAL_TIME + GameConfig.HORDE_SPAWN_SFX_GAP * float(GameConfig.HORDE_SPAWN_SFX_COUNT_MAX) + 0.12)
	var horde_plays: int = director.zombie_spawn_sfx_plays - plays_before_horde
	_check(horde_plays >= GameConfig.HORDE_SPAWN_SFX_COUNT_MIN and horde_plays <= GameConfig.HORDE_SPAWN_SFX_COUNT_MAX, "horde plays 5-6 staggered Zombie spawn clips")
	_check(get_tree().get_nodes_in_group("enemies").size() >= 10, "horde still drops the full Zombie burst")


func _test_demon_spawn_clips() -> void:
	_check(GameConfig.DEMON_SPAWN_CLIPS.size() == 4, "there are four Demon spawn clips")
	_check(not ResourceLoader.exists("res://assets/audio/robot_spawn_01.wav"), "old Robot spawn clip is gone")
	for path in GameConfig.DEMON_SPAWN_CLIPS:
		_check(ResourceLoader.exists(path), "%s exists" % path)
		var stream: AudioStream = load(path)
		_check(stream != null, "%s loads as audio" % path)

	await _start_standard_round()
	var director := _director()
	_check(director.get_node_or_null("DemonSpawnPlayer0") != null, "Overlord has a pool of Demon spawn audio players")
	_check(director.get_node_or_null("DemonSpawnPlayer2") != null, "Demon spawn pool has three overlapping players")
	director.mana = GameConfig.MANA_MAX
	_check(director.try_spawn_type("right", 1), "Demon spawn succeeds for the audio check")
	_check(director.last_demon_spawn_clip_path in GameConfig.DEMON_SPAWN_CLIPS, "spawning a Demon selects a clip from the pool")
	_check(director.last_demon_spawn_clip_index >= 0 and director.last_demon_spawn_clip_index < 4, "Demon spawn clip index stays inside the pool")
	var first_index: int = director.last_demon_spawn_clip_index
	director.mana = GameConfig.MANA_MAX
	_check(director.try_spawn_type("left", 1), "second Demon spawn succeeds for the audio check")
	_check(director.last_demon_spawn_clip_index != first_index, "the same Demon spawn clip is not played twice in a row")
	var zombie_plays_before: int = director.zombie_spawn_sfx_plays
	director.mana = GameConfig.MANA_MAX
	_check(director.try_spawn_type("top", 0), "Zombie spawn still works after Demon audio")
	_check(director.zombie_spawn_sfx_plays == zombie_plays_before + 1, "Zombie spawn still plays its own clip")
	_check(director.demon_spawn_sfx_plays == 2, "Demon spawn audio played once per Demon")


func _test_overlord_power_clips() -> void:
	_check(ResourceLoader.exists("res://assets/audio/power_freeze.wav"), "unused freeze voice stays in the repo")
	_check(ResourceLoader.exists("res://assets/audio/power_lightning.wav"), "unused lightning voice stays in the repo")
	_check(ResourceLoader.exists(GameConfig.POWER_BARRIER_SFX), "unused barrier voice stays in the repo")
	var clips := {
		"fire": GameConfig.POWER_FIRE_SFX,
		"horde": GameConfig.POWER_HORDE_SFX,
	}
	for key in clips.keys():
		var path: String = clips[key]
		_check(ResourceLoader.exists(path), "%s exists" % path)
		var stream: AudioStream = load(path)
		_check(stream != null, "%s loads as audio" % path)

	await _start_standard_round()
	var abilities := _abilities()
	var director := _director()
	director.mana = GameConfig.MANA_MAX
	abilities.fill_ultimate()
	_check(abilities.try_use("flame"), "Fire strip can be triggered for the power-audio check")
	_check(abilities.last_power_sfx_path == GameConfig.POWER_FIRE_SFX, "Fire strip maps to power_fire.wav")

	abilities.fill_ultimate()
	_check(abilities.try_use("horde"), "Horde can be triggered for the power-audio check")
	_check(abilities.last_power_sfx_path == GameConfig.POWER_HORDE_SFX, "Horde maps to power_horde.wav")


func _test_intro_clips() -> void:
	_check(IntroAudio.INTRO_CLIPS.size() == 4, "there are four Maze of Mayhem intro clips")
	for path in IntroAudio.INTRO_CLIPS:
		_check(ResourceLoader.exists(path), "%s exists" % path)
		var stream: AudioStream = load(path)
		_check(stream != null, "%s loads as audio" % path)

	IntroAudio.play_intro()
	_check(IntroAudio.last_intro_path in IntroAudio.INTRO_CLIPS, "intro selector picks a clip from the pool")
	var first_index: int = IntroAudio.last_intro_index
	IntroAudio.play_intro()
	_check(IntroAudio.last_intro_path in IntroAudio.INTRO_CLIPS, "a second intro still picks from the pool")
	_check(IntroAudio.last_intro_index != first_index, "the same intro clip is not chosen twice in a row")
	_check(IntroAudio.is_playing(), "starting a new intro leaves one clip playing")
	IntroAudio.play_intro()
	_check(IntroAudio.is_playing(), "a replacement intro stops the previous clip and starts the new one")
	IntroAudio.stop_intro()
	_check(not IntroAudio.is_playing(), "intro playback can be stopped cleanly")

	await _goto_title()
	_check(IntroAudio.is_playing(), "returning to the title screen plays an intro")
	_check(not IntroAudio.is_music_playing(), "title music waits until the voice intro finishes")
	_check(ResourceLoader.exists(GameConfig.TITLE_MUSIC_PATH), "title music file exists")
	var title_stream: AudioStream = load(GameConfig.TITLE_MUSIC_PATH)
	_check(title_stream != null, "title music loads as audio")
	_check(is_equal_approx(GameConfig.TITLE_MUSIC_DB, -5.0), "title music starts around -5 dB")
	var intro_wait := 0.0
	while IntroAudio.is_playing() and intro_wait < 8.0:
		await _wait_seconds(0.1)
		intro_wait += 0.1
	await _wait_frames(2)
	_check(IntroAudio.is_music_playing(), "title music starts after the voice intro finishes")
	_check(IntroAudio.music_started_after_intro, "title music is ordered after the intro")
	_check(not IntroAudio.music_is_looping(), "title music does not loop")
	var music_plays: int = IntroAudio.music_play_count
	ResolutionSettings.cycle(1)
	Session.cycle_match_mode()
	await _wait_frames(3)
	_check(IntroAudio.music_play_count == music_plays, "resolution or mode changes do not restart title music")
	_check(IntroAudio.is_music_playing(), "title music keeps playing after a resolution or mode change")
	ResolutionSettings.set_resolution(ResolutionSettings.DEFAULT_SIZE, false)
	Session.set_match_mode(Session.MODE_SINGLE)
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_B)
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_START)
	await _wait_frames(6)
	_check(_current_scene_name() == "Arena", "starting a round leaves the title screen")
	_check(not IntroAudio.is_playing(), "leaving the title screen stops the intro")
	await _wait_seconds(GameConfig.TITLE_MUSIC_FADE + 0.08)
	_check(not IntroAudio.is_music_playing(), "leaving the title screen stops the title music")
	_check(IntroAudio.music_play_count == music_plays, "title music played once for that title visit")
	_check(GameConfig.ROUND_START_CLIPS.size() == 3, "there are three round-start Begin clips")
	for path in GameConfig.ROUND_START_CLIPS:
		_check(ResourceLoader.exists(path), "%s exists" % path)
		var begin_stream: AudioStream = load(path)
		_check(begin_stream != null, "%s loads as audio" % path)
	await _wait_frames(2)
	_check(_arena().round_start_sfx_plays == 1, "exactly one Begin clip plays as the round starts")
	_check(_arena().last_round_start_clip_path in GameConfig.ROUND_START_CLIPS, "the round-start clip comes from the owner list")
	var first_begin: int = Session.last_round_begin_index
	await _start_standard_round()
	await _wait_frames(2)
	_check(_arena().round_start_sfx_plays == 1, "the next round also plays exactly one Begin clip")
	_check(Session.last_round_begin_index != first_begin, "the same Begin clip is not played twice in a row")


func _start_standard_round() -> void:
	Session.set_match_mode(Session.MODE_SINGLE)
	await _goto_title()
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_A)
	await _tap_joy(DIRECTOR_DEV, JOY_BUTTON_B)
	await _tap_joy(PLAYER_DEV, JOY_BUTTON_START)
	await _wait_frames(6)
	_check(_current_scene_name() == "Arena", "standard round helper reaches Arena")


func _goto_title() -> void:
	get_tree().paused = false
	Session.round_active = false
	Session.reset_roles()
	Session._clear_disconnect_pause()
	Session.forced_champion_device = -1
	var game_root := get_tree().get_first_node_in_group("game_root")
	if game_root != null:
		game_root.show_title()
	await _wait_frames(4)
	await _release_all()


func _tap_joy(device: int, button: JoyButton) -> void:
	_joy_button(device, button, true)
	await _wait_frames(3)
	_joy_button(device, button, false)
	await _wait_frames(3)


func _tap_key(physical_keycode: Key) -> void:
	var down := InputEventKey.new()
	down.physical_keycode = physical_keycode
	down.pressed = true
	Input.parse_input_event(down)
	await _wait_frames(3)
	var up := InputEventKey.new()
	up.physical_keycode = physical_keycode
	up.pressed = false
	Input.parse_input_event(up)
	await _wait_frames(3)


func _point_overlord(x: float, y: float) -> void:
	var event_x := InputEventJoypadMotion.new()
	event_x.device = DIRECTOR_DEV
	event_x.axis = JOY_AXIS_LEFT_X
	event_x.axis_value = x
	Input.parse_input_event(event_x)
	var event_y := InputEventJoypadMotion.new()
	event_y.device = DIRECTOR_DEV
	event_y.axis = JOY_AXIS_LEFT_Y
	event_y.axis_value = y
	Input.parse_input_event(event_y)
	await _wait_frames(3)


func _set_axis(device: int, axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	await _wait_frames(2)


func _joy_button(device: int, button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)


func _release_all() -> void:
	for device in [PLAYER_DEV, DIRECTOR_DEV]:
		for button in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
			_joy_button(device, button, false)
		for axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]:
			var event := InputEventJoypadMotion.new()
			event.device = device
			event.axis = axis
			event.axis_value = 0.0
			Input.parse_input_event(event)
	await _wait_frames(2)


func _wait_frames(count: int) -> void:
	for i in range(count):
		await get_tree().process_frame


func _wait_physics(count: int) -> void:
	for i in range(count):
		await get_tree().physics_frame


func _wait_seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _current_scene_name() -> String:
	var screen := Session.current_screen()
	if screen == null:
		return ""
	return String(screen.name)


func _arena() -> Node:
	return Session.current_screen()


func _player() -> CharacterBody2D:
	return Session.current_screen().get_node("Player")


func _director() -> Node:
	return Session.current_screen().get_node("Director")


func _abilities() -> Node:
	return Session.current_screen().get_node("OverlordAbilities")


func _latest_enemy() -> Node2D:
	var enemies := get_tree().get_nodes_in_group("enemies")
	if enemies.is_empty():
		return null
	return enemies[enemies.size() - 1] as Node2D


func _nearest_objective(from: Vector2) -> Node2D:
	var best: Node2D = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group("objectives"):
		if node.has_method("is_collected") and node.is_collected():
			continue
		var d := from.distance_to((node as Node2D).global_position)
		if d < best_d:
			best_d = d
			best = node
	return best


func _check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS  ", label)
	else:
		_failed += 1
		print("FAIL  ", label)
