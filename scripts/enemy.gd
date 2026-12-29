extends CharacterBody2D

## Shared enemy behaviour. New types should extend this script.

var health: int = 1
var max_health: int = 1
var move_speed: float = 80.0
var body_radius: float = 12.0
var hit_flash: float = 0.0
var player: Node2D = null
var defeated := false
var defeat_left: float = 0.0
var contact_pose_left: float = 0.0
var facing := "down"
var walk_phase: float = 0.0
var character_kind := "zombie"
var draw_scale := GameConfig.ZOMBIE_DRAW_SCALE
var move_fps := GameConfig.ZOMBIE_MOVE_FPS
var haste_left: float = 0.0
var _spark_phase: float = 0.0
var _steer_sign: float = 1.0
var _steer_hold: float = 0.0
var _stuck_time: float = 0.0
var _last_progress_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	add_to_group("enemies")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1 + 2 + 16
	_resolve_player()
	var shape_node := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node != null and shape_node.shape is CircleShape2D:
		(shape_node.shape as CircleShape2D).radius = body_radius


func _physics_process(delta: float) -> void:
	if defeated:
		defeat_left = maxf(defeat_left - delta, 0.0)
		velocity = Vector2.ZERO
		_update_sprite()
		queue_redraw()
		if defeat_left <= 0.0:
			queue_free()
		return
	if hit_flash > 0.0:
		hit_flash = maxf(hit_flash - delta, 0.0)
	if contact_pose_left > 0.0:
		contact_pose_left = maxf(contact_pose_left - delta, 0.0)
	if haste_left > 0.0:
		haste_left = maxf(haste_left - delta, 0.0)
		_spark_phase += delta * 14.0
	_resolve_player()
	if _maraca_dancing():
		# Lightning haste may still be ticking, but the dance keeps them in place.
		velocity = Vector2.ZERO
		_update_sprite()
		queue_redraw()
		return
	_update_ai(delta)
	if _steer_hold > 0.0:
		_steer_hold = maxf(_steer_hold - delta, 0.0)
	if velocity.length() > 1.0:
		velocity = WallLayout.steer_velocity(global_position, velocity, body_radius, _steer_sign)
		if WallLayout.circle_hits_blocker(global_position + velocity.normalized() * (body_radius + 28.0), body_radius + 2.0):
			_steer_hold = 0.45
		elif _steer_hold <= 0.0 and WallLayout.line_blocked(global_position, global_position + velocity.normalized() * 80.0, body_radius):
			_steer_sign *= -1.0
	move_and_slide()
	_slide_off_corners()
	_recover_if_stuck(delta)
	_clamp_to_arena()
	_try_contact_player()
	if velocity.length() > 6.0:
		facing = ToonAnim.facing_of(velocity, facing)
		walk_phase += delta * move_fps
	else:
		walk_phase = 0.0
	_update_sprite()
	queue_redraw()


func setup_from_arena(player_node: Node2D) -> void:
	player = player_node


func apply_lightning_haste() -> void:
	## Restart the timer. A second strike does not multiply speed again.
	haste_left = GameConfig.LIGHTNING_DURATION
	_spark_phase = 0.0
	queue_redraw()


func current_move_speed() -> float:
	if haste_left > 0.0:
		return move_speed * GameConfig.LIGHTNING_SPEED_MULT
	return move_speed


func is_living() -> bool:
	return not defeated and health > 0


func take_damage(amount: int) -> void:
	if defeated:
		return
	health -= amount
	hit_flash = GameConfig.ENEMY_HIT_FLASH
	queue_redraw()
	if health <= 0:
		_begin_defeat()


func current_pose() -> String:
	var sprite := _sprite()
	if sprite == null:
		return ""
	return String(sprite.get_meta("pose", ""))


func _begin_defeat() -> void:
	defeated = true
	defeat_left = GameConfig.ENEMY_DEFEAT_HOLD
	collision_layer = 0
	collision_mask = 0
	var shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape != null:
		shape.set_deferred("disabled", true)
	var arena := get_tree().get_first_node_in_group("arena")
	if arena != null and arena.has_method("leave_kill_splat"):
		arena.leave_kill_splat(character_kind, global_position)


func _update_ai(_delta: float) -> void:
	velocity = Vector2.ZERO


func _resolve_player() -> void:
	if player != null and is_instance_valid(player):
		return
	var found := get_tree().get_first_node_in_group("player")
	if found is Node2D:
		player = found


func _recover_if_stuck(delta: float) -> void:
	if velocity.length() < 4.0:
		_stuck_time = 0.0
		_last_progress_pos = global_position
		return
	if _last_progress_pos == Vector2.ZERO:
		_last_progress_pos = global_position
	if global_position.distance_to(_last_progress_pos) > 10.0:
		_stuck_time = 0.0
		_last_progress_pos = global_position
		return
	_stuck_time += delta
	if _stuck_time < 0.35:
		return
	_steer_sign *= -1.0
	_steer_hold = 0.55
	_stuck_time = 0.0
	var side := Vector2(-velocity.y, velocity.x).normalized() * _steer_sign
	if side.length() < 0.1:
		side = Vector2.UP
	global_position += side * 8.0
	_last_progress_pos = global_position


func _slide_off_corners() -> void:
	if get_slide_collision_count() <= 0:
		return
	var collision := get_slide_collision(0)
	if collision == null:
		return
	var normal := collision.get_normal()
	var tangent := Vector2(-normal.y, normal.x)
	var toward := Vector2.ZERO
	if player != null and is_instance_valid(player):
		toward = player.global_position - global_position
	if tangent.dot(toward) < 0.0:
		tangent = -tangent
	if tangent.length() > 0.1:
		velocity = tangent.normalized() * current_move_speed()
		move_and_slide()


func _clamp_to_arena() -> void:
	var margin := GameConfig.ARENA_MARGIN * 0.45
	var size := GameConfig.ARENA_SIZE
	global_position.x = clampf(global_position.x, margin, size.x - margin)
	# Keep enemies able to sit on edge pickups without sliding under the HUD.
	# Edge gems can sit close to the HUD, so enemies must be able to reach them.
	global_position.y = clampf(global_position.y, GameConfig.HUD_TOP - 10.0, size.y - margin)


func _try_contact_player() -> void:
	if defeated:
		return
	var party := _maraca_party()
	if party != null and party.has_method("blocks_contact") and party.blocks_contact():
		return
	if player == null or not is_instance_valid(player):
		return
	if not player.has_method("try_hit"):
		return
	var reach := body_radius + GameConfig.PLAYER_RADIUS + 2.0
	if global_position.distance_to(player.global_position) <= reach:
		contact_pose_left = 0.22
		player.try_hit(global_position)


func _sprite() -> Sprite2D:
	return get_node_or_null("Sprite") as Sprite2D


func _update_sprite() -> void:
	var sprite := _sprite()
	if sprite == null:
		return
	var choice := {"pose": "idle", "flip": facing == "left"}
	var dancing := _maraca_dancing() and not defeated and hit_flash <= 0.0
	if defeated:
		choice = {"pose": "fallDown", "flip": facing == "left"}
	elif hit_flash > 0.0:
		choice = {"pose": "hurt" if facing == "up" else "hit", "flip": facing == "left"}
	elif dancing:
		var dance_party := _maraca_party()
		var step: int = int(dance_party.dance_step()) if dance_party != null and dance_party.has_method("dance_step") else 0
		choice = ToonAnim.dance_pose(character_kind, step)
	elif contact_pose_left > 0.0:
		choice = {"pose": "attack0", "flip": facing == "left"}
	else:
		choice = _locomotion_pose()
	ToonAnim.apply(sprite, character_kind, String(choice["pose"]), bool(choice["flip"]), draw_scale, body_radius)
	sprite.set_meta("pose", choice["pose"])
	sprite.modulate = Color(1.45, 1.45, 1.45, 1.0) if hit_flash > 0.0 and not defeated else Color.WHITE
	sprite.rotation = 0.0
	sprite.position = Vector2.ZERO
	if dancing:
		var beat_party := _maraca_party()
		var beat_now: float = float(beat_party.beat_phase()) if beat_party != null and beat_party.has_method("beat_phase") else 0.0
		var motion := ToonAnim.dance_transform(beat_now)
		sprite.rotation = float(motion["tilt"]) * (-1.0 if bool(choice["flip"]) else 1.0)
		sprite.position.y = -float(motion["hop"]) * _visual_size_scale()
		sprite.scale = Vector2(draw_scale * float(motion["squash"]), draw_scale / float(motion["squash"]))


func _locomotion_pose() -> Dictionary:
	var moving := velocity.length() > 6.0
	return ToonAnim.move_pose(character_kind, facing, moving, walk_phase)


func _maraca_party() -> Node:
	return get_tree().get_first_node_in_group("maraca_party")


func _maraca_dancing() -> bool:
	var party := _maraca_party()
	return party != null and party.has_method("is_dancing") and party.is_dancing()


func _draw() -> void:
	var feet_y := body_radius - 1.0
	draw_set_transform(Vector2(0.0, feet_y), 0.0, Vector2(1.0, 0.38))
	draw_circle(Vector2.ZERO, body_radius * 0.85, Color(0.05, 0.06, 0.05, 0.32))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if haste_left > 0.0 and not defeated:
		_draw_lightning_sparks()


func _visual_size_scale() -> float:
	if character_kind == "zombie":
		return GameConfig.ZOMBIE_SIZE_SCALE
	return 1.0


func _draw_lightning_sparks() -> void:
	var size_scale := _visual_size_scale()
	for i in range(4):
		var ang := _spark_phase + float(i) * TAU * 0.25
		var dist := body_radius + 12.0 * size_scale + 3.0 * size_scale * sin(_spark_phase * 1.7 + float(i))
		var pos := Vector2(cos(ang), sin(ang) * 0.85) * dist + Vector2(0.0, -body_radius * 0.4)
		var arm := (7.0 + 1.5 * sin(_spark_phase + float(i))) * size_scale
		var pts := PackedVector2Array([
			pos + Vector2(0.0, -arm),
			pos + Vector2(arm * 0.38, 0.0),
			pos + Vector2(0.0, arm),
			pos + Vector2(-arm * 0.38, 0.0),
		])
		draw_colored_polygon(pts, Color(1.0, 0.92, 0.28, 0.95))
		draw_circle(pos, 2.2 * size_scale, Color(1.0, 0.98, 0.82, 1.0))
