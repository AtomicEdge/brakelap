extends Node2D

var objectives_total: int = 0
var objectives_collected: int = 0
var round_over := false
var powerup_respawn_left := 0.0
var round_layout: Dictionary = {}
var _powerup_spawn_count := 0
var floor_kind: String = "grass"
var _end_hold_left: float = 0.0
var _pending_winner: String = ""

@onready var player: CharacterBody2D = $Player
@onready var director: Node = $Director
@onready var abilities: Node = $OverlordAbilities
@onready var hud: CanvasLayer = $HUD
@onready var pause_layer: CanvasLayer = $PauseLayer
@onready var pickups_root: Node2D = $Pickups
@onready var bullets_root: Node2D = $Bullets
@onready var maraca_party: Node = $MaracaParty
@onready var splat_layer: Node2D = $SplatLayer


func _ready() -> void:
	add_to_group("arena")
	hud.follow_viewport_enabled = true
	pause_layer.follow_viewport_enabled = true
	_apply_floor()
	objectives_total = GameConfig.OBJECTIVE_COUNT
	round_layout = PickupPlacer.generate_round_layout()
	_spawn_objectives()
	_spawn_powerup()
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
	_refresh_hud()
	_on_disconnect_pause_changed(Session.disconnect_paused)
	queue_redraw()


func _process(delta: float) -> void:
	if Session.disconnect_paused:
		if PadInput.player_start_just_pressed() or PadInput.key_just_pressed(KEY_ESCAPE):
			Session.return_to_title()
		return

	if _end_hold_left > 0.0:
		_end_hold_left = maxf(_end_hold_left - delta, 0.0)
		if _end_hold_left <= 0.0 and _pending_winner != "":
			Session.finish_round(_pending_winner)
			_pending_winner = ""

	if powerup_respawn_left > 0.0:
		powerup_respawn_left = maxf(powerup_respawn_left - delta, 0.0)
		if powerup_respawn_left <= 0.0 and get_tree().get_nodes_in_group("powerups").is_empty():
			_spawn_powerup()

	hud.set_powerup(player.powerup_left, maraca_party.dance_left if maraca_party != null else 0.0)
	var affordable: bool = director.surge_active or director.mana + 0.001 >= director.selected_cost()
	hud.set_enemy_selection(director.selected_name(), director.selected_cost(), affordable, director.surge_active)
	hud.set_surge(maraca_party.surge_left if maraca_party != null else 0.0)
	if abilities != null:
		hud.set_ability_availability(abilities.freeze_available(), abilities.lightning_available())
	queue_redraw()


func get_player() -> Node2D:
	return player


func spawn_bullet(origin: Vector2, direction: Vector2) -> void:
	var packed: PackedScene = load("res://scenes/projectile.tscn")
	var bullet: Area2D = packed.instantiate()
	bullets_root.add_child(bullet)
	bullet.global_position = origin
	bullet.velocity = direction.normalized() * GameConfig.BULLET_SPEED
	bullet.rotation = direction.angle()


func on_objective_collected() -> void:
	if round_over:
		return
	objectives_collected += 1
	hud.set_objectives(objectives_collected, objectives_total)
	if objectives_collected >= objectives_total:
		round_over = true
		if player != null and player.has_method("play_celebrate"):
			player.play_celebrate()
		_begin_end_hold("player")


func on_powerup_collected() -> void:
	player.apply_powerup()
	powerup_respawn_left = GameConfig.POWERUP_RESPAWN
	hud.set_powerup(player.powerup_left, maraca_party.dance_left if maraca_party != null else 0.0)


func on_maraca_collected() -> void:
	if maraca_party != null and maraca_party.has_method("start_dance"):
		maraca_party.start_dance()
	powerup_respawn_left = GameConfig.POWERUP_RESPAWN
	hud.set_powerup(player.powerup_left, maraca_party.dance_left if maraca_party != null else 0.0)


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


func _spawn_objectives() -> void:
	var packed: PackedScene = load("res://scenes/objective.tscn")
	var positions: Array = round_layout.get("objectives", [])
	for pos in positions:
		var pickup: Area2D = packed.instantiate()
		add_child(pickup)
		pickup.global_position = pos


func _spawn_powerup() -> void:
	if not get_tree().get_nodes_in_group("powerups").is_empty():
		return
	var kind := PickupPlacer.choose_powerup_kind()
	var packed: PackedScene = load("res://scenes/maraca.tscn" if kind == "maraca" else "res://scenes/powerup.tscn")
	var pickup: Area2D = packed.instantiate()
	add_child(pickup)
	var occupied: Array[Vector2] = []
	for node in get_tree().get_nodes_in_group("objectives"):
		if node.has_method("is_collected") and node.is_collected():
			continue
		occupied.append((node as Node2D).global_position)
	var avoid := player.global_position if player != null else GameConfig.PLAYER_SPAWN
	if _powerup_spawn_count == 0 and round_layout.has("powerup"):
		pickup.global_position = round_layout["powerup"]
	else:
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
	if maraca_party != null and maraca_party.has_method("stop_all"):
		maraca_party.stop_all()
	if abilities != null and abilities.has_method("clear_effects"):
		abilities.clear_effects()


func _on_mana_changed(mana: float, mana_max: float) -> void:
	hud.set_mana(mana, mana_max)
	var affordable: bool = director.surge_active or mana + 0.001 >= director.selected_cost()
	hud.set_enemy_selection(director.selected_name(), director.selected_cost(), affordable, director.surge_active)


func _on_selection_changed(_index: int) -> void:
	var affordable: bool = director.surge_active or director.mana + 0.001 >= director.selected_cost()
	hud.set_enemy_selection(director.selected_name(), director.selected_cost(), affordable, director.surge_active)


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
	hud.set_enemy_selection(director.selected_name(), director.selected_cost(), true)
	hud.set_powerup(0.0, 0.0)
	hud.set_surge(0.0)
	hud.set_ultimate(0.0, GameConfig.ULTIMATE_MAX, false)
	hud.hide_ability_popup()


func _apply_floor() -> void:
	floor_kind = Session.pick_floor_kind()
	var sprite := Sprite2D.new()
	sprite.name = "Floor"
	sprite.centered = false
	sprite.texture = load("res://assets/floors/%s.png" % floor_kind)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if sprite.texture != null:
		sprite.scale = Vector2(
			GameConfig.ARENA_SIZE.x / float(sprite.texture.get_width()),
			GameConfig.ARENA_SIZE.y / float(sprite.texture.get_height())
		)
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
	if maraca_party != null and maraca_party.has_method("is_surging") and maraca_party.is_surging():
		var pulse := 0.45 + 0.25 * sin(Time.get_ticks_msec() / 90.0)
		var surge := Color(0.72, 0.12, 0.38, pulse)
		var thick := 10.0
		draw_rect(Rect2(0, GameConfig.HUD_TOP, size.x, thick), surge, true)
		draw_rect(Rect2(0, size.y - thick, size.x, thick), surge, true)
		draw_rect(Rect2(0, GameConfig.HUD_TOP, thick, size.y - GameConfig.HUD_TOP), surge, true)
		draw_rect(Rect2(size.x - thick, GameConfig.HUD_TOP, thick, size.y - GameConfig.HUD_TOP), surge, true)
	elif maraca_party != null and maraca_party.cue_active:
		var cue := Color(0.95, 0.78, 0.22, 0.55)
		draw_rect(Rect2(0, GameConfig.HUD_TOP, size.x, 6.0), cue, true)
		draw_rect(Rect2(0, size.y - 6.0, size.x, 6.0), cue, true)
	# Soft edge markers so Director spawns read clearly.
	draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.5 - 18, GameConfig.HUD_TOP + 8), "Y", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95, 0.85, 0.3, 0.35))
	draw_string(ThemeDB.fallback_font, Vector2(size.x - 28, size.y * 0.5), "B", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.9, 0.3, 0.28, 0.35))
	draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.5 - 8, size.y - 16), "A", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.4, 0.85, 0.4, 0.35))
	draw_string(ThemeDB.fallback_font, Vector2(12, size.y * 0.5), "X", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.35, 0.55, 0.95, 0.35))
