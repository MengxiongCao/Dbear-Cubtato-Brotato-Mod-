extends "res://weapons/weapon.gd"


func on_weapon_hit_something(thing_hit: Node, damage_dealt: int, hitbox: Hitbox) -> void:
	.on_weapon_hit_something(thing_hit, damage_dealt, hitbox)
	for effect in effects:
		if effect != null and effect.has_method("cubtato_on_weapon_hit_something"):
			effect.cubtato_on_weapon_hit_something(self, thing_hit, damage_dealt, hitbox)
