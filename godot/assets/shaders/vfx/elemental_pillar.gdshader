shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 pillar_color : source_color = vec4(1.0, 0.82, 0.24, 1.0);
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float intensity : hint_range(0.2, 6.0) = 2.6;

void fragment() {
	float v_fade = smoothstep(0.0, 0.14, UV.y) * (1.0 - smoothstep(0.55, 1.0, UV.y));
	float swirl1 = 0.5 + 0.5 * sin(UV.x * 18.8495 + UV.y * 12.0 - TIME * 11.0);
	float swirl2 = 0.5 + 0.5 * sin(UV.x * 12.5663 - UV.y * 9.0 - TIME * 8.0);
	float ribbons = smoothstep(0.42, 0.96, swirl1 * 0.65 + swirl2 * 0.55);

	float core = 1.0 - smoothstep(0.0, 0.45, UV.y);
	vec3 col = mix(pillar_color.rgb, vec3(1.0), clamp(ribbons * 0.55 + core * 0.35, 0.0, 1.0));

	ALBEDO = col * intensity;
	ALPHA = clamp((ribbons * 0.78 + 0.22) * v_fade * fade * pillar_color.a, 0.0, 1.0);
}

