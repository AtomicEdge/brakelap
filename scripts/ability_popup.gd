extends Control

## Small LB/RB ready prompt. Drawn in the HUD corner so it stays unobtrusive.

var _pop: float = 0.0
var _shown := false

@onready var lb_icon: TextureRect = get_node_or_null("LbIcon")
@onready var rb_icon: TextureRect = get_node_or_null("RbIcon")
@onready var lb_label: Label = get_node_or_null("LbLabel")
@onready var rb_label: Label = get_node_or_null("RbLabel")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_ensure_prompt()
	_load_art()


func _process(delta: float) -> void:
	if not _shown:
		return
	_pop = minf(_pop + delta * 7.5, 1.0)
	modulate.a = clampf(0.42 + 0.28 * _pop, 0.42, 0.78)


func show_popup() -> void:
	_shown = true
	_pop = 0.0
	visible = true
	modulate.a = 0.42


func hide_popup() -> void:
	_shown = false
	visible = false
	modulate.a = 1.0


func set_availability(_freeze_ok: bool = true, _lightning_ok: bool = true) -> void:
	pass


func _ensure_prompt() -> void:
	if get_node_or_null("LbIcon") != null:
		lb_icon = $LbIcon
		rb_icon = $RbIcon
		lb_label = $LbLabel
		rb_label = $RbLabel
		return
	for child in get_children():
		child.visible = false
	var panel := ColorRect.new()
	panel.name = "ReadyPanel"
	panel.size = Vector2(208.0, 64.0)
	panel.color = Color(0.06, 0.05, 0.06, 0.55)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	lb_icon = _make_icon("LbIcon", Vector2(8.0, 8.0))
	rb_icon = _make_icon("RbIcon", Vector2(112.0, 8.0))
	lb_label = _make_label("LbLabel", Vector2(48.0, 10.0), "Fireball")
	rb_label = _make_label("RbLabel", Vector2(152.0, 10.0), "Horde")


func _make_icon(node_name: String, pos: Vector2) -> TextureRect:
	var icon := TextureRect.new()
	icon.name = node_name
	icon.position = pos
	icon.size = Vector2(36.0, 36.0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(icon)
	return icon


func _make_label(node_name: String, pos: Vector2, text: String) -> Label:
	var label := Label.new()
	label.name = node_name
	label.position = pos
	label.size = Vector2(52.0, 32.0)
	label.text = text
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color(0.98, 0.94, 0.86, 1))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _load_art() -> void:
	_set_tex(lb_icon, "res://assets/input_prompts/xbox/xbox_lb.png")
	_set_tex(rb_icon, "res://assets/input_prompts/xbox/xbox_rb.png")


func _set_tex(node: TextureRect, path: String) -> void:
	if node == null:
		return
	var tex: Texture2D = load(path)
	if tex != null:
		node.texture = tex
		node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
