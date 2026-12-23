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


func _process(delta: float) -> void:
	pulse += delta * 3.2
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


func _draw() -> void:
	if collected:
		return
	if kind == Kind.OBJECTIVE:
		_draw_objective()
	else:
		_draw_powerup()


func _draw_objective() -> void:
	var bob := sin(pulse) * 2.0
	var glow := 0.35 + 0.15 * sin(pulse * 1.4)
	draw_circle(Vector2(0, bob), GameConfig.OBJECTIVE_RADIUS + 8.0, Color(0.98, 0.82, 0.28, glow * 0.35))
	var diamond := PackedVector2Array([
		Vector2(0, -14 + bob),
		Vector2(12, bob),
		Vector2(0, 14 + bob),
		Vector2(-12, bob),
	])
	draw_colored_polygon(diamond, Color(0.98, 0.8, 0.22, 1.0))
	draw_polyline(diamond + PackedVector2Array([diamond[0]]), Color(1.0, 0.95, 0.7, 1.0), 2.0)


func _draw_powerup() -> void:
	var bob := sin(pulse * 1.3) * 3.0
	draw_circle(Vector2(0, bob), GameConfig.POWERUP_RADIUS + 10.0, Color(0.35, 0.85, 1.0, 0.22))
	draw_circle(Vector2(0, bob), GameConfig.POWERUP_RADIUS, Color(0.28, 0.72, 0.98, 1.0))
	# Lightning bolt so it never reads as an objective diamond.
	var bolt := PackedVector2Array([
		Vector2(2, -10 + bob),
		Vector2(-5, 1 + bob),
		Vector2(0, 1 + bob),
		Vector2(-2, 10 + bob),
		Vector2(6, -1 + bob),
		Vector2(1, -1 + bob),
	])
	draw_colored_polygon(bolt, Color(0.95, 0.98, 1.0, 1.0))
