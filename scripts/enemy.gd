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
var pulse_flash_until_ms: int = 0
var _steer_sign: float = 1.0
var _steer_hold: float = 0.0
var _stuck_time: float = 0.0
var _last_progress_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	add_to_group("enemies")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	# Walls and the Champion only. Crowd spacing uses cheap separation, not zombie-zombie physics.
	collision_mask = 1 + 16
	_resolve_player()
	GlowFx.attach(self)
	var shape_node := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node != null and shape_node.shape is CircleShape2D:
		(shape_node.shape as CircleShape2D).radius = body_radius
	queue_redraw()


func _physics_process(delta: float) -> void:
	if pulse_flash_until_ms > 0 and not defeated:
		velocity = Vector2.ZERO
		_update_sprite()
		queue_redraw()
		if Time.get_ticks_msec() >= pulse_flash_until_ms:
			pulse_flash_until_ms = 0
			_begin_defeat()
		return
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
	_resolve_player()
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
	_separate_from_crowd()
	_recover_if_stuck(delta)
	_clamp_to_arena()
	_try_contact_player()
	if velocity.length() > 6.0:
		facing = ToonAnim.facing_of_six(velocity, facing)
		walk_phase += delta * move_fps
	else:
		walk_phase = 0.0
	_update_sprite()


func setup_from_arena(player_node: Node2D) -> void:
	player = player_node


func current_move_speed() -> float:
	return move_speed


func is_living() -> bool:
	return not defeated and health > 0 and pulse_flash_until_ms <= 0


func begin_pulse_kill() -> void:
	if defeated or pulse_flash_until_ms > 0:
		return
	health = 0
	pulse_flash_until_ms = Time.get_ticks_msec() + int(round(GameConfig.PULSE_ZOMBIE_FLASH * 1000.0))
	collision_layer = 0
	collision_mask = 0
	var shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape != null:
		shape.set_deferred("disabled", true)
	_update_sprite()
	queue_redraw()


func is_pulse_flashing() -> bool:
	return pulse_flash_until_ms > 0 and not defeated


func take_damage(amount: int) -> void:
	if defeated or pulse_flash_until_ms > 0:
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


func _separate_from_crowd() -> void:
	if character_kind != "zombie" or defeated:
		return
	var others: Array = []
	var arena := get_tree().get_first_node_in_group("arena")
	if arena != null and arena.has_method("living_enemies"):
		others = arena.living_enemies()
	else:
		others = get_tree().get_nodes_in_group("enemies")
	for other in others:
		if other == self:
			continue
		var other_body := other as Node2D
		var offset := global_position - other_body.global_position
		var dist_sq := offset.length_squared()
		var min_dist := body_radius + float(other_body.get("body_radius"))
		if dist_sq >= min_dist * min_dist or dist_sq < 0.0001:
			continue
		var dist := sqrt(dist_sq)
		global_position += offset / dist * (min_dist - dist) * 0.5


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
	if character_kind == "zombie":
		_update_zombie_sprite(sprite, false)
		return
	var choice := {"pose": "idle", "flip": facing == "left"}
	if defeated:
		choice = {"pose": "fallDown", "flip": facing == "left"}
	elif hit_flash > 0.0:
		choice = {"pose": "hurt" if facing == "up" else "hit", "flip": facing == "left"}
	elif contact_pose_left > 0.0:
		choice = {"pose": "attack0", "flip": facing == "left"}
	else:
		choice = _locomotion_pose()
	ToonAnim.apply(sprite, character_kind, String(choice["pose"]), bool(choice["flip"]), draw_scale, body_radius)
	sprite.set_meta("pose", choice["pose"])
	sprite.modulate = Color(1.45, 1.45, 1.45, 1.0) if hit_flash > 0.0 and not defeated else Color.WHITE
	sprite.rotation = 0.0
	sprite.position = Vector2.ZERO

func _update_zombie_sprite(sprite: Sprite2D, dancing: bool) -> void:
	var moving := velocity.length() > 6.0 and not dancing and not defeated
	var frame := ToonAnim.frame_index(walk_phase, moving, GameConfig.ZOMBIE_FRAME_COUNT)
	var pose := ToonAnim.zombie_pose_name(facing, frame)
	ToonAnim.apply_sheet(sprite, ToonAnim.zombie_frame_path(facing, frame), draw_scale, body_radius, GameConfig.ZOMBIE_CANVAS)
	sprite.set_meta("pose", pose)
	sprite.rotation = 0.0
	sprite.position = Vector2.ZERO
	if defeated:
		sprite.modulate = Color(0.55, 0.62, 0.50, 0.55)
	elif pulse_flash_until_ms > 0:
		sprite.modulate = GameConfig.PULSE_ZOMBIE_FLASH_COLOR
	elif hit_flash > 0.0:
		sprite.modulate = Color(1.45, 1.45, 1.45, 1.0)
	else:
		sprite.modulate = Color.WHITE
	_update_glow()


func _locomotion_pose() -> Dictionary:
	var moving := velocity.length() > 6.0
	return ToonAnim.move_pose(character_kind, facing, moving, walk_phase)


func _draw() -> void:
	var feet_y := body_radius - 1.0
	draw_set_transform(Vector2(0.0, feet_y), 0.0, Vector2(1.0, 0.38))
	draw_circle(Vector2.ZERO, body_radius * 0.85, Color(0.05, 0.06, 0.05, 0.32))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _update_glow() -> void:
	var glow := get_node_or_null("Glow") as Sprite2D
	if character_kind == "zombie":
		if glow != null:
			glow.position = Vector2(0.0, -body_radius - GameConfig.ZOMBIE_EYE_GLOW_LIFT)
		GlowFx.apply(glow, GameConfig.GLOW_ZOMBIE_COLOR, GameConfig.GLOW_ZOMBIE_RADIUS, 0.0 if defeated or pulse_flash_until_ms > 0 else GameConfig.GLOW_ZOMBIE_ENERGY)
	else:
		if glow != null:
			glow.position = Vector2(0.0, -8.0)
		GlowFx.apply(glow, GameConfig.GLOW_DEMON_COLOR, GameConfig.GLOW_DEMON_RADIUS, 0.0 if defeated else GameConfig.GLOW_DEMON_ENERGY)


func _visual_size_scale() -> float:
	if character_kind == "zombie":
		return GameConfig.ZOMBIE_SIZE_SCALE
	return 1.0


