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
var _mode_button: Button = null
var _join_panel: ColorRect = null
var _join_label: Label = null


func _ready() -> void:
	Session.round_active = false
	Session.roles_changed.connect(_refresh)
	Session.match_mode_changed.connect(_on_match_mode_changed)
	ResolutionSettings.resolution_changed.connect(_on_resolution_changed)
	_ensure_mode_controls()
	_apply_title_colours()
	_refresh()
	_refresh_resolution()
	_refresh_mode()


func _process(_delta: float) -> void:
	_poll_join_input()
	_poll_resolution_input()
	_poll_mode_input()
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
	if PadInput.key_just_pressed(KEY_UP) or PadInput.key_just_pressed(KEY_DOWN) or PadInput.key_just_pressed(KEY_3):
		toggle = true
	for device in range(GameConfig.JOYPAD_DEVICE_MAX):
		if PadInput.joy_just_pressed(device, JOY_BUTTON_Y):
			toggle = true
	if toggle:
		Session.cycle_match_mode()


func _on_match_mode_changed(_mode: String) -> void:
	_refresh_mode()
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
		player_card.color = Color(0.08, 0.14, 0.16, 0.92)
	else:
		player_status.text = "Champion joined"
		player_hint.text = Session.device_label(Session.player_device)
		player_taken.text = "TAKEN"
		player_logo.modulate = Color(1, 1, 1, 1)
		player_card.color = Color(0.08, 0.28, 0.22, 0.96)

	if Session.director_device == -1:
		director_status.text = "Waiting for Overlord"
		director_hint.text = "Press B on the other controller"
		director_taken.text = "OPEN"
		director_logo.modulate = Color(1, 1, 1, 0.42)
		director_card.color = Color(0.16, 0.08, 0.12, 0.92)
	else:
		director_status.text = "Overlord joined"
		director_hint.text = Session.device_label(Session.director_device)
		director_taken.text = "TAKEN"
		director_logo.modulate = Color(1, 1, 1, 1)
		director_card.color = Color(0.32, 0.08, 0.12, 0.96)

	if Session.is_five_round():
		_refresh_five_round_join()
	elif Session.both_roles_assigned():
		start_hint.text = "Both roles ready  —  press Start to begin"
		warning_label.text = "A on a pad claims Champion, B claims Overlord. X leaves a role. Same pad cannot hold both."
	else:
		start_hint.text = "Assign both roles on different controllers to start"
		warning_label.text = "The two roles must use different controllers."

	keyboard_hint.text = "Keyboard: 1 / 2 join  Enter Start  3 mode  Q Pulse  I/J/K/L point  Z Zombies  C Demon  F Fireball  G Horde"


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


func _ensure_mode_controls() -> void:
	if _mode_button != null:
		return
	_mode_button = Button.new()
	_mode_button.name = "ModeButton"
	_mode_button.position = Vector2(1040.0, 188.0)
	_mode_button.size = Vector2(180.0, 32.0)
	_mode_button.text = "1v1 mode"
	_mode_button.pressed.connect(func() -> void: Session.cycle_match_mode())
	add_child(_mode_button)
	_join_panel = ColorRect.new()
	_join_panel.name = "JoinPanel"
	_join_panel.position = Vector2(290.0, 250.0)
	_join_panel.size = Vector2(700.0, 220.0)
	_join_panel.color = Color(0.10, 0.04, 0.05, 0.92)
	add_child(_join_panel)
	_join_label = Label.new()
	_join_label.name = "JoinLabel"
	_join_label.position = Vector2(24.0, 24.0)
	_join_label.size = Vector2(652.0, 172.0)
	_join_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_join_label.add_theme_font_size_override("font_size", 22)
	_join_label.add_theme_color_override("font_color", Color(0.96, 0.90, 0.82, 1))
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
	var logo := get_node_or_null("GameTitle") as TextureRect
	if logo != null:
		logo.modulate = Color(1, 1, 1, 1)
