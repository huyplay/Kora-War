class_name CcSpellArt
extends Control
## Rich multi-layered procedural vector + GPU gradient artwork for all 8 Kora War spells,
## replacing low-res stretched 24px SVGs with high-depth Castle Crush spell card illustrations.

var spell_id: String = "fire"
var desaturated: bool = false


func _init(p_spell_id: String = "fire") -> void:
	spell_id = p_spell_id
	mouse_filter = Control.MOUSE_FILTER_IGNORE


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


func _draw() -> void:
	var r: Rect2 = Rect2(Vector2.ZERO, size)
	if r.size.x < 8.0 or r.size.y < 8.0:
		return
	var c: Vector2 = Vector2(r.size.x * 0.5, r.size.y * 0.47)
	var s: float = minf(r.size.x, r.size.y) * 0.44

	# 1. Deep painted elemental sky backdrop
	var sky_top: Color = Color("#1E1B4B")
	var sky_bot: Color = Color("#090712")
	var glow_col: Color = Color("#38BDF8")
	match spell_id:
		"fire":
			sky_top = Color("#450A0A")
			sky_bot = Color("#16060A")
			glow_col = Color("#F97316")
		"ice":
			sky_top = Color("#082F49")
			sky_bot = Color("#061326")
			glow_col = Color("#38BDF8")
		"lightning":
			sky_top = Color("#1E1B4B")
			sky_bot = Color("#09081A")
			glow_col = Color("#60A5FA")
		"wind":
			sky_top = Color("#064E3B")
			sky_bot = Color("#051B18")
			glow_col = Color("#34D399")
		"heal":
			sky_top = Color("#14532D")
			sky_bot = Color("#071C12")
			glow_col = Color("#4ADE80")
		"shield":
			sky_top = Color("#1E3A8A")
			sky_bot = Color("#0B132B")
			glow_col = Color("#FACC15")
		"haste":
			sky_top = Color("#78350F")
			sky_bot = Color("#1C0F06")
			glow_col = Color("#FBBF24")
		"weaken":
			sky_top = Color("#3B0764")
			sky_bot = Color("#140520")
			glow_col = Color("#E879F9")

	CcDraw.draw_grad_poly(self, PackedVector2Array([
		Vector2.ZERO, Vector2(r.size.x, 0.0), r.size, Vector2(0.0, r.size.y)
	]), _c(sky_top), _c(sky_bot))

	# Radial aura discs + sun-rays
	draw_circle(c, s * 1.12, _c(Color(glow_col.r, glow_col.g, glow_col.b, 0.22)))
	draw_circle(c, s * 0.78, _c(Color(glow_col.r, glow_col.g, glow_col.b, 0.32)))
	for i: int in range(8):
		var a: float = float(i) * TAU / 8.0 + 0.25
		var ray: PackedVector2Array = PackedVector2Array([
			c,
			c + Vector2(cos(a - 0.10), sin(a - 0.10)) * s * 1.25,
			c + Vector2(cos(a + 0.10), sin(a + 0.10)) * s * 1.25,
		])
		draw_colored_polygon(ray, _c(Color(glow_col.r, glow_col.g, glow_col.b, 0.14)))

	# 2. Bespoke Multi-Layer Heroic Spell Illustration
	match spell_id:
		"fire":
			# Blazing Meteor Comet plunging diagonally!
			var tail: PackedVector2Array = PackedVector2Array([
				c + Vector2(-s * 0.45, s * 0.48),
				c + Vector2(-s * 0.72, -s * 0.25),
				c + Vector2(s * 0.58, -s * 0.95),
				c + Vector2(s * 0.88, -s * 0.52),
				c + Vector2(s * 0.35, s * 0.52),
			])
			CcDraw.draw_grad_poly(self, tail, _c(Color("#EF4444")), _c(Color("#FEF08A")))
			var inner_tail: PackedVector2Array = PackedVector2Array([
				c + Vector2(-s * 0.28, s * 0.36),
				c + Vector2(-s * 0.40, -s * 0.10),
				c + Vector2(s * 0.42, -s * 0.65),
				c + Vector2(s * 0.18, s * 0.36),
			])
			CcDraw.draw_grad_poly(self, inner_tail, _c(Color("#FB923C")), _c(Color("#FFFFFF")))
			var mc: Vector2 = c + Vector2(-s * 0.12, s * 0.22)
			draw_circle(mc, s * 0.52, _c(Color("#DC2626")))
			draw_circle(mc, s * 0.40, _c(Color("#F97316")))
			draw_circle(mc + Vector2(-s * 0.05, s * 0.04), s * 0.25, _c(Color("#FEF08A")))
			draw_circle(mc + Vector2(-s * 0.08, s * 0.06), s * 0.13, _c(Color("#FFFFFF")))
		"ice":
			# 3 Crystalline 3D Glacial Spires + Frost Nova Star
			for spec: Array in [[-0.44, 0.12, 0.68], [0.44, 0.14, 0.66], [0.0, 0.0, 0.98]]:
				var ox: float = float(spec[0]) * s
				var oy: float = float(spec[1]) * s
				var sc: float = float(spec[2]) * s
				var shard: PackedVector2Array = PackedVector2Array([
					c + Vector2(ox, oy - sc * 0.92),
					c + Vector2(ox + sc * 0.38, oy - sc * 0.15),
					c + Vector2(ox + sc * 0.26, oy + sc * 0.72),
					c + Vector2(ox - sc * 0.26, oy + sc * 0.72),
					c + Vector2(ox - sc * 0.38, oy - sc * 0.15),
				])
				CcDraw.draw_grad_poly(self, shard, _c(Color("#E0F2FE")), _c(Color("#0284C7")))
				draw_colored_polygon(PackedVector2Array([shard[0], shard[4], c + Vector2(ox, oy + sc * 0.65)]), _c(Color(1, 1, 1, 0.45)))
				draw_polyline(CcDraw.close_polyline(shard), _c(Color("#0C4A6E")), 1.6, true)
		"lightning":
			# Jagged Sky-Shattering Thunderbolt + Ground Plasma Ring
			draw_arc(c + Vector2(0, s * 0.68), s * 0.58, 0, TAU, 20, _c(Color("#38BDF8")), 2.6)
			var bolt: PackedVector2Array = PackedVector2Array([
				c + Vector2(s * 0.28, -s * 0.96),
				c + Vector2(-s * 0.42, -s * 0.06),
				c + Vector2(s * 0.06, -s * 0.06),
				c + Vector2(-s * 0.34, s * 0.86),
				c + Vector2(s * 0.48, -s * 0.16),
				c + Vector2(0.0, -s * 0.16),
			])
			draw_colored_polygon(CcDraw.shift_poly(bolt, Vector2(0, 3)), _c(Color(0.15, 0.45, 0.98, 0.65)))
			CcDraw.draw_grad_poly(self, bolt, _c(Color("#FFFFFF")), _c(Color("#38BDF8")))
			draw_polyline(CcDraw.close_polyline(bolt), _c(Color("#FEF08A")), 1.8, true)
		"wind":
			# Swirling Emerald Tempest Cyclone Blades
			for idx: int in range(4):
				var y_off: float = (-0.52 + float(idx) * 0.34) * s
				var w_rad: float = (0.86 - float(idx) * 0.14) * s
				draw_arc(c + Vector2(0.0, y_off), w_rad, -0.3, PI + 0.5, 16, _c(Color("#34D399")), 5.5 - float(idx) * 0.8)
				draw_arc(c + Vector2(0.0, y_off - 2.0), w_rad * 0.92, 0.0, PI, 14, _c(Color("#ECFDF5")), 2.4)
		"heal":
			# Radiant Sanctuary Cross with Beveled Gold Rim & Light Diamonds
			var cw: float = s * 0.34
			var cl: float = s * 0.82
			var cross_pts: PackedVector2Array = PackedVector2Array([
				c + Vector2(-cw, -cl), c + Vector2(cw, -cl),
				c + Vector2(cw, -cw), c + Vector2(cl, -cw),
				c + Vector2(cl, cw), c + Vector2(cw, cw),
				c + Vector2(cw, cl), c + Vector2(-cw, cl),
				c + Vector2(-cw, cw), c + Vector2(-cl, cw),
				c + Vector2(-cl, -cw), c + Vector2(-cw, -cw),
			])
			draw_colored_polygon(CcDraw.shift_poly(cross_pts, Vector2(0, 3)), _c(Color(0, 0, 0, 0.5)))
			CcDraw.draw_grad_poly(self, cross_pts, _c(Color("#FEF08A")), _c(Color("#16A34A")))
			var c_in: PackedVector2Array = PackedVector2Array()
			for p: Vector2 in cross_pts:
				c_in.append(c + (p - c) * 0.78)
			CcDraw.draw_grad_poly(self, c_in, _c(Color("#FFFFFF")), _c(Color("#4ADE80")))
			draw_polyline(CcDraw.close_polyline(cross_pts), _c(Color("#052E16")), 1.8, true)
		"shield":
			# Gold-Rimmed Royal Aether Bastion Shield
			var sh: PackedVector2Array = PackedVector2Array([
				c + Vector2(-s * 0.76, -s * 0.68),
				c + Vector2(0.0, -s * 0.84),
				c + Vector2(s * 0.76, -s * 0.68),
				c + Vector2(s * 0.66, s * 0.22),
				c + Vector2(0.0, s * 0.92),
				c + Vector2(-s * 0.66, s * 0.22),
			])
			draw_colored_polygon(CcDraw.shift_poly(sh, Vector2(0, 3)), _c(Color(0, 0, 0, 0.55)))
			CcDraw.draw_grad_poly(self, sh, _c(Color("#FEF08A")), _c(Color("#B45309")))
			var s_in: PackedVector2Array = PackedVector2Array()
			for p: Vector2 in sh:
				s_in.append(c + (p - c) * 0.80)
			CcDraw.draw_grad_poly(self, s_in, _c(Color("#38BDF8")), _c(Color("#1D4ED8")))
			draw_colored_polygon(PackedVector2Array([c, s_in[0], s_in[1], s_in[2]]), _c(Color(1, 1, 1, 0.30)))
			draw_polyline(CcDraw.close_polyline(sh), _c(Color("#451A03")), 1.8, true)
		"haste":
			# 3 Surging Golden-Winged Chrono Chevrons
			for idx: int in range(3):
				var cy_o: float = (0.42 - float(idx) * 0.44) * s
				var chv: PackedVector2Array = PackedVector2Array([
					c + Vector2(-s * 0.68, cy_o + s * 0.28),
					c + Vector2(0.0, cy_o - s * 0.26),
					c + Vector2(s * 0.68, cy_o + s * 0.28),
					c + Vector2(s * 0.42, cy_o + s * 0.44),
					c + Vector2(0.0, cy_o + s * 0.08),
					c + Vector2(-s * 0.42, cy_o + s * 0.44),
				])
				CcDraw.draw_grad_poly(self, chv, _c(Color("#FEF9C3")), _c(Color("#D97706")))
				draw_polyline(CcDraw.close_polyline(chv), _c(Color("#451A03")), 1.5, true)
		"weaken":
			# Cursed Amethyst Hex Chains & Sundered Sword
			draw_line(c + Vector2(-s * 0.72, -s * 0.68), c + Vector2(s * 0.72, s * 0.68), _c(Color("#E879F9")), 4.5)
			draw_line(c + Vector2(s * 0.72, -s * 0.68), c + Vector2(-s * 0.72, s * 0.68), _c(Color("#E879F9")), 4.5)
			var hex_blade: PackedVector2Array = PackedVector2Array([
				c + Vector2(0.0, -s * 0.84),
				c + Vector2(s * 0.24, -s * 0.12),
				c + Vector2(-s * 0.06, s * 0.04),
				c + Vector2(s * 0.20, s * 0.16),
				c + Vector2(0.0, s * 0.82),
				c + Vector2(-s * 0.24, s * 0.10),
			])
			CcDraw.draw_grad_poly(self, hex_blade, _c(Color("#FCA5A5")), _c(Color("#991B1B")))
			draw_polyline(CcDraw.close_polyline(hex_blade), _c(Color("#09070F")), 1.6, true)

	# 3. Diagonal Glass Sheen + Dark Inner Frame Vignette (matches hero card_portrait.gdshader!)
	var sheen: PackedVector2Array = PackedVector2Array([
		Vector2(r.size.x * 0.18, 0.0),
		Vector2(r.size.x * 0.56, 0.0),
		Vector2(0.0, r.size.y * 0.62),
		Vector2(0.0, r.size.y * 0.22),
	])
	draw_colored_polygon(sheen, Color(1.0, 1.0, 1.0, 0.26 if desaturated else 0.12))
	draw_rect(r.grow(-1.0), Color(0, 0, 0, 0.38), false, 3.0)
