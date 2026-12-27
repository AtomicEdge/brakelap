extends Control

## Xbox D-pad pop-up for Overlord abilities. Drawn in the HUD band so it stays
## clear of pickups and fighting.

var freeze_available := true
var lightning_available := false
var _pop: float = 0.0
var _shown := false

@onready var dpad: TextureRect = $Dpad
@onready var freeze_icon: TextureRect = $FreezeIcon
@onready var flame_icon: TextureRect = $FlameIcon
@onready var lightning_icon: TextureRect = $LightningIcon
@onready var horde_icon: TextureRect = $HordeIcon
@onready var freeze_label: Label = $FreezeLabel
@onready var flame_label: Label = $FlameLabel
@onready var lightning_label: Label = $LightningLabel
@onready var horde_label: Label = $HordeLabel


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	pivot_offset = size * 0.5
	_load_art()
	set_availability(true, false)


func _process(delta: float) -> void:
	if not _shown:
		return
	_pop = minf(_pop + delta * 7.5, 1.0)
	var bounce := 1.0 + 0.16 * sin(_pop * PI) * (1.0 - _pop)
	var scale_now := lerpf(0.42, 1.0, _ease_out(_pop)) * bounce
	scale = Vector2(scale_now, scale_now)
	modulate.a = clampf(_pop * 1.6, 0.0, 0.62)


func show_popup() -> void:
	_shown = true
	_pop = 0.0
	visible = true
	scale = Vector2(0.42, 0.42)
	modulate.a = 0.0


func hide_popup() -> void:
	_shown = false
	visible = false
	scale = Vector2.ONE
	modulate.a = 1.0


func set_availability(freeze_ok: bool, lightning_ok: bool) -> void:
	freeze_available = freeze_ok
	lightning_available = lightning_ok
	_paint_slot(freeze_icon, freeze_label, freeze_ok)
	_paint_slot(lightning_icon, lightning_label, lightning_ok)
	_paint_slot(flame_icon, flame_label, true)
	_paint_slot(horde_icon, horde_label, true)


func _paint_slot(icon: TextureRect, label: Label, available: bool) -> void:
	if icon != null:
		icon.modulate = Color.WHITE if available else Color(0.45, 0.45, 0.48, 0.7)
	if label != null:
		label.modulate = Color(0.98, 0.96, 0.9, 1.0) if available else Color(0.62, 0.62, 0.64, 0.85)
		if not available and not String(label.text).ends_with(" —"):
			pass


func _load_art() -> void:
	_set_tex(dpad, "res://assets/input_prompts/xbox/xbox_dpad.png")
	_set_tex(freeze_icon, "res://assets/abilities/icon_freeze.png")
	_set_tex(flame_icon, "res://assets/abilities/icon_flame.png")
	_set_tex(lightning_icon, "res://assets/abilities/icon_lightning.png")
	_set_tex(horde_icon, "res://assets/abilities/icon_horde.png")


func _set_tex(node: TextureRect, path: String) -> void:
	if node == null:
		return
	var tex: Texture2D = load(path)
	if tex != null:
		node.texture = tex
		node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _ease_out(t: float) -> float:
	return 1.0 - pow(1.0 - t, 3.0)
