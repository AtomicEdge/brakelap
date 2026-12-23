extends Node

## Persistent root so title, arena, and result can swap without destroying autoload state.
## Tests also rely on this: changing screens must not free the test runner.

var current_screen: Node = null
var held_arena: Node = null


func _ready() -> void:
	add_to_group("game_root")
	show_title()


func show_title() -> void:
	_drop_held_arena()
	_swap("res://scenes/title.tscn")


func show_arena() -> void:
	_drop_held_arena()
	_swap("res://scenes/arena.tscn")


func show_result() -> void:
	# Keep the finished arena under the result so ground marks stay visible.
	if current_screen != null and is_instance_valid(current_screen) and current_screen.is_in_group("arena"):
		held_arena = current_screen
		held_arena.process_mode = Node.PROCESS_MODE_DISABLED
		if held_arena.has_node("HUD"):
			held_arena.get_node("HUD").visible = false
		current_screen = null
	_swap("res://scenes/result.tscn")


func _drop_held_arena() -> void:
	if held_arena != null and is_instance_valid(held_arena):
		if held_arena.get_parent() == self:
			remove_child(held_arena)
		held_arena.queue_free()
	held_arena = null


func _swap(path: String) -> void:
	if current_screen != null and is_instance_valid(current_screen):
		remove_child(current_screen)
		current_screen.queue_free()
		current_screen = null
	var packed: PackedScene = load(path)
	current_screen = packed.instantiate()
	add_child(current_screen)
