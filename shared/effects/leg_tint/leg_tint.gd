extends "res://mods-unpacked/Dbear-Cubtato/shared/effects/cubtato_base_effect.gd"

export(Gradient) var gradient: Gradient

const SLOT: String = "cubtato_leg_tint"
const CHANGED: String = "cubtato_leg_tint_changed"
const TEXTURE_STATE: String = "cubtato_leg_tint_texture_state"

var _textures: Dictionary = {}
var _gradient_version: int = 0


static func get_id() -> String:
	return SLOT


func apply(player_index: int) -> void:
	.apply(player_index)
	_notify_change(player_index)


func unapply(player_index: int) -> void:
	.unapply(player_index)
	_notify_change(player_index)


func _notify_change(player_index: int) -> void:
	if RunData.has_signal(CHANGED):
		RunData.emit_signal(CHANGED, player_index)


func serialize() -> Dictionary:
	var data: Dictionary = .serialize()
	if gradient != null:
		data["leg_gradient"] = _cubtato_encode_gradient(gradient)
	return data


func deserialize_and_merge(data: Dictionary) -> void:
	.deserialize_and_merge(data)
	var ramp = data.get("leg_gradient")
	if ramp is Array and ramp.size() == 2 and ramp[0] is Array:
		gradient = _cubtato_decode_gradient(ramp[0], int(ramp[1]))
	_textures.clear()


static func active_effect(effects: Array) -> Resource:
	for i in range(effects.size() - 1, -1, -1):
		var effect = effects[i]
		if is_instance_valid(effect) and effect.has_method("cubtato_tinted_leg_texture") and effect.gradient != null:
			return effect
	return null


static func update_legs(legs: Node, effect: Resource) -> void:
	if not is_instance_valid(legs):
		return
	for leg in legs.get_children():
		var sprite: Sprite = leg.get_node_or_null("Sprite")
		if sprite == null or sprite.texture == null:
			continue
		var original: Texture = sprite.texture
		if sprite.has_meta(TEXTURE_STATE):
			var previous: Array = sprite.get_meta(TEXTURE_STATE)
			if original == previous[1]:
				original = previous[0]
		var tinted: Texture = effect.cubtato_tinted_leg_texture(original) if effect != null else original
		if sprite.texture != tinted:
			sprite.texture = tinted
		if tinted == original:
			if sprite.has_meta(TEXTURE_STATE):
				sprite.remove_meta(TEXTURE_STATE)
		else:
			sprite.set_meta(TEXTURE_STATE, [original, tinted])


func cubtato_tinted_leg_texture(source: Texture) -> Texture:
	if gradient == null or gradient.get_point_count() == 0:
		return source
	var mode: int = gradient.get("interpolation_mode") if "interpolation_mode" in gradient else 0
	var version: int = hash([gradient.offsets, gradient.colors, mode])
	if _gradient_version != version:
		_textures.clear()
		_gradient_version = version

	var id: int = source.get_instance_id()
	if _textures.has(id):
		return _textures[id]
	var image: Image = source.get_data()
	if image == null or image.get_width() == 0:
		return source
	if image.is_compressed() and image.decompress() != OK:
		return source
	image.convert(Image.FORMAT_RGBA8)
	var used: Rect2 = image.get_used_rect()
	if used.size.y == 0:
		return source

	# 只处理腿部可见像素；纹理尺寸、腿部动画和原版材质保持不变。
	var top: int = int(used.position.y)
	var bottom: int = int(used.end.y)
	var height: float = max(1, bottom - top - 1)
	image.lock()
	for y in range(top, bottom):
		var tint: Color = gradient.interpolate((y - top) / height)
		var amount: float = clamp(tint.a, 0.0, 1.0)
		if amount <= 0.0:
			continue
		var neutral_peak: float = tint.v
		var hue: Color = Color.white
		if neutral_peak > 0.0:
			hue = Color(tint.r / neutral_peak, tint.g / neutral_peak, tint.b / neutral_peak)
		for x in range(int(used.position.x), int(used.end.x)):
			var pixel: Color = image.get_pixel(x, y)
			if pixel.a <= 0.0 or pixel.v == 0.0:
				continue
			image.set_pixel(x, y, _tint_at_original_value(pixel, hue, amount))
	image.unlock()

	var result: ImageTexture = ImageTexture.new()
	result.create_from_image(image, source.flags)
	_textures[id] = result
	return result


func _tint_at_original_value(pixel: Color, hue: Color, amount: float) -> Color:
	# 用原图的 HSV 明度：黑色保持黑色，高光能带颜色，阴影仍比高光暗。
	var brightness: float = pixel.v
	var mapped: Color = Color(hue.r * brightness, hue.g * brightness, hue.b * brightness, pixel.a)
	var mixed: Color = pixel.linear_interpolate(mapped, amount)
	var scale: float = brightness / mixed.v
	return Color(_round_channel(mixed.r * scale), _round_channel(mixed.g * scale), _round_channel(mixed.b * scale), pixel.a)


func _round_channel(channel: float) -> float:
	# Image 写回 RGBA8 会截断，四舍五入后保留原像素的 8 位明度。
	return min(round(clamp(channel, 0.0, 1.0) * 255.0) + 0.001, 255.0) / 255.0
