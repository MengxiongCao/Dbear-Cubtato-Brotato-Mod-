extends "res://items/global/effect.gd"

enum Registration { NONE, AS_VALUE, AS_ARRAY, FULL_SERIALIZED }

export(Registration) var registration_type: int = Registration.NONE

# 每项为 [Gradient, bool]，数组下标对应翻译占位符 {0}、{1}……
# 开启后由效果描述材质渲染字形内部的连续渐变；其他文本容器仍可显示普通配色。
# 留空、关闭或没填 Gradient 时，保留该参数的原版配色。
export(Array, Array) var arg_gradients: Array = []


static func get_id() -> String:
	return "cubtato_base_effect"


func cubtato_get_effect_slot() -> String:
	if registration_type != Registration.AS_VALUE and not custom_key.empty():
		return custom_key
	return key


func cubtato_get_registration() -> Dictionary:
	match registration_type:
		Registration.AS_VALUE:
			return {"key": cubtato_get_effect_slot(), "default": 0, "full_serialized": false}
		Registration.AS_ARRAY, Registration.FULL_SERIALIZED:
			return {"key": cubtato_get_effect_slot(), "default": [], "full_serialized": registration_type == Registration.FULL_SERIALIZED}
	return {}


func cubtato_get_effect_template() -> Resource:
	var mod: Node = ModLoader.get_node_or_null("Dbear-Cubtato") if is_instance_valid(ModLoader) else null
	if mod == null or mod.content_loader == null:
		return null
	return mod.content_loader.get_effect_template(get_id(), cubtato_get_effect_slot())


func apply(player_index: int) -> void:
	if registration_type != Registration.FULL_SERIALIZED:
		.apply(player_index)
		return
	var effects = RunData.get_player_effects(player_index).get(Keys.generate_hash(cubtato_get_effect_slot()))
	if effects is Array:
		effects.append(self)


func unapply(player_index: int) -> void:
	if registration_type != Registration.FULL_SERIALIZED:
		.unapply(player_index)
		return
	var effects = RunData.get_player_effects(player_index).get(Keys.generate_hash(cubtato_get_effect_slot()))
	if not effects is Array:
		return
	var index: int = effects.find(self)
	if index != -1:
		effects.remove(index)
		return

	# 原版读档可能分别重建物品上的 Effect 和玩家数组内的 Effect。
	var payload: String = JSON.print(serialize(), "", true)
	for i in range(effects.size()):
		var effect = effects[i]
		if is_instance_valid(effect) and effect.get_script() == get_script() and JSON.print(effect.serialize(), "", true) == payload:
			effects.remove(i)
			return


func get_text(player_index: int, colored: bool = true) -> String:
	if not colored or arg_gradients.empty() or not Text.has_method("cubtato_push_gradients"):
		return .get_text(player_index, colored)
	var translation_key: String = key.to_upper() if text_key.empty() else text_key.to_upper()
	var previous: Array = Text.cubtato_push_gradients(translation_key, arg_gradients)
	var description: String = .get_text(player_index, colored)
	Text.cubtato_pop_gradients(previous)
	return description


func serialize() -> Dictionary:
	var data: Dictionary = .serialize()
	if registration_type != Registration.NONE:
		data["registration_type"] = registration_type
	if arg_gradients.empty():
		return data

	# 原版存档使用 JSON，不能直接存 Gradient Resource。
	var entries: Array = []
	for entry in arg_gradients:
		if not entry is Array or entry.size() < 2 or not entry[0] is Gradient or not entry[1] is bool:
			entries.append([])
			continue
		var gradient: Gradient = entry[0]
		var ramp: Array = _cubtato_encode_gradient(gradient)
		entries.append([ramp[0], entry[1], ramp[1]])
	data["arg_gradients"] = entries
	return data


func deserialize_and_merge(data: Dictionary) -> void:
	.deserialize_and_merge(data)
	registration_type = int(data.get("registration_type", registration_type))
	if not data.get("arg_gradients") is Array:
		return

	arg_gradients = []
	for entry in data["arg_gradients"]:
		if not entry is Array or entry.size() < 2 or not entry[0] is Array or not entry[1] is bool:
			arg_gradients.append([])
			continue

		var gradient: Gradient = _cubtato_decode_gradient(entry[0], int(entry[2]) if entry.size() > 2 else 0)
		arg_gradients.append([gradient, entry[1]] if gradient != null else [])


func _cubtato_encode_gradient(gradient: Gradient) -> Array:
	var points: Array = []
	for i in range(gradient.get_point_count()):
		var color: Color = gradient.get_color(i)
		points.append([gradient.get_offset(i), color.r, color.g, color.b, color.a])
	return [points, gradient.get("interpolation_mode") if "interpolation_mode" in gradient else 0]


func _cubtato_decode_gradient(points: Array, mode: int) -> Gradient:
	var offsets: PoolRealArray = PoolRealArray()
	var colors: PoolColorArray = PoolColorArray()
	for point in points:
		if point is Array and point.size() == 5:
			offsets.append(float(point[0]))
			colors.append(Color(float(point[1]), float(point[2]), float(point[3]), float(point[4])))
	if offsets.empty():
		return null
	var gradient: Gradient = Gradient.new()
	gradient.offsets = offsets
	gradient.colors = colors
	if "interpolation_mode" in gradient:
		gradient.set("interpolation_mode", mode)
	return gradient
