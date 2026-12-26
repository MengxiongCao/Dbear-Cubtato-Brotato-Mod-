extends Resource

# 供 content_loader.tres 的检查器拖入 .gd 资源。启动时只读取这些引用的路径。
export(Array, Resource) var extension_scripts: Array = []

const DLC_GROUPS: Dictionary = {
	"abyssal_terrors": "dlc_1",
	"primal_dread": "dlc_2"
}

var _scripts_registered: bool = false
var _content_registered: bool = false
var _effects: Reference


func register_scripts(config_path: String) -> void:
	if _scripts_registered:
		return
	if not ResourceLoader.exists(config_path):
		push_warning("Dbear-Cubtato: missing extension config: " + config_path)
		return
	var api: Script = load("res://addons/mod_loader/api/mod.gd")
	var script_path: String = get_script().resource_path
	var root: String = script_path.get_base_dir().get_base_dir()
	var seen: Dictionary = {}
	# 此配置唯一的数据字段就是扩展列表。直接读其外部引用，不实例化资源，
	# 避免在 ModLoader 安装扩展前先载入原版父脚本。
	for path in ResourceLoader.get_dependencies(config_path):
		if path == script_path or seen.has(path):
			continue
		if not path.begins_with(root + "/") or not path.ends_with(".gd") or not ResourceLoader.exists(path):
			push_warning("Dbear-Cubtato: expected a saved mod extension script: " + path)
			continue
		api.install_script_extension(path)
		seen[path] = true
	_scripts_registered = true


func register_content(owned_dlcs: Array) -> void:
	if _content_registered:
		return
	var root: String = get_script().resource_path.get_base_dir().get_base_dir()
	var folder: String = root + "/content_data/"
	var base: Resource = _load_group(folder, "base")
	if base == null:
		return
	var groups: Array = [base]
	for dlc_id in DLC_GROUPS:
		if owned_dlcs.has(dlc_id):
			var group: Resource = _load_group(folder, DLC_GROUPS[dlc_id])
			if group != null:
				groups.append(group)

	var update: Resource = load(folder + "item_sets/update_data.tres")
	if update == null:
		push_error("Dbear-Cubtato: missing update_data.tres")
		return
	var registry: Reference = load(root + "/loader/content_registry.gd").new()
	_content_registered = registry.install(update, groups)
	if _content_registered:
		_effects = load(root + "/loader/effect_registry.gd").new()
		_effects.install(groups)
		WeaponService.cubtato_attack_effect_slots = _effects.attack_effect_slots
		sync_player_effects()


func sync_player_effects() -> void:
	if _effects == null:
		return
	for player in RunData.players_data:
		_effects.add_defaults(player.effects)
	_effects.add_defaults(RunData.dummy_player_effects)
	for tracked in RunData.tracked_item_effects:
		_effects.add_tracking_defaults(tracked)


func add_tracking_defaults(tracked: Dictionary) -> void:
	if _effects != null:
		_effects.add_tracking_defaults(tracked)


func get_effect_template(effect_id: String, slot: String) -> Resource:
	return _effects.get_effect_template(effect_id, slot) if _effects != null else null


func _load_group(folder: String, group: String) -> Resource:
	var path: String = folder + "content_data_" + group + ".tres"
	var data: Resource = load(path)
	if data == null or data.get("item_set") == null:
		push_error("Dbear-Cubtato: invalid content group: " + path)
		return null
	return data
