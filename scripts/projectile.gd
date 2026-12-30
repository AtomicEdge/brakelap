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
	GlowFx.attach(self)
	_refresh_sprite()


func _refresh_sprite() -> void:
	var sprite := get_node_or_null("Sprite") as Sprite2D
	if sprite == null:
		return
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if hurts_player:
		sprite.texture = load(GameConfig.FIREBALL_TEXTURE)
		sprite.visible = true
		sprite.modulate = Color.WHITE
		var fire_scale := GameConfig.DEMON_SHOT_DRAW_SCALE
		if sprite.texture != null and sprite.texture.get_width() > 0:
			fire_scale = GameConfig.DEMON_SHOT_DRAW_SCALE * GameConfig.FIREBALL_SOURCE_SIZE / float(sprite.texture.get_width())
		sprite.scale = Vector2(fire_scale, fire_scale)
	else:
		sprite.texture = load(GameConfig.BOLT_TEXTURE)
		sprite.visible = true
		sprite.modulate = Color.WHITE
		var draw_scale := GameConfig.draw_scale_for_texture(sprite.texture, GameConfig.BULLET_DRAW_SCALE, GameConfig.BULLET_SOURCE_SIZE)
		sprite.scale = Vector2(draw_scale, draw_scale)
	_refresh_glow()


func _refresh_glow() -> void:
	var glow := get_node_or_null("Glow") as Sprite2D
	if hurts_player:
		GlowFx.apply(glow, GameConfig.GLOW_DEMON_SHOT_COLOR, GameConfig.GLOW_DEMON_SHOT_RADIUS, GameConfig.GLOW_DEMON_SHOT_ENERGY)
	else:
		GlowFx.apply(glow, GameConfig.GLOW_BOLT_COLOR, GameConfig.GLOW_BOLT_RADIUS, GameConfig.GLOW_BOLT_ENERGY)


func _physics_process(delta: float) -> void:
	global_position += velocity * delta
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	var size := GameConfig.ARENA_SIZE
	if global_position.x < -20.0 or global_position.y < -20.0 or global_position.x > size.x + 20.0 or global_position.y > size.y + 20.0:
		queue_free()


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
		if hurts_player:
			_impact_burst(false)
		queue_free()
		return
	if hurts_player:
		if node.is_in_group("player") and node.has_method("try_hit"):
			node.try_hit(global_position)
			_impact_burst(true)
			queue_free()
		return
	if node.is_in_group("enemies") and node.has_method("take_damage"):
		node.take_damage(damage)
		queue_free()


func _impact_burst(full: bool) -> void:
	var arena := get_tree().get_first_node_in_group("arena")
	if arena != null and arena.has_method("fireball_impact"):
		arena.fireball_impact(global_position, velocity, full)
