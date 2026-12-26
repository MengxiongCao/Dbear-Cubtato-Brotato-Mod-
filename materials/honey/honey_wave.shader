shader_type canvas_item;
render_mode unshaded;

uniform vec4 color_A : hint_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 color_B : hint_color = vec4(1.0);
uniform float wave_speed : hint_range(0.0, 2.0, 0.01) = 0.55;
uniform float wave_size : hint_range(0.5, 3.0, 0.05) = 1.35;
uniform float wave_strength : hint_range(0.0, 0.1, 0.001) = 0.05;

void fragment() {
	// 两个方向错开四分之一周期，液面和描边共用同一条连续的波形。
	vec2 p = UV - vec2(0.5);
	float phase = TIME * wave_speed * 6.283185;
	float frequency = 6.283185 / wave_size;
	vec2 wave = vec2(sin(p.y * frequency + phase), cos(p.x * frequency - phase));
	// 靠近贴图边界时收住位移，防止小液滴被裁掉。
	float margin = 0.5 - max(abs(p.x), abs(p.y));
	vec2 uv = UV + wave * wave_strength * smoothstep(0.0, 0.12, margin);

	vec4 tex = texture(TEXTURE, uv);
	vec4 tint = mix(color_A, color_B, tex.r);
	COLOR = vec4(tint.rgb, tint.a * tex.a) * MODULATE;
}
