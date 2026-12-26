extends Node

const CubtatoItemGainBadge = preload("res://mods-unpacked/Dbear-Cubtato/extensions/ui/item_gain_badge.gd")


func _ready() -> void:
	# 商店上架完毕后才接入，读档和首次进入走同一条路径。
	var shop: Node = get_parent()
	RunData.connect("stats_updated", self, "_refresh_player")
	for player_index in range(RunData.get_player_count()):
		var container: Control = shop._get_shop_items_container(player_index)
		container.connect("shop_item_deactivated", self, "_update_card")
		shop._get_reroll_button(player_index).connect("pressed", self, "_refresh_player", [player_index], CONNECT_DEFERRED)
		_refresh_player(player_index)


func _refresh_player(player_index: int) -> void:
	var container: Control = get_parent()._get_shop_items_container(player_index)
	if container != null:
		for card in container._shop_items:
			_update_card(card)


func _update_card(card: Control) -> void:
	var content: Control = card._button.get_node_or_null("HBoxContainer") as Control
	if content == null:
		return
	var icon: Texture = CubtatoItemGainBadge.get_icon(card.item_data, card.player_index) if card.active else null
	var badge: TextureRect = CubtatoItemGainBadge.update(content, icon)
	if badge != null:
		badge.rect_min_size = Vector2(64, 64)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
