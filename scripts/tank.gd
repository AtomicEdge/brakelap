extends "res://scripts/enemy.gd"

## Slow blocker. Shown as the Demon. Sits on an uncollected objective when one
## exists, otherwise cuts off the Player's path. Always shootable.


var _sit_target: Node2D = null
var _shot_cooldown: float = 0.0
var shots_fired: int = 0
var armour: int = 0
var max_armour: int = 0
var last_fireball_clip_index: int = -1
var last_fireball_clip_path: String = ""
var fireball_sfx_plays: int = 0
var _fireball_players: Array[AudioStreamPlayer] = []
var _fireball_player_index: int = 0


func _ready() -> void:
	health = GameConfig.TANK_HEALTH
	max_health = GameConfig.TANK_HEALTH
	armour = GameConfig.TANK_ARMOUR
	max_armour = GameConfig.TANK_ARMOUR
	move_speed = GameConfig.TANK_SPEED
	body_radius = GameConfig.TANK_RADIUS
	character_kind = "robot"
	draw_scale = GameConfig.DEMON_DRAW_SCALE
	move_fps = GameConfig.ROBOT_MOVE_FPS
	super._ready()
	_ensure_held_gem()
	_ensure_fireball_players()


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


func is_holding_gem(gem: Node) -> bool:
	if defeated or gem == null or not is_instance_valid(gem):
		return false
	return _overlapping_gem() == gem


func is_sitting_on_pickup() -> bool:
	if defeated:
		return false
	return _sit_target != null and is_instance_valid(_sit_target) \
		and global_position.distance_to(_sit_target.global_position) <= GameConfig.TANK_SIT_DISTANCE + 6.0


func _update_sprite() -> void:
	var sprite := _sprite()
	if sprite == null:
		return
	var dancing := false
	var holding := is_overlapping_gem() and not defeated
	var moving := velocity.length() > 6.0 and not defeated
	var frame := ToonAnim.frame_index(walk_phase, moving, GameConfig.DEMON_FRAME_COUNT)
	var path := ToonAnim.demon_hold_path(moving, frame) if holding else ToonAnim.demon_walk_path(facing, frame)
	var pose := ToonAnim.demon_pose_name(facing, frame, holding, moving)
	ToonAnim.apply_sheet(sprite, path, draw_scale, body_radius, GameConfig.DEMON_CANVAS)
	sprite.set_meta("pose", pose)
	sprite.rotation = 0.0
	sprite.position = Vector2.ZERO
	if defeated:
		sprite.modulate = Color(0.45, 0.38, 0.38, 0.55)
	elif hit_flash > 0.0:
		sprite.modulate = Color(1.45, 1.45, 1.45, 1.0)
	else:
		sprite.modulate = Color.WHITE
	_update_held_gem(holding, moving, frame, dancing)
	_update_glow()
	var held_glow := get_node_or_null("HeldGemGlow") as Sprite2D
	if holding and not dancing and not defeated:
		if held_glow == null:
			held_glow = GlowFx.attach(self, "HeldGemGlow")
		var gem := get_node_or_null("HeldGem") as Sprite2D
		if held_glow != null and gem != null:
			held_glow.position = gem.position
		GlowFx.apply(held_glow, GameConfig.GLOW_GEM_COLOR, GameConfig.GLOW_GEM_RADIUS, GameConfig.GLOW_GEM_ENERGY)
	elif held_glow != null:
		held_glow.visible = false
		var held_light := get_node_or_null("HeldGemLight") as PointLight2D
		if held_light != null:
			held_light.enabled = false
			held_light.visible = false


func _ensure_held_gem() -> void:
	if get_node_or_null("HeldGem") != null:
		return
	var gem := Sprite2D.new()
	gem.name = "HeldGem"
	gem.centered = true
	gem.z_index = 1
	gem.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	gem.visible = false
	add_child(gem)


func _update_held_gem(holding: bool, moving: bool, frame: int, dancing: bool) -> void:
	_ensure_held_gem()
	var gem := get_node_or_null("HeldGem") as Sprite2D
	if gem == null:
		return
	gem.visible = holding and not dancing and not defeated
	if not gem.visible:
		return
	gem.texture = load(GameConfig.GEM_TEXTURE)
	gem.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var gap := ToonAnim.demon_hold_gap(frame, moving)
	gem.position = ToonAnim.sheet_point_to_local(gap, draw_scale, body_radius, GameConfig.DEMON_CANVAS)
	var gem_scale := GameConfig.HELD_GEM_DRAW_HEIGHT / GameConfig.GEM_SOURCE_SIZE
	if gem.texture != null and gem.texture.get_height() > 0:
		gem_scale = GameConfig.HELD_GEM_DRAW_HEIGHT / float(gem.texture.get_height())
	gem.scale = Vector2(gem_scale, gem_scale)
	gem.rotation = 0.0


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
		_play_fireball_sound()


func _ensure_fireball_players() -> void:
	if _fireball_players.size() == GameConfig.DEMON_FIREBALL_PLAYER_COUNT:
		var ready := true
		for fireball_player in _fireball_players:
			if fireball_player == null or not is_instance_valid(fireball_player):
				ready = false
				break
		if ready:
			return
	_fireball_players.clear()
	for i in range(GameConfig.DEMON_FIREBALL_PLAYER_COUNT):
		var fireball_player := AudioStreamPlayer.new()
		fireball_player.name = "FireballPlayer%d" % i
		fireball_player.bus = "Master"
		add_child(fireball_player)
		_fireball_players.append(fireball_player)


func _play_fireball_sound() -> void:
	_ensure_fireball_players()
	var clips := GameConfig.DEMON_FIREBALL_CLIPS
	if clips.is_empty() or _fireball_players.is_empty():
		return
	var index := randi() % clips.size()
	if clips.size() > 1 and index == last_fireball_clip_index:
		index = (index + 1 + randi() % (clips.size() - 1)) % clips.size()
	last_fireball_clip_index = index
	last_fireball_clip_path = clips[index]
	var stream: AudioStream = load(last_fireball_clip_path)
	if stream == null:
		return
	var fireball_player := _fireball_players[_fireball_player_index]
	_fireball_player_index = (_fireball_player_index + 1) % _fireball_players.size()
	fireball_player.stream = stream
	fireball_player.play()
	fireball_sfx_plays += 1


func _draw() -> void:
	super._draw()
	if defeated:
		return
	# Grey armour sits above the halved health bar. On a gem the armour goes see-through.
	var pip_w := 5.0
	var gap := 2.0
	var health_w := float(max_health) * pip_w + float(max_health - 1) * gap
	var armour_w := float(max_armour) * pip_w + float(maxi(max_armour - 1, 0)) * gap
	var head_y := GameConfig.TANK_RADIUS - 111.0 * GameConfig.DEMON_DRAW_SCALE - 12.0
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
