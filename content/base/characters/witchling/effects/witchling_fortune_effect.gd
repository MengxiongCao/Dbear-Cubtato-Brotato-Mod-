extends "res://mods-unpacked/Dbear-Cubtato/shared/effects/cubtato_base_effect.gd"

export(int, 0, 100) var value2: int = 20
export(int, 0, 100) var star_count: int = 2
export(float, 0.0, 100.0, 0.1) var star_scaling: float = 5.0
export(int, 1, 100) var max_star_count: int = 3
export(String) var tracking_key: String = ""
export(PackedScene) var feedback_scene: PackedScene
export(Resource) var star_stats: Resource
export(Resource) var star_explosion_effect: Resource
export(PackedScene) var smoke_scene: PackedScene

enum Outcome { NORMAL, FAILURE, SUCCESS }
const LEGACY_DAMAGE_KEY: String = "cubtato_witchling_damage_dealt"


static func get_id() -> String:
	return "cubtato_witchling_fortune"


func cubtato_get_tracking_defaults() -> Dictionary:
	# 命中箱默认写入第 0 项，后两项分别记录魔法成功和失败。
	return {tracking_key: [0, 0, 0]} if not tracking_key.empty() else {}


func cubtato_migrate_tracking(tracked: Dictionary) -> void:
	if tracking_key.empty():
		return
	var key: int = Keys.generate_hash(tracking_key)
	var old_key: int = Keys.generate_hash(LEGACY_DAMAGE_KEY)
	var values = tracked.get(key)
	if values is Array and values.size() == 2:
		tracked[key] = [int(tracked.get(old_key, 0)), int(values[0]), int(values[1])]
	elif not tracked.has(key) and tracked.has(old_key):
		tracked[key] = [int(tracked[old_key]), 0, 0]
	tracked.erase(old_key)


func cubtato_on_weapon_shot(weapon: Node, attack_id: int) -> Dictionary:
	# 即使同一效果被复制，每次攻击仍只有一次小魔女判定。
	var equipped: Array = RunData.get_player_effects(weapon.player_index).get(Keys.generate_hash(cubtato_get_effect_slot()), [])
	if not equipped.empty() and equipped[0] != self:
		return {}
	var outcome: int = _pick_outcome(randi() % 100)
	if outcome == Outcome.NORMAL:
		return {}
	_restore_config()
	var succeeded: bool = outcome == Outcome.SUCCESS
	if not tracking_key.empty():
		RunData.add_tracked_value(weapon.player_index, Keys.generate_hash(tracking_key), 1, 1 if succeeded else 2)
	if feedback_scene != null and is_instance_valid(weapon._parent):
		WeaponService.call_deferred("cubtato_show_attack_feedback", weakref(weapon._parent), feedback_scene, "CubtatoWitchlingBubble", {"happy": succeeded})
	if succeeded:
		# 碳素弓在真正发射时才选用当前箭矢的变体属性。成功判定仍然发生在出手时，
		# 落星等首枚真实子弹初始化完毕后，再继承它的实际伤害和属性加成。
		if weapon.has_method("take_next_projectile_stat") and weapon.has_method("get_projectile_stats"):
			var behavior: Node = weapon._shooting_behavior
			if is_instance_valid(behavior) and behavior.has_signal("projectile_shot"):
				if behavior.is_connected("projectile_shot", self, "_on_magic_projectile_shot"):
					behavior.disconnect("projectile_shot", self, "_on_magic_projectile_shot")
				if behavior.connect("projectile_shot", self, "_on_magic_projectile_shot", [weakref(weapon), attack_id], CONNECT_ONESHOT) == OK:
					return {}
		_launch_stars(weapon, attack_id)
		return {}
	return {"fixed_damage": 1, "smoke_released": false}


func cubtato_on_weapon_contact(target: Node2D, hitbox: Area2D, context: Dictionary, state: Dictionary) -> void:
	if state["smoke_released"] or smoke_scene == null:
		return
	var room: Node = target.get_tree().current_scene
	if not is_instance_valid(room):
		return
	state["smoke_released"] = true
	var player: Node2D = WeaponService._cubtato_get_player_source(context.get("player_index", -1)) as Node2D
	var knockback_origin: Vector2 = player.global_position if is_instance_valid(player) else hitbox.global_position
	var direction: Vector2 = hitbox.knockback_direction
	if direction == Vector2.ZERO:
		direction = knockback_origin.direction_to(target.global_position)
	call_deferred("_spawn_smoke", weakref(room), target.global_position, knockback_origin, direction)


func _spawn_smoke(room_ref: WeakRef, origin: Vector2, knockback_origin: Vector2, direction: Vector2) -> void:
	var room: Node = room_ref.get_ref()
	if smoke_scene == null or not is_instance_valid(room) or not room.is_inside_tree() or not room.has_method("add_effect") or room._cleaning_up:
		return
	var effects: Node2D = room.get("_effects") as Node2D
	if not is_instance_valid(effects):
		return
	var smoke: Node2D = smoke_scene.instance()
	smoke.position = effects.to_local(origin)
	smoke.knockback_origin = knockback_origin
	smoke.hit_direction = direction
	room.add_effect(smoke)


func _pick_outcome(roll: int) -> int:
	# 一个随机数，默认 20% 失败、60% 普通、20% 成功。
	var failure: int = int(clamp(value2, 0, 100))
	var success: int = int(clamp(value, 0, 100 - failure))
	if roll < failure:
		return Outcome.FAILURE
	if roll >= 100 - success:
		return Outcome.SUCCESS
	return Outcome.NORMAL


func _on_magic_projectile_shot(projectile: Node, weapon_ref: WeakRef, attack_id: int) -> void:
	var weapon: Node = weapon_ref.get_ref()
	if is_instance_valid(weapon) and weapon.is_inside_tree() and is_instance_valid(projectile):
		_launch_stars(weapon, attack_id, projectile)


func _launch_stars(weapon: Node, attack_id: int, source_projectile: Node = null) -> void:
	var room: Node = weapon.get_tree().current_scene
	if star_stats == null or not is_instance_valid(room) or not "_entity_spawner" in room or room._cleaning_up:
		return
	var targets: Array = []
	for enemy in room._entity_spawner.get_all_enemies(false):
		if is_instance_valid(enemy) and enemy.is_inside_tree() and not enemy.dead and not enemy._pending_die and not enemy._is_charmed:
			targets.append(enemy)
	var positions: Array = []
	for _i in range(min(get_star_count(weapon.player_index), targets.size())):
		var index: int = randi() % targets.size()
		positions.append(targets[index].global_position)
		targets[index] = targets.back()
		targets.pop_back()
	WeaponService.cubtato_spawn_projectiles_with_weapon_damage(weapon, star_stats, positions, attack_id, Keys.generate_hash(tracking_key), star_explosion_effect, source_projectile)


func _restore_config() -> void:
	# 原版只反序列化 Effect 的数据，资产直接复用已注册 .tres 的导出引用。
	if feedback_scene != null and star_stats != null and star_explosion_effect != null and smoke_scene != null and not tracking_key.empty():
		return
	var template: Resource = cubtato_get_effect_template()
	if template == null or template == self:
		return
	if feedback_scene == null:
		feedback_scene = template.feedback_scene
	if star_stats == null:
		star_stats = template.star_stats
	if star_explosion_effect == null:
		star_explosion_effect = template.star_explosion_effect
	if smoke_scene == null:
		smoke_scene = template.smoke_scene
	if tracking_key.empty():
		tracking_key = template.tracking_key


func get_star_count(player_index: int) -> int:
	# 图鉴等界面没有实际玩家，显示基础数量即可。
	var count: float = star_count
	if player_index < 0 or player_index >= RunData.get_player_count():
		return int(clamp(count, 0, max_star_count))
	count += WeaponService.sum_scaling_stat_values([[Keys.generate_hash(key), star_scaling / 100.0]], player_index)
	return int(clamp(floor(count), 0, max_star_count))


func get_args(player_index: int) -> Array:
	var stat_hash: int = Keys.generate_hash(key)
	var scaling: String = Utils.get_scaling_stat_icon_text(stat_hash, star_scaling / 100.0, true) if ItemService.get_stat_small_icon(stat_hash) != null else str(star_scaling) + "% " + tr(key.to_upper())
	return [str(value) + "%", str(value2) + "%", str(get_star_count(player_index)) + "(" + scaling + ")", str(max_star_count)]


func serialize() -> Dictionary:
	var data: Dictionary = .serialize()
	data["value2"] = value2
	data["star_count"] = star_count
	data["star_scaling"] = star_scaling
	data["max_star_count"] = max_star_count
	data["tracking_key"] = tracking_key
	return data


func deserialize_and_merge(data: Dictionary) -> void:
	.deserialize_and_merge(data)
	value2 = int(data.get("value2", value2))
	star_count = int(data.get("star_count", star_count))
	star_scaling = float(data.get("star_scaling", star_scaling))
	max_star_count = int(max(1, data.get("max_star_count", max_star_count)))
	tracking_key = str(data.get("tracking_key", tracking_key))
	# 旧存档没有渐变配置时，采用效果资源上的新配置。
	if not data.has("arg_gradients"):
		var template: Resource = cubtato_get_effect_template()
		if template != null and template != self:
			arg_gradients = template.arg_gradients.duplicate(true)
	_restore_config()
