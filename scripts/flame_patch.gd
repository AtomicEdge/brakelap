extends Node2D

## Meteor ultimate: rune warning, incoming meteor, then a burning ground patch.

var radius: float = GameConfig.flame_ult_radius()
var warning_left: float = GameConfig.FLAME_ULT_WARNING
var burn_left: float = 0.0
var fade_left: float = 0.0
var burning := false
var fading := false
var meteor_from_left := false
var _pulse: float = 0.0
var _meteor: Sprite2D = null
var _meteor_light: PointLight2D = null
var _meteor_left: float = 0.0
var _meteor_origin: Vector2 = Vector2.ZERO
var _embers: Array[Dictionary] = []
var _flash_left: float = 0.0

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	add_to_group("flame_patches")
	z_index = 2
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	GlowFx.attach(self)
	meteor_from_left = _corner_is_left(global_position)
	_show_warning()


func _process(delta: float) -> void:
	_pulse += delta * 6.0
	if fading:
		fade_left = maxf(fade_left - delta, 0.0)
		var fade := fade_left / maxf(GameConfig.FLAME_ULT_FADE, 0.001)
		modulate.a = fade
		_fit_sprite(GameConfig.FLAME_ULT_DIAMETER)
		_apply_burn_light(fade)
		if fade_left <= 0.0:
			queue_free()
		queue_redraw()
		return
	if not burning:
		warning_left = maxf(warning_left - delta, 0.0)
		_fit_sprite(GameConfig.FLAME_ULT_DIAMETER * (1.0 + 0.035 * sin(_pulse)))
		_apply_warn_light()
		if warning_left <= GameConfig.FLAME_ULT_METEOR_TIME and _meteor == null:
			_spawn_meteor()
		if _meteor != null:
			_update_meteor(delta)
		if warning_left <= 0.0:
			_impact()
	else:
		burn_left = maxf(burn_left - delta, 0.0)
		var flicker := 1.0 + 0.025 * sin(_pulse * 1.7) + 0.012 * sin(_pulse * 3.3)
		_fit_sprite(GameConfig.FLAME_ULT_DIAMETER * flicker)
		if sprite != null:
			sprite.modulate.a = 0.90 + 0.10 * sin(_pulse * 2.1)
		_try_burn_champion()
		_apply_burn_light(1.0)
		if burn_left <= 0.0:
			_begin_fade()
	if _flash_left > 0.0:
		_flash_left = maxf(_flash_left - delta, 0.0)
	_update_embers(delta)
	queue_redraw()


func is_burning() -> bool:
	return burning and not fading


func contains_point(point: Vector2) -> bool:
	return global_position.distance_to(point) <= radius


func meteor_comes_from_left() -> bool:
	return meteor_from_left


static func _corner_is_left(target: Vector2) -> bool:
	var left := Vector2(0.0, GameConfig.HUD_TOP)
	var right := Vector2(GameConfig.ARENA_SIZE.x, GameConfig.HUD_TOP)
	return target.distance_to(left) <= target.distance_to(right)


func _show_warning() -> void:
	burning = false
	radius = GameConfig.flame_ult_radius()
	var ring: Texture2D = load(GameConfig.FLAME_ULT_RING_TEXTURE)
	if sprite != null and ring != null:
		sprite.texture = ring
		sprite.modulate = Color(1.0, 1.0, 1.0, 0.96)
	_fit_sprite(GameConfig.FLAME_ULT_DIAMETER)


func _spawn_meteor() -> void:
	_meteor_origin = Vector2(36.0, GameConfig.HUD_TOP - 28.0) if meteor_from_left else Vector2(GameConfig.ARENA_SIZE.x - 36.0, GameConfig.HUD_TOP - 28.0)
	_meteor = Sprite2D.new()
	_meteor.name = "Meteor"
	_meteor.texture = load(GameConfig.FLAME_ULT_METEOR_TEXTURE)
	_meteor.centered = true
	_meteor.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_meteor.flip_h = meteor_from_left
	_meteor.z_index = 6
	add_child(_meteor)
	_meteor.global_position = _meteor_origin
	_meteor_light = GlowFx.attach_light(_meteor, "MeteorLight")
	_meteor_left = GameConfig.FLAME_ULT_METEOR_TIME
	_fit_meteor()
	_aim_meteor(global_position - _meteor_origin)


func _update_meteor(delta: float) -> void:
	if _meteor == null:
		return
	_meteor_left = maxf(_meteor_left - delta, 0.0)
	var u := 1.0 - (_meteor_left / maxf(GameConfig.FLAME_ULT_METEOR_TIME, 0.001))
	_meteor.global_position = _meteor_origin.lerp(global_position, clampf(u, 0.0, 1.0))
	_aim_meteor(global_position - _meteor_origin)
	if _meteor_light != null:
		GlowFx.apply_light(_meteor_light, Color(1.0, 0.55, 0.16, 1.0), 78.0, 2.6)


func _aim_meteor(travel: Vector2) -> void:
	if _meteor == null or travel.length() < 0.1:
		return
	var forward := Vector2(1.0, 1.0).normalized() if meteor_from_left else Vector2(-1.0, 1.0).normalized()
	_meteor.rotation = travel.angle() - forward.angle()
	_fit_meteor()


func _fit_meteor() -> void:
	if _meteor == null or _meteor.texture == null:
		return
	var tex := float(maxi(_meteor.texture.get_width(), _meteor.texture.get_height()))
	var scale := GameConfig.FLAME_ULT_METEOR_SIZE / maxf(tex, 1.0)
	_meteor.scale = Vector2(scale, scale)


func _impact() -> void:
	if _meteor != null and is_instance_valid(_meteor):
		_meteor.queue_free()
	_meteor = null
	_meteor_light = null
	burning = true
	burn_left = GameConfig.FLAME_BURN_TIME
	radius = GameConfig.flame_ult_radius()
	_flash_left = 0.12
	_spawn_embers()
	var fire: Texture2D = load(GameConfig.FLAME_ULT_FIRE_TEXTURE)
	if sprite != null and fire != null:
		sprite.texture = fire
		sprite.modulate = Color.WHITE
	_fit_sprite(GameConfig.FLAME_ULT_DIAMETER)
	var arena := get_tree().get_first_node_in_group("arena")
	if arena != null and arena.has_method("start_shake"):
		arena.start_shake(GameConfig.FLAME_ULT_SHAKE_TIME, GameConfig.FLAME_ULT_SHAKE_AMP)
	var abilities := arena.get_node_or_null("OverlordAbilities") if arena != null else null
	if abilities != null and abilities.has_method("_play_sfx"):
		abilities._play_sfx(GameConfig.POWER_FIRE_SFX)
	_try_burn_champion()


func _begin_fade() -> void:
	fading = true
	burning = false
	fade_left = GameConfig.FLAME_ULT_FADE


func _try_burn_champion() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null or not player.has_method("try_hit"):
		return
	var reach := radius + GameConfig.PLAYER_RADIUS
	if global_position.distance_to((player as Node2D).global_position) <= reach:
		player.try_hit(global_position)


func _apply_warn_light() -> void:
	var glow := get_node_or_null("Glow") as Sprite2D
	GlowFx.apply(glow, Color(1.0, 0.22, 0.12, 1.0), radius * 0.92, GameConfig.FLAME_ULT_WARN_LIGHT_ENERGY)


func _apply_burn_light(strength: float) -> void:
	var glow := get_node_or_null("Glow") as Sprite2D
	var light_radius := radius * GameConfig.FLAME_ULT_LIGHT_RADIUS_MULT
	GlowFx.apply(glow, Color(1.0, 0.52, 0.16, 1.0), light_radius, GameConfig.FLAME_ULT_LIGHT_ENERGY * strength)


func _fit_sprite(diameter: float) -> void:
	if sprite == null or sprite.texture == null:
		return
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var tex_size := float(maxi(sprite.texture.get_width(), sprite.texture.get_height()))
	var scale := diameter / maxf(tex_size, 1.0)
	sprite.scale = Vector2(scale, scale)


func _spawn_embers() -> void:
	_embers.clear()
	for i in range(GameConfig.FLAME_ULT_EMBER_COUNT):
		var angle := TAU * float(i) / float(GameConfig.FLAME_ULT_EMBER_COUNT) + randf_range(-0.2, 0.2)
		_embers.append({
			"pos": Vector2.ZERO,
			"vel": Vector2.RIGHT.rotated(angle) * randf_range(70.0, 160.0),
			"life": randf_range(0.22, 0.40),
		})


func _update_embers(delta: float) -> void:
	for ember in _embers:
		ember["life"] = maxf(float(ember["life"]) - delta, 0.0)
		ember["pos"] = (ember["pos"] as Vector2) + (ember["vel"] as Vector2) * delta


func _draw() -> void:
	if not burning and not fading:
		draw_circle(Vector2.ZERO, radius * 0.92, Color(0.72, 0.08, 0.06, 0.16 + 0.05 * sin(_pulse)))
	if _flash_left > 0.0:
		var flash := _flash_left / 0.12
		draw_circle(Vector2.ZERO, radius * (0.35 + 0.55 * (1.0 - flash)), Color(1.0, 0.86, 0.42, 0.55 * flash))
	for ember in _embers:
		var life := float(ember["life"])
		if life <= 0.0:
			continue
		draw_circle(ember["pos"] as Vector2, 2.4, Color(1.0, 0.62, 0.18, clampf(life / 0.28, 0.0, 1.0)))
