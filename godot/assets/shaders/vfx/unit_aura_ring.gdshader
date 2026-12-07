shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 team_color : source_color = vec4(0.220, 0.741, 0.973, 1.0);
uniform vec4 accent_color : source_color = vec4(0.980, 0.800, 0.082, 1.0);
uniform int star_tier = 1;
uniform int is_guardian = 0;
uniform float phase_sec = 0.0;
uniform float intensity : hint_range(0.2, 3.5) = 1.28;

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	float r = length(p);
	float ang = atan(p.y, p.x);
	float disc_clip = 1.0 - smoothstep(0.96, 1.0, r);

	// 1. Dark obsidian annular contrast backing (~0.34 alpha) so tactical rings pop on sunlit stone
	float back_outer = (star_tier >= 3) ? 0.95 : ((star_tier == 2 || is_guardian == 1) ? 0.90 : 0.74);
	float backing = smoothstep(0.28, 0.40, r) * (1.0 - smoothstep(back_outer - 0.07, back_outer, r));
	vec3 col = vec3(0.032, 0.025, 0.058);
	float alpha = backing * 0.34;

	float eff_int = clamp(intensity, 0.35, 1.48);

	// 2. /admin accent_color inner radial glow & 12-tick etched glyph track
	float inner_glow = smoothstep(0.22, 0.45, r) * (1.0 - smoothstep(0.45, 0.60, r));
	float glyph_ang = ang - phase_sec * 0.55;
	float tick_band = 1.0 - smoothstep(0.0, 0.021, abs(r - 0.485));
	float tick_seg = smoothstep(0.25, 0.62, cos(glyph_ang * 12.0));
	float guide_hair = (1.0 - smoothstep(0.0, 0.008, abs(r - 0.452))) * 0.46;
	float glyph_mask = clamp(tick_band * tick_seg * 0.88 + guide_hair, 0.0, 1.0);

	vec3 acc_mid = accent_color.rgb * eff_int;
	vec3 acc_hi = mix(accent_color.rgb, vec3(1.0, 0.97, 0.86), 0.32) * eff_int;
	float glow_w = inner_glow * 0.28;
	col = mix(col, acc_mid * 0.88, glow_w);
	alpha = max(alpha, glow_w * 0.86);

	col = mix(col, mix(acc_mid * 0.72, acc_hi, tick_seg), glyph_mask * 0.90);
	alpha = max(alpha, glyph_mask * 0.78);

	// 3. Crisp dual-bevel team_color rim with 4 compass notches
	float card_cos = abs(cos(ang * 2.0));
	float notch_gap = smoothstep(0.966, 0.994, card_cos);
	float compass_pip = smoothstep(0.982, 0.9985, card_cos) * (1.0 - smoothstep(0.0, 0.052, abs(r - 0.605)));

	float rim_dist = r - 0.605;
	float rim_body = (1.0 - smoothstep(0.024, 0.042, abs(rim_dist))) * (1.0 - notch_gap * 0.78);
	float rim_inner_ridge = 1.0 - smoothstep(0.0, 0.013, abs(rim_dist + 0.011));
	float rim_outer_shadow = smoothstep(0.010, 0.032, rim_dist);
	float inner_lip = (1.0 - smoothstep(0.0, 0.009, abs(r - 0.544))) * 0.58;

	vec3 team_shadow = team_color.rgb * 0.34;
	vec3 team_mid = team_color.rgb * eff_int;
	vec3 team_spec = mix(team_color.rgb * 1.16, vec3(1.0, 0.98, 0.94), 0.28) * eff_int;
	vec3 rim_shaded = mix(team_mid, team_shadow, rim_outer_shadow * 0.65);
	rim_shaded = mix(rim_shaded, team_spec, rim_inner_ridge * 0.72);

	float rim_total = clamp(rim_body + inner_lip * 0.75, 0.0, 1.0);
	col = mix(col, rim_shaded, rim_total);
	alpha = max(alpha, rim_total * 0.90);

	// Cardinal compass diamond pips inside the 4 notches
	vec3 pip_col = mix(team_spec, acc_hi, 0.55);
	col = mix(col, pip_col, compass_pip);
	alpha = max(alpha, compass_pip * 0.92);

	// 4. Guardian 8-segment Bastion Aegis crenellations (is_guardian == 1)
	if (is_guardian == 1) {
		float bast_ang = ang + phase_sec * 0.32;
		float bast_seg = smoothstep(-0.06, 0.24, cos(bast_ang * 8.0));
		float bast_band = 1.0 - smoothstep(0.022, 0.039, abs(r - 0.722));
		float bast_ridge = 1.0 - smoothstep(0.0, 0.012, abs(r - 0.712));
		float bast_tie = (1.0 - smoothstep(0.0, 0.009, abs(r - 0.676))) * 0.52;
		float guard_mask = clamp(bast_band * bast_seg * 0.94 + bast_tie, 0.0, 1.0);

		vec3 aegis_base = mix(team_color.rgb, vec3(0.74, 0.88, 1.0), 0.25) * eff_int;
		vec3 aegis_hi = mix(aegis_base, acc_hi, 0.35) * 1.08;
		vec3 aegis_col = mix(aegis_base * 0.68, aegis_hi, clamp(bast_ridge * 0.80 + bast_seg * 0.25, 0.0, 1.0));
		col = mix(col, aegis_col, guard_mask);
		alpha = max(alpha, guard_mask * 0.88);
	}

	// 5. Counter-rotating 2-star silver-cyan / 3-star royal gold astrolabe constellation filigree
	if (star_tier >= 2) {
		float astro_r = (is_guardian == 1) ? 0.835 : 0.775;
		float rot_cw = ang - phase_sec * 1.15;
		float rot_ccw = ang + phase_sec * 0.85;

		bool is_star3 = (star_tier >= 3);
		vec3 fil_base = is_star3 ? vec3(0.96, 0.75, 0.08) : vec3(0.48, 0.84, 0.98);
		vec3 fil_hi = is_star3 ? vec3(1.0, 0.94, 0.56) : vec3(0.88, 0.96, 1.0);

		float arc_track = (1.0 - smoothstep(0.0, 0.016, abs(r - astro_r)))
			* smoothstep(-0.14, 0.32, cos(rot_cw * (is_star3 ? 8.0 : 6.0)));
		float fine_ticks = (1.0 - smoothstep(0.0, 0.018, abs(r - (astro_r - 0.038))))
			* smoothstep(0.42, 0.82, cos(rot_ccw * 16.0)) * 0.72;
		float star_nodes = smoothstep(0.955, 0.996, cos(rot_cw * (is_star3 ? 4.0 : 6.0)))
			* (1.0 - smoothstep(0.0, 0.044, abs(r - astro_r)));

		float crown_outer = 0.0;
		if (is_star3) {
			float outer_r = min(0.918, astro_r + 0.068);
			float outer_fil = (1.0 - smoothstep(0.0, 0.013, abs(r - outer_r)))
				* smoothstep(-0.10, 0.36, cos(rot_ccw * 8.0));
			float star_spikes = smoothstep(0.92, 0.994, cos(rot_ccw * 8.0))
				* smoothstep(astro_r - 0.01, outer_r, r) * (1.0 - smoothstep(outer_r, outer_r + 0.042, r));
			crown_outer = clamp(outer_fil * 0.86 + star_spikes * 0.92, 0.0, 1.0);
		}

		float astro_mask = clamp(arc_track * 0.90 + fine_ticks + star_nodes + crown_outer, 0.0, 1.0);
		vec3 astro_col = mix(fil_base, fil_hi, clamp(star_nodes + crown_outer * 0.55, 0.0, 1.0)) * eff_int;
		col = mix(col, astro_col, astro_mask);
		alpha = max(alpha, astro_mask * (is_star3 ? 0.92 : 0.86));
	}

	ALBEDO = col;
	ALPHA = clamp(alpha * disc_clip * team_color.a, 0.0, 0.92);
}
