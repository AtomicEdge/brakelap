extends Control

## Win screen: the winner's token slams down, then the cheer and announcer follow.

const PRE_SLAM_DELAY := 0.52
const SLAM_TIME := 0.16
const SETTLE_TIME := 0.22
const ANNOUNCER_DELAY := 0.20
const SHAKE_TIME := 0.18
const TOKEN_SIZE := Vector2(430, 520)
const TOKEN_REST := Vector2(640, 292)

@onready var title_label: Label = $Title
@onready var detail_label: Label = $Detail
@onready var prompt_label: Label = $Prompt
@onready var token: TextureRect = $WinnerToken
@onready var dust: Control = $DustRing
@onready var thud_player: AudioStreamPlayer = $ThudPlayer
@onready var cheer_player: AudioStreamPlayer = $CheerPlayer
@onready var announcer_player: AudioStreamPlayer = $AnnouncerPlayer

var winner_role: String = "player"
var slam_started := false
var slam_impacted := false
var slam_settled := false
var thud_play_count := 0
var announcer_play_count := 0
var cheer_play_count := 0
var announcer_path := ""

var _elapsed := 0.0
var _shake_left := 0.0
var _dust_life := 0.0
var _audio_started := false
var _leaving := false
var _rest_position := Vector2.ZERO
var _announcer_started_at := -1.0


func _ready() -> void:
	_rest_position = position
	if Session.last_winner == "player":
		winner_role = "player"
		title_label.text = "Champion wins"
		detail_label.text = "All five objectives were collected."
		token.texture = load("res://assets/logos/champion_wins.png")
		announcer_path = "res://assets/audio/champion_wins.wav"
	else:
		winner_role = "director"
		title_label.text = "Overlord wins"
		detail_label.text = "The Champion ran out of lives."
		token.texture = load("res://assets/logos/overlord_wins.png")
		announcer_path = "res://assets/audio/overlord_wins.wav"
	if Session.is_five_round():
		var score := Session.score_text()
		if Session.match_over:
			if Session.match_winner_player == 1:
				detail_label.text = "Match over. Player 1 wins the 5-round match.  %s" % score
			elif Session.match_winner_player == 2:
				detail_label.text = "Match over. Player 2 wins the 5-round match.  %s" % score
			else:
				detail_label.text = "Match over.  %s" % score
		else:
			detail_label.text = "Round %d winner.  %s    Next round assigns new roles." % [Session.match_round, score]
	if Session.is_five_round():
		prompt_label.text = "continue          continue"
	else:
		prompt_label.text = "play again          title screen"
	var play_again := get_node_or_null("PlayAgainLabel") as Label
	var title_screen := get_node_or_null("TitleScreenLabel") as Label
	if play_again != null:
		play_again.text = "continue" if Session.is_five_round() else "play again"
	if title_screen != null:
		title_screen.text = "continue" if Session.is_five_round() else "title screen"
	thud_player.stream = load("res://assets/audio/token_thud.wav")
	cheer_player.stream = load("res://assets/audio/crowd_cheer.wav")
	announcer_player.stream = load(announcer_path)
	cheer_player.volume_db = -8.0
	announcer_player.volume_db = 0.0
	thud_player.volume_db = -1.0
	_place_token_start()
	detail_label.modulate.a = 0.0
	dust.visible = false


func _exit_tree() -> void:
	stop_presentation()


func _process(delta: float) -> void:
	if _leaving:
		return
	_elapsed += delta
	_update_slam()
	_update_shake(delta)
	_update_dust(delta)
	_update_audio()

	if Session.is_five_round():
		if _presentation_complete():
			_leave_to_between_rounds()
			return
		if PadInput.result_play_again_just_pressed() or PadInput.result_title_just_pressed():
			_leave_to_between_rounds()
		return

	if PadInput.result_play_again_just_pressed():
		_leave_to_replay()
	elif PadInput.result_title_just_pressed():
		_leave_to_title()


func winner_token_path() -> String:
	if token == null or token.texture == null:
		return ""
	return String(token.texture.resource_path)


func is_any_audio_playing() -> bool:
	return thud_player.playing or cheer_player.playing or announcer_player.playing


func stop_presentation() -> void:
	_leaving = true
	_shake_left = 0.0
	position = _rest_position
	_stop_audio()


func announcement_finished() -> bool:
	if _final_match_round():
		return slam_settled
	if announcer_play_count < 1 or _announcer_started_at < 0.0:
		return false
	if announcer_player != null and announcer_player.playing:
		return false
	var length := 0.0
	if announcer_player != null and announcer_player.stream != null:
		length = announcer_player.stream.get_length()
	return _elapsed >= _announcer_started_at + maxf(length, 0.05)


func _final_match_round() -> bool:
	return Session.is_five_round() and Session.match_over


func _presentation_complete() -> bool:
	return slam_settled and announcement_finished()


func _leave_to_between_rounds() -> void:
	stop_presentation()
	var root := get_tree().get_first_node_in_group("game_root")
	if Session.is_five_round() and Session.match_over and root != null and root.has_method("show_match_win"):
		root.show_match_win()
	elif root != null and root.has_method("show_between_rounds"):
		root.show_between_rounds()
	else:
		Session.play_again()


func _leave_to_replay() -> void:
	stop_presentation()
	Session.play_again()


func _leave_to_title() -> void:
	stop_presentation()
	Session.return_to_title()


func _place_token_start() -> void:
	token.size = TOKEN_SIZE
	token.pivot_offset = TOKEN_SIZE * 0.5
	token.position = Vector2(TOKEN_REST.x - TOKEN_SIZE.x * 0.5, -TOKEN_SIZE.y - 40.0)
	token.scale = Vector2(1.55, 1.55)
	token.rotation_degrees = -11.0
	token.modulate.a = 1.0


func _update_slam() -> void:
	if _elapsed < PRE_SLAM_DELAY:
		return
	slam_started = true
	var t := _elapsed - PRE_SLAM_DELAY
	var rest := Vector2(TOKEN_REST.x - TOKEN_SIZE.x * 0.5, TOKEN_REST.y - TOKEN_SIZE.y * 0.5)
	if t < SLAM_TIME:
		var u := clampf(t / SLAM_TIME, 0.0, 1.0)
		var ease_in := u * u * u
		var start := Vector2(TOKEN_REST.x - TOKEN_SIZE.x * 0.5, -TOKEN_SIZE.y - 40.0)
		token.position = start.lerp(rest, ease_in)
		token.scale = Vector2(1.55, 1.55).lerp(Vector2(1.08, 1.08), ease_in)
		token.rotation_degrees = lerpf(-11.0, -3.0, ease_in)
		return

	if not slam_impacted:
		_on_impact()

	var settle_t := t - SLAM_TIME
	if settle_t < SETTLE_TIME:
		var u := clampf(settle_t / SETTLE_TIME, 0.0, 1.0)
		# Hard squash, then a short rebound into the resting pose.
		var squash := sin(u * PI)
		token.position = rest + Vector2(0.0, 10.0 * (1.0 - u))
		token.scale = Vector2(1.0 + 0.16 * squash, 1.0 - 0.18 * squash)
		token.rotation_degrees = lerpf(-3.0, 0.0, u)
		detail_label.modulate.a = u
		return

	slam_settled = true
	token.position = rest
	token.scale = Vector2.ONE
	token.rotation_degrees = 0.0
	detail_label.modulate.a = 1.0


func _on_impact() -> void:
	slam_impacted = true
	_shake_left = SHAKE_TIME
	_dust_life = 0.28
	dust.visible = true
	dust.queue_redraw()
	if not _audio_started:
		_audio_started = true
		thud_player.play()
		thud_play_count += 1
		# The final round hands off to the match-winner splash, so the per-round
		# cheer and announcer stay quiet and cannot overlap that VO.
		if not _final_match_round():
			cheer_player.play()
			cheer_play_count += 1


func _update_audio() -> void:
	if _final_match_round():
		return
	if not slam_impacted or announcer_play_count > 0 or _leaving:
		return
	if _elapsed >= PRE_SLAM_DELAY + SLAM_TIME + ANNOUNCER_DELAY:
		announcer_player.play()
		announcer_play_count += 1
		_announcer_started_at = _elapsed


func _update_shake(delta: float) -> void:
	if _shake_left <= 0.0:
		position = _rest_position
		return
	_shake_left = maxf(_shake_left - delta, 0.0)
	var mag := 11.0 * (_shake_left / SHAKE_TIME)
	position = _rest_position + Vector2(randf_range(-mag, mag), randf_range(-mag, mag))
	if _shake_left <= 0.0:
		position = _rest_position


func _update_dust(delta: float) -> void:
	if _dust_life <= 0.0:
		dust.visible = false
		return
	_dust_life = maxf(_dust_life - delta, 0.0)
	dust.queue_redraw()
	if _dust_life <= 0.0:
		dust.visible = false


func _stop_audio() -> void:
	for player in [thud_player, cheer_player, announcer_player]:
		if player != null and player.playing:
			player.stop()
