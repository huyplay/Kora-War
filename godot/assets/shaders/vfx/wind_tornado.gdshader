shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 wind_color : source_color = vec4(0.063, 0.725, 0.506, 0.54);
uniform vec4 core_color : source_color = vec4(0.012, 0.133, 0.102, 1.0);
uniform vec4 rim_color : source_color = vec4(0.204, 0.827, 0.600, 1.0);
uniform float twist : hint_range(2.0, 24.0) = 11.5;
uniform float speed : hint_range(1.0, 25.0) = 12.5;
uniform float rim_power : hint_range(0.8, 6.0) = 2.35;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float intensity : hint_range(0.2, 3.0) = 0.95;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm2(vec2 p) {
	return noise2d(p) * 0.64 + noise2d(p * 2.13 + vec2(3.7, 1.9)) * 0.36;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float fresnel = pow(1.0 - clamp(abs(dot(n, v)), 0.0, 1.0), rim_power);

	// Seamless cylindrical FBM + helical scrolling wind bands
	float theta = UV.x * TAU;
	float helix = theta + UV.y * twist - TIME * speed;
	vec2 cyl_p = vec2(cos(theta) * 1.8 + sin(theta) * 1.2, UV.y * 5.5 - TIME * speed * 0.26);
	float turb = fbm2(cyl_p);

	float band1 = 0.5 + 0.5 * sin(helix * 2.0 + turb * 2.8);
	float band2 = 0.5 + 0.5 * sin(helix * 3.0 - UV.y * 5.0 + turb * 2.1);
	float wind_ribbons = smoothstep(0.34, 0.88, band1 * 0.62 + band2 * 0.48);

	// Top and bottom smooth UV fade: smoothstep(0.0, 0.14, UV.y) * smoothstep(1.0, 0.82, UV.y)
	float v_fade = smoothstep(0.0, 0.14, UV.y) * (1.0 - smoothstep(0.82, 1.0, UV.y));

	// Deep #03221A jade inner core + vivid #34D399 emerald helical bands (no pastel whiteout under AGX)
	vec3 body_col = mix(core_color.rgb, wind_color.rgb, clamp(wind_ribbons * 0.88 + turb * 0.16, 0.0, 1.0));
	vec3 final_col = mix(body_col, rim_color.rgb, clamp(fresnel * 0.68 + wind_ribbons * 0.28, 0.0, 1.0));

	ALBEDO = final_col * intensity;
	float alpha = (0.18 + wind_ribbons * 0.56 + fresnel * 0.34) * v_fade * fade * wind_color.a;
	ALPHA = clamp(alpha, 0.0, 0.66);
}
