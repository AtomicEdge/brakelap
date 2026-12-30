extends Node2D

var objectives_total: int = 0
var objectives_collected: int = 0
var round_over := false
var powerup_respawn_left := 0.0
var round_layout: Dictionary = {}
var _powerup_spawn_count := 0
var floor_kind: String = "lava"
var wall_layout: String = "pillars"
var _end_hold_left: float = 0.0
var _pending_winner: String = ""
var _gem_gap_left: float = 0.0
var _role_banner_left: float = 0.0
var gems_spawned: int = 0
var last_wave_size: int = 0
var moving_gems_spawned: int = 0

@onready var player: CharacterBody2D = $Player
@onready var director: Node = $Director
@onready var abilities: Node = $OverlordAbilities
@onready var hud: CanvasLayer = $HUD
@onready var pause_layer: CanvasLayer = $PauseLayer
@onready var pickups_root: Node2D = $Pickups
@onready var bullets_root: Node2D = $Bullets
@onready var splat_layer: Node2D = $SplatLayer

var role_banner: Label = null
var _pulse_shake_left: float = 0.0
var _pulse_shake_rest: Vector2 = Vector2.ZERO
var _pulse_hitstop_token: int = 0
var _shake_amp: float = 0.0
var _shake_duration: float = 0.2


func _ready() -> void:
	add_to_group("arena")
	hud.follow_viewport_enabled = true
	pause_layer.follow_viewport_enabled = true
	_apply_floor()
	_apply_walls()
	_apply_modulate()
	GlowFx.attach(self, "AimGlow")
	_ensure_portal_fx()
	var pause_menu := CanvasLayer.new()
	pause_menu.name = "MatchPause"
	pause_menu.set_script(load("res://scripts/match_pause.gd"))
	add_child(pause_menu)
	objectives_total = GameConfig.OBJECTIVE_COUNT
	round_layout = PickupPlacer.generate_round_layout()
	_spawn_gem_wave()
	_spawn_powerup()
	_apply_decor()
	director.setup(self)
	abilities.setup(self)
	player.lives_changed.connect(_on_lives_changed)
	player.died.connect(_on_player_died)
	director.mana_changed.connect(_on_mana_changed)
	director.selection_changed.connect(_on_selection_changed)
	director.spawn_failed.connect(_on_spawn_failed)
	abilities.ultimate_changed.connect(_on_ultimate_changed)
	abilities.popup_changed.connect(_on_popup_changed)
	abilities.ability_refused.connect(_on_ability_refused)
	Session.disconnect_pause_changed.connect(_on_disconnect_pause_changed)
	_ensure_role_banner()
	_show_role_banner()
	_refresh_hud()
	_on_disconnect_pause_changed(Session.disconnect_paused)
	_ensure_gem_ping_players()
	_start_round_voice_when_clear()
	MatchMusic.start_round()
	queue_redraw()


func _process(delta: float) -> void:
	_update_pulse_shake()
	if Session.disconnect_paused:
		_restore_pulse_time()
		if PadInput.player_start_just_pressed() or PadInput.key_just_pressed(KEY_ESCAPE):
			Session.return_to_title()
		return

	if _end_hold_left > 0.0:
		_end_hold_left = maxf(_end_hold_left - delta, 0.0)
		if _end_hold_left <= 0.0 and _pending_winner != "":
			Session.finish_round(_pending_winner)
			_pending_winner = ""

	if _role_banner_left > 0.0:
		_role_banner_left = maxf(_role_banner_left - delta, 0.0)
		if role_banner != null:
			role_banner.visible = _role_banner_left > 0.0
			role_banner.modulate.a = clampf(_role_banner_left / 0.35, 0.0, 1.0) if _role_banner_left < 0.35 else 1.0

	if _gem_gap_left > 0.0 and not round_over:
		_gem_gap_left = maxf(_gem_gap_left - delta, 0.0)
		if _gem_gap_left <= 0.0:
			_spawn_gem_wave()

	if powerup_respawn_left > 0.0:
		powerup_respawn_left = maxf(powerup_respawn_left - delta, 0.0)
		if powerup_respawn_left <= 0.0 and get_tree().get_nodes_in_group("powerups").is_empty():
			_spawn_powerup()

	hud.set_powerup(player.powerup_left)
	hud.set_overlord_spawns(director.mana)
	if hud.has_method("refresh_scoreboard"):
		hud.refresh_scoreboard()
	elif Session.is_five_round() and hud.has_method("set_match_score"):
		hud.set_match_score(Session.match_round, Session.player1_wins, Session.player2_wins)
	_update_aim_glow()
	_tick_portal(delta)
	_tick_fireball_impact(delta)
	_cap_zombie_lights()
	queue_redraw()


func get_player() -> Node2D:
	return player


var _enemy_cache: Array = []
var _enemy_cache_frame: int = -1


func living_enemies() -> Array:
	var frame := Engine.get_physics_frames()
	if frame != _enemy_cache_frame:
		_enemy_cache.clear()
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if enemy != null and is_instance_valid(enemy) and enemy.get("character_kind") == "zombie":
				if enemy.has_method("is_living") and enemy.is_living():
					_enemy_cache.append(enemy)
		_enemy_cache_frame = frame
	return _enemy_cache


func fire_pulse(origin: Vector2) -> int:
	var killed := 0
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == null or not is_instance_valid(enemy):
			continue
		if String(enemy.get("character_kind")) != "zombie":
			continue
		if enemy.has_method("is_living") and not enemy.is_living():
			continue
		if (enemy as Node2D).global_position.distance_to(origin) > GameConfig.PULSE_RADIUS:
			continue
		if enemy.has_method("begin_pulse_kill"):
			enemy.begin_pulse_kill()
			killed += 1
		elif enemy.has_method("take_damage"):
			enemy.take_damage(maxi(int(enemy.get("health")), 1))
			killed += 1
	var pulse: Node2D = load("res://scripts/pulse.gd").new()
	pulse.name = "PulseRing"
	add_child(pulse)
	pulse.global_position = origin
	_start_pulse_shake()
	_start_pulse_hitstop()
	return killed


func start_shake(duration: float, amplitude: float) -> void:
	if _pulse_shake_left <= 0.0:
		_pulse_shake_rest = position
	_pulse_shake_left = maxf(_pulse_shake_left, duration)
	_shake_amp = amplitude
	_shake_duration = maxf(duration, 0.001)


func _start_pulse_shake() -> void:
	start_shake(GameConfig.PULSE_SHAKE_TIME, GameConfig.PULSE_SHAKE_AMP)


func _update_pulse_shake() -> void:
	if _pulse_shake_left <= 0.0:
		if position != _pulse_shake_rest:
			position = _pulse_shake_rest
		return
	var scale := Engine.time_scale
	var real_delta := get_process_delta_time() if scale <= 0.001 else get_process_delta_time() / scale
	_pulse_shake_left = maxf(_pulse_shake_left - real_delta, 0.0)
	if _pulse_shake_left <= 0.0:
		position = _pulse_shake_rest
		return
	var falloff := _pulse_shake_left / maxf(_shake_duration, 0.001)
	var amp := _shake_amp * falloff
	position = _pulse_shake_rest + Vector2(randf_range(-amp, amp), randf_range(-amp, amp))


func _start_pulse_hitstop() -> void:
	if GameConfig.PULSE_HITSTOP_TIME <= 0.0:
		return
	_pulse_hitstop_token += 1
	var token := _pulse_hitstop_token
	Engine.time_scale = GameConfig.PULSE_HITSTOP_SCALE
	await get_tree().create_timer(GameConfig.PULSE_HITSTOP_TIME, true, false, true).timeout
	if token == _pulse_hitstop_token:
		_restore_pulse_time()


func _restore_pulse_time() -> void:
	Engine.time_scale = 1.0


func _exit_tree() -> void:
	_restore_pulse_time()
	position = _pulse_shake_rest


func spawn_bullet(origin: Vector2, direction: Vector2) -> void:
	var packed: PackedScene = load("res://scenes/projectile.tscn")
	var bullet: Area2D = packed.instantiate()
	bullets_root.add_child(bullet)
	bullet.global_position = origin
	bullet.velocity = direction.normalized() * GameConfig.BULLET_SPEED
	bullet.rotation = direction.angle()


func spawn_robot_shot(origin: Vector2, direction: Vector2) -> void:
	var packed: PackedScene = load("res://scenes/projectile.tscn")
	var shot: Area2D = packed.instantiate()
	bullets_root.add_child(shot)
	shot.global_position = origin
	if shot.has_method("setup_robot_shot"):
		shot.setup_robot_shot(direction)
	shot.rotation = direction.angle()


func living_objective_count() -> int:
	var count := 0
	for node in get_tree().get_nodes_in_group("objectives"):
		if node.has_method("is_collected") and node.is_collected():
			continue
		count += 1
	return count


func on_gem_expired(gem: Node) -> void:
	if round_over or gem == null or not is_instance_valid(gem):
		return
	if player != null and player.has_method("try_hit"):
		player.try_hit((gem as Node2D).global_position)
	if round_over:
		return
	if gem.has_method("relocate_after_timeout"):
		var occupied := _occupied_pickup_points()
		occupied.erase((gem as Node2D).global_position)
		var avoid := player.global_position if player != null else GameConfig.PLAYER_SPAWN
		gem.relocate_after_timeout(PickupPlacer.place_objective(occupied, avoid))


func play_gem_ping() -> void:
	var clips := GameConfig.GEM_PING_CLIPS
	if clips.is_empty():
		return
	_ensure_gem_ping_players()
	if _gem_ping_players.is_empty():
		return
	var index := randi() % clips.size()
	if clips.size() > 1 and index == last_gem_ping_index:
		index = (index + 1 + randi() % (clips.size() - 1)) % clips.size()
	var path := clips[index]
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	var stream: AudioStream = load(path)
	if stream == null:
		return
	last_gem_ping_index = index
	last_gem_ping_path = path
	var ping_player := _gem_ping_players[_gem_ping_player_index]
	_gem_ping_player_index = (_gem_ping_player_index + 1) % _gem_ping_players.size()
	ping_player.stream = stream
	ping_player.pitch_scale = GameConfig.GEM_PING_PITCH
	ping_player.play()
	gem_ping_plays += 1


func _ensure_gem_ping_players() -> void:
	if _gem_ping_players.size() == GameConfig.GEM_PING_PLAYER_COUNT:
		var ready := true
		for ping_player in _gem_ping_players:
			if ping_player == null or not is_instance_valid(ping_player):
				ready = false
				break
		if ready:
			return
	_gem_ping_players.clear()
	for i in range(GameConfig.GEM_PING_PLAYER_COUNT):
		var ping_player := AudioStreamPlayer.new()
		ping_player.name = "GemPingPlayer%d" % i
		add_child(ping_player)
		_gem_ping_players.append(ping_player)


func on_objective_collected() -> void:
	if round_over:
		return
	objectives_collected += 1
	hud.set_objectives(objectives_collected, objectives_total)
	if objectives_collected >= objectives_total:
		round_over = true
		_gem_gap_left = 0.0
		if player != null and player.has_method("play_celebrate"):
			player.play_celebrate()
		_begin_end_hold("player")
		return
	if living_objective_count() <= 0:
		_gem_gap_left = GameConfig.GEM_RESPAWN_GAP


func on_powerup_collected() -> void:
	player.apply_powerup()
	powerup_respawn_left = GameConfig.POWERUP_RESPAWN
	hud.set_powerup(player.powerup_left)


func leave_kill_splat(character_kind: String, world_pos: Vector2) -> void:
	if splat_layer == null:
		return
	var kind := "robot" if character_kind == "robot" else "zombie"
	splat_layer.add_splat(kind, world_pos)


func leave_player_hit_splat(world_pos: Vector2) -> void:
	if splat_layer != null:
		splat_layer.add_splat("player_hit", world_pos)


func leave_player_death_splat(world_pos: Vector2) -> void:
	if splat_layer != null:
		splat_layer.add_splat("player_death", world_pos)


func splat_count() -> int:
	if splat_layer != null and splat_layer.has_method("splat_count"):
		return splat_layer.splat_count()
	return 0


func force_next_wave_for_test(count: int, moving: bool = false) -> void:
	_gem_gap_left = 0.0
	_spawn_gem_wave(count, moving)


func _spawn_gem_wave(forced_count: int = -1, forced_moving: bool = false) -> void:
	if round_over:
		return
	var remaining := objectives_total - objectives_collected - living_objective_count()
	if remaining <= 0:
		return
	var wave: int = forced_count if forced_count > 0 else PickupPlacer.choose_wave_size(remaining)
	wave = clampi(wave, 1, remaining)
	last_wave_size = wave
	var packed: PackedScene = load("res://scenes/objective.tscn")
	for i in range(wave):
		var pickup: Area2D = packed.instantiate()
		add_child(pickup)
		pickup.global_position = PickupPlacer.place_objective(_occupied_pickup_points(), player.global_position if player != null else GameConfig.PLAYER_SPAWN)
		if pickup.has_method("start_countdown"):
			pickup.start_countdown()
		var moving := GameConfig.GEM_MOVE_CHANCE > 0.0 and (forced_moving or (forced_count < 0 and PickupPlacer.choose_moving_gem()))
		if moving and pickup.has_method("start_moving"):
			pickup.start_moving()
			moving_gems_spawned += 1
		gems_spawned += 1


func _occupied_pickup_points() -> Array[Vector2]:
	var occupied: Array[Vector2] = []
	for node in get_tree().get_nodes_in_group("objectives"):
		if node.has_method("is_collected") and node.is_collected():
			continue
		occupied.append((node as Node2D).global_position)
	for node in get_tree().get_nodes_in_group("powerups"):
		occupied.append((node as Node2D).global_position)
	return occupied


func _spawn_powerup() -> void:
	if not get_tree().get_nodes_in_group("powerups").is_empty():
		return
	var kind := PickupPlacer.choose_powerup_kind()
	var packed: PackedScene = load("res://scenes/powerup.tscn")
	var pickup: Area2D = packed.instantiate()
	add_child(pickup)
	var occupied := _occupied_pickup_points()
	var avoid := player.global_position if player != null else GameConfig.PLAYER_SPAWN
	pickup.global_position = PickupPlacer.place_powerup(occupied, avoid)
	_powerup_spawn_count += 1


func _on_lives_changed(lives: int) -> void:
	hud.set_lives(lives)


func _on_player_died() -> void:
	if round_over:
		return
	round_over = true
	_begin_end_hold("director")


func _begin_end_hold(winner: String) -> void:
	_pending_winner = winner
	_end_hold_left = GameConfig.ROUND_END_HOLD
	MatchMusic.fade_out_for_round_end()
	if abilities != null and abilities.has_method("clear_effects"):
		abilities.clear_effects()
	_clear_barriers()


func _on_mana_changed(mana: float, mana_max: float) -> void:
	hud.set_mana(mana, mana_max)
	hud.set_overlord_spawns(mana)


func _on_selection_changed(_index: int) -> void:
	hud.set_overlord_spawns(director.mana)


func _on_spawn_failed(reason: String) -> void:
	hud.flash_fail(reason)


func _on_ultimate_changed(value: float, maximum: float, ready: bool) -> void:
	hud.set_ultimate(value, maximum, ready)


func _on_popup_changed(is_visible: bool) -> void:
	if is_visible:
		hud.show_ability_popup()
	else:
		hud.hide_ability_popup()


func _on_ability_refused(reason: String) -> void:
	hud.flash_ability(reason)


func _on_disconnect_pause_changed(paused: bool) -> void:
	pause_layer.visible = paused
	if paused:
		var label: Label = pause_layer.get_node("Panel/Message")
		label.text = "%s controller disconnected.\nReconnect it to resume, or press Start / Esc for the title screen." % Session.disconnected_role


func _refresh_hud() -> void:
	hud.set_lives(player.lives)
	hud.set_objectives(objectives_collected, objectives_total)
	hud.set_mana(director.mana, GameConfig.MANA_MAX)
	hud.set_overlord_spawns(director.mana)
	hud.set_powerup(0.0, 0.0)
	hud.set_ultimate(0.0, GameConfig.ULTIMATE_MAX, false)
	hud.hide_ability_popup()
	if hud.has_method("refresh_scoreboard"):
		hud.refresh_scoreboard()
	elif hud.has_method("set_match_score"):
		if Session.is_five_round():
			hud.set_match_score(Session.match_round, Session.player1_wins, Session.player2_wins)
		else:
			hud.set_match_score(0, 0, 0)


func _ensure_role_banner() -> void:
	if role_banner != null:
		return
	var layer := CanvasLayer.new()
	layer.name = "RoleBannerLayer"
	layer.follow_viewport_enabled = true
	add_child(layer)
	role_banner = Label.new()
	role_banner.name = "RoleBanner"
	role_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	role_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	role_banner.position = Vector2(140, 300)
	role_banner.size = Vector2(1000, 80)
	role_banner.add_theme_font_size_override("font_size", 28)
	role_banner.add_theme_color_override("font_color", Color(0.98, 0.94, 0.72, 1))
	role_banner.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.07, 1))
	role_banner.add_theme_constant_override("outline_size", 8)
	layer.add_child(role_banner)


func _show_role_banner() -> void:
	_ensure_role_banner()
	role_banner.text = Session.round_banner_text()
	role_banner.visible = true
	role_banner.modulate.a = 1.0
	_role_banner_left = GameConfig.ROLE_BANNER_TIME


func _apply_decor() -> void:
	var occupied: Array[Vector2] = []
	for node in get_tree().get_nodes_in_group("objectives"):
		occupied.append((node as Node2D).global_position)
	for node in get_tree().get_nodes_in_group("powerups"):
		occupied.append((node as Node2D).global_position)
	var decor := get_node_or_null("ArenaDecor")
	if decor == null:
		decor = load("res://scripts/arena_decor.gd").new()
		decor.name = "ArenaDecor"
		add_child(decor)
	if decor.has_method("build"):
		decor.build(floor_kind, Session.decor_seed, occupied)


func _apply_walls() -> void:
	wall_layout = Session.pick_wall_layout()
	var root := get_node_or_null("CorridorWalls")
	if root == null:
		root = Node2D.new()
		root.name = "CorridorWalls"
		add_child(root)
		move_child(root, 1)
	for child in root.get_children():
		child.queue_free()
	for rect in WallLayout.wall_rects:
		var wall: StaticBody2D = load("res://scripts/arena_wall.gd").new()
		root.add_child(wall)
		wall.setup(rect, GameConfig.WALL_FILL, GameConfig.WALL_BORDER_COLOR, false)
		wall.add_to_group("arena_walls")
	_ensure_wall_art()


func spawn_barrier(rect: Rect2) -> Node:
	var packed_script: Script = load("res://scripts/overlord_barrier.gd")
	var barrier: StaticBody2D = packed_script.new()
	add_child(barrier)
	barrier.setup_barrier(rect)
	return barrier


func active_barrier_count() -> int:
	return get_tree().get_nodes_in_group("overlord_barriers").size()


func _clear_barriers() -> void:
	for node in get_tree().get_nodes_in_group("overlord_barriers"):
		node.queue_free()
	WallLayout.clear_barriers()


func _apply_modulate() -> void:
	var modulate_node := get_node_or_null("ArenaModulate") as CanvasModulate
	if modulate_node == null:
		modulate_node = CanvasModulate.new()
		modulate_node.name = "ArenaModulate"
		add_child(modulate_node)
	modulate_node.color = GameConfig.ARENA_MODULATE


func _ensure_wall_art() -> void:
	var art := get_node_or_null("WallArt")
	if art == null:
		art = load("res://scripts/wall_layer.gd").new()
		art.name = "WallArt"
		add_child(art)
	if art.has_method("set_area"):
		art.set_area(floor_kind)
	elif art.has_method("rebuild"):
		art.rebuild()


func _apply_floor() -> void:
	floor_kind = Session.pick_floor_kind()
	var sprite := Sprite2D.new()
	sprite.name = "Floor"
	sprite.centered = false
	sprite.texture = load("res://assets/areas/%s/floor_tile.png" % floor_kind)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sprite.region_enabled = true
	sprite.region_rect = Rect2(Vector2.ZERO, GameConfig.ARENA_SIZE)
	sprite.z_index = -20
	add_child(sprite)
	move_child(sprite, 0)


func _draw() -> void:
	var size := GameConfig.ARENA_SIZE
	# Soft frame so the arena edge stays readable on every floor.
	var edge := Color(0.16, 0.14, 0.12, 0.55)
	draw_rect(Rect2(0, 0, size.x, 2), edge, true)
	draw_rect(Rect2(0, size.y - 2, size.x, 2), edge, true)
	draw_rect(Rect2(0, 0, 2, size.y), edge, true)
	draw_rect(Rect2(size.x - 2, 0, 2, size.y), edge, true)
	_draw_aim_marker()


func _draw_aim_marker() -> void:
	if director == null or director.get("aim_position") == null:
		return
	var origin := _portal_origin()
	var pulse := _portal_pulse()
	_draw_portal_glow(origin, pulse)


func _cap_zombie_lights() -> void:
	var lit: Array[Node2D] = []
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == null or not is_instance_valid(enemy):
			continue
		if String(enemy.get("character_kind")) != "zombie":
			continue
		if enemy.has_method("is_living") and not enemy.is_living():
			var dead_light := enemy.get_node_or_null("Light") as PointLight2D
			if dead_light != null:
				dead_light.enabled = false
			continue
		lit.append(enemy as Node2D)
	var origin := player.global_position if player != null else GameConfig.PLAYER_SPAWN
	lit.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return a.global_position.distance_squared_to(origin) < b.global_position.distance_squared_to(origin)
	)
	for i in range(lit.size()):
		var light := lit[i].get_node_or_null("Light") as PointLight2D
		if light == null:
			continue
		light.enabled = i < GameConfig.LIGHT_ZOMBIE_MAX
		light.visible = light.enabled


var _portal_tex: Texture2D = null
var _portal_light_tex: Texture2D = null
var _portal_sparks: CPUParticles2D = null
var _portal_burst_left := 0.0
var _portal_burst_age := 99.0
var _portal_burst_scale := 1.0
var _portal_time := 0.0


func portal_spawn_burst(demon: bool) -> void:
	_ensure_portal_fx()
	if _portal_burst_age < GameConfig.PORTAL_BURST_GAP:
		return
	_portal_burst_age = 0.0
	_portal_burst_left = GameConfig.PORTAL_BURST_TIME
	_portal_burst_scale = 1.22 if demon else 1.0
	_puff_portal_sparks(demon)


func _ensure_portal_fx() -> void:
	if _portal_tex == null:
		_portal_tex = _make_portal_texture()
	if _portal_light_tex == null:
		_portal_light_tex = _make_portal_light_texture()
	if _portal_sparks == null or not is_instance_valid(_portal_sparks):
		_portal_sparks = _make_portal_sparks()
		add_child(_portal_sparks)
	var glow := get_node_or_null("AimGlow") as Sprite2D
	if glow != null:
		glow.visible = false
	var light := get_node_or_null("AimLight") as PointLight2D
	if light != null and _portal_light_tex != null:
		light.texture = _portal_light_tex


func _tick_portal(delta: float) -> void:
	_portal_time += delta
	_portal_burst_age += delta
	_portal_burst_left = maxf(_portal_burst_left - delta, 0.0)


func _portal_origin() -> Vector2:
	if abilities != null and abilities.has_method("horde_active") and abilities.horde_active():
		return abilities.horde_locked_origin
	if director != null and director.get("aim_position") != null:
		return director.aim_position
	return Vector2(GameConfig.ARENA_SIZE.x * 0.5, GameConfig.SPAWN_MARKER_TOP)


func _portal_pulse() -> float:
	var wave := sin(_portal_time * TAU / GameConfig.PORTAL_PULSE_TIME)
	var pulse := 1.0 + GameConfig.PORTAL_PULSE_AMOUNT * wave
	if _portal_burst_left > 0.0:
		var u := _portal_burst_left / GameConfig.PORTAL_BURST_TIME
		var flash := lerpf(1.0, GameConfig.PORTAL_BURST_ENERGY, u * u)
		pulse *= flash
	return minf(pulse, GameConfig.PORTAL_BURST_CAP)


func _update_aim_glow() -> void:
	_ensure_portal_fx()
	var glow := get_node_or_null("AimGlow") as Sprite2D
	if glow != null:
		glow.visible = false
	var light := get_node_or_null("AimLight") as PointLight2D
	if director == null or director.get("aim_position") == null:
		if light != null:
			light.enabled = false
		return
	var origin := _portal_origin()
	var wall := _portal_wall_point(origin)
	var inward := _portal_inward(origin)
	if light != null:
		light.enabled = true
		light.visible = true
		light.texture = _portal_light_tex
		light.color = GameConfig.GLOW_AIM_COLOR
		light.position = wall + inward * 18.0
		light.rotation = inward.angle() + PI * 0.5
		var burst_size := 1.0 + 0.18 * (_portal_burst_left / GameConfig.PORTAL_BURST_TIME) * _portal_burst_scale
		light.texture_scale = 1.15 * burst_size
		light.energy = GameConfig.GLOW_AIM_ENERGY * GameConfig.LIGHT_ENERGY_MULT * _portal_pulse()
	if _portal_sparks != null:
		_portal_sparks.position = wall + inward * 6.0
		_portal_sparks.direction = inward


func _draw_portal_glow(origin: Vector2, pulse: float) -> void:
	if _portal_tex == null:
		_portal_tex = _make_portal_texture()
	var colour := Color(1.0, 0.28, 0.12, clampf(0.55 * pulse, 0.0, 1.0))
	var depth := GameConfig.PORTAL_TAIL * (1.0 + 0.12 * maxf(_portal_burst_scale - 1.0, 0.0) * (_portal_burst_left / maxf(GameConfig.PORTAL_BURST_TIME, 0.001)))
	for piece in _portal_pieces(origin):
		_draw_portal_piece(piece, depth, colour)


func _portal_pieces(origin: Vector2) -> Array[Dictionary]:
	var rect := _inner_arena_rect()
	var half := GameConfig.PORTAL_LENGTH * 0.5
	var pieces: Array[Dictionary] = []
	var edge := _portal_edge(origin)
	var wall := _portal_wall_point(origin)
	if edge == "top" or edge == "bottom":
		var left := wall.x - half
		var right := wall.x + half
		if left < rect.position.x:
			var wrap := rect.position.x - left
			pieces.append({"edge": "left" if edge == "top" else "left", "from": rect.position.y if edge == "top" else rect.end.y, "to": (rect.position.y + wrap) if edge == "top" else (rect.end.y - wrap), "wall": rect.position.x})
			left = rect.position.x
		if right > rect.end.x:
			var wrap_r := right - rect.end.x
			pieces.append({"edge": "right", "from": rect.position.y if edge == "top" else rect.end.y, "to": (rect.position.y + wrap_r) if edge == "top" else (rect.end.y - wrap_r), "wall": rect.end.x})
			right = rect.end.x
		pieces.append({"edge": edge, "from": left, "to": right, "wall": rect.position.y if edge == "top" else rect.end.y})
	else:
		var top := wall.y - half
		var bot := wall.y + half
		if top < rect.position.y:
			var wrap_t := rect.position.y - top
			pieces.append({"edge": "top", "from": rect.position.x if edge == "left" else rect.end.x, "to": (rect.position.x + wrap_t) if edge == "left" else (rect.end.x - wrap_t), "wall": rect.position.y})
			top = rect.position.y
		if bot > rect.end.y:
			var wrap_b := bot - rect.end.y
			pieces.append({"edge": "bottom", "from": rect.position.x if edge == "left" else rect.end.x, "to": (rect.position.x + wrap_b) if edge == "left" else (rect.end.x - wrap_b), "wall": rect.end.y})
			bot = rect.end.y
		pieces.append({"edge": edge, "from": top, "to": bot, "wall": rect.position.x if edge == "left" else rect.end.x})
	return pieces


func _draw_portal_piece(piece: Dictionary, depth: float, colour: Color) -> void:
	var edge := String(piece["edge"])
	var a := float(piece["from"])
	var b := float(piece["to"])
	if b < a:
		var swap := a
		a = b
		b = swap
	var wall := float(piece["wall"])
	var rect := Rect2()
	var flip_v := false
	var rotate := false
	match edge:
		"top":
			rect = Rect2(a, wall, b - a, depth)
		"bottom":
			rect = Rect2(a, wall - depth, b - a, depth)
			flip_v = true
		"left":
			rect = Rect2(wall, a, depth, b - a)
			rotate = true
		"right":
			rect = Rect2(wall - depth, a, depth, b - a)
			rotate = true
			flip_v = true
	rect = rect.intersection(_inner_arena_rect())
	if rect.size.x < 1.0 or rect.size.y < 1.0:
		return
	if rotate:
		# Side strips use the same texture turned so the bright edge hugs the wall.
		draw_set_transform(rect.position + rect.size * 0.5, PI * 0.5 if edge == "left" else -PI * 0.5, Vector2.ONE)
		var local := Rect2(-rect.size.y * 0.5, -rect.size.x * 0.5, rect.size.y, rect.size.x)
		if edge == "right":
			local.position.y = -local.size.y - local.position.y
		draw_texture_rect(_portal_tex, local, false, colour)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif flip_v:
		draw_texture_rect(_portal_tex, Rect2(rect.position.x, rect.end.y, rect.size.x, -rect.size.y), false, colour)
	else:
		draw_texture_rect(_portal_tex, rect, false, colour)


func _inner_arena_rect() -> Rect2:
	return Rect2(0.0, GameConfig.HUD_TOP, GameConfig.ARENA_SIZE.x, GameConfig.ARENA_SIZE.y - GameConfig.HUD_TOP)


func _portal_edge(origin: Vector2) -> String:
	var rect: Rect2 = director.aim_perimeter_rect() if director != null and director.has_method("aim_perimeter_rect") else Rect2(34, 124, 1212, 562)
	var dl := absf(origin.x - rect.position.x)
	var dr := absf(origin.x - rect.end.x)
	var dt := absf(origin.y - rect.position.y)
	var db := absf(origin.y - rect.end.y)
	var best := minf(minf(dl, dr), minf(dt, db))
	if is_equal_approx(best, dt):
		return "top"
	if is_equal_approx(best, db):
		return "bottom"
	if is_equal_approx(best, dl):
		return "left"
	return "right"


func _portal_wall_point(origin: Vector2) -> Vector2:
	var rect := _inner_arena_rect()
	match _portal_edge(origin):
		"top":
			return Vector2(clampf(origin.x, rect.position.x, rect.end.x), rect.position.y)
		"bottom":
			return Vector2(clampf(origin.x, rect.position.x, rect.end.x), rect.end.y)
		"left":
			return Vector2(rect.position.x, clampf(origin.y, rect.position.y, rect.end.y))
		_:
			return Vector2(rect.end.x, clampf(origin.y, rect.position.y, rect.end.y))


func _portal_inward(origin: Vector2) -> Vector2:
	match _portal_edge(origin):
		"top":
			return Vector2.DOWN
		"bottom":
			return Vector2.UP
		"left":
			return Vector2.RIGHT
		_:
			return Vector2.LEFT


func _make_portal_texture() -> Texture2D:
	var w := 128
	var h := 64
	var image := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var inward := float(y) / float(h - 1)
		var core := clampf(1.0 - inward / 0.62, 0.0, 1.0)
		core = core * core
		var tail := clampf(1.0 - inward, 0.0, 1.0)
		tail = tail * tail * 0.45
		var fall := maxf(core, tail)
		for x in range(w):
			var along := float(x) / float(w - 1)
			var taper := smoothstep(0.0, 0.16, along) * smoothstep(0.0, 0.16, 1.0 - along)
			var alpha := fall * taper
			image.set_pixel(x, y, Color(1.0, 0.35, 0.16, alpha))
	return ImageTexture.create_from_image(image)


func _make_portal_light_texture() -> Texture2D:
	var w := 128
	var h := 64
	var image := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var centre := Vector2(w * 0.5, h * 0.18)
	for y in range(h):
		for x in range(w):
			var d := Vector2((x - centre.x) / (w * 0.48), (y - centre.y) / (h * 0.42)).length()
			var alpha := clampf(1.0 - d, 0.0, 1.0)
			image.set_pixel(x, y, Color(1, 1, 1, alpha * alpha))
	return ImageTexture.create_from_image(image)


func _make_portal_sparks() -> CPUParticles2D:
	var sparks := CPUParticles2D.new()
	sparks.name = "PortalSparks"
	sparks.amount = 8
	sparks.lifetime = 0.32
	sparks.one_shot = true
	sparks.explosiveness = 0.9
	sparks.emitting = false
	sparks.local_coords = false
	sparks.direction = Vector2.DOWN
	sparks.spread = 28.0
	sparks.initial_velocity_min = 28.0
	sparks.initial_velocity_max = 62.0
	sparks.gravity = Vector2(0.0, 30.0)
	sparks.scale_amount_min = 0.4
	sparks.scale_amount_max = 0.8
	sparks.color = Color(1.0, 0.42, 0.16, 0.9)
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sparks.material = material
	sparks.z_index = 7
	return sparks


func _puff_portal_sparks(demon: bool) -> void:
	if _portal_sparks == null:
		return
	_portal_sparks.amount = 7 if demon else 4
	_portal_sparks.initial_velocity_max = 78.0 if demon else 58.0
	_portal_sparks.restart()
	_portal_sparks.emitting = true


var _impact_light: PointLight2D = null
var _impact_ring: Sprite2D = null
var _impact_sparks: CPUParticles2D = null
var _impact_left := 0.0
var _impact_duration := 0.30
var _impact_energy := 0.0
var _impact_radius := 0.0


func fireball_impact(at: Vector2, direction: Vector2, full: bool) -> void:
	_ensure_impact_fx()
	var scale := 1.0 if full else 0.55
	_impact_duration = 0.45
	_impact_left = _impact_duration
	_impact_energy = GameConfig.GLOW_DEMON_SHOT_ENERGY * 4.5 * scale
	_impact_radius = GameConfig.GLOW_DEMON_SHOT_RADIUS * 1.85 * scale
	_impact_light.position = at
	_impact_light.enabled = true
	_impact_light.visible = true
	_impact_ring.position = at
	_impact_ring.visible = true
	_impact_ring.scale = Vector2.ONE * (1.15 * scale)
	_impact_ring.modulate = Color(1.0, 0.78, 0.32, 1.0)
	var away := direction.normalized() if direction.length() > 0.1 else Vector2.RIGHT
	_impact_sparks.position = at
	_impact_sparks.direction = away
	_impact_sparks.amount = 10 if full else 6
	_impact_sparks.lifetime = 0.5
	_impact_sparks.restart()
	_impact_sparks.emitting = true
	_apply_impact_fade(1.0)


func _ensure_impact_fx() -> void:
	if _impact_light == null or not is_instance_valid(_impact_light):
		_impact_light = PointLight2D.new()
		_impact_light.name = "FireballImpactLight"
		_impact_light.texture = GlowFx.light_texture()
		_impact_light.color = Color(1.0, 0.55, 0.18, 1.0)
		_impact_light.blend_mode = Light2D.BLEND_MODE_ADD
		_impact_light.shadow_enabled = false
		_impact_light.enabled = false
		add_child(_impact_light)
	if _impact_ring == null or not is_instance_valid(_impact_ring):
		_impact_ring = Sprite2D.new()
		_impact_ring.name = "FireballImpactRing"
		_impact_ring.texture = _make_impact_ring_texture()
		_impact_ring.centered = true
		_impact_ring.z_index = 24
		var material := CanvasItemMaterial.new()
		material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_impact_ring.material = material
		_impact_ring.visible = false
		add_child(_impact_ring)
	if _impact_sparks == null or not is_instance_valid(_impact_sparks):
		_impact_sparks = CPUParticles2D.new()
		_impact_sparks.name = "FireballImpactSparks"
		_impact_sparks.amount = 12
		_impact_sparks.lifetime = 0.5
		_impact_sparks.one_shot = true
		_impact_sparks.explosiveness = 0.95
		_impact_sparks.emitting = false
		_impact_sparks.spread = 48.0
		_impact_sparks.initial_velocity_min = 90.0
		_impact_sparks.initial_velocity_max = 190.0
		_impact_sparks.damping_min = 40.0
		_impact_sparks.damping_max = 90.0
		_impact_sparks.gravity = Vector2.ZERO
		_impact_sparks.scale_amount_min = 1.1
		_impact_sparks.scale_amount_max = 2.0
		_impact_sparks.color = Color(1.0, 0.62, 0.22, 1.0)
		var spark_mat := CanvasItemMaterial.new()
		spark_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_impact_sparks.material = spark_mat
		_impact_sparks.z_index = 24
		add_child(_impact_sparks)


func _tick_fireball_impact(delta: float) -> void:
	if _impact_left <= 0.0:
		return
	_impact_left = maxf(_impact_left - delta, 0.0)
	var u := _impact_left / maxf(_impact_duration, 0.001)
	_apply_impact_fade(u)
	if _impact_ring != null:
		var grow := lerpf(2.4, 1.15, u)
		_impact_ring.scale = Vector2.ONE * grow
	if _impact_left <= 0.0:
		if _impact_light != null:
			_impact_light.enabled = false
		if _impact_ring != null:
			_impact_ring.visible = false


func _apply_impact_fade(u: float) -> void:
	if _impact_light == null:
		return
	var ease := u * u
	_impact_light.energy = _impact_energy * ease * GameConfig.LIGHT_ENERGY_MULT
	var tex_size := float(GameConfig.LIGHT_TEXTURE_SIZE)
	var radius := _impact_radius * lerpf(0.85, 1.15, ease)
	_impact_light.texture_scale = (radius * 2.0 * GameConfig.LIGHT_RANGE_MULT) / tex_size
	if _impact_ring != null:
		_impact_ring.modulate.a = 0.95 * ease


func _make_impact_ring_texture() -> Texture2D:
	var size := 128
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var centre := Vector2(size * 0.5, size * 0.5)
	for y in range(size):
		for x in range(size):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(centre) / (size * 0.5)
			var ring := clampf(1.0 - absf(d - 0.62) / 0.22, 0.0, 1.0)
			var core := clampf(1.0 - d / 0.35, 0.0, 1.0)
			var alpha := maxf(ring * ring, core * 0.85)
			image.set_pixel(x, y, Color(1.0, 0.78, 0.32, alpha))
	return ImageTexture.create_from_image(image)



var last_gem_ping_index: int = -1
var last_gem_ping_path: String = ""
var gem_ping_plays: int = 0
var _gem_ping_players: Array[AudioStreamPlayer] = []
var _gem_ping_player_index: int = 0
var last_round_start_clip_index: int = -1
var last_round_start_clip_path: String = ""
var round_start_sfx_plays: int = 0
var _round_start_player: AudioStreamPlayer = null


func _start_round_voice_when_clear() -> void:
	IntroAudio.stop_intro()
	var waited := 0.0
	while (IntroAudio.is_music_playing() or _win_announcement_playing()) and waited < 8.0:
		await get_tree().create_timer(0.05).timeout
		waited += 0.05
	_play_round_start_voice()


func _win_announcement_playing() -> bool:
	var screen := Session.current_screen()
	if screen != null and screen.has_method("is_any_audio_playing") and screen.is_any_audio_playing():
		return true
	var root := get_tree().get_first_node_in_group("game_root")
	if root != null:
		var held: Node = root.get("held_arena")
		var under: Node = root.get("under_screen")
		for node in [held, under, root.get("current_screen")]:
			if node != null and is_instance_valid(node) and node.has_method("is_any_audio_playing") and node.is_any_audio_playing():
				return true
	return false


func _play_round_start_voice() -> void:
	var clips := GameConfig.ROUND_START_CLIPS
	if clips.is_empty():
		return
	var available: PackedStringArray = []
	for path in clips:
		if path != "" and ResourceLoader.exists(path):
			available.append(path)
	if available.is_empty():
		return
	var index := randi() % available.size()
	if available.size() > 1 and Session.last_round_begin_index >= 0:
		if available[index] == Session.last_round_begin_path:
			index = (index + 1 + randi() % (available.size() - 1)) % available.size()
	Session.last_round_begin_path = available[index]
	Session.last_round_begin_index = index
	last_round_start_clip_path = available[index]
	last_round_start_clip_index = index
	var stream: AudioStream = load(last_round_start_clip_path)
	if stream == null:
		return
	if _round_start_player == null or not is_instance_valid(_round_start_player):
		_round_start_player = AudioStreamPlayer.new()
		_round_start_player.name = "RoundStartPlayer"
		add_child(_round_start_player)
	_round_start_player.stream = stream
	_round_start_player.play()
	round_start_sfx_plays += 1
