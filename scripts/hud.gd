extends CanvasLayer

@onready var gems_label: Label = $Root/Gems
@onready var mana_label: Label = $Root/ManaLabel
@onready var mana_bar: ProgressBar = $Root/ManaBar
var _mana_blocks: Array[ColorRect] = []
var _mana_fills: Array[ColorRect] = []
@onready var powerup_label: Label = $Root/Powerup
@onready var powerup_back: ColorRect = $Root/PowerupBack
@onready var feedback_label: Label = $Root/Feedback
@onready var match_label: Label = $Root/MatchScore
@onready var ultimate_label: Label = $Root/UltimateLabel
@onready var ultimate_bar: ProgressBar = $Root/UltimateBar
@onready var ability_popup: Control = $Root/AbilityPopup
var _gem_slots: Array[Control] = []
var _gem_collected: int = 0
var _gem_pop_left: float = 0.0
var _gem_pop_index: int = -1
var _scoreboard: Control = null
var _score_p1: Label = null
var _score_p2: Label = null
var _score_p1_role: Label = null
var _score_p2_role: Label = null
var _score_p1_wins: Label = null
var _score_p2_wins: Label = null
var _score_dash: Label = null
var _score_lead: Label = null
var _score_pips: Array[Panel] = []
var _score_key: String = ""

var _feedback_left := 0.0
var _ultimate_ready := false


func _ready() -> void:
	follow_viewport_enabled = true
	_fit_design_root()
	mana_bar.visible = false


func _fit_design_root() -> void:
	var root := get_node_or_null("Root") as Control
	if root == null:
		return
	root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	root.position = Vector2.ZERO
	root.size = GameConfig.ARENA_SIZE
	_ensure_mana_blocks()
	_apply_bar_art()
	if not ResolutionSettings.resolution_changed.is_connected(_on_resolution_changed):
		ResolutionSettings.resolution_changed.connect(_on_resolution_changed)
	ultimate_bar.max_value = GameConfig.ULTIMATE_MAX
	ultimate_bar.value = 0.0
	feedback_label.text = ""
	set_ultimate(0.0, GameConfig.ULTIMATE_MAX, false)
	hide_ability_popup()
	_ensure_scoreboard()
	_ensure_gem_slots()
	refresh_scoreboard()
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
		gems_label.text = "GEMS"
	var next := clampi(collected, 0, maxi(total, GameConfig.OBJECTIVE_COUNT))
	if next > _gem_collected:
		_gem_pop_index = next - 1
		_gem_pop_left = GameConfig.HUD_GEM_POP
	_gem_collected = next
	_refresh_gem_slots()


func set_mana(mana: float, mana_max: float) -> void:
	_ensure_mana_blocks()
	var blocks := GameConfig.MANA_BLOCKS
	mana_label.text = "OVERLORD MANA"
	for i in range(blocks):
		var fill := clampf(mana - float(i), 0.0, 1.0)
		if i < _mana_fills.size():
			_mana_fills[i].size.x = 66.0 * fill
			_mana_fills[i].color = Color(0.294, 0.663, 0.961, 1.0) if fill >= 0.999 else Color(0.45, 0.76, 1.0, 0.95)
	if mana_max < 0.0:
		pass


func set_ultimate(value: float, maximum: float, ready: bool) -> void:
	ultimate_bar.max_value = maximum
	ultimate_bar.value = value
	_ultimate_ready = ready
	ultimate_label.text = "ULTIMATE"
	_ensure_ultimate_pct()
	var pct := 0 if maximum <= 0.0 else int(round(100.0 * value / maximum))
	if _ultimate_pct != null:
		_ultimate_pct.text = "READY" if ready else "%d%%" % pct
	if ready:
		ultimate_bar.modulate = Color(1.0, 0.95, 0.55, 1.0)
	else:
		ultimate_bar.modulate = Color.WHITE
		ultimate_label.modulate = Color.WHITE


func set_enemy_selection(_display_name: String, _cost: float, affordable: bool) -> void:
	set_overlord_spawns(GameConfig.MANA_MAX if affordable else 0.0)


func set_overlord_spawns(_mana: float) -> void:
	pass


var _ultimate_pct: Label = null
var _p1_box: Panel = null
var _p2_box: Panel = null


func _on_resolution_changed(_size: Vector2i) -> void:
	_apply_bar_art()


func _apply_bar_art() -> void:
	var art := get_node_or_null("Root/BarArt") as Control
	var bar := get_node_or_null("Root/Bar") as ColorRect
	var hi := ResolutionSettings.scale_factor() >= 1.5
	var tile_path := GameConfig.HUD_BAR_TEXTURE_2X if hi and ResourceLoader.exists(GameConfig.HUD_BAR_TEXTURE_2X) else GameConfig.HUD_BAR_TEXTURE
	if art != null and ResourceLoader.exists(tile_path):
		_rebuild_stone_tiles(art, load(tile_path))
		art.visible = true
		if bar != null:
			bar.visible = false
	elif bar != null:
		bar.visible = true
	_set_divider("Root/DividerLeft", GameConfig.HUD_DIVIDER_LEFT_2X if hi else GameConfig.HUD_DIVIDER_LEFT)
	_set_divider("Root/DividerRight", GameConfig.HUD_DIVIDER_RIGHT_2X if hi else GameConfig.HUD_DIVIDER_RIGHT)
	UiFonts.apply_heading(gems_label, 16)
	UiFonts.apply_heading(mana_label, 15)
	UiFonts.apply_heading(ultimate_label, 14)
	UiFonts.apply_heading(match_label, 16)
	UiFonts.apply_heading(powerup_label, 14)
	if powerup_label != null:
		powerup_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if gems_label != null:
		gems_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _rebuild_stone_tiles(host: Control, texture: Texture2D) -> void:
	while host.get_child_count() > 0:
		var child := host.get_child(0)
		host.remove_child(child)
		child.free()
	var tile_w := 512.0
	var x := 0.0
	var index := 0
	while x < 1280.0:
		var tile := TextureRect.new()
		tile.name = "StoneTile%d" % index
		tile.texture = texture
		tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tile.stretch_mode = TextureRect.STRETCH_SCALE
		tile.position = Vector2(x, 0.0)
		tile.size = Vector2(tile_w, 108.0)
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		host.add_child(tile)
		x += tile_w
		index += 1


func _set_divider(path: String, texture_path: String) -> void:
	var divider := get_node_or_null(path) as TextureRect
	if divider == null or not ResourceLoader.exists(texture_path):
		return
	divider.texture = load(texture_path)
	divider.visible = true


func _ensure_ultimate_pct() -> void:
	if _ultimate_pct != null:
		return
	var root := get_node_or_null("Root")
	if root == null:
		return
	_ultimate_pct = Label.new()
	_ultimate_pct.name = "UltimatePct"
	_ultimate_pct.position = Vector2(744.0, 50.0)
	_ultimate_pct.size = Vector2(80.0, 18.0)
	_ultimate_pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UiFonts.apply_heading(_ultimate_pct, 14)
	root.add_child(_ultimate_pct)


func set_match_score(_round_number: int, _player1_wins: int, _player2_wins: int) -> void:
	refresh_scoreboard()


func refresh_scoreboard() -> void:
	_ensure_scoreboard()
	if _scoreboard == null:
		return
	var five := Session.is_five_round()
	var round_number := Session.match_round if five else 0
	var p1_wins := Session.player1_wins if five else 0
	var p2_wins := Session.player2_wins if five else 0
	var p1_role := _role_for_player(1)
	var p2_role := _role_for_player(2)
	var winners := Session.round_winners.duplicate() if five else []
	var key := "%s|%d|%d|%d|%s|%s|%s" % [five, round_number, p1_wins, p2_wins, p1_role, p2_role, str(winners)]
	if key == _score_key:
		return
	_score_key = key
	_scoreboard.visible = true
	if match_label != null:
		match_label.visible = five and round_number > 0
		match_label.text = "ROUND %d / %d" % [round_number, GameConfig.MATCH_ROUNDS] if match_label.visible else ""
	_score_p1.text = "P1" if five or Session.player1_device != -1 else "Champion"
	_score_p2.text = "P2" if five or Session.player2_device != -1 else "Overlord"
	_score_p1_role.text = p1_role
	_score_p2_role.text = p2_role
	_fit_role(_score_p1_role)
	_fit_role(_score_p2_role)
	_score_p1_wins.visible = five
	_score_p2_wins.visible = five
	_score_dash.visible = five
	_score_lead.visible = five
	_score_p1_wins.text = str(p1_wins)
	_score_p2_wins.text = str(p2_wins)
	var p1_leads := five and p1_wins > p2_wins
	var p2_leads := five and p2_wins > p1_wins
	_paint_player(_score_p1, _score_p1_wins, p1_leads, GameConfig.HUD_P1_COLOR)
	_paint_player(_score_p2, _score_p2_wins, p2_leads, GameConfig.HUD_P2_COLOR)
	if not five:
		_score_lead.text = ""
	elif p1_wins == p2_wins:
		_score_lead.text = "TIED"
		_score_lead.add_theme_color_override("font_color", GameConfig.HUD_TIED_COLOR)
	elif p1_leads:
		_score_lead.text = "P1 LEADS"
		_score_lead.add_theme_color_override("font_color", GameConfig.HUD_LEAD_COLOR)
	else:
		_score_lead.text = "P2 LEADS"
		_score_lead.add_theme_color_override("font_color", GameConfig.HUD_LEAD_COLOR)
	for i in range(_score_pips.size()):
		var pip := _score_pips[i]
		pip.visible = five
		var winner := int(winners[i]) if i < winners.size() else 0
		var colour := GameConfig.HUD_PIP_EMPTY
		if winner == 1:
			colour = GameConfig.HUD_P1_COLOR
		elif winner == 2:
			colour = GameConfig.HUD_P2_COLOR
		var style := pip.get_theme_stylebox("panel") as StyleBoxFlat
		if style != null:
			style.bg_color = colour
			style.border_color = colour.lightened(0.18) if winner > 0 else Color(0.34, 0.38, 0.44, 0.9)


func set_powerup(seconds_left: float, _unused: float = 0.0) -> void:
	if seconds_left <= 0.0:
		powerup_label.text = "Power-up: none"
		powerup_label.modulate = Color(0.96, 0.97, 0.98, 1.0)
		if powerup_back != null:
			powerup_back.offset_right = 292.0
	else:
		powerup_label.text = "Power-up: Rapid fire  %.1fs" % seconds_left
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


func _ensure_scoreboard() -> void:
	if _scoreboard != null and is_instance_valid(_scoreboard):
		return
	var root := get_node_or_null("Root")
	if root == null:
		return
	_scoreboard = Control.new()
	_scoreboard.name = "Scoreboard"
	_scoreboard.position = Vector2(GameConfig.HUD_SCORE_LEFT, 0.0)
	_scoreboard.size = Vector2(GameConfig.HUD_SCORE_RIGHT - GameConfig.HUD_SCORE_LEFT, 108.0)
	_scoreboard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scoreboard.clip_contents = false
	root.add_child(_scoreboard)
	var box := GameConfig.HUD_PLAYER_BOX
	var board_w := _scoreboard.size.x
	_p1_box = _player_box("P1Box", Vector2(8.0, 22.0), box)
	_p2_box = _player_box("P2Box", Vector2(board_w - 8.0 - box.x, 22.0), box)
	_score_p1 = _score_label("P1Name", Vector2(14.0, 24.0), Vector2(box.x - 12.0, 26.0), 18, GameConfig.HUD_P1_COLOR)
	_score_p1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_p1_role = _score_label("P1Role", Vector2(14.0, 50.0), Vector2(box.x - 12.0, 24.0), 12, Color(0.886, 0.835, 0.741, 1.0))
	_score_p1_role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var p2_x := board_w - 8.0 - box.x
	_score_p2 = _score_label("P2Name", Vector2(p2_x + 6.0, 24.0), Vector2(box.x - 12.0, 26.0), 18, GameConfig.HUD_P2_COLOR)
	_score_p2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_p2_role = _score_label("P2Role", Vector2(p2_x + 6.0, 50.0), Vector2(box.x - 12.0, 24.0), 12, Color(0.886, 0.835, 0.741, 1.0))
	_score_p2_role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_p1_wins = _score_label("P1Wins", Vector2(128.0, 22.0), Vector2(48.0, 44.0), 32, Color(1.0, 0.878, 0.60, 1.0))
	_score_p1_wins.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_dash = _score_label("Dash", Vector2(176.0, 26.0), Vector2(48.0, 36.0), 26, Color(1.0, 0.878, 0.60, 1.0))
	_score_dash.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_dash.text = "–"
	_score_p2_wins = _score_label("P2Wins", Vector2(224.0, 22.0), Vector2(48.0, 44.0), 32, Color(1.0, 0.878, 0.60, 1.0))
	_score_p2_wins.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_lead = _score_label("Lead", Vector2(120.0, 68.0), Vector2(160.0, 16.0), 11, GameConfig.HUD_LEAD_COLOR)
	_score_lead.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pip_span := float(GameConfig.MATCH_ROUNDS) * GameConfig.HUD_SCORE_PIP + float(GameConfig.MATCH_ROUNDS - 1) * GameConfig.HUD_SCORE_PIP_GAP
	var pip_x := (_scoreboard.size.x - pip_span) * 0.5
	for i in range(GameConfig.MATCH_ROUNDS):
		var pip := Panel.new()
		pip.name = "Pip%d" % i
		pip.position = Vector2(pip_x + float(i) * (GameConfig.HUD_SCORE_PIP + GameConfig.HUD_SCORE_PIP_GAP), 88.0)
		pip.size = Vector2(GameConfig.HUD_SCORE_PIP, GameConfig.HUD_SCORE_PIP)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.bg_color = GameConfig.HUD_PIP_EMPTY
		style.border_color = Color(0.34, 0.38, 0.44, 0.9)
		style.set_border_width_all(1)
		style.set_corner_radius_all(int(GameConfig.HUD_SCORE_PIP * 0.5))
		pip.add_theme_stylebox_override("panel", style)
		_scoreboard.add_child(pip)
		_score_pips.append(pip)


func _player_box(node_name: String, pos: Vector2, size: Vector2) -> Panel:
	var panel := Panel.new()
	panel.name = node_name
	panel.position = pos
	panel.size = size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.14, 0.15, 0.17, 0.94)
	style.border_color = Color(0.42, 0.40, 0.36, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", style)
	_scoreboard.add_child(panel)
	return panel


func _score_label(node_name: String, pos: Vector2, size: Vector2, font_size: int, colour: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.position = pos
	label.size = size
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", UiFonts.cinzel())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	_scoreboard.add_child(label)
	label.size = size
	return label


func _role_for_player(player_number: int) -> String:
	if Session.is_five_round():
		if Session.last_round_champion_player == player_number:
			return "Champion"
		if Session.last_round_overlord_player == player_number:
			return "Overlord"
		var device := Session.player1_device if player_number == 1 else Session.player2_device
		if device != -1 and device == Session.player_device:
			return "Champion"
		if device != -1 and device == Session.director_device:
			return "Overlord"
		return ""
	if player_number == 1:
		return "Champion"
	return "Overlord"


func _paint_player(name_label: Label, wins_label: Label, leading: bool, base: Color) -> void:
	name_label.add_theme_color_override("font_color", base)
	wins_label.add_theme_color_override("font_color", Color(1.0, 0.878, 0.60, 1.0))
	var box := _p1_box if name_label == _score_p1 else _p2_box
	if box == null:
		return
	var style := box.get_theme_stylebox("panel") as StyleBoxFlat
	if style == null:
		return
	style.border_color = GameConfig.HUD_LEAD_COLOR if leading else base
	style.set_border_width_all(3 if leading else 2)
	style.bg_color = Color(0.22, 0.20, 0.14, 0.95) if leading else Color(0.14, 0.15, 0.17, 0.94)


func _fit_role(label: Label) -> void:
	if label == null:
		return
	var font := label.get_theme_font("font")
	var size := 12
	while size > 8:
		label.add_theme_font_size_override("font_size", size)
		if font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= label.size.x - 4.0:
			return
		size -= 1
	label.add_theme_font_size_override("font_size", 8)


func _ensure_gem_slots() -> void:
	if not _gem_slots.is_empty():
		return
	var root := get_node_or_null("Root")
	if root == null:
		return
	var texture: Texture2D = load(GameConfig.HUD_GEM_TEXTURE)
	var centres := [80.0, 148.0, 216.0, 284.0, 352.0]
	for i in range(GameConfig.OBJECTIVE_COUNT):
		var slot := Control.new()
		slot.name = "GemSlot%d" % i
		slot.position = Vector2(centres[i] - GameConfig.HUD_GEM_SLOT * 0.5, 51.0 - GameConfig.HUD_GEM_SLOT * 0.5)
		slot.size = Vector2(GameConfig.HUD_GEM_SLOT, GameConfig.HUD_GEM_SLOT)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.pivot_offset = slot.size * 0.5
		slot.clip_contents = true
		root.add_child(slot)
		var ring := Panel.new()
		ring.name = "Ring"
		ring.position = Vector2.ZERO
		ring.size = slot.size
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ring_style := StyleBoxFlat.new()
		ring_style.bg_color = Color(0.08, 0.08, 0.09, 0.96)
		ring_style.border_color = Color(0.28, 0.26, 0.22, 1.0)
		ring_style.set_border_width_all(2)
		ring_style.set_corner_radius_all(int(GameConfig.HUD_GEM_SLOT * 0.5))
		ring.add_theme_stylebox_override("panel", ring_style)
		slot.add_child(ring)
		var ghost := _gem_icon(texture, Vector2(4.0, 4.0), GameConfig.HUD_GEM_SLOT - 8.0)
		ghost.name = "Ghost"
		ghost.modulate = Color(0.62, 0.64, 0.68, 0.0)
		slot.add_child(ghost)
		var gem := _gem_icon(texture, Vector2(3.0, 3.0), GameConfig.HUD_GEM_SLOT - 6.0)
		gem.name = "Gem"
		gem.visible = false
		slot.add_child(gem)
		var glow := _gem_icon(texture, Vector2(1.0, 1.0), GameConfig.HUD_GEM_SLOT - 2.0)
		glow.name = "Glow"
		glow.modulate = Color(0.45, 0.78, 1.0, 0.38)
		glow.visible = false
		slot.add_child(glow)
		slot.move_child(glow, 1)
		_gem_slots.append(slot)
	_refresh_gem_slots()


func _gem_icon(texture: Texture2D, pos: Vector2, side: float) -> TextureRect:
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = texture
	icon.position = pos
	icon.size = Vector2(side, side)
	icon.custom_minimum_size = Vector2(side, side)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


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
		back.position = Vector2(456.0 + float(i) * 72.0, 26.0)
		back.size = Vector2(66.0, 20.0)
		back.color = Color(0.07, 0.09, 0.12, 1.0)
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


