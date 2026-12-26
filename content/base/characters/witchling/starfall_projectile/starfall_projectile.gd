extends "res://mods-unpacked/Dbear-Cubtato/shared/projectiles/owned_player_projectile.gd"

export(float, 0.0, 300.0) var landing_scatter_radius: float = 100.0
export(Resource) var explosion_effect

var _landing: Vector2
var _room: Node

onready var _magic_circle: Sprite = $MagicCircle
onready var _trail: CPUParticles2D = $Sprite/StarTrail
onready var _base_star_scale: Vector2 = _sprite.scale
onready var _base_circle_scale: Vector2 = _magic_circle.scale
onready var _base_star_opacity: float = _sprite.modulate.a
onready var _base_circle_opacity: float = _magic_circle.modulate.a
onready var _base_trail_particle_size: float = _trail.scale_amount


func shoot() -> void:
	.shoot()
	if player_index < 0:
		return
	# 这类远程投射物的发射坐标就是目标点，不是施法者的枪口。
	_room = Utils.get_scene_node()
	_landing = _pick_landing(spawn_position)
	global_position = _landing
	global_rotation = 0.0
	_hitbox.active = false
	_hitbox.disable()
	_sprite.modulate.a = _base_star_opacity * ProgressData.settings.projectile_opacity
	_magic_circle.modulate.a = _base_circle_opacity * ProgressData.settings.projectile_opacity
	_apply_explosion_size_to_visuals()
	_trail.visible = ProgressData.settings.visual_effects
	# 坠落只移动星体，不走原版投射物的飞行和射程计时。
	set_physics_process(false)
	_animation_player.play("fall")
	_animation_player.advance(0.0)


func _apply_explosion_size_to_visuals() -> void:
	# 对齐原版 PlayerExplosion.set_area()，但不改变落点、坠落高度或动画时间。
	var base_area: float = explosion_effect.scale if explosion_effect != null else 1.0
	var area: float = max(0.1, base_area * (1.0 + Utils.get_stat(Keys.explosion_size_hash, player_index) / 100.0))
	var factor: float = area / max(0.1, base_area)
	_sprite.scale = _base_star_scale * factor
	_magic_circle.scale = _base_circle_scale * factor
	# 世界坐标粒子的发射速度会继承父节点缩放，但图片大小不会。
	_trail.scale_amount = _base_trail_particle_size if _trail.local_coords else _base_trail_particle_size * factor


func _pick_landing(target_position: Vector2) -> Vector2:
	var bounds: Rect2 = ZoneService.get_current_zone_rect()
	var clamp_to_map: bool = bounds.size.x > 0.0 and bounds.size.y > 0.0
	for _attempt in range(6):
		var offset: Vector2 = Vector2.RIGHT.rotated(randf() * TAU) * (sqrt(randf()) * landing_scatter_radius)
		var candidate: Vector2 = target_position + offset
		if clamp_to_map:
			candidate.x = clamp(candidate.x, bounds.position.x, bounds.end.x)
			candidate.y = clamp(candidate.y, bounds.position.y, bounds.end.y)
		if not ZoneService.is_in_forbidden_zone(candidate):
			return candidate
	return target_position


func _on_AnimationPlayer_animation_finished(animation: String) -> void:
	if animation == "fall":
		if is_instance_valid(_room) and not _room._cleaning_up:
			_explode_on_impact()
		_animation_player.play("impact")
	elif animation == "impact":
		stop()


func _explode_on_impact() -> void:
	if explosion_effect == null or explosion_effect.explosion_scene == null:
		return
	var args: Reference = WeaponServiceExplodeArgs.new()
	args.pos = _landing
	args.damage = _weapon_stats.damage
	args.scaling_stats = _weapon_stats.scaling_stats
	args.accuracy = _weapon_stats.accuracy
	args.crit_chance = _weapon_stats.crit_chance
	args.crit_damage = _weapon_stats.crit_damage
	args.burning_data = _weapon_stats.burning_data
	args.is_healing = _weapon_stats.is_healing
	args.from_player_index = player_index
	args.damage_tracking_key_hash = _hitbox.damage_tracking_key_hash
	args.from = _hitbox.from if is_instance_valid(_hitbox.from) else null
	var blast: Node = WeaponService.cubtato_explode_owned(explosion_effect, args)
	if is_instance_valid(blast) and is_instance_valid(args.from) and args.from is Weapon:
		WeaponService.cubtato_inherit_weapon_explosion(blast, _hitbox, args.from)
