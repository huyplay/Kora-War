shader_type spatial;
render_mode blend_add, cull_disabled, unshaded, depth_draw_never;

uniform vec4 flame_color : source_color = vec4(0.984, 0.573, 0.235, 1.0);
uniform float time_offset = 0.0;
uniform float intensity : hint_range(0.2, 5.0) = 1.9;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

void fragment() {
	float h = clamp(1.0 - UV.y, 0.0, 1.0);
	float t = TIME * 3.6 + time_offset;

	float n1 = noise2d(vec2(UV.x * 4.5, h * 3.8 - t));
	float n2 = noise2d(vec2(UV.x * 8.2 + 3.1, h * 6.5 - t * 1.45));
	float turb = n1 * 0.62 + n2 * 0.38;

	float sway = (turb - 0.5) * 0.28 * pow(h, 0.85);
	float dx = abs((UV.x - 0.5) + sway) * 2.0;

	// Main flame body + split outer tongues
	float half_w = mix(0.84, 0.06, pow(h, 0.78));
	float body = 1.0 - smoothstep(half_w * 0.35, half_w, dx);
	float tongue = smoothstep(0.32, 0.85, turb) * (1.0 - smoothstep(0.15, 0.98, h));
	float base_fade = smoothstep(0.0, 0.14, h) * (1.0 - smoothstep(0.72, 1.0, h));

	float core_mask = (1.0 - smoothstep(0.0, 0.42, dx)) * (1.0 - smoothstep(0.0, 0.48, h));
	vec3 tip_col = vec3(0.863, 0.149, 0.149);
	vec3 core_col = vec3(0.996, 0.941, 0.541);
	vec3 col = mix(flame_color.rgb, tip_col, smoothstep(0.38, 0.92, h));
	col = mix(col, core_col, clamp(core_mask * 1.15, 0.0, 1.0));

	float alpha = clamp((body * 0.85 + tongue * 0.38) * base_fade * flame_color.a, 0.0, 1.0);
	ALBEDO = col * intensity;
	ALPHA = alpha;
}
