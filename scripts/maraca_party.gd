extends Node

## Owns the maraca dance, its music, and the Overlord surge that follows.
## Pause, win, loss, replay, and title all stop this node with the arena.

signal dance_started
signal dance_ended
signal surge_started
signal surge_ended

var dance_left: float = 0.0
var dance_elapsed: float = 0.0
var surge_left: float = 0.0
var resume_grace_left: float = 0.0
var cue_active := false

var _music: AudioStreamPlayer
var _shake: AudioStreamPlayer
var _surge_sfx: AudioStreamPlayer
var _surge_mana: float = -1.0


func _ready() -> void:
	add_to_group("maraca_party")
	_music = _make_player("Music", GameConfig.MARACA_MUSIC_DB, false)
	_shake = _make_player("Shake", GameConfig.MARACA_SHAKE_DB, true)
	_surge_sfx = _make_player("Surge", GameConfig.SURGE_SOUND_DB, false)
	_music.stream = load("res://assets/audio/maraca_fiesta.wav")
	_shake.stream = _looping_shake()
	_surge_sfx.stream = load("res://assets/audio/overlord_surge.wav")


func _process(delta: float) -> void:
	if dance_left > 0.0:
		dance_left = maxf(dance_left - delta, 0.0)
		dance_elapsed += delta
		cue_active = dance_left > 0.0 and dance_left <= GameConfig.MARACA_CUE_TIME
		_sync_shake_volume()
		if dance_left <= 0.0:
			_finish_dance()
	elif surge_left > 0.0:
		surge_left = maxf(surge_left - delta, 0.0)
		if surge_left <= 0.0:
			_end_surge()
	if resume_grace_left > 0.0:
		resume_grace_left = maxf(resume_grace_left - delta, 0.0)


func _exit_tree() -> void:
	stop_all()


func is_dancing() -> bool:
	return dance_left > 0.0


func is_surging() -> bool:
	return surge_left > 0.0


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


func surge_sound_playing() -> bool:
	return _surge_sfx != null and _surge_sfx.playing


func start_dance() -> void:
	# A new pickup never stacks. If a surge is running, the dance takes over
	# and only one fresh surge can follow this dance.
	if surge_left > 0.0:
		_end_surge()
	dance_left = GameConfig.MARACA_DURATION
	dance_elapsed = 0.0
	cue_active = false
	resume_grace_left = 0.0
	_restart_dance_audio()
	dance_started.emit()


func stop_all() -> void:
	var was_dance := dance_left > 0.0
	var was_surge := surge_left > 0.0
	dance_left = 0.0
	dance_elapsed = 0.0
	surge_left = 0.0
	resume_grace_left = 0.0
	cue_active = false
	_stop_dance_audio()
	if _surge_sfx != null:
		_surge_sfx.stop()
	_restore_surge_mana()
	if was_dance:
		dance_ended.emit()
	if was_surge:
		surge_ended.emit()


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
	_start_surge()


func _start_surge() -> void:
	surge_left = GameConfig.SURGE_DURATION
	var director := _director()
	if director != null:
		# Remember mana only. A later ultimate bar is a separate resource.
		_surge_mana = float(director.mana)
		if director.has_method("begin_surge"):
			director.begin_surge()
	if _surge_sfx != null:
		_surge_sfx.stop()
		_surge_sfx.play()
	surge_started.emit()


func _end_surge() -> void:
	if surge_left <= 0.0 and _surge_mana < 0.0:
		return
	surge_left = 0.0
	_restore_surge_mana()
	var director := _director()
	if director != null and director.has_method("end_surge"):
		director.end_surge()
	surge_ended.emit()


func _restore_surge_mana() -> void:
	if _surge_mana < 0.0:
		return
	var director := _director()
	if director != null:
		director.mana = _surge_mana
		if director.has_signal("mana_changed"):
			director.mana_changed.emit(director.mana, GameConfig.MANA_MAX)
	_surge_mana = -1.0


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


func _director() -> Node:
	var arena := get_parent()
	if arena != null and arena.has_node("Director"):
		return arena.get_node("Director")
	return null
