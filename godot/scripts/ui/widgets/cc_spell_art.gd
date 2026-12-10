class_name CcSpellArt
extends Control
## Rich 5-layer procedural vector + GPU vertex-gradient Castle Crush illustrations for all 8 Kora War spells:
## - Layer 1: 3-stop deep elemental sky + swirling vortex ribbons + multi-disc radial glow + 10 tapered rays
## - Layer 2 (LOD >= 1): concentric arcane rune circle + 8 diamond cardinal nodes (+ octagonal sigil chords & 16 rune ticks at LOD 2)
## - Layers 3 & 4: 3D-faceted focal centerpiece + flying elemental particles
## - Layer 5: dual-band diagonal crystal glass sheen + 4-edge inner vignette scaled by portraitBackdropVignette

var spell_id: String = "fire"
var desaturated: bool = false


func _init(p_spell_id: String = "fire") -> void:
	spell_id = p_spell_id
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	if GameData != null and not GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.connect(_on_content_reloaded)


func _exit_tree() -> void:
	if GameData != null and GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.disconnect(_on_content_reloaded)


func _on_content_reloaded(_revision: int = 0) -> void:
	queue_redraw()


func _resolve_spell_color(fallback_col: Color) -> Color:
	if GameData == null:
		return fallback_col
	var sp_dict: Dictionary = {}
	if GameData.has_method("arena_spell"):
		sp_dict = GameData.arena_spell(spell_id)
	if sp_dict.is_empty():
		var raw_map: Variant = GameData.get("spells_by_id")
		if raw_map is Dictionary and (raw_map as Dictionary).has(spell_id):
			sp_dict = (raw_map as Dictionary).get(spell_id, {}) as Dictionary
	if sp_dict.is_empty() and GameData.has_method("get_spell"):
		sp_dict = GameData.get_spell(spell_id)
	if not sp_dict.has("color"):
		return fallback_col
	return parse_color_value(sp_dict.get("color"), fallback_col)


static func parse_color_value(raw_c: Variant, fallback_col: Color) -> Color:
	if raw_c is Color:
		return raw_c as Color
	if raw_c is int or raw_c is float:
		var iv: int = int(raw_c)
		return Color(
			float((iv >> 16) & 0xFF) / 255.0,
			float((iv >> 8) & 0xFF) / 255.0,
			float(iv & 0xFF) / 255.0,
			1.0,
		)
	if raw_c is String:
		var cs: String = (raw_c as String).strip_edges()
		if cs.is_valid_html_color():
			return Color.html(cs)
		if cs.begins_with("0x") or cs.begins_with("0X"):
			var hv: int = cs.hex_to_int()
			return Color(
				float((hv >> 16) & 0xFF) / 255.0,
				float((hv >> 8) & 0xFF) / 255.0,
				float(hv & 0xFF) / 255.0,
				1.0,
			)
	return fallback_col


func set_desaturated(off: bool) -> void:
	if desaturated == off:
		return
	desaturated = off
	queue_redraw()


func _c(col: Color) -> Color:
	if not desaturated:
		return col
	var l: float = clampf(col.r * 0.299 + col.g * 0.587 + col.b * 0.114, 0.0, 1.0)
	var g: float = clampf(l * 1.08 + 0.03, 0.0, 1.0)
	return Color(g, g, g, col.a)


static func _sw(px: float, u: float) -> float:
	return maxf(0.75, px * u)


func _build_harmonic_palette() -> Dictionary:
	var bundled_ref: Color = Color("#FF9C68")
	var art_focal: Color = Color("#F97316")
	var art_sec: Color = Color("#EF4444")
	var sky_top_def: Color = Color("#4C0D0D")
	var sky_mid_def: Color = Color("#28080E")
	var sky_bot_def: Color = Color("#0E040A")

	match spell_id:
		"wind":
			bundled_ref = Color("#B7F5DA")
			art_focal = Color("#10B981")
			art_sec = Color("#6EE7B7")
			sky_top_def = Color("#064E3B")
			sky_mid_def = Color("#052E25")
			sky_bot_def = Color("#031312")
		"fire":
			bundled_ref = Color("#FF9C68")
			art_focal = Color("#F97316")
			art_sec = Color("#DC2626")
			sky_top_def = Color("#4C0D0D")
			sky_mid_def = Color("#28080E")
			sky_bot_def = Color("#0F0409")
		"lightning":
			bundled_ref = Color("#F4DE81")
			art_focal = Color("#38BDF8")
			art_sec = Color("#FACC15")
			sky_top_def = Color("#281B58")
			sky_mid_def = Color("#141136")
			sky_bot_def = Color("#070616")
		"ice":
			bundled_ref = Color("#89DBFF")
			art_focal = Color("#38BDF8")
			art_sec = Color("#0284C7")
			sky_top_def = Color("#0C3B5E")
			sky_mid_def = Color("#08223C")
			sky_bot_def = Color("#040E1F")
		"heal":
			bundled_ref = Color("#73FFC1")
			art_focal = Color("#22C55E")
			art_sec = Color("#FACC15")
			sky_top_def = Color("#14532D")
			sky_mid_def = Color("#0B311E")
			sky_bot_def = Color("#05150E")
		"shield":
			bundled_ref = Color("#FFE3A1")
			art_focal = Color("#2563EB")
			art_sec = Color("#FACC15")
			sky_top_def = Color("#1E3A8A")
			sky_mid_def = Color("#112255")
			sky_bot_def = Color("#080E24")
		"weaken":
			bundled_ref = Color("#D8A4FF")
			art_focal = Color("#C084FC")
			art_sec = Color("#E11D48")
			sky_top_def = Color("#42096E")
			sky_mid_def = Color("#24063E")
			sky_bot_def = Color("#0E031A")
		"haste":
			bundled_ref = Color("#A7EDFF")
			art_focal = Color("#F59E0B")
			art_sec = Color("#38BDF8")
			sky_top_def = Color("#6B2F0C")
			sky_mid_def = Color("#361809")
			sky_bot_def = Color("#140905")

	var live_col: Color = _resolve_spell_color(bundled_ref)
	var delta_rgb: float = absf(live_col.r - bundled_ref.r) + absf(live_col.g - bundled_ref.g) + absf(live_col.b - bundled_ref.b)
	var override_t: float = clampf(delta_rgb * 2.2, 0.0, 1.0)

	var live_vivid: Color = Color.from_hsv(
		live_col.h,
		clampf(maxf(live_col.s, 0.58), 0.32, 1.0),
		clampf(maxf(live_col.v, 0.84), 0.55, 1.0),
	).lerp(live_col, 0.42)

	var focal: Color = art_focal.lerp(live_vivid, override_t)
	var hue_shift: float = live_col.h - art_focal.h
	var shifted_sec: Color = Color.from_hsv(
		fposmod(art_sec.h + hue_shift, 1.0),
		clampf(art_sec.s * 0.78 + live_vivid.s * 0.28, 0.35, 1.0),
		clampf(art_sec.v, 0.72, 1.0),
	)
	var sec: Color = art_sec.lerp(shifted_sec, override_t * 0.88)

	var custom_sky_top: Color = Color.from_hsv(fposmod(focal.h - 0.015, 1.0), clampf(focal.s * 0.88 + 0.12, 0.35, 0.96), 0.30)
	var custom_sky_mid: Color = Color.from_hsv(focal.h, clampf(focal.s * 0.90 + 0.12, 0.38, 0.96), 0.17)
	var custom_sky_bot: Color = Color.from_hsv(fposmod(focal.h + 0.025, 1.0), clampf(focal.s * 0.85 + 0.15, 0.35, 0.95), 0.07)

	var sky_top: Color = sky_top_def.lerp(custom_sky_top, override_t)
	var sky_mid: Color = sky_mid_def.lerp(custom_sky_mid, override_t)
	var sky_bot: Color = sky_bot_def.lerp(custom_sky_bot, override_t)

	# 5 harmonic focal tones + secondary metallic/elemental accents
	var tone_abyss: Color = sky_bot.darkened(0.28)
	var tone_dark: Color = focal.darkened(0.52)
	var tone_mid: Color = focal
	var tone_lit: Color = focal.lightened(0.38)
	var tone_spec: Color = focal.lightened(0.72).lerp(Color("#FFFDF5"), 0.55)

	return {
		"sky_top": sky_top,
		"sky_mid": sky_mid,
		"sky_bot": sky_bot,
		"abyss": tone_abyss,
		"dark": tone_dark,
		"mid": tone_mid,
		"lit": tone_lit,
		"spec": tone_spec,
		"sec_dark": sec.darkened(0.46),
		"sec_mid": sec,
		"sec_lit": sec.lightened(0.42),
		"rune": focal.lerp(sec, 0.38).lightened(0.30),
		"override_t": override_t,
	}


func _draw() -> void:
	var r: Rect2 = Rect2(Vector2.ZERO, size)
	if r.size.x < 8.0 or r.size.y < 8.0:
		return
	var min_d: float = minf(r.size.x, r.size.y)
	var u: float = clampf(min_d / 110.0, 0.30, 1.65)
	var lod: int = 0 if min_d < 46.0 else (1 if min_d < 92.0 else 2)

	var c: Vector2 = Vector2(r.size.x * 0.5, r.size.y * 0.48)
	var s: float = min_d * 0.44
	var pal: Dictionary = _build_harmonic_palette()

	# LAYER 1: 3-stop deep elemental sky + swirling vortex ribbons + radial glow + 10 tapered rays
	_draw_layer1_sky_and_rays(r, c, s, lod, pal)

	# LAYER 2 (lod >= 1): concentric arcane rune circle + 8 diamond cardinal nodes (+ octagonal sigil chords & 16 rune ticks at lod == 2)
	if lod >= 1:
		_draw_layer2_arcane_ring(c, s, u, lod, pal)

	# LAYERS 3 & 4: Richly shaded 3D-faceted focal centerpiece + flying elemental particles
	match spell_id:
		"wind":
			_draw_spell_wind(c, s, u, lod, pal)
		"fire":
			_draw_spell_fire(c, s, u, lod, pal)
		"lightning":
			_draw_spell_lightning(c, s, u, lod, pal)
		"ice":
			_draw_spell_ice(c, s, u, lod, pal)
		"heal":
			_draw_spell_heal(c, s, u, lod, pal)
		"shield":
			_draw_spell_shield(c, s, u, lod, pal)
		"weaken":
			_draw_spell_weaken(c, s, u, lod, pal)
		"haste":
			_draw_spell_haste(c, s, u, lod, pal)
		_:
			_draw_spell_fire(c, s, u, lod, pal)

	# LAYER 5: Dual-band diagonal crystal glass sheen + 4-edge inner vignette
	_draw_layer5_glass_and_vignette(r, u)


func _draw_layer1_sky_and_rays(r: Rect2, c: Vector2, s: float, lod: int, pal: Dictionary) -> void:
	var sky_top: Color = pal["sky_top"] as Color
	var sky_mid: Color = pal["sky_mid"] as Color
	var sky_bot: Color = pal["sky_bot"] as Color
	var mid_col: Color = pal["mid"] as Color
	var lit_col: Color = pal["lit"] as Color
	var sec_col: Color = pal["sec_mid"] as Color

	var mid_y: float = r.size.y * 0.52
	CcDraw.draw_grad_poly(self, PackedVector2Array([
		Vector2.ZERO, Vector2(r.size.x, 0.0), Vector2(r.size.x, mid_y), Vector2(0.0, mid_y),
	]), _c(sky_top), _c(sky_mid))
	CcDraw.draw_grad_poly(self, PackedVector2Array([
		Vector2(0.0, mid_y), Vector2(r.size.x, mid_y), r.size, Vector2(0.0, r.size.y),
	]), _c(sky_mid), _c(sky_bot))

	# Swirling elemental vortex ribbons
	var rib_cnt: int = 2 if lod == 0 else 4
	for ri: int in range(rib_cnt):
		var base_a: float = float(ri) * (TAU / float(rib_cnt)) + 0.35
		var left_pts: PackedVector2Array = PackedVector2Array()
		var right_pts: PackedVector2Array = PackedVector2Array()
		var segs: int = 6 if lod == 0 else 8
		for si: int in range(segs):
			var t: float = float(si) / float(segs - 1)
			var rad: float = lerpf(s * 0.24, s * 1.32, t)
			var ang: float = base_a + t * 1.45
			var dir: Vector2 = Vector2(cos(ang), sin(ang))
			var nrm: Vector2 = Vector2(-dir.y, dir.x)
			var hw: float = lerpf(s * 0.03, s * 0.16, sin(t * PI))
			var pt: Vector2 = c + dir * rad
			left_pts.append(pt + nrm * hw)
			right_pts.append(pt - nrm * hw)
		var rib_poly: PackedVector2Array = PackedVector2Array()
		for lp: Vector2 in left_pts:
			rib_poly.append(lp)
		for idx_rev: int in range(right_pts.size() - 1, -1, -1):
			rib_poly.append(right_pts[idx_rev])
		var r_tint: Color = mid_col if ri % 2 == 0 else sec_col
		draw_colored_polygon(rib_poly, _c(Color(r_tint.r, r_tint.g, r_tint.b, 0.13)))

	# Multi-disc radial aura glow
	draw_circle(c, s * 1.16, _c(Color(mid_col.r, mid_col.g, mid_col.b, 0.18)))
	draw_circle(c, s * 0.84, _c(Color(mid_col.r, mid_col.g, mid_col.b, 0.26)))
	draw_circle(c, s * 0.52, _c(Color(lit_col.r, lit_col.g, lit_col.b, 0.24)))

	# 10 tapered elemental rays
	for i: int in range(10):
		var a: float = float(i) * (TAU / 10.0) + 0.18
		var r_len: float = s * (1.28 if i % 2 == 0 else 1.02)
		var half_w: float = 0.085 if i % 2 == 0 else 0.058
		var ray: PackedVector2Array = PackedVector2Array([
			c,
			c + Vector2(cos(a - half_w), sin(a - half_w)) * r_len,
			c + Vector2(cos(a + half_w), sin(a + half_w)) * r_len,
		])
		var ray_c: Color = lit_col if i % 2 == 0 else sec_col
		draw_colored_polygon(ray, _c(Color(ray_c.r, ray_c.g, ray_c.b, 0.13 if i % 2 == 0 else 0.09)))


func _draw_layer2_arcane_ring(c: Vector2, s: float, u: float, lod: int, pal: Dictionary) -> void:
	var rune_c: Color = pal["rune"] as Color
	var spec_c: Color = pal["spec"] as Color
	var r_out: float = s * 0.96
	var r_in: float = s * 0.83
	var r_mid: float = (r_out + r_in) * 0.5

	draw_arc(c, r_out, 0.0, TAU, 36 if lod == 2 else 24, _c(Color(rune_c.r, rune_c.g, rune_c.b, 0.42)), _sw(1.5, u), true)
	draw_arc(c, r_in, 0.0, TAU, 32 if lod == 2 else 22, _c(Color(rune_c.r, rune_c.g, rune_c.b, 0.30)), _sw(1.1, u), true)

	if lod == 2:
		# Octagonal sigil chords + 16 rune ticks
		var chord_col: Color = _c(Color(rune_c.r, rune_c.g, rune_c.b, 0.20))
		for sq: int in range(2):
			var sq_pts: PackedVector2Array = PackedVector2Array()
			var rot0: float = float(sq) * (PI * 0.25)
			for vi: int in range(4):
				var va: float = rot0 + float(vi) * (PI * 0.5)
				sq_pts.append(c + Vector2(cos(va), sin(va)) * r_in)
			draw_polyline(CcDraw.close_polyline(sq_pts), chord_col, _sw(1.0, u), true)

		var tick_col: Color = _c(Color(spec_c.r, spec_c.g, spec_c.b, 0.36))
		for ti: int in range(16):
			var ta: float = (float(ti) + 0.5) * (TAU / 16.0)
			var td: Vector2 = Vector2(cos(ta), sin(ta))
			draw_line(c + td * (r_in + s * 0.015), c + td * (r_out - s * 0.015), tick_col, _sw(1.15, u), true)

	# 8 diamond cardinal nodes
	var nr: float = s * 0.055
	for ni: int in range(8):
		var na: float = float(ni) * (TAU / 8.0)
		var nd: Vector2 = Vector2(cos(na), sin(na))
		var np: Vector2 = Vector2(-nd.y, nd.x)
		var nc: Vector2 = c + nd * r_mid
		var node_pts: PackedVector2Array = PackedVector2Array([
			nc + nd * (nr * 1.25),
			nc + np * (nr * 0.78),
			nc - nd * (nr * 1.25),
			nc - np * (nr * 0.78),
		])
		draw_colored_polygon(node_pts, _c(Color(spec_c.r, spec_c.g, spec_c.b, 0.62 if ni % 2 == 0 else 0.42)))
		if lod == 2 and ni % 2 == 0:
			draw_polyline(CcDraw.close_polyline(node_pts), _c(Color("#09070F")), _sw(0.9, u), true)


func _draw_spark_diamond(center: Vector2, rad: float, rot: float, fill_top: Color, fill_bot: Color, u: float, lod: int) -> void:
	var d: Vector2 = Vector2(cos(rot), sin(rot))
	var n: Vector2 = Vector2(-d.y, d.x)
	var pts: PackedVector2Array = PackedVector2Array([
		center + d * (rad * 1.45),
		center + n * (rad * 0.72),
		center - d * (rad * 1.25),
		center - n * (rad * 0.72),
	])
	CcDraw.draw_grad_poly(self, pts, _c(fill_top), _c(fill_bot))
	if lod >= 1:
		draw_polyline(CcDraw.close_polyline(pts), _c(Color("#09070F")), _sw(1.0, u), true)


func _draw_spell_wind(c: Vector2, s: float, u: float, lod: int, pal: Dictionary) -> void:
	var mid_c: Color = pal["mid"] as Color
	var lit_c: Color = pal["lit"] as Color
	var dark_c: Color = pal["dark"] as Color
	var spec_c: Color = pal["spec"] as Color

	# Ground dust swirl ellipse + swept air dust crescents at vortex base
	var base_c: Vector2 = c + Vector2(s * 0.05, s * 0.78)
	var dust_pts: PackedVector2Array = PackedVector2Array()
	for di: int in range(16):
		var da: float = float(di) * (TAU / 16.0)
		dust_pts.append(base_c + Vector2(cos(da) * s * 0.56, sin(da) * s * 0.16))
	draw_colored_polygon(dust_pts, _c(Color(dark_c.r, dark_c.g, dark_c.b, 0.55)))
	draw_polyline(CcDraw.close_polyline(dust_pts), _c(Color(lit_c.r, lit_c.g, lit_c.b, 0.72)), _sw(2.0, u), true)
	draw_arc(base_c, s * 0.34, -0.2, PI + 0.3, 12, _c(spec_c), _sw(1.8, u), true)

	# S-curved 3D emerald cyclone funnel (7 stacked S-bent bands with left lit facet, right shadow facet & glowing core)
	var bands: int = 7
	for bi: int in range(bands):
		var t0: float = float(bi) / float(bands)
		var t1: float = float(bi + 1) / float(bands)
		var y0: float = lerpf(-s * 0.78, s * 0.76, t0)
		var y1: float = lerpf(-s * 0.78, s * 0.76, t1)
		var x0: float = sin(t0 * PI * 1.65 - 0.35) * s * 0.18
		var x1: float = sin(t1 * PI * 1.65 - 0.35) * s * 0.18
		var hw0: float = lerpf(s * 0.82, s * 0.11, pow(t0, 0.86))
		var hw1: float = lerpf(s * 0.82, s * 0.11, pow(t1, 0.86))

		var p0_l: Vector2 = c + Vector2(x0 - hw0, y0)
		var p0_m: Vector2 = c + Vector2(x0 - hw0 * 0.12, y0)
		var p0_r: Vector2 = c + Vector2(x0 + hw0, y0)
		var p1_l: Vector2 = c + Vector2(x1 - hw1, y1)
		var p1_m: Vector2 = c + Vector2(x1 - hw1 * 0.12, y1)
		var p1_r: Vector2 = c + Vector2(x1 + hw1, y1)

		var a_band: float = lerpf(0.68, 0.42, t0)
		draw_colored_polygon(PackedVector2Array([p0_l, p0_m, p1_m, p1_l]), _c(Color(lit_c.r, lit_c.g, lit_c.b, a_band)))
		draw_colored_polygon(PackedVector2Array([p0_m, p0_r, p1_r, p1_m]), _c(Color(dark_c.r, dark_c.g, dark_c.b, a_band + 0.12)))
		var core_q: PackedVector2Array = PackedVector2Array([
			c + Vector2(x0 - hw0 * 0.34, y0),
			c + Vector2(x0 + hw0 * 0.22, y0),
			c + Vector2(x1 + hw1 * 0.22, y1),
			c + Vector2(x1 - hw1 * 0.34, y1),
		])
		draw_colored_polygon(core_q, _c(Color(spec_c.r, spec_c.g, spec_c.b, 0.30)))

	# 6 layered wind-blade arcs with specular crests
	for wi: int in range(6):
		var wt: float = float(wi) / 5.0
		var wy: float = lerpf(-s * 0.66, s * 0.62, wt)
		var wx: float = sin(wt * PI * 1.65 - 0.35) * s * 0.18
		var wrad: float = lerpf(s * 0.86, s * 0.24, wt)
		var wc: Vector2 = c + Vector2(wx, wy)
		var thk: float = _sw(5.6 - float(wi) * 0.55, u)
		draw_arc(wc + Vector2(0.0, _sw(2.2, u)), wrad, -0.32, PI + 0.48, 16, _c(Color(0.02, 0.12, 0.10, 0.65)), thk, true)
		draw_arc(wc, wrad, -0.32, PI + 0.48, 16, _c(mid_c.lightened(0.14)), thk * 0.85, true)
		draw_arc(wc + Vector2(0.0, -_sw(1.6, u)), wrad * 0.93, -0.06, PI + 0.16, 14, _c(spec_c), maxf(0.85, thk * 0.38), true)

	# 6 veined emerald rune-leaves & air-crescents swirling around vortex
	var leaf_specs: Array[Array] = [
		[-0.78, -0.32, -0.58, 1.0, true],
		[0.80, -0.40, 0.52, 0.95, true],
		[-0.66, 0.34, 0.74, 0.92, true],
		[0.70, 0.26, -0.44, 0.90, true],
		[-0.38, -0.82, 0.22, 0.78, false],
		[0.46, 0.66, -0.65, 0.80, false],
	]
	for lf: Array in leaf_specs:
		var lp: Vector2 = c + Vector2(float(lf[0]) * s, float(lf[1]) * s)
		var la: float = float(lf[2])
		var lsc: float = float(lf[3])
		var is_leaf: bool = bool(lf[4])
		var ld: Vector2 = Vector2(cos(la), sin(la)) * (s * 0.21 * lsc)
		var ln: Vector2 = Vector2(-ld.y, ld.x) * 0.48
		if is_leaf:
			var leaf_pts: PackedVector2Array = PackedVector2Array([
				lp - ld,
				lp - ld * 0.25 + ln,
				lp + ld,
				lp - ld * 0.25 - ln,
			])
			CcDraw.draw_grad_poly(self, leaf_pts, _c(spec_c), _c(mid_c.darkened(0.18)))
			draw_polyline(CcDraw.close_polyline(leaf_pts), _c(Color("#052E16")), _sw(1.1, u), true)
			draw_line(lp - ld * 0.80, lp + ld * 0.82, _c(spec_c), _sw(1.15, u), true)
			if lod >= 1:
				draw_line(lp - ld * 0.10, lp + ld * 0.28 + ln * 0.58, _c(spec_c), _sw(0.85, u), true)
				draw_line(lp - ld * 0.10, lp + ld * 0.28 - ln * 0.58, _c(spec_c), _sw(0.85, u), true)
		else:
			draw_arc(lp, s * 0.17 * lsc, la - 1.1, la + 1.1, 10, _c(spec_c), _sw(2.1, u), true)


func _draw_spell_fire(c: Vector2, s: float, u: float, lod: int, pal: Dictionary) -> void:
	var mid_c: Color = pal["mid"] as Color
	var lit_c: Color = pal["lit"] as Color
	var spec_c: Color = pal["spec"] as Color
	var sec_c: Color = pal["sec_mid"] as Color
	var dark_c: Color = pal["dark"] as Color

	# 1. 3-Layer Roaring Spiral Flame Plume sweeping diagonally up-right
	var outer_plume: PackedVector2Array = PackedVector2Array([
		c + Vector2(-s * 0.58, s * 0.46),
		c + Vector2(-s * 0.68, -s * 0.08),
		c + Vector2(-s * 0.22, -s * 0.56),
		c + Vector2(s * 0.48, -s * 1.02),
		c + Vector2(s * 0.62, -s * 0.62),
		c + Vector2(s * 0.96, -s * 0.72),
		c + Vector2(s * 0.68, -s * 0.16),
		c + Vector2(s * 0.34, s * 0.48),
	])
	CcDraw.draw_grad_poly(self, outer_plume, _c(sec_c), _c(mid_c.lightened(0.15)))

	var mid_plume: PackedVector2Array = PackedVector2Array([
		c + Vector2(-s * 0.44, s * 0.40),
		c + Vector2(-s * 0.48, -s * 0.06),
		c + Vector2(s * 0.02, -s * 0.48),
		c + Vector2(s * 0.54, -s * 0.84),
		c + Vector2(s * 0.72, -s * 0.44),
		c + Vector2(s * 0.44, -s * 0.02),
		c + Vector2(s * 0.22, s * 0.42),
	])
	CcDraw.draw_grad_poly(self, mid_plume, _c(mid_c), _c(lit_c))

	var inner_plume: PackedVector2Array = PackedVector2Array([
		c + Vector2(-s * 0.30, s * 0.34),
		c + Vector2(-s * 0.30, -s * 0.02),
		c + Vector2(s * 0.36, -s * 0.60),
		c + Vector2(s * 0.46, -s * 0.24),
		c + Vector2(s * 0.12, s * 0.32),
	])
	CcDraw.draw_grad_poly(self, inner_plume, _c(lit_c), _c(spec_c))

	# 2. Supersonic Bow-Shock Compression Crescent ahead of plunging meteor
	var mc: Vector2 = c + Vector2(-s * 0.16, s * 0.20)
	var shock_dir: Vector2 = Vector2(-0.74, 0.67).normalized()
	var bow_c: Vector2 = mc + shock_dir * (s * 0.12)
	draw_arc(bow_c, s * 0.62, PI * 0.46, PI * 1.08, 16, _c(Color(mid_c.r, mid_c.g, mid_c.b, 0.52)), _sw(5.2, u), true)
	draw_arc(bow_c, s * 0.59, PI * 0.50, PI * 1.04, 14, _c(spec_c), _sw(2.4, u), true)

	# 3. 5-Facet Craggy Volcanic Meteor Boulder Split by Incandescent Magma Cracks
	var mr: float = s * 0.48
	var rock_rim: PackedVector2Array = PackedVector2Array([
		mc + Vector2(-mr * 0.22, -mr * 0.96), # 0 top
		mc + Vector2(mr * 0.58, -mr * 0.80),  # 1 top-right
		mc + Vector2(mr * 0.98, -mr * 0.16),  # 2 right
		mc + Vector2(mr * 0.76, mr * 0.62),   # 3 bot-right
		mc + Vector2(mr * 0.08, mr * 0.98),   # 4 bot
		mc + Vector2(-mr * 0.68, mr * 0.82),  # 5 bot-left (leading)
		mc + Vector2(-mr * 0.98, mr * 0.14),  # 6 left
		mc + Vector2(-mr * 0.80, -mr * 0.58), # 7 top-left
	])
	draw_colored_polygon(CcDraw.shift_poly(rock_rim, Vector2(0.0, _sw(3.0, u))), _c(Color(0.0, 0.0, 0.0, 0.62)))

	var hub_a: Vector2 = mc + Vector2(-mr * 0.18, -mr * 0.16)
	var hub_b: Vector2 = mc + Vector2(mr * 0.24, mr * 0.18)
	var basalt_top_l: Color = dark_c.darkened(0.25).lerp(mid_c, 0.22)
	var basalt_top_r: Color = dark_c.lerp(lit_c, 0.34)
	var basalt_right: Color = dark_c.darkened(0.45)
	var basalt_bot: Color = dark_c.darkened(0.62)
	var basalt_front: Color = dark_c.darkened(0.18).lerp(sec_c, 0.32)

	# 5 distinct craggy rock facets
	draw_colored_polygon(PackedVector2Array([rock_rim[7], rock_rim[0], hub_a, rock_rim[6]]), _c(basalt_top_l))
	draw_colored_polygon(PackedVector2Array([rock_rim[0], rock_rim[1], rock_rim[2], hub_b, hub_a]), _c(basalt_top_r))
	draw_colored_polygon(PackedVector2Array([rock_rim[2], rock_rim[3], rock_rim[4], hub_b]), _c(basalt_right))
	draw_colored_polygon(PackedVector2Array([rock_rim[4], rock_rim[5], hub_a, hub_b]), _c(basalt_bot))
	draw_colored_polygon(PackedVector2Array([rock_rim[5], rock_rim[6], hub_a]), _c(basalt_front))

	# Incandescent branching magma cracks splitting the 5 volcanic facets
	var magma_cracks: Array[PackedVector2Array] = [
		PackedVector2Array([rock_rim[5] * 0.85 + mc * 0.15, hub_a, hub_b, rock_rim[1] * 0.82 + mc * 0.18]),
		PackedVector2Array([rock_rim[7] * 0.78 + mc * 0.22, hub_a, mc + Vector2(-mr * 0.56, mr * 0.24)]),
		PackedVector2Array([hub_b, mc + Vector2(mr * 0.32, mr * 0.66)]),
	]
	for crk: PackedVector2Array in magma_cracks:
		draw_polyline(crk, _c(sec_c), _sw(3.8, u), true)
		draw_polyline(crk, _c(lit_c), _sw(2.2, u), true)
		draw_polyline(crk, _c(spec_c), _sw(1.1, u), true)
	draw_circle(hub_a, mr * 0.15, _c(spec_c))
	draw_circle(hub_b, mr * 0.11, _c(lit_c))
	draw_polyline(CcDraw.close_polyline(rock_rim), _c(Color("#090406")), _sw(1.8, u), true)

	# 4. 8 Streaking Ember Sparks / Molten Slag Shards
	var embers: Array[Array] = [
		[-0.78, -0.34, 0.13], [-0.52, -0.78, 0.11], [0.14, -0.88, 0.12], [0.78, -0.84, 0.14],
		[0.84, -0.08, 0.11], [0.64, 0.46, 0.13], [0.22, 0.78, 0.10], [-0.74, 0.68, 0.12],
	]
	var streak_vec: Vector2 = Vector2(0.72, -0.69) * (s * 0.22)
	for em: Array in embers:
		var ep: Vector2 = c + Vector2(float(em[0]) * s, float(em[1]) * s)
		var er: float = float(em[2]) * s
		if lod >= 1:
			draw_line(ep, ep + streak_vec, _c(Color(mid_c.r, mid_c.g, mid_c.b, 0.65)), _sw(1.8, u), true)
		_draw_spark_diamond(ep, er, -0.78, spec_c, mid_c, u, lod)


func _draw_spell_lightning(c: Vector2, s: float, u: float, lod: int, pal: Dictionary) -> void:
	var mid_c: Color = pal["mid"] as Color
	var lit_c: Color = pal["lit"] as Color
	var spec_c: Color = pal["spec"] as Color
	var sec_c: Color = pal["sec_mid"] as Color
	var dark_c: Color = pal["dark"] as Color

	# 1. Brooding Violet-Lit Upper Stormcloud Anvil
	var anvil_y: float = c.y - s * 0.74
	var cloud_lobes: Array[Array] = [
		[-0.62, -0.06, 0.36], [-0.24, -0.14, 0.44], [0.22, -0.12, 0.42], [0.64, -0.04, 0.34],
	]
	for cl: Array in cloud_lobes:
		var cc_p: Vector2 = Vector2(c.x + float(cl[0]) * s, anvil_y + float(cl[1]) * s)
		var cr_l: float = float(cl[2]) * s
		draw_circle(cc_p + Vector2(0.0, s * 0.06), cr_l, _c(Color(0.18, 0.10, 0.38, 0.85).lerp(dark_c, 0.45)))
		draw_circle(cc_p, cr_l * 0.92, _c(Color("#130D2E").lerp(dark_c.darkened(0.4), 0.4)))
		draw_arc(cc_p + Vector2(0.0, cr_l * 0.16), cr_l * 0.86, 0.18, PI - 0.18, 12, _c(Color(0.68, 0.48, 0.98, 0.72).lerp(lit_c, 0.45)), _sw(2.1, u), true)

	# 2. Perspective Ground Fulgurite Plasma Crater
	var crater_c: Vector2 = c + Vector2(-s * 0.10, s * 0.76)
	var cr_outer: PackedVector2Array = PackedVector2Array()
	var cr_inner: PackedVector2Array = PackedVector2Array()
	for ci: int in range(18):
		var ca: float = float(ci) * (TAU / 18.0)
		cr_outer.append(crater_c + Vector2(cos(ca) * s * 0.66, sin(ca) * s * 0.20))
		cr_inner.append(crater_c + Vector2(cos(ca) * s * 0.36, sin(ca) * s * 0.11))
	draw_colored_polygon(cr_outer, _c(Color(dark_c.r, dark_c.g, dark_c.b, 0.68)))
	draw_polyline(CcDraw.close_polyline(cr_outer), _c(mid_c), _sw(2.4, u), true)
	draw_colored_polygon(cr_inner, _c(Color(spec_c.r, spec_c.g, spec_c.b, 0.85)))
	draw_polyline(CcDraw.close_polyline(cr_inner), _c(sec_c), _sw(1.8, u), true)

	# 3. 3-Pass Sky-Shattering Main Thunderbolt + 3 Jagged Fork Branches
	var bolt_poly: PackedVector2Array = PackedVector2Array([
		c + Vector2(s * 0.16, -s * 0.86),
		c + Vector2(s * 0.38, -s * 0.86),
		c + Vector2(-s * 0.04, -s * 0.18),
		c + Vector2(s * 0.34, -s * 0.18),
		c + Vector2(-s * 0.12, s * 0.78),
		c + Vector2(-s * 0.02, s * 0.04),
		c + Vector2(-s * 0.38, s * 0.04),
	])
	var bolt_spine: PackedVector2Array = PackedVector2Array([
		c + Vector2(s * 0.27, -s * 0.84),
		c + Vector2(-s * 0.18, -s * 0.08),
		c + Vector2(s * 0.14, -s * 0.08),
		c + Vector2(-s * 0.12, s * 0.76),
	])

	# 3 jagged fork branches splitting off the main trunk
	var forks: Array[PackedVector2Array] = [
		PackedVector2Array([c + Vector2(s * 0.06, -s * 0.48), c + Vector2(-s * 0.46, -s * 0.34), c + Vector2(-s * 0.76, -s * 0.44)]),
		PackedVector2Array([c + Vector2(s * 0.18, -s * 0.16), c + Vector2(s * 0.60, s * 0.04), c + Vector2(s * 0.82, -s * 0.04)]),
		PackedVector2Array([c + Vector2(-s * 0.06, s * 0.30), c + Vector2(-s * 0.52, s * 0.42), c + Vector2(-s * 0.72, s * 0.62)]),
	]
	for fk: PackedVector2Array in forks:
		draw_polyline(fk, _c(Color(mid_c.r, mid_c.g, mid_c.b, 0.46)), _sw(6.0, u), true)
		draw_polyline(fk, _c(sec_c), _sw(2.6, u), true)
		draw_polyline(fk, _c(spec_c), _sw(1.2, u), true)

	# Pass 1: Outer electric sapphire-violet bloom & drop shadow
	draw_colored_polygon(CcDraw.shift_poly(bolt_poly, Vector2(0.0, _sw(3.2, u))), _c(Color(0.10, 0.24, 0.78, 0.62)))
	draw_polyline(CcDraw.close_polyline(bolt_poly), _c(Color(mid_c.r, mid_c.g, mid_c.b, 0.48)), _sw(6.5, u), true)
	# Pass 2: Vivid plasma gradient body + golden electric rim
	CcDraw.draw_grad_poly(self, bolt_poly, _c(spec_c), _c(mid_c))
	draw_polyline(CcDraw.close_polyline(bolt_poly), _c(sec_c), _sw(1.9, u), true)
	# Pass 3: Razor incandescent white-hot inner core
	draw_polyline(bolt_spine, _c(Color("#FFFFFF")), _sw(2.4, u), true)

	# 4. 7 Electric Arc Sparks
	var sparks: Array[Vector2] = [
		Vector2(-0.74, -0.14), Vector2(0.72, -0.52), Vector2(0.76, 0.32),
		Vector2(-0.68, 0.20), Vector2(0.48, 0.66), Vector2(-0.56, 0.80), Vector2(0.24, 0.84),
	]
	for si: int in range(sparks.size()):
		var sp_p: Vector2 = c + sparks[si] * s
		_draw_spark_diamond(sp_p, s * (0.11 if si % 2 == 0 else 0.085), float(si) * 0.55, spec_c, sec_c if si % 2 == 0 else mid_c, u, lod)


func _draw_glacial_spire(center: Vector2, w_half: float, h_top: float, h_bot: float, u: float, lod: int, pal: Dictionary) -> void:
	var lit_c: Color = pal["lit"] as Color
	var mid_c: Color = pal["mid"] as Color
	var dark_c: Color = pal["dark"] as Color
	var spec_c: Color = pal["spec"] as Color

	var apex: Vector2 = center + Vector2(0.0, -h_top)
	var ul: Vector2 = center + Vector2(-w_half, -h_top * 0.22)
	var ll: Vector2 = center + Vector2(-w_half * 0.80, h_bot * 0.68)
	var bot: Vector2 = center + Vector2(0.0, h_bot)
	var lr: Vector2 = center + Vector2(w_half * 0.80, h_bot * 0.68)
	var ur: Vector2 = center + Vector2(w_half, -h_top * 0.22)
	var ridge_mid: Vector2 = center + Vector2(-w_half * 0.06, -h_top * 0.14)
	var ridge_bot: Vector2 = center + Vector2(-w_half * 0.04, h_bot * 0.56)

	var outline: PackedVector2Array = PackedVector2Array([apex, ur, lr, bot, ll, ul])
	draw_colored_polygon(CcDraw.shift_poly(outline, Vector2(0.0, _sw(2.5, u))), _c(Color(0.0, 0.0, 0.0, 0.48)))

	# Left lit cyan facet
	CcDraw.draw_grad_poly(self, PackedVector2Array([apex, ridge_mid, ridge_bot, ll, ul]), _c(spec_c), _c(lit_c))
	# Right deep cerulean refraction facet
	CcDraw.draw_grad_poly(self, PackedVector2Array([apex, ur, lr, ridge_bot, ridge_mid]), _c(mid_c), _c(dark_c))
	# Dark shadow base
	draw_colored_polygon(PackedVector2Array([ll, ridge_bot, lr, bot]), _c(dark_c.darkened(0.42)))

	# White razor ridge + crystal bevel lines
	draw_line(apex, ridge_bot, _c(Color("#FFFFFF")), _sw(1.8, u), true)
	draw_line(apex, ul, _c(Color("#FFFFFF")), _sw(1.4, u), true)
	if lod >= 1:
		draw_line(ul, ridge_mid, _c(Color(1.0, 1.0, 1.0, 0.65)), _sw(1.1, u), true)
		draw_line(ridge_mid, ur, _c(Color(spec_c.r, spec_c.g, spec_c.b, 0.45)), _sw(1.0, u), true)
	draw_polyline(CcDraw.close_polyline(outline), _c(Color("#062338")), _sw(1.5, u), true)


func _draw_spell_ice(c: Vector2, s: float, u: float, lod: int, pal: Dictionary) -> void:
	var lit_c: Color = pal["lit"] as Color
	var mid_c: Color = pal["mid"] as Color
	var spec_c: Color = pal["spec"] as Color

	# 1. 8-Point Frost Nova Crystal Star behind glacial cluster
	var star_c: Vector2 = c + Vector2(0.0, -s * 0.06)
	var nova_pts: PackedVector2Array = PackedVector2Array()
	for ni: int in range(16):
		var na: float = -PI * 0.5 + float(ni) * (TAU / 16.0)
		var nr: float = (s * 1.04 if ni % 4 == 0 else (s * 0.82 if ni % 2 == 0 else s * 0.34))
		nova_pts.append(star_c + Vector2(cos(na), sin(na)) * nr)
	draw_colored_polygon(nova_pts, _c(Color(lit_c.r, lit_c.g, lit_c.b, 0.34)))
	draw_polyline(CcDraw.close_polyline(nova_pts), _c(Color(spec_c.r, spec_c.g, spec_c.b, 0.62)), _sw(1.3, u), true)

	# 2. 5 Clustered Hexagonal 3D Glacial Spires (back-to-front depth order)
	_draw_glacial_spire(c + Vector2(-s * 0.62, s * 0.16), s * 0.21, s * 0.56, s * 0.48, u, lod, pal)
	_draw_glacial_spire(c + Vector2(s * 0.62, s * 0.18), s * 0.21, s * 0.54, s * 0.46, u, lod, pal)
	_draw_glacial_spire(c + Vector2(-s * 0.34, s * 0.08), s * 0.26, s * 0.76, s * 0.60, u, lod, pal)
	_draw_glacial_spire(c + Vector2(s * 0.34, s * 0.10), s * 0.26, s * 0.74, s * 0.58, u, lod, pal)
	_draw_glacial_spire(c + Vector2(0.0, s * 0.02), s * 0.34, s * 0.98, s * 0.74, u, lod, pal)

	# 3. Frost Mist Collar wrapping the base of the glacial cluster
	var mist_y: float = c.y + s * 0.68
	for m_item: Array in [[-0.52, 0.04, 0.24], [-0.22, 0.08, 0.30], [0.18, 0.08, 0.30], [0.50, 0.04, 0.24], [0.0, 0.10, 0.34]]:
		var mp: Vector2 = Vector2(c.x + float(m_item[0]) * s, mist_y + float(m_item[1]) * s)
		var mr: float = float(m_item[2]) * s
		draw_circle(mp, mr, _c(Color(lit_c.r, lit_c.g, lit_c.b, 0.28)))
		draw_circle(mp + Vector2(0.0, -mr * 0.15), mr * 0.72, _c(Color(spec_c.r, spec_c.g, spec_c.b, 0.42)))

	# 4. 6 Airborne Diamond Ice Splinters
	var splinters: Array[Array] = [
		[-0.78, -0.44, -0.35], [0.78, -0.42, 0.38], [-0.46, -0.78, -0.18],
		[0.48, -0.76, 0.22], [-0.82, 0.38, 0.45], [0.82, 0.36, -0.45],
	]
	for sp_item: Array in splinters:
		var sp_p: Vector2 = c + Vector2(float(sp_item[0]) * s, float(sp_item[1]) * s)
		_draw_spark_diamond(sp_p, s * 0.11, float(sp_item[2]), Color("#FFFFFF"), mid_c, u, lod)


func _draw_spell_heal(c: Vector2, s: float, u: float, lod: int, pal: Dictionary) -> void:
	var mid_c: Color = pal["mid"] as Color
	var lit_c: Color = pal["lit"] as Color
	var dark_c: Color = pal["dark"] as Color
	var spec_c: Color = pal["spec"] as Color
	var gold_mid: Color = pal["sec_mid"] as Color
	var gold_lit: Color = pal["sec_lit"] as Color
	var gold_dark: Color = pal["sec_dark"] as Color

	# 1. Rising Light Ribbons behind cross
	for rx_f: float in [-0.46, 0.0, 0.46]:
		var rx: float = c.x + rx_f * s
		var rw: float = s * (0.14 if absf(rx_f) < 0.1 else 0.08)
		var rib: PackedVector2Array = PackedVector2Array([
			Vector2(rx - rw, c.y - s * 0.96),
			Vector2(rx + rw, c.y - s * 0.96),
			Vector2(rx + rw * 1.4, c.y + s * 0.92),
			Vector2(rx - rw * 1.4, c.y + s * 0.92),
		])
		CcDraw.draw_grad_poly(self, rib, _c(Color(spec_c.r, spec_c.g, spec_c.b, 0.04)), _c(Color(lit_c.r, lit_c.g, lit_c.b, 0.26)))

	# 2. Golden Laurel Halo
	draw_arc(c, s * 0.88, -PI * 0.88, -PI * 0.12, 20, _c(Color(gold_lit.r, gold_lit.g, gold_lit.b, 0.78)), _sw(2.6, u), true)
	if lod >= 1:
		for side_l: float in [-1.0, 1.0]:
			for li: int in range(3):
				var la: float = -PI * 0.5 + side_l * (0.34 + float(li) * 0.24)
				var lc: Vector2 = c + Vector2(cos(la), sin(la)) * (s * 0.88)
				var tang: Vector2 = Vector2(-sin(la), cos(la)) * side_l * (s * 0.13)
				var nrm: Vector2 = Vector2(cos(la), sin(la)) * (s * 0.055)
				var laurel: PackedVector2Array = PackedVector2Array([lc - tang, lc + nrm, lc + tang, lc - nrm])
				draw_colored_polygon(laurel, _c(gold_lit))

	# 3. Twin 4-Feather Sculpted Valkyrie Wings
	for side_s: float in [-1.0, 1.0]:
		for f_idx: int in range(4):
			var ft: float = float(f_idx) / 3.0
			var wy: float = (-0.34 + ft * 0.64) * s
			var wx: float = (1.02 - ft * 0.24) * s * side_s
			var wing_pts: PackedVector2Array = PackedVector2Array([
				c + Vector2(side_s * s * 0.24, wy + s * 0.04),
				c + Vector2(wx * 0.62, wy - s * (0.26 - ft * 0.05)),
				c + Vector2(wx, wy - s * (0.20 - ft * 0.08)),
				c + Vector2(wx * 0.82, wy + s * 0.08),
				c + Vector2(side_s * s * 0.28, wy + s * 0.18),
			])
			draw_colored_polygon(CcDraw.shift_poly(wing_pts, Vector2(0.0, _sw(2.0, u))), _c(Color(0, 0, 0, 0.42)))
			CcDraw.draw_grad_poly(self, wing_pts, _c(Color("#FFFBEB").lerp(gold_lit, 0.35)), _c(gold_dark.lightened(0.15)))
			draw_line(wing_pts[0], wing_pts[2], _c(Color("#FFFFFF")), _sw(1.1, u), true)
			draw_polyline(CcDraw.close_polyline(wing_pts), _c(Color("#3B1806")), _sw(1.2, u), true)

	# 4. 3D Gold-Cased & Jade-Beveled Sanctuary Cross
	var cw: float = s * 0.31
	var cl: float = s * 0.80
	var cross_pts: PackedVector2Array = PackedVector2Array([
		c + Vector2(-cw, -cl), c + Vector2(cw, -cl),
		c + Vector2(cw, -cw), c + Vector2(cl, -cw),
		c + Vector2(cl, cw), c + Vector2(cw, cw),
		c + Vector2(cw, cl), c + Vector2(-cw, cl),
		c + Vector2(-cw, cw), c + Vector2(-cl, cw),
		c + Vector2(-cl, -cw), c + Vector2(-cw, -cw),
	])
	draw_colored_polygon(CcDraw.shift_poly(cross_pts, Vector2(0.0, _sw(3.2, u))), _c(Color(0, 0, 0, 0.56)))
	CcDraw.draw_grad_poly(self, cross_pts, _c(gold_lit), _c(gold_dark))

	var jade_outer: PackedVector2Array = PackedVector2Array()
	var jade_inner: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in cross_pts:
		jade_outer.append(c + (p - c) * 0.85)
		jade_inner.append(c + (p - c) * 0.66)
	CcDraw.draw_grad_poly(self, jade_outer, _c(lit_c), _c(dark_c))
	CcDraw.draw_grad_poly(self, jade_inner, _c(spec_c), _c(mid_c))
	if lod >= 1:
		for bi: int in range(cross_pts.size()):
			draw_line(jade_outer[bi], jade_inner[bi], _c(Color(1.0, 1.0, 1.0, 0.45)), _sw(1.0, u), true)
	draw_polyline(CcDraw.close_polyline(jade_outer), _c(Color("#052E16")), _sw(1.2, u), true)
	draw_polyline(CcDraw.close_polyline(cross_pts), _c(Color("#271505")), _sw(1.8, u), true)

	# 5. Central 8-Facet Emerald Heart Jewel
	var hr: float = s * 0.27
	var heart_outer: PackedVector2Array = PackedVector2Array([
		c + Vector2(0.0, -hr * 0.44),
		c + Vector2(hr * 0.48, -hr * 0.88),
		c + Vector2(hr * 0.98, -hr * 0.42),
		c + Vector2(hr * 0.88, hr * 0.22),
		c + Vector2(0.0, hr * 0.98),
		c + Vector2(-hr * 0.88, hr * 0.22),
		c + Vector2(-hr * 0.98, -hr * 0.42),
		c + Vector2(-hr * 0.48, -hr * 0.88),
	])
	var heart_table: PackedVector2Array = PackedVector2Array()
	for hp: Vector2 in heart_outer:
		heart_table.append(c + (hp - c) * 0.56)
	var facet_cols: Array[Color] = [
		spec_c, lit_c, mid_c, dark_c,
		dark_c.darkened(0.22), mid_c.darkened(0.12), lit_c.lightened(0.12), spec_c,
	]
	for fi: int in range(8):
		var nfi: int = (fi + 1) % 8
		draw_colored_polygon(
			PackedVector2Array([heart_outer[fi], heart_outer[nfi], heart_table[nfi], heart_table[fi]]),
			_c(facet_cols[fi]),
		)
	CcDraw.draw_grad_poly(self, heart_table, _c(lit_c.lightened(0.25)), _c(mid_c.darkened(0.15)))
	draw_colored_polygon(PackedVector2Array([heart_table[6], heart_table[7], heart_table[0], c]), _c(Color(1.0, 1.0, 1.0, 0.52)))
	draw_polyline(CcDraw.close_polyline(heart_outer), _c(gold_lit), _sw(1.5, u), true)

	# 6. 6 Floating Sanctuary Sparkles
	var sparkles: Array[Vector2] = [
		Vector2(-0.66, -0.68), Vector2(0.66, -0.68),
		Vector2(-0.84, 0.28), Vector2(0.84, 0.28),
		Vector2(-0.56, 0.74), Vector2(0.56, 0.74),
	]
	for sp_off: Vector2 in sparkles:
		_draw_spark_diamond(c + sp_off * s, s * 0.115, 0.0, Color("#FFFFFF"), gold_mid, u, lod)


func _draw_spell_shield(c: Vector2, s: float, u: float, lod: int, pal: Dictionary) -> void:
	var mid_c: Color = pal["mid"] as Color
	var lit_c: Color = pal["lit"] as Color
	var dark_c: Color = pal["dark"] as Color
	var spec_c: Color = pal["spec"] as Color
	var gold_mid: Color = pal["sec_mid"] as Color
	var gold_lit: Color = pal["sec_lit"] as Color
	var gold_dark: Color = pal["sec_dark"] as Color

	# 1. Hexagonal Forcefield Dome behind shield
	var dome_pts: PackedVector2Array = PackedVector2Array()
	for di: int in range(8):
		var da: float = -PI * 0.5 + float(di) * (TAU / 8.0)
		dome_pts.append(c + Vector2(cos(da) * s * 1.02, sin(da) * s * 0.98))
	draw_colored_polygon(dome_pts, _c(Color(lit_c.r, lit_c.g, lit_c.b, 0.14)))
	draw_polyline(CcDraw.close_polyline(dome_pts), _c(Color(lit_c.r, lit_c.g, lit_c.b, 0.52)), _sw(1.8, u), true)

	# 2. Golden Eagle-Wing Shoulder Filigree
	for side_w: float in [-1.0, 1.0]:
		for pi: int in range(2):
			var lift: float = float(pi) * 0.18 * s
			var e_wing: PackedVector2Array = PackedVector2Array([
				c + Vector2(side_w * s * 0.48, -s * 0.52 + lift),
				c + Vector2(side_w * s * (1.04 - float(pi) * 0.10), -s * 0.88 + lift * 1.2),
				c + Vector2(side_w * s * (0.94 - float(pi) * 0.08), -s * 0.42 + lift),
				c + Vector2(side_w * s * 0.56, -s * 0.20 + lift),
			])
			CcDraw.draw_grad_poly(self, e_wing, _c(gold_lit), _c(gold_dark))
			draw_polyline(CcDraw.close_polyline(e_wing), _c(Color("#271505")), _sw(1.3, u), true)

	# 3. 3D Royal Aegis Heater Shield (Forged Gold Rim + Split-Shaded Sapphire Armor Face)
	var sh: PackedVector2Array = PackedVector2Array([
		c + Vector2(-s * 0.76, -s * 0.68), # 0 top-left
		c + Vector2(0.0, -s * 0.86),       # 1 top-apex
		c + Vector2(s * 0.76, -s * 0.68),  # 2 top-right
		c + Vector2(s * 0.72, -s * 0.06),  # 3 mid-right
		c + Vector2(s * 0.54, s * 0.44),   # 4 low-right
		c + Vector2(0.0, s * 0.94),        # 5 bottom-tip
		c + Vector2(-s * 0.54, s * 0.44),  # 6 low-left
		c + Vector2(-s * 0.72, -s * 0.06), # 7 mid-left
	])
	draw_colored_polygon(CcDraw.shift_poly(sh, Vector2(0.0, _sw(3.4, u))), _c(Color(0, 0, 0, 0.58)))
	CcDraw.draw_grad_poly(self, sh, _c(gold_lit), _c(gold_dark))

	var s_in: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in sh:
		s_in.append(c + (p - c) * 0.80)

	# Split-shaded sapphire armor face (left sunlit azure half vs right deep imperial sapphire half)
	var left_face: PackedVector2Array = PackedVector2Array([s_in[1], s_in[5], s_in[6], s_in[7], s_in[0]])
	var right_face: PackedVector2Array = PackedVector2Array([s_in[1], s_in[2], s_in[3], s_in[4], s_in[5]])
	CcDraw.draw_grad_poly(self, left_face, _c(lit_c), _c(mid_c))
	CcDraw.draw_grad_poly(self, right_face, _c(mid_c.darkened(0.10)), _c(dark_c.darkened(0.25)))
	draw_line(s_in[1], s_in[5], _c(Color(spec_c.r, spec_c.g, spec_c.b, 0.55)), _sw(1.5, u), true)
	draw_polyline(CcDraw.close_polyline(s_in), _c(Color("#090D1E")), _sw(1.3, u), true)

	# Tessellated Hex-Honeycomb Barrier Lattice etched across sapphire face
	if lod >= 1:
		var hex_offsets: Array[Vector2] = [
			Vector2(0.0, -0.34), Vector2(-0.26, -0.08), Vector2(0.26, -0.08),
			Vector2(-0.20, 0.24), Vector2(0.20, 0.24),
		]
		for hc_off: Vector2 in hex_offsets:
			var hc: Vector2 = c + hc_off * s
			var h_poly: PackedVector2Array = PackedVector2Array()
			for hi: int in range(6):
				var ha: float = -PI * 0.5 + float(hi) * (TAU / 6.0)
				h_poly.append(hc + Vector2(cos(ha), sin(ha)) * (s * 0.17))
			draw_polyline(CcDraw.close_polyline(h_poly), _c(Color(spec_c.r, spec_c.g, spec_c.b, 0.42)), _sw(1.15, u), true)

	# 8 Forged Gold Rivets around gold rim
	var riv_rad: float = maxf(1.2, s * 0.048)
	for rv_pt: Vector2 in sh:
		var rp: Vector2 = c + (rv_pt - c) * 0.90
		draw_circle(rp + Vector2(0.0, _sw(0.8, u)), riv_rad, _c(Color(0, 0, 0, 0.50)))
		draw_circle(rp, riv_rad, _c(gold_lit))
		if lod >= 1:
			draw_arc(rp, riv_rad, 0.0, TAU, 8, _c(Color("#271505")), _sw(0.9, u))

	# Central Faceted Solar-Diamond Boss
	var br: float = s * 0.27
	var boss_bezel: PackedVector2Array = PackedVector2Array([
		c + Vector2(0.0, -br * 1.28),
		c + Vector2(br * 0.98, 0.0),
		c + Vector2(0.0, br * 1.28),
		c + Vector2(-br * 0.98, 0.0),
	])
	draw_colored_polygon(boss_bezel, _c(gold_dark))
	var boss_pts: PackedVector2Array = PackedVector2Array([
		c + Vector2(0.0, -br * 1.06),
		c + Vector2(br * 0.80, 0.0),
		c + Vector2(0.0, br * 1.06),
		c + Vector2(-br * 0.80, 0.0),
	])
	draw_colored_polygon(PackedVector2Array([c, boss_pts[3], boss_pts[0]]), _c(Color("#FFFFFF")))
	draw_colored_polygon(PackedVector2Array([c, boss_pts[0], boss_pts[1]]), _c(gold_lit))
	draw_colored_polygon(PackedVector2Array([c, boss_pts[1], boss_pts[2]]), _c(gold_dark))
	draw_colored_polygon(PackedVector2Array([c, boss_pts[2], boss_pts[3]]), _c(gold_mid))
	draw_polyline(CcDraw.close_polyline(boss_bezel), _c(Color("#271505")), _sw(1.4, u), true)
	draw_polyline(CcDraw.close_polyline(sh), _c(Color("#271505")), _sw(1.9, u), true)

	# 4. 6 Deflected Impact Sparks ricocheting off the barrier
	var defl_sparks: Array[Array] = [
		[-0.88, -0.34, -0.6], [0.88, -0.34, 0.6],
		[-0.86, 0.24, 0.5], [0.86, 0.24, -0.5],
		[-0.46, 0.82, 0.9], [0.46, 0.82, -0.9],
	]
	for ds: Array in defl_sparks:
		var dp: Vector2 = c + Vector2(float(ds[0]) * s, float(ds[1]) * s)
		_draw_spark_diamond(dp, s * 0.105, float(ds[2]), Color("#FFFFFF"), gold_mid, u, lod)


func _draw_spell_weaken(c: Vector2, s: float, u: float, lod: int, pal: Dictionary) -> void:
	var mid_c: Color = pal["mid"] as Color
	var lit_c: Color = pal["lit"] as Color
	var dark_c: Color = pal["dark"] as Color
	var spec_c: Color = pal["spec"] as Color
	var crim_mid: Color = pal["sec_mid"] as Color
	var crim_lit: Color = pal["sec_lit"] as Color
	var crim_dark: Color = pal["sec_dark"] as Color

	# 1. Swirling Void-Amethyst Vortex Core
	draw_circle(c, s * 0.64, _c(Color(0.05, 0.01, 0.10, 0.62)))
	for vi: int in range(4):
		var va: float = float(vi) * (PI * 0.5) + 0.4
		draw_arc(c, s * 0.54, va, va + 1.15, 12, _c(Color(mid_c.r, mid_c.g, mid_c.b, 0.55)), _sw(3.2, u), true)

	# 2. Shattered 3-Piece Sundered Crimson Broadsword
	# Piece 1: Upper pommel, crossguard & fractured upper blade stump
	var hilt_c: Vector2 = c + Vector2(-s * 0.05, -s * 0.68)
	draw_line(hilt_c + Vector2(0.0, -s * 0.22), hilt_c, _c(Color("#78350F")), _sw(4.2, u), true)
	draw_circle(hilt_c + Vector2(0.0, -s * 0.24), s * 0.08, _c(crim_lit))
	var guard: PackedVector2Array = PackedVector2Array([
		hilt_c + Vector2(-s * 0.34, -s * 0.04),
		hilt_c + Vector2(s * 0.34, -s * 0.01),
		hilt_c + Vector2(s * 0.28, s * 0.08),
		hilt_c + Vector2(-s * 0.28, s * 0.05),
	])
	CcDraw.draw_grad_poly(self, guard, _c(Color("#FDE047")), _c(Color("#78350F")))
	draw_polyline(CcDraw.close_polyline(guard), _c(Color("#09070F")), _sw(1.3, u), true)

	var blade_top: PackedVector2Array = PackedVector2Array([
		hilt_c + Vector2(-s * 0.16, s * 0.06),
		hilt_c + Vector2(s * 0.16, s * 0.08),
		hilt_c + Vector2(s * 0.14, s * 0.38),
		hilt_c + Vector2(-s * 0.02, s * 0.30),
		hilt_c + Vector2(-s * 0.17, s * 0.42),
	])
	CcDraw.draw_grad_poly(self, blade_top, _c(crim_lit), _c(crim_dark))
	draw_line(blade_top[2], blade_top[4], _c(spec_c), _sw(1.8, u), true)
	draw_polyline(CcDraw.close_polyline(blade_top), _c(Color("#09070F")), _sw(1.4, u), true)

	# Piece 2: Displaced sundered mid-blade shard knocked sideways
	var mid_sh_c: Vector2 = c + Vector2(s * 0.24, s * 0.06)
	var blade_mid: PackedVector2Array = PackedVector2Array([
		mid_sh_c + Vector2(-s * 0.14, -s * 0.24),
		mid_sh_c + Vector2(s * 0.16, -s * 0.16),
		mid_sh_c + Vector2(s * 0.22, s * 0.18),
		mid_sh_c + Vector2(s * 0.02, s * 0.12),
		mid_sh_c + Vector2(-s * 0.12, s * 0.22),
	])
	CcDraw.draw_grad_poly(self, blade_mid, _c(crim_lit), _c(crim_mid.darkened(0.25)))
	draw_line(blade_mid[0], blade_mid[1], _c(spec_c), _sw(1.6, u), true)
	draw_polyline(CcDraw.close_polyline(blade_mid), _c(Color("#09070F")), _sw(1.4, u), true)

	# Piece 3: Snapped lower broadsword tip shard
	var tip_c: Vector2 = c + Vector2(-s * 0.08, s * 0.56)
	var blade_tip: PackedVector2Array = PackedVector2Array([
		tip_c + Vector2(-s * 0.16, -s * 0.18),
		tip_c + Vector2(0.0, -s * 0.10),
		tip_c + Vector2(s * 0.16, -s * 0.20),
		tip_c + Vector2(s * 0.12, s * 0.10),
		tip_c + Vector2(-s * 0.03, s * 0.36),
		tip_c + Vector2(-s * 0.16, s * 0.08),
	])
	CcDraw.draw_grad_poly(self, blade_tip, _c(crim_mid.lightened(0.20)), _c(crim_dark))
	draw_line(blade_tip[0], blade_tip[2], _c(spec_c), _sw(1.6, u), true)
	draw_polyline(CcDraw.close_polyline(blade_tip), _c(Color("#09070F")), _sw(1.4, u), true)

	# 3. Crossed Diagonal 3D Forged-Iron & Glowing-Magenta Shackle Chains
	for diag_s: float in [-1.0, 1.0]:
		var d_vec: Vector2 = Vector2(diag_s, 0.92).normalized()
		var p_vec: Vector2 = Vector2(-d_vec.y, d_vec.x)
		for lk: int in range(-2, 3):
			var lc: Vector2 = c + d_vec * (float(lk) * s * 0.35)
			var lr_a: float = s * 0.19
			var lr_b: float = s * 0.105
			var link_pts: PackedVector2Array = PackedVector2Array()
			for li: int in range(10):
				var ang_l: float = float(li) * (TAU / 10.0)
				link_pts.append(lc + d_vec * (cos(ang_l) * lr_a) + p_vec * (sin(ang_l) * lr_b))
			var closed_l: PackedVector2Array = CcDraw.close_polyline(link_pts)
			draw_polyline(closed_l, _c(Color(0.04, 0.02, 0.08, 0.88)), _sw(5.0, u), true)
			draw_polyline(closed_l, _c(Color("#475569")), _sw(3.1, u), true)
			draw_polyline(closed_l, _c(lit_c), _sw(1.5, u), true)

	# 4. Central Horned Void Rune Skull Crest
	var sk_c: Vector2 = c + Vector2(0.0, -s * 0.02)
	for side_h: float in [-1.0, 1.0]:
		var horn: PackedVector2Array = PackedVector2Array([
			sk_c + Vector2(side_h * s * 0.24, -s * 0.12),
			sk_c + Vector2(side_h * s * 0.54, -s * 0.30),
			sk_c + Vector2(side_h * s * 0.62, -s * 0.64),
			sk_c + Vector2(side_h * s * 0.38, -s * 0.42),
			sk_c + Vector2(side_h * s * 0.18, -s * 0.26),
		])
		CcDraw.draw_grad_poly(self, horn, _c(spec_c), _c(dark_c))
		draw_polyline(CcDraw.close_polyline(horn), _c(Color("#09040E")), _sw(1.3, u), true)

	var sk_pts: PackedVector2Array = PackedVector2Array([
		sk_c + Vector2(-s * 0.26, -s * 0.28),
		sk_c + Vector2(0.0, -s * 0.36),
		sk_c + Vector2(s * 0.26, -s * 0.28),
		sk_c + Vector2(s * 0.31, -s * 0.02),
		sk_c + Vector2(s * 0.20, s * 0.14),
		sk_c + Vector2(s * 0.16, s * 0.30),
		sk_c + Vector2(-s * 0.16, s * 0.30),
		sk_c + Vector2(-s * 0.20, s * 0.14),
		sk_c + Vector2(-s * 0.31, -s * 0.02),
	])
	draw_colored_polygon(CcDraw.shift_poly(sk_pts, Vector2(0.0, _sw(2.6, u))), _c(Color(0, 0, 0, 0.62)))
	CcDraw.draw_grad_poly(self, sk_pts, _c(spec_c), _c(mid_c.darkened(0.25)))
	draw_polyline(CcDraw.close_polyline(sk_pts), _c(Color("#120520")), _sw(1.6, u), true)

	# Forehead void rune + glowing eyes + carved jaw teeth
	_draw_spark_diamond(sk_c + Vector2(0.0, -s * 0.19), s * 0.065, 0.0, crim_lit, crim_mid, u, 0)
	for ex: float in [-0.115, 0.115]:
		var ep: Vector2 = sk_c + Vector2(ex * s, -s * 0.03)
		draw_circle(ep, maxf(1.4, s * 0.075), _c(Color("#120520")))
		draw_circle(ep, maxf(1.0, s * 0.052), _c(Color("#FEF08A")))
	if lod >= 1:
		for jt: float in [-0.09, -0.03, 0.03, 0.09]:
			draw_line(sk_c + Vector2(jt * s, s * 0.17), sk_c + Vector2(jt * s, s * 0.29), _c(Color("#120520")), _sw(1.3, u), true)

	# 5. Curse Wisps rising around chains
	for w_spec: Array in [[-0.76, 0.12], [0.76, -0.10], [-0.56, -0.72], [0.58, 0.70], [-0.74, 0.64], [0.72, -0.66]]:
		var wp: Vector2 = c + Vector2(float(w_spec[0]) * s, float(w_spec[1]) * s)
		if lod >= 1:
			var wisp_curve: PackedVector2Array = PackedVector2Array([
				wp + Vector2(0.0, s * 0.14),
				wp + Vector2(s * 0.06, 0.0),
				wp + Vector2(-s * 0.04, -s * 0.14),
			])
			draw_polyline(wisp_curve, _c(Color(lit_c.r, lit_c.g, lit_c.b, 0.70)), _sw(2.0, u), true)
		_draw_spark_diamond(wp, s * 0.085, 0.35, spec_c, crim_mid, u, 0)


func _draw_spell_haste(c: Vector2, s: float, u: float, lod: int, pal: Dictionary) -> void:
	var gold_mid: Color = pal["mid"] as Color
	var gold_lit: Color = pal["lit"] as Color
	var gold_dark: Color = pal["dark"] as Color
	var spec_c: Color = pal["spec"] as Color
	var slip_c: Color = pal["sec_mid"] as Color
	var slip_lit: Color = pal["sec_lit"] as Color

	# 1. Golden Chronometer Astrolabe Gear-Halo
	var gear_r: float = s * 0.88
	draw_arc(c, gear_r, 0.0, TAU, 32, _c(Color(gold_mid.r, gold_mid.g, gold_mid.b, 0.68)), _sw(2.6, u), true)
	draw_arc(c, s * 0.72, 0.0, TAU, 26, _c(Color(gold_lit.r, gold_lit.g, gold_lit.b, 0.44)), _sw(1.5, u), true)
	for gi: int in range(12):
		var ga: float = float(gi) * (TAU / 12.0)
		var gd: Vector2 = Vector2(cos(ga), sin(ga))
		var gp: Vector2 = Vector2(-gd.y, gd.x)
		var tooth: PackedVector2Array = PackedVector2Array([
			c + gd * (gear_r - s * 0.02) - gp * (s * 0.055),
			c + gd * (gear_r + s * 0.09) - gp * (s * 0.036),
			c + gd * (gear_r + s * 0.09) + gp * (s * 0.036),
			c + gd * (gear_r - s * 0.02) + gp * (s * 0.055),
		])
		draw_colored_polygon(tooth, _c(Color(gold_lit.r, gold_lit.g, gold_lit.b, 0.68)))
		if lod >= 1:
			draw_line(c + gd * (s * 0.72), c + gd * (s * 0.84), _c(spec_c), _sw(1.3, u), true)

	# 2. Supersonic Slipstreams rushing behind wings & chevrons
	for sx_item: Array in [[-0.84, -0.46, 0.78], [-0.58, -0.84, 0.90], [-0.26, -0.92, 0.94], [0.26, -0.92, 0.94], [0.58, -0.84, 0.90], [0.84, -0.46, 0.78]]:
		var lx: float = c.x + float(sx_item[0]) * s
		var y_top: float = c.y + float(sx_item[1]) * s
		var y_bot: float = c.y + float(sx_item[2]) * s
		draw_line(Vector2(lx, y_top), Vector2(lx, y_bot), _c(Color(slip_lit.r, slip_lit.g, slip_lit.b, 0.48)), _sw(2.2, u), true)

	# 3. Twin Hermes Golden Wing-Feathers flanking the speed chevrons
	for side_w: float in [-1.0, 1.0]:
		for fi: int in range(4):
			var ft: float = float(fi) / 3.0
			var root_p: Vector2 = c + Vector2(side_w * s * 0.40, (-0.18 + ft * 0.52) * s)
			var tip_p: Vector2 = c + Vector2(side_w * s * (1.04 - ft * 0.16), (-0.64 + ft * 0.54) * s)
			var mid_up: Vector2 = root_p.lerp(tip_p, 0.52) + Vector2(0.0, -s * 0.11)
			var mid_dn: Vector2 = root_p.lerp(tip_p, 0.58) + Vector2(-side_w * s * 0.05, s * 0.10)
			var feather: PackedVector2Array = PackedVector2Array([root_p, mid_up, tip_p, mid_dn])
			CcDraw.draw_grad_poly(self, feather, _c(spec_c), _c(gold_dark.lightened(0.12)))
			draw_polyline(CcDraw.close_polyline(feather), _c(Color("#3B1806")), _sw(1.15, u), true)

	# 4. 3 Stacked 3D Faceted Golden Speed-Chevrons (split left lit facet vs right burnished facet)
	for idx: int in range(3):
		var cy_o: float = (0.46 - float(idx) * 0.44) * s
		var apex_top: Vector2 = c + Vector2(0.0, cy_o - s * 0.28)
		var apex_in: Vector2 = c + Vector2(0.0, cy_o + s * 0.07)
		var out_l: Vector2 = c + Vector2(-s * 0.64, cy_o + s * 0.26)
		var in_l: Vector2 = c + Vector2(-s * 0.40, cy_o + s * 0.42)
		var out_r: Vector2 = c + Vector2(s * 0.64, cy_o + s * 0.26)
		var in_r: Vector2 = c + Vector2(s * 0.40, cy_o + s * 0.42)

		var full_chv: PackedVector2Array = PackedVector2Array([out_l, apex_top, out_r, in_r, apex_in, in_l])
		draw_colored_polygon(CcDraw.shift_poly(full_chv, Vector2(0.0, _sw(2.8, u))), _c(Color(0, 0, 0, 0.52)))

		var chv_left: PackedVector2Array = PackedVector2Array([out_l, apex_top, apex_in, in_l])
		var chv_right: PackedVector2Array = PackedVector2Array([apex_top, out_r, in_r, apex_in])
		CcDraw.draw_grad_poly(self, chv_left, _c(spec_c), _c(gold_lit))
		CcDraw.draw_grad_poly(self, chv_right, _c(gold_mid), _c(gold_dark))
		draw_line(apex_top, apex_in, _c(Color("#FFFFFF")), _sw(1.6, u), true)
		draw_polyline(CcDraw.close_polyline(full_chv), _c(Color("#271505")), _sw(1.5, u), true)

	# 5. Streaking Golden Comet Sparks
	var comets: Array[Vector2] = [
		Vector2(-0.74, -0.66), Vector2(0.74, -0.66),
		Vector2(-0.82, 0.42), Vector2(0.82, 0.42),
		Vector2(-0.34, -0.84), Vector2(0.34, -0.84),
	]
	for cm_off: Vector2 in comets:
		var cp: Vector2 = c + cm_off * s
		if lod >= 1:
			draw_line(cp, cp + Vector2(0.0, s * 0.24), _c(Color(gold_lit.r, gold_lit.g, gold_lit.b, 0.65)), _sw(2.0, u), true)
		_draw_spark_diamond(cp, s * 0.095, -PI * 0.5, Color("#FFFFFF"), slip_c, u, lod)


func _draw_layer5_glass_and_vignette(r: Rect2, u: float) -> void:
	# Dual-band diagonal crystal glass sheen (matches hero card_portrait.gdshader!)
	var sheen_a1: float = 0.24 if desaturated else 0.11
	var sheen_a2: float = 0.14 if desaturated else 0.065
	var band1: PackedVector2Array = PackedVector2Array([
		Vector2(r.size.x * 0.14, 0.0),
		Vector2(r.size.x * 0.52, 0.0),
		Vector2(0.0, r.size.y * 0.58),
		Vector2(0.0, r.size.y * 0.18),
	])
	var band2: PackedVector2Array = PackedVector2Array([
		Vector2(r.size.x * 0.62, 0.0),
		Vector2(r.size.x * 0.76, 0.0),
		Vector2(0.0, r.size.y * 0.84),
		Vector2(0.0, r.size.y * 0.70),
	])
	draw_colored_polygon(band1, Color(1.0, 1.0, 1.0, sheen_a1))
	draw_colored_polygon(band2, Color(1.0, 1.0, 1.0, sheen_a2))

	# 4-edge inner vignette scaled by GameData.presentation().juice.portraitBackdropVignette
	var vig_raw: float = 0.48
	if GameData != null:
		var juice_cfg: Dictionary = GameData.presentation().get("juice", {}) as Dictionary
		vig_raw = float(juice_cfg.get("portraitBackdropVignette", 0.48))
	var vig_a: float = clampf(vig_raw, 0.0, 1.0) * 0.88
	var d: float = minf(r.size.x, r.size.y) * 0.14
	var edge_c: Color = Color(0.0, 0.0, 0.0, vig_a)
	var clear_c: Color = Color(0.0, 0.0, 0.0, 0.0)

	if vig_a > 0.005 and d > 1.0:
		var w: float = r.size.x
		var h: float = r.size.y
		draw_polygon(
			PackedVector2Array([Vector2(0.0, 0.0), Vector2(w, 0.0), Vector2(w - d, d), Vector2(d, d)]),
			PackedColorArray([edge_c, edge_c, clear_c, clear_c]),
		)
		draw_polygon(
			PackedVector2Array([Vector2(d, h - d), Vector2(w - d, h - d), Vector2(w, h), Vector2(0.0, h)]),
			PackedColorArray([clear_c, clear_c, edge_c, edge_c]),
		)
		draw_polygon(
			PackedVector2Array([Vector2(0.0, 0.0), Vector2(d, d), Vector2(d, h - d), Vector2(0.0, h)]),
			PackedColorArray([edge_c, clear_c, clear_col_copy(clear_c), edge_c]),
		)
		draw_polygon(
			PackedVector2Array([Vector2(w - d, d), Vector2(w, 0.0), Vector2(w, h), Vector2(w - d, h - d)]),
			PackedColorArray([clear_c, edge_c, edge_c, clear_c]),
		)
	draw_rect(r.grow(-0.8), Color(0.0, 0.0, 0.0, clampf(0.18 + vig_a * 0.45, 0.12, 0.62)), false, _sw(2.2, u))


static func clear_col_copy(c: Color) -> Color:
	return c
