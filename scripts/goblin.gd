extends "res://scripts/enemy.gd"

## Fast, fragile chaser.


func _ready() -> void:
	health = GameConfig.GOBLIN_HEALTH
	max_health = GameConfig.GOBLIN_HEALTH
	move_speed = GameConfig.GOBLIN_SPEED
	body_radius = GameConfig.GOBLIN_RADIUS
	super._ready()


func _update_ai(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		velocity = Vector2.ZERO
		return
	var offset := player.global_position - global_position
	if offset.length() < 2.0:
		velocity = Vector2.ZERO
		return
	velocity = offset.normalized() * move_speed


var _anim := 0.0


func _update_sprite() -> void:
	super._update_sprite()
	var sprite := _sprite()
	if sprite == null:
		return
	_anim += get_physics_process_delta_time() * 10.0
	var frame := 1 if velocity.length() > 8.0 and int(_anim) % 2 == 0 else 0
	var face := _facing_name(velocity) if velocity.length() > 4.0 else "down"
	sprite.texture = load("res://assets/sprites/goblin_%s_%d.png" % [face, frame])
