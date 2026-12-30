extends Control

## Title and victory dungeon plates, torch flames, lights, and occasional sparks.
## Plate art is 1920x1080 and scaled into the 1280x720 design space.

@export var plate_kind := "victory"

var wall_path: String = ""
var flame_frame_count := 0
var tablet_text_rect := Rect2()

var _lights: Array[PointLight2D] = []
var _sparks: Array[CPUParticles2D] = []
var _spark_wait: Array[float] = []
var _base_energy: Array[float] = []
var _base_scale: Array[float] = []
var _time := 0.0
var _plate_scale := 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fit_design_screen()
	_plate_scale = size.x / GameConfig.DUNGEON_PLATE_SIZE.x
	tablet_text_rect = _design_rect(_plate_tablet())
	_build_plate()
	_build_torch("TorchLeft", _design_point(GameConfig.DUNGEON_TORCH_LEFT_PLATE), 0)
	_build_torch("TorchRight", _design_point(GameConfig.DUNGEON_TORCH_RIGHT_PLATE), 1)


func _fit_design_screen() -> void:
	# The design camera shows 1280x720. A full-rect control would size itself to the
	# output viewport and the plate would be cropped and zoomed.
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = GameConfig.ARENA_SIZE


func _process(delta: float) -> void:
	_time += delta
	for i in range(_lights.size()):
		var wobble := 0.07 * sin(_time * 8.4 + float(i) * 1.7) + 0.035 * sin(_time * 15.2 + float(i))
		var light := _lights[i]
		light.energy = _base_energy[i] * (1.0 + wobble)
		light.texture_scale = _base_scale[i] * (1.0 + wobble * 0.45)
	for i in range(_sparks.size()):
		_spark_wait[i] -= delta
		if _spark_wait[i] <= 0.0:
			_emit_sparks(i)
			_spark_wait[i] = randf_range(0.4, 1.5)


func wall_texture_path() -> String:
	return wall_path


func torch_light_count() -> int:
	return _lights.size()


func spark_count() -> int:
	return _sparks.size()


func text_rect() -> Rect2:
	return rendered_tablet_rect()


func plate_scale() -> float:
	return size.x / GameConfig.DUNGEON_PLATE_SIZE.x


func rendered_tablet_rect() -> Rect2:
	# Use the backdrop's actual drawn size so a mis-sized plate fails the layout test.
	var scale := plate_scale()
	var plate := _plate_tablet()
	return Rect2(position + plate.position * scale, plate.size * scale)


func rendered_torch_cup(left: bool) -> Vector2:
	var plate := GameConfig.DUNGEON_TORCH_LEFT_PLATE if left else GameConfig.DUNGEON_TORCH_RIGHT_PLATE
	return position + plate * plate_scale()


func _plate_path() -> String:
	return GameConfig.DUNGEON_TITLE_BG if plate_kind == "title" else GameConfig.DUNGEON_VICTORY_BG


func _plate_tablet() -> Rect2:
	return GameConfig.DUNGEON_TITLE_TABLET_PLATE if plate_kind == "title" else GameConfig.DUNGEON_VICTORY_TABLET_PLATE


func _design_point(plate: Vector2) -> Vector2:
	return plate * _plate_scale


func _design_rect(plate: Rect2) -> Rect2:
	return Rect2(plate.position * _plate_scale, plate.size * _plate_scale)


func _build_plate() -> void:
	var fill := ColorRect.new()
	fill.name = "WallFill"
	fill.position = Vector2.ZERO
	fill.size = size
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.color = Color(0.05, 0.04, 0.035, 1.0)
	add_child(fill)

	var art := TextureRect.new()
	art.name = "WallArt"
	art.position = Vector2.ZERO
	art.size = size
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.visible = false
	add_child(art)

	var path := _plate_path()
	if ResourceLoader.exists(path):
		art.texture = load(path)
		art.visible = art.texture != null
		wall_path = path if art.visible else ""
		fill.visible = not art.visible


func _build_torch(torch_name: String, cup: Vector2, index: int) -> void:
	var torch := Node2D.new()
	torch.name = torch_name
	torch.position = cup
	add_child(torch)

	var frames := _load_flame_frames()
	flame_frame_count = frames.size()
	if not frames.is_empty():
		var anim := AnimatedSprite2D.new()
		anim.name = "Flame"
		anim.centered = false
		anim.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var sprite_frames := SpriteFrames.new()
		sprite_frames.add_animation("burn")
		sprite_frames.set_animation_speed("burn", GameConfig.DUNGEON_FLAME_FPS)
		sprite_frames.set_animation_loop("burn", true)
		for texture in frames:
			sprite_frames.add_frame("burn", texture)
		anim.sprite_frames = sprite_frames
		anim.scale = Vector2(_plate_scale, _plate_scale)
		anim.position = -GameConfig.DUNGEON_FLAME_BASE * _plate_scale
		anim.play("burn")
		anim.frame = randi() % frames.size()
		torch.add_child(anim)

	var light := PointLight2D.new()
	light.name = "Light"
	light.texture = GlowFx.light_texture()
	light.color = Color(1.0, 0.62, 0.28, 1.0)
	light.blend_mode = Light2D.BLEND_MODE_ADD
	light.shadow_enabled = false
	light.position = Vector2(0.0, -18.0)
	var tex_size := float(GameConfig.LIGHT_TEXTURE_SIZE)
	light.texture_scale = (GameConfig.DUNGEON_LIGHT_RADIUS * 2.0) / tex_size
	light.energy = GameConfig.DUNGEON_LIGHT_ENERGY
	torch.add_child(light)
	_lights.append(light)
	_base_energy.append(light.energy)
	_base_scale.append(light.texture_scale)

	var sparks := _make_sparks()
	sparks.name = "Sparks"
	sparks.position = Vector2(0.0, -78.0)
	torch.add_child(sparks)
	_sparks.append(sparks)
	_spark_wait.append(randf_range(0.15, 1.1) + float(index) * 0.37)


func _make_sparks() -> CPUParticles2D:
	var sparks := CPUParticles2D.new()
	sparks.amount = 4
	sparks.lifetime = 0.9
	sparks.one_shot = true
	sparks.explosiveness = 0.92
	sparks.emitting = false
	sparks.local_coords = false
	sparks.texture = _ember_texture()
	sparks.direction = Vector2(0.0, -1.0)
	sparks.spread = 22.0
	sparks.initial_velocity_min = 16.0
	sparks.initial_velocity_max = 34.0
	sparks.gravity = Vector2(0.0, 18.0)
	sparks.damping_min = 6.0
	sparks.damping_max = 14.0
	sparks.scale_amount_min = 0.45
	sparks.scale_amount_max = 0.85
	sparks.color = Color(1.0, 0.78, 0.32, 1.0)
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	ramp.colors = PackedColorArray([
		Color(1.0, 0.92, 0.55, 1.0),
		Color(1.0, 0.62, 0.18, 0.85),
		Color(0.7, 0.22, 0.04, 0.0),
	])
	sparks.color_ramp = ramp
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sparks.material = material
	return sparks


func _emit_sparks(index: int) -> void:
	var sparks := _sparks[index]
	var burst := 1
	if randf() < 0.28:
		burst = randi_range(2, 4)
	sparks.amount = burst
	sparks.lifetime = randf_range(0.6, 1.2)
	var far := randf() < 0.12
	sparks.initial_velocity_min = 28.0 if far else 14.0
	sparks.initial_velocity_max = 52.0 if far else 32.0
	sparks.spread = 34.0 if far else 18.0
	sparks.restart()
	sparks.emitting = true


func _ember_texture() -> Texture2D:
	var size := 8
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var centre := Vector2(size * 0.5, size * 0.5)
	for y in range(size):
		for x in range(size):
			var dist := Vector2(x + 0.5, y + 0.5).distance_to(centre) / (size * 0.5)
			var alpha := clampf(1.0 - dist, 0.0, 1.0)
			image.set_pixel(x, y, Color(1, 1, 1, alpha * alpha))
	return ImageTexture.create_from_image(image)


func _load_flame_frames() -> Array[Texture2D]:
	var frames: Array[Texture2D] = []
	for i in range(8):
		var path := "%s%s%d.png" % [GameConfig.DUNGEON_DIR, GameConfig.DUNGEON_FLAME_PREFIX, i]
		if ResourceLoader.exists(path):
			var texture := load(path) as Texture2D
			if texture != null:
				frames.append(texture)
	return frames
