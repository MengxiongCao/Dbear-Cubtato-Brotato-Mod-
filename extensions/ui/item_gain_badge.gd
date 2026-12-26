extends Reference

const BADGE_NAME: String = "CubtatoItemGainBadge"


static func get_icon(item: Resource, player_index: int) -> Texture:
	if not item is ItemData or item is UpgradeData or player_index < 0 or player_index >= RunData.get_player_count():
		return null
	var effects: Dictionary = RunData.get_player_effects(player_index)
	var rules: Array = effects.get(Keys.gain_stat_for_equipped_item_with_stat_hash, [])
	if rules.empty():
		return null
	# 从实际拥有的效果读取图片；数值结算仍完全由原版词条负责。
	for owned in RunData.get_player_items_ref(player_index):
		if not is_instance_valid(owned):
			continue
		for effect in owned.effects:
			if not is_instance_valid(effect) or effect.custom_key_hash != Keys.gain_stat_for_equipped_item_with_stat_hash or not "key2" in effect:
				continue
			var pos_icon: Texture = effect.get("pos_icon") as Texture
			var neg_icon: Texture = effect.get("neg_icon") as Texture
			if pos_icon == null and neg_icon == null:
				continue
			var stat: int = Keys.generate_hash(effect.key2)
			if not _has_active_rule(rules, effect, stat):
				continue
			var change: int = _stat_change(item, stat, player_index, effects.get(stat, 0))
			var icon: Texture = pos_icon if change > 0 else neg_icon if change < 0 else null
			if icon != null:
				return icon
	return null


static func _has_active_rule(rules: Array, effect: Resource, stat: int) -> bool:
	for rule in rules:
		if rule is Array and rule.size() >= 4 and rule[0] == effect.key_hash and rule[1] != 0 and rule[2] == stat and rule[3] == effect.value2:
			return true
	return false


static func _stat_change(item: Resource, stat: int, player_index: int, current_value: float) -> int:
	var decreases: bool = false
	for effect in item.effects:
		if not is_instance_valid(effect) or effect.key_hash != stat:
			continue
		var change: float = 0.0
		if effect.storage_method == Effect.StorageMethod.SUM:
			change = effect.get_applied_value(player_index)
		elif effect.storage_method == Effect.StorageMethod.REPLACE:
			change = effect.value - current_value
		if change > 0.0:
			return 1
		if change < 0.0:
			decreases = true
		current_value += change
	return -1 if decreases else 0


static func update(parent: Control, icon: Texture) -> TextureRect:
	var badge: TextureRect = parent.get_node_or_null(BADGE_NAME) as TextureRect
	if icon == null:
		if badge != null:
			parent.remove_child(badge)
			badge.queue_free()
		return null
	if badge == null:
		badge = TextureRect.new()
		badge.name = BADGE_NAME
		badge.expand = true
		badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(badge)
	badge.texture = icon
	return badge
