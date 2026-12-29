extends CanvasLayer

@onready var lives_label: Label = $Root/Lives
@onready var objectives_label: Label = $Root/Objectives
@onready var mana_label: Label = $Root/ManaLabel
@onready var mana_bar: ProgressBar = $Root/ManaBar
var _mana_blocks: Array[ColorRect] = []
var _mana_fills: Array[ColorRect] = []
@onready var enemy_label: Label = $Root/Enemy
@onready var powerup_label: Label = $Root/Powerup
@onready var powerup_back: ColorRect = $Root/PowerupBack
@onready var feedback_label: Label = $Root/Feedback
@onready var match_label: Label = $Root/MatchScore
@onready var ultimate_label: Label = $Root/UltimateLabel
@onready var ultimate_bar: ProgressBar = $Root/UltimateBar
@onready var ability_popup: Control = $Root/AbilityPopup

var _feedback_left := 0.0
var _ultimate_ready := false


func _ready() -> void:
	follow_viewport_enabled = true
	mana_bar.visible = false
	_ensure_mana_blocks()
	ultimate_bar.max_value = GameConfig.ULTIMATE_MAX
	ultimate_bar.value = 0.0
	feedback_label.text = ""
	set_ultimate(0.0, GameConfig.ULTIMATE_MAX, false)
	hide_ability_popup()
	set_match_score(0, 0, 0)


func _process(delta: float) -> void:
	if _feedback_left > 0.0:
		_feedback_left = maxf(_feedback_left - delta, 0.0)
		if _feedback_left <= 0.0:
			feedback_label.text = ""
			feedback_label.modulate = Color.WHITE
	if _ultimate_ready:
		var pulse := 0.82 + 0.18 * sin(Time.get_ticks_msec() / 140.0)
		ultimate_bar.modulate = Color(1.0, pulse, 1.0, 1.0)
		ultimate_label.modulate = Color(1.0, 0.92, 0.55, 1.0)


func set_lives(lives: int) -> void:
	var hearts := ""
	for i in range(GameConfig.PLAYER_LIVES):
		hearts += "♥ " if i < lives else "♡ "
	lives_label.text = "Lives  %s" % hearts.strip_edges()


func set_objectives(collected: int, total: int) -> void:
	objectives_label.text = "Objectives  %d / %d" % [collected, total]


func set_mana(mana: float, mana_max: float) -> void:
	_ensure_mana_blocks()
	var blocks := GameConfig.MANA_BLOCKS
	mana_label.text = "Overlord mana"
	for i in range(blocks):
		var fill := clampf(mana - float(i), 0.0, 1.0)
		if i < _mana_fills.size():
			_mana_fills[i].size.x = 28.0 * fill
			_mana_fills[i].color = Color(0.35, 0.72, 0.98, 1.0) if fill >= 0.999 else Color(0.55, 0.82, 1.0, 0.95)
	if mana_max < 0.0:
		pass


func set_ultimate(value: float, maximum: float, ready: bool) -> void:
	ultimate_bar.max_value = maximum
	ultimate_bar.value = value
	_ultimate_ready = ready
	if ready:
		ultimate_label.text = "Overlord ultimate  READY"
		ultimate_bar.modulate = Color(1.0, 0.95, 0.55, 1.0)
	else:
		ultimate_label.text = "Overlord ultimate  %d / %d" % [int(round(value)), int(round(maximum))]
		ultimate_bar.modulate = Color.WHITE
		ultimate_label.modulate = Color.WHITE


func set_enemy_selection(_display_name: String, _cost: float, affordable: bool) -> void:
	set_overlord_spawns(GameConfig.MANA_MAX if affordable else 0.0)


func set_overlord_spawns(mana: float) -> void:
	var zombie_ok := mana + 0.001 >= GameConfig.GOBLIN_MANA_COST
	var robot_ok := mana + 0.001 >= GameConfig.TANK_MANA_COST
	var barrier_ok := mana + 0.001 >= GameConfig.BARRIER_MANA_COST
	enemy_label.text = "A Zombies  %d   B Robot  %d   X Wall  %d" % [
		int(GameConfig.GOBLIN_MANA_COST), int(GameConfig.TANK_MANA_COST), int(GameConfig.BARRIER_MANA_COST)
	]
	if zombie_ok or robot_ok or barrier_ok:
		enemy_label.modulate = Color(0.95, 0.95, 0.92, 1.0)
	else:
		enemy_label.modulate = Color(1.0, 0.45, 0.4, 1.0)


func set_match_score(round_number: int, player1_wins: int, player2_wins: int) -> void:
	if match_label == null:
		return
	if round_number <= 0:
		match_label.text = ""
		return
	match_label.text = "Round %d/%d   P1 %d  P2 %d" % [round_number, GameConfig.MATCH_ROUNDS, player1_wins, player2_wins]


func set_powerup(seconds_left: float, maraca_left: float = 0.0) -> void:
	var parts: PackedStringArray = []
	if seconds_left > 0.0:
		parts.append("Rapid fire  %.1fs" % seconds_left)
	if maraca_left > 0.0:
		parts.append("Maraca  %.1fs" % maraca_left)
	if parts.is_empty():
		powerup_label.text = "Power-up  none"
		powerup_label.modulate = Color(0.96, 0.97, 0.98, 1.0)
		if powerup_back != null:
			powerup_back.offset_right = 292.0
	else:
		powerup_label.text = "Power-up  %s" % "   ".join(parts)
		powerup_label.modulate = Color(1.0, 0.72, 0.86, 1.0) if maraca_left > 0.0 else Color(0.7, 0.94, 1.0, 1.0)
		if powerup_back != null:
			powerup_back.offset_right = 430.0 if parts.size() > 1 else 292.0


func show_ability_popup() -> void:
	if ability_popup != null and ability_popup.has_method("show_popup"):
		ability_popup.show_popup()


func hide_ability_popup() -> void:
	if ability_popup != null and ability_popup.has_method("hide_popup"):
		ability_popup.hide_popup()


func set_ability_availability(_freeze_ok: bool = true, _lightning_ok: bool = true) -> void:
	pass


func flash_fail(reason: String) -> void:
	feedback_label.text = reason
	feedback_label.modulate = Color(1.0, 0.4, 0.35, 1.0)
	_feedback_left = GameConfig.MANA_FAIL_FEEDBACK_TIME
	for block in _mana_blocks:
		block.modulate = Color(1.0, 0.45, 0.4, 1.0)
	get_tree().create_timer(GameConfig.MANA_FAIL_FEEDBACK_TIME).timeout.connect(
		func() -> void:
			for block in _mana_blocks:
				if is_instance_valid(block):
					block.modulate = Color.WHITE
	)


func flash_ability(reason: String) -> void:
	feedback_label.text = reason
	feedback_label.modulate = Color(1.0, 0.72, 0.4, 1.0)
	_feedback_left = GameConfig.MANA_FAIL_FEEDBACK_TIME


func _ensure_mana_blocks() -> void:
	if not _mana_blocks.is_empty():
		return
	var root := get_node_or_null("Root")
	if root == null:
		return
	for i in range(GameConfig.MANA_BLOCKS):
		var back := ColorRect.new()
		back.name = "ManaBlock%d" % i
		back.position = Vector2(360.0 + float(i) * 34.0, 36.0)
		back.size = Vector2(28.0, 18.0)
		back.color = Color(0.12, 0.16, 0.22, 1.0)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(back)
		var fill := ColorRect.new()
		fill.name = "Fill"
		fill.position = Vector2.ZERO
		fill.size = Vector2(0.0, 18.0)
		fill.color = Color(0.35, 0.72, 0.98, 1.0)
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.add_child(fill)
		_mana_blocks.append(back)
		_mana_fills.append(fill)


