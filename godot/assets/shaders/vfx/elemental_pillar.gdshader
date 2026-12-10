shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 pillar_color : source_color = vec4(1.0, 0.78, 0.18, 1.0);
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float intensity : hint_range(0.2, 6.0) = 1.08;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float fresnel = pow(1.0 - clamp(abs(dot(n, v)), 0.0, 1.0), 2.1);

	float v_fade = smoothstep(0.0, 0.14, UV.y) * (1.0 - smoothstep(0.55, 1.0, UV.y));
	float swirl1 = 0.5 + 0.5 * sin(UV.x * 18.8495 + UV.y * 12.0 - TIME * 11.0);
	float swirl2 = 0.5 + 0.5 * sin(UV.x * 12.5663 - UV.y * 9.0 - TIME * 8.0);
	float ribbons = smoothstep(0.38, 0.94, swirl1 * 0.65 + swirl2 * 0.55);

	float core = 1.0 - smoothstep(0.0, 0.45, UV.y);
	vec3 deep_col = pillar_color.rgb * 0.34;
	vec3 vivid_col = clamp(pillar_color.rgb * 1.12, vec3(0.0), vec3(1.0));
	vec3 col = mix(deep_col, vivid_col, clamp(ribbons * 0.76 + core * 0.16 + fresnel * 0.22, 0.0, 1.0));

	ALBEDO = col * intensity;
	ALPHA = clamp((ribbons * 0.58 + fresnel * 0.22 + 0.12) * v_fade * fade * pillar_color.a, 0.0, 0.70);
}

