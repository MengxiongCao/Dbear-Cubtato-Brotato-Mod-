extends "res://mods-unpacked/Dbear-Cubtato/shared/effects/cubtato_base_effect.gd"


static func get_id() -> String:
	return "cubtato_tree_item_fruit_chance"


func get_args(_player_index: int) -> Array:
	var item: Resource = ItemService.get_element(ItemService.items, key_hash)
	return [str(value) + "%", tr(item.name) if item != null else tr(key.to_upper())]
