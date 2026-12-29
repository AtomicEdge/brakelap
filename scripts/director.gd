extends Node

## Overlord role: left stick or D-pad aims a marker around the arena edge.
## A drops a Zombie cluster, B drops a Robot, X builds the previewed wall.

signal mana_changed(mana: float, mana_max: float)
signal selection_changed(index: int)
signal spawn_failed(reason: String)
signal enemy_spawned(enemy: Node)

const SPAWN_DIRS: PackedStringArray = [
	"top", "top_right", "right", "bottom_right", "bottom", "bottom_left", "left", "top_left"
]

var mana: float = GameConfig.MANA_START
var selected_index: int = 0
var fail_feedback_left: float = 0.0
var last_fail_reason: String = ""
var pointed_dir: String = "top"
var aim_angle: float = -PI * 0.5
var aim_position: Vector2 = Vector2(640.0, 124.0)
var preview_rect: Rect2 = Rect2()
var preview_available := false
var preview_reason: String = ""
var last_zombie_spawn_clip_index: int = -1
var last_zombie_spawn_clip_path: String = ""
var zombie_spawn_sfx_plays: int = 0
var last_robot_spawn_clip_index: int = -1
var last_robot_spawn_clip_path: String = ""
var robot_spawn_sfx_plays: int = 0
var last_barrier_sfx_path: String = ""
var _barrier_player: AudioStreamPlayer = null
var _arena: Node = null
var _zombie_spawn_players: Array[AudioStreamPlayer] = []
var _zombie_spawn_player_index: int = 0
var _robot_spawn_players: Array[AudioStreamPlayer] = []
var _robot_spawn_player_index: int = 0
var _horde_sfx_left: int = 0
var _horde_sfx_timer: float = 0.0


func setup(arena: Node) -> void:
	_arena = arena
	mana = GameConfig.MANA_START
	selected_index = 0
	pointed_dir = "top"
	aim_angle = -PI * 0.5
	aim_position = point_on_perimeter(aim_angle)
	preview_rect = Rect2()
	preview_available = false
	preview_reason = ""
	last_zombie_spawn_clip_index = -1
	last_zombie_spawn_clip_path = ""
	zombie_spawn_sfx_plays = 0
	last_robot_spawn_clip_index = -1
	last_robot_spawn_clip_path = ""
	robot_spawn_sfx_plays = 0
	_horde_sfx_left = 0
	_horde_sfx_timer = 0.0
	_ensure_zombie_spawn_players()
	_ensure_robot_spawn_players()
	mana_changed.emit(mana, GameConfig.MANA_MAX)
	selection_changed.emit(selected_index)


func _process(delta: float) -> void:
	if fail_feedback_left > 0.0:
		fail_feedback_left = maxf(fail_feedback_left - delta, 0.0)
	_tick_horde_spawn_sfx(delta)
	var before := mana
	mana = minf(GameConfig.MANA_MAX, mana + GameConfig.MANA_RECHARGE_PER_SEC * delta)
	if not is_equal_approx(before, mana):
		mana_changed.emit(mana, GameConfig.MANA_MAX)

	var device := Session.director_device
	_update_aim(device)
	_refresh_barrier_preview()

	if PadInput.director_just_pressed(device, JOY_BUTTON_A):
		selected_index = 0
		try_spawn_at_marker(0)
	elif PadInput.director_just_pressed(device, JOY_BUTTON_B):
		selected_index = 1
		try_spawn_at_marker(1)
	elif PadInput.director_just_pressed(device, JOY_BUTTON_X):
		try_place_barrier_at_marker()


func cycle_selection(step: int) -> void:
	var count := EnemyCatalog.type_count()
	if count <= 0:
		return
	selected_index = posmod(selected_index + step, count)
	selection_changed.emit(selected_index)


func selected_cost() -> float:
	return EnemyCatalog.mana_cost(selected_index)


func selected_name() -> String:
	return EnemyCatalog.display_name(selected_index)


func try_spawn(edge: String) -> bool:
	if edge != "":
		aim_at_named_edge(edge)
	return try_spawn_at_marker(selected_index)


func try_spawn_at_marker(type_index: int) -> bool:
	return try_spawn_type("", type_index)


func try_place_barrier(edge: String) -> bool:
	if edge != "":
		aim_at_named_edge(edge)
	return try_place_barrier_at_marker()


func try_place_barrier_at_marker() -> bool:
	if _arena == null:
		return false
	_refresh_barrier_preview()
	if mana + 0.001 < GameConfig.BARRIER_MANA_COST:
		last_fail_reason = "Not enough mana"
		fail_feedback_left = GameConfig.MANA_FAIL_FEEDBACK_TIME
		spawn_failed.emit(last_fail_reason)
		return false
	var active := 0
	if _arena.has_method("active_barrier_count"):
		active = int(_arena.active_barrier_count())
	if active >= GameConfig.BARRIER_MAX_ACTIVE:
		last_fail_reason = "Two barriers already up"
		fail_feedback_left = GameConfig.MANA_FAIL_FEEDBACK_TIME
		spawn_failed.emit(last_fail_reason)
		return false
	var rect := preview_rect
	if rect.size.x < 4.0 or rect.size.y < 4.0:
		last_fail_reason = "No room for a barrier"
		fail_feedback_left = GameConfig.MANA_FAIL_FEEDBACK_TIME
		spawn_failed.emit(last_fail_reason)
		return false
	mana -= GameConfig.BARRIER_MANA_COST
	mana_changed.emit(mana, GameConfig.MANA_MAX)
	if _arena.has_method("spawn_barrier"):
		_arena.spawn_barrier(rect)
	play_barrier_sound()
	_refresh_barrier_preview()
	return true


func barrier_rect_for_dir(edge: String, champion: Vector2) -> Rect2:
	var length := GameConfig.BARRIER_LENGTH
	var thick := GameConfig.BARRIER_THICKNESS
	var center := GameConfig.ARENA_SIZE * 0.5
	center.y = (GameConfig.HUD_TOP + GameConfig.ARENA_SIZE.y) * 0.5
	var offset := Vector2.ZERO
	var size := Vector2(length, thick)
	match edge:
		"top":
			offset = Vector2(0.0, -168.0)
			size = Vector2(length, thick)
		"bottom":
			offset = Vector2(0.0, 168.0)
			size = Vector2(length, thick)
		"left":
			offset = Vector2(-210.0, 0.0)
			size = Vector2(thick, length)
		"right":
			offset = Vector2(210.0, 0.0)
			size = Vector2(thick, length)
		"top_left":
			offset = Vector2(-168.0, -128.0)
			size = Vector2(length * 0.82, thick)
		"top_right":
			offset = Vector2(168.0, -128.0)
			size = Vector2(length * 0.82, thick)
		"bottom_left":
			offset = Vector2(-168.0, 128.0)
			size = Vector2(length * 0.82, thick)
		"bottom_right":
			offset = Vector2(168.0, 128.0)
			size = Vector2(length * 0.82, thick)
		_:
			offset = Vector2(0.0, -168.0)
	var pos := center + offset
	var rect := Rect2(pos - size * 0.5, size)
	if _barrier_hits_champion(rect, champion):
		var away := (pos - champion)
		if away.length() < 1.0:
			away = offset if offset.length() > 1.0 else Vector2.UP
		pos += away.normalized() * (GameConfig.BARRIER_CHAMPION_CLEARANCE + 24.0)
		rect = Rect2(pos - size * 0.5, size)
	rect.position.x = clampf(rect.position.x, 48.0, GameConfig.ARENA_SIZE.x - 48.0 - rect.size.x)
	rect.position.y = clampf(rect.position.y, GameConfig.HUD_TOP + 16.0, GameConfig.ARENA_SIZE.y - 36.0 - rect.size.y)
	if _barrier_hits_champion(rect, champion):
		return Rect2()
	return rect


func _barrier_hits_champion(rect: Rect2, champion: Vector2) -> bool:
	return WallLayout.circle_hits_rect(champion, GameConfig.PLAYER_RADIUS + GameConfig.BARRIER_CHAMPION_CLEARANCE, rect)


func try_spawn_type(edge: String, type_index: int) -> bool:
	var cost := EnemyCatalog.mana_cost(type_index)
	if mana + 0.001 < cost:
		last_fail_reason = "Not enough mana"
		fail_feedback_left = GameConfig.MANA_FAIL_FEEDBACK_TIME
		spawn_failed.emit(last_fail_reason)
		return false

	var info := EnemyCatalog.get_type(type_index)
	var scene_path := String(info.get("scene_path", ""))
	if scene_path.is_empty() or _arena == null:
		return false

	var packed: PackedScene = load(scene_path)
	if packed == null:
		return false

	mana -= cost
	mana_changed.emit(mana, GameConfig.MANA_MAX)
	selected_index = type_index
	selection_changed.emit(selected_index)

	if edge != "":
		aim_at_named_edge(edge)
	var origin := aim_position
	if type_index == 0:
		_spawn_regular_zombie_group(packed, origin)
		play_zombie_spawn_sound()
	else:
		var enemy := _spawn_enemy_at(packed, origin, GameConfig.TANK_RADIUS)
		if enemy == null:
			return false
		play_robot_spawn_sound()
	return true


func _spawn_regular_zombie_group(packed: PackedScene, origin: Vector2) -> void:
	## One A press drops a small group at the chosen edge, spread so they do not overlap.
	var placed: Array[Vector2] = []
	for offset in _zombie_group_offsets():
		var enemy := _spawn_enemy_at(packed, origin + offset, GameConfig.GOBLIN_RADIUS, placed)
		if enemy is Node2D:
			placed.append((enemy as Node2D).global_position)


func _zombie_group_offsets() -> Array[Vector2]:
	var offsets: Array[Vector2] = []
	var count := maxi(GameConfig.ZOMBIE_GROUP_COUNT, 1)
	var spread := GameConfig.ZOMBIE_GROUP_SPREAD
	if count == 1:
		offsets.append(Vector2.ZERO)
		return offsets
	for i in range(count):
		var ang := -PI * 0.5 + float(i) * TAU / float(count)
		offsets.append(Vector2(cos(ang), sin(ang)) * spread)
	return offsets


func _spawn_enemy_at(packed: PackedScene, pos: Vector2, fallback_radius: float, occupied: Array[Vector2] = []) -> Node:
	if packed == null or _arena == null:
		return null
	var enemy: Node = packed.instantiate()
	_arena.add_child(enemy)
	if enemy is Node2D:
		var radius := fallback_radius
		if enemy.get("body_radius") != null:
			radius = float(enemy.get("body_radius"))
		(enemy as Node2D).global_position = _clear_spawn_position(pos, radius, occupied)
	if enemy.has_method("setup_from_arena") and _arena.has_method("get_player"):
		enemy.setup_from_arena(_arena.get_player())
	_spawn_fx(enemy)
	enemy_spawned.emit(enemy)
	return enemy


func _clear_spawn_position(pos: Vector2, radius: float, occupied: Array[Vector2]) -> Vector2:
	var candidate := WallLayout.nudge_clear(pos, radius, false)
	if occupied.is_empty():
		return candidate
	var min_sep := radius * 2.0 + 1.0
	if _separated_from(candidate, occupied, min_sep) and not WallLayout.circle_hits_blocker(candidate, radius, false):
		return candidate
	for step in range(1, 10):
		var dist := min_sep * float(step)
		for dir_i in range(8):
			var ang := float(dir_i) * TAU / 8.0
			var trial := WallLayout.nudge_clear(candidate + Vector2(cos(ang), sin(ang)) * dist, radius, false)
			if _separated_from(trial, occupied, min_sep) and not WallLayout.circle_hits_blocker(trial, radius, false):
				return trial
	return candidate


func _separated_from(pos: Vector2, occupied: Array[Vector2], min_sep: float) -> bool:
	for other in occupied:
		if pos.distance_to(other) < min_sep:
			return false
	return true


func _spawn_fx(enemy: Node) -> void:
	if _arena == null or not (enemy is Node2D):
		return
	var packed: PackedScene = load("res://scenes/spawn_fx.tscn")
	var fx: Node2D = packed.instantiate()
	_arena.add_child(fx)
	fx.global_position = (enemy as Node2D).global_position


func play_zombie_spawn_sound() -> void:
	_ensure_zombie_spawn_players()
	var clips := GameConfig.ZOMBIE_SPAWN_CLIPS
	if clips.is_empty() or _zombie_spawn_players.is_empty():
		return
	var index := randi() % clips.size()
	if clips.size() > 1 and index == last_zombie_spawn_clip_index:
		index = (index + 1 + randi() % (clips.size() - 1)) % clips.size()
	last_zombie_spawn_clip_index = index
	last_zombie_spawn_clip_path = clips[index]
	var stream: AudioStream = load(last_zombie_spawn_clip_path)
	if stream == null:
		return
	var spawn_player := _zombie_spawn_players[_zombie_spawn_player_index]
	_zombie_spawn_player_index = (_zombie_spawn_player_index + 1) % _zombie_spawn_players.size()
	spawn_player.stream = stream
	spawn_player.play()
	zombie_spawn_sfx_plays += 1


func play_horde_spawn_sounds() -> void:
	## Horde still drops 10 Zombies, with 5 or 6 staggered spawn voices.
	var count := randi_range(GameConfig.HORDE_SPAWN_SFX_COUNT_MIN, GameConfig.HORDE_SPAWN_SFX_COUNT_MAX)
	play_zombie_spawn_sound()
	_horde_sfx_left = maxi(count - 1, 0)
	_horde_sfx_timer = 0.0


func _tick_horde_spawn_sfx(delta: float) -> void:
	if _horde_sfx_left <= 0:
		return
	_horde_sfx_timer += delta
	while _horde_sfx_left > 0 and _horde_sfx_timer >= GameConfig.HORDE_SPAWN_SFX_GAP:
		_horde_sfx_timer -= GameConfig.HORDE_SPAWN_SFX_GAP
		play_zombie_spawn_sound()
		_horde_sfx_left -= 1


func _ensure_zombie_spawn_players() -> void:
	if _zombie_spawn_players.size() == GameConfig.ZOMBIE_SPAWN_PLAYER_COUNT:
		var ready := true
		for spawn_player in _zombie_spawn_players:
			if spawn_player == null or not is_instance_valid(spawn_player):
				ready = false
				break
		if ready:
			return
	_zombie_spawn_players.clear()
	for i in range(GameConfig.ZOMBIE_SPAWN_PLAYER_COUNT):
		var spawn_player := AudioStreamPlayer.new()
		spawn_player.name = "ZombieSpawnPlayer%d" % i
		add_child(spawn_player)
		_zombie_spawn_players.append(spawn_player)


func play_barrier_sound() -> void:
	_ensure_barrier_player()
	var stream: AudioStream = load(GameConfig.POWER_BARRIER_SFX)
	if stream == null:
		return
	_barrier_player.stream = stream
	_barrier_player.play()
	last_barrier_sfx_path = GameConfig.POWER_BARRIER_SFX


func _ensure_barrier_player() -> void:
	if _barrier_player != null and is_instance_valid(_barrier_player):
		return
	_barrier_player = AudioStreamPlayer.new()
	_barrier_player.name = "BarrierSfx"
	add_child(_barrier_player)


func play_robot_spawn_sound() -> void:
	_ensure_robot_spawn_players()
	var clips := GameConfig.ROBOT_SPAWN_CLIPS
	if clips.is_empty() or _robot_spawn_players.is_empty():
		return
	var index := randi() % clips.size()
	if clips.size() > 1 and index == last_robot_spawn_clip_index:
		index = (index + 1 + randi() % (clips.size() - 1)) % clips.size()
	last_robot_spawn_clip_index = index
	last_robot_spawn_clip_path = clips[index]
	var stream: AudioStream = load(last_robot_spawn_clip_path)
	if stream == null:
		return
	var spawn_player := _robot_spawn_players[_robot_spawn_player_index]
	_robot_spawn_player_index = (_robot_spawn_player_index + 1) % _robot_spawn_players.size()
	spawn_player.stream = stream
	spawn_player.play()
	robot_spawn_sfx_plays += 1


func _ensure_robot_spawn_players() -> void:
	if _robot_spawn_players.size() == GameConfig.ROBOT_SPAWN_PLAYER_COUNT:
		var ready := true
		for spawn_player in _robot_spawn_players:
			if spawn_player == null or not is_instance_valid(spawn_player):
				ready = false
				break
		if ready:
			return
	_robot_spawn_players.clear()
	for i in range(GameConfig.ROBOT_SPAWN_PLAYER_COUNT):
		var spawn_player := AudioStreamPlayer.new()
		spawn_player.name = "RobotSpawnPlayer%d" % i
		add_child(spawn_player)
		_robot_spawn_players.append(spawn_player)


func spawn_free_zombie_at(pos: Vector2) -> Node:
	## Horde wave helper. Costs no mana and does not change the selected type.
	if _arena == null:
		return null
	var packed: PackedScene = load("res://scenes/goblin.tscn")
	if packed == null:
		return null
	return _spawn_enemy_at(packed, pos, GameConfig.GOBLIN_RADIUS)


func aim_perimeter_rect() -> Rect2:
	var inset := GameConfig.SPAWN_EDGE_INSET
	var top := GameConfig.SPAWN_MARKER_TOP
	var size := GameConfig.ARENA_SIZE
	return Rect2(Vector2(inset, top), Vector2(size.x - inset * 2.0, size.y - inset - top))


func point_on_perimeter(angle: float) -> Vector2:
	## Map stick angle to distance along the rim so the marker travels at even speed.
	var rect := aim_perimeter_rect()
	var width := rect.size.x
	var height := rect.size.y
	var peri := 2.0 * (width + height)
	var frac := fposmod((angle + PI * 0.5) / TAU, 1.0)
	var dist := fposmod(width * 0.5 + frac * peri, peri)
	if dist <= width:
		return Vector2(rect.position.x + dist, rect.position.y)
	dist -= width
	if dist <= height:
		return Vector2(rect.end.x, rect.position.y + dist)
	dist -= height
	if dist <= width:
		return Vector2(rect.end.x - dist, rect.end.y)
	dist -= width
	return Vector2(rect.position.x, rect.end.y - dist)


func aim_at_named_edge(edge: String) -> void:
	match edge:
		"top":
			aim_angle = -PI * 0.5
		"top_right":
			aim_angle = -PI * 0.25
		"right":
			aim_angle = 0.0
		"bottom_right":
			aim_angle = PI * 0.25
		"bottom":
			aim_angle = PI * 0.5
		"bottom_left":
			aim_angle = PI * 0.75
		"left":
			aim_angle = PI
		"top_left":
			aim_angle = -PI * 0.75
		_:
			aim_angle = -PI * 0.5
	aim_position = point_on_perimeter(aim_angle)
	pointed_dir = edge if edge != "" else pointed_dir


func spawn_position_for_edge(edge: String) -> Vector2:
	var size := GameConfig.ARENA_SIZE
	var inset := GameConfig.SPAWN_EDGE_INSET
	var corner_x := GameConfig.SPAWN_CORNER_INSET_X
	var top_y := GameConfig.SPAWN_MARKER_TOP
	var bot_y := size.y - inset
	var mid_y := (top_y + bot_y) * 0.5
	var jitter := 10.0
	match edge:
		"top":
			return Vector2(size.x * 0.5 + randf_range(-jitter, jitter), top_y)
		"top_right":
			return Vector2(size.x - inset - corner_x + randf_range(-jitter, jitter), top_y)
		"right":
			return Vector2(size.x - inset, mid_y + randf_range(-jitter, jitter))
		"bottom_right":
			return Vector2(size.x - inset - corner_x + randf_range(-jitter, jitter), bot_y)
		"bottom":
			return Vector2(size.x * 0.5 + randf_range(-jitter, jitter), bot_y)
		"bottom_left":
			return Vector2(inset + corner_x + randf_range(-jitter, jitter), bot_y)
		"left":
			return Vector2(inset, mid_y + randf_range(-jitter, jitter))
		"top_left":
			return Vector2(inset + corner_x + randf_range(-jitter, jitter), top_y)
		_:
			return size * 0.5


func eight_way_from_stick(stick: Vector2) -> String:
	if stick.length() < 0.01:
		return ""
	var angle := stick.angle()
	var sector := int(round(angle / (PI / 4.0)))
	match posmod(sector, 8):
		0:
			return "right"
		1:
			return "bottom_right"
		2:
			return "bottom"
		3:
			return "bottom_left"
		4:
			return "left"
		5:
			return "top_left"
		6:
			return "top"
		_:
			return "top_right"


func _update_aim(device: int) -> void:
	var stick := PadInput.director_left_stick(device)
	var dpad := PadInput.director_dpad_vector(device)
	var aim := dpad if dpad != Vector2.ZERO else stick
	if aim.length() < 0.01:
		return
	aim_angle = aim.angle()
	aim_position = point_on_perimeter(aim_angle)
	var next := eight_way_from_stick(aim)
	if next != "":
		pointed_dir = next


func barrier_rect_for_aim(champion: Vector2) -> Rect2:
	var length := GameConfig.BARRIER_LENGTH
	var thick := GameConfig.BARRIER_THICKNESS
	var center := GameConfig.ARENA_SIZE * 0.5
	center.y = (GameConfig.HUD_TOP + GameConfig.ARENA_SIZE.y) * 0.5
	var outward := aim_position - center
	if outward.length() < 1.0:
		outward = Vector2.UP
	outward = outward.normalized()
	var horizontal := absf(outward.y) >= absf(outward.x)
	var size := Vector2(length, thick) if horizontal else Vector2(thick, length)
	# Previous corridor distances: about 168 px vertically and 210 px horizontally.
	var pos := center + Vector2(outward.x * 210.0, outward.y * 168.0)
	var rect := Rect2(pos - size * 0.5, size)
	if _barrier_hits_champion(rect, champion):
		var away := pos - champion
		if away.length() < 1.0:
			away = -outward
		pos += away.normalized() * (GameConfig.BARRIER_CHAMPION_CLEARANCE + 24.0)
		rect = Rect2(pos - size * 0.5, size)
	rect = _nudge_barrier_out_of_walls(rect)
	rect.position.x = clampf(rect.position.x, 48.0, GameConfig.ARENA_SIZE.x - 48.0 - rect.size.x)
	rect.position.y = clampf(rect.position.y, GameConfig.HUD_TOP + 16.0, GameConfig.ARENA_SIZE.y - 36.0 - rect.size.y)
	if _barrier_hits_champion(rect, champion) or _barrier_wholly_inside_wall(rect):
		return Rect2()
	return rect


func _barrier_wholly_inside_wall(rect: Rect2) -> bool:
	for wall in WallLayout.wall_rects:
		if wall.encloses(rect):
			return true
	return false


func _nudge_barrier_out_of_walls(rect: Rect2) -> Rect2:
	if not _barrier_wholly_inside_wall(rect):
		return rect
	var center := GameConfig.ARENA_SIZE * 0.5
	center.y = (GameConfig.HUD_TOP + GameConfig.ARENA_SIZE.y) * 0.5
	var toward_center := center - rect.get_center()
	if toward_center.length() < 1.0:
		toward_center = Vector2.DOWN
	toward_center = toward_center.normalized()
	var candidate := rect
	for _step in range(12):
		candidate.position += toward_center * 10.0
		if not _barrier_wholly_inside_wall(candidate):
			return candidate
	return rect


func _refresh_barrier_preview() -> void:
	var champion := Vector2(GameConfig.PLAYER_SPAWN)
	if _arena != null and _arena.has_method("get_player") and _arena.get_player() != null:
		champion = (_arena.get_player() as Node2D).global_position
	preview_rect = barrier_rect_for_aim(champion)
	preview_available = true
	preview_reason = ""
	if mana + 0.001 < GameConfig.BARRIER_MANA_COST:
		preview_available = false
		preview_reason = "Not enough mana"
	elif _arena != null and _arena.has_method("active_barrier_count") and int(_arena.active_barrier_count()) >= GameConfig.BARRIER_MAX_ACTIVE:
		preview_available = false
		preview_reason = "Two barriers already up"
	elif preview_rect.size.x < 4.0 or preview_rect.size.y < 4.0:
		preview_available = false
		preview_reason = "No room for a barrier"
