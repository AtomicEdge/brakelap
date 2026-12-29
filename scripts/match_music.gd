extends Node

## Quiet looping match music for arena play.
## Lives on an autoload so fades still finish after the finished arena is kept
## under the result screen with processing disabled.

var play_count: int = 0
var saved_position: float = 0.0

var _player: AudioStreamPlayer = null
var _fade_left := 0.0
var _fade_from_db := 0.0
var _fade_to_db := 0.0
var _stop_after_fade := false
var _round_open := false
var _dance_holding := false
var _held_for_dance := false
var _paused_for_disconnect := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_player()
	if not Session.disconnect_pause_changed.is_connected(_on_disconnect_pause_changed):
		Session.disconnect_pause_changed.connect(_on_disconnect_pause_changed)


func _process(delta: float) -> void:
	if _paused_for_disconnect:
		return
	_capture_position()
	if _fade_left <= 0.0 or _player == null:
		return
	_fade_left = maxf(_fade_left - delta, 0.0)
	var duration := maxf(GameConfig.MATCH_MUSIC_FADE, 0.001)
	var u := 1.0 - (_fade_left / duration)
	_player.volume_db = lerpf(_fade_from_db, _fade_to_db, clampf(u, 0.0, 1.0))
	if _fade_left <= 0.0:
		_finish_fade()


func start_round() -> void:
	_ensure_player()
	_round_open = true
	_dance_holding = false
	_held_for_dance = false
	_paused_for_disconnect = Session.disconnect_paused
	_fade_left = 0.0
	_stop_after_fade = false
	_load_stream()
	var fresh := _should_start_fresh()
	if fresh:
		saved_position = 0.0
	_stop_extra_players()
	if _player.playing and not fresh:
		_player.volume_db = GameConfig.MATCH_MUSIC_DB
	else:
		if _player.playing:
			_player.stop()
		_player.volume_db = GameConfig.MATCH_MUSIC_DB
		_player.play(0.0 if fresh else saved_position)
		play_count += 1
	_player.stream_paused = _paused_for_disconnect


func fade_out_for_round_end() -> void:
	_round_open = false
	_dance_holding = false
	_held_for_dance = false
	_capture_position()
	if _player == null or not is_instance_valid(_player):
		return
	if not _player.playing and _fade_left <= 0.0:
		_player.volume_db = GameConfig.MATCH_MUSIC_DB
		return
	_begin_fade(-40.0, true)


func on_dance_started() -> void:
	if not _round_open:
		return
	_dance_holding = true
	_held_for_dance = true
	_capture_position()
	if _player == null or not is_instance_valid(_player) or not _player.playing:
		return
	_begin_fade(-40.0, true)


func on_dance_ended() -> void:
	if not _round_open or not Session.round_active:
		return
	var arena := _current_arena()
	if arena != null and bool(arena.get("round_over")):
		return
	if not _held_for_dance and not _dance_holding:
		return
	_dance_holding = false
	_held_for_dance = false
	_ensure_player()
	_load_stream()
	_stop_extra_players()
	_fade_left = 0.0
	_stop_after_fade = false
	if not _player.playing:
		_player.volume_db = -40.0
		_player.play(saved_position)
		play_count += 1
	_player.stream_paused = Session.disconnect_paused
	_paused_for_disconnect = Session.disconnect_paused
	_begin_fade(GameConfig.MATCH_MUSIC_DB, false)


func stop_for_title() -> void:
	_round_open = false
	_dance_holding = false
	_held_for_dance = false
	_paused_for_disconnect = false
	_fade_left = 0.0
	_stop_after_fade = false
	saved_position = 0.0
	_stop_extra_players()
	if _player != null and is_instance_valid(_player):
		if _player.playing:
			_player.stop()
		_player.stream_paused = false
		_player.volume_db = GameConfig.MATCH_MUSIC_DB


func is_playing() -> bool:
	return _player != null and is_instance_valid(_player) and _player.playing and not _player.stream_paused


func is_audible() -> bool:
	return is_playing() and _player.volume_db > -39.0


func is_fading() -> bool:
	return _fade_left > 0.0


func music_is_looping() -> bool:
	if _player == null or _player.stream == null:
		return false
	var stream := _player.stream
	if stream is AudioStreamMP3:
		return (stream as AudioStreamMP3).loop
	return false


func current_volume_db() -> float:
	if _player == null or not is_instance_valid(_player):
		return GameConfig.MATCH_MUSIC_DB
	return _player.volume_db


func playback_position() -> float:
	if is_playing():
		return _player.get_playback_position()
	return saved_position


func playing_player_count() -> int:
	var count := 0
	for node in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		if String(node.name) == "MatchMusicPlayer" and node.playing:
			count += 1
	return count


func player_node_count() -> int:
	var count := 0
	for node in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		if String(node.name) == "MatchMusicPlayer":
			count += 1
	return count


func _on_disconnect_pause_changed(paused: bool) -> void:
	_paused_for_disconnect = paused
	if _player == null or not is_instance_valid(_player):
		return
	if paused:
		_capture_position()
		_player.stream_paused = true
	else:
		_player.stream_paused = false


func _should_start_fresh() -> bool:
	if not Session.is_five_round():
		return true
	return Session.match_round <= 1


func _current_arena() -> Node:
	var screen := Session.current_screen()
	if screen != null and is_instance_valid(screen) and screen.is_in_group("arena"):
		return screen
	var root := get_tree().get_first_node_in_group("game_root")
	if root == null:
		return null
	var held: Node = root.get("held_arena")
	if held != null and is_instance_valid(held) and held.is_in_group("arena"):
		return held
	return null


func _begin_fade(to_db: float, stop_after: bool) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	_fade_from_db = _player.volume_db
	_fade_to_db = to_db
	_fade_left = GameConfig.MATCH_MUSIC_FADE
	_stop_after_fade = stop_after


func _finish_fade() -> void:
	_fade_left = 0.0
	if _player == null or not is_instance_valid(_player):
		return
	_player.volume_db = _fade_to_db
	if _stop_after_fade:
		_capture_position()
		if _player.playing:
			_player.stop()
		_player.volume_db = GameConfig.MATCH_MUSIC_DB
	_stop_after_fade = false


func _capture_position() -> void:
	if _player != null and is_instance_valid(_player) and _player.playing:
		saved_position = _player.get_playback_position()


func _load_stream() -> void:
	_ensure_player()
	var stream: AudioStream = load(GameConfig.MATCH_MUSIC_PATH)
	if stream == null:
		return
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	_player.stream = stream
	_player.volume_db = GameConfig.MATCH_MUSIC_DB


func _ensure_player() -> void:
	if _player != null and is_instance_valid(_player):
		return
	_player = AudioStreamPlayer.new()
	_player.name = "MatchMusicPlayer"
	_player.volume_db = GameConfig.MATCH_MUSIC_DB
	_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_player.bus = "Master"
	add_child(_player)


func _stop_extra_players() -> void:
	_ensure_player()
	for node in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		if node == _player:
			continue
		if String(node.name) == "MatchMusicPlayer" and node.playing:
			node.stop()
