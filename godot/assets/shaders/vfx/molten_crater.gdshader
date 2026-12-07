shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 crust_color : source_color = vec4(0.086, 0.039, 0.031, 0.95);
uniform vec4 lava_color : source_color = vec4(0.976, 0.451, 0.086, 1.0);
uniform vec4 core_color : source_color = vec4(0.996, 0.941, 0.541, 1.0);
uniform float crack_scale : hint_range(2.0, 12.0) = 5.4;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float intensity : hint_range(0.4, 3.5) = 1.55;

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
			vec2 r = g + (0.15 + 0.70 * o) - f;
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
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);

	// Feathered ash outer edge within unit disc
	float disc_mask = 1.0 - smoothstep(0.84, 1.0, r);
	float fbm = noise2d(p * 3.8 + vec2(1.7, -2.3)) * 0.65 + noise2d(p * 7.6 - TIME * 0.35) * 0.35;

	vec2 warped = p * crack_scale + vec2(fbm - 0.5) * 0.62;
	float edge = voronoi_fissure(warped);

	float pulse = 0.76 + 0.24 * sin(TIME * 4.4 - r * 5.2 + fbm * 3.4);
	float crack_w = mix(0.16, 0.075, clamp(r, 0.0, 1.0)) * (0.85 + 0.30 * pulse);
	float fissure = 1.0 - smoothstep(0.0, crack_w, edge);
	float hot_core = 1.0 - smoothstep(0.0, crack_w * 0.38, edge);

	// Molten central heart + heated caldera outer rim
	float center_pool = (1.0 - smoothstep(0.04, 0.34, r)) * 0.72;
	float caldera_rim = (1.0 - smoothstep(0.0, 0.085, abs(r - 0.76))) * (0.52 + 0.48 * fbm);
	float ash_ring = smoothstep(0.76, 0.94, r);

	float heat = clamp((max(fissure, center_pool) + caldera_rim * 0.82) * pulse * (1.0 - ash_ring * 0.75), 0.0, 1.0);
	vec3 molten = mix(lava_color.rgb, core_color.rgb, clamp(hot_core * 0.85 + center_pool * 0.55, 0.0, 1.0)) * intensity;
	vec3 ash_crust = mix(crust_color.rgb, crust_color.rgb * 0.55, ash_ring);

	ALBEDO = mix(ash_crust, molten, heat);
	ALPHA = clamp(disc_mask * crust_color.a * fade, 0.0, 0.96);
}
