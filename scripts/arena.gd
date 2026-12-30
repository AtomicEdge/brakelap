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
	if hud.has_method("set_pulse_charge"):
		hud.set_pulse_charge(player.pulse_ready)
	hud.set_overlord_spawns(director.mana)
	if Session.is_five_round() and hud.has_method("set_match_score"):
		hud.set_match_score(Session.match_round, Session.player1_wins, Session.player2_wins)
	_update_aim_glow()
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
	if hud.has_method("set_match_score"):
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
	var pos: Vector2 = director.aim_position
	draw_circle(pos, GameConfig.SPAWN_MARKER_RADIUS + 3.0, Color(0.08, 0.05, 0.04, 0.55))
	draw_circle(pos, GameConfig.SPAWN_MARKER_RADIUS, Color(0.95, 0.42, 0.28, 0.95))
	draw_circle(pos, 4.0, Color(1.0, 0.92, 0.72, 1.0))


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


func _update_aim_glow() -> void:
	var glow := get_node_or_null("AimGlow") as Sprite2D
	if glow == null:
		glow = GlowFx.attach(self, "AimGlow")
	if director == null or director.get("aim_position") == null:
		GlowFx.apply(glow, GameConfig.GLOW_AIM_COLOR, GameConfig.GLOW_AIM_RADIUS, 0.0)
		return
	glow.position = director.aim_position
	glow.z_index = 6
	GlowFx.apply(glow, GameConfig.GLOW_AIM_COLOR, GameConfig.GLOW_AIM_RADIUS, GameConfig.GLOW_AIM_ENERGY)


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
