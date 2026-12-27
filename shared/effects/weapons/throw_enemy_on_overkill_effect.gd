extends "res://mods-unpacked/Dbear-Cubtato/shared/effects/cubtato_base_effect.gd"

const FULL_HIT_DAMAGE_META: String = "cubtato_full_hit_damage"

export(int) var threshold_percent: int = 180
export(Resource) var weapon_stats
export(Resource) var explosion_effect


static func get_id() -> String:
	return "cubtato_throw_enemy_on_overkill"


func cubtato_get_threshold_percent() -> int:
	return threshold_percent


func cubtato_get_weapon_stats() -> Resource:
	return weapon_stats


func cubtato_get_explosion_effect() -> Resource:
	return explosion_effect


func get_args(player_index: int) -> Array:
	if weapon_stats == null:
		return [str(threshold_percent), "0"]
	var index: int = RunData.DUMMY_PLAYER_INDEX if player_index < 0 else player_index
	var stats: Resource = WeaponService.init_ranged_pet_stats(weapon_stats, index)
	stats.nb_projectiles = 1
	# 和树投掷一样，描述中显示武器初始化后的实际爆炸伤害及远程缩放。
	stats.damage = WeaponService.get_explosion_damage(weapon_stats, index)
	stats.displayed_damage_range = []
	return [str(threshold_percent), stats.get_damage_text(weapon_stats, index, [])]


func get_args_tool() -> Array:
	if weapon_stats == null:
		return [str(threshold_percent), "0"]
	var scaling_text: String = get_scaling_stats_text_tool(weapon_stats.scaling_stats)
	return [str(threshold_percent), str(weapon_stats.damage) + " (" + scaling_text + ")"]


func serialize() -> Dictionary:
	var data: Dictionary = .serialize()
	data["threshold_percent"] = threshold_percent
	if weapon_stats != null:
		data["weapon_stats"] = weapon_stats.serialize()
	if explosion_effect != null:
		data["explosion_effect"] = explosion_effect.resource_path
	return data


func deserialize_and_merge(data: Dictionary) -> void:
	.deserialize_and_merge(data)
	threshold_percent = int(data.get("threshold_percent", threshold_percent))
	if data.get("weapon_stats") is Dictionary:
		weapon_stats = RangedWeaponStats.new()
		weapon_stats.deserialize_and_merge(data["weapon_stats"])
	var path: String = str(data.get("explosion_effect", ""))
	if not path.empty() and ResourceLoader.exists(path):
		explosion_effect = load(path)


# 任意携带本效果的武器在命中时都会调用此入口，包括挥砍、投射物和爆炸触发的武器命中。
func cubtato_on_weapon_hit_something(weapon: Node, thing_hit: Node, damage_dealt: int, hitbox: Hitbox) -> void:
	if not is_instance_valid(weapon) or not thing_hit is Enemy or thing_hit._is_charmed or thing_hit.dead:
		return
	if thing_hit.current_stats.health > 0 or not thing_hit.visible or not is_instance_valid(hitbox):
		return
	# 和原版食人魔一致：用击杀这一击的完整实际伤害判断是否达到最大生命值阈值。
	var actual_damage: int = int(hitbox.get_meta(FULL_HIT_DAMAGE_META, damage_dealt))
	if actual_damage < float(thing_hit.max_stats.health) * (float(threshold_percent) / 100.0):
		return
	_cubtato_throw_enemy(weapon, thing_hit)


func _cubtato_throw_enemy(weapon: Node, enemy: Enemy) -> void:
	var room: Node = Utils.get_scene_node()
	if not is_instance_valid(room) or ("_cleaning_up" in room and room._cleaning_up):
		return
	if weapon_stats == null or explosion_effect == null or not is_instance_valid(enemy.sprite) or enemy.sprite.texture == null:
		return

	var player_index: int = weapon.player_index
	var stats: RangedWeaponStats = WeaponService.init_ranged_pet_stats(weapon_stats, player_index)
	stats.nb_projectiles = 1
	var blast_damage: int = WeaponService.get_explosion_damage(weapon_stats, player_index)
	var origin: Vector2 = enemy.global_position
	var target: Node2D = null
	if room.has_method("_cubtato_get_tree_target"):
		target = room._cubtato_get_tree_target(origin, float(stats.max_range))
	var landing: Vector2 = target.global_position if is_instance_valid(target) else origin

	var player: Node = weapon
	if "_players" in room and player_index >= 0 and player_index < room._players.size() and is_instance_valid(room._players[player_index]):
		player = room._players[player_index]
	var shot: Reference = WeaponServiceSpawnProjectileArgs.new()
	shot.from_player_index = player_index
	shot.damage_tracking_key_hash = weapon.damage_tracking_key_hash
	var projectile: Node = WeaponService.cubtato_spawn_owned_projectile(origin, stats, 0.0, player, shot)
	if not is_instance_valid(projectile) or not projectile.has_method("launch_enemy"):
		return
	projectile.cubtato_target = target if is_instance_valid(target) else null
	projectile.cubtato_damage_tracking_key_hash = weapon.damage_tracking_key_hash
	projectile.launch_enemy(enemy, landing, explosion_effect, blast_damage, room)
	# 敌人仍按原版流程死亡和结算掉落；只是不再显示原地的死亡图像，改由抛出的敌人图像代替。
	enemy.hide()
