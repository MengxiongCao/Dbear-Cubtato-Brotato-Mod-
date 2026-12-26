extends "res://mods-unpacked/Dbear-Cubtato/shared/effects/cubtato_base_effect.gd"

export(Resource) var weapon_stats
export(Resource) var explosion_effect


static func get_id() -> String:
	return "cubtato_tree_throw"


func get_args(player_index: int) -> Array:
	if weapon_stats == null:
		return ["0"]
	var index: int = RunData.DUMMY_PLAYER_INDEX if player_index < 0 else player_index
	var stats: Resource = WeaponService.init_ranged_pet_stats(weapon_stats, index)
	stats.nb_projectiles = 1
	# 用原版爆炸伤害公式，不把百分比伤害再乘一次。
	stats.damage = WeaponService.get_explosion_damage(weapon_stats, index)
	stats.displayed_damage_range = []
	return [stats.get_damage_text(weapon_stats, index, [])]


func serialize() -> Dictionary:
	var data: Dictionary = .serialize()
	if weapon_stats != null:
		data["weapon_stats"] = weapon_stats.serialize()
	if explosion_effect != null:
		data["explosion_effect"] = explosion_effect.resource_path
		data["explosion_settings"] = explosion_effect.serialize()
	return data


func deserialize_and_merge(data: Dictionary) -> void:
	.deserialize_and_merge(data)
	if data.get("weapon_stats") is Dictionary:
		weapon_stats = load("res://weapons/weapon_stats/ranged_weapon_stats.gd").new()
		weapon_stats.deserialize_and_merge(data["weapon_stats"])
	var path: String = str(data.get("explosion_effect", ""))
	if data.get("explosion_settings") is Dictionary and ResourceLoader.exists(str(data["explosion_settings"].get("explosion_scene", ""))):
		explosion_effect = load("res://effects/weapons/exploding_effect.gd").new()
		explosion_effect.deserialize_and_merge(data["explosion_settings"])
	elif not path.empty() and ResourceLoader.exists(path):
		explosion_effect = load(path)
