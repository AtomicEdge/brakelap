extends CanvasLayer

@onready var gems_label: Label = $Root/Gems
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
var _pulse_icon: TextureRect = null
var _pulse_label: Label = null
var _gem_slots: Array[Control] = []
var _gem_collected: int = 0
var _gem_pop_left: float = 0.0
var _gem_pop_index: int = -1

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
	_ensure_pulse_indicator()
	_ensure_gem_slots()
	set_pulse_charge(true)
	set_objectives(0, GameConfig.OBJECTIVE_COUNT)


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
	_update_gem_pop(delta)


func set_lives(_lives: int) -> void:
	pass


func set_objectives(collected: int, total: int) -> void:
	_ensure_gem_slots()
	if gems_label != null:
		gems_label.text = "Gems"
	var next := clampi(collected, 0, maxi(total, GameConfig.OBJECTIVE_COUNT))
	if next > _gem_collected:
		_gem_pop_index = next - 1
		_gem_pop_left = GameConfig.HUD_GEM_POP
	_gem_collected = next
	_refresh_gem_slots()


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
	enemy_label.text = "A Zombies  %d   B Demon  %d" % [
		int(GameConfig.GOBLIN_MANA_COST), int(GameConfig.TANK_MANA_COST)
	]
	if zombie_ok or robot_ok:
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


func set_pulse_charge(available: bool) -> void:
	_ensure_pulse_indicator()
	if _pulse_icon == null or _pulse_label == null:
		return
	var keyboard := Session.player_device == GameConfig.KEYBOARD_PLAYER_DEVICE
	var path := "res://assets/input_prompts/keyboard/keyboard_q.png" if keyboard else "res://assets/input_prompts/xbox/xbox_button_b.png"
	if ResourceLoader.exists(path):
		_pulse_icon.texture = load(path)
	_pulse_label.text = "Pulse"
	if available:
		_pulse_icon.modulate = Color.WHITE
		_pulse_label.modulate = Color(1.0, 0.94, 0.72, 1.0)
	else:
		_pulse_icon.modulate = Color(0.45, 0.45, 0.48, 0.55)
		_pulse_label.modulate = Color(0.55, 0.55, 0.58, 0.7)


func set_powerup(seconds_left: float, _unused: float = 0.0) -> void:
	if seconds_left <= 0.0:
		powerup_label.text = "Power-up  none"
		powerup_label.modulate = Color(0.96, 0.97, 0.98, 1.0)
		if powerup_back != null:
			powerup_back.offset_right = 292.0
	else:
		powerup_label.text = "Power-up  Rapid fire  %.1fs" % seconds_left
		powerup_label.modulate = Color(0.7, 0.94, 1.0, 1.0)
		if powerup_back != null:
			powerup_back.offset_right = 292.0


func show_ability_popup() -> void:
	if ability_popup != null and ability_popup.has_method("show_popup"):
		ability_popup.show_popup()


func hide_ability_popup() -> void:
	if ability_popup != null and ability_popup.has_method("hide_popup"):
		ability_popup.hide_popup()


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


func _ensure_pulse_indicator() -> void:
	if _pulse_icon != null and is_instance_valid(_pulse_icon):
		return
	var root := get_node_or_null("Root")
	if root == null:
		return
	_pulse_icon = TextureRect.new()
	_pulse_icon.name = "PulseIcon"
	_pulse_icon.position = Vector2(214.0, 36.0)
	_pulse_icon.size = Vector2(22.0, 22.0)
	_pulse_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pulse_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pulse_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_pulse_icon)
	_pulse_label = Label.new()
	_pulse_label.name = "PulseLabel"
	_pulse_label.position = Vector2(238.0, 37.0)
	_pulse_label.size = Vector2(52.0, 22.0)
	_pulse_label.add_theme_font_size_override("font_size", 15)
	_pulse_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_pulse_label)


func _ensure_gem_slots() -> void:
	if not _gem_slots.is_empty():
		return
	var root := get_node_or_null("Root")
	if root == null:
		return
	var texture: Texture2D = load(GameConfig.HUD_GEM_TEXTURE)
	for i in range(GameConfig.OBJECTIVE_COUNT):
		var slot := Control.new()
		slot.name = "GemSlot%d" % i
		slot.position = Vector2(18.0 + float(i) * (GameConfig.HUD_GEM_SLOT + GameConfig.HUD_GEM_GAP), 34.0)
		slot.size = Vector2(GameConfig.HUD_GEM_SLOT, GameConfig.HUD_GEM_SLOT)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.pivot_offset = slot.size * 0.5
		root.add_child(slot)
		var ring := Panel.new()
		ring.name = "Ring"
		ring.position = Vector2.ZERO
		ring.size = slot.size
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ring_style := StyleBoxFlat.new()
		ring_style.bg_color = Color(0.10, 0.12, 0.16, 0.95)
		ring_style.border_color = Color(0.28, 0.32, 0.38, 0.9)
		ring_style.set_border_width_all(1)
		ring_style.set_corner_radius_all(int(GameConfig.HUD_GEM_SLOT * 0.5))
		ring.add_theme_stylebox_override("panel", ring_style)
		slot.add_child(ring)
		var ghost := TextureRect.new()
		ghost.name = "Ghost"
		ghost.texture = texture
		ghost.position = Vector2(4.0, 4.0)
		ghost.size = Vector2(GameConfig.HUD_GEM_SLOT - 8.0, GameConfig.HUD_GEM_SLOT - 8.0)
		ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ghost.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ghost.modulate = Color(0.62, 0.64, 0.68, 0.28)
		ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(ghost)
		var gem := TextureRect.new()
		gem.name = "Gem"
		gem.texture = texture
		gem.position = Vector2(3.0, 3.0)
		gem.size = Vector2(GameConfig.HUD_GEM_SLOT - 6.0, GameConfig.HUD_GEM_SLOT - 6.0)
		gem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		gem.visible = false
		gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(gem)
		var glow := TextureRect.new()
		glow.name = "Glow"
		glow.texture = texture
		glow.position = Vector2(1.0, 1.0)
		glow.size = Vector2(GameConfig.HUD_GEM_SLOT - 2.0, GameConfig.HUD_GEM_SLOT - 2.0)
		glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		glow.modulate = Color(0.45, 0.78, 1.0, 0.38)
		glow.visible = false
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(glow)
		slot.move_child(glow, 1)
		_gem_slots.append(slot)
	_refresh_gem_slots()


func _refresh_gem_slots() -> void:
	for i in range(_gem_slots.size()):
		var slot := _gem_slots[i]
		var filled := i < _gem_collected
		var ghost := slot.get_node_or_null("Ghost") as CanvasItem
		var gem := slot.get_node_or_null("Gem") as CanvasItem
		var glow := slot.get_node_or_null("Glow") as CanvasItem
		if ghost != null:
			ghost.visible = not filled
		if gem != null:
			gem.visible = filled
		if glow != null:
			glow.visible = filled
		if i != _gem_pop_index or _gem_pop_left <= 0.0:
			slot.scale = Vector2.ONE


func _update_gem_pop(delta: float) -> void:
	if _gem_pop_left <= 0.0 or _gem_pop_index < 0 or _gem_pop_index >= _gem_slots.size():
		return
	_gem_pop_left = maxf(_gem_pop_left - delta, 0.0)
	var slot := _gem_slots[_gem_pop_index]
	var u := 1.0 - (_gem_pop_left / maxf(GameConfig.HUD_GEM_POP, 0.001))
	var pop := 1.0 + 0.28 * sin(clampf(u, 0.0, 1.0) * PI)
	slot.scale = Vector2(pop, pop)
	if _gem_pop_left <= 0.0:
		slot.scale = Vector2.ONE
		_gem_pop_index = -1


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


