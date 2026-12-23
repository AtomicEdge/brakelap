extends "res://scripts/enemy.gd"

## Slow blocker. Sits on an uncollected objective when one exists, otherwise
## cuts off the Player's path. Always shootable, so a camped pickup stays winnable.

var _sit_target: Node2D = null


func _ready() -> void:
	health = GameConfig.TANK_HEALTH
	max_health = GameConfig.TANK_HEALTH
	move_speed = GameConfig.TANK_SPEED
	body_radius = GameConfig.TANK_RADIUS
	super._ready()


func _update_ai(_delta: float) -> void:
	var target := _choose_target()
	if target == Vector2.INF:
		velocity = Vector2.ZERO
		return
	var offset := target - global_position
	if offset.length() <= GameConfig.TANK_SIT_DISTANCE:
		velocity = Vector2.ZERO
		return
	velocity = offset.normalized() * move_speed


func is_sitting_on_pickup() -> bool:
	return _sit_target != null and is_instance_valid(_sit_target) \
		and global_position.distance_to(_sit_target.global_position) <= GameConfig.TANK_SIT_DISTANCE + 6.0


func _choose_target() -> Vector2:
	_sit_target = _best_objective()
	if _sit_target != null:
		return _sit_target.global_position
	if player == null or not is_instance_valid(player):
		return Vector2.INF
	var ahead := Vector2.ZERO
	if player is CharacterBody2D:
		ahead = (player as CharacterBody2D).velocity
	if ahead.length() < 12.0:
		ahead = player.global_position - global_position
	if ahead.length() < 1.0:
		return player.global_position
	return player.global_position + ahead.normalized() * GameConfig.TANK_BLOCK_LOOKAHEAD


func _best_objective() -> Node2D:
	var best: Node2D = null
	var best_score := INF
	for node in get_tree().get_nodes_in_group("objectives"):
		if not (node is Node2D) or not is_instance_valid(node):
			continue
		if node.has_method("is_collected") and node.is_collected():
			continue
		var pickup := node as Node2D
		var score := global_position.distance_to(pickup.global_position)
		# Prefer a pickup the Player is already heading toward.
		if player != null and is_instance_valid(player):
			score += player.global_position.distance_to(pickup.global_position) * 0.35
		if score < best_score:
			best_score = score
			best = pickup
	return best


func _draw() -> void:
	var fill := _flash_color(Color(0.72, 0.38, 0.22, 1.0))
	var plate := _flash_color(Color(0.42, 0.22, 0.14, 1.0))
	draw_circle(Vector2.ZERO, body_radius, fill)
	draw_circle(Vector2.ZERO, body_radius - 7.0, plate)
	draw_circle(Vector2(-8, -6), 3.0, Color(0.95, 0.82, 0.4, 1.0))
	draw_circle(Vector2(8, -6), 3.0, Color(0.95, 0.82, 0.4, 1.0))
	draw_rect(Rect2(-12, 6, 24, 6), Color(0.2, 0.12, 0.08, 1.0), true)
	# Health pips so the Player can see the Tank is shootable.
	var pip_w := 5.0
	var total_w := float(max_health) * (pip_w + 2.0)
	var start_x := -total_w * 0.5
	for i in range(max_health):
		var col := Color(0.95, 0.35, 0.28, 1.0) if i < health else Color(0.2, 0.12, 0.1, 0.8)
		draw_rect(Rect2(start_x + float(i) * (pip_w + 2.0), -body_radius - 10.0, pip_w, 4.0), col, true)
