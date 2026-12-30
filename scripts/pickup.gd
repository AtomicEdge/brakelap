extends Area2D

enum Kind { OBJECTIVE, POWERUP }

@export var kind: Kind = Kind.OBJECTIVE

var collected := false
var pulse := 0.0
var moving := false
var move_velocity := Vector2.ZERO
var countdown_left: float = 0.0
var countdown_max: float = 0.0
var countdown_active := false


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
	var shape := get_node("CollisionShape2D").shape as CircleShape2D
	if shape != null:
		shape.radius = GameConfig.OBJECTIVE_RADIUS if kind == Kind.OBJECTIVE else GameConfig.POWERUP_RADIUS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if kind == Kind.OBJECTIVE or kind == Kind.POWERUP:
		GlowFx.attach(self)
	_update_sprite()


func start_countdown(seconds: float = -1.0) -> void:
	if kind != Kind.OBJECTIVE:
		return
	countdown_max = seconds if seconds > 0.0 else randf_range(GameConfig.GEM_COUNTDOWN_MIN, GameConfig.GEM_COUNTDOWN_MAX)
	countdown_left = countdown_max
	countdown_active = true


func countdown_ratio() -> float:
	if not countdown_active or countdown_max <= 0.0:
		return 0.0
	return clampf(countdown_left / countdown_max, 0.0, 1.0)


func relocate_after_timeout(pos: Vector2) -> void:
	if collected:
		return
	global_position = pos
	start_countdown()
	if moving:
		start_moving()


func start_moving(direction: Vector2 = Vector2.ZERO) -> void:
	if kind != Kind.OBJECTIVE or GameConfig.GEM_MOVE_CHANCE <= 0.0:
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
	if countdown_active and not collected:
		countdown_left = maxf(countdown_left - delta, 0.0)
		if countdown_left <= 0.0:
			countdown_active = false
			var arena := get_tree().get_first_node_in_group("arena")
			if arena != null and arena.has_method("on_gem_expired"):
				arena.on_gem_expired(self)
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
	var bounced: Dictionary = WallLayout.bounce_circle(global_position, move_velocity, radius)
	global_position = bounced["position"]
	move_velocity = bounced["velocity"]


func is_collected() -> bool:
	return collected


func collect() -> void:
	if collected:
		return
	collected = true
	countdown_active = false
	set_deferred("monitoring", false)
	if kind == Kind.OBJECTIVE:
		visible = false
		var arena := get_tree().get_first_node_in_group("arena")
		if arena != null and arena.has_method("play_gem_ping"):
			arena.play_gem_ping()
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
	sprite.visible = not collected and not _held_by_demon()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var bob := 1.0 + 0.06 * sin(pulse)
	if kind == Kind.OBJECTIVE:
		sprite.texture = load(GameConfig.GEM_TEXTURE)
		var gem_scale := GameConfig.PICKUP_DRAW_SCALE
		if sprite.texture != null and sprite.texture.get_height() > 0:
			gem_scale = GameConfig.PICKUP_DRAW_SCALE * GameConfig.GEM_SOURCE_SIZE / float(sprite.texture.get_height())
		sprite.scale = Vector2(gem_scale, gem_scale) * bob
	else:
		sprite.texture = load("res://assets/sprites/powerup.png")
		var draw_scale := GameConfig.draw_scale_for_texture(sprite.texture, GameConfig.POWERUP_DRAW_SCALE, GameConfig.POWERUP_SOURCE_SIZE)
		sprite.scale = Vector2(draw_scale, draw_scale) * bob
	sprite.position.y = -2.0 * sin(pulse)
	var glow := get_node_or_null("Glow") as Sprite2D
	if kind == Kind.OBJECTIVE:
		var show_glow := not collected and not _held_by_demon()
		GlowFx.apply(glow, GameConfig.GLOW_GEM_COLOR, GameConfig.GLOW_GEM_RADIUS, GameConfig.GLOW_GEM_ENERGY if show_glow else 0.0)
	elif kind == Kind.POWERUP:
		GlowFx.apply(glow, GameConfig.GLOW_ORB_COLOR, GameConfig.GLOW_ORB_RADIUS, 0.0 if collected else GameConfig.GLOW_ORB_ENERGY)


func _held_by_demon() -> bool:
	if kind != Kind.OBJECTIVE or collected:
		return false
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == null or not is_instance_valid(enemy):
			continue
		if not enemy.has_method("is_overlapping_gem") or not enemy.is_overlapping_gem():
			continue
		if enemy.has_method("is_holding_gem") and enemy.is_holding_gem(self):
			return true
	return false


func _draw() -> void:
	if collected:
		return
	if _held_by_demon():
		if kind == Kind.OBJECTIVE and countdown_active:
			_draw_countdown_ring()
		return
	draw_set_transform(Vector2(0.0, 12.0), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 11.0, Color(0.05, 0.05, 0.04, 0.28))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if kind == Kind.OBJECTIVE and countdown_active:
		_draw_countdown_ring()


func _draw_countdown_ring() -> void:
	var ratio := countdown_ratio()
	var ring_r := GameConfig.GEM_RING_RADIUS
	draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 40, Color(0.12, 0.10, 0.08, 0.55), 5.0, true)
	var start := -PI * 0.5
	var sweep := TAU * ratio
	var colour := Color(0.98, 0.82, 0.22, 0.95)
	if ratio < 0.28:
		colour = Color(0.98, 0.38, 0.28, 0.95)
	elif ratio < 0.55:
		colour = Color(0.98, 0.62, 0.22, 0.95)
	if sweep > 0.02:
		draw_arc(Vector2.ZERO, ring_r, start, start + sweep, 36, colour, 4.0, true)
