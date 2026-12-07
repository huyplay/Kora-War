shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_mix;

uniform vec4 ray_color : source_color = vec4(0.99, 0.90, 0.58, 0.24);
uniform float ray_intensity : hint_range(0.0, 2.5) = 1.0;
uniform float fresnel_power : hint_range(0.8, 4.5) = 2.25;
uniform float dust_shimmer : hint_range(0.0, 0.5) = 0.16;
uniform float uv_y_span : hint_range(0.25, 1.0) = 0.5;
uniform float phase_offset = 0.0;

void fragment() {
	// Open-ended CylinderMesh maps side UV.y across [0.0, 0.5] from top to bottom.
	float v = clamp(UV.y / max(uv_y_span, 0.001), 0.0, 1.0);

	// Grazing-angle Fresnel fade so cylinder silhouette edges dissolve smoothly.
	float ndotv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fresnel = pow(ndotv, fresnel_power);

	// Smooth top entry & bottom floor dispersal fades.
	float top_fade = smoothstep(0.0, 0.15, v);
	float bottom_fade = 1.0 - smoothstep(0.54, 1.0, v);
	float axial = top_fade * bottom_fade;

	// Seamless periodic cathedral dust-wisp modulation around cylinder circumference.
	float tau_u = UV.x * 6.2831853;
	float wisp_a = sin(tau_u * 2.0 + v * 9.0 - TIME * 0.52 + phase_offset);
	float wisp_b = cos(tau_u * 3.0 - v * 14.5 + TIME * 0.78 - phase_offset * 0.65);
	float dust = 1.0 + (wisp_a * 0.58 + wisp_b * 0.42) * dust_shimmer;

	// Rich golden cathedral light under AGX tonemapper without additive whiteout.
	float core_warmth = mix(0.92, 1.24, fresnel * (1.0 - 0.35 * v));
	ALBEDO = ray_color.rgb * core_warmth * clamp(dust, 0.65, 1.35) * max(ray_intensity, 0.0);
	ALPHA = clamp(ray_color.a * fresnel * axial * dust * max(ray_intensity, 0.0), 0.0, 0.32);
}
