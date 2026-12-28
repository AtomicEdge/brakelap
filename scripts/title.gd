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


func _ready() -> void:
	Session.round_active = false
	Session.roles_changed.connect(_refresh)
	Session.match_mode_changed.connect(_on_match_mode_changed)
	ResolutionSettings.resolution_changed.connect(_on_resolution_changed)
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
		if PadInput.joy_just_pressed(device, JOY_BUTTON_DPAD_UP) or PadInput.joy_just_pressed(device, JOY_BUTTON_DPAD_DOWN):
			toggle = true
	if toggle:
		Session.cycle_match_mode()


func _on_match_mode_changed(_mode: String) -> void:
	_refresh_mode()
	_refresh()


func _refresh_mode() -> void:
	if mode_label != null:
		mode_label.text = "Mode  %s     D-pad Up / Down  or  3" % Session.match_mode_label()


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

	if Session.both_roles_assigned():
		if Session.is_five_round():
			start_hint.text = "Both players ready  —  press Start. Roles swap at random each round"
		else:
			start_hint.text = "Both roles ready  —  press Start to begin"
		warning_label.text = "A on a pad claims Champion, B claims Overlord. X leaves a role. Same pad cannot hold both."
	else:
		start_hint.text = "Assign both roles on different controllers to start"
		warning_label.text = "The two roles must use different controllers."

	keyboard_hint.text = "Keyboard: 1 Champion  2 Overlord  Enter Start  3 / Up / Down mode  I/J/K/L/U/O/,/. point  Z Zombie  C Robot  X Barrier  T/F/G/H abilities"
