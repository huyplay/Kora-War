shader_type spatial;
render_mode cull_back;

uniform vec4 basalt_color : source_color = vec4(0.11, 0.09, 0.13, 1.0);
uniform vec4 magma_color : source_color = vec4(0.92, 0.35, 0.05, 1.0);
uniform float ember_glow : hint_range(0.0, 4.0) = 1.15;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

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
	float v = 0.0;
	v += 0.62 * noise2d(p);
	p = p * 2.09 + vec2(5.1, 9.7);
	v += 0.38 * noise2d(p);
	return v;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 w = abs(v_world_normal);
	w = w / max(w.x + w.y + w.z, 0.001);

	float g_xz = fbm2(v_world_pos.xz * 1.15);
	float g_xy = fbm2(v_world_pos.xy * 1.35);
	float g_zy = fbm2(v_world_pos.zy * 1.35);
	float grain = g_xz * w.y + g_xy * w.z + g_zy * w.x;

	float top_facet = clamp(v_world_normal.y, 0.0, 1.0);
	float edge_rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	float low_glow = smoothstep(0.6, -1.4, v_world_pos.y) * smoothstep(0.32, 0.78, grain);

	vec3 base_col = basalt_color.rgb * mix(0.72, 1.24, grain);
	vec3 ridge_col = basalt_color.rgb * 1.65 + vec3(0.07, 0.06, 0.10);
	ALBEDO = mix(base_col, ridge_col, clamp(edge_rim * 0.42 + top_facet * 0.22, 0.0, 1.0));
	ROUGHNESS = mix(0.88, 0.72, top_facet * grain);
	METALLIC = 0.08;
	EMISSION = magma_color.rgb * low_glow * ember_glow;
}
