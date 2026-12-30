extends CanvasLayer

## In-match pause overlay. Runs while the tree is paused.

var _root: Control = null
var _panel: Panel = null
var _title: Label = null
var _resume: Label = null
var _controls: Label = null
var _quit: Label = null
var _confirm: Panel = null
var _confirm_text: Label = null
var _confirm_yes: Label = null
var _confirm_no: Label = null
var _confirming := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	visible = false
	_build()


func _process(_delta: float) -> void:
	if Session.disconnect_paused:
		return
	var arena := get_parent()
	if arena == null or not arena.is_in_group("arena"):
		return
	if bool(arena.get("round_over")):
		return
	if Session.pause_input_lock > 0:
		Session.pause_input_lock -= 1
		return
	if not Session.match_paused:
		if _pause_pressed():
			_open_pause()
		return
	if not visible:
		return
	if _confirming:
		_poll_confirm()
		return
	if _resume_pressed():
		_close_pause()
		return
	if _controls_pressed():
		var root := get_tree().get_first_node_in_group("game_root")
		if root != null and root.has_method("show_controls"):
			root.show_controls(true)
		return
	if _quit_pressed():
		_set_confirming(true)


func show_pause_menu() -> void:
	visible = true
	_set_confirming(false)
	_set_banner_hidden(true)


func _open_pause() -> void:
	Session.set_match_paused(true)
	show_pause_menu()


func _close_pause() -> void:
	_confirming = false
	visible = false
	_set_banner_hidden(false)
	Session.set_match_paused(false)


func _poll_confirm() -> void:
	if _yes_pressed():
		_confirming = false
		visible = false
		Session.return_to_title()
		return
	if _no_pressed():
		_set_confirming(false)


func _set_confirming(on: bool) -> void:
	_confirming = on
	_confirm.visible = on
	_confirm_text.visible = on
	_confirm_yes.visible = on
	_confirm_no.visible = on
	_title.visible = not on
	_resume.visible = not on
	_controls.visible = not on
	_quit.visible = not on


func _set_banner_hidden(hidden: bool) -> void:
	var arena := get_parent()
	if arena == null:
		return
	var banner := arena.get_node_or_null("RoleBannerLayer")
	if banner != null:
		banner.visible = not hidden


func _pause_pressed() -> bool:
	if PadInput.key_just_pressed(KEY_ESCAPE) or PadInput.key_just_pressed(KEY_P):
		return true
	return _any_joy(JOY_BUTTON_START)


func _resume_pressed() -> bool:
	if PadInput.key_just_pressed(KEY_P):
		return true
	return _any_joy(JOY_BUTTON_START)


func _controls_pressed() -> bool:
	if PadInput.key_just_pressed(KEY_H):
		return true
	return _any_joy(JOY_BUTTON_Y)


func _quit_pressed() -> bool:
	if PadInput.key_just_pressed(KEY_V):
		return true
	return _any_joy(JOY_BUTTON_BACK)


func _yes_pressed() -> bool:
	if PadInput.key_just_pressed(KEY_ENTER) or PadInput.key_just_pressed(KEY_SPACE):
		return true
	return _any_joy(JOY_BUTTON_A)


func _no_pressed() -> bool:
	if PadInput.key_just_pressed(KEY_ESCAPE) or PadInput.key_just_pressed(KEY_BACKSPACE):
		return true
	return _any_joy(JOY_BUTTON_B)


func _any_joy(button: JoyButton) -> bool:
	for device in range(GameConfig.JOYPAD_DEVICE_MAX):
		if PadInput.joy_just_pressed(device, button):
			return true
	return false


func _build() -> void:
	_root = Control.new()
	_root.position = Vector2.ZERO
	_root.size = GameConfig.ARENA_SIZE
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	var dim := ColorRect.new()
	dim.position = Vector2.ZERO
	dim.size = GameConfig.ARENA_SIZE
	dim.color = Color(0.02, 0.015, 0.01, 0.62)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	_panel = _tablet(Rect2(340.0, 150.0, 600.0, 400.0))
	_root.add_child(_panel)
	_title = _gold_label("PAUSED", Vector2(364.0, 176.0), Vector2(552.0, 64.0), 42)
	_resume = _gold_label("Start    Resume", Vector2(364.0, 270.0), Vector2(552.0, 36.0), 24)
	_controls = _gold_label("Y    Controls", Vector2(364.0, 322.0), Vector2(552.0, 36.0), 24)
	_quit = _gold_label("Back    Quit to Title", Vector2(364.0, 374.0), Vector2(552.0, 36.0), 24)
	_gold_label("Esc or P resume     H controls     V quit", Vector2(364.0, 450.0), Vector2(552.0, 28.0), 14)

	_confirm = _tablet(Rect2(300.0, 210.0, 680.0, 280.0))
	_confirm.visible = false
	_root.add_child(_confirm)
	_confirm_text = _gold_label("Quit to title? Match progress will be lost.", Vector2(324.0, 240.0), Vector2(632.0, 80.0), 22)
	_confirm_yes = _gold_label("A    Yes", Vector2(324.0, 340.0), Vector2(632.0, 36.0), 24)
	_confirm_no = _gold_label("B    No", Vector2(324.0, 388.0), Vector2(632.0, 36.0), 24)
	_set_confirming(false)


func _tablet(rect: Rect2) -> Panel:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.10, 0.08, 0.94)
	style.border_color = Color(0.50, 0.38, 0.22, 1.0)
	style.set_border_width_all(6)
	style.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _gold_label(text: String, pos: Vector2, size: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.position = pos
	label.size = size
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiFonts.apply_gold(label, font_size, 5)
	_root.add_child(label)
	return label
