extends CharacterBody2D

## Shared enemy behaviour. New types should extend this script.

var health: int = 1
var max_health: int = 1
var move_speed: float = 80.0
var body_radius: float = 12.0
var hit_flash: float = 0.0
var player: Node2D = null


func _ready() -> void:
	add_to_group("enemies")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1 + 2 + 16
	_resolve_player()


func _physics_process(delta: float) -> void:
	if hit_flash > 0.0:
		hit_flash = maxf(hit_flash - delta, 0.0)
	_resolve_player()
	_update_ai(delta)
	move_and_slide()
	_clamp_to_arena()
	_try_contact_player()
	_update_sprite()
	queue_redraw()


func setup_from_arena(player_node: Node2D) -> void:
	player = player_node


func take_damage(amount: int) -> void:
	health -= amount
	hit_flash = GameConfig.ENEMY_HIT_FLASH
	queue_redraw()
	if health <= 0:
		queue_free()


func _update_ai(_delta: float) -> void:
	velocity = Vector2.ZERO


func _resolve_player() -> void:
	if player != null and is_instance_valid(player):
		return
	var found := get_tree().get_first_node_in_group("player")
	if found is Node2D:
		player = found


func _clamp_to_arena() -> void:
	var margin := GameConfig.ARENA_MARGIN * 0.45
	var size := GameConfig.ARENA_SIZE
	global_position.x = clampf(global_position.x, margin, size.x - margin)
	# Keep enemies able to sit on edge pickups without sliding under the HUD.
	global_position.y = clampf(global_position.y, GameConfig.HUD_TOP + 8.0, size.y - margin)


func _try_contact_player() -> void:
	if player == null or not is_instance_valid(player):
		return
	if not player.has_method("try_hit"):
		return
	var reach := body_radius + GameConfig.PLAYER_RADIUS + 2.0
	if global_position.distance_to(player.global_position) <= reach:
		player.try_hit(global_position)


func _flash_color(base: Color) -> Color:
	if hit_flash > 0.0:
		return base.lerp(Color.WHITE, 0.75)
	return base


func _sprite() -> Sprite2D:
	return get_node_or_null("Sprite") as Sprite2D


func _update_sprite() -> void:
	var sprite := _sprite()
	if sprite == null:
		return
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(GameConfig.SPRITE_SCALE, GameConfig.SPRITE_SCALE)
	sprite.modulate = Color(1.6, 1.6, 1.6, 1.0) if hit_flash > 0.0 else Color.WHITE


func _facing_name(dir: Vector2) -> String:
	if dir.length() < 0.1:
		return "down"
	if absf(dir.x) > absf(dir.y):
		return "right" if dir.x >= 0.0 else "left"
	return "down" if dir.y >= 0.0 else "up"


func _draw() -> void:
	draw_rect(Rect2(-body_radius, body_radius - 2.0, body_radius * 2.0, 4.0), Color(0, 0, 0, 0.28), true)
