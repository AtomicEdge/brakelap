extends "res://scripts/enemy.gd"

## Slow blocker. Shown as the Robot. Sits on an uncollected objective when one
## exists, otherwise cuts off the Player's path. Always shootable.


var _sit_target: Node2D = null
var _shot_cooldown: float = 0.0
var shots_fired: int = 0
var armour: int = 0
var max_armour: int = 0


func _ready() -> void:
	health = GameConfig.TANK_HEALTH
	max_health = GameConfig.TANK_HEALTH
	armour = GameConfig.TANK_ARMOUR
	max_armour = GameConfig.TANK_ARMOUR
	move_speed = GameConfig.TANK_SPEED
	body_radius = GameConfig.TANK_RADIUS
	character_kind = "robot"
	draw_scale = GameConfig.ROBOT_DRAW_SCALE
	move_fps = GameConfig.ROBOT_MOVE_FPS
	super._ready()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if defeated:
		return
	if _shot_cooldown > 0.0:
		_shot_cooldown = maxf(_shot_cooldown - delta, 0.0)
	_try_gem_turret()


func _update_ai(_delta: float) -> void:
	var goal := _choose_target()
	if goal == Vector2.INF:
		velocity = Vector2.ZERO
		return
	if global_position.distance_to(goal) <= GameConfig.TANK_SIT_DISTANCE:
		velocity = Vector2.ZERO
		return
	var target := WallLayout.detour_point(global_position, goal, body_radius)
	var offset := target - global_position
	if offset.length() < 1.0:
		offset = goal - global_position
	velocity = offset.normalized() * current_move_speed()


func armour_protects() -> bool:
	return armour > 0 and not is_overlapping_gem()


func take_damage(amount: int) -> void:
	if defeated:
		return
	if armour_protects():
		var absorbed := mini(armour, amount)
		armour -= absorbed
		amount -= absorbed
		hit_flash = GameConfig.ENEMY_HIT_FLASH
		queue_redraw()
		if amount <= 0:
			return
	super.take_damage(amount)


func is_overlapping_gem() -> bool:
	if defeated:
		return false
	var gem: Node2D = _overlapping_gem()
	return gem != null


func is_sitting_on_pickup() -> bool:
	if defeated or _maraca_dancing():
		return false
	return _sit_target != null and is_instance_valid(_sit_target) \
		and global_position.distance_to(_sit_target.global_position) <= GameConfig.TANK_SIT_DISTANCE + 6.0


func _locomotion_pose() -> Dictionary:
	if is_sitting_on_pickup():
		return {"pose": "duck", "flip": false}
	return super._locomotion_pose()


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


func _overlapping_gem() -> Node2D:
	var reach := body_radius + GameConfig.OBJECTIVE_RADIUS
	for node in get_tree().get_nodes_in_group("objectives"):
		if not (node is Node2D) or not is_instance_valid(node):
			continue
		if node.has_method("is_collected") and node.is_collected():
			continue
		if global_position.distance_to((node as Node2D).global_position) <= reach:
			return node as Node2D
	return null


func _try_gem_turret() -> void:
	if _maraca_dancing():
		return
	if _shot_cooldown > 0.0:
		return
	if not is_overlapping_gem():
		return
	if player == null or not is_instance_valid(player):
		return
	var arena := get_tree().get_first_node_in_group("arena")
	if arena != null and arena.get("round_over") == true:
		return
	var aim: Vector2 = player.global_position - global_position
	if aim.length() < 1.0:
		aim = Vector2.RIGHT
	if arena != null and arena.has_method("spawn_robot_shot"):
		arena.spawn_robot_shot(global_position + aim.normalized() * (body_radius + 8.0), aim)
		shots_fired += 1
		_shot_cooldown = GameConfig.ROBOT_SHOT_INTERVAL
		contact_pose_left = 0.18


func _draw() -> void:
	super._draw()
	if defeated:
		return
	# Grey armour sits above the halved health bar. On a gem the armour goes see-through.
	var pip_w := 5.0
	var gap := 2.0
	var health_w := float(max_health) * pip_w + float(max_health - 1) * gap
	var armour_w := float(max_armour) * pip_w + float(maxi(max_armour - 1, 0)) * gap
	var head_y := GameConfig.TANK_RADIUS - 182.0 * GameConfig.ROBOT_DRAW_SCALE - 10.0
	var armour_y := head_y - 9.0
	var armour_start := -armour_w * 0.5
	var armour_alpha := 0.38 if is_overlapping_gem() else 1.0
	for i in range(max_armour):
		var ax := armour_start + float(i) * (pip_w + gap)
		draw_rect(Rect2(ax - 1.0, armour_y - 1.0, pip_w + 2.0, 7.0), Color(0.10, 0.10, 0.11, 0.85 * armour_alpha), true)
		var armour_col := Color(0.72, 0.74, 0.76, armour_alpha) if i < armour else Color(0.28, 0.28, 0.30, 0.7 * armour_alpha)
		draw_rect(Rect2(ax, armour_y, pip_w, 5.0), armour_col, true)
	var start_x := -health_w * 0.5
	for i in range(max_health):
		var x := start_x + float(i) * (pip_w + gap)
		draw_rect(Rect2(x - 1.0, head_y - 1.0, pip_w + 2.0, 7.0), Color(0.11, 0.08, 0.09, 1.0), true)
		var col := Color(0.95, 0.35, 0.28, 1.0) if i < health else Color(0.22, 0.14, 0.14, 1.0)
		draw_rect(Rect2(x, head_y, pip_w, 5.0), col, true)
