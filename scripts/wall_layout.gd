extends Node

## Symmetrical corridor wall layouts drawn as solid colour blocks.
## Layouts are picked at random each round. Every route stays loopable.

const KINDS: PackedStringArray = [
	"pillars", "l_corridors", "central_block",
	"cross_halls", "ring_maze", "offset_lanes",
]

var current_kind: String = "pillars"
var wall_rects: Array[Rect2] = []
var barrier_rects: Array[Rect2] = []


func _ready() -> void:
	set_layout("pillars")


func set_layout(kind: String) -> void:
	current_kind = kind if kind in KINDS else "pillars"
	wall_rects = rects_for(current_kind)
	barrier_rects.clear()


func rects_for(kind: String) -> Array[Rect2]:
	match kind:
		"l_corridors":
			return _l_corridors()
		"central_block":
			return _central_block()
		"cross_halls":
			return _cross_halls()
		"ring_maze":
			return _ring_maze()
		"offset_lanes":
			return _offset_lanes()
		_:
			return _pillars()


func all_blockers() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for rect in wall_rects:
		out.append(rect)
	for rect in barrier_rects:
		out.append(rect)
	return out


func register_barrier(rect: Rect2) -> void:
	barrier_rects.append(rect)


func unregister_barrier(rect: Rect2) -> void:
	for i in range(barrier_rects.size() - 1, -1, -1):
		if barrier_rects[i] == rect:
			barrier_rects.remove_at(i)
			return


func clear_barriers() -> void:
	barrier_rects.clear()


func circle_hits_rect(pos: Vector2, radius: float, rect: Rect2) -> bool:
	var closest := Vector2(
		clampf(pos.x, rect.position.x, rect.end.x),
		clampf(pos.y, rect.position.y, rect.end.y)
	)
	return pos.distance_to(closest) < radius


func circle_hits_blocker(pos: Vector2, radius: float, include_barriers: bool = true) -> bool:
	var blockers := all_blockers() if include_barriers else wall_rects
	for rect in blockers:
		if circle_hits_rect(pos, radius, rect):
			return true
	return false


func point_inside_blocker(pos: Vector2, include_barriers: bool = true) -> bool:
	return circle_hits_blocker(pos, 0.5, include_barriers)


func line_blocked(from: Vector2, to: Vector2, radius: float = 4.0) -> bool:
	var delta := to - from
	var dist := delta.length()
	if dist < 1.0:
		return circle_hits_blocker(from, radius, false)
	var steps := maxi(int(ceil(dist / 10.0)), 1)
	for i in range(steps + 1):
		var pos := from.lerp(to, float(i) / float(steps))
		if circle_hits_blocker(pos, radius, false):
			return true
	return false


func nudge_clear(pos: Vector2, radius: float, include_barriers: bool = true) -> Vector2:
	if not circle_hits_blocker(pos, radius + GameConfig.WALL_CLEARANCE, include_barriers):
		return pos
	var origin := pos
	for ring in range(1, 18):
		var dist := float(ring) * 12.0
		for step in range(16):
			var ang := float(step) * TAU / 16.0
			var candidate := origin + Vector2(cos(ang), sin(ang)) * dist
			candidate.x = clampf(candidate.x, GameConfig.ARENA_MARGIN, GameConfig.ARENA_SIZE.x - GameConfig.ARENA_MARGIN)
			candidate.y = clampf(candidate.y, GameConfig.HUD_TOP + 8.0, GameConfig.ARENA_SIZE.y - GameConfig.ARENA_MARGIN)
			if not circle_hits_blocker(candidate, radius + GameConfig.WALL_CLEARANCE, include_barriers):
				return candidate
	return Vector2(GameConfig.ARENA_SIZE.x * 0.5, (GameConfig.HUD_TOP + GameConfig.ARENA_SIZE.y) * 0.5)


func bounce_circle(pos: Vector2, velocity: Vector2, radius: float) -> Dictionary:
	var next_pos := pos
	var next_vel := velocity
	for rect in all_blockers():
		if not circle_hits_rect(next_pos, radius, rect):
			continue
		var closest := Vector2(
			clampf(next_pos.x, rect.position.x, rect.end.x),
			clampf(next_pos.y, rect.position.y, rect.end.y)
		)
		var away := next_pos - closest
		if away.length() < 0.001:
			var left := absf(next_pos.x - rect.position.x)
			var right := absf(rect.end.x - next_pos.x)
			var top := absf(next_pos.y - rect.position.y)
			var bottom := absf(rect.end.y - next_pos.y)
			var nearest := minf(minf(left, right), minf(top, bottom))
			if nearest == left:
				away = Vector2.LEFT
			elif nearest == right:
				away = Vector2.RIGHT
			elif nearest == top:
				away = Vector2.UP
			else:
				away = Vector2.DOWN
		var normal := away.normalized()
		next_pos = closest + normal * (radius + 0.6)
		if absf(normal.x) > absf(normal.y):
			next_vel.x = absf(next_vel.x) * signf(normal.x if normal.x != 0.0 else 1.0)
		else:
			next_vel.y = absf(next_vel.y) * signf(normal.y if normal.y != 0.0 else 1.0)
	return {"position": next_pos, "velocity": next_vel}


func steer_velocity(from: Vector2, desired: Vector2, radius: float, preferred_sign: float = 1.0) -> Vector2:
	if desired.length() < 1.0:
		return Vector2.ZERO
	var speed := desired.length()
	var dir := desired.normalized()
	var look_ahead := radius + 30.0
	if not circle_hits_blocker(from + dir * look_ahead, radius + 2.0):
		return desired
	var best := Vector2.ZERO
	var best_score := -INF
	var sign := 1.0 if preferred_sign >= 0.0 else -1.0
	var angles: Array[float] = [0.45 * sign, 0.9 * sign, 1.3 * sign, 1.7 * sign, 2.2 * sign, 0.45 * -sign, 0.9 * -sign, 1.3 * -sign, PI]
	for angle in angles:
		var candidate := dir.rotated(angle)
		var probe := from + candidate * look_ahead
		if circle_hits_blocker(probe, radius + 2.0):
			continue
		var score := candidate.dot(dir)
		if angle * sign > 0.0:
			score += 0.12
		if score > best_score:
			best_score = score
			best = candidate
	if best != Vector2.ZERO:
		return best * speed
	var slide := dir.rotated(PI * 0.5 * sign)
	if circle_hits_blocker(from + slide * look_ahead, radius + 2.0):
		slide = -slide
	return slide * speed


func layout_is_symmetric(kind: String) -> bool:
	var rects := rects_for(kind)
	var mid := GameConfig.ARENA_SIZE.x * 0.5
	for rect in rects:
		var mirrored := Rect2(Vector2(mid * 2.0 - rect.end.x, rect.position.y), rect.size)
		var found := false
		for other in rects:
			if other.position.distance_to(mirrored.position) < 0.6 and other.size.distance_to(mirrored.size) < 0.6:
				found = true
				break
		if not found:
			return false
	return true


func layout_is_loopable(kind: String) -> bool:
	var previous := current_kind
	var previous_rects: Array[Rect2] = wall_rects.duplicate()
	var previous_barriers: Array[Rect2] = barrier_rects.duplicate()
	set_layout(kind)
	var cell := 10.0
	var radius := GameConfig.PLAYER_RADIUS + 2.0
	var left := GameConfig.ARENA_MARGIN + radius
	var right := GameConfig.ARENA_SIZE.x - GameConfig.ARENA_MARGIN - radius
	var top := GameConfig.HUD_TOP + radius
	var bottom := GameConfig.ARENA_SIZE.y - GameConfig.ARENA_MARGIN - radius
	var cols := int(floor((right - left) / cell)) + 1
	var rows := int(floor((bottom - top) / cell)) + 1
	var walkable: Array[bool] = []
	walkable.resize(cols * rows)
	for y in range(rows):
		for x in range(cols):
			var pos := Vector2(left + float(x) * cell, top + float(y) * cell)
			walkable[y * cols + x] = not circle_hits_blocker(pos, radius, false)
	var start := _nearest_walkable_cell(GameConfig.PLAYER_SPAWN, left, top, cell, cols, rows, walkable)
	if start.x < 0:
		_restore_layout(previous, previous_rects, previous_barriers)
		return false
	var seen: Array[bool] = []
	seen.resize(cols * rows)
	var stack: Array[Vector2i] = [start]
	seen[start.y * cols + start.x] = true
	var reached := 0
	var dead_ends := 0
	while not stack.is_empty():
		var cell_pos: Vector2i = stack.pop_back()
		reached += 1
		var degree := 0
		for offset in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = cell_pos.x + offset.x
			var ny: int = cell_pos.y + offset.y
			if nx < 0 or ny < 0 or nx >= cols or ny >= rows:
				continue
			var idx: int = ny * cols + nx
			if not walkable[idx]:
				continue
			degree += 1
			if not seen[idx]:
				seen[idx] = true
				stack.append(Vector2i(nx, ny))
		if degree <= 1:
			dead_ends += 1
	var walkable_count := 0
	for flag in walkable:
		if flag:
			walkable_count += 1
	_restore_layout(previous, previous_rects, previous_barriers)
	return reached == walkable_count and dead_ends == 0 and walkable_count > 80


func spawn_is_clear(pos: Vector2, radius: float) -> bool:
	return not circle_hits_blocker(pos, radius + 4.0, false)


func detour_point(from: Vector2, target: Vector2, radius: float) -> Vector2:
	if not line_blocked(from, target, radius):
		return target
	var blocker := _first_blocker_on_line(from, target, radius)
	var pad := radius + 18.0
	var corners: Array[Vector2] = []
	if blocker.size.x > 1.0:
		corners = [
			blocker.position + Vector2(-pad, -pad),
			Vector2(blocker.end.x + pad, blocker.position.y - pad),
			Vector2(blocker.position.x - pad, blocker.end.y + pad),
			blocker.end + Vector2(pad, pad),
			Vector2(blocker.get_center().x, blocker.position.y - pad),
			Vector2(blocker.get_center().x, blocker.end.y + pad),
			Vector2(blocker.position.x - pad, blocker.get_center().y),
			Vector2(blocker.end.x + pad, blocker.get_center().y),
		]
	var best := target
	var best_score := INF
	for corner in corners:
		var candidate := corner
		candidate.x = clampf(candidate.x, GameConfig.ARENA_MARGIN + radius, GameConfig.ARENA_SIZE.x - GameConfig.ARENA_MARGIN - radius)
		candidate.y = clampf(candidate.y, GameConfig.HUD_TOP + radius, GameConfig.ARENA_SIZE.y - GameConfig.ARENA_MARGIN - radius)
		if circle_hits_blocker(candidate, radius + 2.0, false):
			continue
		if line_blocked(from, candidate, radius * 0.65):
			continue
		var score := from.distance_to(candidate) + candidate.distance_to(target)
		if not line_blocked(candidate, target, radius * 0.65):
			score -= 80.0
		if score < best_score:
			best_score = score
			best = candidate
	if best_score < INF:
		return best
	var to_target := target - from
	if to_target.length() < 1.0:
		return target
	var dir := to_target.normalized()
	var side := Vector2(-dir.y, dir.x)
	for sign in [1.0, -1.0]:
		var candidate: Vector2 = from + side * sign * (radius + 56.0) + dir * 28.0
		candidate.x = clampf(candidate.x, GameConfig.ARENA_MARGIN + radius, GameConfig.ARENA_SIZE.x - GameConfig.ARENA_MARGIN - radius)
		candidate.y = clampf(candidate.y, GameConfig.HUD_TOP + radius, GameConfig.ARENA_SIZE.y - GameConfig.ARENA_MARGIN - radius)
		if not circle_hits_blocker(candidate, radius + 2.0, false):
			return candidate
	return target


func _first_blocker_on_line(from: Vector2, to: Vector2, radius: float) -> Rect2:
	var delta := to - from
	var dist := delta.length()
	var steps := maxi(int(ceil(dist / 8.0)), 1)
	for i in range(steps + 1):
		var pos := from.lerp(to, float(i) / float(steps))
		for rect in wall_rects:
			if circle_hits_rect(pos, radius, rect):
				return rect
	return Rect2()


func _nearest_walkable_cell(pos: Vector2, left: float, top: float, cell: float, cols: int, rows: int, walkable: Array[bool]) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_dist := INF
	for y in range(rows):
		for x in range(cols):
			if not walkable[y * cols + x]:
				continue
			var sample := Vector2(left + float(x) * cell, top + float(y) * cell)
			var dist := sample.distance_to(pos)
			if dist < best_dist:
				best_dist = dist
				best = Vector2i(x, y)
	return best


func _restore_layout(kind: String, rects: Array[Rect2], barriers: Array[Rect2]) -> void:
	current_kind = kind
	wall_rects = rects
	barrier_rects = barriers


func _pillars() -> Array[Rect2]:
	## Six chunky pillars with wide gaps so every lane loops around.
	var size := Vector2(78.0, 78.0)
	var xs: Array[float] = [232.0, 601.0, 970.0]
	var ys: Array[float] = [198.0, 508.0]
	var rects: Array[Rect2] = []
	for y in ys:
		for x in xs:
			rects.append(Rect2(Vector2(x, y), size))
	return rects


func _l_corridors() -> Array[Rect2]:
	## Four short L walls inset from the rim, leaving a loop around every corner.
	var t := 32.0
	var arm := 148.0
	var rects: Array[Rect2] = []
	# Top-left L
	rects.append(Rect2(Vector2(188.0, 176.0), Vector2(arm, t)))
	rects.append(Rect2(Vector2(188.0, 176.0), Vector2(t, arm)))
	# Top-right L
	rects.append(Rect2(Vector2(1280.0 - 188.0 - arm, 176.0), Vector2(arm, t)))
	rects.append(Rect2(Vector2(1280.0 - 188.0 - t, 176.0), Vector2(t, arm)))
	# Bottom-left L
	rects.append(Rect2(Vector2(188.0, 548.0), Vector2(arm, t)))
	rects.append(Rect2(Vector2(188.0, 548.0 - arm + t), Vector2(t, arm)))
	# Bottom-right L
	rects.append(Rect2(Vector2(1280.0 - 188.0 - arm, 548.0), Vector2(arm, t)))
	rects.append(Rect2(Vector2(1280.0 - 188.0 - t, 548.0 - arm + t), Vector2(t, arm)))
	return rects


func _cross_halls() -> Array[Rect2]:
	## Denser plus-shaped halls with side rooms. Gaps stay wide enough for Robots.
	var t := 32.0
	var rects: Array[Rect2] = []
	# Vertical spine with a centre crossing gap
	rects.append(Rect2(Vector2(624.0, 156.0), Vector2(t, 150.0)))
	rects.append(Rect2(Vector2(624.0, 430.0), Vector2(t, 150.0)))
	# Horizontal spine with a centre crossing gap
	rects.append(Rect2(Vector2(168.0, 352.0), Vector2(360.0, t)))
	rects.append(Rect2(Vector2(752.0, 352.0), Vector2(360.0, t)))
	# Side room walls, open at both ends so every lane loops
	rects.append(Rect2(Vector2(300.0, 188.0), Vector2(t, 120.0)))
	rects.append(Rect2(Vector2(948.0, 188.0), Vector2(t, 120.0)))
	rects.append(Rect2(Vector2(300.0, 448.0), Vector2(t, 120.0)))
	rects.append(Rect2(Vector2(948.0, 448.0), Vector2(t, 120.0)))
	return rects


func _ring_maze() -> Array[Rect2]:
	## Two nested rings with offset gates so routes loop around both rings.
	var t := 32.0
	var rects: Array[Rect2] = []
	# Outer ring
	rects.append(Rect2(Vector2(220.0, 176.0), Vector2(300.0, t)))
	rects.append(Rect2(Vector2(760.0, 176.0), Vector2(300.0, t)))
	rects.append(Rect2(Vector2(220.0, 548.0), Vector2(300.0, t)))
	rects.append(Rect2(Vector2(760.0, 548.0), Vector2(300.0, t)))
	rects.append(Rect2(Vector2(220.0, 176.0), Vector2(t, 150.0)))
	rects.append(Rect2(Vector2(220.0, 430.0), Vector2(t, 150.0)))
	rects.append(Rect2(Vector2(1028.0, 176.0), Vector2(t, 150.0)))
	rects.append(Rect2(Vector2(1028.0, 430.0), Vector2(t, 150.0)))
	# Inner ring
	rects.append(Rect2(Vector2(430.0, 268.0), Vector2(150.0, t)))
	rects.append(Rect2(Vector2(700.0, 268.0), Vector2(150.0, t)))
	rects.append(Rect2(Vector2(430.0, 456.0), Vector2(150.0, t)))
	rects.append(Rect2(Vector2(700.0, 456.0), Vector2(150.0, t)))
	rects.append(Rect2(Vector2(430.0, 268.0), Vector2(t, 70.0)))
	rects.append(Rect2(Vector2(430.0, 418.0), Vector2(t, 70.0)))
	rects.append(Rect2(Vector2(818.0, 268.0), Vector2(t, 70.0)))
	rects.append(Rect2(Vector2(818.0, 418.0), Vector2(t, 70.0)))
	return rects


func _offset_lanes() -> Array[Rect2]:
	## Staggered slabs that form looping lanes rather than dead-end corridors.
	var t := 32.0
	var rects: Array[Rect2] = []
	rects.append(Rect2(Vector2(150.0, 200.0), Vector2(280.0, t)))
	rects.append(Rect2(Vector2(850.0, 200.0), Vector2(280.0, t)))
	rects.append(Rect2(Vector2(150.0, 500.0), Vector2(280.0, t)))
	rects.append(Rect2(Vector2(850.0, 500.0), Vector2(280.0, t)))
	rects.append(Rect2(Vector2(500.0, 248.0), Vector2(t, 70.0)))
	rects.append(Rect2(Vector2(748.0, 248.0), Vector2(t, 70.0)))
	rects.append(Rect2(Vector2(500.0, 418.0), Vector2(t, 70.0)))
	rects.append(Rect2(Vector2(748.0, 418.0), Vector2(t, 70.0)))
	rects.append(Rect2(Vector2(390.0, 330.0), Vector2(110.0, t)))
	rects.append(Rect2(Vector2(780.0, 330.0), Vector2(110.0, t)))
	return rects


func _central_block() -> Array[Rect2]:
	## Central courtyard walls with four openings: north, south, east, and west.
	var t := 34.0
	var rects: Array[Rect2] = []
	# West and east slabs
	rects.append(Rect2(Vector2(468.0, 292.0), Vector2(t, 196.0)))
	rects.append(Rect2(Vector2(778.0, 292.0), Vector2(t, 196.0)))
	# North wall with a centre gap
	rects.append(Rect2(Vector2(468.0, 292.0), Vector2(118.0, t)))
	rects.append(Rect2(Vector2(694.0, 292.0), Vector2(118.0, t)))
	# South wall with a centre gap
	rects.append(Rect2(Vector2(468.0, 454.0), Vector2(118.0, t)))
	rects.append(Rect2(Vector2(694.0, 454.0), Vector2(118.0, t)))
	return rects
