extends Reference

const EFFECT_PATH: String = "res://items/global/effect.gd"

var _defaults: Dictionary = {}
var _templates: Dictionary = {}
var _tracking_defaults: Dictionary = {}
var _tracking_migrations: Array = []
var attack_effect_slots: Array = []


func install(groups: Array) -> void:
	var scripts_by_id: Dictionary = {}
	for script in ItemService.effects:
		if script != null:
			scripts_by_id[script.get_id()] = script

	var existing: Dictionary = PlayerRunData.init_effects()
	for group in groups:
		for entry in group.effects:
			if entry != null and _register_script(entry, scripts_by_id) and not entry is Script and entry.has_method("cubtato_get_registration"):
				var registration: Dictionary = entry.cubtato_get_registration()
				_register_slot(registration, existing)
				var templates: Dictionary = _templates.get(entry.get_id(), {})
				var template_slot: String = entry.cubtato_get_effect_slot()
				if not templates.has(template_slot):
					templates[template_slot] = entry
					_templates[entry.get_id()] = templates
				if not registration.empty() and registration["full_serialized"] and entry.has_method("cubtato_on_weapon_shot"):
					var slot: int = Keys.generate_hash(registration["key"])
					if _defaults.has(slot) and not attack_effect_slots.has(slot):
						attack_effect_slots.append(slot)
				if entry.has_method("cubtato_get_tracking_defaults"):
					var tracking: Dictionary = entry.cubtato_get_tracking_defaults()
					for key in tracking:
						_tracking_defaults[Keys.generate_hash(key)] = tracking[key]
					if entry.has_method("cubtato_migrate_tracking"):
						_tracking_migrations.append(entry)


func add_defaults(effects: Dictionary) -> void:
	for slot in _defaults:
		if not effects.has(slot):
			effects[slot] = [] if _defaults[slot] is Array else 0


func add_tracking_defaults(tracked: Dictionary) -> void:
	for effect in _tracking_migrations:
		effect.cubtato_migrate_tracking(tracked)
	tracked.merge(_tracking_defaults.duplicate(true))


func get_effect_template(effect_id: String, slot: String) -> Resource:
	var templates: Dictionary = _templates.get(effect_id, {})
	return templates.get(slot)


func _register_script(entry: Resource, scripts: Dictionary) -> bool:
	var script: Script = entry if entry is Script else entry.get_script()
	if script == null or not script.can_instance() or not _extends_effect(script):
		push_warning("Dbear-Cubtato: effects expects an Effect resource or script: " + entry.resource_path)
		return false

	var id: String = script.get_id()
	if id.empty():
		push_warning("Dbear-Cubtato: Effect get_id() is empty: " + entry.resource_path)
		return false
	if scripts.has(id):
		if scripts[id] == script:
			return true
		push_warning("Dbear-Cubtato: effect ID already registered: " + id)
		return false

	scripts[id] = script
	ItemService.effects.append(script)
	return true


func _extends_effect(script: Script) -> bool:
	var parent: Script = script
	while parent != null:
		if parent.resource_path == EFFECT_PATH:
			return true
		parent = parent.get_base_script()
	return false


func _register_slot(registration: Dictionary, existing: Dictionary) -> void:
	if registration.empty():
		return
	var key: String = registration["key"]
	if key.strip_edges().empty() or key.is_valid_integer():
		push_warning("Dbear-Cubtato: registered effects need a named key or custom_key")
		return

	var key_hash: int = Keys.generate_hash(key)
	var initial = registration["default"]
	var full: bool = registration["full_serialized"]
	var full_keys: Array = RunData.effect_keys_full_serialization
	if Keys.hash_to_string.get(key_hash) != key or RunData.effect_keys_with_weapon_stats.has(key_hash):
		push_warning("Dbear-Cubtato: effect key already reserved: " + key)
		return
	if existing.has(key_hash):
		if typeof(existing[key_hash]) != typeof(initial) or full_keys.has(key_hash) != full:
			push_warning("Dbear-Cubtato: effect key registered with a different type: " + key)
		return
	if not full and full_keys.has(key_hash):
		push_warning("Dbear-Cubtato: effect key already uses full serialization: " + key)
		return

	existing[key_hash] = initial
	_defaults[key_hash] = initial
	if full and not full_keys.has(key_hash):
		full_keys.append(key_hash)
