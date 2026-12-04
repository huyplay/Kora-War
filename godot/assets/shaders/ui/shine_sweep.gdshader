shader_type canvas_item;

uniform vec4 shine_color : source_color = vec4(1.0, 0.95, 0.72, 0.42);
uniform float speed : hint_range(0.1, 3.0) = 0.45;
uniform float width : hint_range(0.02, 0.35) = 0.12;

void fragment() {
	float cycle = fract(TIME * speed);
	float pos = cycle * 2.4 - 0.7;
	float d = abs((UV.x * 0.75 + UV.y * 0.55) - pos);
	float band = 1.0 - smoothstep(0.0, width, d);
	COLOR = vec4(shine_color.rgb, shine_color.a * band);
}

