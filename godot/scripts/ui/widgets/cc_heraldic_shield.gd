class_name CcHeraldicShield
extends Control
## Ornate Castle Crush Victory/Defeat Heraldic Shield with Golden Crown, 4 Trumpets, Stone Shield & Flowing Ribbon.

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
	var c: Vector2 = Vector2(size.x * 0.5, size.y * 0.52)
	var s: float = minf(size.x / 440.0, size.y / 310.0)

	# 1. Four Golden Trumpets radiating symmetrically behind both sides of the shield
	for side_dir: float in [-1.0, 1.0]:
		_draw_trumpet(c + Vector2(side_dir * 74.0 * s, -48.0 * s), c + Vector2(side_dir * 168.0 * s, -104.0 * s), s)
		_draw_trumpet(c + Vector2(side_dir * 82.0 * s, 4.0 * s), c + Vector2(side_dir * 188.0 * s, -24.0 * s), s)

	# 2. Jeweled Golden Crown atop shield
	var cy: float = c.y - 84.0 * s
	var crown_pts: PackedVector2Array = PackedVector2Array([
		Vector2(c.x - 66.0 * s, cy + 12.0 * s),
		Vector2(c.x - 82.0 * s, cy - 42.0 * s),
		Vector2(c.x - 34.0 * s, cy - 16.0 * s),
		Vector2(c.x, cy - 58.0 * s),
		Vector2(c.x + 34.0 * s, cy - 16.0 * s),
		Vector2(c.x + 82.0 * s, cy - 42.0 * s),
		Vector2(c.x + 66.0 * s, cy + 12.0 * s),
	])
	draw_colored_polygon(crown_pts, Color("#D97706"))
	var crown_in: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in crown_pts:
		crown_in.append(Vector2(c.x, cy - 12.0 * s) + (p - Vector2(c.x, cy - 12.0 * s)) * 0.86)
	draw_colored_polygon(crown_in, Color("#FACC15"))
	draw_polyline(CcDraw.close_polyline(crown_pts), Color("#451A03"), 2.2, true)
	# Center sapphire/ruby jewel on crown
	var gem_col: Color = Color("#EF4444") if victory else Color("#2563EB")
	var gem_c: Vector2 = Vector2(c.x, cy - 24.0 * s)
	draw_colored_polygon(PackedVector2Array([
		gem_c + Vector2(0, -13 * s), gem_c + Vector2(11 * s, 0),
		gem_c + Vector2(0, 13 * s), gem_c + Vector2(-11 * s, 0),
	]), gem_col)

	# 3. Crenellated Castle Stone Shield with Gold Rim
	var shield_outer: PackedVector2Array = PackedVector2Array([
		c + Vector2(-112.0 * s, -72.0 * s),
		c + Vector2(-58.0 * s, -72.0 * s),
		c + Vector2(-58.0 * s, -54.0 * s),
		c + Vector2(-26.0 * s, -54.0 * s),
		c + Vector2(-26.0 * s, -74.0 * s),
		c + Vector2(26.0 * s, -74.0 * s),
		c + Vector2(26.0 * s, -54.0 * s),
		c + Vector2(58.0 * s, -54.0 * s),
		c + Vector2(58.0 * s, -72.0 * s),
		c + Vector2(112.0 * s, -72.0 * s),
		c + Vector2(96.0 * s, 32.0 * s),
		c + Vector2(0.0, 128.0 * s),
		c + Vector2(-96.0 * s, 32.0 * s),
	])
	var sh_drop: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in shield_outer:
		sh_drop.append(p + Vector2(0.0, 8.0 * s))
	draw_colored_polygon(sh_drop, Color(0, 0, 0, 0.52))
	draw_colored_polygon(shield_outer, Color("#D97706"))

	var shield_stone: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in shield_outer:
		shield_stone.append(c + (p - c) * 0.88)
	draw_colored_polygon(shield_stone, Color("#78716C"))
	# Stone facet highlights & cracks
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(-92.0 * s, -58.0 * s),
		c + Vector2(0.0, -58.0 * s),
		c + Vector2(0.0, 108.0 * s),
		c + Vector2(-80.0 * s, 26.0 * s),
	]), Color(1.0, 1.0, 1.0, 0.12))
	draw_line(c + Vector2(-38.0 * s, -48.0 * s), c + Vector2(-12.0 * s, -22.0 * s), Color("#292524"), 2.0)
	draw_line(c + Vector2(44.0 * s, 36.0 * s), c + Vector2(18.0 * s, 68.0 * s), Color("#292524"), 2.0)
	draw_polyline(CcDraw.close_polyline(shield_outer), Color("#451A03"), 2.4, true)

	# 4. Billowing Ribbon Banner across Shield
	var rib_main: Color = Color("#DC2626") if victory else Color("#1D4ED8")
	var rib_dark: Color = Color("#991B1B") if victory else Color("#1E3A8A")
	var rib_hi: Color = Color("#F87171") if victory else Color("#60A5FA")

	# Left & Right ribbon tails hanging down
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(-132.0 * s, -6.0 * s),
		c + Vector2(-88.0 * s, 10.0 * s),
		c + Vector2(-98.0 * s, 82.0 * s),
		c + Vector2(-118.0 * s, 58.0 * s),
		c + Vector2(-146.0 * s, 72.0 * s),
	]), rib_dark)
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(88.0 * s, 10.0 * s),
		c + Vector2(132.0 * s, -6.0 * s),
		c + Vector2(146.0 * s, 86.0 * s),
		c + Vector2(118.0 * s, 64.0 * s),
		c + Vector2(98.0 * s, 92.0 * s),
	]), rib_dark)

	var rib_body: PackedVector2Array = PackedVector2Array([
		c + Vector2(-128.0 * s, -28.0 * s),
		c + Vector2(0.0, -36.0 * s),
		c + Vector2(128.0 * s, -28.0 * s),
		c + Vector2(122.0 * s, 30.0 * s),
		c + Vector2(0.0, 22.0 * s),
		c + Vector2(-122.0 * s, 30.0 * s),
	])
	draw_colored_polygon(rib_body, rib_main)
	draw_line(rib_body[0] + Vector2(4, 4), rib_body[2] + Vector2(-4, 4), Color(rib_hi.r, rib_hi.g, rib_hi.b, 0.55), 3.0)
	draw_polyline(CcDraw.close_polyline(rib_body), Color("#09070F"), 2.2, true)

	var f_bold: Font = ThemeFactory.font_bold()
	if f_bold != null:
		var fs: int = maxi(20, int(round(32.0 * s)))
		draw_string_outline(f_bold, Vector2(0.0, c.y + 8.0 * s), banner_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, 8, Color("#09070F"))
		draw_string(f_bold, Vector2(0.0, c.y + 8.0 * s), banner_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, Color("#FEF9C3") if victory else Color("#FFFFFF"))

		# Trophy delta pill on lower shield
		var pill_r: Rect2 = Rect2(c.x - 54.0 * s, c.y + 44.0 * s, 108.0 * s, 32.0 * s)
		draw_colored_polygon(CcDraw.chamfer_poly(pill_r, 8.0 * s), Color("#09070F"))
		# Trophy cup on left of pill
		var tc: Vector2 = Vector2(pill_r.position.x + 16.0 * s, pill_r.get_center().y)
		draw_colored_polygon(PackedVector2Array([
			tc + Vector2(-9 * s, -10 * s), tc + Vector2(9 * s, -10 * s),
			tc + Vector2(5 * s, 2 * s), tc + Vector2(-5 * s, 2 * s),
		]), Color("#FACC15"))
		draw_rect(Rect2(tc.x - 6.0 * s, tc.y + 6.0 * s, 12.0 * s, 4.0 * s), Color("#D97706"))
		var t_fs: int = maxi(14, int(round(20.0 * s)))
		draw_string_outline(f_bold, Vector2(pill_r.position.x + 26.0 * s, pill_r.position.y + 23.0 * s), trophy_delta, HORIZONTAL_ALIGNMENT_CENTER, pill_r.size.x - 30.0 * s, t_fs, 5, Color("#000000"))
		draw_string(f_bold, Vector2(pill_r.position.x + 26.0 * s, pill_r.position.y + 23.0 * s), trophy_delta, HORIZONTAL_ALIGNMENT_CENTER, pill_r.size.x - 30.0 * s, t_fs, Color("#4ADE80") if victory else Color("#FFFFFF"))


func _draw_trumpet(base_pos: Vector2, bell_pos: Vector2, s: float) -> void:
	var dir: Vector2 = (bell_pos - base_pos).normalized()
	var nrm: Vector2 = Vector2(-dir.y, dir.x)
	var tube: PackedVector2Array = PackedVector2Array([
		base_pos - nrm * 5.0 * s,
		bell_pos - dir * 20.0 * s - nrm * 8.0 * s,
		bell_pos - nrm * 24.0 * s,
		bell_pos + nrm * 24.0 * s,
		bell_pos - dir * 20.0 * s + nrm * 8.0 * s,
		base_pos + nrm * 5.0 * s,
	])
	draw_colored_polygon(tube, Color("#D97706"))
	draw_line(base_pos, bell_pos - dir * 8.0 * s, Color("#FEF08A"), 4.0 * s)
	draw_polyline(CcDraw.close_polyline(tube), Color("#451A03"), 1.8, true)
