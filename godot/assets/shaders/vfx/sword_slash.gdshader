shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 slash_color : source_color = vec4(1.0, 0.78, 0.18, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.95, 0.68, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.35;
uniform float intensity : hint_range(0.2, 5.0) = 1.42;
uniform int weapon_style = 0; // 0 = wide royal sword crescent, 1 = razor dagger fang, 2 = 7-tooth tectonic hammer shock-cleave

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x); // -PI..PI, 0 points +X

	float ring_mask = 0.0;
	float trail = 0.0;
	float hot_edge = 0.0;

	if (weapon_style == 1) {
		// Razor Dagger Fang: ultra-sharp needle-tapered assassin arc + secondary blood-groove streak
		float head_ang = mix(-1.35, 1.48, progress);
		float delta = head_ang - ang;
		trail = smoothstep(-0.02, 0.07, delta) * (1.0 - smoothstep(0.26, 1.52, delta));
		float fang_taper = smoothstep(0.0, 0.16, delta) * (1.0 - smoothstep(0.30, 1.48, delta));
		float center_r = 0.81;
		float half_w = mix(0.016, 0.135, fang_taper);
		float main_fang = 1.0 - smoothstep(half_w * 0.52, half_w, abs(r - center_r));
		float inner_streak = (1.0 - smoothstep(0.0, 0.020, abs(r - 0.64)))
			* smoothstep(0.05, 0.22, delta) * (1.0 - smoothstep(0.32, 1.15, delta)) * 0.72;
		ring_mask = clamp(main_fang + inner_streak, 0.0, 1.0);
		hot_edge = (1.0 - smoothstep(0.0, max(0.012, half_w * 0.45), abs(r - (center_r + 0.02))))
			+ (1.0 - smoothstep(0.0, 0.16, abs(delta - 0.05))) * 0.65;
	} else if (weapon_style == 2) {
		// 7-Tooth Tectonic Hammer Shock-Cleave: jagged radial rock-tooth shockwave fan
		float fan_arc = 1.0 - smoothstep(1.06, 1.36, abs(ang));
		float wave_r = mix(0.30, 0.85, clamp(progress * 1.18, 0.0, 1.0));
		float teeth = pow(clamp(0.5 + 0.5 * cos(ang * 7.0), 0.0, 1.0), 1.45);
		float outer_tooth_r = min(0.985, wave_r + teeth * 0.145);
		float inner_shock_r = max(0.18, wave_r - 0.35);

		float shock_body = (1.0 - smoothstep(outer_tooth_r - 0.065, outer_tooth_r, r))
			* smoothstep(inner_shock_r, inner_shock_r + 0.14, r);
		float radial_ribs = smoothstep(0.74, 0.97, cos(ang * 7.0))
			* smoothstep(0.22, wave_r, r) * (1.0 - smoothstep(outer_tooth_r - 0.02, outer_tooth_r + 0.01, r));

		ring_mask = clamp(shock_body * 0.92 + radial_ribs * 0.68, 0.0, 1.0);
		trail = fan_arc;
		hot_edge = (1.0 - smoothstep(0.0, 0.075, abs(r - (outer_tooth_r - 0.045)))) * fan_arc + radial_ribs * 0.48;
	} else {
		// Wide Royal Sword Crescent: sweeping tapered blade ribbon + inner wind-shear edge
		float head_ang = mix(-1.50, 1.50, progress);
		float delta = head_ang - ang;
		trail = smoothstep(-0.02, 0.11, delta) * (1.0 - smoothstep(0.42, 2.02, delta));
		float tail_u = clamp(delta / 2.0, 0.0, 1.0);
		float inner_r = mix(0.35, 0.65, tail_u);
		float outer_cut = 1.0 - smoothstep(0.87, 0.985, r);
		float inner_cut = smoothstep(inner_r, inner_r + 0.18, r);
		float wind_rib = (1.0 - smoothstep(0.0, 0.024, abs(r - 0.79))) * 0.45;
		ring_mask = clamp(outer_cut * inner_cut + wind_rib * outer_cut * inner_cut, 0.0, 1.0);
		float blade_tip = smoothstep(0.72, 0.94, r);
		hot_edge = (1.0 - smoothstep(0.0, 0.24, abs(delta - 0.07))) * 0.78 + blade_tip * 0.46;
	}

	float disc_clip = 1.0 - smoothstep(0.97, 1.0, r);
	float fade = 1.0 - smoothstep(0.66, 1.0, progress);
	float raw_mask = clamp(ring_mask * trail, 0.0, 1.0) * disc_clip;

	// AGX-safe dark-shadow -> vivid-mid -> controlled-core chroma ramp
	vec3 shadow_col = slash_color.rgb * 0.24;
	vec3 mid_col = slash_color.rgb;
	vec3 core_tone = mix(slash_color.rgb * 1.15, core_color.rgb, 0.64);
	vec3 col = mix(shadow_col, mid_col, smoothstep(0.05, 0.46, raw_mask));
	col = mix(col, core_tone, clamp(hot_edge * 0.80, 0.0, 1.0));

	float eff_int = clamp(intensity, 0.35, 1.46);
	ALBEDO = col * eff_int;
	ALPHA = clamp(raw_mask * fade * slash_color.a * 1.08, 0.0, 0.94);
}
