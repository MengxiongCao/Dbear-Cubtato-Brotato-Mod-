extends "res://mods-unpacked/Dbear-Cubtato/shared/effects/cubtato_base_effect.gd"

const MAX_HONEY_PUDDLES: int = 40

export(PackedScene) var puddle_scene: PackedScene
export(float, 0.1, 20.0) var puddle_lifetime: float = 2.5
export(float, 0.1, 10.0) var puddle_scale: float = 2.6
export(int, 0, 10000) var explosion_damage: int = 8
export(float, 0.0, 10.0, 0.05) var explosion_scaling: float = 0.9
export(Resource) var explosion_effect: Resource

var _explosion_stats: Resource


static func get_id() -> String:
	return "cubtato_honey_puddle"


func _get_explosion_stats() -> Resource:
	if _explosion_stats == null:
		_explosion_stats = WeaponStats.new()
	_explosion_stats.damage = explosion_damage
	_explosion_stats.scaling_stats = [[Keys.stat_elemental_damage_hash, explosion_scaling]]
	return _explosion_stats


func get_args(player_index: int) -> Array:
	var index: int = RunData.DUMMY_PLAYER_INDEX if player_index < 0 else player_index
	var stats: Resource = _get_explosion_stats()
	var damage: int = WeaponService.get_explosion_damage(stats, index)
	var scaling: String = WeaponService.get_scaling_stats_icon_text(stats.scaling_stats)
	return [str(value), str(puddle_lifetime), str(damage) + " (" + scaling + ")"]


func get_args_tool() -> Array:
	return [str(value), str(puddle_lifetime), str(explosion_damage) + " (+" + str(explosion_scaling * 100) + "% " + tr("STAT_ELEMENTAL_DAMAGE") + ")"]


func cubtato_on_projectile_hit(room: Node, pos: Vector2, player_index: int) -> void:
	if puddle_scene == null or value <= 0:
		return
	# 通用对象池按场景 ID 分组，蜂蜜独立计数。
	var spawner: Node = room._gpe_spawner
	var puddle: Node = spawner._get_pooled_puddle(puddle_scene, MAX_HONEY_PUDDLES, room._gpe_container)
	if puddle != null:
		puddle.global_position = pos
		puddle.init_honey(self, player_index)


func cubtato_explode_at(pos: Vector2, player_index: int) -> void:
	if explosion_effect == null or explosion_damage <= 0 or player_index < 0 or player_index >= RunData.get_player_count():
		return
	var stats: Resource = _get_explosion_stats()
	var args: Reference = WeaponServiceExplodeArgs.new()
	args.pos = pos
	args.damage = WeaponService.get_explosion_damage(stats, player_index)
	args.scaling_stats = stats.scaling_stats
	args.accuracy = 1.0
	args.crit_damage = 1.0
	args.from_player_index = player_index
	var blast: Node = WeaponService.cubtato_explode_owned(explosion_effect, args)
	# 某些模组在物理帧延迟挂回池对象。原版的 set_damage/set_area 会跳过尚未入树的实例。
	if is_instance_valid(blast) and not blast.is_inside_tree():
		blast.set_deferred("global_position", pos)
		blast.call_deferred("set_damage", args)
		blast.call_deferred("set_area", explosion_effect.scale)


func serialize() -> Dictionary:
	var data: Dictionary = .serialize()
	data["puddle_scene"] = puddle_scene.resource_path if puddle_scene != null else ""
	data["puddle_lifetime"] = puddle_lifetime
	data["puddle_scale"] = puddle_scale
	data["explosion_damage"] = explosion_damage
	data["explosion_scaling"] = explosion_scaling
	data["explosion_effect"] = explosion_effect.resource_path if explosion_effect != null else ""
	return data


func deserialize_and_merge(data: Dictionary) -> void:
	.deserialize_and_merge(data)
	var path: String = data.get("puddle_scene", "")
	if not path.empty() and ResourceLoader.exists(path, "PackedScene"):
		puddle_scene = load(path)
	puddle_lifetime = float(data.get("puddle_lifetime", puddle_lifetime))
	puddle_scale = float(data.get("puddle_scale", puddle_scale))
	explosion_damage = int(data.get("explosion_damage", explosion_damage))
	explosion_scaling = float(data.get("explosion_scaling", explosion_scaling))
	var explosion_path: String = data.get("explosion_effect", "")
	if not explosion_path.empty() and ResourceLoader.exists(explosion_path):
		explosion_effect = load(explosion_path)
