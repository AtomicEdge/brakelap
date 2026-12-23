extends Area2D

enum Kind { OBJECTIVE, POWERUP, MARACA }

@export var kind: Kind = Kind.OBJECTIVE

var collected := false
var pulse := 0.0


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


func _process(delta: float) -> void:
	pulse += delta * 3.2
	_update_sprite()
	queue_redraw()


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
