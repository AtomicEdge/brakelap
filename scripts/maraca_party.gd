extends Node

## Owns the maraca dance and its music.
## Pause, win, loss, replay, and title all stop this node with the arena.

signal dance_started
signal dance_ended

var dance_left: float = 0.0
var dance_elapsed: float = 0.0
var resume_grace_left: float = 0.0
var cue_active := false

var _music: AudioStreamPlayer
var _shake: AudioStreamPlayer


func _ready() -> void:
	add_to_group("maraca_party")
	_music = _make_player("Music", GameConfig.MARACA_MUSIC_DB, false)
	_shake = _make_player("Shake", GameConfig.MARACA_SHAKE_DB, true)
	_music.stream = load("res://assets/audio/maraca_fiesta.wav")
	_shake.stream = _looping_shake()


func _process(delta: float) -> void:
	if dance_left > 0.0:
		dance_left = maxf(dance_left - delta, 0.0)
		dance_elapsed += delta
		cue_active = dance_left > 0.0 and dance_left <= GameConfig.MARACA_CUE_TIME
		_sync_shake_volume()
		if dance_left <= 0.0:
			_finish_dance()
	if resume_grace_left > 0.0:
		resume_grace_left = maxf(resume_grace_left - delta, 0.0)


func _exit_tree() -> void:
	stop_all()


func is_dancing() -> bool:
	return dance_left > 0.0


func blocks_contact() -> bool:
	return is_dancing() or resume_grace_left > 0.0


func beat_phase() -> float:
	var t := dance_elapsed
	if _music != null and _music.playing:
		t = _music.get_playback_position()
	return t / (60.0 / GameConfig.MARACA_BPM)


func dance_step() -> int:
	return int(floor(beat_phase())) % 8


func music_playing() -> bool:
	return _music != null and _music.playing


func shake_playing() -> bool:
	return _shake != null and _shake.playing


func start_dance() -> void:
	# A new pickup never stacks. Restarting the dance does not change spawn rules.
	dance_left = GameConfig.MARACA_DURATION
	dance_elapsed = 0.0
	cue_active = false
	resume_grace_left = 0.0
	_restart_dance_audio()
	dance_started.emit()


func stop_all() -> void:
	var was_dance := dance_left > 0.0
	dance_left = 0.0
	dance_elapsed = 0.0
	resume_grace_left = 0.0
	cue_active = false
	_stop_dance_audio()
	if was_dance:
		dance_ended.emit()


func apply_dance_ending() -> void:
	# Single switch for what happens to enemies when the dance ends.
	match GameConfig.MARACA_END_MODE:
		"resume":
			resume_grace_left = GameConfig.MARACA_RESUME_GRACE
		_:
			resume_grace_left = GameConfig.MARACA_RESUME_GRACE


func _finish_dance() -> void:
	dance_left = 0.0
	cue_active = false
	_stop_dance_audio()
	apply_dance_ending()
	dance_ended.emit()


func _restart_dance_audio() -> void:
	_stop_dance_audio()
	if _music != null:
		_music.play()
	if _shake != null:
		_shake.play()


func _stop_dance_audio() -> void:
	if _music != null:
		_music.stop()
	if _shake != null:
		_shake.stop()


func _sync_shake_volume() -> void:
	if _shake == null:
		return
	# Soften the shake during the ending cue so the flourish reads clearly.
	if cue_active:
		_shake.volume_db = GameConfig.MARACA_SHAKE_DB - 6.0
	else:
		_shake.volume_db = GameConfig.MARACA_SHAKE_DB


func _make_player(node_name: String, volume_db: float, _loop: bool) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.volume_db = volume_db
	player.bus = "Master"
	add_child(player)
	return player


func _looping_shake() -> AudioStream:
	var stream := load("res://assets/audio/maraca_shake.wav")
	if stream is AudioStreamWAV:
		var wav := (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = wav.data.size() / 2
		return wav
	return stream
