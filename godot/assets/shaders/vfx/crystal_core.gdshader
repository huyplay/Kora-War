shader_type spatial;
render_mode cull_back;

uniform vec4 core_color : source_color = vec4(0.220, 0.741, 0.973, 1.0);
uniform float fresnel_power : hint_range(0.5, 6.0) = 2.4;
uniform float pulse_speed : hint_range(0.2, 10.0) = 2.6;
uniform float glow_energy : hint_range(0.2, 8.0) = 2.2;

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), fresnel_power);
	float wave = 0.5 + 0.5 * sin(UV.y * 14.0 - TIME * pulse_speed * 2.4);
	float inner_axis = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * 0.65;
	vec3 hot_col = mix(core_color.rgb, vec3(1.0), clamp(inner_axis + fres * 0.35, 0.0, 1.0));

	ALBEDO = mix(core_color.rgb * 0.32, hot_col, clamp(fres + wave * 0.35, 0.0, 1.0));
	METALLIC = 0.30;
	ROUGHNESS = 0.12;
	EMISSION = hot_col * (0.45 + 0.55 * wave + fres * 0.65 + inner_axis) * glow_energy;
}
