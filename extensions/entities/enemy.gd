extends "res://entities/units/enemies/enemy.gd"

const CUBTATO_FIXED_DAMAGE: String = "cubtato_fixed_hit_damage"
const CUBTATO_FULL_HIT_DAMAGE: String = "cubtato_full_hit_damage"

var _cubtato_honey_sources: Dictionary = {}
var _cubtato_honey_slow: float = 0.0


func cubtato_set_honey_slow(puddle: Node, percent: int) -> void:
	# 只在进出蜂蜜时更新，重叠取最强值，离开强池后恢复弱池的减速。
	if percent > 0:
		_cubtato_honey_sources[puddle] = percent
	elif not _cubtato_honey_sources.erase(puddle):
		return
	_cubtato_honey_slow = 0.0
	var strongest: Node = null
	for source in _cubtato_honey_sources:
		var amount: float = _cubtato_honey_sources[source] / 100.0
		if amount > _cubtato_honey_slow:
			_cubtato_honey_slow = amount
			strongest = source
	modulate = strongest.effect_color if strongest != null else Color.white


func cubtato_can_ignite_honey() -> bool:
	return _is_burning and not _is_charmed and not dead and not _pending_die


func set_burning(p_is_burning: bool) -> void:
	var ignited: bool = p_is_burning and not _is_burning
	.set_burning(p_is_burning)
	if ignited and not _cubtato_honey_sources.empty() and cubtato_can_ignite_honey():
		for puddle in _cubtato_honey_sources:
			if is_instance_valid(puddle):
				puddle.ignite()


func get_move_input() -> Vector2:
	# 仅影响主动移动，不改基础速度、原版减速计时或击退。
	var movement: Vector2 = .get_move_input()
	if _cubtato_honey_slow > 0.0 and not _is_charmed:
		movement *= 1.0 - _cubtato_honey_slow
	return movement


func respawn() -> void:
	_cubtato_honey_sources.clear()
	_cubtato_honey_slow = 0.0
	.respawn()


func hurt_area_entered_deferred(hitbox: Area2D) -> void:
	if not is_instance_valid(hitbox):
		return
	if get_parent() == null or not hitbox.active or not hitbox.deals_damage or hitbox.ignored_objects.has(self) or _pending_die or _is_charmed:
		.hurt_area_entered_deferred(hitbox)
		return
	var context: Dictionary = WeaponService.cubtato_on_weapon_contact(self, hitbox)
	if context.empty():
		.hurt_area_entered_deferred(hitbox)
		return

	var previous: Dictionary = WeaponService.cubtato_attack_context
	WeaponService.cubtato_attack_context = context
	var fixed_damage: int = context.get("fixed_damage", -1)
	if fixed_damage < 0:
		.hurt_area_entered_deferred(hitbox)
	else:
		_cubtato_apply_fixed_hit(hitbox, fixed_damage)
	WeaponService.cubtato_attack_context = previous


func _cubtato_apply_fixed_hit(hitbox: Area2D, damage: int) -> void:
	var previous_damage: int = hitbox.get_meta(CUBTATO_FIXED_DAMAGE) if hitbox.has_meta(CUBTATO_FIXED_DAMAGE) else -1
	hitbox.set_meta(CUBTATO_FIXED_DAMAGE, damage)
	var saved_crit: float = hitbox.crit_chance
	var saved_burning: Resource = hitbox.burning_data
	var saved_effects: Array = hitbox.effects
	var saved_projectiles: Array = hitbox.projectiles_on_hit
	hitbox.crit_chance = 0.0
	hitbox.burning_data = null
	hitbox.projectiles_on_hit = []
	hitbox.effects = []
	for effect in saved_effects:
		# 固定伤害不能被斩杀或强制暴击改写。
		if not effect is OneShotOnHitEffect and not effect is FirePuddleOnHitEffect and effect.key_hash != Keys.crit_on_hitting_burning_target_hash and effect.key_hash != Keys.crit_on_whip_tip_hash:
			hitbox.effects.append(effect)
	.hurt_area_entered_deferred(hitbox)
	hitbox.crit_chance = saved_crit
	hitbox.burning_data = saved_burning
	hitbox.effects = saved_effects
	hitbox.projectiles_on_hit = saved_projectiles
	if previous_damage < 0:
		hitbox.remove_meta(CUBTATO_FIXED_DAMAGE)
	else:
		hitbox.set_meta(CUBTATO_FIXED_DAMAGE, previous_damage)


func get_damage_value(dmg_value: int, from_player_index: int, armor_applied := true, dodgeable := true, is_crit := false, hitbox: Hitbox = null, is_burning := false) -> GetDamageValueResult:
	if is_instance_valid(hitbox) and hitbox.has_meta(CUBTATO_FIXED_DAMAGE):
		_damage_value_result.value = hitbox.get_meta(CUBTATO_FIXED_DAMAGE)
		_damage_value_result.dodged = false
		_damage_value_result.protected = false
		_damage_value_result.armor_did_something = false
		return _damage_value_result
	var result: GetDamageValueResult = .get_damage_value(dmg_value, from_player_index, armor_applied, dodgeable, is_crit, hitbox, is_burning)
	# 保留这一击在护甲/闪避结算后的完整实际伤害，供溢出抛掷等通用武器效果判断。
	if is_instance_valid(hitbox):
		hitbox.set_meta(CUBTATO_FULL_HIT_DAMAGE, int(result.value))
	return result
