extends "res://weapons/shooting_behaviors/weapon_shooting_behavior.gd"


func _get_next_attack_id() -> int:
	var attack_id: int = ._get_next_attack_id()
	# 原版 shoot() 在启用近战命中箱、发射齐射前分配一次编号。
	WeaponService.cubtato_on_weapon_shot(_parent, attack_id)
	return attack_id
