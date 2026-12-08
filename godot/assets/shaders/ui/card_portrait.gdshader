shader_type canvas_item;

uniform float desaturate : hint_range(0.0, 1.0) = 0.0;
uniform float sheen_strength : hint_range(0.0, 1.0) = 0.22;
uniform vec4 aura_color : source_color = vec4(0.22, 0.74, 0.97, 1.0);
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 accent_color : source_color = vec4(0.98, 0.78, 0.24, 1.0);
uniform int origin_kind : hint_range(0, 4) = 0;
uniform float origin_tint_strength : hint_range(0.0, 2.5) = 0.85;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.48;

void fragment() {
	vec4 tex = texture(TEXTURE, UV) * tint;

	// Chroma-normalized rich elemental aura (strips pastel white-floor washout)
	float c_max = max(aura_color.r, max(aura_color.g, aura_color.b));
	float c_min = min(aura_color.r, min(aura_color.g, aura_color.b));
	float c_span = c_max - c_min;
	vec3 pure_hue = (c_span > 0.035)
		? ((aura_color.rgb - vec3(c_min * 0.76)) / max(c_max - c_min * 0.76, 0.05))
		: aura_color.rgb;
	vec3 rich_aura = clamp(mix(aura_color.rgb, pure_hue, 0.72), vec3(0.03), vec3(1.0));
	float aura_luma = dot(rich_aura, vec3(0.2126, 0.7152, 0.0722));
	if (aura_luma > 0.58) {
		rich_aura *= 0.58 / aura_luma;
	}

	// Deep midnight origin base guaranteed luma <= 0.06 for >= 3.5:1 pale-hair silhouette contrast
	vec3 origin_base = vec3(0.048, 0.032, 0.068); // 0: dawn
	if (origin_kind == 1) {
		origin_base = vec3(0.018, 0.046, 0.040); // 1: grove
	} else if (origin_kind == 2) {
		origin_base = vec3(0.038, 0.018, 0.072); // 2: void
	} else if (origin_kind == 3) {
		origin_base = vec3(0.016, 0.036, 0.080); // 3: frost
	} else if (origin_kind == 4) {
		origin_base = vec3(0.030, 0.034, 0.078); // 4: storm
	}
	vec3 bg_base = origin_base + rich_aura * 0.022;
	float base_luma = dot(bg_base, vec3(0.2126, 0.7152, 0.0722));
	if (base_luma > 0.056) {
		bg_base *= 0.056 / base_luma;
	}

	// Circular head-centered polar coordinates
	vec2 center = vec2(0.50, 0.42);
	vec2 p = (UV - center) * vec2(1.02, 1.14);
	float dist = length(p);
	float ang = atan(p.y, p.x);

	// Dark center head-cushion (dist < 0.24) eliminates washed-out core hotspot behind light hair/faces
	float head_cushion = smoothstep(0.20, 0.285, dist);
	float ring_band = exp(-pow((dist - 0.33) / 0.092, 2.0)) * head_cushion;
	float outer_glow = exp(-max(dist - 0.28, 0.0) * 5.4) * smoothstep(0.21, 0.30, dist);

	// 5 Origin-specific procedural elemental motifs on the annular halo (dist ~ 0.33)
	float motif = 0.5;
	if (origin_kind == 0) {
		// 0 dawn: 12-ray solar sunburst
		float ray12 = pow(0.5 + 0.5 * cos(ang * 12.0), 2.3);
		float ray6 = pow(0.5 + 0.5 * cos(ang * 6.0), 3.0);
		motif = 0.40 + 0.42 * ray12 + 0.28 * ray6;
	} else if (origin_kind == 1) {
		// 1 grove: 6-petal botanical tracery
		float petal_r = 0.315 + 0.045 * abs(cos(ang * 3.0));
		float petal_arc = 1.0 - smoothstep(0.0, 0.034, abs(dist - petal_r));
		float leaf_lobe = pow(0.5 + 0.5 * cos(ang * 6.0 + 0.5235988), 1.9);
		float vine_ogive = 1.0 - smoothstep(0.0, 0.018, abs(dist - (0.342 - 0.030 * cos(ang * 6.0))));
		motif = 0.38 + 0.36 * leaf_lobe + 0.38 * petal_arc + 0.24 * vine_ogive;
	} else if (origin_kind == 2) {
		// 2 void: counter-twisted eclipse spiral
		float sp_cw = pow(0.5 + 0.5 * sin(ang * 3.0 + dist * 22.0), 2.5);
		float sp_ccw = pow(0.5 + 0.5 * sin(ang * 4.0 - dist * 19.0 + 1.1), 2.9);
		float eclipse_rim = 1.0 - smoothstep(0.0, 0.022, abs(dist - 0.29));
		motif = 0.34 + 0.42 * sp_cw + 0.34 * sp_ccw + 0.28 * eclipse_rim;
	} else if (origin_kind == 3) {
		// 3 frost: 6-point hexagonal crystal spikes
		float hex_sector = mod(ang + 3.14159265, 1.04719755) - 0.52359878;
		float hex_dist = dist * cos(hex_sector) / 0.8660254;
		float hex_facet = 1.0 - smoothstep(0.0, 0.020, abs(hex_dist - 0.328));
		float spike6 = pow(0.5 + 0.5 * cos(ang * 6.0), 5.5);
		float dendrite = pow(0.5 + 0.5 * cos(ang * 18.0), 3.8) * spike6;
		motif = 0.36 + 0.48 * spike6 + 0.36 * hex_facet + 0.22 * dendrite;
	} else {
		// 4 storm: electric harmonic arcs
		float jag = sin(ang * 7.0) * 0.017 + sin(ang * 17.0 + 0.9) * 0.010 + cos(ang * 29.0) * 0.006;
		float arc_a = 1.0 - smoothstep(0.0, 0.017, abs(dist - (0.316 + jag)));
		float arc_b = 1.0 - smoothstep(0.0, 0.015, abs(dist - (0.350 - jag * 0.85)));
		float surge = pow(0.5 + 0.5 * cos(ang * 8.0 + jag * 24.0), 4.2);
		motif = 0.38 + 0.46 * max(arc_a, arc_b) + 0.32 * surge;
	}

	vec3 halo_tint = mix(rich_aura, accent_color.rgb, 0.22);
	vec3 halo_contrib = halo_tint * (ring_band * motif * 0.50 + outer_glow * 0.15) * origin_tint_strength;

	// Crisp engraved dual arcane astrolabe ring (dist = 0.365 & 0.415 + 12 degree ticks)
	float fw = clamp(fwidth(dist), 0.0035, 0.012);
	float ring_inner = 1.0 - smoothstep(0.0024, 0.0024 + fw, abs(dist - 0.365));
	float ring_outer = 1.0 - smoothstep(0.0020, 0.0020 + fw, abs(dist - 0.415));
	float tick_ang = abs(fract(ang * 1.9098593 + 0.5) - 0.5) / 1.9098593;
	float tick_arc = tick_ang * max(dist, 0.001);
	float tick_span = smoothstep(0.360, 0.367, dist) * (1.0 - smoothstep(0.413, 0.420, dist));
	float tick_marks = (1.0 - smoothstep(0.0024, 0.0024 + fw, tick_arc)) * tick_span;
	float astrolabe = clamp(ring_inner * 0.88 + ring_outer * 0.72 + tick_marks * 0.94, 0.0, 1.0);
	vec3 astrolabe_col = mix(rich_aura, accent_color.rgb, 0.55);

	vec3 backdrop = bg_base + halo_contrib + astrolabe_col * astrolabe * (0.28 + 0.26 * clamp(origin_tint_strength, 0.0, 1.6)) * head_cushion;
	// Enforce dark center head-cushion inside dist < 0.24
	float cushion_mask = smoothstep(0.16, 0.25, dist);
	backdrop = mix(bg_base * 0.88, backdrop, cushion_mask);

	// Composite hero silhouette over dark elemental astrolabe studio backdrop
	vec3 col = mix(backdrop, tex.rgb, tex.a);

	// 4-edge frame vignette + bottom-nameplate contrast vignette controlled by vignette_strength
	vec2 edge_d = min(UV, 1.0 - UV);
	float edge_vig = smoothstep(0.0, 0.12, min(edge_d.x, edge_d.y));
	float frame_dark = mix(1.0 - 0.96 * vignette_strength, 1.0, edge_vig);
	float nameplate_dark = mix(1.0, 1.0 - 0.68 * vignette_strength, smoothstep(0.72, 1.0, UV.y));
	col *= clamp(frame_dark * nameplate_dark, 0.12, 1.0);

	// Unaffordable silver-noir desaturation across BOTH backdrop and hero
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	vec3 gray = vec3(clamp(luma * 1.12 + 0.03, 0.0, 1.0));
	col = mix(col, gray, desaturate);

	// Dual diagonal glossy glass reflection bands
	float diag = UV.x * 0.82 + UV.y * 0.58;
	float band1 = 1.0 - smoothstep(0.0, 0.16, abs(diag - 0.54));
	float band2 = 1.0 - smoothstep(0.0, 0.055, abs(diag - 0.73));
	col += vec3(band1 * 0.24 + band2 * 0.14) * sheen_strength;

	COLOR = vec4(col, 1.0);
}
