extends Control

## End-of-match splash for 5-round play. Per-round slam screens stay unchanged.
## Dungeon wall, tablet, and torch art drop in from assets/ui/dungeon/.

@onready var backdrop: Control = $DungeonBackdrop
@onready var title_label: Label = $Title
@onready var winner_label: Label = $Winner
@onready var score_label: Label = $Score
@onready var prompt_label: Label = $Prompt
@onready var voice_player: AudioStreamPlayer = $VoicePlayer
@onready var total_player: AudioStreamPlayer = $TotalVictoryPlayer
@onready var sting_player: AudioStreamPlayer = $StingPlayer

static var _last_voice_path := ""
static var _last_total_path := ""

var winner_player: int = 0
var voice_path: String = ""
var voice_play_count := 0
var total_victory_path: String = ""
var total_victory_play_count := 0
var sting_path: String = ""
var sting_play_count := 0
var audio_log: PackedStringArray = []
var sweep := false

var _hold := GameConfig.MATCH_WIN_HOLD
var _voice_delay_left := GameConfig.MATCH_WIN_VO_DELAY
var _voice_started := false
var _gap_left := -1.0
var _total_started := false
var _sting_started := false

var _elapsed := 0.0
var _leaving := false
var _fading := false
var _fade_left := 0.0
var _fade_from_db: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = GameConfig.ARENA_SIZE
	winner_player = Session.match_winner_player
	if winner_player != 1 and winner_player != 2:
		winner_player = 1 if Session.player1_wins >= Session.player2_wins else 2
	sweep = _is_sweep()
	_apply_copy()
	prompt_label.text = "A  Continue"
	UiFonts.apply_gold(title_label, 56, 8)
	UiFonts.apply_gold(winner_label, 28, 6)
	UiFonts.apply_gold(score_label, 34, 6)
	UiFonts.apply_gold(prompt_label, 22, 5)
	_fit_tablet_text()
	MatchMusic.fade_out_for_round_end()
	_connect_audio()
	if sweep:
		_voice_started = true
		_play_voice()
	else:
		_play_sting()
	pivot_offset = Vector2(640.0, 360.0)
	modulate.a = 0.0
	scale = Vector2(0.72, 0.72)


func _process(delta: float) -> void:
	if _leaving:
		return
	if _fading:
		_update_fade(delta)
		return
	_elapsed += delta
	if not sweep:
		_voice_delay_left = maxf(_voice_delay_left - delta, 0.0)
		if _voice_delay_left <= 0.0 and not _voice_started:
			_voice_started = true
			_play_voice()
	elif _gap_left >= 0.0 and not _total_started:
		_gap_left = maxf(_gap_left - delta, 0.0)
		if _gap_left <= 0.0:
			_total_started = true
			_play_total_victory()
	_update_intro()
	if _elapsed >= GameConfig.MATCH_WIN_INTRO + _hold and _sequence_finished():
		_finish_leave()
		return
	if _elapsed >= GameConfig.MATCH_WIN_INTRO and (
		PadInput.result_play_again_just_pressed() or PadInput.result_title_just_pressed()
	):
		_continue()


func stop_presentation() -> void:
	_leaving = true
	_fading = false
	_stop_player(voice_player)
	_stop_player(total_player)
	_stop_player(sting_player)


func tablet_text_rect() -> Rect2:
	if backdrop != null and backdrop.has_method("text_rect"):
		return backdrop.text_rect()
	return Rect2()


func splash_text_nodes() -> Array[Label]:
	var nodes: Array[Label] = [title_label, score_label, prompt_label]
	if winner_label != null and winner_label.visible:
		nodes.append(winner_label)
	return nodes


func wall_texture_path() -> String:
	if backdrop != null and backdrop.has_method("wall_texture_path"):
		return String(backdrop.wall_texture_path())
	return ""


func crest_texture_path() -> String:
	return wall_texture_path()


func _fit_tablet_text() -> void:
	var tablet := tablet_text_rect()
	var plate_scale := tablet.size.x / GameConfig.DUNGEON_VICTORY_TABLET_PLATE.size.x
	var pad_x := GameConfig.DUNGEON_TABLET_SIDE_PAD * plate_scale
	var pad_y := 16.0
	var inner := Rect2(
		tablet.position + Vector2(pad_x, pad_y),
		tablet.size - Vector2(pad_x * 2.0, pad_y * 2.0)
	)
	var y := inner.position.y
	if sweep:
		_place_label(title_label, inner, y, 78.0)
		_shrink_to_width(title_label, inner.size.x, 56, 28)
		y += 82.0
		_place_label(winner_label, inner, y, 36.0)
		y += 40.0
		_place_label(score_label, inner, y, 44.0)
		y += 52.0
	else:
		_place_label(title_label, inner, y + 18.0, 88.0)
		_shrink_to_width(title_label, inner.size.x, 56, 28)
		y += 118.0
		_place_label(score_label, inner, y, 48.0)
		y += 64.0
	_place_label(prompt_label, inner, inner.position.y + inner.size.y - 36.0, 32.0)


func _place_label(label: Label, inner: Rect2, y: float, height: float) -> void:
	if label == null:
		return
	label.position = Vector2(inner.position.x, y)
	label.size = Vector2(inner.size.x, height)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = false


func _shrink_to_width(label: Label, max_width: float, start_size: int, min_size: int) -> void:
	if label == null:
		return
	var font := label.get_theme_font("font")
	var size := start_size
	while size > min_size:
		label.add_theme_font_size_override("font_size", size)
		var width := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if width <= max_width:
			return
		size -= 2
	label.add_theme_font_size_override("font_size", min_size)


func _is_sweep() -> bool:
	var p1 := Session.player1_wins
	var p2 := Session.player2_wins
	return (p1 == 5 and p2 == 0) or (p1 == 0 and p2 == 5)


func _apply_copy() -> void:
	var p1 := Session.player1_wins
	var p2 := Session.player2_wins
	score_label.text = "%d – %d" % [p1, p2]
	if sweep:
		title_label.text = "TOTAL VICTORY"
		winner_label.text = "PLAYER %d" % winner_player
		winner_label.visible = true
	else:
		title_label.text = "PLAYER %d WINS" % winner_player
		winner_label.text = ""
		winner_label.visible = false


func _connect_audio() -> void:
	if voice_player != null and not voice_player.finished.is_connected(_on_voice_finished):
		voice_player.finished.connect(_on_voice_finished)
	if total_player != null and not total_player.finished.is_connected(_on_total_finished):
		total_player.finished.connect(_on_total_finished)
	if sting_player != null and not sting_player.finished.is_connected(_on_sting_finished):
		sting_player.finished.connect(_on_sting_finished)


func _play_sting() -> void:
	_sting_started = true
	sting_path = GameConfig.MATCH_WIN_STING
	if sting_player == null or not ResourceLoader.exists(sting_path):
		sting_path = ""
		return
	sting_player.stream = load(sting_path)
	sting_player.volume_db = 0.0
	sting_player.play()
	sting_play_count += 1
	audio_log.append("sting")


func _play_voice() -> void:
	var clips := GameConfig.MATCH_WIN_P1_CLIPS if winner_player == 1 else GameConfig.MATCH_WIN_P2_CLIPS
	voice_path = _pick_clip(clips, _last_voice_path)
	if voice_path == "":
		_on_voice_finished()
		return
	_last_voice_path = voice_path
	voice_player.stream = load(voice_path)
	voice_player.volume_db = 0.0
	voice_player.play()
	voice_play_count += 1
	audio_log.append("voice")


func _play_total_victory() -> void:
	total_victory_path = _pick_clip(GameConfig.TOTAL_VICTORY_CLIPS, _last_total_path)
	if total_victory_path == "":
		_on_total_finished()
		return
	_last_total_path = total_victory_path
	total_player.stream = load(total_victory_path)
	total_player.volume_db = 0.0
	total_player.play()
	total_victory_play_count += 1
	audio_log.append("total")


func _pick_clip(clips: PackedStringArray, last_path: String) -> String:
	var available: PackedStringArray = []
	for path in clips:
		if ResourceLoader.exists(path):
			available.append(path)
	if available.is_empty():
		return ""
	var choices: PackedStringArray = []
	for path in available:
		if path != last_path or available.size() == 1:
			choices.append(path)
	if choices.is_empty():
		choices = available
	return choices[randi() % choices.size()]


func _on_voice_finished() -> void:
	if _leaving or _fading or not sweep:
		return
	if _gap_left < 0.0 and not _total_started:
		_gap_left = GameConfig.TOTAL_VICTORY_GAP


func _on_total_finished() -> void:
	if _leaving or _fading or not sweep or _sting_started:
		return
	_play_sting()


func _on_sting_finished() -> void:
	pass


func _sequence_finished() -> bool:
	if not _voice_started:
		return false
	if voice_play_count > 0 and voice_player != null and voice_player.playing:
		return false
	if sweep:
		if not _total_started:
			return false
		if total_victory_play_count > 0 and total_player != null and total_player.playing:
			return false
		if not _sting_started:
			return false
	if sting_play_count > 0 and sting_player != null and sting_player.playing:
		return false
	if not sweep and not _sting_started:
		return false
	return true


func _update_intro() -> void:
	var u := clampf(_elapsed / maxf(GameConfig.MATCH_WIN_INTRO, 0.001), 0.0, 1.0)
	var punch := 1.0 + 0.10 * sin(u * PI)
	var settled := lerpf(0.72, 1.0, u)
	scale = Vector2.ONE * settled * punch
	modulate.a = u
	if u >= 1.0:
		scale = Vector2.ONE
		modulate.a = 1.0


func _continue() -> void:
	if _leaving or _fading:
		return
	if _any_audio_playing():
		_begin_fade()
		return
	_finish_leave()


func _any_audio_playing() -> bool:
	return _player_playing(voice_player) or _player_playing(total_player) or _player_playing(sting_player)


func _player_playing(player: AudioStreamPlayer) -> bool:
	return player != null and player.playing


func _begin_fade() -> void:
	_fading = true
	_fade_left = GameConfig.MATCH_WIN_STING_FADE
	_fade_from_db = {
		"voice": voice_player.volume_db if voice_player != null else 0.0,
		"total": total_player.volume_db if total_player != null else 0.0,
		"sting": sting_player.volume_db if sting_player != null else 0.0,
	}


func _update_fade(delta: float) -> void:
	_fade_left = maxf(_fade_left - delta, 0.0)
	var u := 1.0 - (_fade_left / maxf(GameConfig.MATCH_WIN_STING_FADE, 0.001))
	_fade_player(voice_player, float(_fade_from_db.get("voice", 0.0)), u)
	_fade_player(total_player, float(_fade_from_db.get("total", 0.0)), u)
	_fade_player(sting_player, float(_fade_from_db.get("sting", 0.0)), u)
	if _fade_left <= 0.0:
		_finish_leave()


func _fade_player(player: AudioStreamPlayer, from_db: float, u: float) -> void:
	if player != null and player.playing:
		player.volume_db = lerpf(from_db, -40.0, u)


func _stop_player(player: AudioStreamPlayer) -> void:
	if player != null and player.playing:
		player.stop()


func _finish_leave() -> void:
	if _leaving:
		return
	stop_presentation()
	var root := get_tree().get_first_node_in_group("game_root")
	if root != null and root.has_method("show_between_rounds"):
		root.show_between_rounds()
	else:
		Session.play_again()
