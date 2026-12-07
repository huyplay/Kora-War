shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 dome_color : source_color = vec4(0.35, 0.85, 1.0, 0.85);
uniform float rim_power : hint_range(0.8, 6.0) = 3.4;
uniform float base_glow : hint_range(0.0, 0.4) = 0.02;
uniform float hex_scale : hint_range(6.0, 32.0) = 16.0;
uniform float scan_speed : hint_range(0.0, 4.0) = 0.72;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float intensity : hint_range(0.2, 4.0) = 1.25;

float hex_edge_dist(vec2 p) {
	const vec2 s = vec2(1.0, 1.7320508);
	vec2 a = mod(p, s) - s * 0.5;
	vec2 b = mod(p - s * 0.5, s) - s * 0.5;
	vec2 gv = (dot(a, a) < dot(b, b)) ? a : b;
	vec2 av = abs(gv);
	return 0.5 - max(av.x, dot(av, vec2(0.5, 0.8660254)));
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float rim = pow(1.0 - clamp(abs(dot(n, v)), 0.0, 1.0), rim_power);

	// True 6-sided hexagonal honeycomb lattice distance + top-down activation scanline
	vec2 hex_uv = vec2(UV.x * hex_scale, UV.y * hex_scale * 0.62) + vec2(12.0, 12.0);
	float d_hex = hex_edge_dist(hex_uv);
	float hex_line = 1.0 - smoothstep(0.0, 0.062, d_hex);

	float scan_y = fract(TIME * scan_speed);
	float scanline = exp(-abs(UV.y - scan_y) * 16.0);
	float pole_mask = smoothstep(0.0, 0.07, UV.y) * (1.0 - smoothstep(0.92, 1.0, UV.y));
	float lattice = hex_line * (0.20 + 0.62 * scanline + 0.28 * rim) * pole_mask;

	// Keep chromaticity rich and saturated to prevent AGX milky whiteout
	vec3 deep_tone = dome_color.rgb * 0.84;
	vec3 bright_tone = dome_color.rgb * 1.28 + vec3(0.08, 0.07, 0.04) * rim;
	vec3 col = mix(deep_tone, bright_tone, clamp(rim * 0.72 + scanline * 0.35 + hex_line * 0.25, 0.0, 1.0));

	float eff_intensity = clamp(intensity, 0.2, 1.42);
	ALBEDO = col * eff_intensity;
	float alpha_raw = (rim * 0.76 + lattice + scanline * 0.16 * pole_mask + base_glow) * fade * dome_color.a;
	ALPHA = clamp(alpha_raw, 0.0, 0.90);
}
