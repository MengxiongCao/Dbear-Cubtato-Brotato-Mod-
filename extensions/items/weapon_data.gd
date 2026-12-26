extends "res://items/global/weapon_data.gd"


func get_weapon_stats_text(player_index: int, hide_if_non_unlock_in_codex: bool = false) -> String:
	var text: String = .get_weapon_stats_text(player_index, hide_if_non_unlock_in_codex)
	if text.empty() or stats == null:
		return text
	if stats.has_method("cubtato_get_extra_weapon_description"):
		text += stats.cubtato_get_extra_weapon_description()
	return text
