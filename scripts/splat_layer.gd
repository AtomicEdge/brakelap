extends Node2D

## Persistent round marks. Visual only: no collision, slip, or slow.

const KIND_PLAYER_HIT := "player_hit"
const KIND_PLAYER_DEATH := "player_death"
const KIND_ZOMBIE := "zombie"
const KIND_ROBOT := "robot"

var _textures: Dictionary = {}


func _ready() -> void:
	z_index = GameConfig.SPLAT_LAYER_Z
	z_as_relative = true
	y_sort_enabled = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_to_group("splat_layer")
	_load_textures()


func add_splat(kind: String, world_pos: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.add_to_group("ground_splats")
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.texture = _pick_texture(kind)
	sprite.rotation = randf() * TAU
	var base := _base_size(kind)
	var jitter := 1.0 + randf_range(-GameConfig.SPLAT_SIZE_JITTER, GameConfig.SPLAT_SIZE_JITTER)
	var world_size := base * jitter
	var tex_size := float(sprite.texture.get_width()) if sprite.texture != null else 256.0
	sprite.scale = Vector2.ONE * (world_size / tex_size)
	sprite.set_meta("splat_kind", kind)
	sprite.set_meta("splat_radius", world_size * 0.5)
	add_child(sprite)
	sprite.global_position = world_pos
	_spawn_splash(kind, world_pos)
	return sprite


func splat_count() -> int:
	return get_tree().get_nodes_in_group("ground_splats").size()


func splats_of_kind(kind: String) -> Array:
	var found: Array = []
	for node in get_tree().get_nodes_in_group("ground_splats"):
		if String(node.get_meta("splat_kind", "")) == kind:
			found.append(node)
	return found


func clear_splats() -> void:
	for child in get_children():
		child.queue_free()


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
