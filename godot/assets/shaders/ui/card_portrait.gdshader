shader_type canvas_item;

uniform float desaturate : hint_range(0.0, 1.0) = 0.0;
uniform float sheen_strength : hint_range(0.0, 1.0) = 0.22;
uniform vec4 aura_color : source_color = vec4(0.22, 0.74, 0.97, 1.0);
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	vec4 tex = texture(TEXTURE, UV) * tint;

	// Castle Crush painted elemental studio backdrop + radial aura + subtle god-rays
	vec2 center = vec2(0.50, 0.42);
	vec2 d = UV - center;
	float dist = length(d * vec2(1.15, 0.92));
	float ang = atan(d.y, d.x);
	float rays = 0.5 + 0.5 * sin(ang * 9.0 + 0.6);
	float halo = exp(-dist * 2.55) * (0.78 + 0.22 * rays);
	float core_glow = exp(-dist * 5.2) * 0.42;

	vec3 bg_dark = vec3(0.045, 0.035, 0.085);
	vec3 backdrop = bg_dark + aura_color.rgb * halo * 0.72 + vec3(1.0, 0.96, 0.88) * core_glow;

	// Rim backlight halo around silhouette edge
	vec3 col = mix(backdrop, tex.rgb, tex.a);

	// Inner recessed frame vignette for 3D portrait depth
	vec2 edge_d = min(UV, 1.0 - UV);
	float edge_vig = smoothstep(0.0, 0.11, min(edge_d.x, edge_d.y));
	col *= mix(0.52, 1.0, edge_vig);

	// Unaffordable silver-noir desaturation across BOTH backdrop and hero (exact Castle Crush battle hand!)
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	vec3 gray = vec3(clamp(luma * 1.12 + 0.03, 0.0, 1.0));
	col = mix(col, gray, desaturate);

	// Diagonal glossy glass reflection band
	float diag = UV.x * 0.82 + UV.y * 0.58;
	float band1 = 1.0 - smoothstep(0.0, 0.16, abs(diag - 0.54));
	float band2 = 1.0 - smoothstep(0.0, 0.055, abs(diag - 0.73));
	col += vec3(band1 * 0.24 + band2 * 0.14) * sheen_strength;

	COLOR = vec4(col, 1.0);
}
