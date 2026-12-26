extends "res://singletons/progress_data.gd"


# 原版下一步会加载 DLC、挑战和存档。先让父类确认所有权，再登记本模组的内容。
func check_for_available_dlcs() -> void:
	.check_for_available_dlcs()
	var mod: Node = ModLoader.get_node_or_null("Dbear-Cubtato")
	if mod != null and mod.content_loader != null:
		mod.content_loader.register_content(available_dlc_ids)
