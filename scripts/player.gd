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
@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	add_to_group("player")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 1
	collision_mask = 2 + 16
	lives = GameConfig.PLAYER_LIVES
	lives_changed.emit(lives)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(GameConfig.SPRITE_SCALE, GameConfig.SPRITE_SCALE)
	_update_sprite()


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

	_update_sprite()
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


func _update_sprite() -> void:
	var blink := invuln_left > 0.0 and int(invuln_left * 12.0) % 2 == 0
	sprite.visible = not blink
	var face := _aim_facing()
	var frame := 1 if absf(sin(walk_phase)) > 0.45 else 0
	sprite.texture = load("res://assets/sprites/player_%s_%d.png" % [face, frame])
	if powerup_left > 0.0:
		sprite.modulate = Color(0.75, 0.95, 1.15, 1.0)
	else:
		sprite.modulate = Color.WHITE


func _aim_facing() -> String:
	if absf(aim_dir.x) > absf(aim_dir.y):
		return "right" if aim_dir.x >= 0.0 else "left"
	if aim_dir.y < 0.0:
		return "up"
	if aim_dir.y > 0.0:
		return "down"
	return "right" if facing >= 0.0 else "left"


func _draw() -> void:
	# Pixel shadow under the sprite so the figure reads on every floor.
	draw_rect(Rect2(-8, 16, 16, 4), Color(0, 0, 0, 0.28), true)
