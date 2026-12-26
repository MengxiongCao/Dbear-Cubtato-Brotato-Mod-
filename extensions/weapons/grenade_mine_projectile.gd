extends "res://projectiles/grenade_mine/grenade_mine_projectile.gd"


func _explode() -> void:
	# 延迟引爆沿用投射物的攻击状态。
	var context: Dictionary = WeaponService.cubtato_get_attack_context(_hitbox)
	if context.empty():
		._explode()
		return
	var previous: Dictionary = WeaponService.cubtato_attack_context
	WeaponService.cubtato_attack_context = context
	._explode()
	WeaponService.cubtato_attack_context = previous
