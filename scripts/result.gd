extends Control

@onready var title_label: Label = $Title
@onready var detail_label: Label = $Detail
@onready var prompt_label: Label = $Prompt


func _ready() -> void:
	if Session.last_winner == "player":
		title_label.text = "Player wins"
		detail_label.text = "All five objectives were collected."
	else:
		title_label.text = "Director wins"
		detail_label.text = "The Player ran out of lives."
	prompt_label.text = "A / Enter  —  play again          B / Esc  —  title screen"


func _process(_delta: float) -> void:
	if PadInput.result_play_again_just_pressed():
		Session.play_again()
	elif PadInput.result_title_just_pressed():
		Session.return_to_title()
