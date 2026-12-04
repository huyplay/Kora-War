class_name CcHeraldicShield
extends Control
## High-depth 3D Castle Crush Victory/Defeat Heraldic Shield with Flared Royal Crown,
## 4 Conical Brass Trumpets w/ Hollow Bells, Chiseled Cracked Stone Shield & Tattered Ribbon.

var victory: bool = true
var banner_text: String = "CHIẾN THẮNG!"
var trophy_delta: String = "+28"


func _init(p_victory: bool = true, p_delta: String = "+28") -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(440.0, 310.0)
	set_outcome(p_victory, p_delta)


func set_outcome(p_victory: bool, p_delta: String = "") -> void:
	victory = p_victory
	banner_text = "CHIẾN THẮNG!" if p_victory else "THẤT BẠI!"
	trophy_delta = p_delta if p_delta != "" else ("+28" if p_victory else "-16")
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = Vector2(size.x * 0.5, size.y * 0.54)
	var s: float = minf(size.x / 440.0, size.y / 310.0)

	# Soft radiant golden/blue aura behind shield
	var aura_c: Color = Color(0.98, 0.78, 0.18, 0.16) if victory else Color(0.18, 0.45, 0.96, 0.16)
	draw_circle(c + Vector2(0, -12.0 * s), 156.0 * s, aura_c)

	# 1. Four Sculpted 3D Brass Trumpets radiating symmetrically behind both sides of the shield
	for side_dir: float in [-1.0, 1.0]:
		_draw_trumpet(c + Vector2(side_dir * 68.0 * s, -52.0 * s), c + Vector2(side_dir * 164.0 * s, -110.0 * s), s)
		_draw_trumpet(c + Vector2(side_dir * 78.0 * s, 4.0 * s), c + Vector2(side_dir * 192.0 * s, -22.0 * s), s)

	# 2. Sweeping Flared Royal Golden Crown + Faceted Diamond Centerpiece
	var cy: float = c.y - 84.0 * s
	var crown_pts: PackedVector2Array = PackedVector2Array([
		Vector2(c.x - 68.0 * s, cy + 14.0 * s),
		Vector2(c.x - 96.0 * s, cy - 48.0 * s),
		Vector2(c.x - 36.0 * s, cy - 18.0 * s),
		Vector2(c.x, cy - 66.0 * s),
		Vector2(c.x + 36.0 * s, cy - 18.0 * s),
		Vector2(c.x + 96.0 * s, cy - 48.0 * s),
		Vector2(c.x + 68.0 * s, cy + 14.0 * s),
	])
	draw_colored_polygon(CcDraw.shift_poly(crown_pts, Vector2(0, 5.0 * s)), Color(0, 0, 0, 0.58))
	CcDraw.draw_grad_poly(self, crown_pts, Color("#FEF08A"), Color("#92400E"))
	var crown_in: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in crown_pts:
		crown_in.append(Vector2(c.x, cy - 12.0 * s) + (p - Vector2(c.x, cy - 12.0 * s)) * 0.84)
	CcDraw.draw_grad_poly(self, crown_in, Color("#FDE047"), Color("#D97706"))
	draw_polyline(CcDraw.close_polyline(crown_pts), Color("#271505"), 2.4, true)

	# Flared tip pearls & large faceted center gem (Ruby for Victory, Sapphire for Defeat)
	for tp: Vector2 in [crown_pts[1], crown_pts[3], crown_pts[5]]:
		draw_circle(tp, 4.5 * s, Color("#FEF9C3"))
		draw_arc(tp, 4.5 * s, 0, TAU, 10, Color("#451A03"), 1.3)
	CcDraw.draw_gem_3d(self, Vector2(c.x, cy - 24.0 * s), 16.5 * s, Color("#EF4444") if victory else Color("#2563EB"))

	# 3. Crenellated Castle Ashlar Stone Shield with 3-Tone Gold Rim & Battle Cracks
	var shield_outer: PackedVector2Array = PackedVector2Array([
		c + Vector2(-116.0 * s, -74.0 * s),
		c + Vector2(-58.0 * s, -74.0 * s),
		c + Vector2(-58.0 * s, -54.0 * s),
		c + Vector2(-26.0 * s, -54.0 * s),
		c + Vector2(-26.0 * s, -76.0 * s),
		c + Vector2(26.0 * s, -76.0 * s),
		c + Vector2(26.0 * s, -54.0 * s),
		c + Vector2(58.0 * s, -54.0 * s),
		c + Vector2(58.0 * s, -74.0 * s),
		c + Vector2(116.0 * s, -74.0 * s),
		c + Vector2(98.0 * s, 32.0 * s),
		c + Vector2(0.0, 132.0 * s),
		c + Vector2(-98.0 * s, 32.0 * s),
	])
	draw_colored_polygon(CcDraw.shift_poly(shield_outer, Vector2(0.0, 9.0 * s)), Color(0, 0, 0, 0.62))
	CcDraw.draw_grad_poly(self, shield_outer, Color("#FEF08A"), Color("#78350F"))

	var shield_stone: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in shield_outer:
		shield_stone.append(c + (p - c) * 0.87)
	CcDraw.draw_grad_poly(self, shield_stone, Color("#A8A29E"), Color("#44403C"))

	# Left-half chiseled stone highlight & masonry block joints
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(-96.0 * s, -60.0 * s),
		c + Vector2(0.0, -60.0 * s),
		c + Vector2(0.0, 112.0 * s),
		c + Vector2(-82.0 * s, 28.0 * s),
	]), Color(1.0, 1.0, 1.0, 0.14))

	# Stone block mortar lines + jagged battle cracks with specular rim
	draw_line(c + Vector2(-92.0 * s, -36.0 * s), c + Vector2(92.0 * s, -36.0 * s), Color(0, 0, 0, 0.35), 2.0)
	draw_line(c + Vector2(0.0, -60.0 * s), c + Vector2(0.0, -36.0 * s), Color(0, 0, 0, 0.38), 2.0)
	var crack1: PackedVector2Array = PackedVector2Array([
		c + Vector2(-22.0 * s, -54.0 * s),
		c + Vector2(-4.0 * s, -34.0 * s),
		c + Vector2(-16.0 * s, -18.0 * s),
	])
	draw_polyline(crack1, Color("#1C1917"), 2.6, true)
	draw_polyline(CcDraw.shift_poly(crack1, Vector2(1.5, 1.0)), Color(1, 1, 1, 0.25), 1.2, true)

	var crack2: PackedVector2Array = PackedVector2Array([
		c + Vector2(52.0 * s, 32.0 * s),
		c + Vector2(26.0 * s, 56.0 * s),
		c + Vector2(34.0 * s, 74.0 * s),
	])
	draw_polyline(crack2, Color("#1C1917"), 2.4, true)
	draw_polyline(CcDraw.close_polyline(shield_stone), Color("#FDE047"), 1.6, true)
	draw_polyline(CcDraw.close_polyline(shield_outer), Color("#271505"), 2.6, true)
	for rv_off: Vector2 in [Vector2(-96.0, -64.0), Vector2(96.0, -64.0), Vector2(-82.0, 24.0), Vector2(82.0, 24.0)]:
		CcDraw.draw_rivet(self, c + rv_off * s, 4.0 * s, true)

	# 4. Tattered Billowing Ribbon Banner across Shield
	var rib_top: Color = Color("#EF4444") if victory else Color("#3B82F6")
	var rib_bot: Color = Color("#991B1B") if victory else Color("#1D4ED8")
	var rib_fold: Color = Color("#450A0A") if victory else Color("#172554")

	# Left & Right tattered ribbon tails + dark fold triangles
	var tail_l: PackedVector2Array = PackedVector2Array([
		c + Vector2(-138.0 * s, -6.0 * s),
		c + Vector2(-88.0 * s, 12.0 * s),
		c + Vector2(-98.0 * s, 88.0 * s),
		c + Vector2(-120.0 * s, 62.0 * s),
		c + Vector2(-152.0 * s, 76.0 * s),
	])
	CcDraw.draw_grad_poly(self, tail_l, rib_bot, rib_fold)
	draw_polyline(CcDraw.close_polyline(tail_l), Color("#09070F"), 1.8, true)

	var tail_r: PackedVector2Array = PackedVector2Array([
		c + Vector2(88.0 * s, 12.0 * s),
		c + Vector2(138.0 * s, -6.0 * s),
		c + Vector2(150.0 * s, 94.0 * s),
		c + Vector2(122.0 * s, 68.0 * s),
		c + Vector2(102.0 * s, 98.0 * s),
	])
	CcDraw.draw_grad_poly(self, tail_r, rib_bot, rib_fold)
	draw_polyline(CcDraw.close_polyline(tail_r), Color("#09070F"), 1.8, true)

	# Dark 3D ribbon fold triangles tucked behind main banner edges
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(-124.0 * s, 30.0 * s),
		c + Vector2(-88.0 * s, 12.0 * s),
		c + Vector2(-96.0 * s, 42.0 * s),
	]), rib_fold.darkened(0.25))
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(124.0 * s, 32.0 * s),
		c + Vector2(88.0 * s, 12.0 * s),
		c + Vector2(96.0 * s, 44.0 * s),
	]), rib_fold.darkened(0.25))

	var rib_body: PackedVector2Array = PackedVector2Array([
		c + Vector2(-132.0 * s, -28.0 * s),
		c + Vector2(-45.0 * s, -38.0 * s),
		c + Vector2(45.0 * s, -36.0 * s),
		c + Vector2(132.0 * s, -26.0 * s),
		c + Vector2(124.0 * s, 32.0 * s),
		c + Vector2(45.0 * s, 22.0 * s),
		c + Vector2(-45.0 * s, 20.0 * s),
		c + Vector2(-124.0 * s, 30.0 * s),
	])
	draw_colored_polygon(CcDraw.shift_poly(rib_body, Vector2(0, 6.0 * s)), Color(0, 0, 0, 0.52))
	CcDraw.draw_grad_poly(self, rib_body, rib_top, rib_bot)
	draw_polyline(PackedVector2Array([rib_body[0] + Vector2(4, 4), rib_body[1] + Vector2(0, 4), rib_body[2] + Vector2(0, 4), rib_body[3] + Vector2(-4, 4)]), Color(1, 1, 1, 0.36), 3.0, true)
	draw_polyline(CcDraw.close_polyline(rib_body), Color("#09070F"), 2.4, true)

	var f_bold: Font = ThemeFactory.font_bold()
	if f_bold != null:
		var fs: int = maxi(20, int(round(32.0 * s)))
		draw_string(f_bold, Vector2(0.0, c.y + 10.5 * s), banner_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, Color(0, 0, 0, 0.7))
		draw_string_outline(f_bold, Vector2(0.0, c.y + 7.5 * s), banner_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, 8, Color("#09070F"))
		draw_string(f_bold, Vector2(0.0, c.y + 7.5 * s), banner_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, Color("#FFFFFF"))

		# Trophy delta plaque + overlapping 3D Golden Chalice Trophy on lower shield!
		var pill_r: Rect2 = Rect2(c.x - 52.0 * s, c.y + 42.0 * s, 112.0 * s, 34.0 * s)
		draw_colored_polygon(CcDraw.chamfer_poly(pill_r, 8.0 * s), Color("#07060CE8"))
		draw_polyline(CcDraw.close_polyline(CcDraw.chamfer_poly(pill_r, 8.0 * s)), Color("#D97706"), 1.8, true)
		CcDraw.draw_trophy_3d(self, Vector2(pill_r.position.x + 8.0 * s, pill_r.position.y + 16.0 * s), 19.5 * s)

		var t_fs: int = maxi(14, int(round(21.0 * s)))
		draw_string_outline(f_bold, Vector2(pill_r.position.x + 24.0 * s, pill_r.position.y + 24.0 * s), trophy_delta, HORIZONTAL_ALIGNMENT_CENTER, pill_r.size.x - 28.0 * s, t_fs, 5, Color("#000000"))
		draw_string(f_bold, Vector2(pill_r.position.x + 24.0 * s, pill_r.position.y + 24.0 * s), trophy_delta, HORIZONTAL_ALIGNMENT_CENTER, pill_r.size.x - 28.0 * s, t_fs, Color("#4ADE80") if victory else Color("#FFFFFF"))


func _draw_trumpet(base_pos: Vector2, bell_pos: Vector2, s: float) -> void:
	var dir: Vector2 = (bell_pos - base_pos).normalized()
	var nrm: Vector2 = Vector2(-dir.y, dir.x)
	var tube: PackedVector2Array = PackedVector2Array([
		base_pos - nrm * 5.5 * s,
		bell_pos - dir * 24.0 * s - nrm * 9.5 * s,
		bell_pos - nrm * 27.0 * s,
		bell_pos + nrm * 27.0 * s,
		bell_pos - dir * 24.0 * s + nrm * 9.5 * s,
		base_pos + nrm * 5.5 * s,
	])
	draw_colored_polygon(CcDraw.shift_poly(tube, Vector2(0, 4.5 * s)), Color(0, 0, 0, 0.55))
	CcDraw.draw_grad_poly(self, tube, Color("#FEF08A"), Color("#92400E"))
	# Specular brass ridge along center of horn
	draw_line(base_pos, bell_pos - dir * 10.0 * s, Color("#FFFFFF"), 3.0 * s)
	# Decorative brass band collar
	var collar_p: Vector2 = base_pos.lerp(bell_pos, 0.48)
	draw_line(collar_p - nrm * 9.0 * s, collar_p + nrm * 9.0 * s, Color("#FDE047"), 4.2 * s)
	draw_polyline(CcDraw.close_polyline(tube), Color("#271505"), 2.0, true)

	# Hollow dark 3D bell mouth opening at end of trumpet!
	var mouth_pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(12):
		var a: float = float(i) * TAU / 12.0
		mouth_pts.append(bell_pos + dir * (cos(a) * 6.5 * s) + nrm * (sin(a) * 24.0 * s))
	CcDraw.draw_grad_poly(self, mouth_pts, Color("#451A03"), Color("#92400E"))
	draw_polyline(CcDraw.close_polyline(mouth_pts), Color("#FEF08A"), 2.0, true)
