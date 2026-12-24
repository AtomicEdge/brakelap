extends Node

## Registry of Director spawn types.
## To add an enemy later: add tuning in GameConfig, a scene + script, then one entry here.

func types() -> Array[Dictionary]:
	return [
		{
			"id": "goblin",
			"display_name": "Zombie",
			"scene_path": "res://scenes/goblin.tscn",
			"mana_cost": GameConfig.GOBLIN_MANA_COST,
			"blurb": "Fast and fragile. Chases the Champion.",
		},
		{
			"id": "tank",
			"display_name": "Robot",
			"scene_path": "res://scenes/tank.tscn",
			"mana_cost": GameConfig.TANK_MANA_COST,
			"blurb": "Slow and tough. Blocks paths and sits on pickups.",
		},
	]


func type_count() -> int:
	return types().size()


func get_type(index: int) -> Dictionary:
	var all := types()
	if all.is_empty():
		return {}
	return all[posmod(index, all.size())]


func mana_cost(index: int) -> float:
	return float(get_type(index).get("mana_cost", 0.0))


func display_name(index: int) -> String:
	return String(get_type(index).get("display_name", "Unknown"))
