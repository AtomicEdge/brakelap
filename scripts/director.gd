extends Node

## Director role: spend mana to spawn enemies from the matching screen edge.

signal mana_changed(mana: float, mana_max: float)
signal selection_changed(index: int)
signal spawn_failed(reason: String)
signal enemy_spawned(enemy: Node)

var mana: float = GameConfig.MANA_START
var selected_index: int = 0
var fail_feedback_left: float = 0.0
var last_fail_reason: String = ""
var surge_active := false
var spawn_cooldown_left: float = 0.0

var _arena: Node = null


func setup(arena: Node) -> void:
	_arena = arena
	mana = GameConfig.MANA_START
	selected_index = 0
	mana_changed.emit(mana, GameConfig.MANA_MAX)
	selection_changed.emit(selected_index)


func _process(delta: float) -> void:
	if fail_feedback_left > 0.0:
		fail_feedback_left = maxf(fail_feedback_left - delta, 0.0)
	if spawn_cooldown_left > 0.0:
		spawn_cooldown_left = maxf(spawn_cooldown_left - delta, 0.0)

	if not surge_active:
		var before := mana
		mana = minf(GameConfig.MANA_MAX, mana + GameConfig.MANA_RECHARGE_PER_SEC * delta)
		if not is_equal_approx(before, mana):
			mana_changed.emit(mana, GameConfig.MANA_MAX)

	var device := Session.director_device
	if PadInput.director_just_pressed(device, JOY_BUTTON_LEFT_SHOULDER):
		cycle_selection(-1)
	if PadInput.director_just_pressed(device, JOY_BUTTON_RIGHT_SHOULDER):
		cycle_selection(1)

	if PadInput.director_just_pressed(device, JOY_BUTTON_Y):
		try_spawn("top")
	elif PadInput.director_just_pressed(device, JOY_BUTTON_B):
		try_spawn("right")
	elif PadInput.director_just_pressed(device, JOY_BUTTON_A):
		try_spawn("bottom")
	elif PadInput.director_just_pressed(device, JOY_BUTTON_X):
		try_spawn("left")


func cycle_selection(step: int) -> void:
	var count := EnemyCatalog.type_count()
	if count <= 0:
		return
	selected_index = posmod(selected_index + step, count)
	selection_changed.emit(selected_index)


func selected_cost() -> float:
	return EnemyCatalog.mana_cost(selected_index)


func selected_name() -> String:
	return EnemyCatalog.display_name(selected_index)


func begin_surge() -> void:
	# Surge only changes mana spawn rules. It does not spend, fill, or read
	# any other Overlord resource.
	surge_active = true
	spawn_cooldown_left = 0.0


func end_surge() -> void:
	surge_active = false
	spawn_cooldown_left = 0.0


func try_spawn(edge: String) -> bool:
	if surge_active and spawn_cooldown_left > 0.0:
		return false
	var cost := selected_cost()
	if not surge_active and mana + 0.001 < cost:
		last_fail_reason = "Not enough mana"
		fail_feedback_left = GameConfig.MANA_FAIL_FEEDBACK_TIME
		spawn_failed.emit(last_fail_reason)
		return false

	var info := EnemyCatalog.get_type(selected_index)
	var scene_path := String(info.get("scene_path", ""))
	if scene_path.is_empty() or _arena == null:
		return false

	var packed: PackedScene = load(scene_path)
	if packed == null:
		return false

	if surge_active:
		spawn_cooldown_left = GameConfig.SURGE_SPAWN_COOLDOWN
	else:
		mana -= cost
		mana_changed.emit(mana, GameConfig.MANA_MAX)

	var enemy: Node = packed.instantiate()
	_arena.add_child(enemy)
	if enemy is Node2D:
		(enemy as Node2D).global_position = spawn_position_for_edge(edge)
	if enemy.has_method("setup_from_arena") and _arena.has_method("get_player"):
		enemy.setup_from_arena(_arena.get_player())
	_spawn_fx(enemy)
	enemy_spawned.emit(enemy)
	return true


func _spawn_fx(enemy: Node) -> void:
	if _arena == null or not (enemy is Node2D):
		return
	var packed: PackedScene = load("res://scenes/spawn_fx.tscn")
	var fx: Node2D = packed.instantiate()
	_arena.add_child(fx)
	fx.global_position = (enemy as Node2D).global_position


func spawn_free_zombie_at(pos: Vector2) -> Node:
	## Horde wave helper. Costs no mana and does not change the selected type.
	if _arena == null:
		return null
	var packed: PackedScene = load("res://scenes/goblin.tscn")
	if packed == null:
		return null
	var enemy: Node = packed.instantiate()
	_arena.add_child(enemy)
	if enemy is Node2D:
		(enemy as Node2D).global_position = pos
	if enemy.has_method("setup_from_arena") and _arena.has_method("get_player"):
		enemy.setup_from_arena(_arena.get_player())
	_spawn_fx(enemy)
	enemy_spawned.emit(enemy)
	return enemy


func spawn_position_for_edge(edge: String) -> Vector2:
	var size := GameConfig.ARENA_SIZE
	var inset := GameConfig.SPAWN_EDGE_INSET
	var pad := GameConfig.SPAWN_EDGE_PADDING
	match edge:
		"top":
			return Vector2(randf_range(pad, size.x - pad), inset + GameConfig.HUD_TOP * 0.35)
		"right":
			return Vector2(size.x - inset, randf_range(GameConfig.HUD_TOP + 20.0, size.y - pad))
		"bottom":
			return Vector2(randf_range(pad, size.x - pad), size.y - inset)
		"left":
			return Vector2(inset, randf_range(GameConfig.HUD_TOP + 20.0, size.y - pad))
		_:
			return size * 0.5
