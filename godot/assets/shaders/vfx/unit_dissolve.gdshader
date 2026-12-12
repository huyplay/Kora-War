shader_type spatial;
render_mode cull_disabled;

uniform sampler2D albedo_tex : source_color, hint_default_white;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec3 edge_color : source_color = vec3(1.0, 0.75, 0.25);
uniform float edge_width : hint_range(0.01, 0.25) = 0.08;
uniform float edge_emission : hint_range(0.0, 6.0) = 2.2;

varying vec3 world_rel_pos;

float hash31(vec3 p) {
	p = fract(p * vec3(443.8975, 397.2973, 491.1871));
	p += dot(p, p.yxz + 19.19);
	return fract((p.x + p.y) * p.z);
}

float noise3d(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);

	float n000 = hash31(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));

	float nx00 = mix(n000, n100, u.x);
	float nx10 = mix(n010, n110, u.x);
	float nx01 = mix(n001, n101, u.x);
	float nx11 = mix(n011, n111, u.x);
	float nxy0 = mix(nx00, nx10, u.y);
	float nxy1 = mix(nx01, nx11, u.y);
	return mix(nxy0, nxy1, u.z);
}

float fbm3d(vec3 p) {
	float v = 0.0;
	v += 0.62 * noise3d(p);
	p = p * 2.13 + vec3(7.3, 13.1, 5.7);
	v += 0.38 * noise3d(p);
	return v;
}

void vertex() {
	world_rel_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - MODEL_MATRIX[3].xyz;
}

void fragment() {
	vec3 sample_p = world_rel_pos * 4.2 + vec3(0.0, 0.35, 0.0);
	float raw_n = fbm3d(sample_p);
	// Slight upward erosion gradient combined with 3D procedural noise, mapped cleanly inside [0.02, 0.98]
	float height_bias = clamp(world_rel_pos.y * 0.14, -0.08, 0.22);
	float n = clamp(mix(raw_n, clamp(raw_n * 0.78 + height_bias, 0.0, 1.0), 0.45), 0.02, 0.98);

	if (dissolve_amount > 0.001 && n < dissolve_amount) {
		discard;
	}

	vec4 tex = texture(albedo_tex, UV) * albedo_color;
	float active_dissolve = smoothstep(0.0, 0.035, dissolve_amount) * (1.0 - smoothstep(0.96, 1.0, dissolve_amount));
	float dist = n - dissolve_amount;
	float edge_mask = (1.0 - smoothstep(0.0, edge_width, dist)) * active_dissolve;
	float hot_core = (1.0 - smoothstep(0.0, edge_width * 0.38, dist)) * active_dissolve;
	float char_band = (1.0 - smoothstep(edge_width * 0.4, edge_width * 1.85, dist)) * active_dissolve;

	vec3 charred = tex.rgb * mix(1.0, 0.24, char_band);
	vec3 incandescent = mix(edge_color, vec3(1.0, 0.97, 0.88), hot_core * 0.62);

	ALBEDO = mix(charred, incandescent, edge_mask * 0.72);
	ROUGHNESS = mix(0.62, 0.22, edge_mask);
	METALLIC = 0.08;
	EMISSION = incandescent * edge_mask * edge_emission;
}
