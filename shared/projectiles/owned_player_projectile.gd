extends "res://projectiles/player_projectile.gd"


func shoot() -> void:
	# 在原版启用命中箱前记录实际发射者；不能默认为一号玩家。
	var index: int = WeaponService.cubtato_get_source_player_index(_hitbox.from) if is_instance_valid(_hitbox.from) else -1
	if index < 0:
		player_index = -1
		stop()
		return
	WeaponService.cubtato_bind_projectile_hitbox(self, index)
	.shoot()


func _get_player_index() -> int:
	return player_index
