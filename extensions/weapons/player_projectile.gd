extends "res://projectiles/player_projectile.gd"


func _get_player_index() -> int:
	# 仅处理登记过归属的小熊土豆投射物；普通子弹沿用原版。
	var index: int = WeaponService.cubtato_get_hitbox_player_index(_hitbox)
	return index if index >= 0 else ._get_player_index()
