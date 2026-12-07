shader_type spatial;
render_mode cull_back;

uniform vec4 bronze_color : source_color = vec4(0.604, 0.420, 0.231, 1.0);
uniform vec4 rune_color : source_color = vec4(0.220, 0.741, 0.973, 1.0);
uniform float rune_speed : hint_range(0.0, 5.0) = 1.2;
uniform float rune_intensity : hint_range(0.0, 6.0) = 1.65;

varying float v_local_x;

void vertex() {
	v_local_x = VERTEX.x;
}

void fragment() {
	float dist_c = abs(v_local_x);
	float wave = 0.5 + 0.5 * sin(dist_c * 2.4 - TIME * rune_speed * 3.4);
	float ticks = smoothstep(0.25, 0.88, cos(dist_c * 7.5));
	float center_seam = 1.0 - smoothstep(0.08, 0.46, abs(UV.y - 0.5));
	float energy = clamp((0.35 + 0.65 * wave * (0.4 + 0.6 * ticks)) * (0.45 + 0.55 * center_seam), 0.0, 1.0);

	ALBEDO = mix(bronze_color.rgb, rune_color.rgb * 0.55, energy * 0.6);
	METALLIC = 0.55;
	ROUGHNESS = mix(0.46, 0.20, energy);
	EMISSION = rune_color.rgb * energy * rune_intensity;
}
