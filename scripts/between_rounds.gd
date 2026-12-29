extends Control

## Five-round interstitial: stamped circles, next roles, and the match winner.

@onready var title_label: Label = $Title
@onready var detail_label: Label = $Detail
@onready var prompt_label: Label = $Prompt
@onready var stamps: Control = $StampLayer


func _ready() -> void:
	_refresh()


func _process(_delta: float) -> void:
	if PadInput.result_play_again_just_pressed():
		Session.play_again()
	elif PadInput.result_title_just_pressed():
		Session.return_to_title()


func _refresh() -> void:
	title_label.text = "5-Round Match"
	var lines: PackedStringArray = []
	lines.append(Session.score_text())
	if Session.match_over:
		if Session.match_winner_player == 1:
			lines.append("Player 1 wins the match")
		elif Session.match_winner_player == 2:
			lines.append("Player 2 wins the match")
		else:
			lines.append("The match is tied")
		prompt_label.text = "A  play again          B  title screen"
	else:
		var next_champ := 2 if Session.last_round_champion_player == 1 else 1
		var next_over := 1 if next_champ == 2 else 2
		lines.append("Next: Player %d is Champion, Player %d is Overlord" % [next_champ, next_over])
		prompt_label.text = "A  next round          B  title screen"
	detail_label.text = "\n".join(lines)
	if stamps != null:
		stamps.queue_redraw()
