class_name CcSpellArt
extends Control
## Rich multi-layered procedural vector + GPU gradient artwork for all 8 Kora War spells,
## replacing low-res stretched 24px SVGs with high-depth Castle Crush spell card illustrations.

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
	var raw_map: Variant = GameData.get("spells_by_id")
	if raw_map is Dictionary and (raw_map as Dictionary).has(spell_id):
		sp_dict = (raw_map as Dictionary).get(spell_id, {}) as Dictionary
	if sp_dict.is_empty():
		sp_dict = GameData.arena_spell(spell_id)
	if sp_dict.is_empty():
		sp_dict = GameData.get_spell(spell_id)
	if not sp_dict.has("color"):
		return fallback_col
	var raw_c: Variant = sp_dict.get("color")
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

	var default_glow: Color = glow_col
	glow_col = _resolve_spell_color(default_glow)
	if not glow_col.is_equal_approx(default_glow):
		sky_top = sky_top.lerp(glow_col.darkened(0.62), 0.60)
		sky_bot = sky_bot.lerp(glow_col.darkened(0.84), 0.50)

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
			# Tapered 3D Cyclone Vortex Funnel Shading + Swirling Tempest Blades + Flying Emerald Rune Leaves
			var funnel: PackedVector2Array = PackedVector2Array([
				c + Vector2(-s * 0.84, -s * 0.66),
				c + Vector2(s * 0.84, -s * 0.66),
				c + Vector2(s * 0.24, s * 0.82),
				c + Vector2(-s * 0.24, s * 0.82),
			])
			CcDraw.draw_grad_poly(self, funnel, _c(Color(glow_col.r, glow_col.g, glow_col.b, 0.36)), _c(Color(0.02, 0.22, 0.16, 0.14)))
			var funnel_core: PackedVector2Array = PackedVector2Array([
				c + Vector2(-s * 0.42, -s * 0.62),
				c + Vector2(s * 0.42, -s * 0.62),
				c + Vector2(s * 0.08, s * 0.78),
				c + Vector2(-s * 0.08, s * 0.78),
			])
			CcDraw.draw_grad_poly(self, funnel_core, _c(Color(0.92, 1.0, 0.96, 0.34)), _c(Color(glow_col.r, glow_col.g, glow_col.b, 0.08)))
			for idx: int in range(5):
				var y_off: float = (-0.58 + float(idx) * 0.30) * s
				var w_rad: float = (0.88 - float(idx) * 0.14) * s
				draw_arc(c + Vector2(0.0, y_off + 2.0), w_rad, -0.35, PI + 0.55, 16, _c(Color(0.02, 0.18, 0.14, 0.55)), 6.0 - float(idx) * 0.7)
				draw_arc(c + Vector2(0.0, y_off), w_rad, -0.35, PI + 0.55, 16, _c(glow_col.lightened(0.08)), 5.2 - float(idx) * 0.7)
				draw_arc(c + Vector2(0.0, y_off - 2.0), w_rad * 0.92, -0.05, PI + 0.15, 14, _c(Color("#ECFDF5")), 2.3)
			# Flying emerald rune leaves swirling around the vortex
			for lf: Array in [[-0.74, -0.24, -0.55], [0.76, -0.36, 0.48], [-0.58, 0.44, 0.72], [0.64, 0.34, -0.42]]:
				var lp: Vector2 = c + Vector2(float(lf[0]) * s, float(lf[1]) * s)
				var la: float = float(lf[2])
				var ld: Vector2 = Vector2(cos(la), sin(la)) * (s * 0.22)
				var ln: Vector2 = Vector2(-ld.y, ld.x) * 0.46
				var leaf_pts: PackedVector2Array = PackedVector2Array([
					lp - ld, lp + ln, lp + ld, lp - ln
				])
				CcDraw.draw_grad_poly(self, leaf_pts, _c(Color("#A7F3D0")), _c(Color("#059669")))
				draw_line(lp - ld * 0.8, lp + ld * 0.8, _c(Color("#ECFDF5")), 1.2)
		"heal":
			# Golden Sanctuary Wings / Laurel Halo + Beveled Cross + Faceted Emerald Heart Gem + 4 Floating Diamond Sparkles
			draw_arc(c, s * 0.94, -PI * 0.84, -PI * 0.16, 18, _c(Color(0.99, 0.88, 0.38, 0.62)), 2.4, true)
			for side_s: float in [-1.0, 1.0]:
				for f_idx: int in range(3):
					var wy: float = (-0.26 + float(f_idx) * 0.26) * s
					var wx: float = (0.98 - float(f_idx) * 0.10) * s * side_s
					var wing_pts: PackedVector2Array = PackedVector2Array([
						c + Vector2(side_s * s * 0.28, wy + s * 0.08),
						c + Vector2(wx, wy - s * 0.24),
						c + Vector2(wx * 0.86, wy + s * 0.06),
						c + Vector2(side_s * s * 0.34, wy + s * 0.20),
					])
					CcDraw.draw_grad_poly(self, wing_pts, _c(Color("#FEF9C3")), _c(Color("#D97706")))
					draw_polyline(CcDraw.close_polyline(wing_pts), _c(Color("#451A03")), 1.2, true)
			var cw: float = s * 0.32
			var cl: float = s * 0.80
			var cross_pts: PackedVector2Array = PackedVector2Array([
				c + Vector2(-cw, -cl), c + Vector2(cw, -cl),
				c + Vector2(cw, -cw), c + Vector2(cl, -cw),
				c + Vector2(cl, cw), c + Vector2(cw, cw),
				c + Vector2(cw, cl), c + Vector2(-cw, cl),
				c + Vector2(-cw, cw), c + Vector2(-cl, cw),
				c + Vector2(-cl, -cw), c + Vector2(-cw, -cw),
			])
			draw_colored_polygon(CcDraw.shift_poly(cross_pts, Vector2(0, 3)), _c(Color(0, 0, 0, 0.52)))
			CcDraw.draw_grad_poly(self, cross_pts, _c(Color("#FEF08A")), _c(Color("#16A34A")))
			var c_in: PackedVector2Array = PackedVector2Array()
			for p: Vector2 in cross_pts:
				c_in.append(c + (p - c) * 0.78)
			CcDraw.draw_grad_poly(self, c_in, _c(Color("#FFFFFF")), _c(glow_col))
			draw_polyline(CcDraw.close_polyline(cross_pts), _c(Color("#052E16")), 1.8, true)
			# Faceted Emerald Heart Gem at sanctuary core
			var hr: float = s * 0.24
			var heart_pts: PackedVector2Array = PackedVector2Array([
				c + Vector2(0.0, -hr * 0.42),
				c + Vector2(hr * 0.56, -hr * 0.86),
				c + Vector2(hr * 1.04, -hr * 0.20),
				c + Vector2(0.0, hr * 0.98),
				c + Vector2(-hr * 1.04, -hr * 0.20),
				c + Vector2(-hr * 0.56, -hr * 0.86),
			])
			CcDraw.draw_grad_poly(self, heart_pts, _c(Color("#A7F3D0")), _c(Color("#047857")))
			draw_colored_polygon(PackedVector2Array([heart_pts[0], heart_pts[5], heart_pts[4], c]), _c(Color(1, 1, 1, 0.42)))
			draw_polyline(CcDraw.close_polyline(heart_pts), _c(Color("#FEF08A")), 1.5, true)
			# 4 Floating Diamond Sparkles around the cross corners
			for d_off: Vector2 in [Vector2(-0.62, -0.62), Vector2(0.62, -0.62), Vector2(-0.64, 0.60), Vector2(0.64, 0.60)]:
				var dp_c: Vector2 = c + d_off * s
				var dr: float = s * 0.14
				var d_poly: PackedVector2Array = PackedVector2Array([
					dp_c + Vector2(0.0, -dr * 1.3),
					dp_c + Vector2(dr * 0.85, 0.0),
					dp_c + Vector2(0.0, dr * 1.3),
					dp_c + Vector2(-dr * 0.85, 0.0),
				])
				CcDraw.draw_grad_poly(self, d_poly, _c(Color("#FFFFFF")), _c(Color("#FEF08A")))
				draw_polyline(CcDraw.close_polyline(d_poly), _c(Color("#15803D")), 1.1, true)
		"shield":
			# Golden Eagle-Wing Filigree Shoulders + Hexagonal Energy Lattice + Central Diamond Boss & Rivets
			for side_w: float in [-1.0, 1.0]:
				var e_wing: PackedVector2Array = PackedVector2Array([
					c + Vector2(side_w * s * 0.52, -s * 0.52),
					c + Vector2(side_w * s * 1.02, -s * 0.86),
					c + Vector2(side_w * s * 0.94, -s * 0.34),
					c + Vector2(side_w * s * 0.64, -s * 0.12),
				])
				CcDraw.draw_grad_poly(self, e_wing, _c(Color("#FEF9C3")), _c(Color("#B45309")))
				draw_polyline(CcDraw.close_polyline(e_wing), _c(Color("#451A03")), 1.4, true)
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
			# Inner Hexagonal Aether Energy Lattice
			for hc_off: Vector2 in [Vector2(0.0, -0.26), Vector2(-0.24, 0.14), Vector2(0.24, 0.14)]:
				var hc: Vector2 = c + hc_off * s
				var h_poly: PackedVector2Array = PackedVector2Array()
				for hi: int in range(6):
					var ha: float = -PI * 0.5 + float(hi) * TAU / 6.0
					h_poly.append(hc + Vector2(cos(ha), sin(ha)) * (s * 0.22))
				draw_polyline(CcDraw.close_polyline(h_poly), _c(Color(0.75, 0.93, 1.0, 0.48)), 1.3, true)
			draw_colored_polygon(PackedVector2Array([c, s_in[0], s_in[1], s_in[2]]), _c(Color(1, 1, 1, 0.28)))
			# Perimeter Gold Rivets
			for rv_pt: Vector2 in sh:
				var rp: Vector2 = c + (rv_pt - c) * 0.90
				draw_circle(rp, maxf(1.6, s * 0.055), _c(Color("#FEF9C3")))
				draw_arc(rp, maxf(1.6, s * 0.055), 0.0, TAU, 8, _c(Color("#451A03")), 1.0)
			# Central Faceted Diamond Boss
			var boss_r: float = s * 0.28
			var boss_pts: PackedVector2Array = PackedVector2Array([
				c + Vector2(0.0, -boss_r * 1.2),
				c + Vector2(boss_r * 0.9, 0.0),
				c + Vector2(0.0, boss_r * 1.2),
				c + Vector2(-boss_r * 0.9, 0.0),
			])
			CcDraw.draw_grad_poly(self, boss_pts, _c(Color("#FEF9C3")), _c(glow_col.darkened(0.15)))
			draw_colored_polygon(PackedVector2Array([boss_pts[0], boss_pts[3], c]), _c(Color(1, 1, 1, 0.50)))
			draw_polyline(CcDraw.close_polyline(boss_pts), _c(Color("#451A03")), 1.5, true)
			draw_polyline(CcDraw.close_polyline(sh), _c(Color("#451A03")), 1.8, true)
		"haste":
			# Chrono Clockwork Halo Arc + Dial Ticks + Speed Streaks behind 3 Surging Golden Chevrons
			draw_arc(c, s * 0.90, -PI * 0.85, PI * 0.35, 22, _c(Color(glow_col.r, glow_col.g, glow_col.b, 0.72)), 2.8, true)
			draw_arc(c, s * 0.76, PI * 0.45, PI * 1.35, 16, _c(Color(1.0, 0.96, 0.76, 0.45)), 1.6, true)
			for tk: int in range(12):
				var ta: float = float(tk) * TAU / 12.0
				var td: Vector2 = Vector2(cos(ta), sin(ta))
				draw_line(c + td * (s * 0.78), c + td * (s * 0.92), _c(Color("#FEF08A")), 1.6)
			# Vertical wind/chrono speed streaks behind chevrons
			for sx_f: Array in [[-0.78, -0.35, 0.75], [-0.52, -0.75, 0.88], [0.52, -0.70, 0.85], [0.78, -0.30, 0.78]]:
				var lx: float = c.x + float(sx_f[0]) * s
				draw_line(Vector2(lx, c.y + float(sx_f[1]) * s), Vector2(lx, c.y + float(sx_f[2]) * s), _c(Color(1.0, 0.95, 0.68, 0.52)), 2.2)
			for idx: int in range(3):
				var cy_o: float = (0.44 - float(idx) * 0.44) * s
				var chv: PackedVector2Array = PackedVector2Array([
					c + Vector2(-s * 0.68, cy_o + s * 0.28),
					c + Vector2(0.0, cy_o - s * 0.26),
					c + Vector2(s * 0.68, cy_o + s * 0.28),
					c + Vector2(s * 0.42, cy_o + s * 0.44),
					c + Vector2(0.0, cy_o + s * 0.08),
					c + Vector2(-s * 0.42, cy_o + s * 0.44),
				])
				draw_colored_polygon(CcDraw.shift_poly(chv, Vector2(0.0, 2.5)), _c(Color(0, 0, 0, 0.45)))
				CcDraw.draw_grad_poly(self, chv, _c(Color("#FEF9C3")), _c(Color("#D97706")))
				draw_polyline(CcDraw.close_polyline(chv), _c(Color("#451A03")), 1.5, true)
		"weaken":
			# Interlocking Amethyst Chain-Link Ovals + Sundered Sword + Glowing Amethyst Skull/Rune Crest
			for diag_s: float in [-1.0, 1.0]:
				var d_vec: Vector2 = Vector2(diag_s, 1.0).normalized()
				var p_vec: Vector2 = Vector2(-d_vec.y, d_vec.x)
				for lk: int in range(-2, 3):
					var lc: Vector2 = c + d_vec * (float(lk) * s * 0.34)
					var lr_a: float = s * 0.18
					var lr_b: float = s * 0.10
					var link_pts: PackedVector2Array = PackedVector2Array()
					for li: int in range(10):
						var ang_l: float = float(li) * TAU / 10.0
						link_pts.append(lc + d_vec * (cos(ang_l) * lr_a) + p_vec * (sin(ang_l) * lr_b))
					draw_polyline(CcDraw.close_polyline(link_pts), _c(Color("#1E0933")), 4.2, true)
					draw_polyline(CcDraw.close_polyline(link_pts), _c(glow_col.lightened(0.18)), 2.4, true)
			var hex_blade: PackedVector2Array = PackedVector2Array([
				c + Vector2(0.0, -s * 0.86),
				c + Vector2(s * 0.22, -s * 0.16),
				c + Vector2(-s * 0.06, s * 0.02),
				c + Vector2(s * 0.20, s * 0.16),
				c + Vector2(0.0, s * 0.84),
				c + Vector2(-s * 0.22, s * 0.10),
			])
			CcDraw.draw_grad_poly(self, hex_blade, _c(Color("#FCA5A5")), _c(Color("#991B1B")))
			draw_polyline(CcDraw.close_polyline(hex_blade), _c(Color("#09070F")), 1.6, true)
			# Glowing Amethyst Skull / Hex Rune Crest at center
			var sk_c: Vector2 = c + Vector2(0.0, -s * 0.04)
			var sk_pts: PackedVector2Array = PackedVector2Array([
				sk_c + Vector2(-s * 0.28, -s * 0.28),
				sk_c + Vector2(0.0, -s * 0.38),
				sk_c + Vector2(s * 0.28, -s * 0.28),
				sk_c + Vector2(s * 0.32, s * 0.02),
				sk_c + Vector2(s * 0.18, s * 0.28),
				sk_c + Vector2(-s * 0.18, s * 0.28),
				sk_c + Vector2(-s * 0.32, s * 0.02),
			])
			draw_colored_polygon(CcDraw.shift_poly(sk_pts, Vector2(0.0, 2.5)), _c(Color(0, 0, 0, 0.58)))
			CcDraw.draw_grad_poly(self, sk_pts, _c(Color("#F5D0FE")), _c(Color("#7E22CE")))
			draw_polyline(CcDraw.close_polyline(sk_pts), _c(Color("#1E0933")), 1.6, true)
			# Glowing hex eyes & jaw runes
			draw_circle(sk_c + Vector2(-s * 0.11, -s * 0.04), maxf(1.8, s * 0.065), _c(Color("#FEF08A")))
			draw_circle(sk_c + Vector2(s * 0.11, -s * 0.04), maxf(1.8, s * 0.065), _c(Color("#FEF08A")))
			for jt: float in [-0.08, 0.0, 0.08]:
				draw_line(sk_c + Vector2(jt * s, s * 0.14), sk_c + Vector2(jt * s, s * 0.25), _c(Color("#1E0933")), 1.5)

	# 3. Diagonal Glass Sheen + Dark Inner Frame Vignette (matches hero card_portrait.gdshader!)
	var sheen: PackedVector2Array = PackedVector2Array([
		Vector2(r.size.x * 0.18, 0.0),
		Vector2(r.size.x * 0.56, 0.0),
		Vector2(0.0, r.size.y * 0.62),
		Vector2(0.0, r.size.y * 0.22),
	])
	draw_colored_polygon(sheen, Color(1.0, 1.0, 1.0, 0.26 if desaturated else 0.12))
	draw_rect(r.grow(-1.0), Color(0, 0, 0, 0.38), false, 3.0)
