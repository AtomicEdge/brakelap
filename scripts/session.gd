extends Node

## Cross-scene match state: assigned controllers, winner, disconnect pause.

signal roles_changed
signal disconnect_pause_changed(paused: bool)
signal match_mode_changed(mode: String)

const MODE_SINGLE := "single"
const MODE_FIVE := "five"

var player_device: int = -1
var director_device: int = -1
var player1_device: int = -1
var player2_device: int = -1
var last_winner: String = ""
var round_active: bool = false
var disconnect_paused: bool = false
var match_paused: bool = false
var controls_from_pause: bool = false
var pause_input_lock: int = 0
var quit_mock: bool = false
var quit_requested: bool = false
var disconnected_device: int = -1
var disconnected_role: String = ""
var last_floor_kind: String = ""
var current_floor_kind: String = ""
var forced_floor_kind: String = ""
var last_wall_layout: String = ""
var current_wall_layout: String = ""
var forced_wall_layout: String = ""
var match_mode: String = MODE_FIVE
var match_round: int = 0
var player1_wins: int = 0
var player2_wins: int = 0
var match_over: bool = false
var match_winner_player: int = 0
var forced_champion_device: int = -1
var last_round_champion_player: int = 0
var last_round_overlord_player: int = 0
var round_winners: Array[int] = []
var last_round_begin_index: int = -1
var last_round_begin_path: String = ""
var decor_seed: int = 0
var forced_decor_seed: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func _process(_delta: float) -> void:
	if disconnect_paused and (PadInput.player_start_just_pressed() or PadInput.key_just_pressed(KEY_ESCAPE)):
		return_to_title()


func reset_roles() -> void:
	player_device = -1
	director_device = -1
	player1_device = -1
	player2_device = -1
	roles_changed.emit()


func both_roles_assigned() -> bool:
	if is_five_round():
		return player1_device != -1 and player2_device != -1 and player1_device != player2_device
	return player_device != -1 and director_device != -1 and player_device != director_device


func is_five_round() -> bool:
	return match_mode == MODE_FIVE


func set_match_mode(mode: String) -> void:
	var next := MODE_FIVE if mode == MODE_FIVE else MODE_SINGLE
	if match_mode == next:
		return
	match_mode = next
	reset_match_progress()
	reset_roles()
	match_mode_changed.emit(match_mode)


func cycle_match_mode(step: int = 1) -> void:
	if step == 0:
		return
	set_match_mode(MODE_SINGLE if is_five_round() else MODE_FIVE)


func match_mode_label() -> String:
	return "5-Round Match" if is_five_round() else "Single Round"


func reset_match_progress() -> void:
	match_round = 0
	player1_wins = 0
	player2_wins = 0
	match_over = false
	match_winner_player = 0
	last_round_champion_player = 0
	last_round_overlord_player = 0
	round_winners.clear()


func device_label(device: int) -> String:
	if device == GameConfig.KEYBOARD_PLAYER_DEVICE or device == GameConfig.KEYBOARD_DIRECTOR_DEVICE:
		return "Keyboard"
	if device < 0:
		return "Waiting…"
	var pad_name := Input.get_joy_name(device)
	if pad_name.is_empty():
		return "Controller %d" % device
	return "%s  (device %d)" % [pad_name, device]


func player_number_for(device: int) -> int:
	if device == player1_device:
		return 1
	if device == player2_device:
		return 2
	return 0


func role_of(device: int) -> String:
	if device == player_device:
		return "player"
	if device == director_device:
		return "director"
	return ""


func join_five_round_player(device: int) -> void:
	if not is_five_round():
		return
	if device == player1_device or device == player2_device:
		return
	_note_join(device)
	roles_changed.emit()


func assign_player(device: int) -> void:
	if is_five_round():
		join_five_round_player(device)
		return
	if device == player_device:
		return
	if device == director_device:
		# Re-pick / swap: this pad wants Player. If someone else is Player, they trade.
		if player_device != -1:
			director_device = player_device
		else:
			director_device = -1
		player_device = device
		_note_join(device)
		roles_changed.emit()
		return
	player_device = device
	_note_join(device)
	roles_changed.emit()


func assign_director(device: int) -> void:
	if is_five_round():
		join_five_round_player(device)
		return
	if device == director_device:
		return
	if device == player_device:
		if director_device != -1:
			player_device = director_device
		else:
			player_device = -1
		director_device = device
		_note_join(device)
		roles_changed.emit()
		return
	director_device = device
	_note_join(device)
	roles_changed.emit()


func clear_device(device: int) -> void:
	var changed := false
	if player_device == device:
		player_device = -1
		changed = true
	if director_device == device:
		director_device = -1
		changed = true
	if player1_device == device:
		player1_device = player2_device
		player2_device = -1
		changed = true
	elif player2_device == device:
		player2_device = -1
		changed = true
	if changed:
		roles_changed.emit()


func pick_wall_layout() -> String:
	if forced_wall_layout in GameConfig.WALL_LAYOUTS:
		current_wall_layout = forced_wall_layout
		last_wall_layout = current_wall_layout
		WallLayout.set_layout(current_wall_layout)
		return current_wall_layout
	var choices: Array[String] = []
	for kind in GameConfig.WALL_LAYOUTS:
		if kind != last_wall_layout:
			choices.append(kind)
	if choices.is_empty():
		choices.append("pillars")
	current_wall_layout = choices[randi() % choices.size()]
	last_wall_layout = current_wall_layout
	WallLayout.set_layout(current_wall_layout)
	return current_wall_layout


func pick_decor_seed() -> int:
	if forced_decor_seed != 0:
		decor_seed = forced_decor_seed
	else:
		decor_seed = randi()
		if decor_seed == 0:
			decor_seed = 1
	return decor_seed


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
		choices.append("lava")
	current_floor_kind = choices[randi() % choices.size()]
	last_floor_kind = current_floor_kind
	return current_floor_kind


func start_match() -> void:
	if not both_roles_assigned():
		return
	reset_match_progress()
	start_round()


func start_round() -> void:
	if not both_roles_assigned() and not (player1_device != -1 and player2_device != -1):
		return
	if is_five_round():
		if match_over:
			reset_match_progress()
		match_round += 1
		_assign_round_roles()
	last_winner = ""
	round_active = true
	_clear_disconnect_pause()
	get_tree().paused = false
	pick_decor_seed()
	_show_arena()


func play_again() -> void:
	if is_five_round() and not match_over and match_round > 0 and match_round < GameConfig.MATCH_ROUNDS:
		start_round()
		return
	start_match()


func return_to_title() -> void:
	round_active = false
	last_winner = ""
	reset_match_progress()
	_clear_disconnect_pause()
	match_paused = false
	controls_from_pause = false
	get_tree().paused = false
	_restore_match_audio()
	_show_title()


func request_app_quit() -> void:
	quit_requested = true
	if quit_mock:
		return
	get_tree().quit()


func set_match_paused(paused: bool) -> void:
	if disconnect_paused:
		return
	match_paused = paused
	get_tree().paused = paused
	if paused:
		_duck_match_audio()
	else:
		_restore_match_audio()


func _duck_match_audio() -> void:
	AudioServer.set_bus_volume_db(0, -12.0)
	if MatchMusic.has_method("duck_for_pause"):
		MatchMusic.duck_for_pause()


func _restore_match_audio() -> void:
	AudioServer.set_bus_volume_db(0, 0.0)
	if MatchMusic.has_method("restore_from_pause"):
		MatchMusic.restore_from_pause()


func finish_round(winner: String) -> void:
	if not round_active:
		return
	round_active = false
	last_winner = winner
	if is_five_round():
		_record_round_win(winner)
		if match_round >= GameConfig.MATCH_ROUNDS:
			match_over = true
			if player1_wins > player2_wins:
				match_winner_player = 1
			elif player2_wins > player1_wins:
				match_winner_player = 2
			else:
				match_winner_player = 0
	_clear_disconnect_pause()
	get_tree().paused = false
	# Every round, including five-round play, shows the slam presentation first.
	call_deferred("_show_result")


func round_banner_text() -> String:
	if not is_five_round():
		return "Champion  vs  Overlord"
	var champ := last_round_champion_player
	var over := last_round_overlord_player
	return "Round %d / %d    Player %d is Champion    Player %d is Overlord" % [
		match_round, GameConfig.MATCH_ROUNDS, champ, over
	]


func score_text() -> String:
	return "Player 1  %d    Player 2  %d" % [player1_wins, player2_wins]


func notify_joy_connection(device: int, connected: bool) -> void:
	_on_joy_connection_changed(device, connected)


func _note_join(device: int) -> void:
	if device < 0 and device != GameConfig.KEYBOARD_PLAYER_DEVICE and device != GameConfig.KEYBOARD_DIRECTOR_DEVICE:
		return
	if player1_device == device or player2_device == device:
		return
	if player1_device == -1:
		player1_device = device
	elif player2_device == -1:
		player2_device = device


func _assign_round_roles() -> void:
	if player1_device == -1 or player2_device == -1:
		player1_device = player_device
		player2_device = director_device
	var champion := player1_device
	if forced_champion_device == player1_device or forced_champion_device == player2_device:
		champion = forced_champion_device
	elif match_round <= 1:
		champion = player2_device if randi() % 2 == 0 else player1_device
	else:
		# Alternate every round after the opening 50/50 pick.
		champion = player2_device if last_round_champion_player == 1 else player1_device
	player_device = champion
	director_device = player2_device if champion == player1_device else player1_device
	last_round_champion_player = player_number_for(player_device)
	last_round_overlord_player = player_number_for(director_device)
	roles_changed.emit()


func _record_round_win(winner: String) -> void:
	var winning_device := player_device if winner == "player" else director_device
	var number := player_number_for(winning_device)
	if number == 1:
		player1_wins += 1
	elif number == 2:
		player2_wins += 1
	if number == 1 or number == 2:
		round_winners.append(number)


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected:
		if disconnect_paused and device == disconnected_device:
			_clear_disconnect_pause()
			get_tree().paused = false
		return

	if not round_active:
		if device == player_device or device == director_device or device == player1_device or device == player2_device:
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


func _show_between_rounds() -> void:
	var root := _game_root()
	if root != null and root.has_method("show_between_rounds"):
		root.show_between_rounds()
	else:
		_show_result()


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
