extends "res://scripts/enemy.gd"

## Fast, fragile chaser. Shown as the Zombie.


func _ready() -> void:
	health = GameConfig.GOBLIN_HEALTH
	max_health = GameConfig.GOBLIN_HEALTH
	move_speed = GameConfig.GOBLIN_SPEED
	body_radius = GameConfig.GOBLIN_RADIUS
	character_kind = "zombie"
	draw_scale = GameConfig.ZOMBIE_DRAW_SCALE
	move_fps = GameConfig.ZOMBIE_MOVE_FPS
	super._ready()


func _update_ai(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		velocity = Vector2.ZERO
		return
	var chase_target := WallLayout.detour_point(global_position, player.global_position, body_radius)
	var offset := chase_target - global_position
	if offset.length() < 2.0:
		velocity = Vector2.ZERO
		return
	velocity = offset.normalized() * current_move_speed()
