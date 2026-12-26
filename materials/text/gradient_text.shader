shader_type canvas_item;
render_mode unshaded;

uniform sampler2D gradients;
uniform float gradient_rows = 1.0;
uniform float font_height = 24.0;

varying vec4 glyph_color;
varying vec2 local_position;

void vertex() {
	glyph_color = COLOR;
	local_position = VERTEX;
}

void fragment() {
	vec4 ink = texture(TEXTURE, UV);
	vec4 tint = glyph_color;
	// 只有明确标记的文字使用色带，其他字符、描边和图标保留原色。
	float row = floor(glyph_color.g * 255.0 + 0.5);
	if (abs(glyph_color.r - 1.0 / 255.0) < 0.0019 && abs(glyph_color.b - 254.0 / 255.0) < 0.0019 && row < gradient_rows) {
		// 在实际像素坐标上采样，柔和的斜向往复渐变跨过每个字形。
		float phase = (local_position.y + local_position.x * 0.22) / max(font_height, 1.0);
		float t = 1.0 - abs(mod(phase, 2.0) - 1.0);
		vec4 rainbow = texture(gradients, vec2((0.5 + t * 127.0) / 128.0, (row + 0.5) / gradient_rows));
		tint = vec4(rainbow.rgb, rainbow.a * glyph_color.a);
	}
	COLOR = ink * tint;
}
