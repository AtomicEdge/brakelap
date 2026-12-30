class_name UiFonts
extends RefCounted

## Gold serif faces for engraved tablet text. Uses installed serif fonts.


static func serif() -> Font:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Liberation Serif", "Noto Serif", "DejaVu Serif", "serif"])
	font.font_weight = 700
	return font


static func cinzel() -> Font:
	if ResourceLoader.exists(GameConfig.HUD_FONT):
		var file := load(GameConfig.HUD_FONT) as FontFile
		if file != null:
			var face := FontVariation.new()
			face.base_font = file
			face.variation_opentype = {"wght": 700}
			return face
	return serif()


static func apply_heading(label: Label, font_size: int) -> void:
	if label == null:
		return
	label.add_theme_font_override("font", cinzel())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.62, 1.0))
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 1.0))
	label.add_theme_constant_override("outline_size", 5)


static func apply_gold(label: Label, font_size: int, outline: int = 6) -> void:
	if label == null:
		return
	label.add_theme_font_override("font", serif())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42, 1.0))
	label.add_theme_color_override("font_outline_color", Color(0.10, 0.05, 0.02, 1.0))
	label.add_theme_constant_override("outline_size", outline)
