extends Node2D

## Warning marker, then a burning blob. Hurts only the Champion, under normal hit rules.

var radius: float = GameConfig.flame_radius()
var warning_left: float = GameConfig.FLAME_WARNING_TIME
var burn_left: float = 0.0
var burning := false
var _pulse: float = 0.0

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	add_to_group("flame_patches")
	z_index = 2
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	GlowFx.attach(self)
	_show_warning()


func _process(delta: float) -> void:
	_pulse += delta * 6.0
	if not burning:
		warning_left = maxf(warning_left - delta, 0.0)
		_fit_sprite(GameConfig.flame_radius() * 2.0 * (1.0 + 0.04 * sin(_pulse)))
		if warning_left <= 0.0:
			_ignite()
	else:
		burn_left = maxf(burn_left - delta, 0.0)
		_fit_sprite(GameConfig.flame_radius() * 2.0 * (1.0 + 0.03 * sin(_pulse * 1.4)))
		_try_burn_champion()
		if burn_left <= 0.0:
			queue_free()
	var glow := get_node_or_null("Glow") as Sprite2D
	var energy := GameConfig.GLOW_FLAME_PATCH_ENERGY if burning else GameConfig.GLOW_FLAME_PATCH_ENERGY * 0.45
	GlowFx.apply(glow, GameConfig.GLOW_OVERLORD_FIRE_COLOR, GameConfig.GLOW_FLAME_PATCH_RADIUS, energy)
	queue_redraw()


func is_burning() -> bool:
	return burning


func contains_point(point: Vector2) -> bool:
	return global_position.distance_to(point) <= radius


func _ignite() -> void:
	burning = true
	burn_left = GameConfig.FLAME_BURN_TIME
	radius = GameConfig.flame_radius()
	var blob: Texture2D = load("res://assets/abilities/flame_blob.png")
	if sprite != null and blob != null:
		sprite.texture = blob
		sprite.modulate = Color.WHITE
	_fit_sprite(radius * 2.0)


func _try_burn_champion() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null or not player.has_method("try_hit"):
		return
	var reach := radius + GameConfig.PLAYER_RADIUS
	if global_position.distance_to((player as Node2D).global_position) <= reach:
		player.try_hit(global_position)


func _show_warning() -> void:
	burning = false
	radius = GameConfig.flame_radius()
	var ring: Texture2D = load("res://assets/abilities/warning_ring.png")
	if sprite != null and ring != null:
		sprite.texture = ring
		sprite.modulate = Color(1.0, 1.0, 1.0, 0.95)
	_fit_sprite(radius * 2.0)


func _fit_sprite(diameter: float) -> void:
	if sprite == null or sprite.texture == null:
		return
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var tex_size := float(sprite.texture.get_width())
	var scale := diameter / maxf(tex_size, 1.0)
	sprite.scale = Vector2(scale, scale)


func _draw() -> void:
	# Extra ground disc so the danger reads on grass, mud, and sand.
	if burning:
		draw_circle(Vector2.ZERO, radius * 0.92, Color(0.85, 0.22, 0.08, 0.22))
	else:
		var glow := 0.28 + 0.12 * sin(_pulse)
		draw_circle(Vector2.ZERO, radius, Color(1.0, 0.82, 0.2, glow))
