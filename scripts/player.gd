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
var last_hurt_clip_index: int = -1
var last_hurt_clip_path: String = ""
var last_shot_clip_index: int = -1
var last_shot_clip_path: String = ""
var _shot_cooldown_left: float = 0.0
var pulse_ready := true
var _hurt_player: AudioStreamPlayer = null
var _shot_players: Array[AudioStreamPlayer] = []
var _shot_player_index: int = 0
var _ankh_fade_left: float = 0.0
var _ankh_bob_time: float = 0.0

@onready var muzzle: Marker2D = $Muzzle
@onready var sprite: Sprite2D = $Sprite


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
	_ensure_hurt_player()
	_ensure_shot_players()
	GlowFx.attach(self)
	_ensure_pulse_ankh()
	_ensure_hearts()
	_update_sprite()
	_update_pulse_ankh(0.0)
	_update_hearts(0.0)


func _process(delta: float) -> void:
	_update_pulse_ankh(delta)
	_update_hearts(delta)
	if _shot_cooldown_left > 0.0:
		_shot_cooldown_left = maxf(_shot_cooldown_left - delta, 0.0)
	if PadInput.player_pulse_just_pressed():
		try_pulse()


func _physics_process(delta: float) -> void:
	if defeated or celebrating:
		velocity = Vector2.ZERO
		_update_sprite()
		_update_pulse_ankh(0.0)
		queue_redraw()
		return

	if invuln_left > 0.0:
		invuln_left = maxf(invuln_left - delta, 0.0)
	if hit_pose_left > 0.0:
		hit_pose_left = maxf(hit_pose_left - delta, 0.0)
	if powerup_left > 0.0:
		powerup_left = maxf(powerup_left - delta, 0.0)
	if fire_cooldown > 0.0:
		fire_cooldown = maxf(fire_cooldown - delta, 0.0)
	var move := PadInput.left_stick(Session.player_device)
	var aim := PadInput.right_stick(Session.player_device)
	if aim != Vector2.ZERO:
		aim_dir = aim.normalized()
		facing = ToonAnim.facing_of_six(aim_dir, facing)
	elif move.length() > 0.08:
		facing = ToonAnim.facing_of_six(move, facing)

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
	_update_hearts(0.0)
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
		shot_player.volume_db = GameConfig.CHAMPION_SHOT_DB
		add_child(shot_player)
		_shot_players.append(shot_player)


func _play_shot_sound() -> void:
	_ensure_shot_players()
	var clips := GameConfig.CHAMPION_SHOT_CLIPS
	if clips.is_empty() or _shot_players.is_empty():
		return
	if _shot_cooldown_left > 0.0:
		return
	var playing := 0
	var free_player: AudioStreamPlayer = null
	for shot_player in _shot_players:
		if shot_player.playing:
			playing += 1
		elif free_player == null:
			free_player = shot_player
	if playing >= GameConfig.CHAMPION_SHOT_PLAYER_COUNT or free_player == null:
		return
	var index := randi() % clips.size()
	if clips.size() > 1 and index == last_shot_clip_index:
		index = (index + 1 + randi() % (clips.size() - 1)) % clips.size()
	last_shot_clip_index = index
	last_shot_clip_path = clips[index]
	var stream: AudioStream = load(last_shot_clip_path)
	if stream == null:
		return
	free_player.stream = stream
	free_player.volume_db = GameConfig.CHAMPION_SHOT_DB
	free_player.pitch_scale = randf_range(1.0 - GameConfig.CHAMPION_SHOT_PITCH, 1.0 + GameConfig.CHAMPION_SHOT_PITCH)
	free_player.play()
	_shot_cooldown_left = GameConfig.CHAMPION_SHOT_COOLDOWN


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


func try_pulse() -> bool:
	if not pulse_ready or defeated or celebrating:
		return false
	var arena := get_tree().get_first_node_in_group("arena")
	if arena == null or not arena.has_method("fire_pulse"):
		return false
	if bool(arena.get("round_over")):
		return false
	pulse_ready = false
	_ankh_fade_left = GameConfig.PULSE_ANKH_FADE
	arena.fire_pulse(global_position)
	return true


func _try_fire() -> void:
	if fire_cooldown > 0.0:
		return
	fire_cooldown = 1.0 / current_fire_rate()
	var arena := get_tree().get_first_node_in_group("arena")
	if arena != null and arena.has_method("spawn_bullet"):
		arena.spawn_bullet(global_position, aim_dir)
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
	var aiming := PadInput.right_stick(Session.player_device) != Vector2.ZERO
	var moving := velocity.length() > 12.0
	var mode := "shoot" if aiming else "walk"
	var frame := ToonAnim.frame_index(walk_phase, moving, GameConfig.CHAMPION_FRAME_COUNT)
	if celebrating:
		mode = "walk"
		moving = true
		frame = ToonAnim.frame_index(Time.get_ticks_msec() / GameConfig.CHAMPION_FRAME_MS, true, GameConfig.CHAMPION_FRAME_COUNT)
	var pose := ToonAnim.champion_pose_name(mode, facing, frame)
	ToonAnim.apply_sheet(sprite, ToonAnim.champion_frame_path(mode, facing, frame), GameConfig.PLAYER_DRAW_SCALE, GameConfig.PLAYER_RADIUS, GameConfig.CHAMPION_CANVAS)
	sprite.set_meta("pose", pose)
	sprite.rotation = 0.0
	sprite.position = Vector2.ZERO
	if celebrating:
		var beat := Time.get_ticks_msec() / 250.0
		var hop := absf(sin(beat * PI)) * 7.0
		var tilt := sin(beat * PI) * 0.16
		var squash := 1.0 + 0.10 * sin(beat * TAU)
		sprite.rotation = tilt
		sprite.position.y = -hop
		sprite.scale = Vector2(GameConfig.PLAYER_DRAW_SCALE * squash, GameConfig.PLAYER_DRAW_SCALE / squash)
	if defeated:
		sprite.modulate = Color(0.55, 0.55, 0.58, 0.85)
		sprite.rotation = 1.15 if facing != "left" and facing != "up_left" else -1.15
	elif hit_pose_left > 0.0:
		sprite.modulate = Color(1.35, 0.55, 0.55, 1.0)
	elif powerup_left > 0.0:
		sprite.modulate = Color(0.82, 0.96, 1.12, 1.0)
	else:
		sprite.modulate = Color.WHITE
	if muzzle != null:
		muzzle.position = ToonAnim.hand_offset(facing, GameConfig.PLAYER_DRAW_SCALE)
	var glow := get_node_or_null("Glow") as Sprite2D
	if glow != null:
		glow.position = Vector2(0.0, -10.0)
	GlowFx.apply(glow, GameConfig.GLOW_CHAMPION_COLOR, GameConfig.GLOW_CHAMPION_RADIUS, GameConfig.GLOW_CHAMPION_ENERGY)


func _ensure_pulse_ankh() -> void:
	if get_node_or_null("PulseAnkh") != null:
		return
	var host := Node2D.new()
	host.name = "PulseAnkh"
	host.z_index = 3
	add_child(host)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = load(GameConfig.PULSE_ANKH_TEXTURE)
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.flip_h = false
	sprite.rotation = 0.0
	var tex_h := 699.0
	if sprite.texture != null and sprite.texture.get_height() > 0:
		tex_h = float(sprite.texture.get_height())
	var scale := GameConfig.PULSE_ANKH_HEIGHT / tex_h
	sprite.scale = Vector2(scale, scale)
	host.add_child(sprite)
	GlowFx.attach(host)


func _update_pulse_ankh(delta: float) -> void:
	_ensure_pulse_ankh()
	var host := get_node_or_null("PulseAnkh") as Node2D
	if host == null:
		return
	_ankh_bob_time += delta
	if _ankh_fade_left > 0.0:
		_ankh_fade_left = maxf(_ankh_fade_left - delta, 0.0)
	var showing := pulse_ready or _ankh_fade_left > 0.0
	host.visible = showing and not defeated
	var bob := sin(_ankh_bob_time * 3.2) * GameConfig.PULSE_ANKH_BOB
	host.position = Vector2(0.0, GameConfig.PULSE_ANKH_HEAD_Y + bob)
	host.rotation = 0.0
	host.scale = Vector2.ONE
	var fade := 1.0
	if not pulse_ready:
		fade = clampf(_ankh_fade_left / maxf(GameConfig.PULSE_ANKH_FADE, 0.001), 0.0, 1.0)
	var sprite := host.get_node_or_null("Sprite") as Sprite2D
	if sprite != null:
		sprite.flip_h = false
		sprite.rotation = 0.0
		sprite.modulate = Color(1.0, 1.0, 1.0, fade)
	var glow := host.get_node_or_null("Glow") as Sprite2D
	var energy := GameConfig.PULSE_ANKH_GLOW_ENERGY * fade
	if not pulse_ready:
		energy *= 1.35
	GlowFx.apply(glow, GameConfig.PULSE_COLOR, GameConfig.PULSE_ANKH_GLOW_RADIUS, energy if showing else 0.0)


func _ensure_hearts() -> void:
	if get_node_or_null("ChampionHearts") != null:
		return
	var hearts: Node2D = load("res://scripts/champion_hearts.gd").new()
	hearts.name = "ChampionHearts"
	add_child(hearts)
	if hearts.has_method("set_lives"):
		hearts.set_lives(lives)


func _update_hearts(_delta: float) -> void:
	_ensure_hearts()
	var hearts := get_node_or_null("ChampionHearts") as Node2D
	if hearts == null:
		return
	hearts.visible = not defeated
	hearts.position = Vector2(0.0, GameConfig.HEART_FEET_Y)
	hearts.rotation = 0.0
	hearts.scale = Vector2.ONE
	if hearts.has_method("set_lives"):
		hearts.set_lives(lives)


func _draw() -> void:
	# Soft oval shadow under the feet so the figure reads on every floor.
	var feet_y := GameConfig.PLAYER_RADIUS - 1.0
	draw_set_transform(Vector2(0.0, feet_y), 0.0, Vector2(1.0, 0.38))
	draw_circle(Vector2.ZERO, 13.0, Color(0.05, 0.06, 0.05, 0.32))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
