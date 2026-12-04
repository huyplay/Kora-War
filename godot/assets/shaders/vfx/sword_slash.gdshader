shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 slash_color : source_color = vec4(1.0, 0.85, 0.25, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.35;
uniform float intensity : hint_range(0.2, 5.0) = 2.4;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x); // -PI..PI, 0 points +X

	// Crescent blade ring between radius 0.42 and 0.96
	float outer_cut = 1.0 - smoothstep(0.86, 0.99, r);
	float inner_cut = smoothstep(0.36, 0.62, r);
	float ring_mask = outer_cut * inner_cut;

	// Sweep window around leading angle
	float head_ang = mix(-1.45, 1.45, progress);
	float delta = head_ang - ang;
	float trail = smoothstep(0.0, 0.12, delta) * (1.0 - smoothstep(0.35, 1.95, delta));
	float hot_edge = 1.0 - smoothstep(0.0, 0.24, abs(delta - 0.08));
	float blade_tip = smoothstep(0.72, 0.94, r);

	float fade = 1.0 - smoothstep(0.68, 1.0, progress);
	float mask = ring_mask * trail * fade;
	vec3 col = mix(slash_color.rgb, core_color.rgb, clamp(hot_edge * 0.75 + blade_tip * 0.45, 0.0, 1.0));

	ALBEDO = col * intensity;
	ALPHA = clamp(mask * slash_color.a, 0.0, 1.0);
}

