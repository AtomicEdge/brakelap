extends Node

## Output resolution for Maze of Mayhem.
## Gameplay stays in the 1280x720 design space. This only changes how sharp
## and how large the picture is drawn.

signal resolution_changed(size: Vector2i)

const DESIGN_SIZE := Vector2i(1280, 720)
const DEFAULT_SIZE := Vector2i(1280, 720)
const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1920, 1080),
	Vector2i(3840, 2160),
]
const SETTINGS_PATH := "user://settings.cfg"
const SETTINGS_SECTION := "display"

var current_size: Vector2i = DEFAULT_SIZE
var settings_path: String = SETTINGS_PATH

var _render_viewport: SubViewport = null
var _camera: Camera2D = null
var _screen_rect: TextureRect = null
var _backdrop: ColorRect = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_saved()
	get_tree().root.size_changed.connect(_fit_display)
	call_deferred("_fit_display")


func load_saved() -> void:
	current_size = DEFAULT_SIZE
	var cfg := ConfigFile.new()
	if cfg.load(settings_path) != OK:
		return
	var width := int(cfg.get_value(SETTINGS_SECTION, "width", DEFAULT_SIZE.x))
	var height := int(cfg.get_value(SETTINGS_SECTION, "height", DEFAULT_SIZE.y))
	var saved := Vector2i(width, height)
	if is_supported(saved):
		current_size = saved


func save_current() -> void:
	var cfg := ConfigFile.new()
	cfg.load(settings_path)
	cfg.set_value(SETTINGS_SECTION, "width", current_size.x)
	cfg.set_value(SETTINGS_SECTION, "height", current_size.y)
	cfg.save(settings_path)


func is_supported(size: Vector2i) -> bool:
	return size in RESOLUTIONS


func label_for(size: Vector2i = current_size) -> String:
	return "%d × %d" % [size.x, size.y]


func scale_factor() -> float:
	return float(current_size.x) / float(DESIGN_SIZE.x)


func cycle(step: int) -> void:
	var index := RESOLUTIONS.find(current_size)
	if index < 0:
		index = 0
	index = posmod(index + step, RESOLUTIONS.size())
	set_resolution(RESOLUTIONS[index])


func set_resolution(size: Vector2i, persist: bool = true) -> void:
	if not is_supported(size):
		size = DEFAULT_SIZE
	current_size = size
	if persist:
		save_current()
	_apply_render_target()
	_apply_window()
	_fit_display()
	resolution_changed.emit(current_size)


func bind_display(render_viewport: SubViewport, camera: Camera2D, screen_rect: TextureRect, backdrop: ColorRect) -> void:
	_render_viewport = render_viewport
	_camera = camera
	_screen_rect = screen_rect
	_backdrop = backdrop
	_apply_render_target()
	_apply_window()
	_fit_display()


func render_viewport() -> SubViewport:
	return _render_viewport


func capture_image() -> Image:
	if _render_viewport == null:
		return get_tree().root.get_viewport().get_texture().get_image()
	return _render_viewport.get_texture().get_image()


func window_plan(chosen: Vector2i, usable: Rect2i, decoration: Vector2i) -> Dictionary:
	## Decide how to present a chosen resolution on a given monitor work area.
	## Windowed only when the decorated window fits. Otherwise borderless
	## fullscreen, with the picture fitted inside the screen.
	var needed := chosen + decoration
	var fits := needed.x <= usable.size.x and needed.y <= usable.size.y
	return {
		"mode": "windowed" if fits else "fullscreen",
		"window_size": chosen if fits else usable.size,
		"fits": fits,
	}


func _apply_render_target() -> void:
	if _render_viewport == null or _camera == null:
		return
	_render_viewport.size = current_size
	var zoom := scale_factor()
	_camera.zoom = Vector2(zoom, zoom)
	_camera.position = Vector2(DESIGN_SIZE) * 0.5
	_camera.enabled = true
	_camera.make_current()
	if _screen_rect != null:
		_screen_rect.texture = _render_viewport.get_texture()


func _apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var screen := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(screen)
	var decoration := _decoration_size()
	var plan := window_plan(current_size, usable, decoration)
	if String(plan["mode"]) == "windowed":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
		DisplayServer.window_set_size(current_size)
		var origin := usable.position + (usable.size - current_size - decoration) / 2
		DisplayServer.window_set_position(origin)
	else:
		# Borderless fullscreen keeps the title bar on-screen and avoids a
		# window larger than the monitor. The 16:9 picture is fitted, never cropped.
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _decoration_size() -> Vector2i:
	var inner := DisplayServer.window_get_size()
	var outer := inner
	if DisplayServer.has_method("window_get_size_with_decorations"):
		outer = DisplayServer.window_get_size_with_decorations()
	var decor := outer - inner
	if decor.x < 0 or decor.y < 0:
		return Vector2i(16, 40)
	if decor == Vector2i.ZERO:
		# Some platforms report no decoration until the window is shown.
		return Vector2i(16, 40)
	return decor


func _fit_display() -> void:
	if _screen_rect == null:
		return
	var window_size := Vector2(DisplayServer.window_get_size())
	if window_size.x < 2.0 or window_size.y < 2.0:
		window_size = Vector2(get_tree().root.size)
	var chosen := Vector2(current_size)
	var fit := minf(window_size.x / chosen.x, window_size.y / chosen.y)
	var draw_size := chosen * fit
	_screen_rect.size = draw_size
	_screen_rect.position = (window_size - draw_size) * 0.5
	if _backdrop != null:
		_backdrop.position = Vector2.ZERO
		_backdrop.size = window_size
