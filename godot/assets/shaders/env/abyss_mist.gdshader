shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 mist_color : source_color = vec4(0.16, 0.08, 0.14, 0.42);
uniform vec4 glow_color : source_color = vec4(0.95, 0.38, 0.10, 1.0);
uniform float mist_intensity : hint_range(0.0, 2.5) = 1.0;
uniform float drift_speed : hint_range(0.0, 3.0) = 0.5;
uniform float phase_sec = 0.0;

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
	v += 0.54 * noise2d(p);
	p = p * 2.03 + vec2(11.7, 5.3);
	v += 0.30 * noise2d(p);
	p = p * 2.07 + vec2(-6.1, 14.9);
	v += 0.16 * noise2d(p);
	return v;
}

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);

	// Smooth elliptical UV edge fade so chasm mist planes have zero hard edges
	float ellip = length(vec2(p.x * 0.96, p.y * 1.06));
	float ellip_fade = 1.0 - smoothstep(0.38, 0.98, ellip);
	float rect_soft = smoothstep(0.0, 0.16, UV.x) * (1.0 - smoothstep(0.84, 1.0, UV.x))
		* smoothstep(0.0, 0.22, UV.y) * (1.0 - smoothstep(0.78, 1.0, UV.y));
	float edge_fade = ellip_fade * mix(0.65, 1.0, rect_soft);

	float t = phase_sec * drift_speed;
	vec2 uv_a = UV * vec2(4.4, 1.9) + vec2(t * 0.32, -t * 0.14);
	float n1 = fbm3(uv_a);
	vec2 warp = vec2(n1 - 0.5, 0.5 - n1) * 0.72;
	vec2 uv_b = UV * vec2(6.6, 2.8) + vec2(-t * 0.24, t * 0.19) + warp;
	float n2 = fbm3(uv_b);

	float plume = clamp(n1 * 0.56 + n2 * 0.44, 0.0, 1.0);
	float veil = smoothstep(0.22, 0.84, plume);

	// Volcanic underglow / heat-haze concentrated along chasm core billows
	float heat_band = smoothstep(0.46, 0.88, n2) * (1.0 - smoothstep(0.05, 0.88, abs(p.y)));
	float eff_int = clamp(mist_intensity, 0.0, 2.5);

	vec3 base_mist = mist_color.rgb * mix(0.76, 1.18, n1);
	vec3 warm_haze = glow_color.rgb * mix(0.88, 1.32, heat_band);
	vec3 col = mix(base_mist, warm_haze, clamp(heat_band * 0.64, 0.0, 0.82));

	ALBEDO = col * mix(0.82, 1.32, clamp(eff_int * 0.55, 0.0, 1.0));
	ALPHA = clamp(veil * edge_fade * mist_color.a * eff_int, 0.0, 0.58);
}
