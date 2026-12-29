extends Area2D

var velocity := Vector2.ZERO
var life := GameConfig.BULLET_LIFETIME
var damage := GameConfig.BULLET_DAMAGE
var hurts_player := false


func setup_robot_shot(direction: Vector2) -> void:
	hurts_player = true
	life = GameConfig.ROBOT_SHOT_LIFETIME
	velocity = direction.normalized() * GameConfig.ROBOT_SHOT_SPEED
	collision_mask = 1 + 16
	if not is_in_group("robot_shots"):
		add_to_group("robot_shots")
	_refresh_sprite()
	var shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape != null and shape.shape is CircleShape2D:
		(shape.shape as CircleShape2D).radius = GameConfig.ROBOT_SHOT_RADIUS
	queue_redraw()


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_refresh_sprite()


func _refresh_sprite() -> void:
	var sprite := get_node_or_null("Sprite") as Sprite2D
	if sprite == null:
		return
	sprite.texture = load("res://assets/sprites/bullet.png")
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var draw_scale := GameConfig.draw_scale_for_texture(sprite.texture, GameConfig.BULLET_DRAW_SCALE, GameConfig.BULLET_SOURCE_SIZE)
	sprite.scale = Vector2(draw_scale, draw_scale)
	if hurts_player:
		sprite.modulate = Color(1.0, 0.42, 0.28, 1.0)
		sprite.visible = false


func _physics_process(delta: float) -> void:
	global_position += velocity * delta
	if hurts_player:
		queue_redraw()
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	var size := GameConfig.ARENA_SIZE
	if global_position.x < -20.0 or global_position.y < -20.0 or global_position.x > size.x + 20.0 or global_position.y > size.y + 20.0:
		queue_free()


func _draw() -> void:
	if not hurts_player:
		return
	# Drawn bolt so Robot fire reads clearly without new art files.
	draw_circle(Vector2.ZERO, GameConfig.ROBOT_SHOT_RADIUS + 2.0, Color(0.95, 0.28, 0.16, 0.95))
	draw_circle(Vector2.ZERO, GameConfig.ROBOT_SHOT_RADIUS * 0.45, Color(1.0, 0.86, 0.42, 1.0))
	var back := -velocity.normalized() * 10.0 if velocity.length() > 0.1 else Vector2.LEFT * 10.0
	draw_line(Vector2.ZERO, back, Color(1.0, 0.55, 0.22, 0.8), 3.0)


func _on_body_entered(body: Node) -> void:
	_try_hit(body)


func _on_area_entered(area: Area2D) -> void:
	_try_hit(area)
	if area.get_parent() != null:
		_try_hit(area.get_parent())


func _try_hit(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node is StaticBody2D or node.is_in_group("arena_walls") or node.is_in_group("overlord_barriers"):
		queue_free()
		return
	if hurts_player:
		if node.is_in_group("player") and node.has_method("try_hit"):
			node.try_hit(global_position)
			queue_free()
		return
	if node.is_in_group("enemies") and node.has_method("take_damage"):
		node.take_damage(damage)
		queue_free()
