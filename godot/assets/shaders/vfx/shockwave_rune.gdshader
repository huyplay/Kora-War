shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 rune_color : source_color = vec4(0.25, 0.80, 1.0, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.25;
uniform float intensity : hint_range(0.2, 5.0) = 1.40;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x);

	float wave_r = mix(0.18, 0.95, progress);
	float wave_ring = 1.0 - smoothstep(0.0, 0.125, abs(r - wave_r));
	float wave_core = 1.0 - smoothstep(0.0, 0.042, abs(r - wave_r));
	float outer_rim = 1.0 - smoothstep(0.0, 0.055, abs(r - 0.90));
	float inner_rim = 1.0 - smoothstep(0.0, 0.045, abs(r - 0.52));

	// 8-point arcane star spokes + rotating glyph ticks
	float spokes = smoothstep(0.76, 0.98, abs(cos(ang * 4.0 + TIME * 1.6)))
		* smoothstep(0.20, 0.50, r) * (1.0 - smoothstep(0.86, 0.94, r));
	float glyph_dots = smoothstep(0.60, 0.95, cos(ang * 16.0 - TIME * 3.0))
		* (1.0 - smoothstep(0.0, 0.075, abs(r - 0.72)));
	float center_fill = (1.0 - smoothstep(0.0, 0.90, r)) * 0.16;

	// Subtle dark contrast halo beneath expanding wave & outer rune rim so light hues pop on stone
	float shadow_band = max(
		1.0 - smoothstep(0.0, 0.18, abs(r - wave_r)),
		1.0 - smoothstep(0.0, 0.095, abs(r - 0.90))
	) * 0.28;

	float fade = 1.0 - smoothstep(0.62, 1.0, progress);
	float pattern = clamp(wave_ring * 1.08 + outer_rim * 0.92 + inner_rim * 0.68 + spokes * 0.54 + glyph_dots * 0.64 + center_fill, 0.0, 1.0);
	float circle_clip = 1.0 - smoothstep(0.95, 1.0, r);

	// AGX-safe dark-shadow -> vivid-mid -> controlled-core chroma ramp
	vec3 shadow_col = rune_color.rgb * 0.20;
	vec3 mid_col = rune_color.rgb;
	vec3 core_col = mix(rune_color.rgb * 1.18, vec3(1.0, 0.97, 0.88), 0.36);

	vec3 col = mix(shadow_col, mid_col, smoothstep(0.08, 0.52, pattern));
	col = mix(col, core_col, clamp(wave_core * 0.78 + outer_rim * 0.35, 0.0, 1.0));

	float eff_int = clamp(intensity, 0.35, 1.44);
	ALBEDO = col * eff_int;
	float alpha_raw = max(shadow_band, pattern * 0.95) * fade * circle_clip * rune_color.a;
	ALPHA = clamp(alpha_raw, 0.0, 0.92);
}
