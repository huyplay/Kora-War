shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 rune_color : source_color = vec4(0.25, 0.80, 1.0, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.25;
uniform float intensity : hint_range(0.2, 5.0) = 2.1;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x);

	float wave_r = mix(0.18, 0.96, progress);
	float wave_ring = 1.0 - smoothstep(0.0, 0.13, abs(r - wave_r));
	float outer_rim = 1.0 - smoothstep(0.0, 0.06, abs(r - 0.90));
	float inner_rim = 1.0 - smoothstep(0.0, 0.05, abs(r - 0.52));

	// 8-point arcane star spokes + rotating glyph ticks
	float spokes = smoothstep(0.75, 0.98, abs(cos(ang * 4.0 + TIME * 1.6))) * smoothstep(0.20, 0.50, r) * (1.0 - smoothstep(0.86, 0.95, r));
	float glyph_dots = smoothstep(0.60, 0.95, cos(ang * 16.0 - TIME * 3.0)) * (1.0 - smoothstep(0.0, 0.08, abs(r - 0.72)));
	float center_fill = (1.0 - smoothstep(0.0, 0.92, r)) * 0.22;

	float fade = 1.0 - smoothstep(0.62, 1.0, progress);
	float total = (wave_ring * 1.15 + (outer_rim + inner_rim * 0.7 + spokes * 0.55 + glyph_dots * 0.65 + center_fill)) * fade;
	float circle_clip = 1.0 - smoothstep(0.95, 1.0, r);

	ALBEDO = mix(rune_color.rgb, vec3(1.0), clamp(wave_ring * 0.55, 0.0, 1.0)) * intensity;
	ALPHA = clamp(total * circle_clip * rune_color.a, 0.0, 1.0);
}

