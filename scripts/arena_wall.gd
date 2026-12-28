extends StaticBody2D

## Solid colour wall or barrier block. No sprites; fill and border are drawn.

var block_rect := Rect2()
var fill_color := GameConfig.WALL_FILL
var border_color := GameConfig.WALL_BORDER_COLOR
var fade := 1.0
var is_barrier := false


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
	queue_redraw()


func set_fade(value: float) -> void:
	fade = clampf(value, 0.0, 1.0)
	modulate.a = fade
	queue_redraw()


func world_rect() -> Rect2:
	return block_rect


func _draw() -> void:
	var local := Rect2(-block_rect.size * 0.5, block_rect.size)
	var border := GameConfig.WALL_BORDER
	draw_rect(local.grow(border), Color(border_color.r, border_color.g, border_color.b, border_color.a * fade), true)
	draw_rect(local, Color(fill_color.r, fill_color.g, fill_color.b, fill_color.a * fade), true)
