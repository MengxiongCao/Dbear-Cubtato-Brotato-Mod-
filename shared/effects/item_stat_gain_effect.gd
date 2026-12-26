extends "res://effects/items/double_key_value_effect.gd"

export(Texture) var pos_icon: Texture
export(Texture) var neg_icon: Texture


static func get_id() -> String:
	return "cubtato_item_stat_gain"


func serialize() -> Dictionary:
	var data: Dictionary = .serialize()
	data["pos_icon"] = pos_icon.resource_path if pos_icon != null else ""
	data["neg_icon"] = neg_icon.resource_path if neg_icon != null else ""
	return data


func deserialize_and_merge(data: Dictionary) -> void:
	.deserialize_and_merge(data)
	pos_icon = _restore_icon(str(data.get("pos_icon", "")))
	neg_icon = _restore_icon(str(data.get("neg_icon", "")))


func _restore_icon(path: String) -> Texture:
	if path.empty() or not ResourceLoader.exists(path, "Texture"):
		return null
	return load(path) as Texture
