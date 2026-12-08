shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 portal_primary : source_color = vec4(0.008, 0.518, 0.780, 1.0);
uniform vec4 portal_accent : source_color = vec4(0.490, 0.827, 0.988, 1.0);
uniform vec4 void_color : source_color = vec4(0.03, 0.02, 0.07, 0.96);
uniform float swirl_speed : hint_range(0.2, 4.0) = 1.35;
uniform float glow_intensity : hint_range(0.0, 3.5) = 1.45;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm3(vec2 p) {
	float v = 0.0;
	float amp = 0.54;
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int i = 0; i < 3; i++) {
		v += amp * noise2d(p);
		p = rot * p * 2.06 + vec2(1.7, -2.3);
		amp *= 0.5;
	}
	return v;
}

void fragment() {
	// QuadMesh UV: x in [0..1] left->right, y in [0..1] top->bottom.
	float x = (UV.x - 0.5) * 2.0;
	float y_up = 1.0 - UV.y;
	float ax = abs(x);

	// 1. Procedural two-centered Gothic pointed-arch SDF frame mask
	float half_w = 0.93;
	float spring_y = 0.50;
	float c_off = 0.45;
	float r_arc = half_w + c_off; // 1.38
	float arch_inward = half_w - ax;
	if (y_up > spring_y) {
		float dy = (y_up - spring_y) * 2.8056;
		arch_inward = r_arc - length(vec2(ax + c_off, dy));
	}
	arch_inward = min(arch_inward, (y_up - 0.008) * 3.4);
	float arch_mask = smoothstep(0.0, 0.052, arch_inward);

	// 2. Dark abyssal outer moat framing the dimensional sanctum inside the stone arch
	float moat_band = smoothstep(0.035, 0.21, arch_inward);
	float arch_rim_line = (1.0 - smoothstep(0.0, 0.026, abs(arch_inward - 0.082))) * 0.68;

	// 3. Logarithmic polar spiral FBM dimensional vortex centered in the sanctum opening
	vec2 vp = vec2(x * 1.06, (y_up - 0.46) * 1.24);
	float r = length(vp);
	float ang = atan(vp.y, vp.x);
	float t = TIME * swirl_speed;

	float log_r = log(max(r, 0.028));
	vec2 spiral_uv1 = vec2(log_r * 2.45 - t * 0.62, ang * 1.5 - log_r * 1.85);
	vec2 spiral_uv2 = vec2(log_r * 3.80 - t * 0.95, -ang * 2.0 + log_r * 2.40);
	float neb_a = fbm3(spiral_uv1);
	float neb_b = fbm3(spiral_uv2 + vec2(neb_a * 0.85, -t * 0.24));

	float arm_wave = 0.5 + 0.5 * sin(ang * 3.0 - log_r * 4.35 - t * 1.55 + neb_a * 3.1);
	float sub_wave = 0.5 + 0.5 * sin(ang * 5.0 - log_r * 6.10 - t * 2.10 - neb_b * 2.4);
	float radial_env = smoothstep(0.05, 0.24, r) * (1.0 - smoothstep(0.68, 1.04, r));
	float vortex_arms = pow(clamp(arm_wave * 0.68 + sub_wave * 0.32, 0.0, 1.0), 1.45) * radial_env;
	float vortex_fbm = clamp((neb_a * 0.56 + neb_b * 0.44) * 1.28 - 0.16, 0.0, 1.0) * radial_env;

	// Abyssal eye at the vortex singularity with pulsing sanctum horizon ring
	float eye_singularity = 1.0 - smoothstep(0.03, 0.14, r);
	float horizon_pulse = 0.86 + 0.14 * sin(t * 2.6);
	float event_horizon = (1.0 - smoothstep(0.0, 0.034, abs(r - 0.145 * horizon_pulse))) * 0.92;

	// 4. Concentric counter-rotating runic ring harmonics
	float ring1_ang = ang + t * 0.48;
	float ring1_band = 1.0 - smoothstep(0.0, 0.017, abs(r - 0.36));
	float ring1_glyph = smoothstep(0.18, 0.68, cos(ring1_ang * 12.0));
	float ring1_hair = (1.0 - smoothstep(0.0, 0.007, abs(r - 0.332))) * 0.48;

	float ring2_ang = ang - t * 0.66;
	float ring2_band = 1.0 - smoothstep(0.0, 0.019, abs(r - 0.59));
	float ring2_glyph = smoothstep(0.24, 0.76, cos(ring2_ang * 16.0));
	float ring2_pips = smoothstep(0.955, 0.996, cos(ring2_ang * 4.0)) * (1.0 - smoothstep(0.0, 0.042, abs(r - 0.59)));

	float rune_harmonics = clamp(
		(ring1_band * ring1_glyph * 0.86 + ring1_hair + ring2_band * ring2_glyph * 0.82 + ring2_pips) * moat_band,
		0.0,
		1.0
	);

	// 5. Jewel-saturated color composition safe under Forward Mobile + TONE_MAPPER_AGX
	float eff_glow = clamp(glow_intensity, 0.0, 2.4);
	vec3 abyss_col = void_color.rgb * 0.82;
	vec3 pri_jewel = portal_primary.rgb * (0.78 + 0.46 * eff_glow);
	vec3 acc_jewel = mix(portal_primary.rgb, portal_accent.rgb, 0.78) * (0.88 + 0.52 * eff_glow);

	vec3 col = abyss_col;
	float body_mix = clamp((vortex_fbm * 0.72 + vortex_arms * 0.58) * moat_band, 0.0, 1.0);
	col = mix(col, pri_jewel, body_mix);

	float filament_mix = clamp((vortex_arms * vortex_fbm * 1.15 + event_horizon * 0.78) * moat_band, 0.0, 1.0);
	col = mix(col, acc_jewel, filament_mix * 0.82);

	col = mix(col, acc_jewel * 1.06, rune_harmonics * 0.88);
	col = mix(col, pri_jewel * 0.86, arch_rim_line);
	col = mix(col, abyss_col * 0.65, eye_singularity * 0.88);

	ALBEDO = col;
	ALPHA = clamp(arch_mask * 0.94, 0.0, 0.95);
}
