extends Control

## Themed controls reference for Champion and Overlord.

@onready var backdrop: Control = $DungeonBackdrop

var champion_tablet := Rect2(188.0, 48.0, 440.0, 560.0)
var overlord_tablet := Rect2(652.0, 48.0, 440.0, 560.0)
var _labels: Array[Label] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = GameConfig.ARENA_SIZE
	_build_tablet("ChampionTablet", champion_tablet, "CHAMPION", _champion_lines())
	_build_tablet("OverlordTablet", overlord_tablet, "OVERLORD", _overlord_lines())
	var back := Label.new()
	back.name = "BackHint"
	back.position = Vector2(440.0, 640.0)
	back.size = Vector2(400.0, 36.0)
	back.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.text = "B   Back"
	UiFonts.apply_gold(back, 22, 5)
	add_child(back)
	_labels.append(back)


func _process(_delta: float) -> void:
	if _back_pressed():
		var root := get_tree().get_first_node_in_group("game_root")
		if root != null and root.has_method("return_from_controls"):
			root.return_from_controls()


func tablet_rects() -> Array[Rect2]:
	return [champion_tablet, overlord_tablet]


func text_nodes() -> Array[Label]:
	return _labels


func _back_pressed() -> bool:
	if PadInput.key_just_pressed(KEY_ESCAPE) or PadInput.key_just_pressed(KEY_BACKSPACE):
		return true
	for device in range(GameConfig.JOYPAD_DEVICE_MAX):
		if PadInput.joy_just_pressed(device, JOY_BUTTON_B):
			return true
	return false


func _champion_lines() -> PackedStringArray:
	return PackedStringArray([
		"Left stick    Move",
		"WASD",
		"Right stick    Aim and shoot",
		"Arrow keys",
		"B    Pulse",
		"Q",
		"Walk over the orb    Fire-rate power-up",
		"Start    Pause",
		"Esc or P",
	])


func _overlord_lines() -> PackedStringArray:
	return PackedStringArray([
		"Left stick    Aim marker",
		"I J K L",
		"D-pad    Aim marker",
		"A    Zombies",
		"Z",
		"B    Demon",
		"C",
		"LB    Fireball    when ultimate is ready",
		"F",
		"RB    Horde    when ultimate is ready",
		"G",
		"Start    Pause",
		"Esc or P",
	])


func _build_tablet(node_name: String, rect: Rect2, heading: String, lines: PackedStringArray) -> void:
	var frame := TextureRect.new()
	frame.name = node_name
	frame.position = rect.position
	frame.size = rect.size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.texture = _tablet_frame_texture()
	add_child(frame)

	var title := Label.new()
	title.name = "Heading"
	title.position = rect.position + Vector2(40.0, 28.0)
	title.size = Vector2(rect.size.x - 80.0, 36.0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = heading
	UiFonts.apply_gold(title, 26, 5)
	add_child(title)
	_labels.append(title)

	var y := rect.position.y + 78.0
	for i in range(lines.size()):
		var line := Label.new()
		line.name = "%sLine%d" % [node_name, i]
		var small := lines[i].length() <= 12 and not lines[i].contains("stick") and not lines[i].contains("Pause") and not lines[i].contains("Walk")
		line.position = Vector2(rect.position.x + 44.0, y)
		line.size = Vector2(rect.size.x - 88.0, 22.0 if small else 26.0)
		line.text = lines[i]
		UiFonts.apply_gold(line, 14 if small else 18, 3)
		if small:
			line.add_theme_color_override("font_color", Color(0.86, 0.74, 0.46, 1.0))
		add_child(line)
		_labels.append(line)
		y += line.size.y + 2.0


func _tablet_frame_texture() -> Texture2D:
	var plate: Texture2D = load(GameConfig.DUNGEON_VICTORY_BG)
	if plate == null:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = plate
	# Outer carved frame around the victory tablet, in plate pixels.
	atlas.region = Rect2(430.0, 168.0, 1060.0, 530.0)
	return atlas
