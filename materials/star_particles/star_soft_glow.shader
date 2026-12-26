shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float body_opacity : hint_range(0.0, 1.0) = 0.20;
uniform float body_brightness : hint_range(0.0, 1.0) = 0.82;
uniform vec4 body_color : hint_color = vec4(0.996078, 1.0, 0.470588, 1.0);
uniform float glow_opacity : hint_range(0.0, 1.0) = 0.16;
uniform float glow_radius : hint_range(0.0, 8.0) = 4.0;
uniform vec4 glow_color : hint_color = vec4(1.0, 0.84, 0.43, 1.0);

varying vec4 sprite_tint;

void vertex() {
	sprite_tint = COLOR;
}

float light_mask(vec4 tex) {
	// 只让原图的亮色部分贡献发光。
	return tex.a * smoothstep(0.05, 0.9, dot(tex.rgb, vec3(0.299, 0.587, 0.114)));
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float light = light_mask(tex);
	vec2 radius = TEXTURE_PIXEL_SIZE * glow_radius;
	float blur = (
		light_mask(texture(TEXTURE, UV + vec2(radius.x, 0.0))) +
		light_mask(texture(TEXTURE, UV - vec2(radius.x, 0.0))) +
		light_mask(texture(TEXTURE, UV + vec2(0.0, radius.y))) +
		light_mask(texture(TEXTURE, UV - vec2(0.0, radius.y)))
	) * 0.25;

	float body = light * body_opacity * body_color.a;
	float halo = blur * (1.0 - light) * glow_opacity * glow_color.a;
	float alpha = body + halo * (1.0 - body);
	vec3 body_rgb = body_color.rgb * sprite_tint.rgb * body_brightness;
	vec3 halo_rgb = glow_color.rgb * sprite_tint.rgb;
	vec3 rgb = (body_rgb * body + halo_rgb * halo * (1.0 - body)) / max(alpha, 0.0001);
	// 保留 Additive 发光，单次亮度由材质控制，并乘上动画和玩家设置的透明度。
	COLOR = vec4(rgb, alpha * sprite_tint.a);
}
