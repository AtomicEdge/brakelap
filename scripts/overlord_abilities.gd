extends Node

## Overlord ultimate bar and D-pad abilities. Independent of mana.

signal ultimate_changed(value: float, maximum: float, ready: bool)
signal popup_changed(visible: bool)
signal ability_used(ability: String)
signal ability_refused(reason: String)

const ABILITY_FREEZE := "freeze"
const ABILITY_FLAME := "flame"
const ABILITY_LIGHTNING := "lightning"
const ABILITY_HORDE := "horde"

var ultimate: float = 0.0
var popup_visible := false
var last_refuse_reason: String = ""
var last_power_sfx_path: String = ""
var last_horde_edge: String = ""
var horde_spawn_positions: Array[Vector2] = []

var _arena: Node = null
var _ready_announced := false
var _horde_left: int = 0
var _horde_edge: String = ""
var _horde_timer: float = 0.0
var _horde_index: int = 0
var _sfx: AudioStreamPlayer = null


func setup(arena: Node) -> void:
	_arena = arena
	ultimate = 0.0
	popup_visible = false
	_ready_announced = false
	_clear_horde()
	_ensure_sfx()
	ultimate_changed.emit(ultimate, GameConfig.ULTIMATE_MAX, false)
	popup_changed.emit(false)


func _process(delta: float) -> void:
	if _arena == null or not Session.round_active:
		return
	if _arena.get("round_over") == true:
		_hide_popup()
		return

	_tick_ultimate(delta)
	_tick_horde(delta)
	_poll_input()


func is_ready() -> bool:
	return ultimate + GameConfig.ULTIMATE_READY_EPSILON >= GameConfig.ULTIMATE_MAX


func freeze_available() -> bool:
	var player := _player()
	if player == null or not player.has_method("can_be_frozen"):
		return false
	return player.can_be_frozen()


func lightning_available() -> bool:
	return _living_enemy_count() > 0


func ability_available(ability: String) -> bool:
	match ability:
		ABILITY_FREEZE:
			return freeze_available()
		ABILITY_LIGHTNING:
			return lightning_available()
		ABILITY_FLAME, ABILITY_HORDE:
			return true
		_:
			return false


func fill_ultimate() -> void:
	ultimate = GameConfig.ULTIMATE_MAX
	_on_became_ready()
	ultimate_changed.emit(ultimate, GameConfig.ULTIMATE_MAX, true)


func try_use(ability: String) -> bool:
	if not is_ready() or not popup_visible:
		return false
	if not ability_available(ability):
		last_refuse_reason = _refuse_reason(ability)
		ability_refused.emit(last_refuse_reason)
		return false
	var used := false
	match ability:
		ABILITY_FREEZE:
			used = _cast_freeze()
		ABILITY_FLAME:
			used = _cast_flame()
		ABILITY_LIGHTNING:
			used = _cast_lightning()
		ABILITY_HORDE:
			used = _cast_horde()
	if not used:
		last_refuse_reason = _refuse_reason(ability)
		ability_refused.emit(last_refuse_reason)
		return false
	ultimate = 0.0
	_ready_announced = false
	_hide_popup()
	ultimate_changed.emit(ultimate, GameConfig.ULTIMATE_MAX, false)
	ability_used.emit(ability)
	return true


func clear_effects() -> void:
	_clear_horde()
	_hide_popup()
	ultimate = 0.0
	_ready_announced = false
	if _arena == null:
		return
	for node in get_tree().get_nodes_in_group("flame_patches"):
		node.queue_free()
	var player := _player()
	if player != null:
		player.freeze_left = 0.0
		player.freeze_immune_left = 0.0
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if "haste_left" in enemy:
			enemy.haste_left = 0.0


func flame_position_is_fair(center: Vector2) -> bool:
	var radius := GameConfig.flame_radius()
	var size := GameConfig.ARENA_SIZE
	var pad := GameConfig.FLAME_EDGE_PAD
	if center.x - radius < pad or center.x + radius > size.x - pad:
		return false
	if center.y - radius < GameConfig.HUD_TOP + pad or center.y + radius > size.y - pad:
		return false
	return true


func flame_strip_spacing() -> float:
	return GameConfig.flame_radius() * GameConfig.FLAME_STRIP_SPACING_MULT


func flame_strip_positions(center: Vector2, horizontal: bool) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	var count := GameConfig.FLAME_STRIP_COUNT
	var spacing := flame_strip_spacing()
	var mid := float(count - 1) * 0.5
	for i in range(count):
		var offset := (float(i) - mid) * spacing
		if horizontal:
			positions.append(center + Vector2(offset, 0.0))
		else:
			positions.append(center + Vector2(0.0, offset))
	return positions


func flame_strip_clear_of_walls(center: Vector2, horizontal: bool) -> bool:
	var radius := GameConfig.flame_radius() * 0.55
	for pos in flame_strip_positions(center, horizontal):
		if WallLayout.circle_hits_blocker(pos, radius, false):
			return false
	return true


func flame_strip_is_fair(center: Vector2, horizontal: bool) -> bool:
	for pos in flame_strip_positions(center, horizontal):
		if not flame_position_is_fair(pos):
			return false
	return true


func pick_flame_position(rng: RandomNumberGenerator = null) -> Vector2:
	return pick_flame_strip(rng)["center"]


func pick_flame_strip(rng: RandomNumberGenerator = null) -> Dictionary:
	var radius := GameConfig.flame_radius()
	var size := GameConfig.ARENA_SIZE
	var pad := GameConfig.FLAME_EDGE_PAD
	var spacing := flame_strip_spacing()
	var half_span := spacing * float(GameConfig.FLAME_STRIP_COUNT - 1) * 0.5
	var roller := rng if rng != null else _default_rng()
	for _i in range(36):
		var horizontal := roller.randf() < 0.5
		var min_x := radius + pad + (half_span if horizontal else 0.0)
		var max_x := size.x - radius - pad - (half_span if horizontal else 0.0)
		var min_y := GameConfig.HUD_TOP + radius + pad + (0.0 if horizontal else half_span)
		var max_y := size.y - radius - pad - (0.0 if horizontal else half_span)
		if min_x > max_x or min_y > max_y:
			continue
		var pos := Vector2(roller.randf_range(min_x, max_x), roller.randf_range(min_y, max_y))
		if flame_strip_is_fair(pos, horizontal) and flame_strip_clear_of_walls(pos, horizontal):
			return {"center": pos, "horizontal": horizontal}
	var fallback_h := true
	var fallback := Vector2(size.x * 0.5, (GameConfig.HUD_TOP + size.y) * 0.5)
	if not flame_strip_is_fair(fallback, true) or not flame_strip_clear_of_walls(fallback, true):
		fallback_h = false
		fallback = WallLayout.nudge_clear(fallback, GameConfig.flame_radius() * 0.4, false)
	return {"center": fallback, "horizontal": fallback_h}


func horde_spawn_position(edge: String, index: int, count: int) -> Vector2:
	var size := GameConfig.ARENA_SIZE
	var inset := GameConfig.SPAWN_EDGE_INSET
	var pad := GameConfig.SPAWN_EDGE_PADDING
	var t := 0.5 if count <= 1 else float(index) / float(count - 1)
	match edge:
		"top":
			return Vector2(lerpf(pad, size.x - pad, t), inset + GameConfig.HUD_TOP * 0.35)
		"right":
			return Vector2(size.x - inset, lerpf(GameConfig.HUD_TOP + 20.0, size.y - pad, t))
		"bottom":
			return Vector2(lerpf(pad, size.x - pad, t), size.y - inset)
		"left":
			return Vector2(inset, lerpf(GameConfig.HUD_TOP + 20.0, size.y - pad, t))
		_:
			return size * 0.5


func _tick_ultimate(delta: float) -> void:
	if is_ready():
		if not popup_visible:
			_show_popup()
		return
	var before := ultimate
	ultimate = minf(GameConfig.ULTIMATE_MAX, ultimate + GameConfig.ultimate_fill_per_sec() * delta)
	if not is_equal_approx(before, ultimate):
		ultimate_changed.emit(ultimate, GameConfig.ULTIMATE_MAX, is_ready())
	if is_ready():
		_on_became_ready()


func _on_became_ready() -> void:
	ultimate = GameConfig.ULTIMATE_MAX
	if not _ready_announced:
		_ready_announced = true
		_play_sfx("res://assets/sfx/ultimate_ready.wav")
	_show_popup()
	ultimate_changed.emit(ultimate, GameConfig.ULTIMATE_MAX, true)


func _poll_input() -> void:
	if not popup_visible:
		return
	var device := Session.director_device
	if PadInput.overlord_dpad_just_pressed(device, JOY_BUTTON_DPAD_LEFT):
		try_use(ABILITY_FREEZE)
	elif PadInput.overlord_dpad_just_pressed(device, JOY_BUTTON_DPAD_RIGHT):
		try_use(ABILITY_FLAME)
	elif PadInput.overlord_dpad_just_pressed(device, JOY_BUTTON_DPAD_UP):
		try_use(ABILITY_LIGHTNING)
	elif PadInput.overlord_dpad_just_pressed(device, JOY_BUTTON_DPAD_DOWN):
		try_use(ABILITY_HORDE)


func _cast_freeze() -> bool:
	var player := _player()
	if player == null or not player.has_method("apply_freeze"):
		return false
	if not player.apply_freeze():
		return false
	_play_sfx(GameConfig.POWER_FREEZE_SFX)
	return true


func _cast_flame() -> bool:
	if _arena == null:
		return false
	var packed: PackedScene = load("res://scenes/flame_patch.tscn")
	if packed == null:
		return false
	var strip: Dictionary = pick_flame_strip()
	var center: Vector2 = strip["center"]
	var horizontal: bool = strip["horizontal"]
	for pos in flame_strip_positions(center, horizontal):
		var patch: Node2D = packed.instantiate()
		_arena.add_child(patch)
		patch.global_position = pos
	_play_sfx(GameConfig.POWER_FIRE_SFX)
	return true


func _cast_lightning() -> bool:
	var struck := 0
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.has_method("is_living") and not enemy.is_living():
			continue
		if enemy.has_method("apply_lightning_haste"):
			enemy.apply_lightning_haste()
			struck += 1
	if struck <= 0:
		return false
	_play_sfx(GameConfig.POWER_LIGHTNING_SFX)
	return true


func _cast_horde() -> bool:
	if _arena == null or _arena.get("director") == null:
		return false
	var edges: PackedStringArray = ["top", "right", "bottom", "left"]
	_horde_edge = edges[randi() % edges.size()]
	last_horde_edge = _horde_edge
	horde_spawn_positions.clear()
	_horde_left = GameConfig.HORDE_COUNT
	_horde_index = 0
	_horde_timer = 0.0
	_spawn_next_horde_zombie()
	var director: Node = _arena.get("director")
	if director != null and director.has_method("play_horde_spawn_sounds"):
		director.play_horde_spawn_sounds()
	_play_sfx(GameConfig.POWER_HORDE_SFX)
	return true


func _tick_horde(delta: float) -> void:
	if _horde_left <= 0:
		return
	_horde_timer += delta
	var gap := GameConfig.HORDE_ARRIVAL_TIME / float(maxi(GameConfig.HORDE_COUNT - 1, 1))
	while _horde_left > 0 and _horde_timer >= gap:
		_horde_timer -= gap
		_spawn_next_horde_zombie()


func _spawn_next_horde_zombie() -> void:
	if _horde_left <= 0 or _arena == null:
		return
	var director: Node = _arena.get("director")
	if director == null or not director.has_method("spawn_free_zombie_at"):
		_clear_horde()
		return
	var pos := WallLayout.nudge_clear(horde_spawn_position(_horde_edge, _horde_index, GameConfig.HORDE_COUNT), GameConfig.GOBLIN_RADIUS, false)
	horde_spawn_positions.append(pos)
	director.spawn_free_zombie_at(pos)
	_horde_index += 1
	_horde_left -= 1


func _clear_horde() -> void:
	_horde_left = 0
	_horde_edge = ""
	_horde_timer = 0.0
	_horde_index = 0


func _show_popup() -> void:
	if popup_visible:
		return
	popup_visible = true
	popup_changed.emit(true)


func _hide_popup() -> void:
	if not popup_visible:
		return
	popup_visible = false
	popup_changed.emit(false)


func _refuse_reason(ability: String) -> String:
	if ability == ABILITY_FREEZE:
		return "Freeze unavailable"
	if ability == ABILITY_LIGHTNING:
		return "No enemies to strike"
	return "Ability unavailable"


func _living_enemy_count() -> int:
	var count := 0
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.has_method("is_living"):
			if enemy.is_living():
				count += 1
		elif is_instance_valid(enemy):
			count += 1
	return count


func _player() -> Node:
	if _arena != null and _arena.has_method("get_player"):
		return _arena.get_player()
	return get_tree().get_first_node_in_group("player")


func _ensure_sfx() -> void:
	if _sfx != null and is_instance_valid(_sfx):
		return
	_sfx = AudioStreamPlayer.new()
	_sfx.name = "AbilitySfx"
	add_child(_sfx)


func _play_sfx(path: String) -> void:
	_ensure_sfx()
	var stream: AudioStream = load(path)
	if stream == null:
		return
	_sfx.stream = stream
	_sfx.play()
	last_power_sfx_path = path


func _default_rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return rng
