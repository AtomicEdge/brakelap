extends Control

@onready var player_status: Label = $PlayerCard/Status
@onready var director_status: Label = $DirectorCard/Status
@onready var player_hint: Label = $PlayerCard/Hint
@onready var director_hint: Label = $DirectorCard/Hint
@onready var player_logo: TextureRect = $PlayerCard/Logo
@onready var director_logo: TextureRect = $DirectorCard/Logo
@onready var player_taken: Label = $PlayerCard/Taken
@onready var director_taken: Label = $DirectorCard/Taken
@onready var player_card: ColorRect = $PlayerCard
@onready var director_card: ColorRect = $DirectorCard
@onready var start_hint: Label = $StartHint
@onready var warning_label: Label = $Warning
@onready var keyboard_hint: Label = $KeyboardHint
@onready var resolution_label: Label = $ResolutionLabel
@onready var mode_label: Label = $ModeLabel
@onready var filter_label: Label = $FilterLabel
var _mode_button: Button = null
var _join_panel: ColorRect = null
var _join_label: Label = null
var _confirm_quit := false
var _confirm_layer: Control = null


func _ready() -> void:
	_fit_design_screen()
	Session.round_active = false
	Session.roles_changed.connect(_refresh)
	Session.match_mode_changed.connect(_on_match_mode_changed)
	ResolutionSettings.resolution_changed.connect(_on_resolution_changed)
	VideoFilter.filter_changed.connect(_on_filter_changed)
	_ensure_mode_controls()
	_apply_title_colours()
	_apply_tablet_type()
	_layout_title_tablet()
	_refresh()
	_refresh_resolution()
	_refresh_mode()
	_refresh_filter()


func _process(_delta: float) -> void:
	_poll_join_input()
	_poll_resolution_input()
	_poll_mode_input()
	if _confirm_quit:
		_poll_quit_confirm()
		return
	_poll_filter_input()
	_poll_controls_and_quit()
	if Session.both_roles_assigned() and PadInput.player_start_just_pressed():
		Session.start_match()
		return
	if PadInput.key_just_pressed(KEY_BACKSPACE):
		Session.reset_roles()


func _poll_join_input() -> void:
	for device in range(GameConfig.JOYPAD_DEVICE_MAX):
		if PadInput.joy_just_pressed(device, JOY_BUTTON_A):
			Session.assign_player(device)
		if PadInput.joy_just_pressed(device, JOY_BUTTON_B):
			Session.assign_director(device)
		if PadInput.joy_just_pressed(device, JOY_BUTTON_X):
			Session.clear_device(device)

	# Keyboard fallback stays out of the way unless 1 / 2 are pressed.
	if PadInput.key_just_pressed(KEY_1):
		Session.assign_player(GameConfig.KEYBOARD_PLAYER_DEVICE)
	if PadInput.key_just_pressed(KEY_2):
		Session.assign_director(GameConfig.KEYBOARD_DIRECTOR_DEVICE)


func _poll_resolution_input() -> void:
	var step := 0
	if PadInput.key_just_pressed(KEY_LEFT):
		step -= 1
	if PadInput.key_just_pressed(KEY_RIGHT):
		step += 1
	for device in range(GameConfig.JOYPAD_DEVICE_MAX):
		if PadInput.joy_just_pressed(device, JOY_BUTTON_DPAD_LEFT):
			step -= 1
		if PadInput.joy_just_pressed(device, JOY_BUTTON_DPAD_RIGHT):
			step += 1
	if step != 0:
		ResolutionSettings.cycle(step)


func _poll_mode_input() -> void:
	var toggle := false
	if PadInput.key_just_pressed(KEY_3):
		toggle = true
	if toggle:
		Session.cycle_match_mode()


func _poll_controls_and_quit() -> void:
	var open_controls := PadInput.key_just_pressed(KEY_H)
	var open_quit := PadInput.key_just_pressed(KEY_ESCAPE)
	for device in range(GameConfig.JOYPAD_DEVICE_MAX):
		if PadInput.joy_just_pressed(device, JOY_BUTTON_Y):
			open_controls = true
		if PadInput.joy_just_pressed(device, JOY_BUTTON_BACK):
			open_quit = true
	if open_controls:
		var root := get_tree().get_first_node_in_group("game_root")
		if root != null and root.has_method("show_controls"):
			root.show_controls(false)
		return
	if open_quit:
		_show_quit_confirm()


func _show_quit_confirm() -> void:
	_confirm_quit = true
	if _confirm_layer != null:
		_confirm_layer.visible = true
		return
	_confirm_layer = Control.new()
	_confirm_layer.name = "QuitConfirm"
	_confirm_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_confirm_layer)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.01, 0.01, 0.55)
	_confirm_layer.add_child(dim)
	var panel := Panel.new()
	panel.position = Vector2(300.0, 220.0)
	panel.size = Vector2(680.0, 260.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.10, 0.08, 0.96)
	style.border_color = Color(0.50, 0.38, 0.22, 1.0)
	style.set_border_width_all(6)
	panel.add_theme_stylebox_override("panel", style)
	_confirm_layer.add_child(panel)
	_confirm_label("Quit Maze of Mayhem?", Vector2(324.0, 246.0), 26)
	_confirm_label("A    Yes", Vector2(324.0, 330.0), 24)
	_confirm_label("B    No", Vector2(324.0, 378.0), 24)


func _confirm_label(text: String, pos: Vector2, font_size: int) -> void:
	var label := Label.new()
	label.position = pos
	label.size = Vector2(632.0, 40.0)
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiFonts.apply_gold(label, font_size, 5)
	_confirm_layer.add_child(label)


func _poll_quit_confirm() -> void:
	var yes := PadInput.key_just_pressed(KEY_ENTER)
	var no := PadInput.key_just_pressed(KEY_ESCAPE) or PadInput.key_just_pressed(KEY_BACKSPACE)
	for device in range(GameConfig.JOYPAD_DEVICE_MAX):
		if PadInput.joy_just_pressed(device, JOY_BUTTON_A):
			yes = true
		if PadInput.joy_just_pressed(device, JOY_BUTTON_B):
			no = true
	if yes:
		Session.request_app_quit()
		return
	if no:
		_confirm_quit = false
		if _confirm_layer != null:
			_confirm_layer.visible = false


func _poll_filter_input() -> void:
	var step := 0
	if PadInput.key_just_pressed(KEY_UP):
		step -= 1
	if PadInput.key_just_pressed(KEY_DOWN):
		step += 1
	for device in range(GameConfig.JOYPAD_DEVICE_MAX):
		if PadInput.joy_just_pressed(device, JOY_BUTTON_DPAD_UP):
			step -= 1
		if PadInput.joy_just_pressed(device, JOY_BUTTON_DPAD_DOWN):
			step += 1
	if step != 0:
		VideoFilter.cycle(step)


func _on_filter_changed(_filter_id: String) -> void:
	_refresh_filter()


func _refresh_filter() -> void:
	if filter_label != null:
		filter_label.text = VideoFilter.label_for()


func _on_match_mode_changed(_mode: String) -> void:
	_refresh_mode()
	_layout_title_tablet()
	_refresh()


func _refresh_mode() -> void:
	if mode_label != null:
		mode_label.text = "Mode  %s" % Session.match_mode_label()
	if _mode_button != null:
		_mode_button.text = "1v1 mode" if Session.is_five_round() else "5-Round mode"
	_refresh_mode_layout()


func _on_resolution_changed(_size: Vector2i) -> void:
	_refresh_resolution()


func _refresh_resolution() -> void:
	if resolution_label != null:
		resolution_label.text = ResolutionSettings.label_for()


func _refresh() -> void:
	if Session.player_device == -1:
		player_status.text = "Waiting for Champion"
		player_hint.text = "Press A on a controller"
		player_taken.text = "OPEN"
		player_logo.modulate = Color(1, 1, 1, 0.42)
		player_card.color = Color(0.14, 0.12, 0.10, 0.42)
	else:
		player_status.text = "Champion joined"
		player_hint.text = Session.device_label(Session.player_device)
		player_taken.text = "TAKEN"
		player_logo.modulate = Color(1, 1, 1, 1)
		player_card.color = Color(0.22, 0.18, 0.10, 0.62)

	if Session.director_device == -1:
		director_status.text = "Waiting for Overlord"
		director_hint.text = "Press B on the other controller"
		director_taken.text = "OPEN"
		director_logo.modulate = Color(1, 1, 1, 0.42)
		director_card.color = Color(0.16, 0.12, 0.10, 0.42)
	else:
		director_status.text = "Overlord joined"
		director_hint.text = Session.device_label(Session.director_device)
		director_taken.text = "TAKEN"
		director_logo.modulate = Color(1, 1, 1, 1)
		director_card.color = Color(0.24, 0.16, 0.10, 0.62)

	if Session.is_five_round():
		_refresh_five_round_join()
	elif Session.both_roles_assigned():
		start_hint.text = "Both roles ready  —  press Start to begin"
		warning_label.text = "A on a pad claims Champion, B claims Overlord. X leaves a role. Same pad cannot hold both."
	else:
		start_hint.text = "Assign both roles on different controllers to start"
		warning_label.text = "The two roles must use different controllers."

	keyboard_hint.text = "Keyboard: 1 / 2 join  Enter Start  3 mode  H controls  Esc quit  Up/Down filter  Q Pulse  I/J/K/L point  Z Zombies  C Demon  F Fireball  G Horde"


func _refresh_five_round_join() -> void:
	if _join_label == null:
		return
	var p1 := "joined" if Session.player1_device != -1 else "press A or B"
	var p2 := "joined" if Session.player2_device != -1 else "press A or B on the other pad"
	_join_label.text = "Player 1  %s\nPlayer 2  %s\nRound 1 picks Champion at random, then roles alternate." % [p1, p2]
	if Session.both_roles_assigned():
		start_hint.text = "Both players ready  —  press Start"
		warning_label.text = "Two different controllers are required."
	else:
		start_hint.text = "Two players join on different controllers"
		warning_label.text = "The two players must use different controllers."


func _fit_design_screen() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = GameConfig.ARENA_SIZE


func _layout_title_tablet() -> void:
	var backdrop := get_node_or_null("DungeonBackdrop")
	if backdrop == null or not backdrop.has_method("rendered_tablet_rect"):
		return
	var tablet: Rect2 = backdrop.rendered_tablet_rect()
	var scale: float = backdrop.plate_scale()
	var pad := GameConfig.DUNGEON_TABLET_SIDE_PAD * scale
	var inner := Rect2(tablet.position + Vector2(pad, 14.0 * scale), tablet.size - Vector2(pad * 2.0, 28.0 * scale))
	_place_control($Subtitle, Rect2(inner.position.x, inner.position.y, inner.size.x, 22.0))
	_place_control($ModeLabel, Rect2(inner.position.x, inner.position.y + 26.0, inner.size.x * 0.58, 24.0))
	_place_control($FilterLabel, Rect2(inner.position.x + inner.size.x * 0.58, inner.position.y + 26.0, inner.size.x * 0.42, 24.0))
	if _join_panel != null:
		_join_panel.position = Vector2(inner.position.x, inner.position.y + 54.0)
		_join_panel.size = Vector2(inner.size.x, 78.0)
		if _join_label != null:
			_join_label.size = Vector2(inner.size.x - 16.0, 70.0)
	var card_h := 118.0
	_place_control($PlayerCard, Rect2(inner.position.x, inner.position.y + 48.0, inner.size.x * 0.48, card_h))
	_place_control($DirectorCard, Rect2(inner.position.x + inner.size.x * 0.52, inner.position.y + 48.0, inner.size.x * 0.48, card_h))
	_fit_role_card($PlayerCard, "MoveHint")
	_fit_role_card($DirectorCard, "SpawnHint")
	var prompt_y := inner.position.y + inner.size.y - 52.0
	_place_control($StartIcon, Rect2(inner.position.x + 8.0, prompt_y, 24.0, 24.0))
	_place_control($StartHint, Rect2(inner.position.x + 38.0, prompt_y, inner.size.x - 46.0, 24.0))
	_place_control($XIcon, Rect2(inner.position.x + 8.0, prompt_y + 26.0, 22.0, 22.0))
	_place_control($Warning, Rect2(inner.position.x + 36.0, prompt_y + 24.0, inner.size.x - 44.0, 24.0))
	var logo := $GameTitle as TextureRect
	if logo != null:
		logo.position = Vector2(370.0, 4.0)
		logo.size = Vector2(540.0, 300.0)
	# The inner text rect ends above the carved frame, so chrome sits below the outer stone.
	var outer_bottom := 924.0 * scale
	var below := outer_bottom + 6.0
	if _mode_button != null:
		_mode_button.custom_minimum_size = Vector2(140.0, 26.0)
		_mode_button.position = Vector2(36.0, 548.0)
		_mode_button.size = Vector2(140.0, 26.0)
	_place_control($ResolutionLeftPad, Rect2(392.0, below + 4.0, 36.0, 36.0))
	_place_control($ResolutionLeftKey, Rect2(432.0, below + 4.0, 36.0, 36.0))
	_place_control($ResolutionCaption, Rect2(492.0, below, 296.0, 16.0))
	_place_control($ResolutionLabel, Rect2(492.0, below + 16.0, 296.0, 24.0))
	_place_control($ResolutionRightKey, Rect2(812.0, below + 4.0, 36.0, 36.0))
	_place_control($ResolutionRightPad, Rect2(852.0, below + 4.0, 36.0, 36.0))
	_place_control($ControlsHint, Rect2(36.0, 668.0, 200.0, 22.0))
	_place_control($QuitHint, Rect2(1044.0, 668.0, 200.0, 22.0))
	_place_control($KeyboardHint, Rect2(40.0, 694.0, 1200.0, 22.0))


func _fit_role_card(card: Control, hint_name: String) -> void:
	if card == null:
		return
	var width := card.size.x
	_place_control(card.get_node_or_null("Role"), Rect2(8.0, 4.0, width * 0.55, 20.0))
	_place_control(card.get_node_or_null("Taken"), Rect2(width * 0.55, 4.0, width * 0.42, 20.0))
	_place_control(card.get_node_or_null("Icon"), Rect2(8.0, 26.0, 28.0, 28.0))
	_place_control(card.get_node_or_null("Status"), Rect2(42.0, 26.0, width - 50.0, 16.0))
	_place_control(card.get_node_or_null("Hint"), Rect2(42.0, 42.0, width - 50.0, 16.0))
	_place_control(card.get_node_or_null(hint_name), Rect2(8.0, 60.0, width - 16.0, card.size.y - 64.0))


func _place_control(node: Control, rect: Rect2) -> void:
	if node == null:
		return
	node.position = rect.position
	node.size = rect.size


func _ensure_mode_controls() -> void:
	if _mode_button != null:
		return
	_mode_button = Button.new()
	_mode_button.name = "ModeButton"
	_mode_button.position = Vector2(868.0, 368.0)
	_mode_button.size = Vector2(150.0, 28.0)
	_mode_button.text = "1v1 mode"
	_mode_button.pressed.connect(func() -> void: Session.cycle_match_mode())
	add_child(_mode_button)
	_join_panel = ColorRect.new()
	_join_panel.name = "JoinPanel"
	_join_panel.position = Vector2(360.0, 400.0)
	_join_panel.size = Vector2(560.0, 96.0)
	_join_panel.color = Color(0.12, 0.10, 0.08, 0.28)
	add_child(_join_panel)
	_join_label = Label.new()
	_join_label.name = "JoinLabel"
	_join_label.position = Vector2(12.0, 6.0)
	_join_label.size = Vector2(556.0, 88.0)
	_join_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiFonts.apply_gold(_join_label, 16, 4)
	_join_panel.add_child(_join_label)


func _refresh_mode_layout() -> void:
	var one_v_one := not Session.is_five_round()
	if player_card != null:
		player_card.visible = one_v_one
	if director_card != null:
		director_card.visible = one_v_one
	if _join_panel != null:
		_join_panel.visible = not one_v_one


func _apply_title_colours() -> void:
	var background := get_node_or_null("Background") as ColorRect
	if background != null:
		background.color = Color(0.02, 0.01, 0.015, 1)
		background.visible = false
	var logo := get_node_or_null("GameTitle") as TextureRect
	if logo != null:
		logo.modulate = Color(1, 1, 1, 1)


func _apply_tablet_type() -> void:
	for path in ["Subtitle", "ModeLabel", "FilterLabel", "StartHint", "Warning", "ResolutionCaption", "ResolutionLabel", "KeyboardHint", "ControlsHint", "QuitHint", "PlayerCard/Role", "PlayerCard/Taken", "PlayerCard/Status", "PlayerCard/Hint", "PlayerCard/MoveHint", "DirectorCard/Role", "DirectorCard/Taken", "DirectorCard/Status", "DirectorCard/Hint", "DirectorCard/SpawnHint"]:
		var label := get_node_or_null(path) as Label
		if label == null:
			continue
		var size := label.get_theme_font_size("font_size")
		UiFonts.apply_gold(label, size if size > 0 else 16, 4)

