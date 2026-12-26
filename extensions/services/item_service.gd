extends "res://singletons/item_service.gd"

var _cubtato_tree_fruit_item_chance_hash: int = Keys.generate_hash("cubtato_tree_fruit_item_chance")


func get_consumable_to_drop(unit: Unit, item_chance: float) -> ConsumableData:
	var fruit: ConsumableData = .get_consumable_to_drop(unit, item_chance)
	if not unit.has_meta("cubtato_fruit_receiver"):
		return fruit
	var index: int = unit.get_meta("cubtato_fruit_receiver")
	unit.remove_meta("cubtato_fruit_receiver")
	if fruit == null or fruit.my_id_hash != Keys.consumable_fruit_hash or index < 0 or index >= RunData.get_player_count():
		return fruit
	var effects: Array = RunData.get_player_effects(index).get(_cubtato_tree_fruit_item_chance_hash, [])
	if effects.empty():
		return fruit
	var room: Node = Utils.get_scene_node()
	if not is_instance_valid(room) or not room.has_method("cubtato_make_item_consumable"):
		return fruit
	for entry in effects:
		if Utils.get_chance_success(clamp(float(entry[1]) / 100.0, 0.0, 1.0)):
			var replacement: ConsumableData = room.cubtato_make_item_consumable(fruit, entry[0], index)
			if replacement != fruit:
				return replacement
	return fruit
