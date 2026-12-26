extends "res://mods-unpacked/Dbear-Cubtato/shared/projectiles/owned_player_projectile.gd"


func _on_Hitbox_hit_something(thing_hit: Node, damage_dealt: int) -> void:
	var room: Node = get_tree().current_scene
	if is_instance_valid(thing_hit) and thing_hit is Enemy and is_instance_valid(room) and "_gpe_spawner" in room and not room._cleaning_up:
		for effect in _hitbox.effects:
			if is_instance_valid(effect) and effect.has_method("cubtato_on_projectile_hit"):
				effect.cubtato_on_projectile_hit(room, thing_hit.global_position, player_index)
	._on_Hitbox_hit_something(thing_hit, damage_dealt)
