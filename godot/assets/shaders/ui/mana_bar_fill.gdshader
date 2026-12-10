shader_type canvas_item;

uniform float fill_ratio : hint_range(0.0, 1.0) = 0.4;
uniform float overdrive : hint_range(0.0, 1.0) = 0.0;
uniform float glow_intensity : hint_range(0.0, 3.0) = 1.15;
uniform float flow_speed : hint_range(0.0, 4.0) = 1.0;
uniform vec4 aether_color : source_color = vec4(0.22, 0.74, 0.97, 1.0);
uniform vec4 surge_color : source_color = vec4(0.98, 0.80, 0.08, 1.0);
uniform float notch_count : hint_range(1.0, 14.0) = 10.0;

void fragment() {
	float t = TIME * flow_speed;
	float y_rel = (UV.y - 0.5) * 2.0; // -1.0 at top, +1.0 at bottom
	float ay = abs(y_rel);

	// Rounded horizontal capsule ends so the conduit terminates cleanly
	float end_cap = smoothstep(0.0, 0.022, UV.x) * smoothstep(0.0, 0.022, 1.0 - UV.x);
	float pipe_half = 0.46 * (0.72 + 0.28 * end_cap);
	float bezel_half = pipe_half + 0.16;

	// 1. Recessed obsidian 10-notch conduit channel
	float in_bezel = 1.0 - smoothstep(bezel_half - 0.04, bezel_half + 0.03, ay);
	float in_pipe = 1.0 - smoothstep(pipe_half - 0.04, pipe_half + 0.02, ay);

	vec3 bezel_top = mix(vec3(0.20, 0.26, 0.36), vec3(0.55, 0.34, 0.16), overdrive);
	vec3 bezel_bot = vec3(0.03, 0.025, 0.055);
	vec3 bezel_col = mix(bezel_top, bezel_bot, clamp(UV.y * 1.25, 0.0, 1.0));

	float cyl_v = clamp((y_rel / max(0.08, pipe_half)) * 0.5 + 0.5, 0.0, 1.0);
	vec3 trough_base = mix(
		vec3(0.025, 0.036, 0.072),
		vec3(0.085, 0.120, 0.195),
		smoothstep(0.15, 0.95, cyl_v)
	);
	vec3 trough_od = mix(
		vec3(0.085, 0.024, 0.068),
		vec3(0.200, 0.065, 0.145),
		smoothstep(0.15, 0.95, cyl_v)
	);
	vec3 channel_col = mix(trough_base, trough_od, overdrive);

	// 10 engraved obsidian notches + metallic adjacent lip
	float seg_pos = UV.x * max(1.0, notch_count);
	float seg_f = fract(seg_pos);
	float edge_guard = step(0.035, UV.x) * step(UV.x, 0.965);
	float notch_dark = (1.0 - smoothstep(0.0, 0.055, min(seg_f, 1.0 - seg_f))) * edge_guard;
	float notch_hi = (1.0 - smoothstep(0.0, 0.045, abs(seg_f - 0.065))) * edge_guard;
	channel_col = mix(channel_col, vec3(0.012, 0.012, 0.028), notch_dark * 0.85);
	channel_col += mix(vec3(0.14, 0.20, 0.30), vec3(0.42, 0.24, 0.30), overdrive) * notch_hi * 0.45;

	// Recessed top inner shadow inside the obsidian trough
	float top_recess = smoothstep(-pipe_half, -pipe_half + 0.22, y_rel);
	channel_col *= mix(0.46, 1.0, top_recess);

	// 2. Dual-layer flowing liquid Aether caustic ribbons & MANA X2 plasma surge
	float meniscus_x = fill_ratio - (y_rel * y_rel) * 0.010;
	float fill_mask = (1.0 - smoothstep(meniscus_x - 0.010, meniscus_x + 0.008, UV.x)) * step(0.003, fill_ratio);

	float wave_a = sin(UV.x * 24.0 - t * 3.6 + sin(y_rel * 3.4 + t * 1.9) * 1.15);
	float wave_b = cos(UV.x * 38.0 - t * 2.25 - cos(y_rel * 4.2 - t * 2.6) * 0.95);
	float ribbon_a = smoothstep(0.10, 0.92, 0.5 + 0.5 * wave_a);
	float ribbon_b = smoothstep(0.22, 0.96, 0.5 + 0.5 * wave_b);
	float caustics = clamp(ribbon_a * 0.62 + ribbon_b * 0.52, 0.0, 1.25);

	float core_tube = 1.0 - smoothstep(0.0, pipe_half * 0.95, ay);
	vec3 aether_deep = aether_color.rgb * 0.42;
	vec3 aether_mid = aether_color.rgb;
	vec3 aether_spec = mix(aether_color.rgb, vec3(0.92, 0.98, 1.0), 0.76);
	vec3 liquid_normal = mix(aether_deep, aether_mid, core_tube);
	liquid_normal = mix(liquid_normal, aether_spec, clamp(caustics * core_tube * 0.85, 0.0, 1.0));

	// MANA X2 molten-gold & rose-magenta overdrive plasma surge
	vec3 rose_plasma = vec3(0.96, 0.23, 0.42);
	vec3 molten_gold = surge_color.rgb;
	vec3 hot_ivory = vec3(1.0, 0.98, 0.82);
	float plasma_braid = 0.5 + 0.5 * sin(UV.x * 16.0 - t * 4.2 + y_rel * 2.6);
	vec3 liquid_surge = mix(rose_plasma * 0.72, molten_gold, clamp(plasma_braid * 0.78 + core_tube * 0.34, 0.0, 1.0));
	liquid_surge = mix(liquid_surge, hot_ivory, clamp(caustics * core_tube * 0.92, 0.0, 1.0));

	vec3 liquid_col = mix(liquid_normal, liquid_surge, overdrive);
	// Subtle notch refraction through the glowing liquid
	liquid_col *= mix(1.0, 0.78, notch_dark * 0.55);
	liquid_col *= mix(0.72, 1.32, clamp(glow_intensity / 1.35, 0.0, 1.6));

	// 3. Leading-edge meniscus flare
	float has_edge = step(0.012, fill_ratio) * step(fill_ratio, 0.992);
	float edge_dist = abs(UV.x - meniscus_x);
	float meniscus_line = exp(-edge_dist * 95.0) * has_edge;
	float meniscus_halo = exp(-edge_dist * 28.0) * has_edge;
	vec3 flare_tint = mix(vec3(0.84, 0.97, 1.0), vec3(1.0, 0.95, 0.72), overdrive);
	liquid_col += flare_tint * (meniscus_halo * 0.45 * glow_intensity);

	vec3 interior = mix(channel_col, liquid_col, fill_mask);
	interior += flare_tint * (meniscus_line * in_pipe * 0.88 * clamp(glow_intensity, 0.25, 2.2));

	// 4. Cylindrical glass reflection + lower internal bounce
	float glass_band = (1.0 - smoothstep(0.0, 0.13, abs(y_rel + pipe_half * 0.48))) * in_pipe;
	float lower_rim = (1.0 - smoothstep(0.0, 0.08, abs(y_rel - pipe_half * 0.68))) * in_pipe;
	interior += vec3(1.0, 1.0, 1.0) * glass_band * mix(0.20, 0.42, fill_mask);
	interior += mix(aether_color.rgb, molten_gold, overdrive) * lower_rim * fill_mask * 0.28;

	vec3 body_col = mix(bezel_col, interior, in_pipe);
	// Crisp dark outer silhouette stroke around bezel
	float outer_stroke = smoothstep(bezel_half - 0.08, bezel_half - 0.01, ay) * in_bezel;
	body_col = mix(body_col, vec3(0.035, 0.025, 0.06), outer_stroke * 0.88);

	// Soft external radial aura bloom around filled liquid conduit
	float bloom_y = exp(-max(0.0, ay - pipe_half) * 5.2);
	float bloom_x = smoothstep(-0.02, 0.02, fill_ratio - UV.x) * step(0.01, fill_ratio);
	vec3 aura_tint = mix(aether_color.rgb, mix(rose_plasma, molten_gold, 0.55), overdrive);
	float aura_alpha = bloom_y * bloom_x * (1.0 - in_bezel) * clamp(0.26 * glow_intensity * (1.0 + 0.35 * overdrive), 0.0, 0.72);

	vec3 final_rgb = mix(aura_tint, body_col, in_bezel);
	float final_a = clamp(in_bezel * 0.96 + aura_alpha, 0.0, 1.0) * smoothstep(0.0, 0.008, UV.x) * smoothstep(0.0, 0.008, 1.0 - UV.x);
	COLOR = vec4(final_rgb, final_a);
}
