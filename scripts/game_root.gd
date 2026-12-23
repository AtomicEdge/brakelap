extends Node

## Persistent root so title, arena, and result can swap without destroying autoload state.
## Tests also rely on this: changing screens must not free the test runner.

var current_screen: Node = null


func _ready() -> void:
	add_to_group("game_root")
	show_title()


func show_title() -> void:
	_swap("res://scenes/title.tscn")


func show_arena() -> void:
	_swap("res://scenes/arena.tscn")


func show_result() -> void:
	_swap("res://scenes/result.tscn")


func _swap(path: String) -> void:
	if current_screen != null and is_instance_valid(current_screen):
		remove_child(current_screen)
		current_screen.queue_free()
		current_screen = null
	var packed: PackedScene = load(path)
	current_screen = packed.instantiate()
	add_child(current_screen)
