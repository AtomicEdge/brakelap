extends Node

## Generates many random pickup layouts and checks fairness plus edge bias.
## Run: godot --headless --path . res://tests/layout_test.tscn

const LAYOUT_COUNT := 400

var _failed := 0
var _passed := 0


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== Maze of Mayhem pickup layout tests ===")
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261223

	var total_pickups := 0
	var edge_pickups := 0
	var inner_pickups := 0
	var layouts_with_problem := 0
	var unique_signatures := {}

	for i in range(LAYOUT_COUNT):
		WallLayout.set_layout(GameConfig.WALL_LAYOUTS[i % GameConfig.WALL_LAYOUTS.size()])
		var layout: Dictionary = PickupPlacer.generate_round_layout(rng)
		var objectives: Array = layout.get("objectives", [])
		var powerup: Vector2 = layout.get("powerup", Vector2.ZERO)
		var problems := PickupPlacer.layout_problems(objectives, powerup)
		if not problems.is_empty():
			layouts_with_problem += 1
			if layouts_with_problem <= 5:
				print("FAIL  layout ", i, " ", ", ".join(problems))

		var signature := _signature(objectives, powerup)
		unique_signatures[signature] = true

		for item in objectives:
			total_pickups += 1
			if PickupPlacer.is_near_edge(item as Vector2):
				edge_pickups += 1
			else:
				inner_pickups += 1
		total_pickups += 1
		if PickupPlacer.is_near_edge(powerup):
			edge_pickups += 1
		else:
			inner_pickups += 1

	_check(layouts_with_problem == 0, "all %d layouts stay fair and playable" % LAYOUT_COUNT)
	_check(unique_signatures.size() > LAYOUT_COUNT * 0.9, "layouts vary from round to round")

	var edge_ratio := float(edge_pickups) / float(maxi(total_pickups, 1))
	var inner_ratio := float(inner_pickups) / float(maxi(total_pickups, 1))
	print("MEASURED  pickups=%d  edge=%d (%.1f%%)  inner=%d (%.1f%%)  edge_chance=%.2f" % [
		total_pickups,
		edge_pickups,
		edge_ratio * 100.0,
		inner_pickups,
		inner_ratio * 100.0,
		GameConfig.PICKUP_EDGE_CHANCE,
	])
	_check(is_equal_approx(GameConfig.PICKUP_INSET, 100.0), "pickup inset keeps gems off the screen edge")
	_check(is_equal_approx(GameConfig.PICKUP_EDGE_CHANCE, 0.30), "pickup edge chance is lowered")
	_check(edge_ratio >= 0.12, "pickups still use the arena edge sometimes")
	_check(inner_pickups > 0, "occasional pickups still land further in")
	var too_close := 0
	rng.seed = 20261223
	for i in range(LAYOUT_COUNT):
		WallLayout.set_layout(GameConfig.WALL_LAYOUTS[i % GameConfig.WALL_LAYOUTS.size()])
		var layout: Dictionary = PickupPlacer.generate_round_layout(rng)
		var points: Array = layout.get("objectives", []).duplicate()
		points.append(layout.get("powerup", Vector2.ZERO))
		for item in points:
			var pos := item as Vector2
			if pos.x < GameConfig.PICKUP_INSET or pos.x > GameConfig.ARENA_SIZE.x - GameConfig.PICKUP_INSET:
				too_close += 1
			elif pos.y > GameConfig.ARENA_SIZE.y - GameConfig.PICKUP_INSET:
				too_close += 1
	_check(too_close == 0, "pickups stay at least 100 px in from the screen edge")
	var far_count := 0
	var across_wall := 0
	rng.seed = 20261223
	for i in range(LAYOUT_COUNT):
		WallLayout.set_layout(GameConfig.WALL_LAYOUTS[i % GameConfig.WALL_LAYOUTS.size()])
		var layout: Dictionary = PickupPlacer.generate_round_layout(rng)
		for item in layout.get("objectives", []):
			var pos := item as Vector2
			if pos.distance_to(GameConfig.PLAYER_SPAWN) >= GameConfig.PICKUP_FAR_DISTANCE:
				far_count += 1
			if WallLayout.line_blocked(GameConfig.PLAYER_SPAWN, pos, 6.0):
				across_wall += 1
	var objective_total := LAYOUT_COUNT * GameConfig.OBJECTIVE_COUNT
	print("MEASURED  far=%d/%d  across_wall=%d/%d" % [far_count, objective_total, across_wall, objective_total])
	_check(float(far_count) / float(maxi(objective_total, 1)) >= 0.70, "most gems spawn far from the Champion start")
	_check(across_wall > 0, "some gems spawn across a wall from the Champion start")

	# A live round should expose the same rules on the spawned nodes.
	var game_root: Node = load("res://scenes/game_root.tscn").instantiate()
	get_tree().root.add_child(game_root)
	await get_tree().process_frame
	await get_tree().process_frame
	Session.reset_roles()
	Session.assign_player(0)
	Session.assign_director(1)
	Session.start_round()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame

	var live_objectives: Array[Vector2] = []
	for node in get_tree().get_nodes_in_group("objectives"):
		live_objectives.append((node as Node2D).global_position)
	var live_powerups := get_tree().get_nodes_in_group("powerups")
	_check(live_objectives.size() >= 1 and live_objectives.size() <= 2, "live round opens with one gem, or sometimes two")
	_check(live_powerups.size() == 1, "live round places a power-up")
	if live_powerups.size() == 1:
		var live_problems := _live_pickup_problems(live_objectives, (live_powerups[0] as Node2D).global_position)
		_check(live_problems.is_empty(), "live round layout obeys fairness rules")

	var first_signature := _signature(live_objectives, (live_powerups[0] as Node2D).global_position if live_powerups.size() == 1 else Vector2.ZERO)
	Session.play_again()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().physics_frame
	var replay_objectives: Array[Vector2] = []
	for node in get_tree().get_nodes_in_group("objectives"):
		replay_objectives.append((node as Node2D).global_position)
	var replay_powerups := get_tree().get_nodes_in_group("powerups")
	var replay_power := (replay_powerups[0] as Node2D).global_position if replay_powerups.size() == 1 else Vector2.ZERO
	var replay_signature := _signature(replay_objectives, replay_power)
	_check(replay_signature != first_signature, "replaying a round gives a fresh layout")
	if replay_powerups.size() == 1:
		_check(_live_pickup_problems(replay_objectives, replay_power).is_empty(), "replay layout obeys fairness rules")

	await _check_sprite_sizes()
	ResolutionSettings.set_resolution(Vector2i(1920, 1080), false)
	await get_tree().process_frame
	await get_tree().process_frame
	await _check_splash_text()
	await _check_title_text()
	await _check_controls_text()
	ResolutionSettings.set_resolution(Vector2i(1280, 720), false)

	print("=== Results: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _sprite_draw_size(sprite: Sprite2D) -> Vector2:
	if sprite == null or sprite.texture == null:
		return Vector2.ZERO
	return Vector2(sprite.texture.get_width(), sprite.texture.get_height()) * sprite.scale.abs()


func _check_sprite_sizes() -> void:
	var gem_limit := GameConfig.PICKUP_DRAW_SCALE * GameConfig.GEM_SOURCE_SIZE * 1.08
	for node in get_tree().get_nodes_in_group("objectives"):
		var sprite := (node as Node).get_node_or_null("Sprite") as Sprite2D
		var drawn := _sprite_draw_size(sprite)
		_check(drawn.x > 8.0 and drawn.x <= gem_limit and drawn.y <= gem_limit, "pickup gem stays near its previous on-screen size")
	for node in get_tree().get_nodes_in_group("powerups"):
		var sprite := (node as Node).get_node_or_null("Sprite") as Sprite2D
		var drawn := _sprite_draw_size(sprite)
		var orb_limit := GameConfig.POWERUP_DRAW_SCALE * GameConfig.POWERUP_SOURCE_SIZE * 1.08
		_check(drawn.x > 8.0 and drawn.x <= orb_limit and drawn.y <= orb_limit, "power-up orb stays near its previous on-screen size")
	var player := get_tree().get_first_node_in_group("player")
	var ankh := player.get_node_or_null("PulseAnkh/Sprite") as Sprite2D if player != null else null
	var ankh_size := _sprite_draw_size(ankh)
	_check(ankh_size.y > 8.0 and ankh_size.y <= GameConfig.PULSE_ANKH_HEIGHT + 0.5, "Pulse ankh stays about 18 px tall")
	var arena := Session.current_screen()
	var hud := arena.get_node_or_null("HUD/Root") if arena != null else null
	_check(hud != null and hud.get_node_or_null("GemSlot0") != null, "HUD gem slots exist for the size check")
	if hud != null:
		for i in range(GameConfig.OBJECTIVE_COUNT):
			var slot := hud.get_node_or_null("GemSlot%d" % i) as Control
			_check(slot != null and slot.size.x <= GameConfig.HUD_GEM_SLOT + 0.5 and slot.size.y <= GameConfig.HUD_GEM_SLOT + 0.5, "HUD gem slot %d stays inside its circle" % i)
			if slot == null:
				continue
			for child_name in ["Ghost", "Gem", "Glow"]:
				var icon := slot.get_node_or_null(child_name) as Control
				_check(icon != null and icon.size.x <= GameConfig.HUD_GEM_SLOT and icon.size.y <= GameConfig.HUD_GEM_SLOT, "HUD %s %d does not draw at texture size" % [child_name, i])
	var director := arena.get_node_or_null("Director") if arena != null else null
	if director != null:
		director.set("mana", GameConfig.MANA_MAX)
		director.call("try_spawn_type", "left", 1)
	var demon: Node = null
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.has_method("is_sitting_on_pickup"):
			demon = enemy
	var gem_node := get_tree().get_nodes_in_group("objectives")
	if demon != null and not gem_node.is_empty():
		(demon as Node2D).global_position = (gem_node[0] as Node2D).global_position
		if demon.has_method("_update_held_gem"):
			demon.call("_update_held_gem", true, false, 0, false)
		var held := demon.get_node_or_null("HeldGem") as Sprite2D
		var held_size := _sprite_draw_size(held)
		_check(held_size.y > 4.0 and held_size.y <= GameConfig.HELD_GEM_DRAW_HEIGHT + 0.5, "demon-carried gem stays about 15 px tall")
	else:
		_check(false, "demon-carried gem is available for the size check")
	_check(hud != null and hud.get_node_or_null("PulseIcon") == null and hud.get_node_or_null("PulseLabel") == null, "HUD no longer shows the Pulse prompt")
	Session.set_match_mode(Session.MODE_FIVE)
	Session.start_match()
	await get_tree().process_frame
	await get_tree().process_frame
	arena = Session.current_screen()
	hud = arena.get_node_or_null("HUD/Root") if arena != null else null
	var hud_script := arena.get_node_or_null("HUD") if arena != null else null
	if hud_script != null and hud_script.has_method("refresh_scoreboard"):
		hud_script.refresh_scoreboard()
	if hud != null:
		var board := hud.get_node_or_null("Scoreboard") as Control
		var bar := hud.get_node_or_null("Bar") as Control
		var mana := hud.get_node_or_null("ManaLabel") as Control
		_check(hud.get_node_or_null("Enemy") == null, "HUD no longer shows the Overlord cost reminder")
		_check(hud.get_node_or_null("BarArt") != null, "HUD bar can take a drop-in stone texture")
		_check(board != null, "HUD has a round scoreboard")
		if board != null and bar != null:
			_check(board.position.y >= 0.0 and board.position.y + board.size.y <= bar.size.y + 0.5, "scoreboard stays inside the HUD bar")
			_check(board.position.x >= 840.0, "scoreboard sits on the top-right")
		if mana != null:
			_check(mana.position.x >= 400.0 and mana.position.x + mana.size.x <= GameConfig.HUD_SCORE_LEFT, "Overlord mana sits in the centre of the top bar")
		if Session.is_five_round() and board != null:
			var round_label := hud.get_node_or_null("MatchScore") as Label
			var p1 := board.get_node_or_null("P1Name") as Label
			var p2 := board.get_node_or_null("P2Name") as Label
			_check(round_label != null and round_label.text.contains("ROUND") and round_label.text.contains("/"), "five-round HUD shows the round heading")
			_check(p1 != null and p1.text == "P1" and p2 != null and p2.text == "P2", "five-round HUD names P1 and P2")
			_check(board.get_node_or_null("Pip0") != null and board.get_node_or_null("Pip4") != null, "five-round HUD shows one pip per round")
			var lead := board.get_node_or_null("Lead") as Label
			var wins := board.get_node_or_null("P1Wins") as Control
			_check(lead != null and (lead.text.contains("LEADS") or lead.text.contains("TIED")), "five-round HUD shows the leader or a tie")
			_check(lead != null and wins != null and lead.position.y >= wins.position.y + wins.size.y - 0.5, "leader tag sits below the score")
			if round_label != null and bar != null:
				_check(round_label.position.y >= 0.0 and round_label.position.y + round_label.size.y <= bar.size.y, "round heading stays inside the HUD bar")
			for pip_i in range(GameConfig.MATCH_ROUNDS):
				var pip := board.get_node_or_null("Pip%d" % pip_i) as Control
				_check(pip != null and pip.position.y >= 0.0 and pip.position.y + pip.size.y <= board.size.y + 0.5, "round ball %d stays inside the HUD bar" % pip_i)
			_check(board.get_node_or_null("P1Role") != null and board.get_node_or_null("P2Role") != null, "five-round HUD shows each player's role")
			var p1_box := board.get_node_or_null("P1Box") as Control
			var p2_box := board.get_node_or_null("P2Box") as Control
			_check(p1_box != null and p2_box != null and p1_box.size == p2_box.size, "P1 and P2 boxes are the same size")
			_check(p1_box != null and p2_box != null and is_equal_approx(p1_box.position.y, p2_box.position.y), "P1 and P2 boxes share the same top edge")
			if p1_box != null and p2_box != null:
				var mid := board.size.x * 0.5
				var p1_c := p1_box.position.x + p1_box.size.x * 0.5
				var p2_c := p2_box.position.x + p2_box.size.x * 0.5
				_check(is_equal_approx(mid - p1_c, p2_c - mid), "P1 and P2 boxes sit symmetrically around the score")
			_check(hud.get_node_or_null("DividerLeft") != null and hud.get_node_or_null("DividerRight") != null, "top bar has both stone dividers")
			_check_topbar_text(hud, board)
			_check_topbar_groups(hud, board)


func _check_topbar_text(hud: Control, board: Control) -> void:
	var containers := {
		"Gems": Rect2(16, 0, 400, 108),
		"ManaLabel": Rect2(440, 0, 400, 108),
		"UltimateLabel": Rect2(440, 0, 400, 108),
		"UltimatePct": Rect2(440, 0, 400, 108),
		"Powerup": Rect2(16, 0, 400, 108),
		"MatchScore": Rect2(864, 0, 400, 108),
	}
	for node_name in containers.keys():
		var label := hud.get_node_or_null(node_name) as Control
		if label == null:
			_check(false, "top bar has %s" % node_name)
			continue
		var rect := Rect2(label.position, label.size)
		_check((containers[node_name] as Rect2).grow(0.5).encloses(rect), "%s stays inside its top-bar group" % node_name)
	for box_name in ["P1Box", "P2Box"]:
		var box := board.get_node_or_null(box_name) as Control
		var prefix := "P1" if box_name == "P1Box" else "P2"
		for suffix in ["Name", "Role"]:
			var label := board.get_node_or_null(prefix + suffix) as Control
			if box == null or label == null:
				_check(false, "%s text exists" % prefix)
				continue
			var local := Rect2(label.position - box.position, label.size)
			_check(Rect2(Vector2.ZERO, box.size).grow(-2.0).encloses(local), "%s %s fits inside its box" % [prefix, suffix])
			if label is Label:
				_check(_label_text_fits(label as Label), "%s %s text stays inside its label" % [prefix, suffix])
	for node_name in ["Gems", "ManaLabel", "UltimateLabel", "UltimatePct", "Powerup", "MatchScore"]:
		var heading := hud.get_node_or_null(node_name) as Label
		if heading != null:
			_check(_label_text_fits(heading), "%s text stays inside its container" % node_name)
	for board_name in ["P1Wins", "P2Wins", "Dash", "Lead", "P1Name", "P2Name", "P1Role", "P2Role"]:
		var board_label := board.get_node_or_null(board_name) as Label
		if board_label != null and board_label.visible:
			_check(Rect2(Vector2.ZERO, board.size).grow(0.5).encloses(Rect2(board_label.position, board_label.size)), "%s stays inside the scoreboard" % board_name)
			_check(_label_text_fits(board_label), "%s text stays inside its container" % board_name)


func _label_text_fits(label: Label) -> bool:
	if label == null or label.text.is_empty():
		return true
	var font := label.get_theme_font("font")
	var font_size := label.get_theme_font_size("font_size")
	if font == null:
		return false
	var drawn := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	return drawn.x <= label.size.x + 0.5 and drawn.y <= label.size.y + 2.0


func _check_topbar_groups(hud: Control, board: Control) -> void:
	var gems := Rect2(16, 0, 400, 108)
	var overlord := Rect2(440, 0, 400, 108)
	var score := Rect2(board.position, board.size)
	_check(not gems.intersects(overlord) and not overlord.intersects(score), "top-bar groups do not overlap")
	var mana := hud.get_node_or_null("ManaLabel") as Control
	_check(mana != null and overlord.encloses(Rect2(mana.position, mana.size)), "mana heading stays in the Overlord group")


func _check_splash_text() -> void:
	var root := get_tree().get_first_node_in_group("game_root")
	await _check_one_splash(root, 1, 3, 2, "PLAYER 1 WINS")
	await _check_one_splash(root, 2, 2, 3, "PLAYER 2 WINS")
	await _check_one_splash(root, 1, 5, 0, "TOTAL VICTORY")


func _check_one_splash(root: Node, winner: int, p1: int, p2: int, headline: String) -> void:
	Session.set_match_mode(Session.MODE_FIVE)
	Session.player1_wins = p1
	Session.player2_wins = p2
	Session.match_winner_player = winner
	Session.match_over = true
	root.show_match_win()
	await get_tree().create_timer(GameConfig.MATCH_WIN_INTRO + 0.05).timeout
	var splash := Session.current_screen()
	_check(splash != null and splash.get_node("Title").text == headline, "%s splash headline is set" % headline)
	if splash == null:
		return
	var backdrop := splash.get_node_or_null("DungeonBackdrop")
	_check(backdrop != null and backdrop.has_method("rendered_tablet_rect"), "%s splash has a rendered dungeon plate" % headline)
	var tablet := Rect2()
	if backdrop != null and backdrop.has_method("rendered_tablet_rect"):
		tablet = backdrop.rendered_tablet_rect()
		var plate_size: Vector2 = backdrop.size
		_check(plate_size == GameConfig.ARENA_SIZE, "%s plate fills the design screen" % headline)
		var expected_scale := GameConfig.ARENA_SIZE.x / GameConfig.DUNGEON_PLATE_SIZE.x
		_check(is_equal_approx(backdrop.plate_scale(), expected_scale), "%s plate scale matches the rendered screen" % headline)
		var cup: Vector2 = backdrop.rendered_torch_cup(true)
		var flame := backdrop.get_node_or_null("TorchLeft/Flame") as Node2D
		if flame != null:
			var flame_base: Vector2 = flame.position + GameConfig.DUNGEON_FLAME_BASE * float(backdrop.plate_scale())
			var torch := backdrop.get_node_or_null("TorchLeft") as Node2D
			_check(torch != null and torch.position.distance_to(cup) <= 1.0, "%s left flame sits on the rendered cup" % headline)
			_check(flame_base.distance_to(Vector2.ZERO) <= 1.5, "%s left flame base is anchored on the cup" % headline)
	_check(tablet.size.x > 100.0 and tablet.size.y > 80.0, "%s splash exposes the rendered tablet rect" % headline)
	for label in splash.splash_text_nodes():
		var rect := Rect2(label.position, label.size)
		var inside := tablet.grow(-8.0).encloses(rect)
		_check(inside, "%s keeps %s inside the rendered tablet" % [headline, label.name])
		_check(absf((rect.position.x + rect.size.x * 0.5) - (tablet.position.x + tablet.size.x * 0.5)) <= 2.0, "%s centres %s in the tablet" % [headline, label.name])
	var held := root.get("held_arena") as Node
	_check(held == null or not held.visible, "%s hides the gameplay world under the splash" % headline)
	if splash.has_method("stop_presentation"):
		splash.stop_presentation()


func _check_title_text() -> void:
	var root := get_tree().get_first_node_in_group("game_root")
	root.show_title_keep_audio()
	await get_tree().process_frame
	await get_tree().process_frame
	var title := Session.current_screen()
	_check(title != null and String(title.name) == "Title", "title screen opens for the layout check")
	if title == null:
		return
	var backdrop := title.get_node_or_null("DungeonBackdrop")
	_check(backdrop != null and backdrop.has_method("rendered_tablet_rect"), "title has a rendered dungeon plate")
	if backdrop == null or not backdrop.has_method("rendered_tablet_rect"):
		return
	_check(backdrop.size == GameConfig.ARENA_SIZE, "title plate fills the design screen")
	var tablet: Rect2 = backdrop.rendered_tablet_rect()
	var cup: Vector2 = backdrop.rendered_torch_cup(true)
	var torch := backdrop.get_node_or_null("TorchLeft") as Node2D
	_check(torch != null and torch.position.distance_to(cup) <= 1.0, "title left flame sits on the rendered cup")
	for path in ["Subtitle", "ModeLabel", "FilterLabel", "StartHint", "Warning", "JoinPanel"]:
		var node := title.get_node_or_null(path) as Control
		if node == null or not node.visible:
			continue
		var rect := Rect2(node.position, node.size)
		_check(tablet.grow(-4.0).encloses(rect), "title keeps %s inside the rendered tablet" % path)
	var mode_button := title.get_node_or_null("ModeButton") as Control
	if mode_button != null:
		var mode_rect := Rect2(mode_button.position, mode_button.size)
		var outer := Rect2(424.0, 468.0, 1032.0, 456.0)
		var outer_design := Rect2(outer.position * backdrop.plate_scale(), outer.size * backdrop.plate_scale())
		_check(not outer_design.intersects(mode_rect), "1v1 mode chip stays off the title tablet frame")
		var resolution := title.get_node_or_null("ResolutionLabel") as Control
		if resolution != null:
			var resolution_rect := Rect2(resolution.position, resolution.size)
			_check(not mode_rect.intersects(resolution_rect), "mode chip and resolution picker do not overlap")
			_check(not outer_design.intersects(resolution_rect), "resolution picker stays off the title tablet frame")
			_check(resolution_rect.position.y + resolution_rect.size.y <= GameConfig.ARENA_SIZE.y - 20.0, "resolution picker stays on screen")


func _check_controls_text() -> void:
	var root := get_tree().get_first_node_in_group("game_root")
	root.show_controls(false)
	await get_tree().process_frame
	await get_tree().process_frame
	var screen := Session.current_screen()
	_check(screen != null and String(screen.name) == "Controls", "controls screen opens for the layout check")
	if screen == null:
		return
	var tablets: Array = screen.tablet_rects()
	var backdrop := screen.get_node_or_null("DungeonBackdrop")
	if backdrop != null and backdrop.has_method("rendered_torch_cup"):
		_check(backdrop.size == GameConfig.ARENA_SIZE, "controls plate fills the design screen")
		var left_cup: Vector2 = backdrop.rendered_torch_cup(true)
		var right_cup: Vector2 = backdrop.rendered_torch_cup(false)
		for tablet in tablets:
			var rect := tablet as Rect2
			_check(not rect.has_point(left_cup) and not rect.has_point(right_cup), "controls tablet leaves the torch cups clear")
	for label in screen.text_nodes():
		if String(label.name) == "BackHint":
			continue
		var rect := Rect2(label.position, label.size)
		var inside := false
		for tablet in tablets:
			if (tablet as Rect2).grow(-8.0).encloses(rect):
				inside = true
		_check(inside, "controls text %s stays inside a tablet" % label.name)


func _live_pickup_problems(objectives: Array, powerup: Vector2) -> PackedStringArray:
	var problems: PackedStringArray = []
	var points: Array[Vector2] = []
	for item in objectives:
		points.append(item as Vector2)
	points.append(powerup)
	for i in range(points.size()):
		var pos := points[i]
		var radius := GameConfig.POWERUP_RADIUS if i == points.size() - 1 else GameConfig.OBJECTIVE_RADIUS
		if not PickupPlacer.is_fully_on_screen(pos, radius):
			problems.append("pickup %d is not fully on screen" % i)
		if not PickupPlacer.is_clear_of_hud(pos, radius):
			problems.append("pickup %d is hidden under the HUD" % i)
		if PickupPlacer.overlaps_ability_popup(pos, radius):
			problems.append("pickup %d is hidden under the ability pop-up" % i)
		if pos.distance_to(GameConfig.PLAYER_SPAWN) < GameConfig.PICKUP_PLAYER_CLEARANCE:
			problems.append("pickup %d is on the Player start" % i)
		if WallLayout.circle_hits_blocker(pos, radius + GameConfig.WALL_CLEARANCE, false):
			problems.append("pickup %d is trapped in a wall" % i)
		for j in range(i + 1, points.size()):
			if pos.distance_to(points[j]) < GameConfig.PICKUP_MIN_SEPARATION:
				problems.append("pickups %d and %d overlap or clump" % [i, j])
	return problems


func _signature(objectives: Array, powerup: Vector2) -> String:
	var parts: PackedStringArray = []
	for item in objectives:
		var pos := item as Vector2
		parts.append("%d:%d" % [int(round(pos.x)), int(round(pos.y))])
	parts.sort()
	parts.append("p%d:%d" % [int(round(powerup.x)), int(round(powerup.y))])
	return ",".join(parts)


func _check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS  ", label)
	else:
		_failed += 1
		print("FAIL  ", label)
