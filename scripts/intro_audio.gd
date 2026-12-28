extends Node

## Owner-recorded Maze of Mayhem introductions. One clip plays at launch and
## again when a new match begins. A new play always stops the previous clip.

const INTRO_CLIPS: PackedStringArray = [
	"res://assets/audio/intro_01.wav",
	"res://assets/audio/intro_02.wav",
	"res://assets/audio/intro_03.wav",
	"res://assets/audio/intro_04.wav",
]

var last_intro_index: int = -1
var last_intro_path: String = ""
var play_count: int = 0
var _player: AudioStreamPlayer = null
var _played_startup := false


func _ready() -> void:
	_ensure_player()


func play_startup_intro() -> void:
	if _played_startup:
		return
	_played_startup = true
	play_intro()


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


func is_playing() -> bool:
	return _player != null and is_instance_valid(_player) and _player.playing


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
