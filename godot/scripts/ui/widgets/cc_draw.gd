class_name CcDraw
extends RefCounted
## High-depth 3D procedural vector & GPU vertex-gradient painter modeled on Castle Crush UI-baseline.


static func chamfer_poly(rect: Rect2, cut: float) -> PackedVector2Array:
	var c: float = minf(cut, minf(rect.size.x, rect.size.y) * 0.45)
	var x0: float = rect.position.x
	var y0: float = rect.position.y
	var x1: float = rect.end.x
	var y1: float = rect.end.y
	return PackedVector2Array([
		Vector2(x0 + c, y0),
		Vector2(x1 - c, y0),
		Vector2(x1, y0 + c),
		Vector2(x1, y1 - c),
		Vector2(x1 - c, y1),
		Vector2(x0 + c, y1),
		Vector2(x0, y1 - c),
		Vector2(x0, y0 + c),
	])


static func close_polyline(pts: PackedVector2Array) -> PackedVector2Array:
	var out: PackedVector2Array = pts.duplicate()
	if not out.is_empty():
		out.append(out[0])
	return out


static func shift_poly(pts: PackedVector2Array, delta: Vector2) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in pts:
		out.append(p + delta)
	return out


static func draw_grad_poly(ci: CanvasItem, pts: PackedVector2Array, top_col: Color, bot_col: Color) -> void:
	if pts.size() < 3:
		return
	var min_y: float = INF
	var max_y: float = -INF
	for p: Vector2 in pts:
		min_y = minf(min_y, p.y)
		max_y = maxf(max_y, p.y)
	var span: float = maxf(1.0, max_y - min_y)
	var cols: PackedColorArray = PackedColorArray()
	for p: Vector2 in pts:
		var t: float = clampf((p.y - min_y) / span, 0.0, 1.0)
		cols.append(top_col.lerp(bot_col, t))
	ci.draw_polygon(pts, cols)


static func draw_beveled_octagon(
	ci: CanvasItem,
	rect: Rect2,
	cut: float,
	face_col: Color,
	top_hi: Color,
	bot_lip: Color,
	rim_col: Color,
	rim_width: float = 3.2,
	pressed: bool = false,
) -> void:
	var outer_pts: PackedVector2Array = chamfer_poly(rect, cut)

	# 1. Dual-layer soft ambient + contact drop shadow
	if not pressed:
		ci.draw_colored_polygon(shift_poly(outer_pts, Vector2(0.0, 5.5)), Color(0.01, 0.01, 0.04, 0.30))
	ci.draw_colored_polygon(shift_poly(outer_pts, Vector2(0.0, 1.2 if pressed else 2.5)), Color(0.02, 0.01, 0.06, 0.62))

	# 2. 3-tone Metallic Rim Casing (bright gold/steel top -> rich mid -> dark bronze underside)
	draw_grad_poly(ci, outer_pts, rim_col.lightened(0.34), rim_col.darkened(0.46))

	# 3. Recessed dark seam inside metallic casing
	var seam_r: Rect2 = rect.grow(-rim_width)
	var seam_cut: float = maxf(2.0, cut - rim_width * 0.68)
	var ring_outer: PackedVector2Array = chamfer_poly(seam_r, seam_cut)
	ci.draw_colored_polygon(ring_outer, Color(0.05, 0.03, 0.09, 0.90))

	# 4. 8-Facet 3D Chiseled Gem/Stone Bevel Ring around inner face!
	var bev_top: float = clampf(seam_r.size.y * 0.14, 4.0, 10.0)
	var bev_side: float = clampf(seam_r.size.x * 0.055, 4.0, 11.0)
	var bev_bot: float = (bev_top * 0.38) if pressed else clampf(seam_r.size.y * 0.19, 6.0, 14.0)
	var press_shift: float = 3.0 if pressed else 0.0

	var face_r: Rect2 = Rect2(
		Vector2(seam_r.position.x + bev_side, seam_r.position.y + bev_top + press_shift),
		Vector2(maxf(8.0, seam_r.size.x - bev_side * 2.0), maxf(6.0, seam_r.size.y - bev_top - bev_bot)),
	)
	var face_cut: float = maxf(2.0, seam_cut - bev_side * 0.62)
	var ring_inner: PackedVector2Array = chamfer_poly(face_r, face_cut)

	var facet_cols: Array[Color] = [
		top_hi.lightened(0.16),                   # 0: Top horizontal facet (brightest specular)
		face_col.lerp(top_hi, 0.56),              # 1: Top-right diagonal facet
		face_col.darkened(0.08),                  # 2: Right vertical facet
		bot_lip.lightened(0.06),                  # 3: Bottom-right diagonal facet
		bot_lip.darkened(0.16),                   # 4: Bottom 3D lip facet (deepest shadow)
		bot_lip.lightened(0.10),                  # 5: Bottom-left diagonal facet
		face_col.lightened(0.08),                 # 6: Left vertical facet
		face_col.lerp(top_hi, 0.74),              # 7: Top-left diagonal facet (key light)
	]
	for i: int in range(8):
		var ni: int = (i + 1) % 8
		var quad: PackedVector2Array = PackedVector2Array([
			ring_outer[i], ring_outer[ni], ring_inner[ni], ring_inner[i]
		])
		ci.draw_colored_polygon(quad, facet_cols[i])

	# 5. Inner Face with Rich Vertical Gradient + Glossy Upper Specular Sheen
	draw_grad_poly(ci, ring_inner, face_col.lightened(0.15), face_col.darkened(0.18))

	var gloss_h: float = face_r.size.y * 0.44
	var gloss_r: Rect2 = Rect2(face_r.position + Vector2(2.0, 1.5), Vector2(maxf(4.0, face_r.size.x - 4.0), maxf(3.0, gloss_h)))
	var gloss_pts: PackedVector2Array = chamfer_poly(gloss_r, maxf(1.5, face_cut * 0.85))
	draw_grad_poly(ci, gloss_pts, Color(1.0, 1.0, 1.0, 0.22), Color(1.0, 1.0, 1.0, 0.0))

	# 6. Facet ridge lines & crisp outer silhouette stroke
	for i: int in range(8):
		var ridge_a: float = 0.34 if (i == 0 or i == 1 or i == 7) else 0.18
		ci.draw_line(ring_outer[i], ring_inner[i], Color(1.0, 1.0, 1.0, ridge_a), 1.1)
	ci.draw_polyline(close_polyline(ring_inner), Color(top_hi.r, top_hi.g, top_hi.b, 0.42), 1.2, true)
	ci.draw_polyline(close_polyline(outer_pts), Color(0.05, 0.03, 0.09, 0.92), 1.6, true)


static func draw_mana_hex(
	ci: CanvasItem,
	center: Vector2,
	radius: float,
	active: bool = true,
	empty_slot: bool = false,
	gold_frame: bool = false,
	charge_ratio: float = -1.0,
	overdrive: bool = false,
) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(6):
		var ang: float = -PI * 0.5 + float(i) * (TAU / 6.0)
		pts.append(center + Vector2(cos(ang), sin(ang) * 1.06) * radius)

	ci.draw_colored_polygon(shift_poly(pts, Vector2(0.0, 2.5)), Color(0.0, 0.0, 0.0, 0.62))

	# Recessed 6-facet obsidian socket for empty pips and fractional charging pip (i == whole)
	var is_charging_pip: bool = (not active) and (charge_ratio > 0.01)
	if empty_slot or is_charging_pip:
		var sock_rim_top: Color = Color("#4A2036") if overdrive else Color("#243044")
		var sock_rim_bot: Color = Color("#080B14")
		draw_grad_poly(ci, pts, sock_rim_top, sock_rim_bot)

		var floor_pts: PackedVector2Array = PackedVector2Array()
		for p: Vector2 in pts:
			floor_pts.append(center + (p - center) * 0.64)

		var sock_facets: Array[Color] = [
			Color("#050811"),                                       # 0: Top-right sunken shadow
			Color("#0B111E"),                                       # 1: Right recessed wall
			Color("#3B1C32") if overdrive else Color("#1E293B"),    # 2: Bottom-right upward bounce
			Color("#4A223B") if overdrive else Color("#263449"),    # 3: Bottom-left upward bounce
			Color("#0D1526"),                                       # 4: Left recessed wall
			Color("#04060E"),                                       # 5: Top-left deepest recess
		]
		for i: int in range(6):
			var ni: int = (i + 1) % 6
			ci.draw_colored_polygon(PackedVector2Array([pts[i], pts[ni], floor_pts[ni], floor_pts[i]]), sock_facets[i])

		draw_grad_poly(
			ci,
			floor_pts,
			Color("#060913"),
			Color("#231122") if overdrive else Color("#111A2B"),
		)
		for i: int in range(6):
			ci.draw_line(pts[i], floor_pts[i], Color(0.02, 0.02, 0.05, 0.72), 1.0)
		ci.draw_polyline(
			close_polyline(pts),
			Color("#B45309") if overdrive else Color("#475569"),
			1.5,
			true,
		)

		if is_charging_pip:
			# Growing inner crystal core inside recessed socket as fractional mana charges!
			var chg: float = clampf(charge_ratio, 0.0, 1.0)
			var aura_c: Color = Color(0.98, 0.65, 0.20, 0.36 * chg) if overdrive else Color(0.22, 0.74, 0.97, 0.34 * chg)
			ci.draw_circle(center, radius * (0.28 + 0.56 * chg), aura_c)

			var g_scale: float = lerpf(0.26, 0.86, chg)
			var g_outer: PackedVector2Array = PackedVector2Array()
			var g_core: PackedVector2Array = PackedVector2Array()
			for p: Vector2 in pts:
				g_outer.append(center + (p - center) * g_scale)
				g_core.append(center + (p - center) * (g_scale * 0.56))

			var chg_facets: Array[Color] = [
				Color("#FEF08A") if overdrive else Color("#E0F2FE"),
				Color("#FACC15") if overdrive else Color("#38BDF8"),
				Color("#F43F5E") if overdrive else Color("#0284C7"),
				Color("#BE123C") if overdrive else Color("#0369A1"),
				Color("#D97706") if overdrive else Color("#075985"),
				Color("#FFFBEB") if overdrive else Color("#7DD3FC"),
			]
			for i: int in range(6):
				var ni: int = (i + 1) % 6
				ci.draw_colored_polygon(PackedVector2Array([g_outer[i], g_outer[ni], g_core[ni], g_core[i]]), chg_facets[i])
			draw_grad_poly(
				ci,
				g_core,
				Color("#FFFBEB") if overdrive else Color("#BAE6FD"),
				Color("#F59E0B") if overdrive else Color("#0284C7"),
			)
			ci.draw_polyline(
				close_polyline(g_outer),
				Color("#FEF9C3") if overdrive else Color("#BAE6FD"),
				1.2,
				true,
			)
		return

	if gold_frame:
		var g_pts: PackedVector2Array = PackedVector2Array()
		for p: Vector2 in pts:
			g_pts.append(center + (p - center) * 1.16)
		ci.draw_colored_polygon(shift_poly(g_pts, Vector2(0.0, 3.0)), Color(0, 0, 0, 0.55))
		draw_grad_poly(ci, g_pts, Color("#FEF08A"), Color("#92400E"))
		ci.draw_polyline(close_polyline(g_pts), Color("#451A03"), 1.8, true)

	if overdrive and active:
		var od_halo: PackedVector2Array = PackedVector2Array()
		for p: Vector2 in pts:
			od_halo.append(center + (p - center) * 1.12)
		ci.draw_colored_polygon(od_halo, Color(0.96, 0.25, 0.45, 0.28))

	var rim_top: Color = (Color("#FEF08A") if overdrive else Color("#E0F2FE")) if active else Color("#CBD5E1")
	var rim_bot: Color = (Color("#E11D48") if overdrive else Color("#082F49")) if active else Color("#1E293B")
	draw_grad_poly(ci, pts, rim_top, rim_bot)

	var inner_scale: float = 0.85 if (overdrive and active) else 0.88
	var inner: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in pts:
		inner.append(center + (p - center) * inner_scale)

	var core: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in pts:
		core.append(center + (p - center) * 0.54)

	# 6 individual 3D jewel facets radiating around crystal core
	var f_cols_on: Array[Color] = [
		Color("#E0F2FE"), Color("#38BDF8"), Color("#0284C7"),
		Color("#0369A1"), Color("#075985"), Color("#7DD3FC"),
	]
	var f_cols_off: Array[Color] = [
		Color("#E2E8F0"), Color("#94A3B8"), Color("#64748B"),
		Color("#475569"), Color("#334155"), Color("#CBD5E1"),
	]
	for i: int in range(6):
		var ni: int = (i + 1) % 6
		var fquad: PackedVector2Array = PackedVector2Array([inner[i], inner[ni], core[ni], core[i]])
		ci.draw_colored_polygon(fquad, f_cols_on[i] if active else f_cols_off[i])

	draw_grad_poly(ci, core, Color("#7DD3FC") if active else Color("#94A3B8"), Color("#0284C7") if active else Color("#475569"))

	# Specular white glint on top-left facet
	ci.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-radius * 0.36, -radius * 0.42),
		center + Vector2(0.0, -radius * 0.68),
		center + Vector2(-radius * 0.08, -radius * 0.26),
	]), Color(1.0, 1.0, 1.0, 0.62 if active else 0.25))

	if active:
		# Crisp facet ridge hairlines + inner table rim + 4-point star glint
		for i: int in range(6):
			var ridge_a: float = 0.52 if (i == 0 or i == 1 or i == 5) else 0.24
			ci.draw_line(inner[i], core[i], Color(0.90, 0.98, 1.0, ridge_a), 1.0)
		ci.draw_polyline(close_polyline(core), Color(0.88, 0.97, 1.0, 0.45), 1.0, true)
		if radius >= 7.5:
			var gc: Vector2 = center + Vector2(-radius * 0.24, -radius * 0.44)
			var sr: float = clampf(radius * 0.20, 1.8, 4.2)
			var star_pts: PackedVector2Array = PackedVector2Array([
				gc + Vector2(0.0, -sr),
				gc + Vector2(sr * 0.28, -sr * 0.28),
				gc + Vector2(sr, 0.0),
				gc + Vector2(sr * 0.28, sr * 0.28),
				gc + Vector2(0.0, sr),
				gc + Vector2(-sr * 0.28, sr * 0.28),
				gc + Vector2(-sr, 0.0),
				gc + Vector2(-sr * 0.28, -sr * 0.28),
			])
			ci.draw_colored_polygon(star_pts, Color(1.0, 1.0, 1.0, 0.90))

	if overdrive and active:
		ci.draw_polyline(close_polyline(inner), Color(1.0, 0.94, 0.54, 0.72), 1.1, true)
		ci.draw_polyline(close_polyline(pts), Color("#451A03"), 1.6, true)
	else:
		ci.draw_polyline(close_polyline(pts), Color("#09070F"), 1.5, true)


static func draw_crown_shield(ci: CanvasItem, center: Vector2, radius: float, fill_col: Color, rim_col: Color) -> void:
	var r: float = radius
	var shield: PackedVector2Array = PackedVector2Array([
		center + Vector2(-r * 0.84, -r * 0.24),
		center + Vector2(r * 0.84, -r * 0.24),
		center + Vector2(r * 0.70, r * 0.50),
		center + Vector2(0.0, r * 1.02),
		center + Vector2(-r * 0.70, r * 0.50),
	])
	ci.draw_colored_polygon(shift_poly(shield, Vector2(0.0, 2.5)), Color(0, 0, 0, 0.55))
	draw_grad_poly(ci, shield, rim_col.lightened(0.25), rim_col.darkened(0.35))
	var s_in: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in shield:
		s_in.append(center + (p - center) * 0.80)
	draw_grad_poly(ci, s_in, fill_col.lightened(0.20), fill_col.darkened(0.28))

	var crown: PackedVector2Array = PackedVector2Array([
		center + Vector2(-r * 0.86, -r * 0.18),
		center + Vector2(-r * 1.02, -r * 0.86),
		center + Vector2(-r * 0.42, -r * 0.44),
		center + Vector2(0.0, -r * 1.02),
		center + Vector2(r * 0.42, -r * 0.44),
		center + Vector2(r * 1.02, -r * 0.86),
		center + Vector2(r * 0.86, -r * 0.18),
	])
	draw_grad_poly(ci, crown, rim_col.lightened(0.30), rim_col.darkened(0.30))
	var c_in: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in crown:
		c_in.append(center + Vector2(0.0, -r * 0.45) + (p - (center + Vector2(0.0, -r * 0.45))) * 0.76)
	draw_grad_poly(ci, c_in, fill_col.lightened(0.28), fill_col.darkened(0.12))
	# Crown tip pearls
	for tip_p: Vector2 in [crown[1], crown[3], crown[5]]:
		ci.draw_circle(tip_p, maxf(1.8, r * 0.09), rim_col.lightened(0.35))
	ci.draw_polyline(close_polyline(crown), Color("#09070F"), 1.6, true)
	ci.draw_polyline(close_polyline(shield), Color("#09070F"), 1.6, true)


static func draw_diamond_plus(ci: CanvasItem, center: Vector2, radius: float) -> void:
	var pts: PackedVector2Array = PackedVector2Array([
		center + Vector2(0.0, -radius),
		center + Vector2(radius, 0.0),
		center + Vector2(0.0, radius),
		center + Vector2(-radius, 0.0),
	])
	ci.draw_colored_polygon(shift_poly(pts, Vector2(0.0, 3.0)), Color(0, 0, 0, 0.62))
	draw_grad_poly(ci, pts, Color("#DCFCE7"), Color("#052E16"))
	var in_pts: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in pts:
		in_pts.append(center + (p - center) * 0.80)
	# 4 individual 3D emerald bevel facets around inner diamond
	var f_cols: Array[Color] = [Color("#86EFAC"), Color("#22C55E"), Color("#14532D"), Color("#4ADE80")]
	for i: int in range(4):
		var ni: int = (i + 1) % 4
		ci.draw_colored_polygon(PackedVector2Array([pts[i], pts[ni], in_pts[ni], in_pts[i]]), f_cols[i])
	draw_grad_poly(ci, in_pts, Color("#4ADE80"), Color("#15803D"))
	ci.draw_colored_polygon(PackedVector2Array([in_pts[3], in_pts[0], in_pts[1], center]), Color(1, 1, 1, 0.26))
	var w: float = radius * 0.21
	var l: float = radius * 0.48
	ci.draw_rect(Rect2(center.x - l - 1.0, center.y - w - 1.0, l * 2.0 + 2.0, w * 2.0 + 2.5), Color("#052E16"))
	ci.draw_rect(Rect2(center.x - w - 1.0, center.y - l - 1.0, w * 2.0 + 2.0, l * 2.0 + 2.5), Color("#052E16"))
	ci.draw_rect(Rect2(center.x - l, center.y - w, l * 2.0, w * 2.0), Color("#FFFFFF"))
	ci.draw_rect(Rect2(center.x - w, center.y - l, w * 2.0, l * 2.0), Color("#FFFFFF"))
	ci.draw_polyline(close_polyline(pts), Color("#09070F"), 1.6, true)


static func draw_coin_3d(ci: CanvasItem, center: Vector2, radius: float) -> void:
	ci.draw_circle(center + Vector2(1.5, 3.0), radius, Color(0, 0, 0, 0.56))
	# 3D angled burnished bronze coin edge thickness on right
	var edge_pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(16):
		var ae: float = float(i) * TAU / 16.0
		edge_pts.append(center + Vector2(radius * 0.18 + cos(ae) * 0.90 * radius, sin(ae) * radius + 0.8))
	draw_grad_poly(ci, edge_pts, Color("#D97706"), Color("#78350F"))
	ci.draw_polyline(close_polyline(edge_pts), Color("#271505"), 1.4, true)
	# Main bright gold coin face
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(16):
		var a: float = float(i) * TAU / 16.0
		pts.append(center + Vector2(cos(a) * 0.90, sin(a)) * radius)
	draw_grad_poly(ci, pts, Color("#FEF9C3"), Color("#D97706"))
	var in_pts: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in pts:
		in_pts.append(center + (p - center) * 0.72)
	draw_grad_poly(ci, in_pts, Color("#EAB308"), Color("#A16207"))
	ci.draw_polyline(close_polyline(in_pts), Color(1, 1, 1, 0.35), 1.1, true)
	# Stamped royal crown emblem inside coin
	var cr: float = radius * 0.36
	var c_stamp: PackedVector2Array = PackedVector2Array([
		center + Vector2(-cr, cr * 0.45),
		center + Vector2(-cr * 1.05, -cr * 0.35),
		center + Vector2(-cr * 0.35, 0.0),
		center + Vector2(0.0, -cr * 0.65),
		center + Vector2(cr * 0.35, 0.0),
		center + Vector2(cr * 1.05, -cr * 0.35),
		center + Vector2(cr, cr * 0.45),
	])
	draw_grad_poly(ci, c_stamp, Color("#FEF9C3"), Color("#F59E0B"))
	ci.draw_polyline(close_polyline(pts), Color("#271505"), 1.5, true)


static func draw_gem_3d(ci: CanvasItem, center: Vector2, radius: float, col: Color = Color("#22C55E")) -> void:
	# Tall 8-facet Castle Crush Emerald-Cut Crystal
	var rx: float = radius * 0.84
	var ry: float = radius * 1.08
	var pts: PackedVector2Array = PackedVector2Array([
		center + Vector2(-rx * 0.42, -ry),
		center + Vector2(rx * 0.42, -ry),
		center + Vector2(rx, -ry * 0.42),
		center + Vector2(rx, ry * 0.42),
		center + Vector2(rx * 0.42, ry),
		center + Vector2(-rx * 0.42, ry),
		center + Vector2(-rx, ry * 0.42),
		center + Vector2(-rx, -ry * 0.42),
	])
	ci.draw_colored_polygon(shift_poly(pts, Vector2(0.0, 2.8)), Color(0, 0, 0, 0.56))
	var table: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in pts:
		table.append(center + (p - center) * 0.56)
	var facet_shades: Array[Color] = [
		col.lightened(0.55), col.lightened(0.32), col.darkened(0.06), col.darkened(0.32),
		col.darkened(0.48), col.darkened(0.26), col.lightened(0.12), col.lightened(0.44),
	]
	for i: int in range(8):
		var ni: int = (i + 1) % 8
		ci.draw_colored_polygon(PackedVector2Array([pts[i], pts[ni], table[ni], table[i]]), facet_shades[i])
	draw_grad_poly(ci, table, col.lightened(0.38), col.darkened(0.16))
	# Specular white crystal glint on upper-left table
	ci.draw_colored_polygon(PackedVector2Array([
		table[7], table[0], table[1], center + Vector2(-rx * 0.1, 0.0)
	]), Color(1, 1, 1, 0.48))
	ci.draw_polyline(close_polyline(table), Color(1, 1, 1, 0.40), 1.0, true)
	ci.draw_polyline(close_polyline(pts), Color("#09070F"), 1.5, true)


static func draw_rivet(ci: CanvasItem, center: Vector2, r: float = 3.8, gold: bool = false) -> void:
	ci.draw_circle(center + Vector2(0.0, 1.4), r, Color(0, 0, 0, 0.55))
	ci.draw_circle(center, r, Color("#B45309") if gold else Color("#475569"))
	ci.draw_circle(center + Vector2(-0.5, -0.6), r * 0.72, Color("#FDE047") if gold else Color("#94A3B8"))
	ci.draw_circle(center + Vector2(-r * 0.28, -r * 0.32), r * 0.26, Color(1, 1, 1, 0.65))
	ci.draw_arc(center, r, 0.0, TAU, 12, Color("#09070F"), 1.1)


static func draw_trophy_3d(ci: CanvasItem, center: Vector2, r: float) -> void:
	# Sculpted 3D Golden Goblet Trophy with twin handles, specular ridge & stepped pedestal
	ci.draw_circle(center + Vector2(0, r * 0.25), r * 0.85, Color(0, 0, 0, 0.35))
	# Handles
	ci.draw_arc(center + Vector2(-r * 0.52, -r * 0.22), r * 0.28, PI * 0.42, PI * 1.52, 12, Color("#09070F"), 4.2)
	ci.draw_arc(center + Vector2(r * 0.52, -r * 0.22), r * 0.28, -PI * 0.52, PI * 0.58, 12, Color("#09070F"), 4.2)
	ci.draw_arc(center + Vector2(-r * 0.52, -r * 0.22), r * 0.28, PI * 0.42, PI * 1.52, 12, Color("#FACC15"), 2.4)
	ci.draw_arc(center + Vector2(r * 0.52, -r * 0.22), r * 0.28, -PI * 0.52, PI * 0.58, 12, Color("#D97706"), 2.4)
	# Cup bowl
	var cup: PackedVector2Array = PackedVector2Array([
		center + Vector2(-r * 0.62, -r * 0.68),
		center + Vector2(r * 0.62, -r * 0.68),
		center + Vector2(r * 0.46, -r * 0.04),
		center + Vector2(r * 0.18, r * 0.22),
		center + Vector2(-r * 0.18, r * 0.22),
		center + Vector2(-r * 0.46, -r * 0.04),
	])
	draw_grad_poly(ci, cup, Color("#FEF9C3"), Color("#B45309"))
	# Vertical bright gold reflection strip on left-center of bowl
	ci.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-r * 0.34, -r * 0.62),
		center + Vector2(-r * 0.10, -r * 0.62),
		center + Vector2(-r * 0.06, r * 0.14),
		center + Vector2(-r * 0.22, r * 0.14),
	]), Color(1, 1, 1, 0.42))
	ci.draw_polyline(close_polyline(cup), Color("#271505"), 1.5, true)
	# Stem & Stepped Pedestal Base
	var stem: Rect2 = Rect2(center.x - r * 0.14, center.y + r * 0.20, r * 0.28, r * 0.30)
	ci.draw_rect(stem, Color("#B45309"))
	ci.draw_rect(stem, Color("#271505"), false, 1.2)
	var ped: PackedVector2Array = PackedVector2Array([
		center + Vector2(-r * 0.42, r * 0.48),
		center + Vector2(r * 0.42, r * 0.48),
		center + Vector2(r * 0.54, r * 0.76),
		center + Vector2(-r * 0.54, r * 0.76),
	])
	draw_grad_poly(ci, ped, Color("#FDE047"), Color("#78350F"))
	ci.draw_polyline(close_polyline(ped), Color("#271505"), 1.5, true)
	# Top flared lip rim
	var lip: Rect2 = Rect2(center.x - r * 0.68, center.y - r * 0.76, r * 1.36, r * 0.14)
	ci.draw_rect(lip, Color("#FEF08A"))
	ci.draw_rect(lip, Color("#271505"), false, 1.3)


static func make_trophy_control(sz: Vector2 = Vector2(24.0, 24.0)) -> Control:
	var ctrl: Control = Control.new()
	ctrl.custom_minimum_size = sz
	ctrl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctrl.draw.connect(func() -> void:
		draw_trophy_3d(ctrl, ctrl.size * 0.5, minf(ctrl.size.x, ctrl.size.y) * 0.46)
	)
	return ctrl


static func draw_chest(ci: CanvasItem, rect: Rect2, tier: String = "silver") -> void:
	var body_top: Color = Color("#60A5FA")
	var body_bot: Color = Color("#1D4ED8")
	var trim_top: Color = Color("#F8FAFC")
	var trim_bot: Color = Color("#64748B")
	var gem_c: Color = Color(0, 0, 0, 0)

	if tier == "gold" or tier == "ready":
		body_top = Color("#F59E0B")
		body_bot = Color("#92400E")
		trim_top = Color("#FEF08A")
		trim_bot = Color("#B45309")
		# Radiant ready halo behind gold chest
		if tier == "ready":
			ci.draw_circle(rect.get_center(), rect.size.x * 0.56, Color(0.98, 0.88, 0.25, 0.24))
	elif tier == "wood":
		body_top = Color("#B45309")
		body_bot = Color("#451A03")
		trim_top = Color("#CBD5E1")
		trim_bot = Color("#475569")
	elif tier == "magic":
		body_top = Color("#A855F7")
		body_bot = Color("#4C1D95")
		trim_top = Color("#FEF08A")
		trim_bot = Color("#B45309")
		gem_c = Color("#EF4444")

	var x0: float = rect.position.x + 2.0
	var x1: float = rect.end.x - 2.0
	var ym: float = rect.position.y + rect.size.y * 0.46
	var y1: float = rect.end.y - 2.0

	# Drop shadow
	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(x0 + 2, ym + 4), Vector2(x1 - 2, ym + 4),
		Vector2(x1 - 5, y1 + 4), Vector2(x0 + 5, y1 + 4),
	]), Color(0, 0, 0, 0.52))

	# Tapered 3D Chest Base
	var base_pts: PackedVector2Array = PackedVector2Array([
		Vector2(x0 + 1.0, ym),
		Vector2(x1 - 1.0, ym),
		Vector2(x1 - 4.5, y1),
		Vector2(x0 + 4.5, y1),
	])
	draw_grad_poly(ci, base_pts, body_top.darkened(0.08), body_bot.darkened(0.22))
	# Horizontal plank groove
	var py: float = lerpf(ym, y1, 0.52)
	ci.draw_line(Vector2(x0 + 3.0, py), Vector2(x1 - 3.0, py), Color(0, 0, 0, 0.35), 1.4)

	# Domed Vaulted 3D Lid
	var lid_pts: PackedVector2Array = PackedVector2Array([
		Vector2(x0, ym),
		Vector2(x0 + rect.size.x * 0.08, rect.position.y + rect.size.y * 0.16),
		Vector2(rect.get_center().x, rect.position.y + 2.0),
		Vector2(x1 - rect.size.x * 0.08, rect.position.y + rect.size.y * 0.16),
		Vector2(x1, ym),
	])
	draw_grad_poly(ci, lid_pts, body_top.lightened(0.22), body_bot)

	# Metallic Ribbed Straps + Rivets
	var sw: float = maxf(4.5, rect.size.x * 0.14)
	for sx: float in [x0 + 4.5, x1 - 4.5 - sw]:
		var s_pts: PackedVector2Array = PackedVector2Array([
			Vector2(sx, rect.position.y + 5.0),
			Vector2(sx + sw, rect.position.y + 5.0),
			Vector2(sx + sw - 1.0, y1),
			Vector2(sx + 1.0, y1),
		])
		draw_grad_poly(ci, s_pts, trim_top, trim_bot)
		ci.draw_circle(Vector2(sx + sw * 0.5, ym - 6.0), 1.4, Color("#0F172A"))
		ci.draw_circle(Vector2(sx + sw * 0.5, ym + 8.0), 1.4, Color("#0F172A"))

	# Center Seam + Shield Clasp Lock
	ci.draw_line(Vector2(x0, ym), Vector2(x1, ym), Color("#09070F"), 2.6)
	var cx: float = rect.get_center().x
	var clasp_pts: PackedVector2Array = PackedVector2Array([
		Vector2(cx - 7.0, ym - 6.0),
		Vector2(cx + 7.0, ym - 6.0),
		Vector2(cx + 6.0, ym + 5.0),
		Vector2(cx, ym + 10.0),
		Vector2(cx - 6.0, ym + 5.0),
	])
	draw_grad_poly(ci, clasp_pts, Color("#FEF08A"), Color("#B45309"))
	ci.draw_polyline(close_polyline(clasp_pts), Color("#451A03"), 1.3, true)
	ci.draw_circle(Vector2(cx, ym + 0.5), 2.0, Color("#09070F"))
	ci.draw_rect(Rect2(cx - 1.0, ym + 1.0, 2.0, 4.0), Color("#09070F"))

	if gem_c.a > 0.1:
		draw_gem_3d(ci, Vector2(cx, rect.position.y + rect.size.y * 0.22), 5.0, gem_c)

	ci.draw_polyline(close_polyline(lid_pts), Color("#09070F"), 1.6, true)
	ci.draw_polyline(close_polyline(base_pts), Color("#09070F"), 1.6, true)


static func draw_open_chest_rays(ci: CanvasItem, rect: Rect2, phase_rad: float = 0.0) -> void:
	# Dramatic Castle Crush Open Chest shooting rotating magenta-gold volumetric rays & floating coins!
	var c: Vector2 = Vector2(rect.get_center().x, rect.position.y + rect.size.y * 0.56)
	# Rotating golden halo wheel behind open chest
	for k_ray: int in range(10):
		var a_rot: float = phase_rad + float(k_ray) * TAU / 10.0
		var r_rot: float = rect.size.y * 0.62
		var rw: float = 0.11
		var rot_tri: PackedVector2Array = PackedVector2Array([
			c + Vector2(0.0, -8.0),
			c + Vector2(0.0, -8.0) + Vector2(cos(a_rot - rw), sin(a_rot - rw)) * r_rot,
			c + Vector2(0.0, -8.0) + Vector2(cos(a_rot + rw), sin(a_rot + rw)) * r_rot,
		])
		ci.draw_colored_polygon(rot_tri, Color(1.0, 0.86, 0.32, 0.13))

	# Volumetric light rays fanning upward
	for i: int in range(-3, 4):
		var sway: float = sin(phase_rad * 1.8 + float(i)) * 0.03
		var ang: float = -PI * 0.5 + float(i) * 0.22 + sway
		var r_len: float = rect.size.y * (0.98 if i % 2 == 0 else 0.76)
		var w_ang: float = 0.095
		var ray: PackedVector2Array = PackedVector2Array([
			c,
			c + Vector2(cos(ang - w_ang), sin(ang - w_ang)) * r_len,
			c + Vector2(cos(ang + w_ang), sin(ang + w_ang)) * r_len,
		])
		draw_grad_poly(ci, ray, Color(1.0, 0.75, 0.28, 0.0), Color(1.0, 0.85, 0.98, 0.48))

	var x0: float = rect.position.x + rect.size.x * 0.14
	var x1: float = rect.end.x - rect.size.x * 0.14
	var ym: float = c.y
	var y1: float = rect.end.y - 4.0

	# Tilted open lid behind glow with forged gold-iron bands & rivets
	var lid_top_y: float = rect.position.y + rect.size.y * 0.15
	var lid: PackedVector2Array = PackedVector2Array([
		Vector2(x0 + 4.0, ym),
		Vector2(x0 - 7.0, lid_top_y),
		Vector2(x1 + 7.0, lid_top_y),
		Vector2(x1 - 4.0, ym),
	])
	draw_grad_poly(ci, lid, Color("#78350F"), Color("#D97706"))
	for lsx: float in [x0 + 9.0, x1 - 19.0]:
		var l_band: PackedVector2Array = PackedVector2Array([
			Vector2(lsx, ym - 1.0),
			Vector2(lsx - 3.0, lid_top_y + 1.0),
			Vector2(lsx + 7.0, lid_top_y + 1.0),
			Vector2(lsx + 10.0, ym - 1.0),
		])
		draw_grad_poly(ci, l_band, Color("#FEF08A"), Color("#B45309"))
		ci.draw_polyline(close_polyline(l_band), Color("#451A03"), 1.2, true)
		draw_rivet(ci, Vector2(lsx + 3.5, lerpf(lid_top_y, ym, 0.45)), 2.2, true)
	# Lid crest jewel
	draw_gem_3d(ci, Vector2(c.x, lerpf(lid_top_y, ym, 0.36)), 6.2, Color("#EC4899"))
	ci.draw_polyline(close_polyline(lid), Color("#FDE047"), 2.8, true)

	# Dark chest interior rim + soft multi-step concentric golden/amber glow rings
	var cavity_pts: PackedVector2Array = PackedVector2Array([
		Vector2(x0 + 3.0, ym),
		Vector2(x0 + 9.0, ym - 15.0),
		Vector2(x1 - 9.0, ym - 15.0),
		Vector2(x1 - 3.0, ym),
	])
	draw_grad_poly(ci, cavity_pts, Color("#1A0F0A"), Color("#451A03"))
	ci.draw_polyline(close_polyline(cavity_pts), Color("#F59E0B"), 2.0, true)

	var glow_c: Vector2 = c + Vector2(0.0, -12.0)
	var glow_steps: Array[Array] = [
		[rect.size.x * 0.44, Color(0.98, 0.72, 0.16, 0.06)],
		[rect.size.x * 0.35, Color(0.99, 0.80, 0.20, 0.12)],
		[rect.size.x * 0.27, Color(0.99, 0.88, 0.28, 0.22)],
		[rect.size.x * 0.19, Color(1.00, 0.95, 0.56, 0.34)],
	]
	for gs: Array in glow_steps:
		ci.draw_circle(glow_c, float(gs[0]), gs[1] as Color)

	# Faceted treasure pile: Ruby, Sapphire, Emerald & 3D Gold Coins floating from cavity
	var bob1: float = sin(phase_rad * 2.5) * 4.0
	var bob2: float = cos(phase_rad * 2.8) * 4.5
	var bob3: float = sin(phase_rad * 2.1 + 1.1) * 3.5
	draw_gem_3d(ci, c + Vector2(-36.0, -10.0 + bob3), 9.5, Color("#38BDF8"))
	draw_coin_3d(ci, c + Vector2(-20.0, -16.0 + bob1), 11.5)
	draw_gem_3d(ci, c + Vector2(0.0, -25.0 + bob2), 14.0, Color("#22C55E"))
	draw_coin_3d(ci, c + Vector2(20.0, -14.0 - bob1), 11.5)
	draw_gem_3d(ci, c + Vector2(36.0, -11.0 - bob3), 9.5, Color("#EF4444"))

	# Wooden + Beveled Iron/Gold Banded Base with Ornate Lockplate in front
	var base: PackedVector2Array = PackedVector2Array([
		Vector2(x0, ym), Vector2(x1, ym), Vector2(x1 - 8.0, y1), Vector2(x0 + 8.0, y1)
	])
	draw_grad_poly(ci, base, Color("#B45309"), Color("#451A03"))
	var plank_y: float = lerpf(ym, y1, 0.52)
	ci.draw_line(Vector2(x0 + 5.0, plank_y), Vector2(x1 - 5.0, plank_y), Color(0, 0, 0, 0.38), 1.6)
	# Top gold-trimmed lip bar across chest front
	var lip_bar: PackedVector2Array = PackedVector2Array([
		Vector2(x0 - 1.5, ym - 1.5),
		Vector2(x1 + 1.5, ym - 1.5),
		Vector2(x1 + 0.5, ym + 5.5),
		Vector2(x0 - 0.5, ym + 5.5),
	])
	draw_grad_poly(ci, lip_bar, Color("#FEF08A"), Color("#B45309"))
	ci.draw_polyline(close_polyline(lip_bar), Color("#271505"), 1.3, true)
	# Twin beveled forged-steel & gold straps with rivets
	for sx: float in [x0 + 8.0, x1 - 20.0]:
		var strap: PackedVector2Array = PackedVector2Array([
			Vector2(sx, ym), Vector2(sx + 12.0, ym), Vector2(sx + 9.5, y1), Vector2(sx + 2.5, y1)
		])
		draw_grad_poly(ci, strap, Color("#F8FAFC"), Color("#475569"))
		ci.draw_line(Vector2(sx + 2.0, ym + 1.0), Vector2(sx + 3.8, y1 - 1.0), Color(1, 1, 1, 0.45), 1.4)
		ci.draw_polyline(close_polyline(strap), Color("#09070F"), 1.3, true)
		draw_rivet(ci, Vector2(sx + 6.0, lerpf(ym, y1, 0.28)), 2.2, true)
		draw_rivet(ci, Vector2(sx + 6.0, lerpf(ym, y1, 0.74)), 2.2, true)
	# Ornate Beveled Golden Lockplate & Keyhole Clasp
	var lp_cx: float = c.x
	var lp_cy: float = ym + (y1 - ym) * 0.34
	var lock_pts: PackedVector2Array = PackedVector2Array([
		Vector2(lp_cx - 12.0, ym - 2.0),
		Vector2(lp_cx + 12.0, ym - 2.0),
		Vector2(lp_cx + 14.0, lp_cy),
		Vector2(lp_cx, lp_cy + 13.0),
		Vector2(lp_cx - 14.0, lp_cy),
	])
	ci.draw_colored_polygon(shift_poly(lock_pts, Vector2(0.0, 2.5)), Color(0, 0, 0, 0.55))
	draw_grad_poly(ci, lock_pts, Color("#FEF9C3"), Color("#B45309"))
	var lock_in: PackedVector2Array = PackedVector2Array()
	for p_l: Vector2 in lock_pts:
		lock_in.append(Vector2(lp_cx, lp_cy) + (p_l - Vector2(lp_cx, lp_cy)) * 0.74)
	draw_grad_poly(ci, lock_in, Color("#F59E0B"), Color("#78350F"))
	ci.draw_polyline(close_polyline(lock_pts), Color("#271505"), 1.6, true)
	ci.draw_circle(Vector2(lp_cx, lp_cy - 1.5), 2.8, Color("#09070F"))
	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(lp_cx - 1.6, lp_cy - 0.5),
		Vector2(lp_cx + 1.6, lp_cy - 0.5),
		Vector2(lp_cx + 2.6, lp_cy + 6.0),
		Vector2(lp_cx - 2.6, lp_cy + 6.0),
	]), Color("#09070F"))
	ci.draw_polyline(close_polyline(base), Color("#09070F"), 2.0, true)


static func draw_card_back(ci: CanvasItem, rect: Rect2, is_red: bool = false) -> void:
	# Ornate Castle Crush Blue/Red Shield Card Back
	ci.draw_rect(Rect2(rect.position + Vector2(0, 3), rect.size), Color(0, 0, 0, 0.52))
	var rim_top: Color = Color("#FDE047") if not is_red else Color("#F8FAFC")
	var rim_bot: Color = Color("#B45309") if not is_red else Color("#94A3B8")
	var outer: PackedVector2Array = chamfer_poly(rect, 4.0)
	draw_grad_poly(ci, outer, rim_top, rim_bot)

	var in_r: Rect2 = rect.grow(-3.0)
	var bg_top: Color = Color("#2563EB") if not is_red else Color("#EF4444")
	var bg_bot: Color = Color("#1E3A8A") if not is_red else Color("#7F1D1D")
	draw_grad_poly(ci, chamfer_poly(in_r, 2.5), bg_top, bg_bot)

	# Diamond lattice pattern
	var c: Vector2 = rect.get_center()
	var s: float = minf(rect.size.x, rect.size.y) * 0.34
	var sh_pts: PackedVector2Array = PackedVector2Array([
		c + Vector2(-s, -s * 0.65),
		c + Vector2(s, -s * 0.65),
		c + Vector2(s * 0.82, s * 0.35),
		c + Vector2(0.0, s * 1.05),
		c + Vector2(-s * 0.82, s * 0.35),
	])
	draw_grad_poly(ci, sh_pts, Color("#FEF08A") if not is_red else Color("#FCA5A5"), Color("#D97706") if not is_red else Color("#991B1B"))
	var sh_in: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in sh_pts:
		sh_in.append(c + (p - c) * 0.72)
	draw_grad_poly(ci, sh_in, Color("#1D4ED8") if not is_red else Color("#B91C1C"), Color("#0F172A"))
	ci.draw_polyline(close_polyline(outer), Color("#09070F"), 1.5, true)


static func draw_emblem(ci: CanvasItem, rect: Rect2, kind: String) -> void:
	var c: Vector2 = rect.get_center()
	var s: float = minf(rect.size.x, rect.size.y) * 0.5
	match kind:
		"victory_v":
			var v_pts: PackedVector2Array = PackedVector2Array([
				c + Vector2(-s * 0.85, -s * 0.55),
				c + Vector2(-s * 0.32, -s * 0.55),
				c + Vector2(0.0, s * 0.22),
				c + Vector2(s * 0.32, -s * 0.55),
				c + Vector2(s * 0.85, -s * 0.55),
				c + Vector2(0.0, s * 0.82),
			])
			ci.draw_colored_polygon(shift_poly(v_pts, Vector2(0, 2.5)), Color(0, 0, 0, 0.55))
			draw_grad_poly(ci, v_pts, Color("#FEF08A"), Color("#D97706"))
			ci.draw_polyline(close_polyline(v_pts), Color("#451A03"), 1.6, true)
		"twin_chests":
			draw_chest(ci, Rect2(c.x - s * 0.25, c.y - s * 0.78, s * 1.15, s * 0.98), "wood")
			draw_chest(ci, Rect2(c.x - s * 0.92, c.y - s * 0.32, s * 1.18, s * 1.02), "gold")
		"treasure_pile":
			# Fanned gold cards + emeralds + stacked 3D gold coins (Store plaque!)
			draw_card_back(ci, Rect2(c.x + s * 0.15, c.y - s * 0.15, s * 0.65, s * 0.75), false)
			for dy: float in [0.22, 0.02, -0.18, -0.38]:
				draw_coin_3d(ci, c + Vector2(0.0, dy * s), s * 0.32)
			for dy2: float in [0.30, 0.10]:
				draw_coin_3d(ci, c + Vector2(-s * 0.42, dy2 * s), s * 0.30)
			draw_gem_3d(ci, c + Vector2(-s * 0.62, s * 0.28), s * 0.34, Color("#22C55E"))
			draw_gem_3d(ci, c + Vector2(s * 0.52, s * 0.26), s * 0.30, Color("#22C55E"))
		"deck_anvil":
			# 3 fanned blue shield cards + 3D blacksmith anvil & hammer (Deck & Forge plaque!)
			for idx: int in range(3):
				var ox: float = (-0.85 + float(idx) * 0.42) * s
				var oy: float = absf(float(idx - 1)) * 0.12 * s
				draw_card_back(ci, Rect2(c.x + ox - s * 0.28, c.y - s * 0.62 + oy, s * 0.56, s * 0.76), false)
			# Anvil on right
			var ax: float = c.x + s * 0.56
			var ay: float = c.y + s * 0.12
			var anvil: PackedVector2Array = PackedVector2Array([
				Vector2(ax - s * 0.48, ay - s * 0.22),
				Vector2(ax + s * 0.42, ay - s * 0.22),
				Vector2(ax + s * 0.24, ay + s * 0.06),
				Vector2(ax + s * 0.36, ay + s * 0.36),
				Vector2(ax - s * 0.36, ay + s * 0.36),
				Vector2(ax - s * 0.22, ay + s * 0.06),
			])
			draw_grad_poly(ci, anvil, Color("#CBD5E1"), Color("#334155"))
			ci.draw_polyline(close_polyline(anvil), Color("#09070F"), 1.5, true)
			# Hammer above anvil
			ci.draw_line(Vector2(ax - s * 0.25, ay - s * 0.62), Vector2(ax + s * 0.15, ay - s * 0.24), Color("#92400E"), 3.5)
			ci.draw_rect(Rect2(ax - s * 0.38, ay - s * 0.74, s * 0.32, s * 0.18), Color("#94A3B8"))
		"coin_stack":
			for i: int in range(5):
				draw_coin_3d(ci, c + Vector2(-s * 0.26, (0.42 - float(i) * 0.22) * s), s * 0.36)
			for j: int in range(3):
				draw_coin_3d(ci, c + Vector2(s * 0.28, (0.46 - float(j) * 0.22) * s), s * 0.36)
		"arcane_piggy":
			# Teal & Gold Vault Reliquary (Kho Tinh Hoa / Piggy Bank)
			ci.draw_circle(c, s * 0.88, Color(0.22, 0.88, 0.98, 0.18))
			var v_pts: PackedVector2Array = PackedVector2Array([
				c + Vector2(-s * 0.68, -s * 0.38),
				c + Vector2(0.0, -s * 0.72),
				c + Vector2(s * 0.68, -s * 0.38),
				c + Vector2(s * 0.76, s * 0.36),
				c + Vector2(0.0, s * 0.68),
				c + Vector2(-s * 0.76, s * 0.36),
			])
			draw_grad_poly(ci, v_pts, Color("#2DD4BF"), Color("#115E59"))
			ci.draw_polyline(close_polyline(v_pts), Color("#FACC15"), 3.0, true)
			draw_coin_3d(ci, c, s * 0.34)
		"dock_mail":
			var er: Rect2 = Rect2(c.x - s * 0.76, c.y - s * 0.54, s * 1.52, s * 1.08)
			ci.draw_rect(Rect2(er.position + Vector2(0, 2), er.size), Color(0, 0, 0, 0.45))
			draw_grad_poly(ci, chamfer_poly(er, 3.0), Color("#F8FAFC"), Color("#CBD5E1"))
			var flap: PackedVector2Array = PackedVector2Array([er.position, Vector2(er.end.x, er.position.y), c + Vector2(0, s * 0.12)])
			draw_grad_poly(ci, flap, Color("#E2E8F0"), Color("#94A3B8"))
			ci.draw_polyline(close_polyline(flap), Color("#475569"), 1.5, true)
			ci.draw_circle(c + Vector2(0, s * 0.08), s * 0.22, Color("#2563EB"))
			ci.draw_rect(er, Color("#09070F"), false, 1.6)
		"dock_target":
			ci.draw_circle(c + Vector2(0, 2), s * 0.76, Color(0, 0, 0, 0.48))
			ci.draw_circle(c, s * 0.76, Color("#DC2626"))
			ci.draw_circle(c, s * 0.54, Color("#F8FAFC"))
			ci.draw_circle(c, s * 0.34, Color("#DC2626"))
			ci.draw_circle(c, s * 0.15, Color("#FACC15"))
			ci.draw_arc(c, s * 0.76, 0, TAU, 20, Color("#09070F"), 1.8)
			ci.draw_line(c + Vector2(s * 0.78, -s * 0.78), c, Color("#FEF08A"), 3.0)
		"dock_clan":
			draw_crown_shield(ci, c + Vector2(0, s * 0.06), s * 0.78, Color("#1D4ED8"), Color("#FACC15"))
			ci.draw_line(c + Vector2(0, -s * 0.56), c + Vector2(0, s * 0.58), Color("#F8FAFC"), 3.2)
			ci.draw_line(c + Vector2(-s * 0.28, -s * 0.20), c + Vector2(s * 0.28, -s * 0.20), Color("#FACC15"), 3.0)
		"dock_scroll":
			var sr: Rect2 = Rect2(c.x - s * 0.54, c.y - s * 0.72, s * 1.08, s * 1.44)
			draw_grad_poly(ci, chamfer_poly(sr, 3.0), Color("#FEF3C7"), Color("#D97706"))
			ci.draw_rect(Rect2(sr.position.x - 3.0, sr.position.y, sr.size.x + 6.0, 6.0), Color("#92400E"))
			ci.draw_rect(Rect2(sr.position.x - 3.0, sr.end.y - 6.0, sr.size.x + 6.0, 6.0), Color("#92400E"))
			for ly: float in [-0.25, 0.0, 0.25]:
				ci.draw_line(c + Vector2(-s * 0.30, ly * s), c + Vector2(s * 0.30, ly * s), Color("#78350F"), 2.0)
			ci.draw_rect(sr, Color("#09070F"), false, 1.5)
		"dock_shop":
			draw_gem_3d(ci, c + Vector2(-s * 0.26, s * 0.14), s * 0.48, Color("#22C55E"))
			draw_coin_3d(ci, c + Vector2(s * 0.30, s * 0.22), s * 0.40)
			draw_gem_3d(ci, c + Vector2(s * 0.14, -s * 0.28), s * 0.38, Color("#38BDF8"))
		"dock_trophy":
			draw_trophy_3d(ci, c, s * 0.88)
