shader_type spatial;
render_mode cull_back;

uniform vec4 basalt_color : source_color = vec4(0.11, 0.09, 0.13, 1.0);
uniform vec4 magma_color : source_color = vec4(0.92, 0.35, 0.05, 1.0);
uniform float ember_glow : hint_range(0.0, 4.0) = 1.15;
uniform float bounce_strength : hint_range(0.0, 4.0) = 1.35;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec3 v_local_pos;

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
	v_local_pos = VERTEX;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 w = abs(v_world_normal);
	w = w / max(w.x + w.y + w.z, 0.001);

	float g_xz = fbm2(v_world_pos.xz * 1.15);
	float g_xy = fbm2(v_world_pos.xy * 1.35);
	float g_zy = fbm2(v_world_pos.zy * 1.35);
	float fine_detail = noise2d(v_world_pos.xz * 4.4 + v_world_pos.xy * 3.2);
	float grain = (g_xz * w.y + g_xy * w.z + g_zy * w.x) * 0.80 + fine_detail * 0.20;

	// Screen-space derivative micro-facet relief (Forward Mobile safe, zero texture fetches)
	vec3 view_vert = VERTEX;
	vec3 base_n = normalize(NORMAL);
	vec3 dpdx = dFdx(view_vert);
	vec3 dpdy = dFdy(view_vert);
	float dhdx = dFdx(grain);
	float dhdy = dFdy(grain);
	vec3 r1 = cross(dpdy, base_n);
	vec3 r2 = cross(base_n, dpdx);
	float det = dot(dpdx, r1);
	vec3 surf_grad = sign(det) * (dhdx * r1 + dhdy * r2) / max(abs(det), 1e-5);
	surf_grad = clamp(surf_grad, vec3(-1.35), vec3(1.35));
	NORMAL = normalize(base_n - surf_grad * 0.28);

	float top_facet = clamp(v_world_normal.y, 0.0, 1.0);
	float local_r = length(v_local_pos.xz);
	float cap_bevel = top_facet * smoothstep(0.42, 0.88, local_r) * (0.65 + 0.35 * g_xz);
	float core_mask = top_facet * (1.0 - smoothstep(0.30, 0.72, local_r));
	float edge_rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.35);

	vec3 base_col = basalt_color.rgb * mix(0.66, 1.22, grain) * mix(1.0, 0.68, core_mask);
	vec3 ridge_col = basalt_color.rgb * 1.92 + vec3(0.10, 0.09, 0.14);
	float rim_blend = clamp(cap_bevel * 0.74 + edge_rim * 0.44, 0.0, 1.0);
	ALBEDO = mix(base_col, ridge_col, rim_blend);
	ROUGHNESS = mix(0.88, 0.42, clamp(cap_bevel * 0.85 + edge_rim * 0.38 + core_mask * 0.18, 0.0, 1.0));
	METALLIC = mix(0.08, 0.18, rim_blend);

	// Vertical cooling magma fissures climbing to y = 2.65 + downward/side-face lava under-bounce
	float low_glow = smoothstep(0.75, -1.4, v_world_pos.y) * smoothstep(0.30, 0.76, grain);
	float f_n1 = fbm2(vec2(v_world_pos.x + v_world_pos.z * 0.78, v_world_pos.y * 0.40) * 2.15);
	float f_n2 = fbm2(vec2(v_world_pos.z - v_world_pos.x * 0.68, v_world_pos.y * 0.36) * 2.42 + vec2(3.7, 1.9));
	float fissure_ridge = 1.0 - abs(f_n1 - f_n2) * 2.30;
	float fissure = (1.0 - top_facet * 0.80) * smoothstep(2.65, -0.85, v_world_pos.y) * smoothstep(0.72, 0.96, fissure_ridge);
	float under_bounce = (1.0 - top_facet) * smoothstep(2.4, -1.1, v_world_pos.y) * 0.42 * bounce_strength;
	vec3 fissure_col = mix(magma_color.rgb, vec3(1.0, 0.82, 0.38), fissure * 0.55);

	EMISSION = magma_color.rgb * (low_glow * ember_glow + under_bounce * (0.76 + 0.34 * grain))
		+ fissure_col * fissure * (1.30 * ember_glow);
}
