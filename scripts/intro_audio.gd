extends Node

## Title-screen audio. A random voice intro plays first, then the title track
## plays once. Leaving the title fades the music out so it never meets Begin.

const INTRO_CLIPS: PackedStringArray = [
	"res://assets/audio/intro_01.wav",
	"res://assets/audio/intro_02.wav",
	"res://assets/audio/intro_03.wav",
	"res://assets/audio/intro_04.wav",
]

var last_intro_index: int = -1
var last_intro_path: String = ""
var play_count: int = 0
var music_play_count: int = 0
var music_started_after_intro := false
var _player: AudioStreamPlayer = null
var _music: AudioStreamPlayer = null
var _played_startup := false
var _title_sequence := false
var _music_fade_left := 0.0
var _music_fade_from_db := 0.0


func _ready() -> void:
	_ensure_player()
	_ensure_music()
	if _player != null and not _player.finished.is_connected(_on_intro_finished):
		_player.finished.connect(_on_intro_finished)


func _process(delta: float) -> void:
	if _music_fade_left <= 0.0 or _music == null:
		return
	_music_fade_left = maxf(_music_fade_left - delta, 0.0)
	var u := 1.0 - (_music_fade_left / maxf(GameConfig.TITLE_MUSIC_FADE, 0.001))
	_music.volume_db = lerpf(_music_fade_from_db, -40.0, clampf(u, 0.0, 1.0))
	if _music_fade_left <= 0.0:
		_music.stop()
		_music.volume_db = GameConfig.TITLE_MUSIC_DB


func play_startup_intro() -> void:
	if _played_startup:
		return
	_played_startup = true
	play_title_intro()


func play_title_intro() -> void:
	_title_sequence = true
	music_started_after_intro = false
	_stop_music_now()
	play_intro()
	if not is_playing():
		_start_title_music()


func play_intro() -> void:
	_ensure_player()
	stop_intro()
	var index := _pick_index()
	last_intro_index = index
	last_intro_path = INTRO_CLIPS[index]
	var stream: AudioStream = load(last_intro_path)
	if stream == null:
		return
	_player.stream = stream
	_player.play()
	play_count += 1


func stop_intro() -> void:
	if _player != null and is_instance_valid(_player) and _player.playing:
		_player.stop()


func leave_title() -> void:
	_title_sequence = false
	stop_intro()
	fade_out_music()


func fade_out_music() -> void:
	if _music == null or not is_instance_valid(_music) or not _music.playing:
		_music_fade_left = 0.0
		return
	_music_fade_from_db = _music.volume_db
	_music_fade_left = GameConfig.TITLE_MUSIC_FADE


func is_playing() -> bool:
	return _player != null and is_instance_valid(_player) and _player.playing


func is_music_playing() -> bool:
	return _music != null and is_instance_valid(_music) and _music.playing


func music_is_looping() -> bool:
	if _music == null or _music.stream == null:
		return false
	var stream := _music.stream
	if stream is AudioStreamMP3:
		return (stream as AudioStreamMP3).loop
	return false


func _on_intro_finished() -> void:
	if not _title_sequence:
		return
	_start_title_music()


func _start_title_music() -> void:
	if not _title_sequence:
		return
	_ensure_music()
	var stream: AudioStream = load(GameConfig.TITLE_MUSIC_PATH)
	if stream == null:
		return
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = false
	_music.stream = stream
	_music.volume_db = GameConfig.TITLE_MUSIC_DB
	_music_fade_left = 0.0
	_music.play()
	music_play_count += 1
	music_started_after_intro = true


func _stop_music_now() -> void:
	_music_fade_left = 0.0
	if _music != null and is_instance_valid(_music) and _music.playing:
		_music.stop()
	if _music != null:
		_music.volume_db = GameConfig.TITLE_MUSIC_DB


func _pick_index() -> int:
	var count := INTRO_CLIPS.size()
	if count <= 0:
		return 0
	var index := randi() % count
	if count > 1 and index == last_intro_index:
		index = (index + 1 + randi() % (count - 1)) % count
	return index


func _ensure_player() -> void:
	if _player != null and is_instance_valid(_player):
		return
	_player = AudioStreamPlayer.new()
	_player.name = "IntroPlayer"
	add_child(_player)


func _ensure_music() -> void:
	if _music != null and is_instance_valid(_music):
		return
	_music = AudioStreamPlayer.new()
	_music.name = "TitleMusicPlayer"
	_music.volume_db = GameConfig.TITLE_MUSIC_DB
	add_child(_music)
