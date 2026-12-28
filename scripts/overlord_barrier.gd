extends "res://scripts/arena_wall.gd"

## Temporary Overlord barrier. Fades near the end so both players can read the drop.

var time_left: float = GameConfig.BARRIER_DURATION
var duration: float = GameConfig.BARRIER_DURATION


func setup_barrier(rect: Rect2) -> void:
	setup(rect, GameConfig.BARRIER_FILL, GameConfig.BARRIER_BORDER_COLOR, true)
	add_to_group("overlord_barriers")
	time_left = GameConfig.BARRIER_DURATION
	duration = GameConfig.BARRIER_DURATION
	WallLayout.register_barrier(rect)


func remaining_ratio() -> float:
	if duration <= 0.0:
		return 0.0
	return clampf(time_left / duration, 0.0, 1.0)


func _process(delta: float) -> void:
	time_left = maxf(time_left - delta, 0.0)
	var fade_t := 1.0
	if time_left < GameConfig.BARRIER_FADE_TIME:
		fade_t = clampf(time_left / GameConfig.BARRIER_FADE_TIME, 0.18, 1.0)
		fade_t *= 0.72 + 0.28 * sin(Time.get_ticks_msec() / 70.0)
	set_fade(fade_t)
	if time_left <= 0.0:
		WallLayout.unregister_barrier(block_rect)
		queue_free()


func _exit_tree() -> void:
	WallLayout.unregister_barrier(block_rect)
