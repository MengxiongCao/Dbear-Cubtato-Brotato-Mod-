extends "res://ui/menus/ingame/upgrades_ui_player_container.gd"

const CubtatoItemGainBadge = preload("res://mods-unpacked/Dbear-Cubtato/extensions/ui/item_gain_badge.gd")


func _update_take_button() -> void:
	._update_take_button()
	# 独立于按钮自带的复制／诅咒图标，刷新箱子内容时同步更新。
	var badge: TextureRect = CubtatoItemGainBadge.update(_take_button, CubtatoItemGainBadge.get_icon(_item_data, player_index))
	if badge == null:
		return
	badge.anchor_left = 1.0
	badge.anchor_right = 1.0
	badge.anchor_top = 0.5
	badge.anchor_bottom = 0.5
	badge.margin_left = -52.0
	badge.margin_right = -12.0
	badge.margin_top = -20.0
	badge.margin_bottom = 20.0
