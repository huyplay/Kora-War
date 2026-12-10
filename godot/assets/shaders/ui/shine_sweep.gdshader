shader_type canvas_item;

uniform vec4 shine_color : source_color = vec4(1.0, 0.95, 0.72, 0.42);
uniform float speed : hint_range(0.1, 3.0) = 0.45;
uniform float sweep_speed : hint_range(0.1, 3.0) = 0.55;
uniform float width : hint_range(0.02, 0.35) = 0.12;
uniform float holo_strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float eff_speed = (abs(sweep_speed - 0.55) > 0.001) ? sweep_speed : speed;
	float cycle = fract(TIME * eff_speed);
	float pos = cycle * 2.4 - 0.7;
	float diag = UV.x * 0.75 + UV.y * 0.55;
	float d = abs(diag - pos);
	float band = 1.0 - smoothstep(0.0, width, d);

	float hue = diag * 3.8 + TIME * 0.9;
	vec3 prism = 0.55 + 0.45 * cos(hue + vec3(0.0, 2.094, 4.188));
	vec3 col = mix(shine_color.rgb, prism, holo_strength * 0.85);
	float holo_sheen = holo_strength * (0.14 + 0.24 * band);
	float alpha = clamp(shine_color.a * band + holo_sheen, 0.0, 1.0);
	COLOR = vec4(col, alpha);
}

