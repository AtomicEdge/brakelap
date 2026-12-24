extends Node

## Cross-scene match state: assigned controllers, winner, disconnect pause.

signal roles_changed
signal disconnect_pause_changed(paused: bool)

var player_device: int = -1
var director_device: int = -1
var last_winner: String = ""
var round_active: bool = false
var disconnect_paused: bool = false
var disconnected_device: int = -1
var disconnected_role: String = ""
var last_floor_kind: String = ""
var current_floor_kind: String = ""
var forced_floor_kind: String = ""
var forced_powerup_kind: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func _process(_delta: float) -> void:
	if disconnect_paused and (PadInput.player_start_just_pressed() or PadInput.key_just_pressed(KEY_ESCAPE)):
		return_to_title()


func reset_roles() -> void:
	player_device = -1
	director_device = -1
	roles_changed.emit()


func both_roles_assigned() -> bool:
	return player_device != -1 and director_device != -1 and player_device != director_device


func device_label(device: int) -> String:
	if device == GameConfig.KEYBOARD_PLAYER_DEVICE or device == GameConfig.KEYBOARD_DIRECTOR_DEVICE:
		return "Keyboard"
	if device < 0:
		return "Waiting…"
	var pad_name := Input.get_joy_name(device)
	if pad_name.is_empty():
		return "Controller %d" % device
	return "%s  (device %d)" % [pad_name, device]


func role_of(device: int) -> String:
	if device == player_device:
		return "player"
	if device == director_device:
		return "director"
	return ""


func assign_player(device: int) -> void:
	if device == player_device:
		return
	if device == director_device:
		# Re-pick / swap: this pad wants Player. If someone else is Player, they trade.
		if player_device != -1:
			director_device = player_device
		else:
			director_device = -1
		player_device = device
		roles_changed.emit()
		return
	player_device = device
	roles_changed.emit()


func assign_director(device: int) -> void:
	if device == director_device:
		return
	if device == player_device:
		if director_device != -1:
			player_device = director_device
		else:
			player_device = -1
		director_device = device
		roles_changed.emit()
		return
	director_device = device
	roles_changed.emit()


func clear_device(device: int) -> void:
	var changed := false
	if player_device == device:
		player_device = -1
		changed = true
	if director_device == device:
		director_device = -1
		changed = true
	if changed:
		roles_changed.emit()


func pick_floor_kind() -> String:
	if forced_floor_kind in GameConfig.FLOOR_KINDS:
		current_floor_kind = forced_floor_kind
		last_floor_kind = current_floor_kind
		return current_floor_kind
	var choices: Array[String] = []
	for kind in GameConfig.FLOOR_KINDS:
		if kind != last_floor_kind:
			choices.append(kind)
	if choices.is_empty():
		choices.append("grass")
	current_floor_kind = choices[randi() % choices.size()]
	last_floor_kind = current_floor_kind
	return current_floor_kind


func start_round() -> void:
	if not both_roles_assigned():
		return
	last_winner = ""
	round_active = true
	_clear_disconnect_pause()
	get_tree().paused = false
	_show_arena()


func play_again() -> void:
	start_round()


func return_to_title() -> void:
	round_active = false
	last_winner = ""
	_clear_disconnect_pause()
	get_tree().paused = false
	_show_title()


func finish_round(winner: String) -> void:
	if not round_active:
		return
	round_active = false
	last_winner = winner
	_clear_disconnect_pause()
	get_tree().paused = false
	call_deferred("_show_result")


func notify_joy_connection(device: int, connected: bool) -> void:
	_on_joy_connection_changed(device, connected)


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected:
		if disconnect_paused and device == disconnected_device:
			_clear_disconnect_pause()
			get_tree().paused = false
		return

	if not round_active:
		if device == player_device or device == director_device:
			clear_device(device)
		return

	if device != player_device and device != director_device:
		return

	disconnect_paused = true
	disconnected_device = device
	disconnected_role = "Champion" if device == player_device else "Overlord"
	get_tree().paused = true
	disconnect_pause_changed.emit(true)


func current_screen() -> Node:
	var root := get_tree().get_first_node_in_group("game_root")
	if root == null:
		return get_tree().current_scene
	return root.current_screen


func _game_root() -> Node:
	return get_tree().get_first_node_in_group("game_root")


func _show_title() -> void:
	var root := _game_root()
	if root != null and root.has_method("show_title"):
		root.show_title()
	else:
		get_tree().change_scene_to_file("res://scenes/title.tscn")


func _show_arena() -> void:
	var root := _game_root()
	if root != null and root.has_method("show_arena"):
		root.show_arena()
	else:
		get_tree().change_scene_to_file("res://scenes/arena.tscn")


func _show_result() -> void:
	var root := _game_root()
	if root != null and root.has_method("show_result"):
		root.show_result()
	else:
		get_tree().change_scene_to_file("res://scenes/result.tscn")


func _clear_disconnect_pause() -> void:
	var was_paused := disconnect_paused
	disconnect_paused = false
	disconnected_device = -1
	disconnected_role = ""
	if was_paused:
		disconnect_pause_changed.emit(false)
