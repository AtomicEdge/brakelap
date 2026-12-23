extends Control

## Brief shock ring and dust burst drawn at the token impact point.


func _draw() -> void:
	var result := get_parent()
	if result == null or not result.has_method("winner_token_path"):
		return
	var life: float = float(result.get("_dust_life"))
	if life <= 0.0:
		return
	var u := 1.0 - clampf(life / 0.28, 0.0, 1.0)
	var center := Vector2(640, 430)
	var radius := 36.0 + 150.0 * u
	var alpha := 0.55 * (1.0 - u)
	draw_arc(center, radius, 0.0, TAU, 48, Color(0.92, 0.88, 0.72, alpha), 7.0, true)
	draw_arc(center, radius * 0.62, 0.0, TAU, 40, Color(0.75, 0.7, 0.55, alpha * 0.7), 4.0, true)
	for i in range(10):
		var ang := float(i) / 10.0 * TAU + 0.3
		var dist := 20.0 + 90.0 * u
		var p := center + Vector2(cos(ang), sin(ang) * 0.45) * dist
		draw_circle(p, 5.0 * (1.0 - u) + 1.5, Color(0.78, 0.72, 0.58, alpha))
