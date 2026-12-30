class_name ToonAnim
extends RefCounted

## Loads character frames and places them on a body.
## Champion, Zombie, and Demon use the approved 128px sheets.

const CANVAS_HEIGHT := 256.0
const SHEET_CANVAS := 128.0

static var _cache: Dictionary = {}


static func texture(kind: String, pose: String) -> Texture2D:
	var key := "%s/%s" % [kind, pose]
	if _cache.has(key):
		return _cache[key]
	var path := "res://assets/characters/%s/%s.png" % [kind, pose]
	var tex: Texture2D = load(path)
	_cache[key] = tex
	return tex


static func sheet_texture(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path]
	var tex: Texture2D = load(path)
	_cache[path] = tex
	return tex


static func apply(sprite: Sprite2D, kind: String, pose: String, flip: bool, scale: float, body_radius: float) -> void:
	if sprite == null:
		return
	sprite.texture = texture(kind, pose)
	sprite.flip_h = flip
	sprite.centered = true
	sprite.scale = Vector2(scale, scale)
	# HD poses sit on the bottom of a 256px canvas. Shift so the feet rest on the body circle.
	sprite.offset = Vector2(0.0, -CANVAS_HEIGHT * 0.5 + body_radius / scale)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


static func apply_sheet(sprite: Sprite2D, path: String, scale: float, body_radius: float, canvas_height: float = SHEET_CANVAS) -> void:
	if sprite == null:
		return
	sprite.texture = sheet_texture(path)
	sprite.flip_h = false
	sprite.centered = true
	sprite.scale = Vector2(scale, scale)
	# New frames put the feet on the bottom of a 128px canvas.
	sprite.offset = Vector2(0.0, -canvas_height * 0.5 + body_radius / scale)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


static func facing_of(dir: Vector2, fallback: String = "down") -> String:
	if dir.length() < 0.08:
		return fallback
	if absf(dir.x) > absf(dir.y):
		return "right" if dir.x >= 0.0 else "left"
	return "down" if dir.y >= 0.0 else "up"


static func facing_of_six(dir: Vector2, fallback: String = "down") -> String:
	# Six readable directions. Upper diagonals have their own art. Lower
	# diagonals use left/right, which already face slightly toward the camera.
	if dir.length() < 0.08:
		return fallback
	var angle := dir.angle()
	var up_left_start := deg_to_rad(-157.5)
	var up_start := deg_to_rad(-112.5)
	var up_right_start := deg_to_rad(-67.5)
	var right_start := deg_to_rad(-22.5)
	var down_start := deg_to_rad(67.5)
	var left_start := deg_to_rad(112.5)
	if angle >= up_left_start and angle < up_start:
		return "up_left"
	if angle >= up_start and angle < up_right_start:
		return "up"
	if angle >= up_right_start and angle < right_start:
		return "up_right"
	if angle >= right_start and angle < down_start:
		return "right"
	if angle >= down_start and angle < left_start:
		return "down"
	return "left"


static func frame_index(phase: float, moving: bool, count: int) -> int:
	if not moving or count <= 0:
		return 1
	var index := int(floor(phase)) % count
	if index < 0:
		index += count
	return index + 1


static func champion_frame_path(mode: String, facing: String, frame: int) -> String:
	var dir := facing if facing in GameConfig.CHAMPION_DIRS else "down"
	var action := "shoot" if mode == "shoot" else "walk"
	var clamped := clampi(frame, 1, GameConfig.CHAMPION_FRAME_COUNT)
	return "res://assets/characters/champion/%s/%s/champion_%s_%s_%02d.png" % [action, dir, action, dir, clamped]


static func zombie_frame_path(facing: String, frame: int) -> String:
	var dir := facing if facing in GameConfig.CHAMPION_DIRS else "down"
	var clamped := clampi(frame, 1, GameConfig.ZOMBIE_FRAME_COUNT)
	return "res://assets/characters/zombie_v2/%s/zombie_run_%s_%02d.png" % [dir, dir, clamped]


static func champion_pose_name(mode: String, facing: String, frame: int) -> String:
	var dir := facing if facing in GameConfig.CHAMPION_DIRS else "down"
	var action := "shoot" if mode == "shoot" else "walk"
	return "champion_%s_%s_%02d" % [action, dir, clampi(frame, 1, GameConfig.CHAMPION_FRAME_COUNT)]


static func zombie_pose_name(facing: String, frame: int) -> String:
	var dir := facing if facing in GameConfig.CHAMPION_DIRS else "down"
	return "zombie_run_%s_%02d" % [dir, clampi(frame, 1, GameConfig.ZOMBIE_FRAME_COUNT)]


static func demon_walk_path(facing: String, frame: int) -> String:
	var dir := facing if facing in GameConfig.CHAMPION_DIRS else "down"
	var clamped := clampi(frame, 1, GameConfig.DEMON_FRAME_COUNT)
	return "res://assets/characters/demon/walk/%s/demon_walk_%s_%02d.png" % [dir, dir, clamped]


static func demon_hold_path(moving: bool, frame: int) -> String:
	if not moving:
		return "res://assets/characters/demon/hold/demon_hold_down.png"
	var clamped := clampi(frame, 1, GameConfig.DEMON_FRAME_COUNT)
	return "res://assets/characters/demon/hold/demon_hold_down_walk_%02d.png" % clamped


static func demon_pose_name(facing: String, frame: int, holding: bool, moving: bool) -> String:
	if holding:
		if moving:
			return "demon_hold_down_walk_%02d" % clampi(frame, 1, GameConfig.DEMON_FRAME_COUNT)
		return "demon_hold_down"
	var dir := facing if facing in GameConfig.CHAMPION_DIRS else "down"
	return "demon_walk_%s_%02d" % [dir, clampi(frame, 1, GameConfig.DEMON_FRAME_COUNT)]


static func demon_hold_gap(frame: int, moving: bool) -> Vector2:
	if not moving:
		return Vector2(64.0, 64.0)
	match clampi(frame, 1, GameConfig.DEMON_FRAME_COUNT):
		1, 6:
			return Vector2(63.7, 64.0)
		2, 5:
			return Vector2(64.1, 62.9)
		3, 4:
			return Vector2(64.3, 62.3)
		7, 10:
			return Vector2(63.2, 62.9)
		_:
			return Vector2(63.3, 62.1)


static func sheet_point_to_local(point: Vector2, scale: float, body_radius: float, canvas: float = SHEET_CANVAS) -> Vector2:
	var offset := Vector2(0.0, -canvas * 0.5 + body_radius / scale)
	return (point - Vector2(canvas, canvas) * 0.5 + offset) * scale


static func cycle_pose(frames: PackedStringArray, phase: float) -> String:
	if frames.is_empty():
		return "idle"
	var index := int(floor(phase)) % frames.size()
	if index < 0:
		index += frames.size()
	return frames[index]


static func move_pose(kind: String, facing: String, moving: bool, phase: float) -> Dictionary:
	var flip := facing == "left"
	if not moving:
		match facing:
			"up":
				return {"pose": "back", "flip": false}
			"down":
				return {"pose": "idle", "flip": false}
			_:
				return {"pose": "idle", "flip": flip}
	if facing == "up":
		return {"pose": ToonAnim.cycle_pose(GameConfig.CLIMB_FRAMES, phase), "flip": false}
	if facing == "down":
		# Pack has no front walk cycle. Wide and idle are the front-facing frames that read best.
		return {"pose": ToonAnim.cycle_pose(GameConfig.DOWN_MOVE_FRAMES, phase), "flip": false}
	var frames: PackedStringArray = GameConfig.ROBOT_WALK_FRAMES if kind == "robot" else GameConfig.RUN_FRAMES
	return {"pose": ToonAnim.cycle_pose(frames, phase), "flip": flip}


static func fire_pose(facing: String) -> Dictionary:
	if facing == "up":
		return {"pose": "show", "flip": false}
	if facing == "down":
		return {"pose": "interact", "flip": false}
	return {"pose": "interact", "flip": facing == "left"}


static func hand_offset(facing: String, scale: float) -> Vector2:
	# Crossbow tips measured on the 128px shoot frames, then mapped through the
	# same feet-on-circle placement the sprite uses.
	var tip := Vector2(104.0, 59.0)
	match facing:
		"left":
			tip = Vector2(23.0, 59.0)
		"up":
			tip = Vector2(59.0, 20.0)
		"down":
			tip = Vector2(64.0, 96.0)
		"up_left":
			tip = Vector2(28.0, 37.0)
		"up_right":
			tip = Vector2(99.0, 37.0)
		"right":
			tip = Vector2(104.0, 59.0)
		_:
			tip = Vector2(104.0, 59.0)
	var offset := Vector2(0.0, -SHEET_CANVAS * 0.5 + GameConfig.PLAYER_RADIUS / scale)
	return (tip - Vector2(SHEET_CANVAS, SHEET_CANVAS) * 0.5 + offset) * scale
