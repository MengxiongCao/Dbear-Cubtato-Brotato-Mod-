extends "res://entities/units/neutral/neutral.gd"


func take_damage(value: int, args: TakeDamageArgs) -> Array:
	# Neutral 在达到命中次数上限时发出的死亡信号可能没有玩家索引。
	if not dead and value > 0 and filename.get_file().get_basename().begins_with("tree"):
		set_meta("cubtato_last_tree_hit", args.from_player_index)
	return .take_damage(value, args)


func respawn() -> void:
	if has_meta("cubtato_last_tree_hit"):
		remove_meta("cubtato_last_tree_hit")
	if has_meta("cubtato_fruit_receiver"):
		remove_meta("cubtato_fruit_receiver")
	.respawn()
