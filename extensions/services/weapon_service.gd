extends "res://singletons/weapon_service.gd"


const ATTACK_STATES: String = "cubtato_attack_states"
const CARRIED_HIT: String = "cubtato_carried_weapon_hit"
const FIXED_DAMAGE: String = "cubtato_fixed_hit_damage"
const HITBOX_PLAYER_INDEX: String = "cubtato_player_index"
const ORIGINAL_PROJECTILE_PLAYER_INDEX: String = "cubtato_original_projectile_player_index"
const REARM_POOLED_EXPLOSION: String = "cubtato_rearm_pooled_explosion"

var cubtato_attack_effect_slots: Array = []
var cubtato_attack_context: Dictionary = {}


func cubtato_on_weapon_shot(weapon: Node, attack_id: int) -> void:
	if cubtato_attack_effect_slots.empty() or not is_instance_valid(weapon) or not weapon is Weapon or weapon.weapon_pos < 0:
		return
	var player_index: int = weapon.player_index
	if player_index < 0 or player_index >= RunData.get_player_count():
		return
	var player_effects: Dictionary = RunData.get_player_effects(player_index)
	var handlers: Array = []
	var fixed_damage: int = -1
	for slot in cubtato_attack_effect_slots:
		var effects: Array = player_effects.get(slot, [])
		for effect in effects:
			if not is_instance_valid(effect) or not effect.has_method("cubtato_on_weapon_shot"):
				continue
			var state: Dictionary = effect.cubtato_on_weapon_shot(weapon, attack_id)
			if state.empty():
				continue
			handlers.append([effect, state])
			var amount: int = int(state.get("fixed_damage", -1))
			if amount >= 0 and (fixed_damage < 0 or amount < fixed_damage):
				fixed_damage = amount
	if handlers.empty():
		return
	# 状态跟随武器和攻击编号。同一轮齐射、穿透和延迟爆炸共享它。
	var attacks: Dictionary = weapon.get_meta(ATTACK_STATES) if weapon.has_meta(ATTACK_STATES) else {}
	attacks[attack_id] = {"handlers": handlers, "fixed_damage": fixed_damage}
	weapon.set_meta(ATTACK_STATES, attacks)


func cubtato_get_attack_context(hitbox: Area2D) -> Dictionary:
	if hitbox.has_meta(CARRIED_HIT):
		return hitbox.get_meta(CARRIED_HIT)
	var weapon = hitbox.from
	if not is_instance_valid(weapon) or not weapon.has_meta(ATTACK_STATES):
		return {}
	var attack_id: int = hitbox.player_attack_id
	var attack: Dictionary = weapon.get_meta(ATTACK_STATES).get(attack_id, {})
	if attack.empty():
		return {}
	return {
		"weapon": weakref(weapon), "player_index": weapon.player_index, "attack_id": attack_id,
		"effects": hitbox.effects, "handlers": attack["handlers"], "fixed_damage": attack["fixed_damage"]
	}


func cubtato_on_weapon_contact(target: Node2D, hitbox: Area2D) -> Dictionary:
	var context: Dictionary = cubtato_get_attack_context(hitbox)
	if context.has("handlers"):
		for handler in context["handlers"]:
			if handler[0].has_method("cubtato_on_weapon_contact"):
				handler[0].cubtato_on_weapon_contact(target, hitbox, context, handler[1])
	return context


func cubtato_show_attack_feedback(actor_ref: WeakRef, scene: PackedScene, node_name: String, properties: Dictionary) -> void:
	var actor: Node = actor_ref.get_ref()
	if scene == null or not is_instance_valid(actor) or not actor.is_inside_tree() or ("cleaning_up" in actor and actor.cleaning_up):
		return
	var old: Node = actor.get_node_or_null(NodePath(node_name))
	if old != null:
		actor.remove_child(old)
		old.queue_free()
	var feedback: Node = scene.instance()
	if feedback == null:
		return
	feedback.name = node_name
	for property in properties:
		feedback.set(property, properties[property])
	actor.add_child(feedback)


func cubtato_get_source_player_index(source: Node) -> int:
	if is_instance_valid(source) and "player_index" in source:
		var index: int = source.player_index
		if index >= 0 and index < RunData.get_player_count():
			return index
	return -1


func _cubtato_get_player_source(index: int, preferred: Node = null) -> Node:
	if index < 0 or index >= RunData.get_player_count():
		return null
	if is_instance_valid(preferred) and not preferred is PlayerExplosion and cubtato_get_source_player_index(preferred) == index:
		return preferred
	var room: Node = get_tree().current_scene
	if is_instance_valid(room) and "_players" in room and index < room._players.size():
		var actor = room._players[index]
		if is_instance_valid(actor) and cubtato_get_source_player_index(actor) == index:
			return actor
	return null


func cubtato_spawn_owned_projectile(pos: Vector2, stats: Resource, direction: float, source: Node, args: Reference) -> Node:
	var index: int = args.from_player_index
	var owner: Node = _cubtato_get_player_source(index, source)
	if owner == null:
		return null
	var projectile: Node = spawn_projectile(pos, stats, direction, owner, args)
	_cubtato_record_projectile_owner(projectile, index, args.deferred)
	return projectile


func manage_special_spawn_projectile(entity_from, weapon_stats: RangedWeaponStats, direction: float, auto_target_enemy: bool, entity_spawner_ref: EntitySpawner, from: Node, args: WeaponServiceSpawnProjectileArgs = _default_spawn_projectile_args) -> Node:
	if not is_instance_valid(from) or not from is PlayerExplosion or not from._hitbox.has_meta(HITBOX_PLAYER_INDEX):
		return .manage_special_spawn_projectile(entity_from, weapon_stats, direction, auto_target_enemy, entity_spawner_ref, from, args)
	var index: int = from._hitbox.get_meta(HITBOX_PLAYER_INDEX)
	# 爆炸回收会清空自己的编号。派生弹改由不会随爆炸回收的玩家持有。
	var owner: Node = _cubtato_get_player_source(index)
	if owner == null and is_instance_valid(from.source):
		owner = _cubtato_get_player_source(index, from.source)
	args.from_player_index = index
	var projectile: Node = .manage_special_spawn_projectile(entity_from, weapon_stats, direction, auto_target_enemy, entity_spawner_ref, owner, args)
	_cubtato_record_projectile_owner(projectile, index, true)
	return projectile


func _cubtato_record_projectile_owner(projectile: Node, index: int, deferred: bool) -> void:
	if not is_instance_valid(projectile):
		return
	_cubtato_set_projectile_player_index(projectile, index)
	if deferred:
		# 原版先排入 shoot_ex；新实例和从池中取出的实例都要在它之后写入。
		call_deferred("cubtato_bind_projectile_hitbox", projectile, index)
	else:
		cubtato_bind_projectile_hitbox(projectile, index)


func cubtato_bind_projectile_hitbox(projectile: Node, index: int) -> void:
	if not is_instance_valid(projectile) or not is_instance_valid(projectile._hitbox):
		return
	_cubtato_set_projectile_player_index(projectile, index)
	var hitbox: Area2D = projectile._hitbox
	hitbox.set_meta(HITBOX_PLAYER_INDEX, index)
	if not is_instance_valid(hitbox.from):
		# 没有可引用的玩家节点时，投射物自己的编号也能满足原版命中流程。
		hitbox.from = projectile
	if not projectile.is_connected("tree_exiting", self, "_cubtato_clear_projectile_owner"):
		projectile.connect("tree_exiting", self, "_cubtato_clear_projectile_owner", [projectile, hitbox], CONNECT_ONESHOT)


func _cubtato_set_projectile_player_index(projectile: Node, index: int) -> void:
	if not projectile.has_meta(ORIGINAL_PROJECTILE_PLAYER_INDEX):
		projectile.set_meta(ORIGINAL_PROJECTILE_PLAYER_INDEX, projectile.player_index)
	projectile.player_index = index


func _cubtato_clear_projectile_owner(projectile: Node, hitbox: Area2D) -> void:
	_cubtato_clear_hitbox_owner(hitbox)
	if projectile.has_meta(ORIGINAL_PROJECTILE_PLAYER_INDEX):
		projectile.player_index = projectile.get_meta(ORIGINAL_PROJECTILE_PLAYER_INDEX)
		projectile.remove_meta(ORIGINAL_PROJECTILE_PLAYER_INDEX)


func cubtato_get_hitbox_player_index(hitbox: Area2D) -> int:
	if is_instance_valid(hitbox) and hitbox.has_meta(HITBOX_PLAYER_INDEX):
		return hitbox.get_meta(HITBOX_PLAYER_INDEX)
	return -1


func _cubtato_clear_hitbox_owner(hitbox: Area2D) -> void:
	if is_instance_valid(hitbox) and hitbox.has_meta(HITBOX_PLAYER_INDEX):
		hitbox.remove_meta(HITBOX_PLAYER_INDEX)


func cubtato_explode_owned(effect: Resource, args: Reference) -> Node:
	if effect == null or effect.explosion_scene == null or args.from_player_index < 0 or args.from_player_index >= RunData.get_player_count():
		return null
	var blast: Node = explode(effect, args)
	_cubtato_bind_owned_explosion(blast, args.from_player_index)
	return blast


func _cubtato_bind_owned_explosion(blast: Node, index: int) -> void:
	blast._hitbox.set_meta(HITBOX_PLAYER_INDEX, index)
	if not blast.is_connected("tree_exiting", self, "_cubtato_close_owned_explosion"):
		blast.connect("tree_exiting", self, "_cubtato_close_owned_explosion", [blast._hitbox], CONNECT_ONESHOT)


func _cubtato_close_owned_explosion(hitbox: Area2D) -> void:
	hitbox.active = false
	hitbox.set_meta(REARM_POOLED_EXPLOSION, true)
	_cubtato_clear_hitbox_owner(hitbox)


func cubtato_spawn_fixed_explosion(effect: Resource, player_index: int, target_position: Vector2, damage: int) -> void:
	var room: Node = get_tree().current_scene
	if effect == null or effect.explosion_scene == null or not is_instance_valid(room) or not "_cleaning_up" in room or room._cleaning_up:
		return
	if player_index < 0 or player_index >= RunData.get_player_count():
		return
	var args: Reference = WeaponServiceExplodeArgs.new()
	args.pos = target_position
	args.damage = damage
	args.accuracy = 1.0
	args.crit_damage = 1.0
	args.from_player_index = player_index
	args.scaling_stats = []
	var blast: Node = cubtato_explode_owned(effect, args)
	blast._hitbox.set_meta(FIXED_DAMAGE, damage)


func cubtato_spawn_projectiles_with_weapon_damage(weapon: Node, template: Resource, positions: Array, attack_id: int, damage_tracking_key_hash: int = Keys.empty_hash, extra_init_effect: Resource = null, source_projectile: Node = null) -> void:
	if template == null or template.projectile_scene == null or positions.empty():
		return
	var stats: Resource = template.duplicate()
	var weapon_stats: Resource = weapon.current_stats
	var source_hitbox: Area2D = null
	if is_instance_valid(source_projectile) and is_instance_valid(source_projectile._hitbox) and source_projectile._weapon_stats != null:
		weapon_stats = source_projectile._weapon_stats
		source_hitbox = source_projectile._hitbox
	var damage_stats: Resource = weapon_stats
	var explosion_damage_delta: int = 0
	if extra_init_effect != null and weapon.stats != null:
		# 原始武器属性、套组和词条走原版初始化，附加效果仅用于计算伤害。
		# 不把初始化用的爆炸效果附到子弹命中箱，避免命中时再次生成落星爆炸。
		var init_args: Reference = WeaponServiceInitStatsArgs.new()
		init_args.sets = weapon.weapon_sets
		init_args.effects = weapon.effects.duplicate()
		var base_stats: Resource = weapon.stats
		if source_hitbox != null:
			# 使用真实子弹的伤害作为基础，只通过原版两次初始化的差值取得额外爆炸加成。
			# 碳素弓的原始 stats 默认是远程属性，重新初始化时必须使用这一箭实际选中的属性。
			if not extra_init_effect is ExplodingEffect or Utils.get_stat(Keys.explosion_damage_hash, weapon.player_index) != 0:
				if source_projectile.has_meta("carbon_bow_stat") and base_stats is RangedWeaponStats:
					base_stats = base_stats.duplicate()
					var coefficient: float = base_stats.scaling_stats[0][1] if not base_stats.scaling_stats.empty() else 1.0
					base_stats.scaling_stats = [[int(source_projectile.get_meta("carbon_bow_stat")), coefficient]]
				var normal_stats: Resource = _cubtato_init_weapon_stats(base_stats, weapon, init_args)
				init_args.effects.append(extra_init_effect)
				var explosion_stats: Resource = _cubtato_init_weapon_stats(base_stats, weapon, init_args)
				explosion_damage_delta = explosion_stats.damage - normal_stats.damage
		else:
			init_args.effects.append(extra_init_effect)
			damage_stats = _cubtato_init_weapon_stats(base_stats, weapon, init_args)
	# 只使用已初始化的伤害和 scaling_stats，落地时不重复计算属性加成。
	stats.damage = damage_stats.damage
	stats.scaling_stats = damage_stats.scaling_stats
	stats.accuracy = weapon_stats.accuracy
	stats.crit_chance = weapon_stats.crit_chance
	stats.crit_damage = weapon_stats.crit_damage
	stats.burning_data = weapon_stats.burning_data
	stats.is_healing = weapon_stats.is_healing
	stats.effect_scale = weapon_stats.effect_scale
	stats.speed_percent_modifier = weapon_stats.speed_percent_modifier
	if source_hitbox != null:
		stats.damage = int(max(1, source_hitbox.damage + explosion_damage_delta))
		stats.scaling_stats = source_hitbox.scaling_stats.duplicate(true)
		stats.accuracy = source_hitbox.accuracy
		stats.crit_chance = source_hitbox.crit_chance
		stats.crit_damage = source_hitbox.crit_damage
		stats.burning_data = source_hitbox.burning_data
		stats.is_healing = source_hitbox.is_healing
		stats.effect_scale = source_hitbox.effect_scale
		stats.speed_percent_modifier = source_hitbox.speed_percent_modifier
	var args: Reference = WeaponServiceSpawnProjectileArgs.new()
	args.effects = weapon.effects
	args.from_player_index = weapon.player_index
	args.damage_tracking_key_hash = damage_tracking_key_hash
	for pos in positions:
		var shot: Node = cubtato_spawn_owned_projectile(pos, stats, 0.0, weapon, args)
		if is_instance_valid(shot):
			shot._hitbox.player_attack_id = attack_id


func _cubtato_init_weapon_stats(base_stats: Resource, weapon: Node, args: Reference) -> Resource:
	if base_stats is RangedWeaponStats:
		return init_ranged_stats(base_stats, weapon.player_index, false, args)
	if base_stats is MeleeWeaponStats:
		return init_melee_stats(base_stats, weapon.player_index, args)
	return weapon.current_stats


func explode(effect: ExplodingEffect, args: WeaponServiceExplodeArgs) -> Node:
	var blast: Node = .explode(effect, args)
	var hitbox: Area2D = blast._hitbox
	if hitbox.has_meta(REARM_POOLED_EXPLOSION):
		hitbox.active = true
		hitbox.remove_meta(REARM_POOLED_EXPLOSION)
	if hitbox.has_meta(FIXED_DAMAGE):
		hitbox.remove_meta(FIXED_DAMAGE)
	if hitbox.has_meta(CARRIED_HIT):
		hitbox.remove_meta(CARRIED_HIT)

	# 派生爆炸沿用原攻击状态，不另外触发出手回调。
	var context: Dictionary = cubtato_attack_context
	if not context.empty():
		var weapon: Node = context["weapon"].get_ref()
		if is_instance_valid(weapon) and (context["effects"].has(effect) or weapon.effects.has(effect)) and args.from_player_index == weapon.player_index:
			_cubtato_tag_explosion(blast, context)
			_cubtato_bind_owned_explosion(blast, args.from_player_index)
			if context.get("forward_weapon_signals", false):
				_cubtato_connect_explosion(blast, weapon, context["attack_id"])
	return blast


func cubtato_inherit_weapon_explosion(blast: Node, shot_hitbox: Area2D, weapon: Node) -> void:
	var hitbox: Area2D = blast._hitbox
	hitbox.effects = shot_hitbox.effects
	hitbox.projectiles_on_hit = shot_hitbox.projectiles_on_hit
	hitbox.effect_scale = shot_hitbox.effect_scale
	hitbox.speed_percent_modifier = shot_hitbox.speed_percent_modifier
	# 原版燃烧瓶在投射物落地时生成火池，并不由通用命中效果处理。
	for effect in shot_hitbox.effects:
		if effect is FirePuddleOnHitEffect and effect.burning_data != null:
			var burning: Resource = init_burning_data(effect.burning_data, weapon.player_index)
			burning.from = weapon
			Utils.get_scene_node()._gpe_spawner.get_new_fire_puddle_at_pos(blast.global_position, burning, effect.puddle_scale, effect.puddle_lifetime, weapon.player_index)
	_cubtato_tag_explosion(blast, {
		"weapon": weakref(weapon), "attack_id": shot_hitbox.player_attack_id,
		"fixed_damage": -1, "forward_weapon_signals": true, "effects": hitbox.effects
	})
	_cubtato_connect_explosion(blast, weapon, shot_hitbox.player_attack_id)


func _cubtato_tag_explosion(blast: Node, context: Dictionary) -> void:
	blast._hitbox.set_meta(CARRIED_HIT, context)
	var amount: int = context["fixed_damage"]
	if amount >= 0:
		blast._hitbox.set_meta(FIXED_DAMAGE, amount)


func _cubtato_connect_explosion(blast: Node, weapon: Node, attack_id: int) -> void:
	var hitbox: Area2D = blast._hitbox
	var weapon_ref: WeakRef = weakref(weapon)
	blast.connect("hit_something", self, "_cubtato_weapon_hit", [weapon_ref, hitbox, attack_id])
	blast.connect("killed_something", self, "_cubtato_weapon_killed", [weapon_ref, hitbox, attack_id])
	hitbox.connect("critically_hit_something", weapon, "_on_weapon_critically_hit_something")
	hitbox.connect("one_shot_something", weapon, "on_one_shot_something")
	hitbox.connect("added_gold_on_crit", weapon, "on_added_gold_on_crit")
	blast.connect("tree_exiting", self, "_cubtato_disconnect_explosion", [hitbox, weapon_ref], CONNECT_ONESHOT)


func _cubtato_weapon_hit(enemy: Node, damage: int, weapon_ref: WeakRef, hitbox: Area2D, attack_id: int) -> void:
	var weapon: Node = weapon_ref.get_ref()
	if not is_instance_valid(weapon) or not weapon.is_inside_tree():
		return
	hitbox.player_attack_id = attack_id if attack_id >= weapon._oldest_attack_id else -1
	RunData.manage_life_steal(weapon.current_stats, weapon.player_index)
	weapon.on_weapon_hit_something(enemy, damage, hitbox)


func _cubtato_weapon_killed(enemy: Node, weapon_ref: WeakRef, hitbox: Area2D, attack_id: int) -> void:
	var weapon: Node = weapon_ref.get_ref()
	if is_instance_valid(weapon) and weapon.is_inside_tree():
		hitbox.player_attack_id = attack_id if attack_id >= weapon._oldest_attack_id else -1
		weapon.on_killed_something(enemy, hitbox)


func _cubtato_disconnect_explosion(hitbox: Area2D, weapon_ref: WeakRef) -> void:
	var weapon: Node = weapon_ref.get_ref()
	if is_instance_valid(weapon):
		for connection in [["critically_hit_something", "_on_weapon_critically_hit_something"], ["one_shot_something", "on_one_shot_something"], ["added_gold_on_crit", "on_added_gold_on_crit"]]:
			if hitbox.is_connected(connection[0], weapon, connection[1]):
				hitbox.disconnect(connection[0], weapon, connection[1])
	hitbox.effects = []
	hitbox.projectiles_on_hit = []
	hitbox.effect_scale = 1.0
	hitbox.speed_percent_modifier = 0
	hitbox.player_attack_id = -1
	if hitbox.has_meta(CARRIED_HIT):
		hitbox.remove_meta(CARRIED_HIT)
