extends Node2D

var frames: Array[Texture2D] = []
var frame := 0
var timer := 0.0

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	z_index = 8
	frames = [
		load("res://assets/sprites/spawn_0.png"),
		load("res://assets/sprites/spawn_1.png"),
		load("res://assets/sprites/spawn_2.png"),
	]
	sprite.texture = frames[0]
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var draw_scale := GameConfig.draw_scale_for_texture(sprite.texture, GameConfig.SPAWN_DRAW_SCALE, GameConfig.SPAWN_SOURCE_SIZE)
	sprite.scale = Vector2(draw_scale, draw_scale)


func _process(delta: float) -> void:
	timer += delta
	if timer >= 0.12:
		timer = 0.0
		frame += 1
		if frame >= frames.size():
			queue_free()
			return
		sprite.texture = frames[frame]
		modulate.a = 1.0 - float(frame) * 0.2
