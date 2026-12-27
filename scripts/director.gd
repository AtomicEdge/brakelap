extends Node

## Overlord role: left stick points at one of 8 edge spawns. A drops a Zombie, B drops a Robot.

signal mana_changed(mana: float, mana_max: float)
signal selection_changed(index: int)
signal spawn_failed(reason: String)
signal enemy_spawned(enemy: Node)

const SPAWN_DIRS: PackedStringArray = [
	"top", "top_right", "right", "bottom_right", "bottom", "bottom_left", "left", "top_left"
]

var mana: float = GameConfig.MANA_START
var selected_index: int = 0
var fail_feedback_left: float = 0.0
var last_fail_reason: String = ""
var pointed_dir: String = "top"
var _arena: Node = null


func setup(arena: Node) -> void:
	_arena = arena
	mana = GameConfig.MANA_START
	selected_index = 0
	pointed_dir = "top"
	mana_changed.emit(mana, GameConfig.MANA_MAX)
	selection_changed.emit(selected_index)


func _process(delta: float) -> void:
	if fail_feedback_left > 0.0:
		fail_feedback_left = maxf(fail_feedback_left - delta, 0.0)
	var before := mana
	mana = minf(GameConfig.MANA_MAX, mana + GameConfig.MANA_RECHARGE_PER_SEC * delta)
	if not is_equal_approx(before, mana):
		mana_changed.emit(mana, GameConfig.MANA_MAX)

	var device := Session.director_device
	_update_pointed_dir(device)

	if PadInput.director_just_pressed(device, JOY_BUTTON_A):
		selected_index = 0
		try_spawn(pointed_dir)
	elif PadInput.director_just_pressed(device, JOY_BUTTON_B):
		selected_index = 1
		try_spawn(pointed_dir)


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


func try_spawn(edge: String) -> bool:
	return try_spawn_type(edge, selected_index)


func try_spawn_type(edge: String, type_index: int) -> bool:
	var cost := EnemyCatalog.mana_cost(type_index)
	if mana + 0.001 < cost:
		last_fail_reason = "Not enough mana"
		fail_feedback_left = GameConfig.MANA_FAIL_FEEDBACK_TIME
		spawn_failed.emit(last_fail_reason)
		return false

	var info := EnemyCatalog.get_type(type_index)
	var scene_path := String(info.get("scene_path", ""))
	if scene_path.is_empty() or _arena == null:
		return false

	var packed: PackedScene = load(scene_path)
	if packed == null:
		return false

	mana -= cost
	mana_changed.emit(mana, GameConfig.MANA_MAX)
	selected_index = type_index
	selection_changed.emit(selected_index)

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
	var corner_x := GameConfig.SPAWN_CORNER_INSET_X
	var top_y := inset + GameConfig.HUD_TOP * 0.35
	var bot_y := size.y - inset
	var mid_y := (GameConfig.HUD_TOP + size.y) * 0.5
	var jitter := 10.0
	match edge:
		"top":
			return Vector2(size.x * 0.5 + randf_range(-jitter, jitter), top_y)
		"top_right":
			return Vector2(size.x - inset - corner_x + randf_range(-jitter, jitter), top_y)
		"right":
			return Vector2(size.x - inset, mid_y + randf_range(-jitter, jitter))
		"bottom_right":
			return Vector2(size.x - inset - corner_x + randf_range(-jitter, jitter), bot_y)
		"bottom":
			return Vector2(size.x * 0.5 + randf_range(-jitter, jitter), bot_y)
		"bottom_left":
			return Vector2(inset + corner_x + randf_range(-jitter, jitter), bot_y)
		"left":
			return Vector2(inset, mid_y + randf_range(-jitter, jitter))
		"top_left":
			return Vector2(inset + corner_x + randf_range(-jitter, jitter), top_y)
		_:
			return size * 0.5


func eight_way_from_stick(stick: Vector2) -> String:
	if stick.length() < 0.01:
		return ""
	var angle := stick.angle()
	var sector := int(round(angle / (PI / 4.0)))
	match posmod(sector, 8):
		0:
			return "right"
		1:
			return "bottom_right"
		2:
			return "bottom"
		3:
			return "bottom_left"
		4:
			return "left"
		5:
			return "top_left"
		6:
			return "top"
		_:
			return "top_right"


func _update_pointed_dir(device: int) -> void:
	var stick := PadInput.director_left_stick(device)
	var next := eight_way_from_stick(stick)
	if next != "":
		pointed_dir = next
