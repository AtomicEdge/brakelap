extends CanvasLayer

@onready var lives_label: Label = $Root/Lives
@onready var objectives_label: Label = $Root/Objectives
@onready var mana_label: Label = $Root/ManaLabel
@onready var mana_bar: ProgressBar = $Root/ManaBar
@onready var enemy_label: Label = $Root/Enemy
@onready var powerup_label: Label = $Root/Powerup
@onready var powerup_back: ColorRect = $Root/PowerupBack
@onready var surge_label: Label = $Root/Surge
@onready var feedback_label: Label = $Root/Feedback
@onready var mana_fill: StyleBoxFlat = mana_bar.get_theme_stylebox("fill") as StyleBoxFlat
@onready var mana_icon_lb: TextureRect = $Root/LbIcon
@onready var mana_icon_rb: TextureRect = $Root/RbIcon
@onready var ultimate_label: Label = $Root/UltimateLabel
@onready var ultimate_bar: ProgressBar = $Root/UltimateBar
@onready var ability_popup: Control = $Root/AbilityPopup

var _feedback_left := 0.0
var _ultimate_ready := false


func _ready() -> void:
	follow_viewport_enabled = true
	mana_bar.max_value = GameConfig.MANA_MAX
	mana_bar.value = GameConfig.MANA_START
	ultimate_bar.max_value = GameConfig.ULTIMATE_MAX
	ultimate_bar.value = 0.0
	feedback_label.text = ""
	if surge_label != null:
		surge_label.text = ""
		surge_label.visible = false
	_load_icons()
	set_ultimate(0.0, GameConfig.ULTIMATE_MAX, false)
	hide_ability_popup()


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
	mana_bar.max_value = mana_max
	mana_bar.value = mana
	mana_label.text = "Overlord mana  %d / %d" % [int(round(mana)), int(round(mana_max))]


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


func set_enemy_selection(display_name: String, cost: float, affordable: bool, free: bool = false) -> void:
	if free:
		enemy_label.text = "Spawn  %s   free" % display_name
	else:
		enemy_label.text = "Spawn  %s   cost %d" % [display_name, int(round(cost))]
	enemy_label.modulate = Color(0.95, 0.95, 0.92, 1.0) if affordable else Color(1.0, 0.45, 0.4, 1.0)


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


func set_surge(seconds_left: float) -> void:
	var active := seconds_left > 0.0
	if surge_label != null:
		surge_label.visible = active
		surge_label.text = "OVERLORD SURGE  %.1fs" % seconds_left if active else ""
	if mana_fill != null:
		mana_fill.bg_color = Color(0.78, 0.18, 0.52, 1.0) if active else Color(0.35, 0.72, 0.98, 1.0)
	mana_bar.modulate = Color(1.0, 0.72, 0.92, 1.0) if active else Color.WHITE
	if active:
		mana_label.modulate = Color(1.0, 0.55, 0.78, 1.0)
		enemy_label.modulate = Color(1.0, 0.62, 0.82, 1.0)
	else:
		mana_label.modulate = Color.WHITE


func show_ability_popup() -> void:
	if ability_popup != null and ability_popup.has_method("show_popup"):
		ability_popup.show_popup()


func hide_ability_popup() -> void:
	if ability_popup != null and ability_popup.has_method("hide_popup"):
		ability_popup.hide_popup()


func set_ability_availability(freeze_ok: bool, lightning_ok: bool) -> void:
	if ability_popup != null and ability_popup.has_method("set_availability"):
		ability_popup.set_availability(freeze_ok, lightning_ok)
	if ability_popup != null:
		var freeze_label: Label = ability_popup.get_node_or_null("FreezeLabel")
		var lightning_label: Label = ability_popup.get_node_or_null("LightningLabel")
		if freeze_label != null:
			freeze_label.text = "Freeze" if freeze_ok else "Wait"
		if lightning_label != null:
			lightning_label.text = "Lightning" if lightning_ok else "No foes"


func flash_fail(reason: String) -> void:
	feedback_label.text = reason
	feedback_label.modulate = Color(1.0, 0.4, 0.35, 1.0)
	_feedback_left = GameConfig.MANA_FAIL_FEEDBACK_TIME
	mana_bar.modulate = Color(1.0, 0.45, 0.4, 1.0)
	get_tree().create_timer(GameConfig.MANA_FAIL_FEEDBACK_TIME).timeout.connect(
		func() -> void:
			if is_instance_valid(mana_bar):
				mana_bar.modulate = Color.WHITE
	)


func flash_ability(reason: String) -> void:
	feedback_label.text = reason
	feedback_label.modulate = Color(1.0, 0.72, 0.4, 1.0)
	_feedback_left = GameConfig.MANA_FAIL_FEEDBACK_TIME


func _load_icons() -> void:
	var lb := load("res://assets/input_prompts/xbox/xbox_lb.png")
	var rb := load("res://assets/input_prompts/xbox/xbox_rb.png")
	if lb:
		mana_icon_lb.texture = lb
	if rb:
		mana_icon_rb.texture = rb
