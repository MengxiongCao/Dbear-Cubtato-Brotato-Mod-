extends "res://items/global/effect.gd"

const FULL_HIT_DAMAGE_META: String = "cubtato_full_hit_damage"
const THROWN_ENEMY_SCENE: PackedScene = preload("res://mods-unpacked/Dbear-Cubtato/shared/projectiles/thrown_enemy/thrown_enemy_projectile.tscn")
const THROW_TARGET_RANGE: float = 3000.0

export(int) var threshold_percent: int = 180
export(int) var ranged_scaling_percent: int = 25
export(Resource) var explosion_effect


static func get_id() -> String:
	return "cubtato_throw_enemy_on_overkill"


func _cubtato_get_scaling_text() -> String:
	return WeaponService.get_scaling_stats_icon_text([[Keys.stat_ranged_damage_hash, ranged_scaling_percent / 100.0]])


func cubtato_get_threshold_percent() -> int:
	return threshold_percent


func cubtato_get_ranged_scaling_percent() -> int:
	return ranged_scaling_percent


func cubtato_get_explosion_effect() -> Resource:
	return explosion_effect


func get_args(_player_index: int) -> Array:
	return [str(threshold_percent), _cubtato_get_scaling_text()]


func get_args_tool() -> Array:
	return [str(threshold_percent), _cubtato_get_scaling_text()]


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
	_cubtato_throw_enemy(weapon, thing_hit, actual_damage)


func _cubtato_throw_enemy(weapon: Node, enemy: Enemy, actual_damage: int) -> void:
	var room: Node = Utils.get_scene_node()
	if not is_instance_valid(room) or ("_cleaning_up" in room and room._cleaning_up):
		return
	if explosion_effect == null or not is_instance_valid(enemy.sprite) or enemy.sprite.texture == null:
		return
	var player_index: int = weapon.player_index
	var origin: Vector2 = enemy.global_position
	var target: Node2D = null
	if room.has_method("_cubtato_get_tree_target"):
		target = room._cubtato_get_tree_target(origin, THROW_TARGET_RANGE)
	var landing: Vector2 = target.global_position if is_instance_valid(target) else origin

	var scaling: float = ranged_scaling_percent / 100.0
	var scaling_stats: Array = [[Keys.stat_ranged_damage_hash, scaling]]
	var ranged_bonus: float = Utils.get_stat(Keys.stat_ranged_damage_hash, player_index) * scaling
	# 爆炸基数是这一击的完整实际伤害；远程伤害按该效果的百分比追加，不再走其他爆炸倍率。
	var blast_damage: int = max(1, int(round(float(actual_damage) + ranged_bonus)))

	var thrown_stats: RangedWeaponStats = RangedWeaponStats.new()
	thrown_stats.projectile_scene = THROWN_ENEMY_SCENE
	thrown_stats.projectile_speed = 700
	thrown_stats.max_range = int(THROW_TARGET_RANGE)
	thrown_stats.accuracy = 1.0
	thrown_stats.crit_chance = 0.0
	thrown_stats.crit_damage = 1.0
	thrown_stats.damage = 0
	thrown_stats.scaling_stats = scaling_stats

	var player: Node = weapon
	if "_players" in room and player_index >= 0 and player_index < room._players.size() and is_instance_valid(room._players[player_index]):
		player = room._players[player_index]
	var shot: Reference = WeaponServiceSpawnProjectileArgs.new()
	shot.from_player_index = player_index
	shot.damage_tracking_key_hash = weapon.damage_tracking_key_hash
	var projectile: Node = WeaponService.cubtato_spawn_owned_projectile(origin, thrown_stats, 0.0, player, shot)
	if not is_instance_valid(projectile) or not projectile.has_method("launch_enemy"):
		return
	projectile.cubtato_target = target if is_instance_valid(target) else null
	projectile.launch_enemy(enemy, landing, explosion_effect, blast_damage, room, scaling_stats)
	# 敌人仍按原版流程死亡和结算掉落；只是不再显示原地的死亡图像，改由抛出的敌人图像代替。
	enemy.hide()


func serialize() -> Dictionary:
	var data: Dictionary = .serialize()
	data["threshold_percent"] = threshold_percent
	data["ranged_scaling_percent"] = ranged_scaling_percent
	if explosion_effect != null:
		data["explosion_effect"] = explosion_effect.resource_path
	return data


func deserialize_and_merge(data: Dictionary) -> void:
	.deserialize_and_merge(data)
	threshold_percent = int(data.get("threshold_percent", threshold_percent))
	ranged_scaling_percent = int(data.get("ranged_scaling_percent", ranged_scaling_percent))
	var path: String = str(data.get("explosion_effect", ""))
	if not path.empty() and ResourceLoader.exists(path):
		explosion_effect = load(path)
