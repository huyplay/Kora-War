class_name CcRibbonHeader
extends Control
## Pointed crimson/gold metallic section header banner matching Castle Crush Store & Collection headers.

var title_text: String = ""
var style_kind: String = "crimson" # "crimson" or "gold"


func _init(p_title: String = "", p_kind: String = "crimson") -> void:
	title_text = p_title
	style_kind = p_kind
	custom_minimum_size = Vector2(180.0, 40.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var r: Rect2 = Rect2(Vector2(2.0, 2.0), Vector2(maxf(24.0, size.x - 4.0), maxf(20.0, size.y - 4.0)))
	var cut: float = r.size.y * 0.48
	var outer: PackedVector2Array = PackedVector2Array([
		Vector2(r.position.x + cut, r.position.y),
		Vector2(r.end.x - cut, r.position.y),
		Vector2(r.end.x, r.get_center().y),
		Vector2(r.end.x - cut, r.end.y),
		Vector2(r.position.x + cut, r.end.y),
		Vector2(r.position.x, r.get_center().y),
	])
	var sh: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in outer:
		sh.append(p + Vector2(0.0, 3.0))
	draw_colored_polygon(sh, Color(0, 0, 0, 0.48))

	var rim_c: Color = Color("#D4AF37") if style_kind == "crimson" else Color("#FEF08A")
	var fill_c: Color = Color("#B91C1C") if style_kind == "crimson" else Color("#D97706")
	var hi_c: Color = Color("#EF4444") if style_kind == "crimson" else Color("#FACC15")

	draw_colored_polygon(outer, rim_c)
	var inner: PackedVector2Array = PackedVector2Array()
	var c: Vector2 = r.get_center()
	for p: Vector2 in outer:
		inner.append(c + (p - c) * Vector2((r.size.x - 7.0) / r.size.x, (r.size.y - 7.0) / r.size.y))
	draw_colored_polygon(inner, fill_c)
	draw_line(inner[0] + Vector2(2, 3), inner[1] + Vector2(-2, 3), Color(hi_c.r, hi_c.g, hi_c.b, 0.55), 3.0)
	draw_polyline(CcDraw.close_polyline(outer), Color("#1E1510"), 1.6, true)

	var f: Font = ThemeFactory.font_bold()
	if f != null:
		var fs: int = 18
		var by: float = r.get_center().y + 7.0
		draw_string_outline(f, Vector2(0.0, by), title_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, 5, Color("#09070F"))
		draw_string(f, Vector2(0.0, by), title_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, Color("#FFFFFF"))
