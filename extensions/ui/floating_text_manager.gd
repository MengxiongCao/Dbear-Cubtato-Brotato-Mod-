extends "res://visual_effects/floating_text/floating_text_manager.gd"


func on_stat_added(stat: int, value: int, db_mod: float, player_index: int, pos_sounds: Array = stat_pos_sounds, neg_sounds: Array = stat_neg_sounds) -> void:
	var icon: Texture = _cubtato_get_secondary_stat_icon(stat)
	if icon == null:
		.on_stat_added(stat, value, db_mod, player_index, pos_sounds, neg_sounds)
		return
	if player_index < 0 or player_index >= players.size() or value == 0 or stat in ignored_stats:
		return
	var player: Node2D = players[player_index]
	if not is_instance_valid(player) or player.dead:
		return
	var pos: Vector2 = player.global_position - Vector2(0, 50) - players_add_stats_count[player_index] * offset
	players_add_stats_count[player_index] += 1
	display_icon(value, icon, pos_sounds, neg_sounds, pos, direction, db_mod, player_index, value > 0)


func _cubtato_get_secondary_stat_icon(stat: int) -> Texture:
	var item_id: String
	match stat:
		Keys.explosion_damage_hash:
			item_id = "item_dynamite"
		Keys.explosion_size_hash:
			item_id = "item_plastic_explosive"
		Keys.weapon_slot_hash:
			return ItemService.weapon_slot_upgrade_data.icon
		_:
			return null
	var item: Resource = ItemService.get_element(ItemService.base_game_item_set.items, Keys.generate_hash(item_id))
	return item.icon if item != null else null
