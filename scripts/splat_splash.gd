extends Node2D

## Short droplet burst. The lasting splat is already on the ground.

var kind := "red"
var life := GameConfig.SPLAT_SPLASH_TIME
var droplets: Array[Dictionary] = []


func setup(splat_kind: String, death: bool) -> void:
	kind = splat_kind
	life = GameConfig.SPLAT_DEATH_SPLASH_TIME if death else GameConfig.SPLAT_SPLASH_TIME
	var count := 26 if death else 5
	var reach := 210.0 if death else 36.0
	for i in range(count):
		var ang := randf() * TAU
		var speed := randf_range(reach * 1.8, reach * (4.2 if death else 3.4))
		droplets.append({
			"pos": Vector2.ZERO,
			"vel": Vector2(cos(ang), sin(ang)) * speed,
			"scale": randf_range(0.28, 0.52) * (1.7 if death else 1.0),
			"spin": randf_range(-6.0, 6.0),
			"rot": randf() * TAU,
		})
	queue_redraw()


func _process(delta: float) -> void:
	life = maxf(life - delta, 0.0)
	for drop in droplets:
		drop["pos"] = drop["pos"] + drop["vel"] * delta
		drop["vel"] = drop["vel"] * (1.0 - 4.5 * delta)
		drop["rot"] = float(drop["rot"]) + float(drop["spin"]) * delta
	queue_redraw()
	if life <= 0.0:
		queue_free()


func _draw() -> void:
	var tex: Texture2D = load("res://assets/splats/droplet_%s.png" % kind)
	if tex == null:
		return
	var span := GameConfig.SPLAT_DEATH_SPLASH_TIME if droplets.size() > 9 else GameConfig.SPLAT_SPLASH_TIME
	var fade := clampf(life / span, 0.0, 1.0)
	var tex_size := Vector2(tex.get_width(), tex.get_height())
	for drop in droplets:
		var size := 18.0 * GameConfig.SPLAT_DROPLET_FILL * float(drop["scale"])
		var draw_scale := size / maxf(tex_size.x, 1.0)
		draw_set_transform(drop["pos"], float(drop["rot"]), Vector2(draw_scale, draw_scale))
		draw_texture(tex, -tex_size * 0.5, Color(1, 1, 1, fade))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
