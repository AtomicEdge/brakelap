extends Control

@onready var player_status: Label = $PlayerCard/Status
@onready var director_status: Label = $DirectorCard/Status
@onready var player_hint: Label = $PlayerCard/Hint
@onready var director_hint: Label = $DirectorCard/Hint
@onready var start_hint: Label = $StartHint
@onready var warning_label: Label = $Warning
@onready var keyboard_hint: Label = $KeyboardHint


func _ready() -> void:
	Session.round_active = false
	Session.roles_changed.connect(_refresh)
	_refresh()


func _process(_delta: float) -> void:
	_poll_join_input()
	if Session.both_roles_assigned() and PadInput.player_start_just_pressed():
		Session.start_round()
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


func _refresh() -> void:
	if Session.player_device == -1:
		player_status.text = "Waiting for Player"
		player_hint.text = "Press A on a controller"
	else:
		player_status.text = "Player joined"
		player_hint.text = Session.device_label(Session.player_device)

	if Session.director_device == -1:
		director_status.text = "Waiting for Director"
		director_hint.text = "Press B on the other controller"
	else:
		director_status.text = "Director joined"
		director_hint.text = Session.device_label(Session.director_device)

	if Session.both_roles_assigned():
		start_hint.text = "Both roles ready  —  press Start to begin"
		warning_label.text = "A on a pad claims Player, B claims Director. X leaves a role. Same pad cannot hold both."
	else:
		start_hint.text = "Assign both roles on different controllers to start"
		warning_label.text = "The two roles must use different controllers."

	keyboard_hint.text = "Keyboard test fallback:  1 = Player,  2 = Director,  Enter = Start,  Backspace = clear roles"
