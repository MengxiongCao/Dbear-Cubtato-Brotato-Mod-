extends "res://singletons/text.gd"

# 只在小熊薯效果调用父类 get_text() 时带上配置。其他描述直接走原版。
var _cubtato_gradients: Array = []
var _cubtato_marks: Dictionary = {}
var _cubtato_tags: RegEx
var _cubtato_gradient_tags: RegEx
var _cubtato_gradient_codes: Dictionary = {}
var _cubtato_gradient_palettes: Dictionary = {}
var _cubtato_gradient_shader: Shader


func get_args_needing_percent(key: String) -> Array:
	if key == "effect_cubtato_honey_puddle":
		return [0]
	return .get_args_needing_percent(key)


func cubtato_push_gradients(key: String, gradients: Array) -> Array:
	var previous: Array = _cubtato_gradients
	_cubtato_gradients = [key, gradients]
	return previous


func cubtato_pop_gradients(previous: Array) -> void:
	_cubtato_gradients = previous


func text(key: String, args: Array = [], arg_signs: Array = []) -> String:
	if _cubtato_gradients.empty() or _cubtato_gradients[0] != key or arg_signs.size() != args.size():
		return .text(key, args, arg_signs)

	var marked_args: Array = args.duplicate()
	var signs: Array = arg_signs.duplicate()
	var marks: Dictionary = {}
	var gradients: Array = _cubtato_gradients[1]
	for i in range(min(gradients.size(), args.size())):
		var entry = gradients[i]
		if not entry is Array or entry.size() < 2 or not entry[0] is Gradient or not entry[1] is bool or not entry[1]:
			continue
		if entry[0].get_point_count() == 0:
			continue
		# 让父类继续负责翻译和替换占位符；仅对开启渐变的参数接管配色。
		var mark: String = "@@CUBTATO_ARG_%d@@" % i
		marks[mark] = [args[i], entry[0]]
		marked_args[i] = mark
		signs[i] = Sign.NEUTRAL

	if marks.empty():
		return .text(key, args, arg_signs)

	var previous_marks: Dictionary = _cubtato_marks
	var previous_gradients: Array = _cubtato_gradients
	_cubtato_marks = marks
	_cubtato_gradients = []
	var description: String = .text(key, marked_args, signs)
	_cubtato_marks = previous_marks
	_cubtato_gradients = previous_gradients
	# 其他 Text 扩展若跳过 get_value() 直接插值，则退回它的原始输出。
	for mark in marks:
		if description.find(mark) >= 0:
			return .text(key, args, arg_signs)
	return description


func get_value(value: String, add_operators: bool, add_percent: bool) -> String:
	if not _cubtato_marks.has(value):
		return .get_value(value, add_operators, add_percent)
	var entry: Array = _cubtato_marks[value]
	var formatted: String = .get_value(entry[0], add_operators, add_percent)
	return _cubtato_apply_gradient(formatted, entry[1])


func _cubtato_apply_gradient(value: String, gradient: Gradient) -> String:
	if value.empty():
		return value
	if _cubtato_tags == null:
		_cubtato_tags = RegEx.new()
		# 原样保留 BBCode、图片引用和路径。只对标签之间可见的文字取色。
		_cubtato_tags.compile("\\[img(?:[= ][^\\]]*)?\\][\\s\\S]*?\\[/img\\]|\\[/?(?:b|i|u|s|code|color|font|img|url|center|right|left|fill|indent|table|cell|ul|ol|p|wave|tornado|shake|fade|rainbow|lb|rb)(?:[= ][^\\]]*)?\\]")

	var tags: Array = _cubtato_tags.search_all(value)
	var visible: int = value.length()
	for tag in tags:
		visible -= tag.get_end() - tag.get_start()

	var output: Array = []
	var cursor: int = 0
	var position: int = 0
	var span: int = max(1, visible - 1)
	var marker: String = _cubtato_register_gradient(gradient)
	for tag in tags:
		position = _cubtato_color_range(output, value, cursor, tag.get_start(), gradient, position, span, marker)
		output.append(tag.get_string())
		cursor = tag.get_end()
	_cubtato_color_range(output, value, cursor, value.length(), gradient, position, span, marker)
	return PoolStringArray(output).join("")


func _cubtato_register_gradient(gradient: Gradient) -> String:
	# 按色带内容去重，避免物品复制和读档重复分配注册项。
	var mode: int = int(gradient.get("interpolation_mode")) if "interpolation_mode" in gradient else 0
	var signature: String = str(gradient.offsets) + str(gradient.colors) + str(mode)
	if _cubtato_gradient_codes.has(signature):
		return _cubtato_gradient_codes[signature]
	if _cubtato_gradient_palettes.size() >= 65536:
		return ""
	var marker: String = "ff19%04x" % _cubtato_gradient_palettes.size()
	_cubtato_gradient_codes[signature] = marker
	_cubtato_gradient_palettes[marker] = gradient.duplicate()
	return marker


func _cubtato_color_range(output: Array, value: String, start: int, end: int, gradient: Gradient, position: int, span: int, marker: String) -> int:
	for i in range(start, end):
		var color: Color = gradient.interpolate(float(position) / span)
		var glyph: String = "[color=#%s]%s[/color]" % [color.to_html(), value[i]]
		# 外层色值携带色带编号，内层仍是正常可显示的逐字配色，兼容其他标签。
		output.append("[color=#%s]%s[/color]" % [marker, glyph] if not marker.empty() else glyph)
		position += 1
	return position


func cubtato_style_gradient_label(label: RichTextLabel) -> void:
	if not is_instance_valid(label):
		return
	var old_material: Material = label.material
	if label.use_parent_material or (old_material != null and not old_material.has_meta("cubtato_gradient_text")):
		return
	var source: String = label.bbcode_text
	if old_material != null and old_material.get_meta("cubtato_gradient_text") == source:
		return
	if source.find("[color=#ff19") < 0:
		if old_material != null:
			label.material = null
		return
	if _cubtato_gradient_tags == null:
		_cubtato_gradient_tags = RegEx.new()
		_cubtato_gradient_tags.compile("\\[color=#(ff19[0-9a-f]{4})\\]\\[color=#[0-9a-f]{8}\\]([\\s\\S])\\[/color\\]\\[/color\\]")
	var rows: Array = []
	var row_by_marker: Dictionary = {}
	var parts: Array = []
	var cursor: int = 0
	for tag in _cubtato_gradient_tags.search_all(source):
		var marker: String = tag.get_string(1)
		if not _cubtato_gradient_palettes.has(marker):
			continue
		if not row_by_marker.has(marker):
			if rows.size() >= 256:
				continue
			row_by_marker[marker] = rows.size()
			rows.append(_cubtato_gradient_palettes[marker])
		parts.append(source.substr(cursor, tag.get_start() - cursor))
		parts.append("[color=#ff01%02xfe]%s[/color]" % [row_by_marker[marker], tag.get_string(2)])
		cursor = tag.get_end()
	if rows.empty():
		if old_material != null:
			label.material = null
		return
	if _cubtato_gradient_shader == null:
		_cubtato_gradient_shader = load("res://mods-unpacked/Dbear-Cubtato/materials/text/gradient_text.shader")
	if _cubtato_gradient_shader == null:
		return
	parts.append(source.substr(cursor))
	var palette: Image = Image.new()
	palette.create(128, rows.size(), false, Image.FORMAT_RGBA8)
	palette.lock()
	for row in range(rows.size()):
		for x in range(128):
			palette.set_pixel(x, row, rows[row].interpolate(float(x) / 127.0))
	palette.unlock()
	var texture: ImageTexture = ImageTexture.new()
	texture.create_from_image(palette, Texture.FLAG_FILTER)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _cubtato_gradient_shader
	material.set_shader_param("gradients", texture)
	material.set_shader_param("gradient_rows", float(rows.size()))
	var font: Font = label.get_font("normal_font")
	if font != null:
		material.set_shader_param("font_height", font.get_height())
	var rendered: String = PoolStringArray(parts).join("")
	material.set_meta("cubtato_gradient_text", rendered)
	label.material = material
	label.bbcode_text = rendered
