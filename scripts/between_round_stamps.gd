extends Control

## Draws the five round circles above the dark background.


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var start := Vector2(340.0, 430.0)
	var font := ThemeDB.fallback_font
	for i in range(GameConfig.MATCH_ROUNDS):
		var center := start + Vector2(float(i) * 150.0, 0.0)
		var filled := i < Session.round_winners.size()
		var winner := Session.round_winners[i] if filled else 0
		var fill := Color(0.22, 0.16, 0.10, 1.0)
		var ring := Color(0.96, 0.84, 0.48, 1.0)
		var ink := Color(1.0, 0.95, 0.78, 1.0)
		if winner == 1:
			fill = Color(0.42, 0.28, 0.08, 1.0)
			ring = Color(1.0, 0.82, 0.28, 1.0)
			ink = Color(1.0, 0.94, 0.62, 1.0)
		elif winner == 2:
			fill = Color(0.08, 0.24, 0.38, 1.0)
			ring = Color(0.42, 0.82, 1.0, 1.0)
			ink = Color(0.78, 0.94, 1.0, 1.0)
		draw_circle(center, 46.0, fill)
		draw_arc(center, 46.0, 0.0, TAU, 40, ring, 4.0, true)
		if filled:
			var stamp := "P%d" % winner
			var text_size := font.get_string_size(stamp, HORIZONTAL_ALIGNMENT_LEFT, -1, 30)
			var baseline := center + Vector2(-text_size.x * 0.5, text_size.y * 0.35)
			draw_string(font, baseline, stamp, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, ink)
