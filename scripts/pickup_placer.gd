extends Node

## Random pickup layouts. Objectives and the power-up share the same fairness rules.

func playable_rect() -> Rect2:
	var inset := GameConfig.PICKUP_INSET
	var top := GameConfig.HUD_TOP + 22.0
	var size := GameConfig.ARENA_SIZE
	return Rect2(
		Vector2(inset, top),
		Vector2(size.x - inset * 2.0, size.y - inset - top)
	)


func is_fully_on_screen(pos: Vector2, radius: float) -> bool:
	var size := GameConfig.ARENA_SIZE
	return pos.x - radius >= 0.0 \
		and pos.y - radius >= 0.0 \
		and pos.x + radius <= size.x \
		and pos.y + radius <= size.y


func is_clear_of_hud(pos: Vector2, radius: float) -> bool:
	return pos.y - radius >= GameConfig.HUD_TOP


func overlaps_ability_popup(pos: Vector2, radius: float) -> bool:
	return GameConfig.ABILITY_POPUP_RECT.grow(radius).has_point(pos)


func is_near_edge(pos: Vector2) -> bool:
	var rect := playable_rect()
	var dist_left := pos.x - rect.position.x
	var dist_right := rect.end.x - pos.x
	var dist_top := pos.y - rect.position.y
	var dist_bottom := rect.end.y - pos.y
	var nearest := minf(minf(dist_left, dist_right), minf(dist_top, dist_bottom))
	return nearest <= GameConfig.PICKUP_EDGE_BAND


func generate_round_layout(rng: RandomNumberGenerator = null) -> Dictionary:
	## Sample layout used by tests and the opening power-up. Live gems spawn in waves.
	var roller := rng if rng != null else _default_rng()
	var occupied: Array[Vector2] = []
	var objectives: Array[Vector2] = []
	for i in range(GameConfig.OBJECTIVE_COUNT):
		var pos := _place_far(roller, occupied, GameConfig.OBJECTIVE_RADIUS, GameConfig.PLAYER_SPAWN)
		objectives.append(pos)
		occupied.append(pos)
	var powerup := _place_one(roller, occupied, GameConfig.POWERUP_RADIUS, GameConfig.PLAYER_SPAWN)
	return {
		"objectives": objectives,
		"powerup": powerup,
	}


func place_objective(occupied: Array[Vector2], avoid_player: Vector2, rng: RandomNumberGenerator = null) -> Vector2:
	var roller := rng if rng != null else _default_rng()
	return _place_far(roller, occupied, GameConfig.OBJECTIVE_RADIUS, avoid_player)


func choose_wave_size(remaining: int, rng: RandomNumberGenerator = null) -> int:
	if remaining <= 1:
		return maxi(remaining, 0)
	var roller := rng if rng != null else _default_rng()
	if roller.randf() < GameConfig.GEM_MULTI_CHANCE:
		return mini(2, remaining)
	return 1


func choose_moving_gem(rng: RandomNumberGenerator = null) -> bool:
	var roller := rng if rng != null else _default_rng()
	return roller.randf() < GameConfig.GEM_MOVE_CHANCE


func choose_powerup_kind(rng: RandomNumberGenerator = null) -> String:
	if Session.forced_powerup_kind == "maraca" or Session.forced_powerup_kind == "rapid":
		return Session.forced_powerup_kind
	var roller := rng if rng != null else _default_rng()
	if roller.randf() < GameConfig.MARACA_CHANCE:
		return "maraca"
	return "rapid"


func place_powerup(occupied: Array[Vector2], avoid_player: Vector2, rng: RandomNumberGenerator = null) -> Vector2:
	var roller := rng if rng != null else _default_rng()
	return _place_one(roller, occupied, GameConfig.POWERUP_RADIUS, avoid_player)


func layout_problems(objectives: Array, powerup: Vector2, player_spawn: Vector2 = GameConfig.PLAYER_SPAWN) -> PackedStringArray:
	var problems: PackedStringArray = []
	if objectives.size() != GameConfig.OBJECTIVE_COUNT:
		problems.append("expected %d objectives, got %d" % [GameConfig.OBJECTIVE_COUNT, objectives.size()])

	var points: Array[Vector2] = []
	for item in objectives:
		points.append(item as Vector2)
	points.append(powerup)

	for i in range(points.size()):
		var pos := points[i]
		var radius := GameConfig.POWERUP_RADIUS if i == points.size() - 1 else GameConfig.OBJECTIVE_RADIUS
		if not is_fully_on_screen(pos, radius):
			problems.append("pickup %d is not fully on screen: %s" % [i, pos])
		if not is_clear_of_hud(pos, radius):
			problems.append("pickup %d is hidden under the HUD: %s" % [i, pos])
		if overlaps_ability_popup(pos, radius):
			problems.append("pickup %d is hidden under the ability pop-up: %s" % [i, pos])
		if not playable_rect().grow(0.5).has_point(pos):
			problems.append("pickup %d is outside the playable area: %s" % [i, pos])
		if pos.distance_to(player_spawn) < GameConfig.PICKUP_PLAYER_CLEARANCE:
			problems.append("pickup %d is on the Player start: %s" % [i, pos])
		if WallLayout.circle_hits_blocker(pos, radius + GameConfig.WALL_CLEARANCE, false):
			problems.append("pickup %d is trapped in a wall: %s" % [i, pos])
		for j in range(i + 1, points.size()):
			if pos.distance_to(points[j]) < GameConfig.PICKUP_MIN_SEPARATION:
				problems.append("pickups %d and %d overlap or clump" % [i, j])
	return problems


func _place_far(rng: RandomNumberGenerator, occupied: Array[Vector2], radius: float, avoid_player: Vector2) -> Vector2:
	var best := Vector2.INF
	var best_score := -INF
	for attempt in range(GameConfig.PICKUP_FAR_SAMPLE_COUNT):
		var prefer_edge := rng.randf() < GameConfig.PICKUP_EDGE_CHANCE
		var candidate := _sample_edge(rng) if prefer_edge else _sample_inner(rng)
		if not _is_valid(candidate, radius, occupied, avoid_player):
			continue
		var score := _far_score(candidate, avoid_player, rng)
		if score > best_score:
			best_score = score
			best = candidate
	if best != Vector2.INF:
		return best
	return _place_one(rng, occupied, radius, avoid_player)


func _far_score(pos: Vector2, avoid_player: Vector2, rng: RandomNumberGenerator) -> float:
	var score := pos.distance_to(avoid_player)
	if pos.distance_to(avoid_player) >= GameConfig.PICKUP_FAR_DISTANCE:
		score += 80.0
	if WallLayout.line_blocked(avoid_player, pos, 6.0):
		score += 140.0
	var mid := GameConfig.ARENA_SIZE * 0.5
	if (pos.x - mid.x) * (avoid_player.x - mid.x) < 0.0:
		score += 36.0
	if (pos.y - mid.y) * (avoid_player.y - mid.y) < 0.0:
		score += 24.0
	score += rng.randf() * 18.0
	return score


func _place_one(rng: RandomNumberGenerator, occupied: Array[Vector2], radius: float, avoid_player: Vector2) -> Vector2:
	for attempt in range(GameConfig.PICKUP_PLACE_ATTEMPTS):
		var prefer_edge := rng.randf() < GameConfig.PICKUP_EDGE_CHANCE
		var candidate := _sample_edge(rng) if prefer_edge else _sample_inner(rng)
		if _is_valid(candidate, radius, occupied, avoid_player):
			return candidate

	# Deterministic fallback: walk edge slots until one fits.
	var rect := playable_rect()
	var step := GameConfig.PICKUP_MIN_SEPARATION
	var y := rect.position.y
	while y <= rect.end.y:
		var x := rect.position.x
		while x <= rect.end.x:
			var on_edge := is_near_edge(Vector2(x, y))
			if on_edge and _is_valid(Vector2(x, y), radius, occupied, avoid_player):
				return Vector2(x, y)
			x += step
		y += step

	# Last resort: first valid inner sample, then a clamped centre-edge point.
	for attempt in range(40):
		var candidate := _sample_inner(rng)
		if _is_valid(candidate, radius, occupied, avoid_player):
			return candidate
	return Vector2(rect.position.x, rect.position.y)


func _is_valid(pos: Vector2, radius: float, occupied: Array[Vector2], avoid_player: Vector2) -> bool:
	if not playable_rect().has_point(pos):
		return false
	if not is_fully_on_screen(pos, radius):
		return false
	if not is_clear_of_hud(pos, radius):
		return false
	if overlaps_ability_popup(pos, radius):
		return false
	if pos.distance_to(avoid_player) < GameConfig.PICKUP_PLAYER_CLEARANCE:
		return false
	if WallLayout.circle_hits_blocker(pos, radius + GameConfig.WALL_CLEARANCE, true):
		return false
	for other in occupied:
		if pos.distance_to(other) < GameConfig.PICKUP_MIN_SEPARATION:
			return false
	return true


func _sample_edge(rng: RandomNumberGenerator) -> Vector2:
	var rect := playable_rect()
	var band := GameConfig.PICKUP_EDGE_BAND
	var side := rng.randi_range(0, 3)
	match side:
		0: # top
			return Vector2(rng.randf_range(rect.position.x, rect.end.x), rng.randf_range(rect.position.y, minf(rect.position.y + band, rect.end.y)))
		1: # bottom
			return Vector2(rng.randf_range(rect.position.x, rect.end.x), rng.randf_range(maxf(rect.end.y - band, rect.position.y), rect.end.y))
		2: # left
			return Vector2(rng.randf_range(rect.position.x, minf(rect.position.x + band, rect.end.x)), rng.randf_range(rect.position.y, rect.end.y))
		_: # right
			return Vector2(rng.randf_range(maxf(rect.end.x - band, rect.position.x), rect.end.x), rng.randf_range(rect.position.y, rect.end.y))


func _sample_inner(rng: RandomNumberGenerator) -> Vector2:
	var rect := playable_rect()
	var band := GameConfig.PICKUP_EDGE_BAND
	var inner := Rect2(
		rect.position + Vector2(band, band),
		rect.size - Vector2(band * 2.0, band * 2.0)
	)
	if inner.size.x < 8.0 or inner.size.y < 8.0:
		return Vector2(
			rng.randf_range(rect.position.x, rect.end.x),
			rng.randf_range(rect.position.y, rect.end.y)
		)
	return Vector2(
		rng.randf_range(inner.position.x, inner.end.x),
		rng.randf_range(inner.position.y, inner.end.y)
	)


func _default_rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return rng
