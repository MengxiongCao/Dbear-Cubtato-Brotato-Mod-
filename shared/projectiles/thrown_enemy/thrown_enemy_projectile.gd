extends "res://mods-unpacked/Dbear-Cubtato/shared/projectiles/owned_player_projectile.gd"

export(float, 0.1, 2.0) var min_flight_time: float = 0.5
export(float, 0.1, 2.0) var max_flight_time: float = 1.0

var cubtato_target: Node2D = null
var cubtato_damage_tracking_key_hash: int = Keys.empty_hash
var _landing: Vector2
var _explosion: Resource
var _explosion_damage: int
var _room: Node


func _cubtato_get_flight_time(distance: float) -> float:
	return clamp(distance / max(1, _weapon_stats.projectile_speed), min_flight_time, max(min_flight_time, max_flight_time))


func launch_enemy(enemy: Node2D, landing: Vector2, explosion: Resource, damage: int, room: Node) -> void:
	var target_move: Vector2 = Vector2.ZERO
	if is_instance_valid(cubtato_target) and cubtato_target.has_method("get_move_input"):
		target_move = cubtato_target.get_move_input()

	var predicted_landing: Vector2 = landing
	var duration: float = _cubtato_get_flight_time(spawn_position.distance_to(predicted_landing))
	if not target_move.is_zero_approx():
		var bounds: Rect2 = ZoneService.get_current_zone_rect()
		for _i in range(2):
			predicted_landing = landing + target_move * duration
			if bounds.size.x > 0.0 and bounds.size.y > 0.0:
				predicted_landing.x = clamp(predicted_landing.x, bounds.position.x, bounds.end.x)
				predicted_landing.y = clamp(predicted_landing.y, bounds.position.y, bounds.end.y)
			duration = _cubtato_get_flight_time(spawn_position.distance_to(predicted_landing))

	_landing = predicted_landing
	_explosion = explosion
	_explosion_damage = damage
	_room = room
	rotation = 0.0

	var enemy_sprite: Sprite = enemy.sprite
	_sprite.texture = enemy_sprite.texture
	_sprite.scale = enemy_sprite.global_scale
	_sprite.flip_h = enemy_sprite.flip_h
	_sprite.flip_v = enemy_sprite.flip_v
	_sprite.offset = enemy_sprite.offset
	_sprite.position.x = enemy_sprite.global_position.x - enemy.global_position.x

	_hitbox.active = false
	_hitbox.disable()
	_hitbox.ignored_objects = room._entity_spawner.neutrals.duplicate()
	var parent: Node2D = get_parent() as Node2D
	var destination: Vector2 = parent.to_local(_landing) if parent != null else _landing
	# Move the ground position at the original projectile speed while the height animation uses the same duration.
	velocity = (destination - position) / duration
	_time_until_max_range = INF
	_animation_player.stop()
	_animation_player.clear_queue()
	var throw_animation: Animation = _animation_player.get_animation("throw")
	_animation_player.play("throw", -1.0, throw_animation.length / duration)
	_animation_player.queue("land")
	_animation_player.advance(0.0)


func _open_impact_hitbox() -> void:
	# 抛出的敌人只靠落地爆炸造成伤害；不要用抛射物自带的碰撞箱额外扣最低1点伤害。
	pass


func _explode_on_impact() -> void:
	if not is_inside_tree():
		return
	velocity = Vector2.ZERO
	global_position = _landing
	if not is_instance_valid(_room) or _room._cleaning_up or _explosion == null or _explosion.explosion_scene == null:
		return
	var args: Reference = WeaponServiceExplodeArgs.new()
	args.pos = _landing
	args.damage = _explosion_damage
	args.scaling_stats = _weapon_stats.scaling_stats
	args.accuracy = _weapon_stats.accuracy
	args.crit_chance = _weapon_stats.crit_chance
	args.crit_damage = _weapon_stats.crit_damage
	args.burning_data = _weapon_stats.burning_data
	args.from_player_index = player_index
	args.damage_tracking_key_hash = cubtato_damage_tracking_key_hash
	args.from = _hitbox.from if is_instance_valid(_hitbox.from) else null
	args.ignored_objects = _room._entity_spawner.neutrals.duplicate()
	WeaponService.cubtato_explode_owned(_explosion, args)


func _on_Hitbox_hit_something(thing_hit: Node, damage_dealt: int) -> void:
	_hitbox.ignored_objects.append(thing_hit)
	emit_signal("hit_something", thing_hit, damage_dealt)
	RunData.manage_life_steal(_weapon_stats, player_index)
