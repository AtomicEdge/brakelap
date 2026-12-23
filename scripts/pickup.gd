extends Area2D

enum Kind { OBJECTIVE, POWERUP }

@export var kind: Kind = Kind.OBJECTIVE

var collected := false
var pulse := 0.0


func _ready() -> void:
	if kind == Kind.OBJECTIVE:
		add_to_group("objectives")
	else:
		add_to_group("powerups")
	body_entered.connect(_on_body_entered)
	monitoring = true
	monitorable = true
	collision_layer = 8
	collision_mask = 1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(GameConfig.SPRITE_SCALE, GameConfig.SPRITE_SCALE)
	var frame := 1 if sin(pulse) > 0.0 else 0
	if kind == Kind.OBJECTIVE:
		sprite.texture = load("res://assets/sprites/objective_%d.png" % frame)
	else:
		sprite.texture = load("res://assets/sprites/powerup_%d.png" % frame)
	sprite.position.y = -2.0 * float(frame)


func _draw() -> void:
	if collected:
		return
	draw_rect(Rect2(-10, 12, 20, 4), Color(0, 0, 0, 0.25), true)
