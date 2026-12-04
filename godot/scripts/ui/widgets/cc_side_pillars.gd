class_name CcSidePillars
extends Control
## Ultrawide Castle Crush 3D chiseled medieval stone pillars + cylindrical gold rods + billowing royal banners.

var left_side: int = 0   # 0 = Royal Blue, 1 = Royal Crimson
var right_side: int = 0  # 0 = Royal Blue, 1 = Royal Crimson
var pillar_width: float = 58.0
var _wind_time: float = 0.0


func _init(p_left: int = 0, p_right: int = 0, p_width: float = 58.0) -> void:
	left_side = p_left
	right_side = p_right
	pillar_width = p_width
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	set_process(not OS.has_feature("headless") and DisplayServer.get_name() != "headless")


func _process(delta: float) -> void:
	_wind_time += delta
	queue_redraw()


func _draw() -> void:
	var w_tot: float = size.x if size.x > 200.0 else get_viewport_rect().size.x
	_draw_pillar(0.0, pillar_width, left_side, true)
	_draw_pillar(w_tot - pillar_width, pillar_width, right_side, false)


func _draw_pillar(x0: float, w: float, team: int, is_left: bool) -> void:
	var h: float = size.y if size.y > 100.0 else get_viewport_rect().size.y

	# 1. Deep mortar base column
	draw_rect(Rect2(x0, 0.0, w, h), Color("#231F24"))

	# 2. Chiseled 3D Castle Ashlar Stone Blocks
	var row_h: float = 52.0
	var rows: int = int(ceil(h / row_h)) + 1
	for r: int in range(rows):
		var y: float = float(r) * row_h
		var shade: float = 0.035 * float((r * 5) % 3 - 1)
		var top_c: Color = Color(0.38 + shade, 0.36 + shade, 0.37 + shade, 1.0)
		var bot_c: Color = Color(0.25 + shade, 0.23 + shade, 0.24 + shade, 1.0)
		var br: Rect2 = Rect2(x0 + 2.0, y + 2.0, w - 4.0, row_h - 4.0)
		CcDraw.draw_grad_poly(self, PackedVector2Array([
			br.position, Vector2(br.end.x, br.position.y), br.end, Vector2(br.position.x, br.end.y)
		]), top_c, bot_c)
		# Chiseled stone bevel highlights & mortar cracks
		draw_line(br.position, Vector2(br.end.x, br.position.y), Color(1, 1, 1, 0.16), 1.6)
		draw_line(Vector2(br.position.x, br.end.y), br.end, Color(0, 0, 0, 0.55), 2.0)
		if r % 2 == 1:
			var seam_x: float = x0 + w * (0.48 if is_left else 0.54)
			draw_line(Vector2(seam_x, br.position.y), Vector2(seam_x, br.end.y), Color(0, 0, 0, 0.48), 2.2)
			draw_line(Vector2(seam_x + 2.0, br.position.y), Vector2(seam_x + 2.0, br.end.y), Color(1, 1, 1, 0.09), 1.2)
		elif r % 3 == 0:
			# Subtle battle crack
			draw_line(Vector2(x0 + 10.0, y + 12.0), Vector2(x0 + 22.0, y + 26.0), Color(0, 0, 0, 0.28), 1.3)

	# 3. Inner architectural stone molding + soft ambient shadow onto game viewport
	var edge_x: float = (x0 + w - 4.0) if is_left else x0
	draw_rect(Rect2(edge_x, 0.0, 4.0, h), Color("#14111A"))
	var shadow_x: float = (x0 + w) if is_left else (x0 - 18.0)
	var sh_l: Color = Color(0, 0, 0, 0.48 if is_left else 0.0)
	var sh_r: Color = Color(0, 0, 0, 0.0 if is_left else 0.48)
	draw_polygon(
		PackedVector2Array([
			Vector2(shadow_x, 0.0), Vector2(shadow_x + 18.0, 0.0),
			Vector2(shadow_x + 18.0, h), Vector2(shadow_x, h),
		]),
		PackedColorArray([sh_l, sh_r, sh_r, sh_l]),
	)

	# 4. 3D Cylindrical Golden Banner Rod + Finials
	var rod_y: float = 11.0
	var rod_r: Rect2 = Rect2(x0 + 3.0, rod_y, w - 6.0, 12.0)
	draw_rect(Rect2(rod_r.position + Vector2(0, 4), rod_r.size), Color(0, 0, 0, 0.58))
	CcDraw.draw_grad_poly(self, PackedVector2Array([
		rod_r.position, Vector2(rod_r.end.x, rod_r.position.y), rod_r.end, Vector2(rod_r.position.x, rod_r.end.y)
	]), Color("#FEF08A"), Color("#92400E"))
	draw_line(Vector2(rod_r.position.x, rod_r.position.y + 3.0), Vector2(rod_r.end.x, rod_r.position.y + 3.0), Color("#FFFFFF"), 1.6)
	draw_rect(rod_r, Color("#271505"), false, 1.4)
	# Sculpted end finials
	for fx: float in [x0 + 1.0, x0 + w - 8.0]:
		var fr: Rect2 = Rect2(fx, rod_y - 4.0, 7.0, 20.0)
		CcDraw.draw_grad_poly(self, CcDraw.chamfer_poly(fr, 2.0), Color("#FEF08A"), Color("#B45309"))
		draw_rect(fr, Color("#271505"), false, 1.3)

	# 5. Billowing Royal Swallowtail Cloth Banner with Fold Shading & Gold Embroidery
	var bx0: float = x0 + 6.5
	var bx1: float = x0 + w - 6.5
	var bxm: float = (bx0 + bx1) * 0.5
	var by0: float = rod_y + 12.0
	var by_tip: float = minf(h * 0.74, h - 38.0)
	var by_notch: float = by_tip - 40.0

	var cloth_top: Color = Color("#2563EB") if team == 0 else Color("#DC2626")
	var cloth_bot: Color = Color("#1E3A8A") if team == 0 else Color("#7F1D1D")
	var cloth_hi: Color = Color("#60A5FA") if team == 0 else Color("#F87171")

	var sway: float = sin(_wind_time * 1.85 + (0.0 if is_left else 1.4)) * 2.4
	var banner_pts: PackedVector2Array = PackedVector2Array([
		Vector2(bx0, by0),
		Vector2(bx1, by0),
		Vector2(bx1 + sway, by_tip),
		Vector2(bxm + sway * 0.65, by_notch),
		Vector2(bx0 + sway, by_tip),
	])
	# Cast cloth shadow on stone column
	draw_colored_polygon(CcDraw.shift_poly(banner_pts, Vector2(2.0 if is_left else -2.0, 8.0)), Color(0, 0, 0, 0.55))
	CcDraw.draw_grad_poly(self, banner_pts, cloth_top, cloth_bot)

	# 3D wavy vertical cloth folds
	draw_colored_polygon(PackedVector2Array([
		Vector2(bx0 + (bx1 - bx0) * 0.18, by0),
		Vector2(bx0 + (bx1 - bx0) * 0.44, by0),
		Vector2(bxm - 2.0, by_notch),
		Vector2(bx0 + (bx1 - bx0) * 0.15, by_tip - 18.0),
	]), Color(cloth_hi.r, cloth_hi.g, cloth_hi.b, 0.28))
	draw_colored_polygon(PackedVector2Array([
		Vector2(bxm + 3.0, by0),
		Vector2(bx1 - 4.0, by0),
		Vector2(bx1 - 4.0, by_tip - 8.0),
		Vector2(bxm + 3.0, by_notch + 4.0),
	]), Color(0, 0, 0, 0.24))

	# Inner gold embroidery line + outer dark silhouette
	var inset_pts: PackedVector2Array = PackedVector2Array([
		Vector2(bx0 + 3.5, by0 + 2.0),
		Vector2(bx1 - 3.5, by0 + 2.0),
		Vector2(bx1 - 3.5, by_tip - 8.0),
		Vector2(bxm, by_notch - 5.0),
		Vector2(bx0 + 3.5, by_tip - 8.0),
	])
	draw_polyline(CcDraw.close_polyline(inset_pts), Color("#EAB308"), 1.6, true)
	draw_polyline(CcDraw.close_polyline(banner_pts), Color("#09070F"), 1.8, true)

	# Cloth loops wrapped over golden rod
	for lx: float in [bx0 + 3.0, bxm - 3.5, bx1 - 10.0]:
		var lr: Rect2 = Rect2(lx, rod_y - 1.5, 7.0, 15.0)
		CcDraw.draw_grad_poly(self, PackedVector2Array([
			lr.position, Vector2(lr.end.x, lr.position.y), lr.end, Vector2(lr.position.x, lr.end.y)
		]), cloth_hi, cloth_bot)
		draw_rect(lr, Color("#09070F"), false, 1.2)
