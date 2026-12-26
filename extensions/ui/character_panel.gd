extends "res://ui/menus/ingame/character_panel_ui.gd"

const CUBTATO_LEG_TINT_PATH: String = "res://mods-unpacked/Dbear-Cubtato/shared/effects/leg_tint/leg_tint.gd"


func apply_items_appearance(all_items: Array) -> void:
	.apply_items_appearance(all_items)
	var tint: Script = load(CUBTATO_LEG_TINT_PATH)
	var effect: Resource
	for i in range(all_items.size() - 1, -1, -1):
		var item = all_items[i]
		if item is Object and is_instance_valid(item) and "effects" in item:
			effect = tint.active_effect(item.effects)
			if effect != null:
				break
	tint.update_legs(get_node_or_null("%Character/Legs"), effect)
