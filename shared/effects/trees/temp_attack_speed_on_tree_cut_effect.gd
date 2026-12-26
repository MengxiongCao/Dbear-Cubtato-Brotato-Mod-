extends "res://mods-unpacked/Dbear-Cubtato/shared/effects/cubtato_base_effect.gd"

export(int) var value2: int = 3


static func get_id() -> String:
	return "cubtato_temp_lose_stat_when_tree_cut"


func apply(player_index: int) -> void:
	if custom_key_hash == Keys.empty_hash:
		_generate_hashes()
	var entries: Array = RunData.get_player_effects(player_index)[custom_key_hash]
	for entry in entries:
		if entry is Array and entry.size() == 3 and entry[0] == key_hash and entry[2] == value2:
			entry[1] += value
			return
	entries.append([key_hash, value, value2])


func unapply(player_index: int) -> void:
	if custom_key_hash == Keys.empty_hash:
		_generate_hashes()
	var entries: Array = RunData.get_player_effects(player_index)[custom_key_hash]
	for i in range(entries.size()):
		var entry = entries[i]
		if entry is Array and entry.size() == 3 and entry[0] == key_hash and entry[2] == value2:
			entry[1] -= value
			if entry[1] == 0:
				entries.remove(i)
			return


# 原版文本只接受数字占位符：
# {0} = value（数值），{1} = key 对应的属性名（动态翻译），{2} = value2（砍树间隔）。
func get_args(_player_index: int) -> Array:
	return [str(value), tr(key.to_upper()), str(value2)]


func get_args_tool() -> Array:
	return [str(value), tr(key.to_upper()), str(value2)]


func serialize() -> Dictionary:
	var data: Dictionary = .serialize()
	data["value2"] = value2
	return data


func deserialize_and_merge(data: Dictionary) -> void:
	.deserialize_and_merge(data)
	value2 = int(data.get("value2", value2))
