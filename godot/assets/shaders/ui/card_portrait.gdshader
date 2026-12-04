shader_type canvas_item;

uniform float desaturate : hint_range(0.0, 1.0) = 0.0;
uniform float sheen_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	vec4 tex = texture(TEXTURE, UV) * tint;
	float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 gray = vec3(clamp(luma * 1.08 + 0.04, 0.0, 1.0));
	vec3 col = mix(tex.rgb, gray, desaturate);

	// Diagonal glass sheen band (matches Castle Crush unaffordable / glossy portrait look)
	float diag = UV.x * 0.82 + UV.y * 0.58;
	float band1 = 1.0 - smoothstep(0.0, 0.16, abs(diag - 0.56));
	float band2 = 1.0 - smoothstep(0.0, 0.06, abs(diag - 0.74));
	col += vec3(band1 * 0.22 + band2 * 0.12) * sheen_strength * tex.a;

	COLOR = vec4(col, tex.a * COLOR.a);
}
