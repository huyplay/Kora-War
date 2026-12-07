shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform int reticle_mode = 0;
uniform vec4 reticle_color : source_color = vec4(0.220, 0.741, 0.973, 0.55);
uniform vec2 rect_size = vec2(7.7, 3.0);
uniform float dir_sign = 0.0;
uniform float intensity : hint_range(0.4, 3.0) = 1.32;

varying float v_world_y;

void vertex() {
	v_world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	vec3 col = reticle_color.rgb;
	float alpha = 0.0;

	if (reticle_mode == 0) {
		// Deploy Zone / Lane Strip: crisp glowing perimeter border + forward-scrolling >>> tactical grid fading inward
		vec2 local_m = (UV - vec2(0.5)) * rect_size;
		vec2 edge_d = rect_size * 0.5 - abs(local_m);
		float d_border = min(edge_d.x, edge_d.y);

		float border = 1.0 - smoothstep(0.0, 0.11, d_border);
		float corner_boost = (1.0 - smoothstep(0.35, 0.95, max(edge_d.x, edge_d.y))) * border * 0.45;
		float inward_fade = exp(-max(d_border, 0.0) * 1.65);

		vec2 g = abs(fract(local_m * 0.85) - vec2(0.5));
		float grid = (1.0 - smoothstep(0.0, 0.045, min(g.x, g.y))) * (0.16 + 0.34 * inward_fade);

		float flow_d = (abs(dir_sign) > 0.1) ? sign(dir_sign) : 1.0;
		float chev_phase = fract((local_m.x * flow_d + abs(local_m.y) * 0.82) * 0.46 - TIME * 1.35);
		float chev = (1.0 - smoothstep(0.0, 0.11, abs(chev_phase - 0.5)))
			* (1.0 - smoothstep(rect_size.y * 0.18, rect_size.y * 0.46, abs(local_m.y))) * 0.36;

		float highlight = clamp(border * 0.85 + corner_boost + chev * 0.65, 0.0, 1.0);
		col = mix(reticle_color.rgb, reticle_color.rgb * 1.25 + vec3(0.12), highlight);
		float mask = border * 0.84 + corner_boost + inward_fade * 0.18 + grid + chev + 0.07;
		alpha = clamp(mask * reticle_color.a * 1.35, 0.0, 0.88);
	} else if (reticle_mode == 1) {
		// Spell AoE Disc: rotating segmented arcane rune outer ring + pulsing concentric wave + optional >>> chevrons
		vec2 p = UV * 2.0 - vec2(1.0);
		float r = length(p);
		float disc_clip = 1.0 - smoothstep(0.96, 1.0, r);
		float ang = atan(p.y, p.x);

		float outer_solid = 1.0 - smoothstep(0.0, 0.038, abs(r - 0.94));
		float rune_segs = (1.0 - smoothstep(0.0, 0.042, abs(r - 0.85)))
			* smoothstep(-0.05, 0.35, cos(ang * 12.0 + TIME * 1.85));
		float glyph_ticks = (1.0 - smoothstep(0.0, 0.026, abs(r - 0.76)))
			* smoothstep(0.35, 0.75, cos(ang * 24.0 - TIME * 2.4));

		float wave_t = fract(TIME * 0.72);
		float wave_r = wave_t * 0.90;
		float wave = (1.0 - smoothstep(0.0, 0.065, abs(r - wave_r))) * (1.0 - wave_t) * 0.65;
		float center_ret = (1.0 - smoothstep(0.0, 0.025, abs(r - 0.15))) * 0.48;

		float chev = 0.0;
		if (abs(dir_sign) > 0.25) {
			float d = sign(dir_sign);
			float c_phase = fract((p.x * d + abs(p.y) * 0.88) * 1.85 - TIME * 1.85);
			chev = (1.0 - smoothstep(0.0, 0.12, abs(c_phase - 0.5)))
				* (1.0 - smoothstep(0.20, 0.58, abs(p.y)))
				* (1.0 - smoothstep(0.50, 0.76, r)) * 0.68;
		}

		float ring_sum = outer_solid * 0.92 + rune_segs * 0.78 + glyph_ticks * 0.55 + wave + center_ret + chev;
		col = mix(reticle_color.rgb, reticle_color.rgb * 1.28 + vec3(0.14), clamp(outer_solid + chev, 0.0, 1.0));
		alpha = clamp((0.12 + ring_sum) * disc_clip * min(1.0, reticle_color.a * 1.45), 0.0, 0.92);
	} else {
		// Hero Hologram Mesh: crisp Fresnel scanline hologram
		vec3 n = normalize(NORMAL);
		vec3 v = normalize(VIEW);
		float fres = pow(1.0 - clamp(abs(dot(n, v)), 0.0, 1.0), 2.15);
		float scan = 0.68 + 0.32 * sin(v_world_y * 34.0 - TIME * 9.5);
		float sweep = exp(-abs(fract(v_world_y * 0.45 - TIME * 0.85) - 0.5) * 11.0);

		col = mix(reticle_color.rgb, reticle_color.rgb * 1.25 + vec3(0.16), clamp(fres * 0.55 + sweep * 0.40, 0.0, 1.0));
		alpha = clamp((0.20 + fres * 0.68 + sweep * 0.25) * scan * reticle_color.a, 0.0, 0.90);
	}

	ALBEDO = col * intensity;
	ALPHA = alpha;
}
