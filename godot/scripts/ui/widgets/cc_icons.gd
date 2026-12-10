class_name CcIcons
extends RefCounted
## High-depth 3D procedural fantasy icon library for Kora War Roles (Đỡ Đòn, Cận Chiến, Đánh Xa,
## Pháp Sư, Hỗ Trợ), Origins (Bình Minh, Lâm Linh, Hư Không, Băng Thệ, Lôi Đình), and Combat Stats.


static func role_color(role_id: String) -> Color:
	match role_id:
		"guardian":
			return Color("#38BDF8") # Bastion Ice-Steel Blue (Đỡ Đòn)
		"vanguard":
			return Color("#FB923C") # Blazing Vanguard Orange-Crimson (Cận Chiến)
		"ranger":
			return Color("#4ADE80") # Wind-Runner Emerald (Đánh Xa)
		"mage":
			return Color("#C084FC") # Arcane Amethyst (Pháp Sư)
		"support":
			return Color("#FDE047") # Celestial Gold (Hỗ Trợ)
		_:
			return Color("#60A5FA")


static func role_combat_title_vi(role_id: String) -> String:
	match role_id:
		"guardian":
			return "Đỡ Đòn · Hộ Vệ"
		"vanguard":
			return "Cận Chiến · Tiên Phong"
		"ranger":
			return "Đánh Xa · Du Hiệp"
		"mage":
			return "Pháp Sư · Thuật Sư"
		"support":
			return "Hỗ Trợ · Dẫn Linh"
		_:
			return "Phép Chiến Thuật"


static func make_control(group: String, key: String, sz: Vector2 = Vector2(28.0, 28.0), with_plate: bool = true) -> Control:
	var ctrl: Control = Control.new()
	ctrl.custom_minimum_size = sz
	ctrl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctrl.draw.connect(func() -> void:
		var c: Vector2 = ctrl.size * 0.5
		var r: float = minf(ctrl.size.x, ctrl.size.y) * 0.46
		if group == "role":
			draw_role_badge(ctrl, c, r, key, with_plate)
		elif group == "origin":
			draw_origin_icon(ctrl, c, r, key, with_plate)
		else:
			draw_stat_icon(ctrl, c, r, key)
	)
	return ctrl


static func draw_role_badge(ci: CanvasItem, c: Vector2, r: float, role_id: String, with_plate: bool = true) -> void:
	var rcol: Color = role_color(role_id)
	if with_plate:
		var oct: PackedVector2Array = PackedVector2Array()
		for i: int in range(8):
			var a: float = -PI * 0.5 + float(i) * TAU / 8.0 + PI / 8.0
			oct.append(c + Vector2(cos(a), sin(a)) * r)
		ci.draw_colored_polygon(CcDraw.shift_poly(oct, Vector2(0, 2.0)), Color(0, 0, 0, 0.62))
		CcDraw.draw_grad_poly(ci, oct, rcol.lightened(0.32), rcol.darkened(0.45))
		var in_oct: PackedVector2Array = PackedVector2Array()
		for p: Vector2 in oct:
			in_oct.append(c + (p - c) * 0.80)
		CcDraw.draw_grad_poly(ci, in_oct, Color("#1E1B2E"), Color("#09070F"))
		ci.draw_polyline(CcDraw.close_polyline(oct), Color("#09070F"), 1.5, true)
		r *= 0.68

	match role_id:
		"guardian":
			# Heavy Tower Bastion Shield (Đỡ Đòn)
			var sh: PackedVector2Array = PackedVector2Array([
				c + Vector2(-r * 0.82, -r * 0.78),
				c + Vector2(0.0, -r * 0.92),
				c + Vector2(r * 0.82, -r * 0.78),
				c + Vector2(r * 0.72, r * 0.25),
				c + Vector2(0.0, r * 0.98),
				c + Vector2(-r * 0.72, r * 0.25),
			])
			CcDraw.draw_grad_poly(ci, sh, Color("#E0F2FE"), Color("#0284C7"))
			var s_in: PackedVector2Array = PackedVector2Array()
			for p: Vector2 in sh:
				s_in.append(c + (p - c) * 0.66)
			CcDraw.draw_grad_poly(ci, s_in, Color("#38BDF8"), Color("#1E3A8A"))
			ci.draw_line(c + Vector2(0, -r * 0.60), c + Vector2(0, r * 0.65), Color("#FEF08A"), 2.0)
			ci.draw_line(c + Vector2(-r * 0.45, -r * 0.12), c + Vector2(r * 0.45, -r * 0.12), Color("#FEF08A"), 2.0)
			ci.draw_polyline(CcDraw.close_polyline(sh), Color("#09070F"), 1.3, true)
		"vanguard":
			# Crossed Twin Vanguard Blades (Cận Chiến)
			for side_s: float in [-1.0, 1.0]:
				var tip: Vector2 = c + Vector2(side_s * r * 0.82, -r * 0.82)
				var pom: Vector2 = c + Vector2(-side_s * r * 0.72, r * 0.72)
				var dir: Vector2 = (tip - pom).normalized()
				var nrm: Vector2 = Vector2(-dir.y, dir.x)
				var blade: PackedVector2Array = PackedVector2Array([
					pom + dir * r * 0.35 - nrm * r * 0.16,
					tip - dir * r * 0.22 - nrm * r * 0.18,
					tip,
					tip - dir * r * 0.22 + nrm * r * 0.18,
					pom + dir * r * 0.35 + nrm * r * 0.16,
				])
				CcDraw.draw_grad_poly(ci, blade, Color("#FFFFFF"), Color("#FB923C"))
				ci.draw_polyline(CcDraw.close_polyline(blade), Color("#09070F"), 1.2, true)
				var g_p: Vector2 = pom + dir * r * 0.38
				ci.draw_line(g_p - nrm * r * 0.38, g_p + nrm * r * 0.38, Color("#FACC15"), 2.6)
				ci.draw_line(pom, g_p, Color("#92400E"), 2.4)
		"ranger":
			# Golden Recurve Bow & Emerald Piercing Arrow (Đánh Xa)
			ci.draw_arc(c + Vector2(-r * 0.18, 0.0), r * 0.82, -PI * 0.44, PI * 0.44, 14, Color("#FACC15"), 2.8)
			ci.draw_line(c + Vector2(-r * 0.02, -r * 0.78), c + Vector2(-r * 0.02, r * 0.78), Color("#E2E8F0"), 1.3)
			ci.draw_line(c + Vector2(-r * 0.75, 0.0), c + Vector2(r * 0.85, 0.0), Color("#4ADE80"), 2.4)
			var ah: PackedVector2Array = PackedVector2Array([
				c + Vector2(r * 0.96, 0.0),
				c + Vector2(r * 0.42, -r * 0.34),
				c + Vector2(r * 0.54, 0.0),
				c + Vector2(r * 0.42, r * 0.34),
			])
			ci.draw_colored_polygon(ah, Color("#BBF7D0"))
		"mage":
			# Arcane 4-Point Star & Floating Crystal Orb (Pháp Sư)
			ci.draw_circle(c, r * 0.56, Color("#7E22CE"))
			ci.draw_circle(c + Vector2(-r * 0.12, -r * 0.12), r * 0.36, Color("#E879F9"))
			var star_p: PackedVector2Array = PackedVector2Array([
				c + Vector2(0.0, -r * 0.98),
				c + Vector2(r * 0.24, -r * 0.24),
				c + Vector2(r * 0.98, 0.0),
				c + Vector2(r * 0.24, r * 0.24),
				c + Vector2(0.0, r * 0.98),
				c + Vector2(-r * 0.24, r * 0.24),
				c + Vector2(-r * 0.98, 0.0),
				c + Vector2(-r * 0.24, -r * 0.24),
			])
			CcDraw.draw_grad_poly(ci, star_p, Color("#FAE8FF"), Color("#A855F7"))
			ci.draw_polyline(CcDraw.close_polyline(star_p), Color("#09070F"), 1.2, true)
		"support":
			# Celestial Wings & Golden Sanctuary Heart/Sun (Hỗ Trợ)
			for sdir: float in [-1.0, 1.0]:
				var wing: PackedVector2Array = PackedVector2Array([
					c + Vector2(sdir * r * 0.18, r * 0.12),
					c + Vector2(sdir * r * 0.96, -r * 0.52),
					c + Vector2(sdir * r * 0.84, r * 0.18),
					c + Vector2(sdir * r * 0.38, r * 0.48),
				])
				CcDraw.draw_grad_poly(ci, wing, Color("#FFFFFF"), Color("#FDE047"))
				ci.draw_polyline(CcDraw.close_polyline(wing), Color("#09070F"), 1.2, true)
			ci.draw_circle(c + Vector2(0, -r * 0.10), r * 0.36, Color("#FACC15"))
			ci.draw_circle(c + Vector2(0, -r * 0.10), r * 0.20, Color("#FFFFFF"))
		_:
			CcDraw.draw_mana_hex(ci, c, r * 0.9, true, false)


static func draw_origin_icon(ci: CanvasItem, c: Vector2, r: float, origin_id: String, with_plate: bool = true) -> void:
	var ocol: Color = Color("#FACC15")
	match origin_id:
		"dawn": ocol = Color("#EFC776")
		"grove": ocol = Color("#4ADE80")
		"void": ocol = Color("#C084FC")
		"frost": ocol = Color("#38BDF8")
		"storm": ocol = Color("#FACC15")
	if with_plate:
		ci.draw_circle(c + Vector2(0, 1.5), r, Color(0, 0, 0, 0.55))
		ci.draw_circle(c, r, Color("#171324"))
		ci.draw_arc(c, r, 0, TAU, 16, ocol, 1.8)
		r *= 0.70

	match origin_id:
		"dawn":
			for i: int in range(8):
				var a: float = float(i) * TAU / 8.0
				ci.draw_line(c, c + Vector2(cos(a), sin(a)) * r * 0.95, Color("#FEF08A"), 2.0)
			ci.draw_circle(c, r * 0.52, Color("#F59E0B"))
			ci.draw_circle(c, r * 0.34, Color("#FEF9C3"))
		"grove":
			var leaf: PackedVector2Array = PackedVector2Array([
				c + Vector2(0.0, -r * 0.92),
				c + Vector2(r * 0.68, -r * 0.15),
				c + Vector2(0.0, r * 0.88),
				c + Vector2(-r * 0.68, -r * 0.15),
			])
			CcDraw.draw_grad_poly(ci, leaf, Color("#86EFAC"), Color("#15803D"))
			ci.draw_line(c + Vector2(0, -r * 0.75), c + Vector2(0, r * 0.82), Color("#DCFCE7"), 1.6)
		"void":
			var dia: PackedVector2Array = PackedVector2Array([
				c + Vector2(0, -r * 0.95), c + Vector2(r * 0.72, 0),
				c + Vector2(0, r * 0.95), c + Vector2(-r * 0.72, 0),
			])
			CcDraw.draw_grad_poly(ci, dia, Color("#E879F9"), Color("#581C87"))
			ci.draw_circle(c, r * 0.26, Color("#09070F"))
			ci.draw_circle(c, r * 0.12, Color("#FAE8FF"))
		"frost":
			for i: int in range(3):
				var a: float = float(i) * PI / 3.0
				var d: Vector2 = Vector2(cos(a), sin(a)) * r * 0.92
				ci.draw_line(c - d, c + d, Color("#BAE6FD"), 2.2)
			ci.draw_circle(c, r * 0.28, Color("#FFFFFF"))
		"storm":
			var bolt_top: PackedVector2Array = PackedVector2Array([
				c + Vector2(r * 0.30, -r * 0.94),
				c + Vector2(-r * 0.46, 0.04 * r),
				c + Vector2(r * 0.14, 0.04 * r),
			])
			var bolt_bot: PackedVector2Array = PackedVector2Array([
				c + Vector2(-r * 0.14, -0.04 * r),
				c + Vector2(r * 0.46, -0.04 * r),
				c + Vector2(-r * 0.30, r * 0.94),
			])
			CcDraw.draw_grad_poly(ci, bolt_top, Color("#FFFFFF"), Color("#FEF08A"))
			CcDraw.draw_grad_poly(ci, bolt_bot, Color("#FEF08A"), Color("#F59E0B"))


static func draw_stat_icon(ci: CanvasItem, c: Vector2, r: float, kind: String) -> void:
	match kind:
		"sword":
			var tip: Vector2 = c + Vector2(r * 0.82, -r * 0.82)
			var pom: Vector2 = c + Vector2(-r * 0.76, r * 0.76)
			var dir: Vector2 = (tip - pom).normalized()
			var nrm: Vector2 = Vector2(-dir.y, dir.x)
			var blade: PackedVector2Array = PackedVector2Array([
				pom + dir * r * 0.42 - nrm * r * 0.22,
				tip - dir * r * 0.26 - nrm * r * 0.24,
				tip,
				tip - dir * r * 0.26 + nrm * r * 0.24,
				pom + dir * r * 0.42 + nrm * r * 0.22,
			])
			ci.draw_colored_polygon(CcDraw.shift_poly(blade, Vector2(0, 2)), Color(0, 0, 0, 0.5))
			CcDraw.draw_grad_poly(ci, blade, Color("#FFFFFF"), Color("#94A3B8"))
			ci.draw_line(pom + dir * r * 0.45, tip - dir * r * 0.12, Color("#E2E8F0"), 1.5)
			ci.draw_polyline(CcDraw.close_polyline(blade), Color("#09070F"), 1.4, true)
			var gp: Vector2 = pom + dir * r * 0.42
			ci.draw_line(gp - nrm * r * 0.48, gp + nrm * r * 0.48, Color("#FACC15"), 3.4)
			ci.draw_line(pom, gp, Color("#92400E"), 3.2)
			ci.draw_circle(pom, r * 0.18, Color("#FACC15"))
		"heart":
			var hpts: PackedVector2Array = PackedVector2Array([
				c + Vector2(0.0, -r * 0.42),
				c + Vector2(r * 0.48, -r * 0.84),
				c + Vector2(r * 0.92, -r * 0.34),
				c + Vector2(r * 0.76, r * 0.24),
				c + Vector2(0.0, r * 0.92),
				c + Vector2(-r * 0.76, r * 0.24),
				c + Vector2(-r * 0.92, -r * 0.34),
				c + Vector2(-r * 0.48, -r * 0.84),
			])
			ci.draw_colored_polygon(CcDraw.shift_poly(hpts, Vector2(0, 2)), Color(0, 0, 0, 0.52))
			CcDraw.draw_grad_poly(ci, hpts, Color("#F87171"), Color("#991B1B"))
			ci.draw_circle(c + Vector2(-r * 0.36, -r * 0.36), r * 0.18, Color(1, 1, 1, 0.55))
			ci.draw_polyline(CcDraw.close_polyline(hpts), Color("#09070F"), 1.5, true)
		"bow":
			draw_role_badge(ci, c, r * 1.15, "ranger", false)
		"boot":
			# Winged Hermes Speed Boot!
			var boot: PackedVector2Array = PackedVector2Array([
				c + Vector2(-r * 0.48, -r * 0.72),
				c + Vector2(r * 0.12, -r * 0.72),
				c + Vector2(r * 0.16, r * 0.14),
				c + Vector2(r * 0.82, r * 0.28),
				c + Vector2(r * 0.86, r * 0.72),
				c + Vector2(-r * 0.56, r * 0.72),
			])
			ci.draw_colored_polygon(CcDraw.shift_poly(boot, Vector2(0, 2)), Color(0, 0, 0, 0.5))
			CcDraw.draw_grad_poly(ci, boot, Color("#FDE047"), Color("#B45309"))
			ci.draw_polyline(CcDraw.close_polyline(boot), Color("#09070F"), 1.4, true)
			# White wing on heel
			var wing: PackedVector2Array = PackedVector2Array([
				c + Vector2(-r * 0.42, -r * 0.15),
				c + Vector2(-r * 0.98, -r * 0.62),
				c + Vector2(-r * 0.82, -r * 0.05),
				c + Vector2(-r * 0.46, r * 0.18),
			])
			ci.draw_colored_polygon(wing, Color("#FFFFFF"))
			ci.draw_polyline(CcDraw.close_polyline(wing), Color("#09070F"), 1.2, true)
		"star":
			for off_s: Array in [[-0.48, 0.22, 0.48], [0.48, 0.22, 0.48], [0.0, -0.22, 0.68]]:
				var sc: Vector2 = c + Vector2(float(off_s[0]) * r, float(off_s[1]) * r)
				var sr: float = float(off_s[2]) * r
				var sp: PackedVector2Array = PackedVector2Array()
				for i: int in range(10):
					var a: float = -PI * 0.5 + float(i) * TAU / 10.0
					var rad_i: float = sr if i % 2 == 0 else sr * 0.44
					sp.append(sc + Vector2(cos(a), sin(a)) * rad_i)
				CcDraw.draw_grad_poly(ci, sp, Color("#FEF9C3"), Color("#D97706"))
				ci.draw_polyline(CcDraw.close_polyline(sp), Color("#09070F"), 1.2, true)
		"cooldown":
			ci.draw_circle(c + Vector2(0, 2), r * 0.84, Color(0, 0, 0, 0.5))
			ci.draw_circle(c, r * 0.84, Color("#1E293B"))
			ci.draw_arc(c, r * 0.84, 0, TAU, 18, Color("#38BDF8"), 2.4)
			ci.draw_line(c, c + Vector2(0, -r * 0.52), Color("#FEF08A"), 2.2)
			ci.draw_line(c, c + Vector2(r * 0.42, r * 0.18), Color("#FFFFFF"), 2.0)
		_:
			CcDraw.draw_mana_hex(ci, c, r * 0.88, true, false)
