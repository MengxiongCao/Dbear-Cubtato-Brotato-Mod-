extends "res://items/global/effect_line.gd"


func _display_effect(player_index: int, _effect: Effect, colored: bool = true, activate_tab: bool = true, removed_by_mutation: bool = false):
	._display_effect(player_index, _effect, colored, activate_tab, removed_by_mutation)
	if not is_queued_for_deletion():
		Text.cubtato_style_gradient_label(text_descr)


func _display_special_text(text: String, icon: Texture = null, locked_item: bool = false):
	._display_special_text(text, icon, locked_item)
	Text.cubtato_style_gradient_label(text_descr)
