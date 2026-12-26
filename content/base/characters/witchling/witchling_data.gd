extends "res://items/characters/character_data.gd"


func deserialize_and_merge(serialized: Dictionary) -> void:
	.deserialize_and_merge(serialized)
	# 旧存档的角色副本会覆盖资源中的 tracking_text。
	if tracking_text == "TRACKING_CUBTATO_WITCHLING_FORTUNE":
		tracking_text = "DAMAGE_DEALT"


func _get_tracking_text(player_index: int) -> String:
	if player_index == RunData.DUMMY_PLAYER_INDEX or player_index < 0 or player_index >= RunData.tracked_item_effects.size():
		return ""
	var values: Array = RunData.tracked_item_effects[player_index].get(my_id_hash, [0, 0, 0])
	var text: String = Text.text(tracking_text, [Text.get_formatted_number(int(values[0]))])
	var args: Array = [Text.get_formatted_number(int(values[1])), Text.get_formatted_number(int(values[2]))]
	text += "\n" + Text.text("TRACKING_CUBTATO_WITCHLING_FORTUNE", args)
	return "\n[color=#" + Utils.SECONDARY_FONT_COLOR.to_html() + "]" + text + "[/color]"
