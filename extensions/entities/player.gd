extends "res://entities/units/player/player.gd"

const CUBTATO_LEG_TINT_PATH: String = "res://mods-unpacked/Dbear-Cubtato/shared/effects/leg_tint/leg_tint.gd"
var _cubtato_temp_stats_on_consumable_hash: int = Keys.generate_hash("cubtato_temp_stats_on_consumable")
var _cubtato_fruit_hashes: Array = [
	Keys.consumable_fruit_hash, Keys.consumable_poisoned_fruit_hash,
	Keys.consumable_meca_fruit_hash, Keys.consumable_mutant_fruit_hash,
	Keys.consumable_mutation_fruit_hash
]


func on_consumable_picked_up(consumable_data: ConsumableData) -> void:
	.on_consumable_picked_up(consumable_data)
	if cleaning_up or not RunData.wave_in_progress or not _cubtato_fruit_hashes.has(consumable_data.my_id_hash):
		return
	var entries: Array = RunData.get_player_effects(player_index).get(_cubtato_temp_stats_on_consumable_hash, [])
	for entry in entries:
		TempStats.add_stat(entry[0], int(entry[1]), player_index)


func apply_items_effects() -> void:
	.apply_items_effects()
	if RunData.has_signal("cubtato_leg_tint_changed") and not RunData.is_connected("cubtato_leg_tint_changed", self, "_cubtato_update_leg_tint"):
		RunData.connect("cubtato_leg_tint_changed", self, "_cubtato_update_leg_tint")
	_cubtato_update_leg_tint(player_index)


func _cubtato_update_leg_tint(index: int) -> void:
	if player_index != index or not is_instance_valid(_legs):
		return
	var tint: Script = load(CUBTATO_LEG_TINT_PATH)
	var effects: Array = RunData.get_player_effects(index).get(Keys.generate_hash(tint.SLOT), [])
	tint.update_legs(_legs, tint.active_effect(effects))
