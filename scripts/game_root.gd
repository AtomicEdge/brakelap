extends Node

## Persistent root so title, arena, and result can swap without destroying autoload state.
## Tests also rely on this: changing screens must not free the test runner.
## Screens are drawn into an internal viewport at the chosen output resolution,
## while gameplay stays in the 1280x720 design space.

var current_screen: Node = null
var under_screen: Node = null
var held_arena: Node = null
var render_viewport: SubViewport = null
var design_camera: Camera2D = null
var screen_host: Node = null

var _display_layer: CanvasLayer = null
var _backdrop: ColorRect = null
var _screen_rect: TextureRect = null


func _ready() -> void:
	add_to_group("game_root")
	_setup_display()
	ResolutionSettings.bind_display(render_viewport, design_camera, _screen_rect, _backdrop)
	show_title()


func show_title() -> void:
	MatchMusic.stop_for_title()
	_clear_screens()
	_swap("res://scenes/title.tscn")
	IntroAudio.play_title_intro()


func show_title_keep_audio() -> void:
	_clear_screens()
	_swap("res://scenes/title.tscn")


func show_controls(from_pause: bool = false) -> void:
	Session.controls_from_pause = from_pause
	if from_pause and current_screen != null and is_instance_valid(current_screen) and current_screen.is_in_group("arena"):
		under_screen = current_screen
		held_arena = current_screen
		held_arena.process_mode = Node.PROCESS_MODE_DISABLED
		current_screen = null
	elif not from_pause:
		_clear_screens()
	_swap("res://scenes/controls.tscn")


func return_from_controls() -> void:
	if Session.controls_from_pause and held_arena != null and is_instance_valid(held_arena):
		if current_screen != null and is_instance_valid(current_screen):
			screen_host.remove_child(current_screen)
			current_screen.queue_free()
			current_screen = null
		held_arena.process_mode = Node.PROCESS_MODE_INHERIT
		if held_arena.get_parent() != screen_host:
			screen_host.add_child(held_arena)
		current_screen = held_arena
		under_screen = null
		held_arena = null
		Session.controls_from_pause = false
		Session.pause_input_lock = 8
		var pause_menu := current_screen.get_node_or_null("MatchPause")
		if pause_menu != null and pause_menu.has_method("show_pause_menu"):
			pause_menu.show_pause_menu()
		return
	Session.controls_from_pause = false
	show_title_keep_audio()


func show_arena() -> void:
	IntroAudio.leave_title()
	_clear_screens()
	_swap("res://scenes/arena.tscn")


func show_match_win() -> void:
	IntroAudio.leave_title()
	MatchMusic.fade_out_for_round_end()
	if current_screen != null and is_instance_valid(current_screen) and current_screen.is_in_group("arena"):
		under_screen = current_screen
		held_arena = current_screen
		held_arena.process_mode = Node.PROCESS_MODE_DISABLED
		_hide_arena_hud(held_arena)
		held_arena.visible = false
		current_screen = null
	elif held_arena != null and is_instance_valid(held_arena):
		if current_screen != null and is_instance_valid(current_screen):
			if current_screen.has_method("stop_presentation"):
				current_screen.stop_presentation()
			screen_host.remove_child(current_screen)
			current_screen.queue_free()
			current_screen = null
		held_arena.visible = false
		under_screen = held_arena
	else:
		_clear_screens()
	_swap("res://scenes/match_win.tscn")


func show_between_rounds() -> void:
	IntroAudio.leave_title()
	MatchMusic.fade_out_for_round_end()
	if current_screen != null and is_instance_valid(current_screen) and current_screen.is_in_group("arena"):
		under_screen = current_screen
		held_arena = current_screen
		held_arena.process_mode = Node.PROCESS_MODE_DISABLED
		_hide_arena_hud(held_arena)
		current_screen = null
	elif held_arena != null and is_instance_valid(held_arena):
		# Result overlay is leaving; keep the finished arena underneath.
		if current_screen != null and is_instance_valid(current_screen):
			if current_screen.has_method("stop_presentation"):
				current_screen.stop_presentation()
			screen_host.remove_child(current_screen)
			current_screen.queue_free()
			current_screen = null
		under_screen = held_arena
	else:
		_clear_screens()
	_swap("res://scenes/between_rounds.tscn")


func show_result() -> void:
	# Keep the finished arena under a translucent result overlay so the
	# battlefield, death pose, and ground marks stay visible behind the token.
	IntroAudio.leave_title()
	MatchMusic.fade_out_for_round_end()
	if current_screen != null and is_instance_valid(current_screen) and String(current_screen.name) == "Result":
		return
	if current_screen != null and is_instance_valid(current_screen) and current_screen.is_in_group("arena"):
		under_screen = current_screen
		held_arena = current_screen
		held_arena.process_mode = Node.PROCESS_MODE_DISABLED
		_hide_arena_hud(held_arena)
		current_screen = null
	else:
		_clear_screens()
	_swap("res://scenes/result.tscn")


func _hide_arena_hud(arena: Node) -> void:
	# The HUD CanvasLayer draws above the result overlay and would clip the token.
	var hud := arena.get_node_or_null("HUD")
	if hud != null:
		hud.visible = false
	var banner := arena.get_node_or_null("RoleBannerLayer")
	if banner != null:
		banner.visible = false


func _drop_held_arena() -> void:
	if held_arena != null and is_instance_valid(held_arena):
		if screen_host != null and held_arena.get_parent() == screen_host:
			screen_host.remove_child(held_arena)
		held_arena.queue_free()
	held_arena = null
	under_screen = null


func _setup_display() -> void:
	# Draw in window pixels. The design camera and SubViewport handle sharpness.
	var root := get_tree().root
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_factor = 1.0

	_display_layer = CanvasLayer.new()
	_display_layer.name = "DisplayLayer"
	_display_layer.layer = 100
	add_child(_display_layer)

	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.color = Color(0.02, 0.03, 0.04, 1)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_display_layer.add_child(_backdrop)

	_screen_rect = TextureRect.new()
	_screen_rect.name = "Screen"
	_screen_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_screen_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_screen_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_screen_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_display_layer.add_child(_screen_rect)

	render_viewport = SubViewport.new()
	render_viewport.name = "RenderViewport"
	render_viewport.disable_3d = true
	render_viewport.handle_input_locally = false
	render_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	render_viewport.size = ResolutionSettings.current_size
	add_child(render_viewport)

	design_camera = Camera2D.new()
	design_camera.name = "DesignCamera"
	design_camera.enabled = true
	render_viewport.add_child(design_camera)

	screen_host = Node.new()
	screen_host.name = "ScreenHost"
	render_viewport.add_child(screen_host)
	VideoFilter.bind_viewport(render_viewport)


func _clear_screens() -> void:
	if current_screen != null and is_instance_valid(current_screen):
		if current_screen.has_method("stop_presentation"):
			current_screen.stop_presentation()
		screen_host.remove_child(current_screen)
		current_screen.queue_free()
		current_screen = null
	_drop_held_arena()


func _swap(path: String) -> void:
	if current_screen != null and is_instance_valid(current_screen):
		if current_screen.has_method("stop_presentation"):
			current_screen.stop_presentation()
		screen_host.remove_child(current_screen)
		current_screen.queue_free()
		current_screen = null
	var packed: PackedScene = load(path)
	current_screen = packed.instantiate()
	screen_host.add_child(current_screen)
	_enable_canvas_follow(current_screen)


func _enable_canvas_follow(node: Node) -> void:
	if node is CanvasLayer:
		(node as CanvasLayer).follow_viewport_enabled = true
	for child in node.get_children():
		_enable_canvas_follow(child)
