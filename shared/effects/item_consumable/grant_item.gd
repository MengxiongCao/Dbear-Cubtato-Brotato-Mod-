extends "res://mods-unpacked/Dbear-Cubtato/shared/effects/cubtato_base_effect.gd"


static func get_id() -> String:
	return "cubtato_item_consumable_grant"


static func find_item(item_id_hash: int) -> Resource:
	if not ItemService.is_item_id(item_id_hash):
		return null
	return ItemService.get_item_from_id(item_id_hash)


static func can_grant_item(item: Resource, player_index: int) -> bool:
	return item != null and player_index >= 0 and player_index < RunData.get_player_count() \
		and RunData.get_remaining_max_nb_item(item, player_index) > 0


func apply(player_index: int) -> void:
	var item: Resource = find_item(key_hash)
	# 生成后可能已捡到同款；本次仍按原版回血，但不让道具突破上限。
	if can_grant_item(item, player_index):
		RunData.add_item(item.duplicate(), player_index)


func unapply(_player_index: int) -> void:
	# 拾取时发放一次；消耗品没有需要撤销的持续属性。
	pass


func get_text(_player_index: int, _colored: bool = true) -> String:
	return ""
