extends Node2D

## Persistent round marks. Visual only: no collision, slip, or slow.
## Lasting marks are baked into one texture at the current output resolution,
## so hundreds of splats stay a single draw and remain sharp at 720p, 1080p, and 4K.

const KIND_PLAYER_HIT := "player_hit"
const KIND_PLAYER_DEATH := "player_death"
const KIND_ZOMBIE := "zombie"
const KIND_ROBOT := "robot"

var _textures: Dictionary = {}
var _bake: SubViewport = null
var _bake_root: Node2D = null
var _bake_camera: Camera2D = null
var _display: Sprite2D = null
var _dirty := true
var _spreads: Array[Dictionary] = []


func _ready() -> void:
	z_index = GameConfig.SPLAT_LAYER_Z
	z_as_relative = true
	y_sort_enabled = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Apply once on the layer so overlapping marks and droplets share one opacity.
	modulate = Color(1.0, 1.0, 1.0, GameConfig.SPLAT_OPACITY)
	add_to_group("splat_layer")
	_load_textures()
	_setup_bake()
	if not ResolutionSettings.resolution_changed.is_connected(_on_resolution_changed):
		ResolutionSettings.resolution_changed.connect(_on_resolution_changed)


func _process(delta: float) -> void:
	if not _spreads.is_empty():
		_advance_spreads(delta)
		_dirty = true
	if _dirty:
		_refresh_bake()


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
	if texture != null and _bake_root != null:
		var stamp := Sprite2D.new()
		stamp.centered = true
		stamp.texture = texture
		stamp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		stamp.rotation = rotation
		var tex_size := float(texture.get_width())
		var fill := 1.0 if kind == KIND_PLAYER_DEATH else GameConfig.SPLAT_VISIBLE_FILL
		var full_scale := Vector2.ONE * (world_size * fill / maxf(tex_size, 1.0))
		stamp.scale = full_scale
		stamp.position = world_pos
		_bake_root.add_child(stamp)
		if kind == KIND_PLAYER_DEATH:
			stamp.scale = full_scale * GameConfig.SPLAT_DEATH_SPREAD_START
			_spreads.append({
				"stamp": stamp,
				"full": full_scale,
				"elapsed": 0.0,
			})
			mark.set_meta("splat_spread", GameConfig.SPLAT_DEATH_SPREAD_START)
	_dirty = true
	_spawn_splash(kind, world_pos)
	return mark


func splat_count() -> int:
	return get_tree().get_nodes_in_group("ground_splats").size()


func splats_of_kind(kind: String) -> Array:
	var found: Array = []
	for node in get_tree().get_nodes_in_group("ground_splats"):
		if String(node.get_meta("splat_kind", "")) == kind:
			found.append(node)
	return found


func clear_splats() -> void:
	_spreads.clear()
	if _bake_root != null:
		for child in _bake_root.get_children():
			child.queue_free()
	for child in get_children():
		if child == _bake or child == _display:
			continue
		child.queue_free()
	_dirty = true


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
		if u < 1.0:
			remain.append(item)
	_spreads = remain


func _setup_bake() -> void:
	_bake = SubViewport.new()
	_bake.name = "SplatBake"
	_bake.disable_3d = true
	_bake.transparent_bg = true
	_bake.handle_input_locally = false
	_bake.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_bake)

	_bake_camera = Camera2D.new()
	_bake_camera.name = "BakeCamera"
	_bake_camera.enabled = true
	_bake.add_child(_bake_camera)

	_bake_root = Node2D.new()
	_bake_root.name = "BakeRoot"
	_bake.add_child(_bake_root)

	_display = Sprite2D.new()
	_display.name = "SplatSurface"
	_display.centered = false
	_display.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_display)
	_sync_bake_size()


func _on_resolution_changed(_size: Vector2i) -> void:
	_dirty = true


func _sync_bake_size() -> void:
	if _bake == null or _display == null or _bake_camera == null:
		return
	var size := ResolutionSettings.current_size
	if size.x < 2 or size.y < 2:
		size = ResolutionSettings.DESIGN_SIZE
	_bake.size = size
	var zoom := float(size.x) / float(ResolutionSettings.DESIGN_SIZE.x)
	_bake_camera.zoom = Vector2(zoom, zoom)
	_bake_camera.position = Vector2(ResolutionSettings.DESIGN_SIZE) * 0.5
	_bake_camera.enabled = true
	_bake_camera.make_current()
	_display.texture = _bake.get_texture()
	_display.scale = Vector2(
		float(ResolutionSettings.DESIGN_SIZE.x) / float(size.x),
		float(ResolutionSettings.DESIGN_SIZE.y) / float(size.y)
	)


func _refresh_bake() -> void:
	_sync_bake_size()
	if _bake != null:
		_bake.render_target_update_mode = SubViewport.UPDATE_ONCE
	_dirty = false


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
		# Internal key stays "oil"; the files are now demon blood.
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
