extends Node2D

## Cosmetic Fireball flight from the Overlord marker to the flame strip.
## Damage still comes from the warning markers and burning blobs.

var velocity := Vector2.ZERO
var life: float = GameConfig.FIREBALL_FLIGHT_TIME

@onready var sprite: Sprite2D = $Sprite


func setup(origin: Vector2, target: Vector2) -> void:
	global_position = origin
	var delta := target - origin
	if delta.length() < 1.0:
		delta = Vector2.RIGHT
	life = GameConfig.FIREBALL_FLIGHT_TIME
	velocity = delta / life
	rotation = velocity.angle()
	_fit_sprite()


func _ready() -> void:
	add_to_group("fireball_fx")
	z_index = 4
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	GlowFx.attach(self)
	_fit_sprite()
	var glow := get_node_or_null("Glow") as Sprite2D
	GlowFx.apply(glow, GameConfig.GLOW_OVERLORD_FIRE_COLOR, GameConfig.GLOW_OVERLORD_FIRE_RADIUS, GameConfig.GLOW_OVERLORD_FIRE_ENERGY)


func _process(delta: float) -> void:
	global_position += velocity * delta
	life -= delta
	if life <= 0.0:
		queue_free()


func _fit_sprite() -> void:
	if sprite == null:
		sprite = get_node_or_null("Sprite") as Sprite2D
	if sprite == null:
		return
	sprite.texture = load(GameConfig.FIREBALL_TEXTURE)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.centered = true
	var draw_scale := GameConfig.FIREBALL_DRAW_SCALE
	if sprite.texture != null and sprite.texture.get_width() > 0:
		draw_scale = GameConfig.FIREBALL_DRAW_SCALE * GameConfig.FIREBALL_SOURCE_SIZE / float(sprite.texture.get_width())
	sprite.scale = Vector2(draw_scale, draw_scale)
