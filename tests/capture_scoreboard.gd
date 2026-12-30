extends Node

const OUT_DIR := "/opt/cursor/artifacts"


func _ready() -> void:
	call_deferred("_boot")


func _boot() -> void:
	var game_root: Node = load("res://scenes/game_root.tscn").instantiate()
	get_tree().root.add_child(game_root)
	await get_tree().process_frame
	await get_tree().process_frame
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	VideoFilter.set_filter("off", false)
	ResolutionSettings.set_resolution(Vector2i(1280, 720), false)
	await _wait_frames(4)
	await _shot_scoreboard(1, 0, "hud_720p.png")
	await _shot_scoreboard(2, 1, "scoreboard_p1_leading.png")
	await _shot_scoreboard(1, 1, "scoreboard_tied.png")
	VideoFilter.set_filter("off", false)
	ResolutionSettings.set_resolution(Vector2i(1920, 1080), false)
	await _wait_frames(6)
	await _shot_scoreboard(1, 0, "hud_1080p.png")
	VideoFilter.set_filter("off", false)
	ResolutionSettings.set_resolution(Vector2i(3840, 2160), false)
	await _wait_frames(6)
	await _shot_scoreboard(1, 0, "hud_4k.png")
	ResolutionSettings.set_resolution(Vector2i(1920, 1080), false)
	await _shot_splash(1, 3, 2, [1, 2, 1, 2, 1], "match_win_p1_1080.png")
	await _shot_splash(1, 5, 0, [1, 1, 1, 1, 1], "match_win_5_0_1080.png")
	VideoFilter.set_filter("off", false)
	await _shot_title("title_screen.png")
	await _save_shot("title_torches.png")
	VideoFilter.set_filter("crt", false)
	await _shot_title("title_filter_crt.png")
	await _shot_filters()
	VideoFilter.set_filter("off", false)
	await _shot_portal("top", "portal_side.png")
	await _shot_portal("top_left", "portal_corner.png")
	await _shot_spawn_burst()
	await _shot_horde()
	await _shot_fireball_impact()
	await _shot_controls()
	await _shot_pause()
	get_tree().quit()


func _shot_scoreboard(p1: int, p2: int, filename: String) -> void:
	Session.reset_roles()
	Session.set_match_mode(Session.MODE_FIVE)
	Session.assign_player(0)
	Session.assign_director(1)
	Session.forced_champion_device = 0
	Session.forced_floor_kind = "lava"
	Session.start_match()
	await _wait_frames(10)
	Session.match_round = 3
	Session.player1_wins = p1
	Session.player2_wins = p2
	Session.round_winners.clear()
	if p1 + p2 >= 1:
		Session.round_winners.append(1)
	if p1 + p2 >= 2:
		Session.round_winners.append(2 if p2 > 0 else 1)
	if p1 + p2 >= 3:
		Session.round_winners.append(1)
	var arena := Session.current_screen()
	var banner_layer := arena.get_node_or_null("RoleBannerLayer")
	if banner_layer != null:
		banner_layer.visible = false
	var banner := arena.get_node_or_null("RoleBannerLayer/RoleBanner")
	if banner != null:
		banner.visible = false
	var hud := arena.get_node("HUD")
	if hud.has_method("set_objectives"):
		hud.set_objectives(2, 5)
	if hud.has_method("refresh_scoreboard"):
		hud.refresh_scoreboard()
	await _wait_frames(4)
	await _save_shot(filename)


func _shot_splash(winner: int, p1: int, p2: int, winners: Array, filename: String) -> void:
	Session.player1_wins = p1
	Session.player2_wins = p2
	Session.match_winner_player = winner
	Session.match_over = true
	Session.round_winners.clear()
	for value in winners:
		Session.round_winners.append(int(value))
	var root := get_tree().get_first_node_in_group("game_root")
	root.show_match_win()
	await _wait_seconds(GameConfig.MATCH_WIN_INTRO + 0.12)
	await _save_shot(filename)


func _shot_filters() -> void:
	Session.reset_roles()
	Session.set_match_mode(Session.MODE_SINGLE)
	Session.assign_player(0)
	Session.assign_director(1)
	Session.forced_champion_device = 0
	Session.forced_floor_kind = "lava"
	Session.start_round()
	await _wait_frames(12)
	var arena := Session.current_screen()
	var banner_layer := arena.get_node_or_null("RoleBannerLayer")
	if banner_layer != null:
		banner_layer.visible = false
	for filter_id in VideoFilter.FILTERS:
		VideoFilter.set_filter(filter_id, false)
		await _wait_frames(4)
		await _save_shot("gameplay_filter_%s.png" % filter_id)


func _shot_portal(edge: String, filename: String) -> void:
	Session.reset_roles()
	Session.set_match_mode(Session.MODE_SINGLE)
	Session.assign_player(0)
	Session.assign_director(1)
	Session.forced_champion_device = 0
	Session.forced_floor_kind = "lava"
	Session.start_round()
	await _wait_frames(10)
	var arena := Session.current_screen()
	var banner_layer := arena.get_node_or_null("RoleBannerLayer")
	if banner_layer != null:
		banner_layer.visible = false
	arena.get_node("Director").aim_at_named_edge(edge)
	await _wait_frames(4)
	await _save_shot(filename)


func _shot_spawn_burst() -> void:
	Session.reset_roles()
	Session.set_match_mode(Session.MODE_SINGLE)
	Session.assign_player(0)
	Session.assign_director(1)
	Session.forced_champion_device = 0
	Session.forced_floor_kind = "lava"
	Session.start_round()
	await _wait_frames(8)
	var arena := Session.current_screen()
	var banner_layer := arena.get_node_or_null("RoleBannerLayer")
	if banner_layer != null:
		banner_layer.visible = false
	var director := arena.get_node("Director")
	director.set("mana", GameConfig.MANA_MAX)
	director.aim_at_named_edge("left")
	director.try_spawn_type("left", 0)
	await _wait_seconds(0.08)
	await _save_shot("portal_spawn_burst.png")


func _shot_horde() -> void:
	Session.reset_roles()
	Session.set_match_mode(Session.MODE_SINGLE)
	Session.assign_player(0)
	Session.assign_director(1)
	Session.forced_champion_device = 0
	Session.forced_floor_kind = "lava"
	Session.start_round()
	await _wait_frames(8)
	var arena := Session.current_screen()
	var banner_layer := arena.get_node_or_null("RoleBannerLayer")
	if banner_layer != null:
		banner_layer.visible = false
	var abilities := arena.get_node("OverlordAbilities")
	abilities.fill_ultimate()
	arena.get_node("Director").aim_at_named_edge("left")
	await _wait_frames(2)
	abilities.try_use("horde")
	await _wait_seconds(0.2)
	await _save_shot("portal_horde.png")


func _shot_fireball_impact() -> void:
	Session.reset_roles()
	Session.set_match_mode(Session.MODE_SINGLE)
	Session.assign_player(0)
	Session.assign_director(1)
	Session.forced_champion_device = 0
	Session.forced_floor_kind = "lava"
	Session.start_round()
	await _wait_frames(8)
	var arena := Session.current_screen()
	var banner_layer := arena.get_node_or_null("RoleBannerLayer")
	if banner_layer != null:
		banner_layer.visible = false
	var player: Node2D = arena.get_node("Player")
	player.set("invuln_left", 0.0)
	arena.fireball_impact(player.global_position + Vector2(18.0, -8.0), Vector2.RIGHT, true)
	await _wait_frames(1)
	await _save_shot("fireball_impact.png")


func _shot_controls() -> void:
	var root := get_tree().get_first_node_in_group("game_root")
	root.show_controls(false)
	await _wait_frames(8)
	await _save_shot("controls_screen.png")


func _shot_pause() -> void:
	Session.reset_roles()
	Session.set_match_mode(Session.MODE_SINGLE)
	Session.assign_player(0)
	Session.assign_director(1)
	Session.forced_champion_device = 0
	Session.start_round()
	await _wait_frames(8)
	Session.set_match_paused(true)
	var arena := Session.current_screen()
	var pause_menu := arena.get_node_or_null("MatchPause")
	if pause_menu != null and pause_menu.has_method("show_pause_menu"):
		pause_menu.show_pause_menu()
	await _wait_frames(4)
	await _save_shot("pause_overlay.png")
	if pause_menu != null:
		pause_menu._set_confirming(true)
	await _wait_frames(3)
	await _save_shot("pause_quit_confirm.png")
	Session.set_match_paused(false)
	var root := get_tree().get_first_node_in_group("game_root")
	root.show_title_keep_audio()
	await _wait_frames(4)
	var title := Session.current_screen()
	if title != null and title.has_method("_show_quit_confirm"):
		title._show_quit_confirm()
	await _wait_frames(3)
	await _save_shot("title_quit_confirm.png")


func _shot_title(filename: String) -> void:
	var root := get_tree().get_first_node_in_group("game_root")
	root.show_title()
	await _wait_frames(8)
	await _save_shot(filename)


func _save_shot(filename: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var image := ResolutionSettings.capture_image()
	var path := OUT_DIR.path_join(filename)
	var err := image.save_png(path)
	print("screenshot ", path, " err=", err, " size=", image.get_width(), "x", image.get_height())


func _wait_frames(count: int) -> void:
	for i in range(count):
		await get_tree().process_frame


func _wait_seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
