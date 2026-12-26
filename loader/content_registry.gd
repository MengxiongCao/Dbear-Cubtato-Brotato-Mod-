extends Reference

const SET_FIELDS: Array = ["items", "weapons", "characters", "stats", "challenges"]
const ITEM_FIELDS: Array = ["sets", "upgrades", "consumables", "entities", "bosses"]
const ZONE_FIELDS: Array = ["zones", "bosses"]
const BEHAVIOR_FIELDS: Array = ["scene_effect_behaviors", "player_effect_behaviors", "enemy_effect_behaviors"]


func install(template: Resource, groups: Array) -> bool:
	for existing in ItemService.update_data_list:
		if existing != null and existing.id == template.id:
			push_error("Dbear-Cubtato: item set ID already in use: " + template.id)
			return false

	# 只合并到运行时副本，避免把 DLC 内容写回已缓存的基础资源。
	var update: Resource = template.duplicate(false)
	var item_set: Resource = groups[0].item_set.duplicate(false)
	item_set.my_id = update.id
	item_set._generate_hashes()
	for field in SET_FIELDS:
		item_set.set(field, _merge_field(field, groups, update.id))
	update.item_set = item_set
	ItemService.update_data_list.append(update)
	_append_unique(ItemService.stats, item_set.stats, update.id)

	for group in groups:
		_register_fields(ItemService, ITEM_FIELDS, group, update.id)
		_register_fields(ZoneService, ZONE_FIELDS, group, update.id)
		_register_fields(EffectBehaviorService, BEHAVIOR_FIELDS, group, update.id)
		for translation in group.translations:
			if translation != null:
				TranslationServer.add_translation(translation)

	# 原版稍后从 update_data_list 读取挑战、默认解锁项和玩家已禁用的内容集。
	ItemService.invalidate_items_cache()
	ItemService.invalidate_weapons_cache()
	ItemService.invalidate_characters_cache()
	for group in groups:
		_add_starting_weapons(group.starting_weapons)
	return true


func _add_starting_weapons(rows: Array) -> void:
	if rows.empty():
		return
	# 按 ID 找到实际注册的资源，保留原版解锁和套组禁用判断。
	var weapons: Array = ItemService.weapons
	var characters: Array = ItemService.characters
	for row in rows:
		if not row is Array or row.size() < 2 or not row[0] is WeaponData:
			continue
		var weapon: Resource = ItemService.get_element_safe(weapons, row[0].my_id)
		if weapon == null:
			continue
		for i in range(1, row.size()):
			if not row[i] is CharacterData:
				continue
			var character: Resource = ItemService.get_element_safe(characters, row[i].my_id)
			if character == null:
				continue
			var choices: Array = character.starting_weapons
			if ItemService.get_element_safe(choices, weapon.my_id) == null:
				character.starting_weapons = choices.duplicate()
				character.starting_weapons.append(weapon)


func _merge_field(field: String, groups: Array, set_id: String) -> Array:
	var entries: Array = []
	for group in groups:
		entries.append_array(group.item_set.get(field))
	if entries.empty():
		return []

	# 别的套组已占用的 ID 不再注册，也不能改写原资源的 required_item_set。
	var reserved: Dictionary = {}
	_index(reserved, ItemService.base_game_item_set.get(field))
	for update in ItemService.update_data_list:
		if update != null and update.item_set != null:
			_index(reserved, update.item_set.get(field))
	var result: Array = []
	_append_unique(result, entries, set_id, reserved)
	return result


func _register_fields(service: Node, fields: Array, group: Resource, set_id: String) -> void:
	for field in fields:
		var entries: Array = group.get(field)
		if entries.empty():
			continue
		var target = service.get(field)
		if target is Array:
			_append_unique(target, entries, set_id)
		else:
			push_warning("Dbear-Cubtato: unavailable registry: " + field)


func _append_unique(target: Array, entries: Array, set_id: String, reserved: Dictionary = {}) -> void:
	if entries.empty():
		return
	var seen: Dictionary = {}
	_index(seen, target)
	for entry in entries:
		if entry == null:
			continue
		var key: String = _key(entry)
		if reserved.has(key):
			push_warning("Dbear-Cubtato: another item set already owns " + key)
			continue
		if seen.has(key):
			continue
		seen[key] = true
		if "required_item_set" in entry and entry.required_item_set == "":
			entry.required_item_set = set_id
		if entry.has_method("_generate_hashes"):
			entry._generate_hashes()
		elif entry.has_method("generate_hashes"):
			entry.generate_hashes()
		target.append(entry)


func _index(index: Dictionary, entries: Array) -> void:
	for entry in entries:
		if entry != null:
			index[_key(entry)] = true


func _key(entry: Resource) -> String:
	if "my_id" in entry and str(entry.my_id) != "":
		return "id:" + str(entry.my_id)
	if "stat_name" in entry and entry.stat_name != "":
		return "stat:" + entry.stat_name
	if entry.resource_path != "":
		return entry.resource_path
	return str(entry.get_instance_id())
