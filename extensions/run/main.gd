extends "res://main.gd"

const CUBTATO_GRANT_ITEM_PATH: String = "res://mods-unpacked/Dbear-Cubtato/shared/effects/item_consumable/grant_item.gd"
var _cubtato_tree_throw_hash: int = Keys.generate_hash("cubtato_tree_throw")
var _cubtato_temp_lose_stat_when_tree_cut_hash: int = Keys.generate_hash("cubtato_temp_lose_stat_when_tree_cut")
var _cubtato_tree_cut_counts: Array = [0, 0, 0, 0]
var _cubtato_tree_cut_wave: int = -1


# 保留传入果实的所有原版效果和地图贴图；只有能发放道具才创建替代品。
func cubtato_make_item_consumable(fruit: Resource, item_id_hash: int, player_index: int) -> Resource:
	var grant: Script = load(CUBTATO_GRANT_ITEM_PATH)
	var item: Resource = grant.find_item(item_id_hash)
	if item == null or item.icon == null or not grant.can_grant_item(item, player_index) or not RunData.can_pick_up_consumable(fruit, player_index):
		return fruit
	var data: Resource = fruit.duplicate()
	var effect: Resource = grant.new()
	effect.key = item.my_id
	effect._generate_hashes()
	data.effects = fruit.effects + [effect]
	data.icon = item.icon
	return data


# 不传落点时，掉在一位有道具空额的玩家附近（没有空额时用第一位存活玩家）。
func cubtato_spawn_item_consumable(item_id_hash: int, spawn_pos = null) -> void:
	if _cleaning_up or consumable_scene == null or not is_instance_valid(_consumables_container):
		return
	var players: Array = _get_live_players()
	if players.empty():
		return

	var fruit: Resource = ItemService.get_element(ItemService.consumables, Keys.consumable_fruit_hash)
	if fruit == null:
		return
	var data: Resource = fruit.duplicate()
	var background: Resource = RunData.get_background()
	if background != null:
		data.icon = background.get_zone_consumable_sprite(fruit)

	var receiver: Node2D = players[0]
	for player in players:
		var replacement: Resource = cubtato_make_item_consumable(data, item_id_hash, player.player_index)
		if replacement != data:
			receiver = player
			data = replacement
			break

	var origin: Vector2 = receiver.global_position
	var pos: Vector2 = origin
	if spawn_pos is Vector2:
		pos = spawn_pos
	else:
		var map_size: Vector2 = ZoneService.get_current_zone_rect().size
		if map_size.x > 0.0 and map_size.y > 0.0:
			pos = ZoneService.get_rand_pos_in_area(origin, 70.0, 32.0)
	spawn_consumable(data, pos, origin)


func _on_neutral_died(neutral: Neutral, args: Entity.DieArgs) -> void:
	if not _cleaning_up and not args.cleaning_up and neutral.can_drop_loot and neutral.has_meta("cubtato_last_tree_hit"):
		var index: int = args.killed_by_player_index
		if index < 0:
			index = neutral.get_meta("cubtato_last_tree_hit")
		if index >= 0 and index < RunData.get_player_count():
			neutral.set_meta("cubtato_fruit_receiver", index)
			_cubtato_on_tree_cut(index)
			var effects: Array = RunData.get_player_effects(index).get(_cubtato_tree_throw_hash, [])
			if not effects.empty():
				call_deferred("_cubtato_throw_cut_tree", neutral, index, effects)
	._on_neutral_died(neutral, args)


func _cubtato_on_tree_cut(index: int) -> void:
	var entries: Array = RunData.get_player_effects(index).get(_cubtato_temp_lose_stat_when_tree_cut_hash, [])
	if entries.empty():
		return
	if RunData.current_wave != _cubtato_tree_cut_wave:
		_cubtato_tree_cut_wave = RunData.current_wave
		_cubtato_tree_cut_counts = [0, 0, 0, 0]
	while _cubtato_tree_cut_counts.size() <= index:
		_cubtato_tree_cut_counts.append(0)
	_cubtato_tree_cut_counts[index] = int(_cubtato_tree_cut_counts[index]) + 1
	var cut_count: int = _cubtato_tree_cut_counts[index]
	for entry in entries:
		if not entry is Array or entry.size() < 3:
			continue
		var interval: int = int(entry[2])
		if interval <= 0 or cut_count % interval != 0:
			continue
		TempStats.add_stat(int(entry[0]), int(entry[1]), index)


func _cubtato_throw_cut_tree(tree: Node, index: int, effects: Array) -> void:
	if _cleaning_up or not is_instance_valid(tree) or not is_instance_valid(tree.sprite) or index < 0 or index >= _players.size():
		return
	var player: Node = _players[index]
	if not is_instance_valid(player) or player.dead:
		return
	var origin: Vector2 = tree.global_position
	for effect in effects:
		if effect.weapon_stats == null or effect.weapon_stats.projectile_scene == null:
			continue
		var stats: Resource = WeaponService.init_ranged_pet_stats(effect.weapon_stats, index)
		var target: Node2D = _cubtato_get_tree_target(origin, stats.max_range)
		var landing: Vector2 = origin
		if target != null:
			landing = target.global_position
		else:
			var bounds: Rect2 = ZoneService.get_current_zone_rect()
			if bounds.size.x > 0.0 and bounds.size.y > 0.0:
				landing = ZoneService.get_rand_pos_in_area(origin, 280.0, 40.0)
		var shot: Reference = WeaponServiceSpawnProjectileArgs.new()
		shot.from_player_index = index
		shot.damage_tracking_key_hash = Keys.generate_hash("character_cubtato_teddy")
		var projectile: Node = WeaponService.cubtato_spawn_owned_projectile(origin, stats, (landing - origin).angle(), player, shot)
		if is_instance_valid(projectile) and projectile.has_method("launch_tree"):
			projectile.cubtato_target = target if is_instance_valid(target) else null
			var blast_damage: int = WeaponService.get_explosion_damage(effect.weapon_stats, index)
			projectile.launch_tree(tree, landing, effect.explosion_effect, blast_damage, self)


func _cubtato_get_tree_target(origin: Vector2, max_range: float) -> Node2D:
	var range_squared: float = max_range * max_range
	var best_target: Node2D = null
	var best_health: int = -1
	var best_distance_squared: float = INF
	for enemy in _entity_spawner.get_all_enemies():
		if not is_instance_valid(enemy) or enemy.dead or enemy._pending_die or enemy._is_charmed:
			continue
		var distance_squared: float = origin.distance_squared_to(enemy.global_position)
		if distance_squared > range_squared:
			continue
		var health: int = enemy.current_stats.health
		if health > best_health or (health == best_health and distance_squared < best_distance_squared):
			best_target = enemy
			best_health = health
			best_distance_squared = distance_squared
	return best_target
