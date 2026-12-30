extends Node2D

## Ground marks that fade away. Visual only: no collision, slip, or slow.
## Each splat stays at the shared layer opacity, then fades and returns to a pool.

const KIND_PLAYER_HIT := "player_hit"
const KIND_PLAYER_DEATH := "player_death"
const KIND_ZOMBIE := "zombie"
const KIND_ROBOT := "robot"

var _textures: Dictionary = {}
var _live: Array[Dictionary] = []
var _pool: Array[Sprite2D] = []
var _spreads: Array[Dictionary] = []


func _ready() -> void:
	z_index = GameConfig.SPLAT_LAYER_Z
	z_as_relative = true
	y_sort_enabled = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	modulate = Color(1.0, 1.0, 1.0, GameConfig.SPLAT_OPACITY)
	add_to_group("splat_layer")
	_load_textures()
	set_process(false)


func _process(delta: float) -> void:
	_advance_spreads(delta)
	_advance_fades(delta)
	if _live.is_empty() and _spreads.is_empty():
		set_process(false)


func add_splat(kind: String, world_pos: Vector2) -> Node2D:
	var mark := Node2D.new()
	mark.add_to_group("ground_splats")
	var texture := _pick_texture(kind)
	var rotation := randf() * TAU
	var base := _base_size(kind)
	var jitter := 1.0 + randf_range(-GameConfig.SPLAT_SIZE_JITTER, GameConfig.SPLAT_SIZE_JITTER)
	var world_size := base * jitter
	if kind == KIND_PLAYER_DEATH:
		world_size = maxf(world_size, 196.0 * 2.7)
	mark.set_meta("splat_kind", kind)
	mark.set_meta("splat_radius", world_size * 0.5)
	add_child(mark)
	mark.global_position = world_pos
	var stamp := _take_stamp()
	stamp.texture = texture
	stamp.rotation = rotation
	stamp.position = world_pos
	stamp.modulate = Color.WHITE
	stamp.visible = texture != null
	var full_scale := Vector2.ONE
	if texture != null:
		var tex_size := float(texture.get_width())
		var fill := 1.0 if kind == KIND_PLAYER_DEATH else GameConfig.SPLAT_VISIBLE_FILL
		full_scale = Vector2.ONE * (world_size * fill / maxf(tex_size, 1.0))
	stamp.scale = full_scale
	if kind == KIND_PLAYER_DEATH:
		stamp.scale = full_scale * GameConfig.SPLAT_DEATH_SPREAD_START
		_spreads.append({
			"stamp": stamp,
			"mark": mark,
			"full": full_scale,
			"elapsed": 0.0,
		})
		mark.set_meta("splat_spread", GameConfig.SPLAT_DEATH_SPREAD_START)
	_live.append({
		"mark": mark,
		"stamp": stamp,
		"age": 0.0,
	})
	set_process(true)
	_spawn_splash(kind, world_pos)
	return mark


func splat_count() -> int:
	return _live.size()


func splats_of_kind(kind: String) -> Array:
	var found: Array = []
	for item in _live:
		var mark: Node2D = item["mark"]
		if mark != null and is_instance_valid(mark) and String(mark.get_meta("splat_kind", "")) == kind:
			found.append(mark)
	return found


func clear_splats() -> void:
	_spreads.clear()
	for item in _live:
		_retire(item)
	_live.clear()
	for child in get_children():
		if child is Sprite2D and _pool.has(child):
			continue
		if child is Sprite2D:
			continue
		child.queue_free()
	set_process(false)


func death_spread_finished() -> bool:
	return _spreads.is_empty()


func _advance_spreads(delta: float) -> void:
	var remain: Array[Dictionary] = []
	for item in _spreads:
		var stamp: Sprite2D = item["stamp"]
		if stamp == null or not is_instance_valid(stamp):
			continue
		var elapsed := float(item["elapsed"]) + delta
		item["elapsed"] = elapsed
		var u := clampf(elapsed / GameConfig.SPLAT_DEATH_SPREAD_TIME, 0.0, 1.0)
		var eased := 1.0 - pow(1.0 - u, 3.0)
		var amount := lerpf(GameConfig.SPLAT_DEATH_SPREAD_START, 1.0, eased)
		stamp.scale = item["full"] * amount
		var mark: Node2D = item["mark"]
		if mark != null and is_instance_valid(mark):
			mark.set_meta("splat_spread", amount)
		if u < 1.0:
			remain.append(item)
	_spreads = remain


func _advance_fades(delta: float) -> void:
	var remain: Array[Dictionary] = []
	for item in _live:
		var mark: Node2D = item["mark"]
		var stamp: Sprite2D = item["stamp"]
		if mark == null or not is_instance_valid(mark):
			continue
		var age := float(item["age"]) + delta
		item["age"] = age
		if age <= GameConfig.SPLAT_LIFETIME:
			remain.append(item)
			continue
		var fade_u := (age - GameConfig.SPLAT_LIFETIME) / maxf(GameConfig.SPLAT_FADE_TIME, 0.001)
		if fade_u >= 1.0:
			_retire(item)
			continue
		if stamp != null and is_instance_valid(stamp):
			stamp.modulate.a = 1.0 - fade_u
		remain.append(item)
	_live = remain


func _take_stamp() -> Sprite2D:
	var stamp: Sprite2D = null
	if not _pool.is_empty():
		stamp = _pool.pop_back()
	else:
		stamp = Sprite2D.new()
		stamp.centered = true
		stamp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(stamp)
	stamp.visible = true
	return stamp


func _retire(item: Dictionary) -> void:
	var mark: Node2D = item.get("mark")
	var stamp: Sprite2D = item.get("stamp")
	if mark != null and is_instance_valid(mark):
		mark.queue_free()
	if stamp != null and is_instance_valid(stamp):
		stamp.visible = false
		stamp.texture = null
		_pool.append(stamp)


func _base_size(kind: String) -> float:
	match kind:
		KIND_PLAYER_DEATH:
			return GameConfig.SPLAT_DEATH_SIZE
		KIND_ROBOT:
			return GameConfig.SPLAT_OIL_SIZE
		KIND_ZOMBIE:
			return GameConfig.SPLAT_KILL_SIZE
		_:
			return GameConfig.SPLAT_HIT_SIZE


func _pick_texture(kind: String) -> Texture2D:
	var key := "red"
	var death := false
	if kind == KIND_ZOMBIE:
		key = "green"
	elif kind == KIND_ROBOT:
		key = "oil"
	elif kind == KIND_PLAYER_DEATH:
		death = true
	var bucket: Array = _textures.get("death" if death else key, [])
	if bucket.is_empty():
		return null
	return bucket[randi() % bucket.size()]


func _load_textures() -> void:
	_textures["red"] = _load_variants("res://assets/splats/splat_red_%d.png", 4)
	_textures["green"] = _load_variants("res://assets/splats/splat_green_%d.png", 4)
	_textures["oil"] = _load_variants("res://assets/splats/splat_oil_%d.png", 4)
	_textures["death"] = _load_variants("res://assets/splats/splat_red_death_%d.png", 3)


func _load_variants(pattern: String, count: int) -> Array:
	var loaded: Array = []
	for i in range(count):
		var path := pattern % i
		if ResourceLoader.exists(path):
			loaded.append(load(path))
	return loaded


func _spawn_splash(kind: String, world_pos: Vector2) -> void:
	var splash := Node2D.new()
	splash.set_script(load("res://scripts/splat_splash.gd"))
	splash.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(splash)
	splash.global_position = world_pos
	var fluid := "red"
	if kind == KIND_ZOMBIE:
		fluid = "green"
	elif kind == KIND_ROBOT:
		fluid = "oil"
	splash.setup(fluid, kind == KIND_PLAYER_DEATH)
