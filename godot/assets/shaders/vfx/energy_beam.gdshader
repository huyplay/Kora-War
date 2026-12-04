shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 beam_color : source_color = vec4(0.35, 0.85, 1.0, 1.0);
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float intensity : hint_range(0.2, 6.0) = 2.8;

void fragment() {
	float fres = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float core = pow(clamp(fres, 0.0, 1.0), 2.2);
	float aura = pow(clamp(fres, 0.0, 1.0), 0.65);

	float pulse = 0.72 + 0.28 * sin(UV.y * 22.0 - TIME * 18.0);
	float end_taper = smoothstep(0.0, 0.08, UV.y) * (1.0 - smoothstep(0.92, 1.0, UV.y));

	vec3 col = mix(beam_color.rgb, vec3(1.0), clamp(core * 0.82, 0.0, 1.0));
	ALBEDO = col * intensity * pulse;
	ALPHA = clamp((aura * 0.65 + core * 0.55) * end_taper * fade * beam_color.a, 0.0, 1.0);
}

