extends Area2D

enum Kind { OBJECTIVE, POWERUP, MARACA }

@export var kind: Kind = Kind.OBJECTIVE

var collected := false
var pulse := 0.0
var moving := false
var move_velocity := Vector2.ZERO


func _ready() -> void:
	if kind == Kind.OBJECTIVE:
		add_to_group("objectives")
	else:
		add_to_group("powerups")
		if kind == Kind.MARACA:
			add_to_group("maracas")
	body_entered.connect(_on_body_entered)
	monitoring = true
	monitorable = true
	collision_layer = 8
	collision_mask = 1
	var shape := get_node("CollisionShape2D").shape as CircleShape2D
	if shape != null:
		shape.radius = GameConfig.OBJECTIVE_RADIUS if kind == Kind.OBJECTIVE else GameConfig.POWERUP_RADIUS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_update_sprite()


func start_moving(direction: Vector2 = Vector2.ZERO) -> void:
	if kind != Kind.OBJECTIVE:
		return
	moving = true
	if direction.length() < 0.1:
		var angle := randf() * TAU
		direction = Vector2(cos(angle), sin(angle))
	move_velocity = direction.normalized() * GameConfig.GEM_MOVE_SPEED


func is_moving() -> bool:
	return moving and not collected


func _process(delta: float) -> void:
	pulse += delta * 3.2
	if moving and not collected:
		_advance_moving(delta)
	_update_sprite()
	queue_redraw()


func _advance_moving(delta: float) -> void:
	var rect := PickupPlacer.playable_rect()
	var radius := GameConfig.OBJECTIVE_RADIUS
	global_position += move_velocity * delta
	if global_position.x - radius < rect.position.x:
		global_position.x = rect.position.x + radius
		move_velocity.x = absf(move_velocity.x)
	elif global_position.x + radius > rect.end.x:
		global_position.x = rect.end.x - radius
		move_velocity.x = -absf(move_velocity.x)
	if global_position.y - radius < rect.position.y:
		global_position.y = rect.position.y + radius
		move_velocity.y = absf(move_velocity.y)
	elif global_position.y + radius > rect.end.y:
		global_position.y = rect.end.y - radius
		move_velocity.y = -absf(move_velocity.y)
	if PickupPlacer.overlaps_ability_popup(global_position, radius):
		move_velocity = -move_velocity
		global_position += move_velocity.normalized() * 8.0


func is_collected() -> bool:
	return collected


func collect() -> void:
	if collected:
		return
	collected = true
	set_deferred("monitoring", false)
	if kind == Kind.OBJECTIVE:
		visible = false
		var arena := get_tree().get_first_node_in_group("arena")
		if arena != null and arena.has_method("on_objective_collected"):
			arena.on_objective_collected()
	elif kind == Kind.MARACA:
		var arena := get_tree().get_first_node_in_group("arena")
		if arena != null and arena.has_method("on_maraca_collected"):
			arena.on_maraca_collected()
		call_deferred("queue_free")
	else:
		var arena := get_tree().get_first_node_in_group("arena")
		if arena != null and arena.has_method("on_powerup_collected"):
			arena.on_powerup_collected()
		call_deferred("queue_free")


func _on_body_entered(body: Node) -> void:
	if collected:
		return
	if body.is_in_group("player"):
		collect()


func _update_sprite() -> void:
	var sprite := get_node_or_null("Sprite") as Sprite2D
	if sprite == null:
		return
	sprite.visible = not collected
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var bob := 1.0 + 0.06 * sin(pulse)
	if kind == Kind.OBJECTIVE:
		sprite.texture = load("res://assets/pickups/objective.png")
		sprite.scale = Vector2(GameConfig.PICKUP_DRAW_SCALE, GameConfig.PICKUP_DRAW_SCALE) * bob
	elif kind == Kind.MARACA:
		sprite.texture = load("res://assets/sprites/maraca.png")
		var maraca_scale := GameConfig.draw_scale_for_texture(sprite.texture, GameConfig.MARACA_DRAW_SCALE, GameConfig.MARACA_SOURCE_SIZE)
		sprite.scale = Vector2(maraca_scale, maraca_scale) * bob
	else:
		sprite.texture = load("res://assets/sprites/powerup.png")
		var draw_scale := GameConfig.draw_scale_for_texture(sprite.texture, GameConfig.POWERUP_DRAW_SCALE, GameConfig.POWERUP_SOURCE_SIZE)
		sprite.scale = Vector2(draw_scale, draw_scale) * bob
	sprite.position.y = -2.0 * sin(pulse)


func _draw() -> void:
	if collected:
		return
	draw_set_transform(Vector2(0.0, 12.0), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 11.0, Color(0.05, 0.05, 0.04, 0.28))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
