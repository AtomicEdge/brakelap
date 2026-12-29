extends CharacterBody2D

signal died
signal lives_changed(lives: int)
signal fired

var lives: int = GameConfig.PLAYER_LIVES
var invuln_left: float = 0.0
var fire_cooldown: float = 0.0
var powerup_left: float = 0.0
var aim_dir := Vector2.RIGHT
var walk_phase: float = 0.0
var knockback := Vector2.ZERO
var facing := "right"
var defeated := false
var celebrating := false
var hit_pose_left: float = 0.0
var freeze_left: float = 0.0
var freeze_immune_left: float = 0.0
var last_hurt_clip_index: int = -1
var last_hurt_clip_path: String = ""
var last_shot_clip_index: int = -1
var last_shot_clip_path: String = ""
var _ice_pulse: float = 0.0
var _hurt_player: AudioStreamPlayer = null
var _shot_players: Array[AudioStreamPlayer] = []
var _shot_player_index: int = 0

@onready var muzzle: Marker2D = $Muzzle
@onready var sprite: Sprite2D = $Sprite
@onready var maraca_sprite: Sprite2D = $Maraca


func _ready() -> void:
	add_to_group("player")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 1
	collision_mask = 2 + 16
	lives = GameConfig.PLAYER_LIVES
	lives_changed.emit(lives)
	var shape := get_node("CollisionShape2D").shape as CircleShape2D
	if shape != null:
		shape.radius = GameConfig.PLAYER_RADIUS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if maraca_sprite != null:
		maraca_sprite.visible = false
	_ensure_hurt_player()
	_ensure_shot_players()
	_update_sprite()


func _physics_process(delta: float) -> void:
	if defeated or celebrating:
		velocity = Vector2.ZERO
		_update_sprite()
		_update_maraca()
		queue_redraw()
		return

	if invuln_left > 0.0:
		invuln_left = maxf(invuln_left - delta, 0.0)
	if hit_pose_left > 0.0:
		hit_pose_left = maxf(hit_pose_left - delta, 0.0)
	if powerup_left > 0.0:
		powerup_left = maxf(powerup_left - delta, 0.0)
	_update_maraca()
	if fire_cooldown > 0.0:
		fire_cooldown = maxf(fire_cooldown - delta, 0.0)
	if freeze_immune_left > 0.0:
		freeze_immune_left = maxf(freeze_immune_left - delta, 0.0)
	if freeze_left > 0.0:
		freeze_left = maxf(freeze_left - delta, 0.0)
		_ice_pulse += delta * 8.0
		if freeze_left <= 0.0:
			freeze_immune_left = GameConfig.FREEZE_IMMUNITY

	var frozen := freeze_left > 0.0
	var move := Vector2.ZERO if frozen else PadInput.left_stick(Session.player_device)
	var aim := Vector2.ZERO if frozen else PadInput.right_stick(Session.player_device)
	if aim != Vector2.ZERO:
		aim_dir = aim.normalized()
		facing = ToonAnim.facing_of(aim_dir, facing)
	elif move.length() > 0.08:
		facing = ToonAnim.facing_of(move, facing)

	velocity = move * GameConfig.PLAYER_SPEED + knockback
	knockback = knockback.lerp(Vector2.ZERO, 1.0 - exp(-10.0 * delta))
	move_and_slide()
	_clamp_to_arena()

	if move.length() > 0.08:
		walk_phase += delta * GameConfig.PLAYER_MOVE_FPS
	else:
		walk_phase = 0.0

	if aim != Vector2.ZERO:
		_try_fire()

	_update_sprite()
	queue_redraw()


func current_fire_rate() -> float:
	if powerup_left > 0.0:
		return GameConfig.PLAYER_FIRE_RATE_POWERED
	return GameConfig.PLAYER_FIRE_RATE


func apply_powerup() -> void:
	powerup_left = GameConfig.POWERUP_DURATION


func can_be_frozen() -> bool:
	return freeze_left <= 0.0 and freeze_immune_left <= 0.0 and not defeated and lives > 0


func apply_freeze() -> bool:
	if not can_be_frozen():
		return false
	freeze_left = GameConfig.FREEZE_DURATION
	_ice_pulse = 0.0
	return true


func is_frozen() -> bool:
	return freeze_left > 0.0


func play_celebrate() -> void:
	celebrating = true
	defeated = false
	invuln_left = 999.0


func is_win_invulnerable() -> bool:
	return celebrating


func current_pose() -> String:
	return String(sprite.get_meta("pose", ""))


func try_hit(from_position: Vector2) -> void:
	if celebrating or invuln_left > 0.0 or lives <= 0 or defeated:
		return
	lives -= 1
	invuln_left = GameConfig.PLAYER_INVULN_TIME
	hit_pose_left = 0.28
	lives_changed.emit(lives)
	var away := global_position - from_position
	if away.length() < 0.1:
		away = Vector2.RIGHT
	knockback = away.normalized() * GameConfig.PLAYER_HIT_KNOCKBACK
	_play_hurt_sound()
	var arena := get_tree().get_first_node_in_group("arena")
	if lives <= 0:
		defeated = true
		if arena != null and arena.has_method("leave_player_death_splat"):
			arena.leave_player_death_splat(global_position)
		died.emit()
	elif arena != null and arena.has_method("leave_player_hit_splat"):
		arena.leave_player_hit_splat(global_position)


func hurt_clip_paths() -> PackedStringArray:
	return GameConfig.CHAMPION_HURT_CLIPS


func shot_clip_paths() -> PackedStringArray:
	return GameConfig.CHAMPION_SHOT_CLIPS


func _ensure_shot_players() -> void:
	if _shot_players.size() == GameConfig.CHAMPION_SHOT_PLAYER_COUNT:
		var ready := true
		for player in _shot_players:
			if player == null or not is_instance_valid(player):
				ready = false
				break
		if ready:
			return
	_shot_players.clear()
	for i in range(GameConfig.CHAMPION_SHOT_PLAYER_COUNT):
		var shot_player := AudioStreamPlayer.new()
		shot_player.name = "ShotPlayer%d" % i
		add_child(shot_player)
		_shot_players.append(shot_player)


func _play_shot_sound() -> void:
	_ensure_shot_players()
	var clips := GameConfig.CHAMPION_SHOT_CLIPS
	if clips.is_empty() or _shot_players.is_empty():
		return
	var index := randi() % clips.size()
	if clips.size() > 1 and index == last_shot_clip_index:
		index = (index + 1 + randi() % (clips.size() - 1)) % clips.size()
	last_shot_clip_index = index
	last_shot_clip_path = clips[index]
	var stream: AudioStream = load(last_shot_clip_path)
	if stream == null:
		return
	var shot_player := _shot_players[_shot_player_index]
	_shot_player_index = (_shot_player_index + 1) % _shot_players.size()
	shot_player.stream = stream
	shot_player.play()


func _ensure_hurt_player() -> void:
	if _hurt_player != null and is_instance_valid(_hurt_player):
		return
	_hurt_player = AudioStreamPlayer.new()
	_hurt_player.name = "HurtPlayer"
	add_child(_hurt_player)


func _play_hurt_sound() -> void:
	_ensure_hurt_player()
	var clips := GameConfig.CHAMPION_HURT_CLIPS
	if clips.is_empty():
		return
	var index := randi() % clips.size()
	if clips.size() > 1 and index == last_hurt_clip_index:
		index = (index + 1 + randi() % (clips.size() - 1)) % clips.size()
	last_hurt_clip_index = index
	last_hurt_clip_path = clips[index]
	var stream: AudioStream = load(last_hurt_clip_path)
	if stream == null:
		return
	_hurt_player.stream = stream
	_hurt_player.play()


func _try_fire() -> void:
	if fire_cooldown > 0.0:
		return
	fire_cooldown = 1.0 / current_fire_rate()
	var arena := get_tree().get_first_node_in_group("arena")
	if arena != null and arena.has_method("spawn_bullet"):
		var origin := global_position + ToonAnim.hand_offset(facing, GameConfig.PLAYER_DRAW_SCALE)
		arena.spawn_bullet(origin, aim_dir)
		_play_shot_sound()
		fired.emit()


func _clamp_to_arena() -> void:
	var margin := GameConfig.ARENA_MARGIN
	var size := GameConfig.ARENA_SIZE
	global_position.x = clampf(global_position.x, margin, size.x - margin)
	global_position.y = clampf(global_position.y, GameConfig.HUD_TOP, size.y - margin)


func _update_sprite() -> void:
	var blink := invuln_left > 0.0 and not celebrating and int(invuln_left * 12.0) % 2 == 0 and not defeated
	sprite.visible = not blink
	var choice := {"pose": "idle", "flip": facing == "left"}
	var dancing_still := _maraca_dancing() and velocity.length() <= 12.0 and PadInput.right_stick(Session.player_device) == Vector2.ZERO
	if defeated:
		choice = {"pose": "fallDown", "flip": facing == "left"}
	elif celebrating:
		choice = {"pose": "cheer0" if int(Time.get_ticks_msec() / 180) % 2 == 0 else "cheer1", "flip": false}
	elif hit_pose_left > 0.0:
		choice = {"pose": "hurt" if facing == "up" else "hit", "flip": facing == "left"}
	elif PadInput.right_stick(Session.player_device) != Vector2.ZERO:
		choice = ToonAnim.fire_pose(facing)
	elif dancing_still:
		var dance_party := _maraca_party()
		var step: int = int(dance_party.dance_step()) if dance_party != null and dance_party.has_method("dance_step") else 0
		choice = ToonAnim.dance_pose("player", step)
	else:
		var moving := velocity.length() > 12.0
		choice = ToonAnim.move_pose("player", facing, moving, walk_phase)
	ToonAnim.apply(sprite, "player", String(choice["pose"]), bool(choice["flip"]), GameConfig.PLAYER_DRAW_SCALE, GameConfig.PLAYER_RADIUS)
	sprite.set_meta("pose", choice["pose"])
	sprite.rotation = 0.0
	sprite.position = Vector2.ZERO
	if dancing_still:
		var beat_party := _maraca_party()
		var beat_now: float = float(beat_party.beat_phase()) if beat_party != null and beat_party.has_method("beat_phase") else 0.0
		var motion := ToonAnim.dance_transform(beat_now)
		sprite.rotation = float(motion["tilt"]) * (-1.0 if bool(choice["flip"]) else 1.0)
		sprite.position.y = -float(motion["hop"])
		sprite.scale = Vector2(GameConfig.PLAYER_DRAW_SCALE * float(motion["squash"]), GameConfig.PLAYER_DRAW_SCALE / float(motion["squash"]))
	if freeze_left > 0.0:
		sprite.modulate = Color(0.72, 0.90, 1.18, 1.0)
	elif powerup_left > 0.0:
		sprite.modulate = Color(0.82, 0.96, 1.12, 1.0)
	else:
		sprite.modulate = Color.WHITE
	if muzzle != null:
		muzzle.position = ToonAnim.hand_offset(facing, GameConfig.PLAYER_DRAW_SCALE)
	_update_maraca()


func _maraca_party() -> Node:
	return get_tree().get_first_node_in_group("maraca_party")


func _maraca_dancing() -> bool:
	var party := _maraca_party()
	return party != null and party.has_method("is_dancing") and party.is_dancing()


func _update_maraca() -> void:
	if maraca_sprite == null:
		return
	var shaking := _maraca_dancing() and not defeated
	maraca_sprite.visible = shaking
	if not shaking:
		return
	maraca_sprite.texture = load("res://assets/sprites/maraca.png")
	maraca_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var hand := ToonAnim.hand_offset(facing, GameConfig.PLAYER_DRAW_SCALE)
	if facing == "up":
		hand = Vector2(12.0, -18.0)
	elif facing == "down":
		hand = Vector2(16.0, 2.0)
	maraca_sprite.position = hand
	maraca_sprite.flip_h = facing == "left"
	var party := _maraca_party()
	var beat: float = 0.0
	if party != null and party.has_method("beat_phase"):
		beat = float(party.beat_phase())
	var shake := sin(beat * TAU * 2.0) * GameConfig.MARACA_SHAKE_ANGLE
	maraca_sprite.rotation = shake * (-1.0 if facing == "left" else 1.0)
	var hand_scale := GameConfig.draw_scale_for_texture(maraca_sprite.texture, GameConfig.MARACA_HAND_SCALE, GameConfig.MARACA_SOURCE_SIZE)
	maraca_sprite.scale = Vector2(hand_scale, hand_scale)
	maraca_sprite.z_index = 2


func _draw() -> void:
	# Soft oval shadow under the feet so the figure reads on every floor.
	var feet_y := GameConfig.PLAYER_RADIUS - 1.0
	draw_set_transform(Vector2(0.0, feet_y), 0.0, Vector2(1.0, 0.38))
	draw_circle(Vector2.ZERO, 13.0, Color(0.05, 0.06, 0.05, 0.32))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if freeze_left > 0.0:
		_draw_ice_crystals()


func _draw_ice_crystals() -> void:
	# Drawn crystals sit over the supplied Champion pose. They do not replace it.
	var bob := 1.5 * sin(_ice_pulse)
	var shards := [
		[Vector2(-22, -8 + bob), Vector2(-10, -46 + bob), Vector2(-2, -6 + bob)],
		[Vector2(2, -4 + bob), Vector2(14, -50 + bob), Vector2(24, -2 + bob)],
		[Vector2(-16, 10 + bob), Vector2(-6, -18 + bob), Vector2(4, 12 + bob)],
		[Vector2(8, 12 + bob), Vector2(18, -16 + bob), Vector2(28, 14 + bob)],
	]
	for shard in shards:
		var outline: PackedVector2Array = shard
		draw_colored_polygon(outline, Color(0.62, 0.86, 1.0, 0.82))
		draw_polyline(outline + PackedVector2Array([shard[0]]), Color(0.16, 0.42, 0.68, 0.95), 2.0, true)
	draw_circle(Vector2(0.0, -16.0), 28.0, Color(0.70, 0.90, 1.0, 0.16))
