extends Area2D

var velocity := Vector2.ZERO
var life := GameConfig.BULLET_LIFETIME
var damage := GameConfig.BULLET_DAMAGE


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var sprite := get_node_or_null("Sprite") as Sprite2D
	if sprite != null:
		sprite.texture = load("res://assets/sprites/bullet.png")
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var draw_scale := GameConfig.draw_scale_for_texture(sprite.texture, GameConfig.BULLET_DRAW_SCALE, GameConfig.BULLET_SOURCE_SIZE)
		sprite.scale = Vector2(draw_scale, draw_scale)


func _physics_process(delta: float) -> void:
	global_position += velocity * delta
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	var size := GameConfig.ARENA_SIZE
	if global_position.x < -20.0 or global_position.y < -20.0 or global_position.x > size.x + 20.0 or global_position.y > size.y + 20.0:
		queue_free()


func _draw() -> void:
	pass


func _on_body_entered(body: Node) -> void:
	_try_hit(body)


func _on_area_entered(area: Area2D) -> void:
	_try_hit(area)
	if area.get_parent() != null:
		_try_hit(area.get_parent())


func _try_hit(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.is_in_group("enemies") and node.has_method("take_damage"):
		node.take_damage(damage)
		queue_free()
