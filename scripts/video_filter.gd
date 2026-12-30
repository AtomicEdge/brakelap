extends Node

## Full-screen retro filters. Saved with the other user display settings.

signal filter_changed(filter_id: String)

const SETTINGS_PATH := "user://settings.cfg"
const SETTINGS_SECTION := "display"
const FILTERS: PackedStringArray = ["off", "crt", "vhs", "bit"]
const LABELS := {
	"off": "Off",
	"crt": "CRT",
	"vhs": "VHS",
	"bit": "8-bit",
}

var current: String = "off"
var settings_path: String = SETTINGS_PATH

var _layer: CanvasLayer = null
var _copy: BackBufferCopy = null
var _rect: ColorRect = null
var _material: ShaderMaterial = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_saved()
	ResolutionSettings.resolution_changed.connect(_on_resolution_changed)


func _on_resolution_changed(_size: Vector2i) -> void:
	call_deferred("_fit_rect")


func _process(_delta: float) -> void:
	if _material != null and current != "off":
		_material.set_shader_parameter("time_sec", Time.get_ticks_msec() / 1000.0)


func load_saved() -> void:
	current = "off"
	var cfg := ConfigFile.new()
	if cfg.load(settings_path) != OK:
		return
	var saved := String(cfg.get_value(SETTINGS_SECTION, "filter", "off"))
	if saved in FILTERS:
		current = saved
	_apply()


func save_current() -> void:
	var cfg := ConfigFile.new()
	cfg.load(settings_path)
	cfg.set_value(SETTINGS_SECTION, "filter", current)
	cfg.save(settings_path)


func label_for(filter_id: String = current) -> String:
	return "Filter: %s" % String(LABELS.get(filter_id, "Off"))


func cycle(step: int) -> void:
	var index := FILTERS.find(current)
	if index < 0:
		index = 0
	set_filter(FILTERS[posmod(index + step, FILTERS.size())])


func set_filter(filter_id: String, persist: bool = true) -> void:
	if filter_id not in FILTERS:
		filter_id = "off"
	current = filter_id
	if persist:
		save_current()
	_apply()
	filter_changed.emit(current)


func bind_viewport(viewport: SubViewport) -> void:
	if viewport == null:
		return
	if _layer != null and is_instance_valid(_layer):
		_layer.queue_free()
	_layer = CanvasLayer.new()
	_layer.name = "VideoFilterLayer"
	_layer.layer = 90
	_layer.follow_viewport_enabled = true
	viewport.add_child(_layer)

	_copy = BackBufferCopy.new()
	_copy.name = "FilterCopy"
	_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_layer.add_child(_copy)

	_rect = ColorRect.new()
	_rect.name = "FilterRect"
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.color = Color.WHITE
	_material = ShaderMaterial.new()
	_material.shader = load("res://shaders/retro_filter.gdshader")
	_rect.material = _material
	_layer.add_child(_rect)
	_apply()
	call_deferred("_fit_rect")


func _fit_rect() -> void:
	if _rect == null or _layer == null:
		return
	var viewport := _layer.get_viewport()
	if viewport == null:
		return
	_rect.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_rect.position = Vector2.ZERO
	_rect.size = Vector2(viewport.size)


func _apply() -> void:
	var enabled := current != "off"
	if _layer != null:
		_layer.visible = enabled
	if _rect != null:
		_rect.visible = enabled
	if _copy != null:
		_copy.visible = enabled
	if _material != null:
		_material.set_shader_parameter("mode", FILTERS.find(current))
	_fit_rect()
