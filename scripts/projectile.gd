extends Area2D

var velocity := Vector2.ZERO
var life := GameConfig.BULLET_LIFETIME
var damage := GameConfig.BULLET_DAMAGE


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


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
	draw_circle(Vector2.ZERO, GameConfig.BULLET_RADIUS + 2.0, Color(1.0, 0.92, 0.45, 0.35))
	draw_circle(Vector2.ZERO, GameConfig.BULLET_RADIUS, Color(1.0, 0.95, 0.7, 1.0))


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
