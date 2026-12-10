shader_type canvas_item;

uniform float table_glow : hint_range(0.0, 3.0) = 1.15;
uniform float ring_speed : hint_range(0.0, 3.0) = 1.0;
uniform float turn_bias : hint_range(-1.0, 1.0) = -1.0;
uniform float ban_mode : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float sum = 0.0;
	float amp = 0.5;
	mat2 rot = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	for (int i = 0; i < 4; i++) {
		sum += amp * vnoise(p);
		p = rot * p * 2.03 + vec2(11.7, 5.3);
		amp *= 0.5;
	}
	return sum;
}

vec2 rot2d(vec2 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(p.x * c - p.y * s, p.x * s + p.y * c);
}

void fragment() {
	vec2 uv = UV;
	float aspect = 1.7778;
	if (SCREEN_PIXEL_SIZE.x > 0.000001 && SCREEN_PIXEL_SIZE.y > 0.000001) {
		aspect = clamp(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.1, 2.6);
	}

	float t = TIME * ring_speed;
	float glow_k = clamp(table_glow, 0.0, 3.0);
	float bias = clamp(turn_bias, -1.0, 1.0);
	float ban_w = smoothstep(0.15, 0.85, clamp(ban_mode, 0.0, 1.0));

	// Aspect-corrected war-table coordinates centered slightly below top header
	vec2 center_uv = vec2(0.5, 0.53);
	vec2 p = vec2((uv.x - center_uv.x) * aspect, uv.y - center_uv.y);
	float r = length(p);
	float ang = atan(p.y, p.x);

	// 1. Carved Dark Obsidian & Chiselled Slate Surface + Vignette
	float slate_coarse = fbm(p * 4.6 + vec2(2.4, -1.7));
	float slate_fine = vnoise(p * 22.0 + vec2(slate_coarse * 1.8));
	float vein_wave = abs(fbm(p * 6.8 + vec2(slate_coarse * 1.35)) - 0.48);
	float stone_vein = 1.0 - smoothstep(0.0, 0.035, vein_wave);

	vec3 obsidian_core = vec3(0.072, 0.056, 0.118);
	vec3 obsidian_deep = vec3(0.024, 0.019, 0.044);
	float table_rad_fade = smoothstep(0.06, 0.96, length(vec2((uv.x - 0.5) * 1.18, (uv.y - 0.52) * 1.24)));
	vec3 base_col = mix(obsidian_core, obsidian_deep, table_rad_fade);
	base_col += (slate_coarse - 0.5) * 0.022 + (slate_fine - 0.5) * 0.010;
	base_col -= stone_vein * 0.014;

	// 2. Directional Sapphire-Left vs Crimson-Right Ley-Line Energy Tide (or Ban Ward Pulse)
	vec3 sapphire = vec3(0.10, 0.56, 0.98);
	vec3 crimson = vec3(0.94, 0.18, 0.27);
	vec3 amber_ward = vec3(0.96, 0.54, 0.14);
	vec3 bronze_gold = vec3(0.86, 0.65, 0.24);
	vec3 bright_gold = vec3(0.99, 0.85, 0.42);

	float ally_weight = mix(clamp(0.58 - 0.42 * bias, 0.15, 1.0), 0.46, ban_w);
	float enemy_weight = mix(clamp(0.58 + 0.42 * bias, 0.15, 1.0), 0.46, ban_w);

	// Flanking rack wells (Sapphire Ally left, Crimson Enemy right)
	float d_left = length(vec2((uv.x - 0.12) * aspect, (uv.y - 0.53) * 0.92));
	float d_right = length(vec2((uv.x - 0.88) * aspect, (uv.y - 0.53) * 0.92));
	float well_left = exp(-d_left * 3.1) * ally_weight;
	float well_right = exp(-d_right * 3.1) * enemy_weight;

	// Shifting directional ley-line front & drifting FBM mist
	float mist_a = fbm(p * 3.1 + vec2(t * 0.045, -t * 0.028));
	float mist_b = fbm(p * 5.4 - vec2(t * 0.036, t * 0.042) + vec2(mist_a * 0.9));
	float arcane_mist = smoothstep(0.34, 0.82, mist_a * 0.58 + mist_b * 0.42);

	float tide_shift = -bias * 0.22 * (1.0 - ban_w);
	float tide_axis = p.x + tide_shift + (mist_a - 0.5) * 0.14;
	float left_tide = smoothstep(0.24, -0.52, tide_axis) * exp(-abs(p.y) * 2.15) * ally_weight;
	float right_tide = smoothstep(-0.24, 0.52, tide_axis) * exp(-abs(p.y) * 2.15) * enemy_weight;

	// Flowing ley-line filaments carved through the slate
	float ley_field_l = abs(sin((p.y * 6.5 + mist_b * 2.3) + p.x * 2.2 - t * 0.55));
	float ley_field_r = abs(sin((p.y * 6.5 - mist_a * 2.3) - p.x * 2.2 - t * 0.55));
	float filament_l = (1.0 - smoothstep(0.0, 0.11, ley_field_l)) * left_tide * 0.42;
	float filament_r = (1.0 - smoothstep(0.0, 0.11, ley_field_r)) * right_tide * 0.42;

	vec3 tide_col = sapphire * (well_left * 0.15 + left_tide * 0.085 + filament_l * 0.22);
	tide_col += crimson * (well_right * 0.15 + right_tide * 0.085 + filament_r * 0.22);

	// Subtle arcane FBM mist tinted by local ley-line dominance
	vec3 mist_tint = mix(sapphire, crimson, smoothstep(-0.35, 0.35, tide_axis));
	mist_tint = mix(mist_tint, mix(crimson, amber_ward, 0.45), ban_w * 0.72);
	vec3 mist_col = mist_tint * (arcane_mist * 0.065 * (0.55 + 0.45 * max(ally_weight, enemy_weight)));

	// 3. Dual Counter-Rotating Engraved Gold/Bronze Astrolabe Rune Rings
	float outer_r = 0.435;
	float outer_in_r = 0.398;
	float inner_r = 0.295;
	float inner_in_r = 0.262;

	vec2 p_cw = rot2d(p, t * 0.18 + 0.22);
	vec2 p_ccw = rot2d(p, -t * 0.27 - 0.45);
	float ang_cw = atan(p_cw.y, p_cw.x);
	float ang_ccw = atan(p_ccw.y, p_ccw.x);

	// Carved stone recess grooves under both astrolabe bands
	float groove_outer = 1.0 - smoothstep(0.016, 0.032, abs(r - 0.416));
	float groove_inner = 1.0 - smoothstep(0.014, 0.028, abs(r - 0.278));
	base_col *= (1.0 - 0.36 * max(groove_outer, groove_inner));

	// Outer clockwise astrolabe band: dual bronze rails + 24 degree ticks + 12 rune arcs
	float rail_o1 = 1.0 - smoothstep(0.0, 0.0042, abs(r - outer_r));
	float rail_o2 = 1.0 - smoothstep(0.0, 0.0036, abs(r - outer_in_r));
	float band_o = smoothstep(outer_in_r + 0.003, outer_in_r + 0.009, r) * (1.0 - smoothstep(outer_r - 0.009, outer_r - 0.003, r));
	float ticks_24 = smoothstep(0.86, 0.98, cos(ang_cw * 24.0)) * band_o;
	float runes_12 = smoothstep(0.18, 0.55, cos(ang_cw * 12.0)) * smoothstep(0.15, 0.75, sin(ang_cw * 36.0 + 0.8)) * band_o * (1.0 - smoothstep(0.0, 0.006, abs(r - 0.416)));
	float cardinal_4 = smoothstep(0.985, 0.999, cos(ang_cw * 4.0)) * (1.0 - smoothstep(0.0, 0.030, abs(r - 0.416)));
	float outer_metal = clamp(rail_o1 * 0.95 + rail_o2 * 0.78 + ticks_24 * 0.65 + runes_12 * 0.72 + cardinal_4 * 0.90, 0.0, 1.35);

	// Inner counter-clockwise astrolabe band: dual rails + 16 glyph segments + meridian crosshairs
	float rail_i1 = 1.0 - smoothstep(0.0, 0.0040, abs(r - inner_r));
	float rail_i2 = 1.0 - smoothstep(0.0, 0.0034, abs(r - inner_in_r));
	float band_i = smoothstep(inner_in_r + 0.003, inner_in_r + 0.008, r) * (1.0 - smoothstep(inner_r - 0.008, inner_r - 0.003, r));
	float runes_16 = smoothstep(0.10, 0.48, cos(ang_ccw * 16.0)) * smoothstep(0.05, 0.72, cos(ang_ccw * 48.0)) * band_i;
	float cross_hair = ((1.0 - smoothstep(0.0, 0.0028, abs(p.x))) + (1.0 - smoothstep(0.0, 0.0028, abs(p.y))))
		* smoothstep(0.14, 0.22, r) * (1.0 - smoothstep(0.45, 0.52, r)) * 0.35;
	float inner_metal = clamp(rail_i1 * 0.90 + rail_i2 * 0.74 + runes_16 * 0.68 + cross_hair, 0.0, 1.25);

	// Directional energy infusion along the engraved astrolabe channels
	vec3 active_turn_tint = mix(sapphire, crimson, clamp(bias * 0.5 + 0.5, 0.0, 1.0));
	float side_arc_align = clamp((-p.x / max(r, 0.08)) * (-bias), -1.0, 1.0);
	float turn_ring_charge = smoothstep(-0.2, 0.85, side_arc_align) * (1.0 - ban_w);

	vec3 ring_col = mix(bronze_gold, bright_gold, 0.42 * clamp(outer_metal + inner_metal, 0.0, 1.0));
	ring_col = mix(ring_col, mix(bright_gold, active_turn_tint, 0.55), turn_ring_charge * 0.65);

	// 4. Ban Phase Amber-Crimson Ward Seal Pulse (ban_mode > 0.5)
	float ward_pulse = 0.78 + 0.22 * sin(t * 2.4);
	float oct_ang = mod(ang_ccw + 0.3926991, 0.7853982) - 0.3926991;
	float oct_r = r * cos(oct_ang) / cos(0.3926991);
	float ward_oct = (1.0 - smoothstep(0.0, 0.0055, abs(oct_r - 0.195)))
		+ (1.0 - smoothstep(0.0, 0.0040, abs(oct_r - 0.168))) * 0.65;
	float ward_spokes = smoothstep(0.96, 0.998, cos(ang_cw * 8.0)) * smoothstep(0.16, 0.20, r) * (1.0 - smoothstep(0.39, 0.43, r));
	vec3 ward_hue = mix(crimson, amber_ward, 0.45 + 0.35 * sin(ang * 4.0 - t * 1.4));
	vec3 ward_col = ward_hue * (ward_oct * 0.42 + ward_spokes * 0.24 + (outer_metal + inner_metal) * 0.16) * ban_w * ward_pulse;

	ring_col = mix(ring_col, mix(amber_ward, crimson, 0.42), ban_w * 0.55);
	vec3 engraved_rings = ring_col * (outer_metal * 0.19 + inner_metal * 0.17);

	// Combine obsidian base + energy tide + FBM mist + astrolabe rings + ban ward
	vec3 glow_layers = (tide_col + mist_col + engraved_rings + ward_col) * glow_k;
	// AGX-safe dark-fantasy highlight compression (never washes out UI cards or text!)
	glow_layers = glow_layers / (1.0 + glow_layers * 0.75);
	vec3 col = base_col + glow_layers;

	// Carved medieval border vignette framing Pillars & Header
	vec2 edge_d = abs(uv - vec2(0.5)) * 2.0;
	float edge_vig = smoothstep(0.62, 1.08, max(edge_d.x * 0.94, edge_d.y * 0.98));
	col *= mix(1.0, 0.46, edge_vig);

	COLOR = vec4(clamp(col, vec3(0.0), vec3(0.85)), 1.0);
}
