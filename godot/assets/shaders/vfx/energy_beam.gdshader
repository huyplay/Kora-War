shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 beam_color : source_color = vec4(0.35, 0.85, 1.0, 1.0);
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float intensity : hint_range(0.2, 6.0) = 1.44;

void fragment() {
	float fres = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float core = pow(fres, 2.35);
	float aura = pow(fres, 0.58);

	float pulse = 0.80 + 0.20 * sin(UV.y * 22.0 - TIME * 18.0);
	float helix = 0.5 + 0.5 * sin(UV.y * 28.0 + UV.x * 6.2831853 - TIME * 14.0);
	float end_taper = smoothstep(0.0, 0.08, UV.y) * (1.0 - smoothstep(0.92, 1.0, UV.y));

	// AGX-safe dark-shadow sheath -> vivid-mid plasma -> controlled bright spine
	vec3 shadow_col = beam_color.rgb * 0.26;
	vec3 mid_col = beam_color.rgb;
	vec3 core_col = mix(beam_color.rgb * 1.18, vec3(1.0, 0.98, 0.90), 0.40);

	vec3 col = mix(shadow_col, mid_col, smoothstep(0.12, 0.62, aura));
	col = mix(col, core_col, clamp(core * 0.82 + helix * core * 0.24, 0.0, 1.0));

	float eff_int = clamp(intensity, 0.35, 1.46);
	ALBEDO = col * eff_int * pulse;
	float alpha_raw = (aura * 0.72 + core * 0.38) * end_taper * fade * beam_color.a;
	ALPHA = clamp(alpha_raw, 0.0, 0.94);
}
