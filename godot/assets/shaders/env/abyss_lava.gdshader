shader_type spatial;
render_mode cull_back;

uniform vec4 base_color : source_color = vec4(0.078, 0.051, 0.078, 1.0);
uniform vec4 flow_color : source_color = vec4(0.918, 0.345, 0.047, 1.0);
uniform float emission_strength : hint_range(0.0, 5.0) = 1.25;
uniform float flow_speed : hint_range(0.0, 2.0) = 0.18;
uniform float uv_scale : hint_range(1.0, 32.0) = 9.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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

float fbm2(vec2 p) {
	float v = 0.0;
	v += 0.62 * noise2d(p);
	p = p * 2.07 + vec2(7.3, 13.1);
	v += 0.38 * noise2d(p);
	return v;
}

void fragment() {
	vec2 uv = UV * uv_scale;
	vec2 drift_a = vec2(TIME * flow_speed * 0.45, TIME * flow_speed * 0.25);
	vec2 drift_b = vec2(-TIME * flow_speed * 0.32, TIME * flow_speed * 0.52);

	float n1 = fbm2(uv + drift_a);
	float n2 = fbm2(uv * 1.55 + drift_b + vec2(n1 * 0.65, -n1 * 0.45));
	float ridge = 1.0 - abs(n1 - n2) * 2.0;
	float vein = smoothstep(0.60, 0.92, ridge);
	float hotspot = smoothstep(0.84, 0.98, ridge) * smoothstep(0.45, 0.85, n2);

	vec3 crust = base_color.rgb * mix(0.82, 1.18, n1);
	vec3 magma = mix(flow_color.rgb, vec3(1.0, 0.92, 0.55), hotspot * 0.72);

	ALBEDO = mix(crust, flow_color.rgb * 0.38, vein);
	ROUGHNESS = mix(0.92, 0.36, vein);
	METALLIC = 0.08;
	EMISSION = magma * (vein * 0.85 + hotspot * 0.9) * emission_strength;
}
