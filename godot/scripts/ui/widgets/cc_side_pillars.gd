class_name CcSidePillars
extends Control
## Ultrawide Castle Crush carved medieval stone pillars + hanging swallowtail royal banners.

var left_side: int = 0   # 0 = Royal Blue, 1 = Royal Crimson
var right_side: int = 0  # 0 = Royal Blue, 1 = Royal Crimson
var pillar_width: float = 62.0


func _init(p_left: int = 0, p_right: int = 0, p_width: float = 62.0) -> void:
	left_side = p_left
	right_side = p_right
	pillar_width = p_width
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	_draw_pillar(0.0, pillar_width, left_side, true)
	_draw_pillar(size.x - pillar_width, pillar_width, right_side, false)


func _draw_pillar(x0: float, w: float, team: int, is_left: bool) -> void:
	var h: float = size.y
	# Base dark stone column
	draw_rect(Rect2(x0, 0.0, w, h), Color("#3F3A3A"))

	# Carved stone blocks
	var row_h: float = 54.0
	var rows: int = int(ceil(h / row_h)) + 1
	for r: int in range(rows):
		var y: float = float(r) * row_h
		var shade: float = 0.04 * float((r * 3) % 3 - 1)
		var block_col: Color = Color(0.28 + shade, 0.26 + shade, 0.27 + shade, 1.0)
		draw_rect(Rect2(x0 + 2.0, y + 2.0, w - 4.0, row_h - 4.0), block_col)
		# Top mortar bevel & bottom shadow
		draw_line(Vector2(x0 + 2.0, y + 2.0), Vector2(x0 + w - 2.0, y + 2.0), Color(1, 1, 1, 0.10), 1.5)
		draw_line(Vector2(x0 + 2.0, y + row_h - 2.0), Vector2(x0 + w - 2.0, y + row_h - 2.0), Color(0, 0, 0, 0.42), 2.0)
		if r % 2 == 1:
			var seam_x: float = x0 + w * 0.52
			draw_line(Vector2(seam_x, y + 2.0), Vector2(seam_x, y + row_h - 2.0), Color(0, 0, 0, 0.35), 2.0)

	# Inner vertical shadow edge bordering the main 16:9 game frame
	var edge_x: float = (x0 + w - 3.0) if is_left else x0
	draw_rect(Rect2(edge_x, 0.0, 3.0, h), Color("#17131F"))
	var shadow_x: float = (x0 + w) if is_left else (x0 - 12.0)
	draw_rect(Rect2(shadow_x, 0.0, 12.0, h), Color(0.0, 0.0, 0.0, 0.36))

	# Golden curtain rod at top
	var rod_y: float = 12.0
	var rod_rect: Rect2 = Rect2(x0 + 3.0, rod_y, w - 6.0, 12.0)
	draw_rect(Rect2(rod_rect.position + Vector2(0, 3), rod_rect.size), Color(0, 0, 0, 0.5))
	draw_rect(rod_rect, Color("#D4AF37"))
	draw_rect(Rect2(rod_rect.position.x, rod_rect.position.y + 2.0, rod_rect.size.x, 3.0), Color("#FEF08A"))
	# Rod end finials
	draw_rect(Rect2(x0 + 1.0, rod_y - 3.0, 6.0, 18.0), Color("#F59E0B"))
	draw_rect(Rect2(x0 + w - 7.0, rod_y - 3.0, 6.0, 18.0), Color("#F59E0B"))

	# Hanging Royal Swallowtail Banner
	var bx0: float = x0 + 7.0
	var bx1: float = x0 + w - 7.0
	var bxm: float = (bx0 + bx1) * 0.5
	var by0: float = rod_y + 12.0
	var by_tip: float = minf(h * 0.74, h - 42.0)
	var by_notch: float = by_tip - 38.0

	var cloth_main: Color = Color("#1D4ED8") if team == 0 else Color("#B91C1C")
	var cloth_dark: Color = Color("#1E3A8A") if team == 0 else Color("#7F1D1D")
	var cloth_hi: Color = Color("#3B82F6") if team == 0 else Color("#EF4444")
	var trim_gold: Color = Color("#D97706")

	var banner_pts: PackedVector2Array = PackedVector2Array([
		Vector2(bx0, by0),
		Vector2(bx1, by0),
		Vector2(bx1, by_tip),
		Vector2(bxm, by_notch),
		Vector2(bx0, by_tip),
	])
	var sh_pts: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in banner_pts:
		sh_pts.append(p + Vector2(0.0, 6.0))
	draw_colored_polygon(sh_pts, Color(0, 0, 0, 0.48))
	draw_colored_polygon(banner_pts, cloth_main)

	# Vertical cloth fold shading
	draw_colored_polygon(PackedVector2Array([
		Vector2(bx0 + (bx1 - bx0) * 0.25, by0),
		Vector2(bxm, by0),
		Vector2(bxm, by_notch),
		Vector2(bx0 + (bx1 - bx0) * 0.22, by_tip - 16.0),
	]), Color(cloth_hi.r, cloth_hi.g, cloth_hi.b, 0.32))
	draw_colored_polygon(PackedVector2Array([
		Vector2(bxm, by0),
		Vector2(bx1, by0),
		Vector2(bx1, by_tip),
		Vector2(bxm, by_notch),
	]), Color(cloth_dark.r, cloth_dark.g, cloth_dark.b, 0.35))

	# Gold trim border inset
	draw_polyline(CcDraw.close_polyline(banner_pts), trim_gold, 2.2, true)

	# Hanging loops over golden rod
	for lx: float in [bx0 + 4.0, bxm - 3.0, bx1 - 10.0]:
		draw_rect(Rect2(lx, rod_y - 1.0, 6.0, 14.0), cloth_dark)
		draw_rect(Rect2(lx, rod_y, 6.0, 4.0), cloth_hi)
