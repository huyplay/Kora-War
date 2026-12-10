shader_type spatial;
render_mode cull_back;

uniform vec4 glass_primary : source_color = vec4(0.18, 0.44, 0.92, 1.0);
uniform vec4 glass_accent : source_color = vec4(0.96, 0.65, 0.14, 1.0);
uniform vec4 glass_ruby : source_color = vec4(0.82, 0.16, 0.36, 1.0);
uniform vec4 lead_color : source_color = vec4(0.08, 0.07, 0.10, 1.0);
uniform float glow_energy : hint_range(0.0, 4.0) = 1.35;
uniform float aspect_ratio : hint_range(0.3, 2.0) = 0.62;
uniform float diamond_scale : hint_range(4.0, 18.0) = 8.5;
uniform float rose_center_y : hint_range(0.15, 0.5) = 0.33;
uniform float rose_radius : hint_range(0.08, 0.40) = 0.16;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

void fragment() {
	// Aspect-corrected window coordinates in units of window height.
	vec2 p = vec2((UV.x - 0.5) * aspect_ratio, UV.y);
	vec2 rose_c = vec2(0.0, rose_center_y);
	vec2 rp = p - rose_c;
	float r_dist = length(rp);
	float r_ang = atan(rp.y, rp.x);

	// 1. Procedural Gothic diamond lead-came lattice
	vec2 d_uv = vec2(p.x * 1.38 + p.y, -p.x * 1.38 + p.y) * diamond_scale;
	vec2 d_id = floor(d_uv);
	vec2 d_f = fract(d_uv);
	vec2 d_edge_v = min(d_f, 1.0 - d_f);
	float diamond_dist = min(d_edge_v.x, d_edge_v.y);
	float diamond_came = smoothstep(0.045, 0.082, diamond_dist);

	float border_x = (0.5 - abs(UV.x - 0.5)) * aspect_ratio;
	float border_y = min(UV.y, 1.0 - UV.y);
	float outer_border = smoothstep(0.012, 0.024, min(border_x, border_y));
	float center_tracery = smoothstep(0.008, 0.016, abs(p.x));
	float lattice_mask = diamond_came * outer_border * mix(1.0, center_tracery, step(rose_center_y + rose_radius, UV.y));

	float h_val = hash21(d_id);
	vec3 quarry_col = mix(glass_primary.rgb, glass_primary.rgb * vec3(0.72, 0.85, 1.18), fract(h_val * 3.7));
	if (h_val > 0.82) {
		quarry_col = glass_accent.rgb;
	} else if (h_val > 0.60) {
		quarry_col = mix(glass_ruby.rgb, glass_primary.rgb, 0.25);
	}
	float quarry_center = clamp(diamond_dist * 2.4, 0.0, 1.0);
	quarry_col *= mix(0.72, 1.18, quarry_center) * mix(1.16, 0.82, UV.y);

	// 2. Upper Rose-Window Circular Medallion & 8 Radial Spokes
	float sector_step = 0.78539816;
	float sector_idx = floor((r_ang + 3.14159265) / sector_step);
	float sector_a = mod(r_ang + 3.14159265, sector_step) - 0.39269908;
	float spoke_dist = abs(sin(sector_a)) * r_dist;

	float outer_ring_d = abs(r_dist - rose_radius);
	float mid_ring_d = abs(r_dist - rose_radius * 0.54);
	float hub_ring_d = abs(r_dist - rose_radius * 0.18);
	float petal_cusp = rose_radius * (0.86 + 0.09 * cos(sector_a * 4.0));
	float cusp_d = abs(r_dist - petal_cusp);

	float rose_lead_d = min(min(outer_ring_d, mid_ring_d), min(hub_ring_d, cusp_d));
	if (r_dist > rose_radius * 0.18) {
		rose_lead_d = min(rose_lead_d, spoke_dist);
	}
	float rose_came = smoothstep(0.0065, 0.013, rose_lead_d);

	float s_mod = mod(sector_idx, 2.0);
	vec3 outer_petal_col = mix(glass_primary.rgb * 1.12, glass_ruby.rgb * 1.08, s_mod);
	vec3 inner_petal_col = mix(glass_accent.rgb, glass_ruby.rgb * 1.15, 1.0 - s_mod);
	vec3 rose_pane_col = outer_petal_col;
	if (r_dist < rose_radius * 0.18) {
		rose_pane_col = glass_accent.rgb * 1.25;
	} else if (r_dist < rose_radius * 0.54) {
		rose_pane_col = inner_petal_col;
	}
	float rose_radial_glow = mix(1.25, 0.88, clamp(r_dist / max(rose_radius, 0.001), 0.0, 1.0));
	rose_pane_col *= rose_radial_glow;

	float in_rose = 1.0 - smoothstep(rose_radius - 0.004, rose_radius + 0.004, r_dist);
	float ring_collar = smoothstep(0.008, 0.016, outer_ring_d);
	float came_mask = mix(lattice_mask * ring_collar, rose_came, in_rose);
	vec3 pane_col = mix(quarry_col, rose_pane_col, in_rose);

	// Dark metallic lead cames (ROUGHNESS 0.75, METALLIC 0.65) framing glowing jewel panes
	ALBEDO = mix(lead_color.rgb, pane_col * 0.34, came_mask);
	ROUGHNESS = mix(0.75, 0.22, came_mask);
	METALLIC = mix(0.65, 0.06, came_mask);
	EMISSION = pane_col * came_mask * glow_energy;
}
