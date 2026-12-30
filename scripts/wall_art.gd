class_name WallArt
extends RefCounted

## Places area wall tiles as sprites. Collision stays on the wall rects.
## Sprites are used because canvas draws of these tiles stay blank in the arena viewport
## until a sprite has uploaded the texture.

const DESIGN_TILE := 32.0


static func tile_source_size() -> int:
	if ResolutionSettings.current_size.x >= 3840:
		return 64
	return 32


static func tile_path(area: String, piece: String) -> String:
	var source := tile_source_size()
	if piece == "pillar":
		return "res://assets/areas/%s/barrier/pillar_%d.png" % [area, source]
	return "res://assets/areas/%s/barrier/%d/%s.png" % [area, source, piece]


static func build_wall(host: Node2D, rect: Rect2, area: String, skip: Array = []) -> void:
	if rect.size.x < 1.0 or rect.size.y < 1.0:
		return
	var tile := DESIGN_TILE
	if rect.size.x <= tile + 2.0 and rect.size.y <= tile + 2.0:
		_place(host, rect, area, "pillar", rect, skip)
		return
	if rect.size.y <= tile + 3.0:
		_build_thin_horizontal(host, rect, area, tile, skip)
		return
	if rect.size.x <= tile + 3.0:
		_build_thin_vertical(host, rect, area, tile, skip)
		return
	_build_block(host, rect, area, tile, skip)


static func _build_thin_horizontal(host: Node2D, rect: Rect2, area: String, tile: float, skip: Array) -> void:
	var left := Rect2(rect.position, Vector2(minf(tile, rect.size.x), rect.size.y))
	var right := Rect2(Vector2(rect.end.x - minf(tile, rect.size.x), rect.position.y), Vector2(minf(tile, rect.size.x), rect.size.y))
	_place(host, left, area, "bl", left, skip)
	_place(host, right, area, "br", right, skip)
	var x := rect.position.x + tile
	while x < rect.end.x - tile + 0.01:
		var piece := Rect2(Vector2(x, rect.position.y), Vector2(minf(tile, rect.end.x - tile - x), rect.size.y))
		if piece.size.x > 0.5:
			_place(host, piece, area, "b", piece, skip)
		x += tile


static func _build_thin_vertical(host: Node2D, rect: Rect2, area: String, tile: float, skip: Array) -> void:
	var top := Rect2(rect.position, Vector2(rect.size.x, minf(tile, rect.size.y)))
	var bottom := Rect2(Vector2(rect.position.x, rect.end.y - minf(tile, rect.size.y)), Vector2(rect.size.x, minf(tile, rect.size.y)))
	_place(host, top, area, "tl", top, skip)
	_place(host, bottom, area, "bl", bottom, skip)
	var y := rect.position.y + tile
	while y < rect.end.y - tile + 0.01:
		var piece := Rect2(Vector2(rect.position.x, y), Vector2(rect.size.x, minf(tile, rect.end.y - tile - y)))
		if piece.size.y > 0.5:
			_place(host, piece, area, "l", piece, skip)
		y += tile


static func _build_block(host: Node2D, rect: Rect2, area: String, tile: float, skip: Array) -> void:
	var cols := maxi(int(ceil(rect.size.x / tile)), 1)
	var rows := maxi(int(ceil(rect.size.y / tile)), 1)
	for row in range(rows):
		for col in range(cols):
			var x := rect.position.x + float(col) * tile
			var y := rect.position.y + float(row) * tile
			var cell := Rect2(Vector2(x, y), Vector2(minf(tile, rect.end.x - x), minf(tile, rect.end.y - y)))
			if cell.size.x <= 0.5 or cell.size.y <= 0.5:
				continue
			var piece := "c"
			var left := col == 0
			var right := col == cols - 1
			var top := row == 0
			var bottom := row == rows - 1
			if top and left:
				piece = "tl"
			elif top and right:
				piece = "tr"
			elif bottom and left:
				piece = "bl"
			elif bottom and right:
				piece = "br"
			elif top:
				piece = "t"
			elif bottom:
				piece = "b"
			elif left:
				piece = "l"
			elif right:
				piece = "r"
			_place(host, cell, area, piece, cell, skip)


static func _place(host: Node2D, dest: Rect2, area: String, piece: String, clip: Rect2, skip: Array) -> void:
	var draw_rect := dest.intersection(clip)
	if draw_rect.size.x <= 0.2 or draw_rect.size.y <= 0.2:
		return
	for other in skip:
		if other is Rect2 and (other as Rect2).intersects(draw_rect):
			_place_minus(host, draw_rect, dest, area, piece, other)
			return
	_place_raw(host, draw_rect, dest, area, piece)


static func _place_minus(host: Node2D, draw_rect: Rect2, dest: Rect2, area: String, piece: String, skip: Rect2) -> void:
	var overlap := draw_rect.intersection(skip)
	if overlap.size.x <= 0.2 or overlap.size.y <= 0.2:
		_place_raw(host, draw_rect, dest, area, piece)
		return
	if overlap.position.y > draw_rect.position.y + 0.2:
		_place_raw(host, Rect2(draw_rect.position, Vector2(draw_rect.size.x, overlap.position.y - draw_rect.position.y)), dest, area, piece)
	if overlap.end.y < draw_rect.end.y - 0.2:
		_place_raw(host, Rect2(Vector2(draw_rect.position.x, overlap.end.y), Vector2(draw_rect.size.x, draw_rect.end.y - overlap.end.y)), dest, area, piece)
	if overlap.position.x > draw_rect.position.x + 0.2:
		_place_raw(host, Rect2(Vector2(draw_rect.position.x, overlap.position.y), Vector2(overlap.position.x - draw_rect.position.x, overlap.size.y)), dest, area, piece)
	if overlap.end.x < draw_rect.end.x - 0.2:
		_place_raw(host, Rect2(Vector2(overlap.end.x, overlap.position.y), Vector2(draw_rect.end.x - overlap.end.x, overlap.size.y)), dest, area, piece)


static func _place_raw(host: Node2D, draw_rect: Rect2, dest: Rect2, area: String, piece: String) -> void:
	if draw_rect.size.x <= 0.2 or draw_rect.size.y <= 0.2:
		return
	var tex: Texture2D = load(tile_path(area, piece))
	if tex == null:
		return
	var src_size := Vector2(tex.get_width(), tex.get_height())
	var uv_pos := Vector2(
		(draw_rect.position.x - dest.position.x) / maxf(dest.size.x, 0.001) * src_size.x,
		(draw_rect.position.y - dest.position.y) / maxf(dest.size.y, 0.001) * src_size.y
	)
	var uv_size := Vector2(
		draw_rect.size.x / maxf(dest.size.x, 0.001) * src_size.x,
		draw_rect.size.y / maxf(dest.size.y, 0.001) * src_size.y
	)
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.region_enabled = true
	sprite.region_rect = Rect2(uv_pos, uv_size)
	sprite.position = draw_rect.position
	sprite.scale = Vector2(
		draw_rect.size.x / maxf(uv_size.x, 0.001),
		draw_rect.size.y / maxf(uv_size.y, 0.001)
	)
	host.add_child(sprite)
