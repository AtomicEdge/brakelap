extends Node2D

## Draws every maze wall from the current area tiles. Collision stays on the bodies.

var area_kind: String = "lava"


func _ready() -> void:
	z_index = -4
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not ResolutionSettings.resolution_changed.is_connected(_on_resolution_changed):
		ResolutionSettings.resolution_changed.connect(_on_resolution_changed)
	rebuild()


func set_area(kind: String) -> void:
	area_kind = kind
	rebuild()


func uses_tiles() -> bool:
	return true


func rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.free()
	var drawn: Array = []
	for rect in WallLayout.wall_rects:
		WallArt.build_wall(self, rect, area_kind, drawn)
		drawn.append(rect)


func _on_resolution_changed(_size: Vector2i) -> void:
	rebuild()
