extends Node2D

## Expanding golden shockwave, trailing ring, light flood, arena flash, and sparks.

var life: float = GameConfig.PULSE_DURATION
var duration: float = GameConfig.PULSE_DURATION
var _light: PointLight2D = null
var _tint_layer: CanvasLayer = null
var _tint: ColorRect = null
var _sparks: Array[Dictionary] = []
var _started_ms: int = 0


func _ready() -> void:
	z_index = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	_started_ms = Time.get_ticks_msec()
	GlowFx.attach(self)
	_light = GlowFx.attach_light(self, "PulseLight")
	_spawn_tint()
	_spawn_sparks()
	_refresh_flash(0.0)
	queue_redraw()


func _process(_delta: float) -> void:
	var elapsed := _elapsed()
	life = maxf(duration - elapsed, 0.0)
	var t := clampf(elapsed / maxf(duration, 0.001), 0.0, 1.0)
	_refresh_flash(t)
	_update_tint(elapsed)
	_update_sparks(_real_delta())
	queue_redraw()
	if life <= 0.0:
		_clear_tint()
		queue_free()


func _exit_tree() -> void:
	_clear_tint()


func _elapsed() -> float:
	return float(Time.get_ticks_msec() - _started_ms) / 1000.0


func _real_delta() -> float:
	var scale := Engine.time_scale
	if scale <= 0.001:
		return 1.0 / 60.0
	return get_process_delta_time() / scale


func _refresh_flash(t: float) -> void:
	var expand := clampf(t / 0.22, 0.0, 1.0)
	var fade := 1.0 - clampf((t - 0.10) / 0.90, 0.0, 1.0)
	var radius := lerpf(GameConfig.PULSE_FLASH_RADIUS * 0.22, GameConfig.PULSE_VISUAL_RADIUS, expand)
	var glow := get_node_or_null("Glow") as Sprite2D
	GlowFx.apply(glow, GameConfig.PULSE_COLOR, radius, GameConfig.PULSE_FLASH_ENERGY * fade)
	if _light != null:
		_light.enabled = fade > 0.02
		_light.color = GameConfig.PULSE_COLOR
		_light.energy = GameConfig.PULSE_LIGHT_ENERGY * fade
		var light_radius := lerpf(48.0, GameConfig.PULSE_LIGHT_RADIUS, expand)
		_light.texture_scale = (light_radius * 2.0) / float(GameConfig.LIGHT_TEXTURE_SIZE)
		_light.blend_mode = Light2D.BLEND_MODE_ADD


func _spawn_tint() -> void:
	var arena := get_parent()
	if arena == null:
		return
	_tint_layer = CanvasLayer.new()
	_tint_layer.name = "PulseTint"
	_tint_layer.layer = 0
	_tint_layer.follow_viewport_enabled = true
	arena.add_child(_tint_layer)
	_tint = ColorRect.new()
	_tint.name = "Tint"
	_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint.position = Vector2.ZERO
	_tint.size = GameConfig.ARENA_SIZE
	_tint.color = GameConfig.PULSE_TINT_COLOR
	_tint_layer.add_child(_tint)


func _update_tint(elapsed: float) -> void:
	if _tint == null:
		return
	var peak := GameConfig.PULSE_TINT_TIME
	var alpha := GameConfig.PULSE_TINT_COLOR.a
	if elapsed < peak * 0.28:
		alpha *= elapsed / maxf(peak * 0.28, 0.001)
	else:
		alpha *= clampf(1.0 - (elapsed - peak * 0.28) / maxf(peak, 0.001), 0.0, 1.0)
	var colour := GameConfig.PULSE_TINT_COLOR
	colour.a = alpha
	_tint.color = colour
	_tint.visible = alpha > 0.01


func _clear_tint() -> void:
	if _tint_layer != null and is_instance_valid(_tint_layer):
		_tint_layer.queue_free()
	_tint_layer = null
	_tint = null


func _spawn_sparks() -> void:
	_sparks.clear()
	for i in range(GameConfig.PULSE_SPARK_COUNT):
		var angle := TAU * float(i) / float(GameConfig.PULSE_SPARK_COUNT) + randf_range(-0.16, 0.16)
		_sparks.append({
			"pos": Vector2.ZERO,
			"vel": Vector2.RIGHT.rotated(angle) * randf_range(GameConfig.PULSE_SPARK_SPEED * 0.62, GameConfig.PULSE_SPARK_SPEED),
			"life": GameConfig.PULSE_SPARK_TIME,
			"size": randf_range(2.2, 4.4),
		})


func _update_sparks(delta: float) -> void:
	for spark in _sparks:
		spark["life"] = maxf(float(spark["life"]) - delta, 0.0)
		spark["pos"] = (spark["pos"] as Vector2) + (spark["vel"] as Vector2) * delta
		spark["vel"] = (spark["vel"] as Vector2) * 0.94


func _draw() -> void:
	var elapsed := _elapsed()
	var t := clampf(elapsed / maxf(duration, 0.001), 0.0, 1.0)
	var expand := clampf(t / 0.22, 0.0, 1.0)
	var fade := 1.0 - clampf((t - 0.10) / 0.90, 0.0, 1.0)
	var radius := GameConfig.PULSE_VISUAL_RADIUS * expand
	var colour := GameConfig.PULSE_COLOR
	colour.a = 0.98 * fade
	draw_arc(Vector2.ZERO, maxf(radius, 2.0), 0.0, TAU, 80, colour, GameConfig.PULSE_RING_WIDTH, true)
	var core := colour
	core.a = 0.42 * fade
	draw_circle(Vector2.ZERO, maxf(radius * 0.16, 8.0), core)
	var trail_t := clampf((elapsed - GameConfig.PULSE_TRAIL_DELAY) / maxf(GameConfig.PULSE_TRAIL_TIME, 0.001), 0.0, 1.0)
	if trail_t > 0.0:
		var trail_fade := 1.0 - clampf((trail_t - 0.18) / 0.82, 0.0, 1.0)
		var trail_colour := GameConfig.PULSE_COLOR
		trail_colour.a = 0.72 * trail_fade * fade
		var trail_radius := GameConfig.PULSE_VISUAL_RADIUS * trail_t
		draw_arc(Vector2.ZERO, maxf(trail_radius, 2.0), 0.0, TAU, 72, trail_colour, GameConfig.PULSE_TRAIL_WIDTH, true)
	for spark in _sparks:
		var spark_life := float(spark["life"])
		if spark_life <= 0.0:
			continue
		var spark_colour := GameConfig.PULSE_COLOR
		spark_colour.a = clampf(spark_life / GameConfig.PULSE_SPARK_TIME, 0.0, 1.0)
		draw_circle(spark["pos"] as Vector2, float(spark["size"]), spark_colour)
