class_name CcDraw
extends RefCounted
## Shared procedural vector drawing helpers for Castle Crush / UI-baseline beveled fantasy widgets.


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


static func draw_beveled_octagon(
	ci: CanvasItem,
	rect: Rect2,
	cut: float,
	face_col: Color,
	top_hi: Color,
	bot_lip: Color,
	rim_col: Color,
	rim_width: float = 3.0,
	pressed: bool = false,
) -> void:
	var lip_h: float = 2.0 if pressed else 6.0
	var shadow_rect: Rect2 = Rect2(rect.position + Vector2(0.0, 3.0), rect.size)
	ci.draw_colored_polygon(chamfer_poly(shadow_rect, cut), Color(0.02, 0.01, 0.05, 0.52))

	# Outer gold/metal rim fill
	ci.draw_colored_polygon(chamfer_poly(rect, cut), rim_col)

	var inner: Rect2 = rect.grow(-rim_width)
	var icut: float = maxf(2.0, cut - rim_width * 0.7)
	# Bottom 3D lip
	ci.draw_colored_polygon(chamfer_poly(inner, icut), bot_lip)

	# Main face shifted above lip
	var face_rect: Rect2 = Rect2(inner.position + Vector2(0.0, 2.0 if pressed else 0.0), Vector2(inner.size.x, maxf(8.0, inner.size.y - lip_h)))
	ci.draw_colored_polygon(chamfer_poly(face_rect, icut), face_col)

	# Top bevel highlight facet
	var hi_h: float = minf(face_rect.size.y * 0.36, 18.0)
	var hi_pts: PackedVector2Array = PackedVector2Array([
		Vector2(face_rect.position.x + icut, face_rect.position.y + 1.0),
		Vector2(face_rect.end.x - icut, face_rect.position.y + 1.0),
		Vector2(face_rect.end.x - 2.0, face_rect.position.y + minf(icut, hi_h)),
		Vector2(face_rect.position.x + 2.0, face_rect.position.y + minf(icut, hi_h)),
	])
	ci.draw_colored_polygon(hi_pts, Color(top_hi.r, top_hi.g, top_hi.b, 0.42))

	# Crisp dark outer hairline
	ci.draw_polyline(close_polyline(chamfer_poly(rect, cut)), Color(0.06, 0.04, 0.10, 0.88), 1.5, true)


static func draw_mana_hex(ci: CanvasItem, center: Vector2, radius: float, active: bool = true, empty_slot: bool = false) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(6):
		var ang: float = -PI * 0.5 + float(i) * (TAU / 6.0)
		pts.append(center + Vector2(cos(ang), sin(ang) * 1.06) * radius)

	# Drop shadow
	var sh_pts: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in pts:
		sh_pts.append(p + Vector2(0.0, 2.0))
	ci.draw_colored_polygon(sh_pts, Color(0.0, 0.0, 0.0, 0.55))

	if empty_slot:
		ci.draw_colored_polygon(pts, Color("#182235"))
		var in_pts_e: PackedVector2Array = PackedVector2Array()
		for p: Vector2 in pts:
			in_pts_e.append(center + (p - center) * 0.78)
		ci.draw_colored_polygon(in_pts_e, Color("#0E1525"))
		ci.draw_polyline(close_polyline(pts), Color("#475569"), 1.6, true)
		return

	var outer_c: Color = Color("#082F49") if active else Color("#1E293B")
	var mid_c: Color = Color("#0284C7") if active else Color("#64748B")
	var hi_c: Color = Color("#7DD3FC") if active else Color("#CBD5E1")
	var dark_c: Color = Color("#0369A1") if active else Color("#475569")

	ci.draw_colored_polygon(pts, outer_c)

	var inner: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in pts:
		inner.append(center + (p - center) * 0.88)
	ci.draw_colored_polygon(inner, mid_c)

	# Upper-left crystal facets
	ci.draw_colored_polygon(PackedVector2Array([center, inner[5], inner[0], inner[1]]), hi_c)
	# Lower-right crystal facets
	ci.draw_colored_polygon(PackedVector2Array([center, inner[2], inner[3], inner[4]]), dark_c)

	var core: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in pts:
		core.append(center + (p - center) * 0.54)
	ci.draw_colored_polygon(core, Color("#0EA5E9") if active else Color("#94A3B8"))
	ci.draw_polyline(close_polyline(inner), Color(1.0, 1.0, 1.0, 0.45), 1.2, true)


static func draw_crown_shield(ci: CanvasItem, center: Vector2, radius: float, fill_col: Color, rim_col: Color) -> void:
	# Shield base + 3-point royal crown matching UI-baseline Castle Level badge
	var r: float = radius
	var shield: PackedVector2Array = PackedVector2Array([
		center + Vector2(-r * 0.82, -r * 0.25),
		center + Vector2(r * 0.82, -r * 0.25),
		center + Vector2(r * 0.68, r * 0.48),
		center + Vector2(0.0, r * 0.98),
		center + Vector2(-r * 0.68, r * 0.48),
	])
	ci.draw_colored_polygon(shield, rim_col)
	var s_in: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in shield:
		s_in.append(center + (p - center) * 0.82)
	ci.draw_colored_polygon(s_in, fill_col)

	var crown: PackedVector2Array = PackedVector2Array([
		center + Vector2(-r * 0.85, -r * 0.18),
		center + Vector2(-r * 0.98, -r * 0.82),
		center + Vector2(-r * 0.42, -r * 0.44),
		center + Vector2(0.0, -r * 0.96),
		center + Vector2(r * 0.42, -r * 0.44),
		center + Vector2(r * 0.98, -r * 0.82),
		center + Vector2(r * 0.85, -r * 0.18),
	])
	ci.draw_colored_polygon(crown, rim_col)
	var c_in: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in crown:
		c_in.append(center + Vector2(0.0, -r * 0.45) + (p - (center + Vector2(0.0, -r * 0.45))) * 0.78)
	ci.draw_colored_polygon(c_in, fill_col.lightened(0.18))
	ci.draw_polyline(close_polyline(crown), Color("#0F172A"), 1.6, true)
	ci.draw_polyline(close_polyline(shield), Color("#0F172A"), 1.6, true)


static func draw_diamond_plus(ci: CanvasItem, center: Vector2, radius: float) -> void:
	var pts: PackedVector2Array = PackedVector2Array([
		center + Vector2(0.0, -radius),
		center + Vector2(radius, 0.0),
		center + Vector2(0.0, radius),
		center + Vector2(-radius, 0.0),
	])
	ci.draw_colored_polygon(pts, Color("#14532D"))
	var in_pts: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in pts:
		in_pts.append(center + (p - center) * 0.84)
	ci.draw_colored_polygon(in_pts, Color("#22C55E"))
	ci.draw_colored_polygon(PackedVector2Array([center, in_pts[3], in_pts[0], in_pts[1]]), Color("#4ADE80"))
	var w: float = radius * 0.22
	var l: float = radius * 0.48
	ci.draw_rect(Rect2(center.x - l, center.y - w, l * 2.0, w * 2.0), Color("#FFFFFF"))
	ci.draw_rect(Rect2(center.x - w, center.y - l, w * 2.0, l * 2.0), Color("#FFFFFF"))
	ci.draw_polyline(close_polyline(pts), Color("#86EFAC"), 1.5, true)


static func draw_chest(ci: CanvasItem, rect: Rect2, tier: String = "silver") -> void:
	var body_c: Color = Color("#3B82F6")
	var trim_c: Color = Color("#CBD5E1")
	if tier == "gold" or tier == "ready":
		body_c = Color("#D97706")
		trim_c = Color("#FDE047")
	elif tier == "wood":
		body_c = Color("#92400E")
		trim_c = Color("#94A3B8")
	elif tier == "magic":
		body_c = Color("#9333EA")
		trim_c = Color("#FACC15")

	var lid_r: Rect2 = Rect2(rect.position.x + 2.0, rect.position.y + 3.0, rect.size.x - 4.0, rect.size.y * 0.44)
	var base_r: Rect2 = Rect2(rect.position.x + 3.0, rect.position.y + rect.size.y * 0.44, rect.size.x - 6.0, rect.size.y * 0.52)
	ci.draw_rect(Rect2(base_r.position + Vector2(0.0, 3.0), base_r.size), Color(0, 0, 0, 0.42))
	ci.draw_rect(base_r, body_c.darkened(0.18))
	ci.draw_rect(lid_r, body_c.lightened(0.12))
	# Metal straps
	var strap_w: float = maxf(4.0, rect.size.x * 0.13)
	ci.draw_rect(Rect2(rect.position.x + 5.0, lid_r.position.y, strap_w, lid_r.size.y + base_r.size.y), trim_c)
	ci.draw_rect(Rect2(rect.end.x - 5.0 - strap_w, lid_r.position.y, strap_w, lid_r.size.y + base_r.size.y), trim_c)
	ci.draw_rect(Rect2(lid_r.position.x, base_r.position.y - 2.0, lid_r.size.x, 4.0), Color("#1E293B"))
	# Center keyhole clasp
	var clasp: Rect2 = Rect2(rect.get_center().x - 6.0, base_r.position.y - 6.0, 12.0, 14.0)
	ci.draw_rect(clasp, Color("#FACC15"))
	ci.draw_circle(clasp.get_center(), 2.2, Color("#0F172A"))
	ci.draw_rect(Rect2(lid_r.position, Vector2(lid_r.size.x, base_r.end.y - lid_r.position.y)), Color("#0F172A"), false, 1.8)
