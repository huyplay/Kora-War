shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform int scorch_kind : hint_range(0, 4) = 0;
uniform vec4 char_color : source_color = vec4(0.065, 0.032, 0.028, 1.0);
uniform vec4 accent_color : source_color = vec4(0.980, 0.451, 0.086, 1.0);
uniform float intensity : hint_range(0.0, 3.0) = 1.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float seed_offset = 0.0;

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = dot(hash22(i), vec2(0.5));
	float b = dot(hash22(i + vec2(1.0, 0.0)), vec2(0.5));
	float c = dot(hash22(i + vec2(0.0, 1.0)), vec2(0.5));
	float d = dot(hash22(i + vec2(1.0, 1.0)), vec2(0.5));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y) * 2.0;
}

float voronoi_fissure(vec2 x) {
	vec2 n = floor(x);
	vec2 f = fract(x);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash22(n + g);
			vec2 r = g + (0.16 + 0.68 * o) - f;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return sqrt(d2) - sqrt(d1);
}

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	float r = length(p);
	float ang = atan(p.y, p.x);
	float disc_clip = 1.0 - smoothstep(0.90, 1.0, r);

	vec2 seed_v = vec2(seed_offset * 1.37, -seed_offset * 0.91);
	float n1 = noise2d(p * 3.8 + seed_v);
	float n2 = noise2d(p * 8.2 - seed_v * 0.7);
	float fbm = n1 * 0.64 + n2 * 0.36;

	float eff_int = clamp(intensity, 0.0, 1.35);
	float cool_fade = clamp(fade, 0.0, 1.0);
	float ember_decay = pow(cool_fade, 1.45);

	vec3 base_char = char_color.rgb;
	vec3 acc_glow = accent_color.rgb * (0.78 + 0.52 * eff_int);
	vec3 col = base_char;
	float mask_alpha = 0.0;

	if (scorch_kind == 0) {
		// 0: Fire Voronoi ember fissures + dark soot blast skirt
		float blast_lim = 0.84 + 0.11 * (fbm - 0.5) + 0.04 * cos(ang * 9.0 + seed_offset);
		float soot_skirt = 1.0 - smoothstep(blast_lim - 0.28, blast_lim, r);
		float edge = voronoi_fissure(p * 4.8 + seed_v + vec2(fbm - 0.5) * 0.68);
		float crack_w = mix(0.13, 0.055, clamp(r, 0.0, 1.0));
		float fissure = (1.0 - smoothstep(0.0, crack_w, edge)) * (1.0 - smoothstep(0.62, 0.86, r));
		float hot_vein = (1.0 - smoothstep(0.0, crack_w * 0.36, edge)) * (1.0 - smoothstep(0.52, 0.78, r));
		float center_ember = (1.0 - smoothstep(0.04, 0.30, r)) * 0.62;
		float pulse = 0.82 + 0.18 * sin(TIME * 3.6 - r * 4.8 + fbm * 2.5);

		float heat = clamp((max(fissure, center_ember) + hot_vein * 0.45) * ember_decay * pulse, 0.0, 1.0);
		vec3 ember_col = mix(acc_glow, mix(acc_glow, vec3(1.0, 0.94, 0.62), 0.45), hot_vein);
		col = mix(base_char * mix(1.0, 0.58, smoothstep(0.45, 0.85, r)), ember_col, heat);
		mask_alpha = clamp(soot_skirt * (0.76 + 0.24 * fbm) + fissure * 0.55, 0.0, 1.0);
	} else if (scorch_kind == 1) {
		// 1: Jagged Lichtenberg lightning fulgurite arcs
		float warp_ang = ang + (fbm - 0.5) * 0.62 + 0.13 * sin(r * 19.0 + seed_offset * 2.7);
		float trunk = pow(max(0.0, cos(warp_ang * 7.0 + seed_offset)), 18.0) * (1.0 - smoothstep(0.72, 0.94, r));
		float fork = pow(max(0.0, cos(warp_ang * 14.0 - r * 6.8 - seed_offset)), 22.0)
			* smoothstep(0.16, 0.34, r) * (1.0 - smoothstep(0.78, 0.95, r));
		float arc_ridge = clamp(trunk + fork * 0.88, 0.0, 1.0);
		float arc_halo = pow(max(0.0, cos(warp_ang * 7.0 + seed_offset)), 5.0) * (1.0 - smoothstep(0.68, 0.92, r));
		float center_burn = 1.0 - smoothstep(0.06, 0.48, r + (fbm - 0.5) * 0.14);

		float spark_glow = clamp(arc_ridge * ember_decay * (0.85 + 0.15 * sin(TIME * 7.5 + r * 8.0)), 0.0, 1.0);
		vec3 fulgurite_hi = mix(acc_glow, vec3(0.96, 0.98, 1.0), 0.35);
		col = mix(base_char, fulgurite_hi, spark_glow);
		mask_alpha = clamp(center_burn * 0.78 + arc_halo * 0.52 + arc_ridge * 0.88, 0.0, 1.0);
	} else if (scorch_kind == 2) {
		// 2: 6-fold frost rime glaze
		float a6 = ang + seed_offset * 0.5;
		float c6 = cos(a6 * 6.0);
		float hex_lim = 0.74 + 0.14 * c6 + 0.06 * (fbm - 0.5);
		float glaze_sheet = 1.0 - smoothstep(hex_lim - 0.18, hex_lim, r);
		float hex_rim = (1.0 - smoothstep(0.0, 0.048, abs(r - (hex_lim - 0.06)))) * glaze_sheet;

		float sec_a = abs(mod(a6 + 3.14159265, 1.04719755) - 0.52359878);
		float spine = (1.0 - smoothstep(0.0, 0.032, sec_a * r)) * (1.0 - smoothstep(0.72, 0.90, r));
		float fern_needles = smoothstep(0.45, 0.88, cos((sec_a * r - r * 0.44) * 32.0))
			* (1.0 - smoothstep(0.04, 0.19, sec_a * r)) * smoothstep(0.12, 0.25, r) * glaze_sheet;

		float rime_mask = clamp(spine * 0.85 + fern_needles * 0.75 + hex_rim * 0.82, 0.0, 1.0);
		vec3 rime_hi = mix(acc_glow, vec3(0.90, 0.97, 1.0), 0.32);
		col = mix(base_char * 1.15, rime_hi, rime_mask * (0.45 + 0.55 * cool_fade));
		mask_alpha = clamp(glaze_sheet * (0.58 + 0.22 * fbm) + rime_mask * 0.36, 0.0, 1.0);
	} else if (scorch_kind == 3) {
		// 3: Abyssal void corrosion rings
		float rw = r + (fbm - 0.5) * 0.12;
		float pool = 1.0 - smoothstep(0.66, 0.90, rw);
		float pits = smoothstep(0.30, 0.72, noise2d(p * 6.4 + seed_v * 1.3));
		float ring_a = 1.0 - smoothstep(0.0, 0.038, abs(rw - 0.32));
		float ring_b = 1.0 - smoothstep(0.0, 0.042, abs(rw - 0.58));
		float ring_c = 1.0 - smoothstep(0.0, 0.034, abs(rw - 0.78));
		float tendrils = smoothstep(0.38, 0.86, cos(ang * 8.0 + r * 5.6 - TIME * 0.75 + seed_offset)) * pool;

		float corr_glow = clamp((ring_a * 0.75 + ring_b * 0.88 + ring_c * 0.65 + tendrils * 0.35 * pits) * ember_decay, 0.0, 1.0);
		col = mix(base_char * mix(0.70, 1.12, pits), acc_glow * 0.92, corr_glow);
		mask_alpha = clamp(pool * (0.72 + 0.20 * pits) + (ring_b + ring_c) * 0.42, 0.0, 1.0);
	} else {
		// 4: Concentric hammer / root tectonic fracture cracks
		float rw = r + (fbm - 0.5) * 0.11;
		float crater_pit = 1.0 - smoothstep(0.08, 0.44, rw);
		float spall_inner = 1.0 - smoothstep(0.0, 0.034, abs(rw - 0.42));
		float spall_outer = 1.0 - smoothstep(0.0, 0.030, abs(rw - 0.72));
		float rad_ang = ang + (fbm - 0.5) * 0.46;
		float radial_cracks = pow(max(0.0, cos(rad_ang * 9.0 + seed_offset)), 20.0) * (1.0 - smoothstep(0.74, 0.93, r));
		float cobble_edge = (1.0 - smoothstep(0.0, 0.055, voronoi_fissure(p * 4.2 + seed_v))) * (1.0 - smoothstep(0.55, 0.82, r));

		float seam_mask = clamp(spall_inner * 0.82 + spall_outer * 0.72 + radial_cracks * 0.90 + cobble_edge * 0.65, 0.0, 1.0);
		col = mix(base_char, acc_glow * 0.85, seam_mask * ember_decay * 0.72);
		mask_alpha = clamp(crater_pit * 0.76 + seam_mask * 0.84, 0.0, 1.0);
	}

	float alpha_cap = 0.86 * eff_int * cool_fade;
	ALBEDO = col;
	ALPHA = clamp(mask_alpha * disc_clip * alpha_cap, 0.0, min(0.95, alpha_cap));
}
