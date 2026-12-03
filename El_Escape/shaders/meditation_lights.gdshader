shader_type canvas_item;
render_mode unshaded;

float glow(vec2 uv, vec2 center, vec2 radius) {
	vec2 d = (uv - center) / radius;
	return exp(-dot(d, d) * 2.0);
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	float breath = 0.93 + 0.07 * sin(TIME * 0.7);
	float warmth = glow(UV, vec2(0.12, 0.95), vec2(0.14, 0.022));
	warmth += glow(UV, vec2(0.92, 0.965), vec2(0.12, 0.02));
	warmth += 0.45 * glow(UV, vec2(0.15, 0.965), vec2(0.035, 0.02));
	float moon = glow(UV, vec2(0.74, 0.796), vec2(0.055, 0.02));
	vec3 light = vec3(1.0, 0.61, 0.22) * warmth * 0.15 * breath;
	light += vec3(0.80, 0.83, 1.0) * moon * 0.07;
	COLOR = vec4(base.rgb + light, base.a);
}
