extends Node2D

## Small heart row under the Champion. Stays upright and ignores walk sway.

var lives: int = GameConfig.PLAYER_LIVES
var flash_index: int = -1
var flash_left: float = 0.0


func _ready() -> void:
	z_index = 2
	z_as_relative = true


func set_lives(value: int) -> void:
	var next := clampi(value, 0, GameConfig.PLAYER_LIVES)
	if next < lives:
		flash_index = next
		flash_left = GameConfig.HEART_FLASH
	lives = next
	queue_redraw()


func _process(delta: float) -> void:
	position = Vector2(0.0, GameConfig.HEART_FEET_Y)
	rotation = 0.0
	scale = Vector2.ONE
	if flash_left > 0.0:
		flash_left = maxf(flash_left - delta, 0.0)
		queue_redraw()
		if flash_left <= 0.0:
			flash_index = -1


func _draw() -> void:
	var count := GameConfig.PLAYER_LIVES
	var size := GameConfig.HEART_SIZE
	var gap := GameConfig.HEART_GAP
	var total := float(count) * size + float(count - 1) * gap
	var origin_x := -total * 0.5 + size * 0.5
	for i in range(count):
		var centre := Vector2(origin_x + float(i) * (size + gap), 0.0)
		var filled := i < lives
		var colour := GameConfig.HEART_FILL if filled else GameConfig.HEART_EMPTY
		if i == flash_index and flash_left > 0.0:
			var pulse := flash_left / maxf(GameConfig.HEART_FLASH, 0.001)
			colour = Color(1.0, 0.92, 0.55, 1.0).lerp(GameConfig.HEART_EMPTY, 1.0 - pulse)
		_draw_heart(centre, size + 2.2, GameConfig.HEART_OUTLINE)
		_draw_heart(centre, size, colour)


func _draw_heart(centre: Vector2, size: float, colour: Color) -> void:
	var points := PackedVector2Array()
	var steps := 18
	for i in range(steps):
		var t := TAU * float(i) / float(steps)
		var x := 16.0 * pow(sin(t), 3.0)
		var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		points.append(centre + Vector2(x, y) * (size / 34.0))
	draw_colored_polygon(points, colour)
