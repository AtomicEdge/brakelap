extends "res://scripts/enemy.gd"

## Fast, fragile chaser.


func _ready() -> void:
	health = GameConfig.GOBLIN_HEALTH
	max_health = GameConfig.GOBLIN_HEALTH
	move_speed = GameConfig.GOBLIN_SPEED
	body_radius = GameConfig.GOBLIN_RADIUS
	super._ready()


func _update_ai(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		velocity = Vector2.ZERO
		return
	var offset := player.global_position - global_position
	if offset.length() < 2.0:
		velocity = Vector2.ZERO
		return
	velocity = offset.normalized() * move_speed


func _draw() -> void:
	var fill := _flash_color(Color(0.38, 0.78, 0.32, 1.0))
	var shade := _flash_color(Color(0.18, 0.42, 0.16, 1.0))
	draw_circle(Vector2.ZERO, body_radius, fill)
	draw_circle(Vector2(-4, -3), 2.2, Color(0.08, 0.1, 0.08, 1.0))
	draw_circle(Vector2(4, -3), 2.2, Color(0.08, 0.1, 0.08, 1.0))
	draw_colored_polygon(PackedVector2Array([Vector2(-10, -8), Vector2(-16, -16), Vector2(-4, -10)]), shade)
	draw_colored_polygon(PackedVector2Array([Vector2(10, -8), Vector2(16, -16), Vector2(4, -10)]), shade)
	draw_arc(Vector2(0, 2), 5.0, 0.2, PI - 0.2, 8, Color(0.1, 0.18, 0.08, 1.0), 1.6)
