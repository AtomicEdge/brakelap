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
var facing := 1.0

@onready var muzzle: Marker2D = $Muzzle


func _ready() -> void:
	add_to_group("player")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 1
	collision_mask = 2 + 16
	lives = GameConfig.PLAYER_LIVES
	lives_changed.emit(lives)


func _physics_process(delta: float) -> void:
	if invuln_left > 0.0:
		invuln_left = maxf(invuln_left - delta, 0.0)
	if powerup_left > 0.0:
		powerup_left = maxf(powerup_left - delta, 0.0)
	if fire_cooldown > 0.0:
		fire_cooldown = maxf(fire_cooldown - delta, 0.0)

	var move := PadInput.left_stick(Session.player_device)
	var aim := PadInput.right_stick(Session.player_device)
	if aim != Vector2.ZERO:
		aim_dir = aim.normalized()
		facing = signf(aim_dir.x) if absf(aim_dir.x) > 0.1 else facing

	velocity = move * GameConfig.PLAYER_SPEED + knockback
	knockback = knockback.lerp(Vector2.ZERO, 1.0 - exp(-10.0 * delta))
	move_and_slide()
	_clamp_to_arena()

	if move.length() > 0.08:
		walk_phase += delta * 10.0
		if aim == Vector2.ZERO and absf(move.x) > 0.1:
			facing = signf(move.x)
	else:
		walk_phase = lerpf(walk_phase, 0.0, 1.0 - exp(-8.0 * delta))

	if aim != Vector2.ZERO:
		_try_fire()

	queue_redraw()


func current_fire_rate() -> float:
	if powerup_left > 0.0:
		return GameConfig.PLAYER_FIRE_RATE_POWERED
	return GameConfig.PLAYER_FIRE_RATE


func apply_powerup() -> void:
	powerup_left = GameConfig.POWERUP_DURATION


func try_hit(from_position: Vector2) -> void:
	if invuln_left > 0.0 or lives <= 0:
		return
	lives -= 1
	invuln_left = GameConfig.PLAYER_INVULN_TIME
	lives_changed.emit(lives)
	var away := global_position - from_position
	if away.length() < 0.1:
		away = Vector2.RIGHT
	knockback = away.normalized() * GameConfig.PLAYER_HIT_KNOCKBACK
	if lives <= 0:
		died.emit()


func _try_fire() -> void:
	if fire_cooldown > 0.0:
		return
	fire_cooldown = 1.0 / current_fire_rate()
	var arena := get_tree().get_first_node_in_group("arena")
	if arena != null and arena.has_method("spawn_bullet"):
		var origin := global_position + aim_dir * (GameConfig.PLAYER_RADIUS + 8.0)
		arena.spawn_bullet(origin, aim_dir)
		fired.emit()


func _clamp_to_arena() -> void:
	var margin := GameConfig.ARENA_MARGIN
	var size := GameConfig.ARENA_SIZE
	global_position.x = clampf(global_position.x, margin, size.x - margin)
	global_position.y = clampf(global_position.y, GameConfig.HUD_TOP, size.y - margin)


func _draw() -> void:
	var blink := invuln_left > 0.0 and int(invuln_left * 12.0) % 2 == 0
	if blink:
		return

	var body := Color(0.93, 0.86, 0.72, 1.0)
	var accent := Color(0.24, 0.78, 0.88, 1.0)
	if powerup_left > 0.0:
		accent = Color(0.4, 0.85, 1.0, 1.0)

	var swing := sin(walk_phase) * 7.0
	var arm := sin(walk_phase + PI) * 6.0

	# Shadow
	draw_circle(Vector2(0, 16), 9.0, Color(0, 0, 0, 0.28))
	# Legs
	draw_line(Vector2(0, 6), Vector2(-5.0 - swing * 0.15, 16 + swing * 0.25), body, 2.4)
	draw_line(Vector2(0, 6), Vector2(5.0 + swing * 0.15, 16 - swing * 0.25), body, 2.4)
	# Torso
	draw_line(Vector2(0, -6), Vector2(0, 7), accent, 3.0)
	# Arms, gun arm follows aim
	var gun := aim_dir * 12.0
	draw_line(Vector2(0, -2), Vector2(-7.0 * facing, 4.0 + arm * 0.2), body, 2.2)
	draw_line(Vector2(0, -2), gun, body, 2.2)
	draw_circle(gun, 2.4, Color(1.0, 0.92, 0.45, 1.0))
	# Head
	draw_circle(Vector2(0, -13), 6.2, body)
	draw_circle(Vector2(2.2 * facing, -14), 1.2, Color(0.12, 0.12, 0.14, 1.0))
