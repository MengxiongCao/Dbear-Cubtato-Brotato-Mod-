extends "res://singletons/run_data.gd"

signal cubtato_leg_tint_changed(player_index)


func init_tracked_effects() -> Dictionary:
	var tracked: Dictionary = .init_tracked_effects()
	tracked[Keys.generate_hash("character_cubtato_teddy")] = 0
	var mod: Node = ModLoader.get_node_or_null("Dbear-Cubtato") if is_instance_valid(ModLoader) else null
	if mod != null and mod.content_loader != null:
		mod.content_loader.add_tracking_defaults(tracked)
	return tracked


# 只在玩家数据新建或被替换时补键，不改写原版/其他模组已有的数据。
func _ready() -> void:
	._ready()
	_cubtato_sync_effects()


func set_player_count(count: int, reset: bool = false) -> void:
	.set_player_count(count, reset)
	_cubtato_sync_effects()


func reset_players_data_stats_and_effects() -> void:
	.reset_players_data_stats_and_effects()
	_cubtato_sync_effects()


func resume_from_state(state: Dictionary) -> void:
	.resume_from_state(state)
	_cubtato_sync_effects()


func _cubtato_sync_effects() -> void:
	var mod: Node = ModLoader.get_node_or_null("Dbear-Cubtato")
	if mod != null and mod.content_loader != null:
		mod.content_loader.sync_player_effects()
