shader_type spatial;
render_mode cull_back;

uniform vec4 crystal_color : source_color = vec4(0.220, 0.741, 0.973, 1.0);
uniform float fresnel_power : hint_range(0.5, 6.0) = 2.2;
uniform float glow_strength : hint_range(0.0, 5.0) = 1.6;

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), fresnel_power);
	float shimmer = 0.5 + 0.5 * sin(UV.y * 12.0 + UV.x * 8.0 - TIME * 2.2);
	float facet_glow = clamp(fres * 0.88 + shimmer * 0.28, 0.0, 1.0);

	ALBEDO = mix(crystal_color.rgb * 0.28, crystal_color.rgb * 1.15, fres);
	METALLIC = 0.22;
	ROUGHNESS = 0.14;
	EMISSION = mix(crystal_color.rgb, vec3(1.0), fres * 0.38) * facet_glow * glow_strength;
}
