extends Node2D

## Visual floor props and wall stamps. No collision and no gameplay effect.

var floor_props: Array[Dictionary] = []
var wall_stamps: Array[Dictionary] = []
var decor_seed: int = 0


func build(area: String, seed_value: int, occupied: Array[Vector2] = []) -> void:
	decor_seed = seed_value if seed_value != 0 else 1
	floor_props.clear()
	wall_stamps.clear()
	for child in get_children():
		remove_child(child)
		child.free()
	var floor_rng := RandomNumberGenerator.new()
	floor_rng.seed = decor_seed
	var wall_rng := RandomNumberGenerator.new()
	wall_rng.seed = decor_seed ^ 0x9E3779B9
	_place_floor_props(area, floor_rng, occupied)
	_place_wall_stamps(area, wall_rng)


func floor_signature() -> String:
	var parts: PackedStringArray = []
	for prop in floor_props:
		parts.append("%s:%d:%d" % [prop["path"], int(round(prop["pos"].x)), int(round(prop["pos"].y))])
	return ",".join(parts)


func wall_signature() -> String:
	var parts: PackedStringArray = []
	for stamp in wall_stamps:
		parts.append("%s:%d:%d" % [stamp["path"], int(round(stamp["pos"].x)), int(round(stamp["pos"].y))])
	return ",".join(parts)


func _place_floor_props(area: String, rng: RandomNumberGenerator, occupied: Array[Vector2]) -> void:
	var paths := _floor_paths(area)
	if paths.is_empty():
		return
	var count := rng.randi_range(GameConfig.DECOR_FLOOR_COUNT_MIN, GameConfig.DECOR_FLOOR_COUNT_MAX)
	var placed: Array[Vector2] = []
	var host := Node2D.new()
	host.name = "FloorDecor"
	host.z_index = GameConfig.DECOR_FLOOR_Z
	add_child(host)
	for i in range(count):
		var path := paths[rng.randi_range(0, paths.size() - 1)]
		var texture: Texture2D = load(path)
		if texture == null:
			continue
		var size_px := rng.randf_range(GameConfig.DECOR_FLOOR_SIZE_MIN, GameConfig.DECOR_FLOOR_SIZE_MAX)
		var pos := _pick_floor_pos(rng, size_px, placed, occupied)
		if pos == Vector2.INF:
			continue
		var sprite := Sprite2D.new()
		sprite.name = "FloorProp%d" % i
		sprite.texture = texture
		sprite.centered = true
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var longest := float(maxi(texture.get_width(), texture.get_height()))
		var scale := size_px / maxf(longest, 1.0)
		sprite.scale = Vector2(scale, scale)
		sprite.rotation = rng.randf_range(-GameConfig.DECOR_FLOOR_ROTATION_MAX, GameConfig.DECOR_FLOOR_ROTATION_MAX)
		sprite.flip_h = rng.randf() < 0.5
		sprite.position = pos
		host.add_child(sprite)
		placed.append(pos)
		floor_props.append({"path": path, "pos": pos, "size": size_px})


func _place_wall_stamps(area: String, rng: RandomNumberGenerator) -> void:
	var paths := _wall_paths(area)
	if paths.is_empty():
		return
	var rects := WallLayout.all_blockers()
	var tile_count := 0
	for rect in rects:
		tile_count += _tile_count(rect)
	var want := int(round(float(tile_count) / GameConfig.DECOR_WALL_TILES_PER_STAMP))
	want = clampi(want, 1 if tile_count > 0 else 0, GameConfig.DECOR_WALL_STAMP_MAX)
	var host := Node2D.new()
	host.name = "WallDecor"
	host.z_index = GameConfig.DECOR_WALL_Z
	add_child(host)
	var slots := _stamp_slots(rects, rng)
	var used: Array[Vector2] = []
	var piece_counts: Dictionary = {}
	for rect in slots:
		if wall_stamps.size() >= want:
			break
		var key := _rect_key(rect)
		var tiles := _tile_count(rect)
		var cap := _stamp_cap(tiles)
		if int(piece_counts.get(key, 0)) >= cap:
			continue
		var path := paths[rng.randi_range(0, paths.size() - 1)]
		var texture: Texture2D = load(path)
		if texture == null:
			continue
		var stamp := _fit_stamp(rect, texture, rng, path)
		if stamp.is_empty():
			continue
		var pos: Vector2 = stamp["pos"]
		var too_close := false
		for other in used:
			if pos.distance_to(other) < 28.0:
				too_close = true
				break
		if too_close:
			continue
		var sprite := Sprite2D.new()
		sprite.name = "WallStamp%d" % wall_stamps.size()
		sprite.texture = texture
		sprite.centered = true
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sprite.scale = stamp["scale"]
		sprite.rotation = stamp["rotation"]
		sprite.position = pos
		sprite.modulate = Color(1, 1, 1, GameConfig.DECOR_WALL_STAMP_OPACITY)
		host.add_child(sprite)
		used.append(pos)
		piece_counts[key] = int(piece_counts.get(key, 0)) + 1
		wall_stamps.append({
			"path": path,
			"pos": pos,
			"rect": rect,
			"size": stamp["size"],
			"tiles": tiles,
		})


func _pick_floor_pos(rng: RandomNumberGenerator, size_px: float, placed: Array[Vector2], occupied: Array[Vector2]) -> Vector2:
	var radius := size_px * 0.5
	var inset := GameConfig.DECOR_FLOOR_EDGE_INSET + radius
	var top := GameConfig.HUD_TOP + radius + 8.0
	var size := GameConfig.ARENA_SIZE
	for _attempt in range(40):
		var pos := Vector2(
			rng.randf_range(inset, size.x - inset),
			rng.randf_range(top, size.y - inset)
		)
		if not _floor_pos_ok(pos, radius, placed, occupied):
			continue
		return pos
	return Vector2.INF


func _floor_pos_ok(pos: Vector2, radius: float, placed: Array[Vector2], occupied: Array[Vector2]) -> bool:
	if pos.distance_to(GameConfig.PLAYER_SPAWN) < GameConfig.DECOR_FLOOR_SPAWN_CLEARANCE + radius:
		return false
	if WallLayout.circle_hits_blocker(pos, radius + GameConfig.DECOR_FLOOR_WALL_CLEARANCE, true):
		return false
	if _near_perimeter(pos, radius):
		return false
	for other in placed:
		if pos.distance_to(other) < GameConfig.DECOR_FLOOR_SEPARATION:
			return false
	for other in occupied:
		if pos.distance_to(other) < radius + 22.0:
			return false
	return true


func _near_perimeter(pos: Vector2, radius: float) -> bool:
	var size := GameConfig.ARENA_SIZE
	var pad := radius + 18.0
	if pos.x < pad or pos.x > size.x - pad:
		return true
	if pos.y < GameConfig.SPAWN_MARKER_TOP + pad or pos.y > size.y - pad:
		return true
	return false


func _stamp_slots(rects: Array[Rect2], rng: RandomNumberGenerator) -> Array[Rect2]:
	var slots: Array[Rect2] = []
	for rect in rects:
		var tiles := _tile_count(rect)
		if tiles <= 1 and rng.randf() >= GameConfig.DECOR_WALL_SINGLE_TILE_CHANCE:
			continue
		var cap := _stamp_cap(tiles)
		for _i in range(cap):
			slots.append(rect)
	for i in range(slots.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := slots[i]
		slots[i] = slots[j]
		slots[j] = swap
	return slots


func _stamp_cap(tiles: int) -> int:
	if tiles <= GameConfig.DECOR_WALL_SMALL_PIECE_TILES:
		return GameConfig.DECOR_WALL_SMALL_PIECE_MAX
	return maxi(1, int(round(float(tiles) / GameConfig.DECOR_WALL_TILES_PER_STAMP)))


func _rect_key(rect: Rect2) -> String:
	return "%d:%d:%d:%d" % [int(round(rect.position.x)), int(round(rect.position.y)), int(round(rect.size.x)), int(round(rect.size.y))]


func _is_patch_stamp(path: String) -> bool:
	return path in GameConfig.DECOR_WALL_PATCH_STAMPS


func _fit_stamp(rect: Rect2, texture: Texture2D, rng: RandomNumberGenerator, path: String = "") -> Dictionary:
	var pad := 2.0
	var inner := Rect2(rect.position + Vector2(pad, pad), rect.size - Vector2(pad * 2.0, pad * 2.0))
	if inner.size.x < 8.0 or inner.size.y < 8.0:
		return {}
	var vertical := inner.size.y > inner.size.x + 4.0
	var tex_w := float(texture.get_width())
	var tex_h := float(texture.get_height())
	var rotation := 0.0
	if vertical and tex_w > tex_h:
		rotation = PI * 0.5
	elif not vertical and tex_h > tex_w + 8.0:
		rotation = PI * 0.5
	var draw_w := tex_h if absf(rotation) > 0.1 else tex_w
	var draw_h := tex_w if absf(rotation) > 0.1 else tex_h
	var fit := minf(inner.size.x / maxf(draw_w, 1.0), inner.size.y / maxf(draw_h, 1.0))
	var size_min := GameConfig.DECOR_WALL_PATCH_SIZE_MIN if _is_patch_stamp(path) else GameConfig.DECOR_WALL_STAMP_SIZE_MIN
	var size_max := GameConfig.DECOR_WALL_PATCH_SIZE_MAX if _is_patch_stamp(path) else GameConfig.DECOR_WALL_STAMP_SIZE_MAX
	var target := rng.randf_range(size_min, size_max)
	var longest := maxf(draw_w, draw_h)
	var scale := minf(fit, target / maxf(longest, 1.0))
	if scale <= 0.02:
		return {}
	var half := Vector2(draw_w, draw_h) * scale * 0.5
	if half.x * 2.0 > inner.size.x + 0.01 or half.y * 2.0 > inner.size.y + 0.01:
		return {}
	var pos := Vector2(
		rng.randf_range(inner.position.x + half.x, inner.end.x - half.x),
		rng.randf_range(inner.position.y + half.y, inner.end.y - half.y)
	)
	return {
		"pos": pos,
		"scale": Vector2(scale, scale),
		"rotation": rotation,
		"size": maxf(half.x, half.y) * 2.0,
	}


func _tile_count(rect: Rect2) -> int:
	var tile := GameConfig.DECOR_WALL_TILE
	return maxi(int(ceil(rect.size.x / tile)), 1) * maxi(int(ceil(rect.size.y / tile)), 1)


func _floor_paths(area: String) -> PackedStringArray:
	var paths: PackedStringArray = []
	for i in range(3):
		var path := "res://assets/decor/floor/floor_%s_%d.png" % [area, i]
		if ResourceLoader.exists(path):
			paths.append(path)
	return paths


func _wall_paths(area: String) -> PackedStringArray:
	var paths: PackedStringArray = []
	var count := 3 if area == "lava" else 4
	for i in range(count):
		var path := "res://assets/decor/wall/wall_%s_%d.png" % [area, i]
		if ResourceLoader.exists(path):
			paths.append(path)
	return paths
