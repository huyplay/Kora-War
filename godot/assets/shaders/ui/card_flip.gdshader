shader_type canvas_item;

uniform sampler2D front_tex : source_color, filter_linear;
uniform float has_front_tex : hint_range(0.0, 1.0) = 0.0;
uniform vec2 front_pad_uv = vec2(0.0, 0.0);
uniform float flip_progress : hint_range(-0.25, 1.25) = 1.0;
uniform float flip_dir : hint_range(-1.0, 1.0) = 1.0;
uniform float flip_axis : hint_range(0.0, 1.0) = 0.0;
uniform float tilt_x : hint_range(-0.65, 0.65) = 0.0;
uniform float tilt_y : hint_range(-0.65, 0.65) = 0.0;
uniform float perspective : hint_range(0.04, 0.90) = 0.38;
uniform float edge_thickness : hint_range(0.005, 0.08) = 0.032;
uniform float foil_intensity : hint_range(0.0, 1.5) = 0.78;
uniform float red_back : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rarity_color : source_color = vec4(0.98, 0.80, 0.08, 1.0);
uniform vec2 rect_size = vec2(114.0, 148.0);
uniform float overscan : hint_range(1.0, 1.8) = 1.30;
uniform float lift_arc_px : hint_range(0.0, 32.0) = 10.0;

varying vec2 v_quad_p;

float sd_round_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - (b - vec2(r));
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

vec3 rot_axis_rodrigues(vec3 v, vec3 u, float c, float s) {
	return v * c + cross(u, v) * s + u * dot(u, v) * (1.0 - c);
}

vec3 apply_world_tilt(vec3 v, float tx, float ty) {
	float cy = cos(ty);
	float sy = sin(ty);
	vec3 v1 = vec3(v.x * cy - v.z * sy, v.y, v.x * sy + v.z * cy);
	float cx = cos(tx);
	float sx = sin(tx);
	return vec3(v1.x, v1.y * cx - v1.z * sx, v1.y * sx + v1.z * cx);
}

float heater_shield_sdf(vec2 q) {
	// q in aspect-correct card coords centered at shield origin
	float top_y = -0.205;
	float bot_y = 0.245;
	float t = clamp((q.y - top_y) / (bot_y - top_y), 0.0, 1.0);
	float arch_top = top_y + 0.016 * cos(clamp(q.x / 0.19, -1.0, 1.0) * 3.14159265);
	float half_w = 0.195 * pow(max(1.0 - t * t * 0.94, 0.0001), 0.58) * (1.0 - 0.16 * smoothstep(0.58, 1.0, t));
	float dx = abs(q.x) - half_w;
	float dy = max(arch_top - q.y, q.y - bot_y);
	if (q.y < arch_top) {
		return length(vec2(max(abs(q.x) - 0.195, 0.0), arch_top - q.y));
	}
	if (q.y > bot_y) {
		return length(vec2(abs(q.x), q.y - bot_y));
	}
	return max(dx * 0.86, dy);
}

vec3 render_royal_card_back(vec2 uv, float asp, vec3 n_world, vec3 view_dir, float apex_glow) {
	vec2 p = vec2(uv.x - 0.5, (uv.y - 0.5) * asp);
	vec2 half_ext = vec2(0.5, 0.5 * asp);
	float r_corner = 6.5 / max(rect_size.x, 48.0);
	float d_outer = sd_round_box(p, half_ext, r_corner);
	float border_d = -d_outer;

	// Gold palette & Sapphire / Crimson royal enamel palette
	vec3 gold_hi = vec3(0.996, 0.945, 0.560);
	vec3 gold_mid = vec3(0.855, 0.620, 0.085);
	vec3 gold_low = vec3(0.455, 0.220, 0.045);
	vec3 dark_seam = vec3(0.045, 0.032, 0.082);

	vec3 field_deep = mix(vec3(0.082, 0.155, 0.380), vec3(0.290, 0.048, 0.065), red_back);
	vec3 field_mid = mix(vec3(0.118, 0.227, 0.541), vec3(0.498, 0.114, 0.114), red_back);
	vec3 field_bright = mix(vec3(0.145, 0.388, 0.922), vec3(0.863, 0.149, 0.149), red_back);

	// Quilted royal diamond lattice interior
	float rad = length(p / vec2(0.44, 0.44 * asp));
	vec3 field_col = mix(field_bright, field_mid, smoothstep(0.05, 0.72, rad));
	field_col = mix(field_col, field_deep, smoothstep(0.58, 1.05, rad));

	float d_u = (p.x + p.y) * 10.0;
	float d_v = (p.x - p.y) * 10.0;
	vec2 cell_f = fract(vec2(d_u, d_v)) - vec2(0.5);
	float quilt = clamp(0.5 - max(abs(cell_f.x), abs(cell_f.y)), 0.0, 0.5) * 2.0;
	float bevel_light = clamp((cell_f.x + cell_f.y) * -0.85, -0.35, 0.35);
	field_col *= (0.86 + 0.24 * quilt + 0.16 * bevel_light);

	float edge_grid = max(smoothstep(0.435, 0.49, abs(cell_f.x)), smoothstep(0.435, 0.49, abs(cell_f.y)));
	field_col = mix(field_col, mix(gold_mid, gold_hi, 0.4), edge_grid * 0.28);
	float stud = 1.0 - smoothstep(0.0, 0.09, length(abs(cell_f) - vec2(0.5)));
	field_col = mix(field_col, gold_hi, stud * 0.42);

	// Inner engraved gold pinstripe frame
	float d_pin = abs(border_d - 0.082);
	float pin_mask = 1.0 - smoothstep(0.004, 0.011, d_pin);
	field_col = mix(field_col, mix(gold_mid, gold_hi, 0.5), pin_mask * 0.72);

	// Embossed Golden Heater Shield + Faceted Rarity Gem
	vec2 q_sh = vec2(p.x, p.y + 0.01 * asp);
	float sh_shadow = 1.0 - smoothstep(-0.008, 0.032, heater_shield_sdf(q_sh - vec2(0.014, 0.022)));
	field_col *= (1.0 - sh_shadow * 0.56);

	float sh_d = heater_shield_sdf(q_sh);
	float sh_outer = 1.0 - smoothstep(-0.005, 0.006, sh_d);
	if (sh_outer > 0.001) {
		float sh_inner_mask = 1.0 - smoothstep(-0.036, -0.026, sh_d);
		float sh_bevel_slope = clamp((-q_sh.x * 2.2 - q_sh.y * 1.9) * 0.5 + 0.5, 0.0, 1.0);
		vec3 sh_gold = mix(gold_low, mix(gold_mid, gold_hi, sh_bevel_slope), 0.85);
		sh_gold = mix(sh_gold, gold_hi, smoothstep(-0.014, -0.003, sh_d) * sh_bevel_slope * 0.55);

		// Shield enamel interior with golden royal cross & chevron
		vec3 enamel = mix(field_deep * 0.85, field_bright * 1.08, clamp(0.65 - q_sh.y * 2.1, 0.0, 1.0));
		float cross_v = 1.0 - smoothstep(0.007, 0.014, abs(q_sh.x));
		float cross_h = 1.0 - smoothstep(0.007, 0.014, abs(q_sh.y + 0.025));
		float cross_m = max(cross_v, cross_h);
		enamel = mix(enamel, mix(gold_mid, gold_hi, 0.45), cross_m * 0.65);

		vec3 sh_col = mix(sh_gold, enamel, sh_inner_mask);
		// Dark chiseled seam between shield gold rim and enamel
		float seam_ring = 1.0 - smoothstep(0.0, 0.007, abs(sh_d + 0.031));
		sh_col = mix(sh_col, dark_seam, seam_ring * 0.72);

		// Center 3D Faceted Rarity Gem inside octagonal gold bezel
		vec2 gp = q_sh + vec2(0.0, 0.025);
		float gem_oct = max(max(abs(gp.x), abs(gp.y)), (abs(gp.x) + abs(gp.y)) * 0.7071);
		float bezel_m = 1.0 - smoothstep(0.068, 0.075, gem_oct);
		if (bezel_m > 0.001) {
			vec3 bez_col = mix(gold_low, gold_hi, clamp((-gp.x - gp.y) * 9.0 + 0.5, 0.0, 1.0));
			sh_col = mix(sh_col, dark_seam, (1.0 - smoothstep(0.072, 0.080, gem_oct)) * 0.65);
			sh_col = mix(sh_col, bez_col, bezel_m);

			float gem_m = 1.0 - smoothstep(0.048, 0.054, gem_oct);
			vec3 r_base = rarity_color.rgb;
			vec3 g_tl = mix(r_base, vec3(1.0), 0.58);
			vec3 g_tr = mix(r_base, vec3(1.0), 0.24);
			vec3 g_bl = r_base * 0.88;
			vec3 g_br = r_base * 0.42;
			vec3 g_quad = (gp.y < 0.0)
				? ((gp.x < 0.0) ? g_tl : g_tr)
				: ((gp.x < 0.0) ? g_bl : g_br);
			// Flat bright table facet in gem center
			float table_m = 1.0 - smoothstep(0.020, 0.025, gem_oct);
			vec3 gem_col = mix(g_quad, mix(r_base, vec3(1.0), 0.36), table_m);
			float glint = 1.0 - smoothstep(0.0, 0.015, length(gp - vec2(-0.015, -0.015)));
			gem_col += vec3(1.0, 0.99, 0.94) * glint * 0.88;
			sh_col = mix(sh_col, gem_col, gem_m);
		}
		// Subtle rarity aura bloom over shield
		float gem_aura = exp(-length(gp) * 11.5);
		sh_col += rarity_color.rgb * gem_aura * (0.24 + 0.35 * apex_glow);

		field_col = mix(field_col, sh_col, sh_outer);
		// Outer shield dark outline
		float sh_stroke = 1.0 - smoothstep(0.0, 0.007, abs(sh_d));
		field_col = mix(field_col, dark_seam, sh_stroke * 0.78);
	}

	// Chamfered Outer Gold Bevel Rim
	float rim_w = 0.058;
	vec3 col = field_col;
	if (border_d < rim_w + 0.012) {
		float in_groove = 1.0 - smoothstep(0.0, 0.009, abs(border_d - rim_w));
		col = mix(col, dark_seam, in_groove * 0.85);
		float rim_mask = 1.0 - smoothstep(rim_w - 0.004, rim_w + 0.004, border_d);
		float rim_light = clamp((-p.x * 1.15 - (p.y / max(asp, 0.5)) * 1.35) * 0.55 + 0.55, 0.0, 1.0);
		vec3 rim_gold = mix(gold_low, mix(gold_mid, gold_hi, rim_light), 0.90);
		// Ridge highlight down the middle of the gold bevel
		float ridge = 1.0 - smoothstep(0.0, 0.016, abs(border_d - rim_w * 0.48));
		rim_gold = mix(rim_gold, gold_hi, ridge * (0.35 + 0.40 * rim_light));
		col = mix(col, rim_gold, rim_mask);
		// Crisp dark outer silhouette stroke
		float out_stroke = 1.0 - smoothstep(0.0, 0.009, border_d);
		col = mix(col, dark_seam, out_stroke * 0.65);
	}

	// 4 Forged Corner Rivets
	vec2 riv_pos = vec2(0.5 - 0.095, 0.5 * asp - 0.095);
	vec2 rp = abs(p) - riv_pos;
	float r_dist = length(rp);
	float riv_r = 0.023;
	if (r_dist < riv_r + 0.010) {
		float sock = 1.0 - smoothstep(riv_r, riv_r + 0.008, r_dist);
		col = mix(col, dark_seam, sock * 0.80);
		float head = 1.0 - smoothstep(riv_r - 0.005, riv_r, r_dist);
		vec2 rn = (rp / max(riv_r, 0.001));
		float r_lit = clamp(0.55 - rn.x * 0.45 - rn.y * 0.45, 0.0, 1.0);
		vec3 r_col = mix(gold_low, gold_hi, r_lit);
		r_col += vec3(0.95) * pow(max(0.0, 1.0 - length(rn + vec2(0.35, 0.35))), 3.0) * 0.65;
		col = mix(col, r_col, head);
	}

	// 3D Directional & Specular Lighting across rotating back face
	vec3 light_dir = normalize(vec3(-0.36, -0.44, -0.82));
	vec3 n_face = normalize(n_world);
	if (dot(n_face, view_dir) < 0.0) {
		n_face = -n_face;
	}
	float ndl = clamp(dot(n_face, -light_dir), 0.0, 1.0);
	vec3 half_v = normalize(-light_dir + view_dir);
	float spec = pow(max(dot(n_face, half_v), 0.0), 22.0);
	col *= (0.76 + 0.32 * ndl);
	col += mix(gold_hi, vec3(1.0), 0.35) * spec * 0.28;
	col += mix(rarity_color.rgb, vec3(1.0, 0.96, 0.82), 0.40) * apex_glow * 0.38;
	return clamp(col, vec3(0.0), vec3(1.0));
}

vec3 render_fallback_front(vec2 uv, float asp) {
	vec2 p = vec2(uv.x - 0.5, (uv.y - 0.5) * asp);
	vec2 half_ext = vec2(0.5, 0.5 * asp);
	float border_d = -sd_round_box(p, half_ext, 6.5 / max(rect_size.x, 48.0));
	vec3 bg = vec3(0.065, 0.052, 0.115);
	float halo = exp(-length(uv - vec2(0.5, 0.42)) * 5.2);
	vec3 col = bg + rarity_color.rgb * halo * 0.38;
	if (uv.y > 0.82) {
		col = vec3(0.055, 0.043, 0.088);
	}
	float rim = 1.0 - smoothstep(0.032, 0.042, border_d);
	col = mix(col, rarity_color.rgb, rim);
	return clamp(col, vec3(0.0), vec3(1.0));
}

void vertex() {
	vec2 center = rect_size * 0.5;
	v_quad_p = (UV - vec2(0.5)) * overscan;
	float lift_y = -sin(clamp(flip_progress, 0.0, 1.0) * PI) * lift_arc_px;
	VERTEX = center + (VERTEX - center) * overscan + vec2(0.0, lift_y);
}

void fragment() {
	float asp = max(rect_size.y, 1.0) / max(rect_size.x, 1.0);
	vec2 scr = vec2(v_quad_p.x, v_quad_p.y * asp);

	float cam_dist = 1.0 / max(perspective, 0.04);
	float thick = max(edge_thickness, 0.004);
	vec3 ro = vec3(0.0, 0.0, -cam_dist);
	vec3 rd = vec3(scr.x, scr.y, cam_dist);
	vec3 slab_center = vec3(0.0, 0.0, thick);

	float eff_dir = (abs(flip_dir) < 0.01) ? 1.0 : sign(flip_dir);
	float theta = flip_progress * PI * eff_dir;
	float phi = clamp(flip_axis, 0.0, 1.0) * (PI * 0.5);
	vec2 u2 = vec2(sin(phi), cos(phi));
	vec3 u3 = vec3(u2.x, u2.y, 0.0);
	float c_th = cos(theta);
	float s_th = sin(theta);

	vec3 c0 = apply_world_tilt(rot_axis_rodrigues(vec3(1.0, 0.0, 0.0), u3, c_th, s_th), tilt_x, tilt_y);
	vec3 c1 = apply_world_tilt(rot_axis_rodrigues(vec3(0.0, 1.0, 0.0), u3, c_th, s_th), tilt_x, tilt_y);
	vec3 c2 = apply_world_tilt(rot_axis_rodrigues(vec3(0.0, 0.0, 1.0), u3, c_th, s_th), tilt_x, tilt_y);

	vec3 rel_ro = ro - slab_center;
	vec3 ro_loc = vec3(dot(c0, rel_ro), dot(c1, rel_ro), dot(c2, rel_ro));
	vec3 rd_loc = vec3(dot(c0, rd), dot(c1, rd), dot(c2, rd));

	vec3 box_half = vec3(0.5, 0.5 * asp, thick);
	vec3 safe_rd = vec3(
		abs(rd_loc.x) < 1e-6 ? (rd_loc.x >= 0.0 ? 1e-6 : -1e-6) : rd_loc.x,
		abs(rd_loc.y) < 1e-6 ? (rd_loc.y >= 0.0 ? 1e-6 : -1e-6) : rd_loc.y,
		abs(rd_loc.z) < 1e-6 ? (rd_loc.z >= 0.0 ? 1e-6 : -1e-6) : rd_loc.z
	);
	vec3 inv_rd = 1.0 / safe_rd;
	vec3 t0 = (-box_half - ro_loc) * inv_rd;
	vec3 t1 = (box_half - ro_loc) * inv_rd;
	vec3 tmin3 = min(t0, t1);
	vec3 tmax3 = max(t0, t1);
	float t_near = max(max(tmin3.x, tmin3.y), tmin3.z);
	float t_far = min(min(tmax3.x, tmax3.y), tmax3.z);

	float airborne = sin(clamp(flip_progress, 0.0, 1.0) * PI);
	float tilt_mag = clamp(length(vec2(tilt_x, tilt_y)) * 2.8, 0.0, 1.0);
	float motion_amt = clamp(abs(sin(flip_progress * PI)) * 1.35 + tilt_mag, 0.0, 1.0);
	float apex_flash = exp(-pow((flip_progress - 0.5) / 0.115, 2.0));

	// Soft projected 3D Drop Shadow underneath foreshortened rotated slab
	vec2 sh_half = abs(c0.xy) * 0.5 + abs(c1.xy) * (0.5 * asp) + abs(c2.xy) * thick + vec2(0.010);
	vec2 sh_off = vec2(0.022 * airborne + tilt_y * 0.055, (3.0 / max(rect_size.x, 48.0)) + 0.052 * airborne + tilt_x * 0.055);
	float sh_blur = mix(0.018, 0.072, clamp(airborne + tilt_mag * 0.45, 0.0, 1.0));
	float sh_sdf = sd_round_box(scr - sh_off, sh_half, 0.045);
	float quad_margin = min(overscan * 0.5 - abs(v_quad_p.x), overscan * 0.5 - abs(v_quad_p.y));
	float quad_fade = smoothstep(0.0, 0.045, quad_margin);
	float sh_alpha = (1.0 - smoothstep(-sh_blur * 0.35, sh_blur, sh_sdf)) * mix(0.32, 0.48, airborne) * motion_amt * quad_fade;

	vec4 card_rgba = vec4(0.0);
	float r_corner = 6.0 / max(rect_size.x, 48.0);
	float aa_px = 1.35 / max(rect_size.x, 48.0);
	vec3 view_dir = normalize(-rd);

	if (t_far >= t_near && t_far > 0.0) {
		float t_hit = max(t_near, 0.0);
		vec3 p_loc = ro_loc + t_hit * rd_loc;
		vec3 n_loc = vec3(0.0, 0.0, -1.0);
		if (tmin3.z >= tmin3.x && tmin3.z >= tmin3.y) {
			n_loc = vec3(0.0, 0.0, -sign(safe_rd.z));
		} else if (tmin3.x >= tmin3.y) {
			n_loc = vec3(-sign(safe_rd.x), 0.0, 0.0);
		} else {
			n_loc = vec3(0.0, -sign(safe_rd.y), 0.0);
		}
		vec3 n_world = normalize(c0 * n_loc.x + c1 * n_loc.y + c2 * n_loc.z);

		if (abs(n_loc.z) <= 0.5) {
			// 90-degree 3-Band Forged Gold + Glowing Rarity Core Metallic Edge Rim
			float z_band = clamp(p_loc.z / thick, -1.0, 1.0);
			vec3 gold_hi = vec3(0.996, 0.949, 0.580);
			vec3 gold_mid = vec3(0.875, 0.610, 0.090);
			vec3 gold_dark = vec3(0.420, 0.205, 0.042);

			float grain = 0.5 + 0.5 * sin((p_loc.y * 95.0 + p_loc.x * 75.0));
			vec3 outer_metal = mix(gold_dark, mix(gold_mid, gold_hi, 0.55 + 0.35 * grain), 0.85);
			float core_mask = 1.0 - smoothstep(0.28, 0.40, abs(z_band));
			vec3 core_glow = mix(rarity_color.rgb, vec3(1.0, 0.98, 0.88), 0.36 + 0.34 * apex_flash);
			vec3 edge_col = mix(outer_metal, core_glow * (1.12 + 0.55 * apex_flash), core_mask);

			vec3 l_dir = normalize(vec3(-0.35, -0.40, -0.85));
			vec3 h_vec = normalize(-l_dir + view_dir);
			vec3 n_lit = (dot(n_world, view_dir) < 0.0) ? -n_world : n_world;
			float ndl_e = clamp(dot(n_lit, -l_dir), 0.0, 1.0);
			float spec_e = pow(max(dot(n_lit, h_vec), 0.0), 26.0);
			edge_col *= (0.72 + 0.42 * ndl_e);
			edge_col += mix(gold_hi, vec3(1.0), 0.45) * spec_e * (0.65 + 0.45 * apex_flash);
			edge_col += mix(rarity_color.rgb, vec3(1.0, 0.96, 0.82), 0.5) * apex_flash * 0.42;

			float end_trim_y = 1.0 - smoothstep(0.5 * asp - r_corner * 0.35, 0.5 * asp + aa_px, abs(p_loc.y));
			float end_trim_x = 1.0 - smoothstep(0.5 - r_corner * 0.35, 0.5 + aa_px, abs(p_loc.x));
			float end_trim = (abs(n_loc.x) > 0.5) ? end_trim_y : end_trim_x;
			float graze_aa = smoothstep(0.0, aa_px * 1.4, (t_far - t_near) * cam_dist);
			float edge_a = clamp(end_trim * graze_aa, 0.0, 1.0);
			card_rgba = vec4(clamp(edge_col, vec3(0.0), vec3(1.0)), edge_a);
		} else if (n_loc.z < -0.5) {
			// Back Face: Procedural Castle Crush Royal Shield Card Back
			float d_rr = sd_round_box(p_loc.xy, vec2(0.5, 0.5 * asp), r_corner);
			float face_a = 1.0 - smoothstep(-aa_px, aa_px * 0.65, d_rr);
			vec2 back_uv = clamp(vec2(p_loc.x + 0.5, p_loc.y / asp + 0.5), vec2(0.0), vec2(1.0));
			vec3 back_col = render_royal_card_back(back_uv, asp, n_world, view_dir, apex_flash);
			card_rgba = vec4(back_col, face_a);
		} else {
			// Front Face: Live SubViewport Texture + Holographic Foil Sweep + 90-deg Apex Flash
			vec2 f_xy = 2.0 * dot(p_loc.xy, u2) * u2 - p_loc.xy;
			vec2 front_uv = vec2(f_xy.x + 0.5, f_xy.y / asp + 0.5);
			float d_rr = sd_round_box(p_loc.xy, vec2(0.5, 0.5 * asp), r_corner);
			float face_a = 1.0 - smoothstep(-aa_px, aa_px * 0.65, d_rr);

			vec4 f_sample = vec4(0.0);
			if (has_front_tex >= 0.5) {
				vec2 tex_uv = (front_uv + front_pad_uv) / (vec2(1.0) + 2.0 * front_pad_uv);
				f_sample = texture(front_tex, clamp(tex_uv, vec2(0.0), vec2(1.0)));
				face_a = max(face_a, f_sample.a);
				f_sample.rgb = (f_sample.a > 0.001) ? f_sample.rgb : render_fallback_front(clamp(front_uv, vec2(0.0), vec2(1.0)), asp);
			} else {
				f_sample = vec4(render_fallback_front(clamp(front_uv, vec2(0.0), vec2(1.0)), asp), 1.0);
			}

			// Diagonal Prismatic Holographic Foil Sweep driven by 3D orientation
			float tilt_sweep = dot(n_world.xy, vec2(0.80, 0.60)) * 1.15 + (flip_progress - 1.0) * 1.65;
			float diag = front_uv.x * 0.76 + front_uv.y * 0.58;
			float band_pos = 0.52 + tilt_sweep;
			float foil_band = 1.0 - smoothstep(0.0, 0.24, abs(diag - band_pos));
			float foil_core = 1.0 - smoothstep(0.0, 0.085, abs(diag - band_pos));
			float hue = (diag - band_pos) * 7.5 + tilt_sweep * 4.2;
			vec3 prism = 0.56 + 0.44 * cos(hue + vec3(0.0, 2.094395, 4.188790));
			vec3 foil_col = mix(prism, vec3(1.0, 0.96, 0.80), 0.38) * (foil_band * 0.34 + foil_core * 0.32);

			// Subtle 3D directional shading that settles to exact 1.0 at rest (motion_amt == 0)
			vec3 l_dir_f = normalize(vec3(-0.34, -0.42, -0.84));
			vec3 n_front = (dot(n_world, view_dir) < 0.0) ? -n_world : n_world;
			float ndl_f = clamp(dot(n_front, -l_dir_f), 0.0, 1.0);
			float shade_f = mix(1.0, 0.84 + 0.24 * ndl_f, motion_amt * 0.65);

			vec3 f_col = f_sample.rgb * shade_f;
			f_col += foil_col * foil_intensity * motion_amt;
			f_col += mix(rarity_color.rgb, vec3(1.0, 0.97, 0.85), 0.45) * apex_flash * 0.62;
			card_rgba = vec4(clamp(f_col, vec3(0.0), vec3(1.0)), face_a);
		}
	}

	// Sample protruding top-left Mana Crystal overhang on the Front Face plane outside the slab box
	if (has_front_tex >= 0.5 && rd_loc.z < -1e-4 && card_rgba.a < 0.999 && (front_pad_uv.x > 0.001 || front_pad_uv.y > 0.001)) {
		float t_plane = (box_half.z - ro_loc.z) / rd_loc.z;
		if (t_plane > 0.0) {
			vec3 p_over = ro_loc + t_plane * rd_loc;
			vec2 f_xy_o = 2.0 * dot(p_over.xy, u2) * u2 - p_over.xy;
			vec2 uv_o = vec2(f_xy_o.x + 0.5, f_xy_o.y / asp + 0.5);
			if (
				uv_o.x >= -front_pad_uv.x && uv_o.x <= 1.0 + front_pad_uv.x &&
				uv_o.y >= -front_pad_uv.y && uv_o.y <= 1.0 + front_pad_uv.y
			) {
				vec2 tex_uv_o = (uv_o + front_pad_uv) / (vec2(1.0) + 2.0 * front_pad_uv);
				vec4 over_s = texture(front_tex, tex_uv_o);
				if (over_s.a > card_rgba.a) {
					vec3 over_col = over_s.rgb + mix(rarity_color.rgb, vec3(1.0, 0.97, 0.85), 0.45) * apex_flash * 0.50;
					card_rgba = mix(over_s, vec4(clamp(over_col, vec3(0.0), vec3(1.0)), over_s.a), 1.0 - card_rgba.a);
				}
			}
		}
	}

	// Composite card slab over soft projected 3D drop shadow using straight-alpha Porter-Duff over
	float out_a = card_rgba.a + sh_alpha * (1.0 - card_rgba.a);
	vec3 shadow_rgb = vec3(0.02, 0.015, 0.05);
	vec3 out_rgb = (out_a > 1e-5)
		? ((card_rgba.rgb * card_rgba.a + shadow_rgb * sh_alpha * (1.0 - card_rgba.a)) / out_a)
		: vec3(0.0);
	COLOR = vec4(out_rgb, out_a);
}
