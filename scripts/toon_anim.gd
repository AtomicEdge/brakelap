class_name ToonAnim
extends RefCounted

## Loads Kenney Toon Character poses and places them on a body.
## Pose names and speeds live in GameConfig so animation stays easy to edit.

const CANVAS_HEIGHT := 256.0

static var _cache: Dictionary = {}


static func texture(kind: String, pose: String) -> Texture2D:
	var key := "%s/%s" % [kind, pose]
	if _cache.has(key):
		return _cache[key]
	var path := "res://assets/characters/%s/%s.png" % [kind, pose]
	var tex: Texture2D = load(path)
	_cache[key] = tex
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


static func facing_of(dir: Vector2, fallback: String = "down") -> String:
	if dir.length() < 0.08:
		return fallback
	if absf(dir.x) > absf(dir.y):
		return "right" if dir.x >= 0.0 else "left"
	return "down" if dir.y >= 0.0 else "up"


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


static func dance_pose(kind: String, step: int) -> Dictionary:
	# One shared 8-beat routine. Zombie and Robot use their own version of each
	# pose, but they hit the same step on the same beat.
	var poses: PackedStringArray
	match kind:
		"player":
			poses = PackedStringArray(["jump", "cheer0", "hold", "duck", "jump", "cheer1", "show", "duck"])
		"robot":
			poses = PackedStringArray(["jump", "cheer0", "wide", "duck", "jump", "cheer1", "show", "duck"])
		_:
			poses = PackedStringArray(["jump", "cheer0", "wide", "duck", "jump", "cheer1", "show", "duck"])
	var index := posmod(step, poses.size())
	var flip := index >= 4
	return {"pose": poses[index], "flip": flip}


static func dance_transform(beat: float) -> Dictionary:
	var hop := absf(sin(beat * PI)) * GameConfig.MARACA_DANCE_HOP
	var tilt := sin(beat * PI) * GameConfig.MARACA_DANCE_TILT
	var squash := 1.0 + 0.10 * sin(beat * TAU)
	return {"hop": hop, "tilt": tilt, "squash": squash}


static func hand_offset(facing: String, scale: float) -> Vector2:
	# Interact reaches to the right edge of the HD canvas, a little above the feet.
	var reach := 28.0 * (scale / 0.30)
	match facing:
		"left":
			return Vector2(-reach, -6.0)
		"up":
			return Vector2(0.0, -22.0)
		"down":
			return Vector2(10.0, 8.0)
		_:
			return Vector2(reach, -6.0)
