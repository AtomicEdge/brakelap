class_name GlowFx
extends RefCounted

## Shared additive glow sprites. Cheap enough for a horde of zombies at 4K.

static var _texture: Texture2D = null
static var _light_texture: Texture2D = null
static var _material: CanvasItemMaterial = null


static func texture() -> Texture2D:
	if _texture != null:
		return _texture
	var size := 64
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var centre := Vector2(size * 0.5, size * 0.5)
	var radius := size * 0.5
	for y in range(size):
		for x in range(size):
			var dist := Vector2(x + 0.5, y + 0.5).distance_to(centre) / radius
			var alpha := clampf(1.0 - dist, 0.0, 1.0)
			alpha *= alpha
			image.set_pixel(x, y, Color(1, 1, 1, alpha))
	_texture = ImageTexture.create_from_image(image)
	return _texture


static func material() -> CanvasItemMaterial:
	if _material != null:
		return _material
	_material = CanvasItemMaterial.new()
	_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _material


static func light_texture() -> Texture2D:
	if _light_texture != null:
		return _light_texture
	var size := GameConfig.LIGHT_TEXTURE_SIZE
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var centre := Vector2(size * 0.5, size * 0.5)
	var radius := size * 0.5
	for y in range(size):
		for x in range(size):
			var dist := Vector2(x + 0.5, y + 0.5).distance_to(centre) / radius
			var alpha := clampf(1.0 - dist, 0.0, 1.0)
			alpha = alpha * alpha * (3.0 - 2.0 * alpha)
			image.set_pixel(x, y, Color(1, 1, 1, alpha))
	_light_texture = ImageTexture.create_from_image(image)
	return _light_texture


static func light_name_for(glow_name: String) -> String:
	if glow_name == "Glow":
		return "Light"
	if glow_name.ends_with("Glow"):
		return glow_name.substr(0, glow_name.length() - 4) + "Light"
	return glow_name + "Light"


static func attach(host: Node2D, glow_name: String = "Glow") -> Sprite2D:
	var existing := host.get_node_or_null(glow_name) as Sprite2D
	if existing != null:
		attach_light(host, light_name_for(glow_name))
		return existing
	var sprite := Sprite2D.new()
	sprite.name = glow_name
	sprite.texture = texture()
	sprite.material = material()
	sprite.centered = true
	sprite.z_index = -1
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	host.add_child(sprite)
	attach_light(host, light_name_for(glow_name))
	return sprite


static func attach_light(host: Node2D, light_name: String = "Light") -> PointLight2D:
	var existing := host.get_node_or_null(light_name) as PointLight2D
	if existing != null:
		return existing
	var light := PointLight2D.new()
	light.name = light_name
	light.texture = light_texture()
	light.blend_mode = Light2D.BLEND_MODE_MIX
	light.shadow_enabled = false
	host.add_child(light)
	return light


static func apply(sprite: Sprite2D, colour: Color, radius: float, energy: float) -> void:
	if sprite == null:
		return
	sprite.visible = energy > 0.01 and radius > 0.5
	# Allow energy above 1 so doubled glows stay brighter than the old cap.
	sprite.modulate = Color(colour.r, colour.g, colour.b, clampf(energy, 0.0, 2.0))
	var tex_size := 64.0
	var scale := (radius * 2.0) / tex_size
	sprite.scale = Vector2(scale, scale)
	var host := sprite.get_parent() as Node2D
	if host == null:
		return
	var light := attach_light(host, light_name_for(String(sprite.name)))
	apply_light(light, colour, radius, energy)
	light.position = sprite.position
	light.z_index = sprite.z_index


static func apply_light(light: PointLight2D, colour: Color, radius: float, energy: float) -> void:
	if light == null:
		return
	var lit := energy > 0.01 and radius > 0.5
	light.enabled = lit
	light.visible = lit
	light.color = Color(colour.r, colour.g, colour.b, 1.0)
	light.energy = maxf(energy, 0.0) * GameConfig.LIGHT_ENERGY_MULT
	var light_radius := radius * GameConfig.LIGHT_RANGE_MULT
	var tex_size := float(GameConfig.LIGHT_TEXTURE_SIZE)
	light.texture_scale = (light_radius * 2.0) / tex_size
