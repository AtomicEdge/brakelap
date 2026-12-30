extends StaticBody2D

## Collision body for a wall or barrier. Tiles are drawn by the wall art pass.

var block_rect := Rect2()
var fill_color := GameConfig.WALL_FILL
var border_color := GameConfig.WALL_BORDER_COLOR
var fade := 1.0
var is_barrier := false
var area_kind := "lava"


func setup(rect: Rect2, fill: Color, border: Color, barrier: bool = false) -> void:
	block_rect = rect
	fill_color = fill
	border_color = border
	is_barrier = barrier
	collision_layer = 16
	collision_mask = 0
	position = rect.position + rect.size * 0.5
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	add_child(collider)
	z_index = -4 if not barrier else 3
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if is_barrier:
		_rebuild_barrier_tiles()
	queue_redraw()


func _ready() -> void:
	if is_barrier and get_node_or_null("Tiles") == null:
		_rebuild_barrier_tiles()


func set_fade(value: float) -> void:
	fade = clampf(value, 0.0, 1.0)
	modulate.a = fade
	queue_redraw()


func world_rect() -> Rect2:
	return block_rect


func uses_tiles() -> bool:
	return true


func _rebuild_barrier_tiles() -> void:
	var arena := get_tree().get_first_node_in_group("arena") if is_inside_tree() else null
	var area := area_kind
	if arena != null and arena.get("floor_kind") != null:
		area = String(arena.floor_kind)
	var tiles := get_node_or_null("Tiles") as Node2D
	if tiles == null:
		tiles = Node2D.new()
		tiles.name = "Tiles"
		add_child(tiles)
	for child in tiles.get_children():
		tiles.remove_child(child)
		child.free()
	# Local space is centred on the barrier body.
	tiles.position = -block_rect.size * 0.5
	WallArt.build_wall(tiles, Rect2(Vector2.ZERO, block_rect.size), area)


func _draw() -> void:
	if not is_barrier:
		return
	var local := Rect2(-block_rect.size * 0.5, block_rect.size)
	# Soft magenta wash so a temporary barrier still reads apart from maze walls.
	draw_rect(local, Color(0.72, 0.28, 0.62, 0.22 * fade), true)
