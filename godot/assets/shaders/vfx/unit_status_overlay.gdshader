shader_type spatial;
render_mode unshaded, depth_draw_never, blend_add;

uniform float flash_weight : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 0.965, 0.82, 1.0);
uniform int status_kind = 0;
uniform float rim_power : hint_range(0.5, 6.0) = 2.35;
uniform float status_strength : hint_range(0.0, 2.0) = 1.0;

uniform vec4 freeze_color : source_color = vec4(0.490, 0.827, 0.988, 1.0);
uniform vec4 burn_color_a : source_color = vec4(0.976, 0.451, 0.086, 1.0);
uniform vec4 burn_color_b : source_color = vec4(0.996, 0.941, 0.541, 1.0);
uniform vec4 weaken_color : source_color = vec4(0.659, 0.333, 0.969, 1.0);
uniform vec4 haste_color : source_color = vec4(0.980, 0.804, 0.082, 1.0);

void fragment() {
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);

	vec3 st_col = vec3(0.0);
	float st_mask = 0.0;

	if (status_kind == 1) {
		// Freeze: crystalline cyan #7DD3FC facet shimmer
		float shimmer = 0.72 + 0.28 * sin(UV.y * 22.0 + UV.x * 16.0 - TIME * 4.6);
		st_col = mix(freeze_color.rgb, vec3(0.92, 0.98, 1.0), fres * 0.35);
		st_mask = (fres * 0.72 + 0.11) * shimmer * status_strength;
	} else if (status_kind == 2) {
		// Burn: rising ember #F97316 -> #FEF08A pulse
		float ember_wave = 0.5 + 0.5 * sin(UV.y * 14.0 - TIME * 9.5 + UV.x * 6.0);
		st_col = mix(burn_color_a.rgb, burn_color_b.rgb, ember_wave * 0.65 + fres * 0.25);
		st_mask = (fres * 0.78 + 0.10) * (0.72 + 0.28 * ember_wave) * status_strength;
	} else if (status_kind == 3) {
		// Weaken: amethyst #A855F7 downward curse pulse
		float curse_pulse = 0.5 + 0.5 * sin(UV.y * 12.0 + TIME * 6.4);
		st_col = weaken_color.rgb;
		st_mask = (fres * 0.74 + 0.09) * (0.66 + 0.34 * curse_pulse) * status_strength;
	} else if (status_kind == 4) {
		// Haste: golden #FACC15 tailwind rim
		float tailwind = 0.5 + 0.5 * sin(UV.x * 14.0 - TIME * 12.5);
		st_col = haste_color.rgb;
		st_mask = (fres * 0.72 + 0.05) * (0.74 + 0.26 * tailwind) * status_strength;
	}

	float fl_mask = flash_weight * mix(0.30, 1.0, fres);
	float total_a = clamp(st_mask + fl_mask, 0.0, 1.0);
	vec3 combined = (st_col * st_mask + flash_color.rgb * (fl_mask * 1.25)) / max(total_a, 0.001);

	ALBEDO = combined;
	ALPHA = total_a;
}
