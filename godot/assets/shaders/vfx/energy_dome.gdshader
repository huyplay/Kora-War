shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 dome_color : source_color = vec4(0.35, 0.85, 1.0, 0.85);
uniform float rim_power : hint_range(0.8, 6.0) = 2.4;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float intensity : hint_range(0.2, 4.0) = 1.85;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float rim = pow(1.0 - clamp(abs(dot(n, v)), 0.0, 1.0), rim_power);

	// Hex-band shimmer across sphere surface
	float hex_u = abs(sin(UV.x * 25.1327 + TIME * 1.5));
	float hex_v = abs(sin(UV.y * 18.8495 - TIME * 2.2));
	float lattice = smoothstep(0.84, 0.99, max(hex_u, hex_v)) * 0.28;
	float base_glow = 0.10;

	vec3 col = mix(dome_color.rgb, vec3(1.0), clamp(rim * 0.45, 0.0, 1.0));
	ALBEDO = col * intensity;
	ALPHA = clamp((rim * 0.82 + lattice + base_glow) * fade * dome_color.a, 0.0, 1.0);
}

