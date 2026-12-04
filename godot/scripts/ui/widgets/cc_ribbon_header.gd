class_name CcRibbonHeader
extends Control
## Pointed 3D metallic crimson/gold section header banner with GPU vertex gradients & specular bevel.

var title_text: String = ""
var style_kind: String = "crimson" # "crimson" or "gold"


func _init(p_title: String = "", p_kind: String = "crimson") -> void:
	title_text = p_title
	style_kind = p_kind
	custom_minimum_size = Vector2(180.0, 42.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var r: Rect2 = Rect2(Vector2(3.0, 3.0), Vector2(maxf(24.0, size.x - 6.0), maxf(20.0, size.y - 6.0)))
	var cut: float = r.size.y * 0.48
	var outer: PackedVector2Array = PackedVector2Array([
		Vector2(r.position.x + cut, r.position.y),
		Vector2(r.end.x - cut, r.position.y),
		Vector2(r.end.x, r.get_center().y),
		Vector2(r.end.x - cut, r.end.y),
		Vector2(r.position.x + cut, r.end.y),
		Vector2(r.position.x, r.get_center().y),
	])

	if style_kind == "gold":
		var glow_pts: PackedVector2Array = PackedVector2Array()
		var gc: Vector2 = r.get_center()
		for p: Vector2 in outer:
			glow_pts.append(gc + (p - gc) * Vector2(1.015, 1.16))
		draw_colored_polygon(glow_pts, Color(0.99, 0.88, 0.35, 0.24))

	draw_colored_polygon(CcDraw.shift_poly(outer, Vector2(0.0, 3.5)), Color(0, 0, 0, 0.56))

	var rim_top: Color = Color("#FEF08A") if style_kind == "gold" else Color("#FDE047")
	var rim_bot: Color = Color("#92400E") if style_kind == "gold" else Color("#78350F")
	var fill_top: Color = Color("#F59E0B") if style_kind == "gold" else Color("#DC2626")
	var fill_bot: Color = Color("#B45309") if style_kind == "gold" else Color("#7F1D1D")

	CcDraw.draw_grad_poly(self, outer, rim_top, rim_bot)

	var inner: PackedVector2Array = PackedVector2Array()
	var c: Vector2 = r.get_center()
	for p: Vector2 in outer:
		inner.append(c + (p - c) * Vector2((r.size.x - 8.0) / r.size.x, (r.size.y - 8.0) / r.size.y))
	CcDraw.draw_grad_poly(self, inner, fill_top, fill_bot)

	# Upper glossy specular strip
	var gloss: PackedVector2Array = PackedVector2Array([
		inner[0] + Vector2(2, 1.5),
		inner[1] + Vector2(-2, 1.5),
		Vector2(inner[2].x - cut * 0.45, r.get_center().y - 1.0),
		Vector2(inner[5].x + cut * 0.45, r.get_center().y - 1.0),
	])
	CcDraw.draw_grad_poly(self, gloss, Color(1, 1, 1, 0.28), Color(1, 1, 1, 0.0))

	draw_polyline(CcDraw.close_polyline(inner), Color(0, 0, 0, 0.35), 1.3, true)
	draw_polyline(CcDraw.close_polyline(outer), Color("#09070F"), 1.6, true)

	var f: Font = ThemeFactory.font_bold()
	if f != null:
		var fs: int = 18
		var by: float = r.get_center().y + 7.0
		draw_string(f, Vector2(0.0, by + 2.5), title_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, Color(0, 0, 0, 0.65))
		draw_string_outline(f, Vector2(0.0, by), title_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, 5, Color("#09070F"))
		draw_string(f, Vector2(0.0, by), title_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, Color("#FFFFFF"))
