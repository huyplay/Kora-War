class_name CcSidePillars
extends Control
## Ultrawide Castle Crush 3D-chiseled ashlar stone pillars, burnished-bronze collars,
## forged bronze banner crossbars, and multi-pleat 3D silk heraldic war-banners.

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
	if GameData != null and GameData.has_signal("content_reloaded") and not GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.connect(_on_content_reloaded)
	set_process(not OS.has_feature("headless") and DisplayServer.get_name() != "headless")


func _exit_tree() -> void:
	if GameData != null and GameData.has_signal("content_reloaded") and GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.disconnect(_on_content_reloaded)


func _on_content_reloaded(_revision: int = 0) -> void:
	queue_redraw()


func _process(delta: float) -> void:
	_wind_time += delta
	queue_redraw()


func _resolve_pillar_detail() -> float:
	if GameData == null:
		return 1.0
	var cui: Dictionary = GameData.presentation().get("combatUi", {}) as Dictionary
	return clampf(float(cui.get("sidePillarDetail", 1.0)), 0.0, 1.5)


func _draw() -> void:
	var w_tot: float = size.x if size.x > 200.0 else get_viewport_rect().size.x
	var detail: float = _resolve_pillar_detail()
	_draw_pillar(0.0, pillar_width, left_side, true, detail)
	_draw_pillar(w_tot - pillar_width, pillar_width, right_side, false, detail)


func _draw_pillar(x0: float, w: float, team: int, is_left: bool, detail: float) -> void:
	var h: float = size.y if size.y > 100.0 else get_viewport_rect().size.y

	# 1. Deep mortar base column
	draw_rect(Rect2(x0, 0.0, w, h), Color("#18141C"))

	# 2. Alternating stretcher vs staggered two-block 3D ashlar stone courses (row_h = 48px)
	var row_h: float = 48.0
	var pil_w: float = 5.0
	var masonry_x0: float = (x0 + 1.5) if is_left else (x0 + pil_w + 1.0)
	var masonry_w: float = maxf(16.0, w - pil_w - 2.5)
	var rows: int = int(ceil(h / row_h)) + 1

	for r: int in range(rows):
		var y: float = float(r) * row_h
		var shade_base: float = 0.028 * float((r * 7 + (1 if is_left else 2)) % 3 - 1)
		var by: float = y + 1.6
		var bh: float = row_h - 3.2
		if r % 2 == 0:
			# Full-width stretcher ashlar block
			var br: Rect2 = Rect2(masonry_x0, by, masonry_w, bh)
			_draw_ashlar_block(br, shade_base, r * 3 + (0 if is_left else 5), detail)
		else:
			# Staggered two-block ashlar course
			var split_ratio: float = (0.44 if (r % 4 == 1) else 0.56) if is_left else (0.56 if (r % 4 == 1) else 0.44)
			var seam_x: float = masonry_x0 + masonry_w * split_ratio
			var b_left: Rect2 = Rect2(masonry_x0, by, maxf(8.0, seam_x - masonry_x0 - 1.4), bh)
			var b_right: Rect2 = Rect2(seam_x + 1.4, by, maxf(8.0, (masonry_x0 + masonry_w) - (seam_x + 1.4)), bh)
			_draw_ashlar_block(b_left, shade_base + 0.015, r * 5 + 1, detail)
			_draw_ashlar_block(b_right, shade_base - 0.018, r * 5 + 2, detail)
			if detail > 0.35 and r % 4 == 1:
				_draw_iron_staple(Vector2(seam_x, by + bh * 0.5), true, detail)

		if detail > 0.35 and r > 0 and r % 5 == 2:
			var st_x: float = masonry_x0 + masonry_w * (0.34 if is_left else 0.66)
			_draw_iron_staple(Vector2(st_x, y), false, detail)

	# 3. Inner pilaster molding with forged iron rivets every 96px + 22px viewport cast shadow
	var edge_x: float = (x0 + w - pil_w) if is_left else x0
	draw_rect(Rect2(edge_x, 0.0, pil_w, h), Color("#120F18"))
	var mold_hi_x: float = (edge_x + 0.8) if is_left else (edge_x + pil_w - 0.8)
	draw_line(Vector2(mold_hi_x, 0.0), Vector2(mold_hi_x, h), Color(0.58, 0.56, 0.66, 0.32), 1.2)
	var trim_x: float = (x0 + w - pil_w - 0.6) if is_left else (x0 + pil_w + 0.6)
	draw_line(Vector2(trim_x, 0.0), Vector2(trim_x, h), Color(0.86, 0.69, 0.36, 0.34), 1.3)

	var riv_cx: float = edge_x + pil_w * 0.5
	var riv_y: float = 68.0
	while riv_y < h - 54.0:
		CcDraw.draw_rivet(self, Vector2(riv_cx, riv_y), 1.9, false)
		riv_y += 96.0

	var shadow_x: float = (x0 + w) if is_left else (x0 - 22.0)
	var sh_l: Color = Color(0.0, 0.0, 0.0, 0.58 if is_left else 0.0)
	var sh_r: Color = Color(0.0, 0.0, 0.0, 0.0 if is_left else 0.58)
	draw_polygon(
		PackedVector2Array([
			Vector2(shadow_x, 0.0), Vector2(shadow_x + 22.0, 0.0),
			Vector2(shadow_x + 22.0, h), Vector2(shadow_x, h),
		]),
		PackedColorArray([sh_l, sh_r, sh_r, sh_l]),
	)

	# 4. Carved stone cornice + 3D cylindrical burnished-bronze capital collar (y = 13..25) & base plinth collar (y = h - 44 .. h - 32)
	_draw_carved_cornice_and_plinth(x0, w, h)
	_draw_bronze_collar(x0, w, 13.0, 25.0)
	if h > 140.0:
		_draw_bronze_collar(x0, w, h - 44.0, h - 32.0)

	# 5. Forged bronze banner crossbar (rod_y = 28.0) with corbel brackets & 3D gold spherical finials
	var rod_y: float = 28.0
	for brk_x: float in [x0 + 7.5, x0 + w - 11.5]:
		var corbel: Rect2 = Rect2(brk_x, rod_y - 2.5, 4.0, 14.5)
		draw_rect(Rect2(corbel.position + Vector2(0.0, 2.0), corbel.size), Color(0.0, 0.0, 0.0, 0.58))
		draw_rect(corbel, Color("#334155"))
		draw_rect(corbel, Color("#09070F"), false, 1.1)

	var rod_r: Rect2 = Rect2(x0 + 4.5, rod_y, w - 9.0, 10.0)
	draw_rect(Rect2(rod_r.position + Vector2(0.0, 3.8), rod_r.size), Color(0.0, 0.0, 0.0, 0.62))
	CcDraw.draw_grad_poly(self, PackedVector2Array([
		rod_r.position, Vector2(rod_r.end.x, rod_r.position.y), rod_r.end, Vector2(rod_r.position.x, rod_r.end.y),
	]), Color("#FEF9C3"), Color("#78350F"))
	draw_line(
		Vector2(rod_r.position.x, rod_r.position.y + 2.6),
		Vector2(rod_r.end.x, rod_r.position.y + 2.6),
		Color("#FFFFFF"),
		1.6,
	)
	draw_rect(rod_r, Color("#271505"), false, 1.5)

	for fx: float in [x0 + 5.0, x0 + w - 5.0]:
		var fc: Vector2 = Vector2(fx, rod_y + 5.0)
		draw_circle(fc + Vector2(0.0, 1.8), 6.0, Color(0.0, 0.0, 0.0, 0.56))
		draw_circle(fc, 6.0, Color("#92400E"))
		draw_circle(fc + Vector2(0.0, -0.7), 4.7, Color("#FACC15"))
		draw_circle(fc + Vector2(-1.4, -1.8), 1.7, Color("#FFFBEB"))
		draw_arc(fc, 6.0, 0.0, TAU, 14, Color("#271505"), 1.4)

	# 6. Multi-pleat 3D shaded silk swallowtail war-banner + golden tassels + 3D Golden Heraldic Emblem
	_draw_silk_war_banner(x0, w, h, rod_y, team, is_left)


func _draw_ashlar_block(br: Rect2, shade: float, seed_i: int, detail: float) -> void:
	if br.size.x < 6.0 or br.size.y < 6.0:
		return
	var cham: float = minf(4.5, minf(br.size.x, br.size.y) * 0.24)
	var ir: Rect2 = br.grow(-cham)

	var tl_o: Vector2 = br.position
	var tr_o: Vector2 = Vector2(br.end.x, br.position.y)
	var br_o: Vector2 = br.end
	var bl_o: Vector2 = Vector2(br.position.x, br.end.y)

	var tl_i: Vector2 = ir.position
	var tr_i: Vector2 = Vector2(ir.end.x, ir.position.y)
	var br_i: Vector2 = ir.end
	var bl_i: Vector2 = Vector2(ir.position.x, ir.end.y)

	# 4 trapezoidal 3D bevel chamfers (top lit, left key-light, right mid-shadow, bottom deep-shadow)
	draw_colored_polygon(PackedVector2Array([tl_o, tr_o, tr_i, tl_i]), Color(0.55 + shade, 0.52 + shade, 0.54 + shade, 1.0))
	draw_colored_polygon(PackedVector2Array([tl_o, tl_i, bl_i, bl_o]), Color(0.45 + shade, 0.43 + shade, 0.45 + shade, 1.0))
	draw_colored_polygon(PackedVector2Array([tr_o, br_o, br_i, tr_i]), Color(0.24 + shade, 0.22 + shade, 0.25 + shade, 1.0))
	draw_colored_polygon(PackedVector2Array([bl_i, br_i, br_o, bl_o]), Color(0.15 + shade, 0.13 + shade, 0.16 + shade, 1.0))

	# Vertical stone gradient across inner chiseled table
	var top_c: Color = Color(0.40 + shade, 0.38 + shade, 0.40 + shade, 1.0)
	var bot_c: Color = Color(0.28 + shade, 0.26 + shade, 0.28 + shade, 1.0)
	CcDraw.draw_grad_poly(self, PackedVector2Array([tl_i, tr_i, br_i, bl_i]), top_c, bot_c)

	# Crisp inner bevel ridge highlight
	draw_line(tl_i, tr_i, Color(1.0, 0.98, 0.95, 0.22), 1.1)
	draw_line(tl_i, bl_i, Color(1.0, 0.98, 0.95, 0.14), 1.0)

	if detail > 0.35 and ir.size.x >= 12.0 and ir.size.y >= 12.0:
		var det_s: float = clampf((detail - 0.25) / 0.95, 0.20, 1.30)
		# Mason chisel marks
		var cx1: float = ir.position.x + ir.size.x * (0.24 + float(seed_i % 3) * 0.16)
		var cy1: float = ir.position.y + ir.size.y * 0.38
		draw_line(Vector2(cx1, cy1), Vector2(cx1 + 5.5, cy1 - 2.2), Color(0.05, 0.04, 0.07, 0.28 * det_s), 1.1)
		draw_line(Vector2(cx1 + 0.5, cy1 + 1.1), Vector2(cx1 + 6.0, cy1 - 1.1), Color(1.0, 1.0, 1.0, 0.12 * det_s), 0.9)
		if ir.size.x > 24.0:
			var cx2: float = ir.position.x + ir.size.x * 0.66
			var cy2: float = ir.position.y + ir.size.y * 0.68
			draw_line(Vector2(cx2, cy2), Vector2(cx2 + 5.0, cy2 - 1.8), Color(0.05, 0.04, 0.07, 0.24 * det_s), 1.0)

		# Weathered spall cracks on selected courses
		if seed_i % 3 == 0:
			var sp0: Vector2 = Vector2(ir.position.x + ir.size.x * 0.32, br.position.y + 1.0)
			var sp1: Vector2 = sp0 + Vector2(4.2, 9.5)
			var sp2: Vector2 = sp1 + Vector2(-3.0, 8.5)
			draw_polyline(PackedVector2Array([sp0, sp1, sp2]), Color(0.04, 0.03, 0.06, 0.38 * det_s), 1.2, true)
			draw_line(sp1, sp1 + Vector2(5.0, 4.2), Color(0.04, 0.03, 0.06, 0.28 * det_s), 1.0, true)


func _draw_iron_staple(center: Vector2, across_vertical_seam: bool, detail: float) -> void:
	var a_s: float = clampf(detail, 0.4, 1.25)
	if across_vertical_seam:
		var p_l: Vector2 = center + Vector2(-4.8, 0.0)
		var p_r: Vector2 = center + Vector2(4.8, 0.0)
		draw_circle(p_l, 1.7, Color(0.03, 0.02, 0.05, 0.75 * a_s))
		draw_circle(p_r, 1.7, Color(0.03, 0.02, 0.05, 0.75 * a_s))
		draw_line(p_l, p_r, Color(0.10, 0.11, 0.15, 0.85 * a_s), 2.8)
		draw_line(p_l + Vector2(0.0, -0.6), p_r + Vector2(0.0, -0.6), Color(0.62, 0.68, 0.78, 0.46 * a_s), 1.0)
	else:
		var p_t: Vector2 = center + Vector2(0.0, -4.4)
		var p_b: Vector2 = center + Vector2(0.0, 4.4)
		draw_circle(p_t, 1.6, Color(0.03, 0.02, 0.05, 0.75 * a_s))
		draw_circle(p_b, 1.6, Color(0.03, 0.02, 0.05, 0.75 * a_s))
		draw_line(p_t, p_b, Color(0.10, 0.11, 0.15, 0.85 * a_s), 2.6)
		draw_line(p_t + Vector2(-0.5, 0.0), p_b + Vector2(-0.5, 0.0), Color(0.62, 0.68, 0.78, 0.45 * a_s), 1.0)


func _draw_carved_cornice_and_plinth(x0: float, w: float, h: float) -> void:
	# Carved upper stone cornice (y = 0..13)
	var corn_top: Rect2 = Rect2(x0 + 0.5, 0.0, w - 1.0, 8.5)
	CcDraw.draw_grad_poly(self, PackedVector2Array([
		corn_top.position, Vector2(corn_top.end.x, 0.0), corn_top.end, Vector2(corn_top.position.x, corn_top.end.y),
	]), Color("#76707C"), Color("#3C3844"))
	var corn_neck: PackedVector2Array = PackedVector2Array([
		Vector2(x0 + 0.5, 8.5),
		Vector2(x0 + w - 0.5, 8.5),
		Vector2(x0 + w - 3.0, 13.0),
		Vector2(x0 + 3.0, 13.0),
	])
	CcDraw.draw_grad_poly(self, corn_neck, Color("#35313D"), Color("#1A1720"))
	draw_line(Vector2(x0 + 1.0, 1.0), Vector2(x0 + w - 1.0, 1.0), Color(1.0, 0.98, 0.95, 0.28), 1.3)

	# Stepped carved stone base plinth (y = h - 32..h)
	if h > 140.0:
		var pl_y0: float = h - 32.0
		var pl_slope: PackedVector2Array = PackedVector2Array([
			Vector2(x0 + 3.0, pl_y0),
			Vector2(x0 + w - 3.0, pl_y0),
			Vector2(x0 + w - 0.5, pl_y0 + 7.0),
			Vector2(x0 + 0.5, pl_y0 + 7.0),
		])
		CcDraw.draw_grad_poly(self, pl_slope, Color("#686270"), Color("#3D3946"))
		var pl_base: Rect2 = Rect2(x0 + 0.5, pl_y0 + 7.0, w - 1.0, 25.0)
		_draw_ashlar_block(pl_base, -0.03, 7, 0.5)


func _draw_bronze_collar(x0: float, w: float, y_top: float, y_bot: float) -> void:
	var cr: Rect2 = Rect2(x0 + 1.0, y_top, w - 2.0, y_bot - y_top)
	var ym: float = y_top + cr.size.y * 0.45
	draw_rect(Rect2(cr.position + Vector2(0.0, 3.0), cr.size), Color(0.0, 0.0, 0.0, 0.58))

	CcDraw.draw_grad_poly(self, PackedVector2Array([
		cr.position, Vector2(cr.end.x, y_top), Vector2(cr.end.x, ym), Vector2(cr.position.x, ym),
	]), Color("#FEF08A"), Color("#B45309"))
	CcDraw.draw_grad_poly(self, PackedVector2Array([
		Vector2(cr.position.x, ym), Vector2(cr.end.x, ym), cr.end, Vector2(cr.position.x, cr.end.y),
	]), Color("#B45309"), Color("#3F1D06"))

	draw_line(Vector2(cr.position.x + 1.5, y_top + 2.6), Vector2(cr.end.x - 1.5, y_top + 2.6), Color(1.0, 0.99, 0.90, 0.72), 1.5)
	draw_rect(cr, Color("#1E0F04"), false, 1.5)

	# 3 forged dome rivets across the cylindrical bronze collar
	var cy: float = (y_top + y_bot) * 0.5 + 0.3
	for rx: float in [x0 + 10.0, x0 + w * 0.5, x0 + w - 10.0]:
		CcDraw.draw_rivet(self, Vector2(rx, cy), 2.3, true)


func _draw_silk_war_banner(x0: float, w: float, h: float, rod_y: float, team: int, is_left: bool) -> void:
	var bx0: float = x0 + 6.5
	var bx1: float = x0 + w - 6.5
	var bw: float = bx1 - bx0
	var bxm: float = (bx0 + bx1) * 0.5
	var by0: float = rod_y + 10.0
	var by_tip: float = clampf(h * 0.74, by0 + 120.0, maxf(by0 + 120.0, h - 58.0))
	var by_notch: float = by_tip - 40.0

	var cloth_top: Color = Color("#2563EB") if team == 0 else Color("#DC2626")
	var cloth_bot: Color = Color("#13204A") if team == 0 else Color("#58080D")
	var cloth_hi: Color = Color("#7DD3FC") if team == 0 else Color("#FECACA")

	var sway: float = sin(_wind_time * 1.85 + (0.0 if is_left else 1.4)) * 2.4
	var banner_pts: PackedVector2Array = PackedVector2Array([
		Vector2(bx0, by0),
		Vector2(bx1, by0),
		Vector2(bx1 + sway, by_tip),
		Vector2(bxm + sway * 0.65, by_notch),
		Vector2(bx0 + sway, by_tip),
	])

	# Cast cloth shadow on stone column
	draw_colored_polygon(CcDraw.shift_poly(banner_pts, Vector2(2.6 if is_left else -2.6, 8.5)), Color(0.0, 0.0, 0.0, 0.60))
	CcDraw.draw_grad_poly(self, banner_pts, cloth_top, cloth_bot)

	# Multi-pleat 3D silk folds: 2 sunlit sheen ridges + 2 deep fold troughs
	var pleat_hi_l: PackedVector2Array = PackedVector2Array([
		Vector2(bx0 + bw * 0.14, by0),
		Vector2(bx0 + bw * 0.36, by0),
		Vector2(bx0 + bw * 0.38 + sway * 0.55, by_notch + 8.0),
		Vector2(bx0 + bw * 0.14 + sway * 0.90, by_tip - 16.0),
	])
	CcDraw.draw_grad_poly(self, pleat_hi_l, Color(cloth_hi.r, cloth_hi.g, cloth_hi.b, 0.36), Color(cloth_hi.r, cloth_hi.g, cloth_hi.b, 0.12))

	var pleat_hi_r: PackedVector2Array = PackedVector2Array([
		Vector2(bx0 + bw * 0.76, by0),
		Vector2(bx0 + bw * 0.90, by0),
		Vector2(bx0 + bw * 0.90 + sway * 0.92, by_tip - 15.0),
		Vector2(bx0 + bw * 0.74 + sway * 0.80, by_tip - 28.0),
	])
	CcDraw.draw_grad_poly(self, pleat_hi_r, Color(cloth_hi.r, cloth_hi.g, cloth_hi.b, 0.28), Color(cloth_hi.r, cloth_hi.g, cloth_hi.b, 0.08))

	var trough_c: PackedVector2Array = PackedVector2Array([
		Vector2(bx0 + bw * 0.48, by0),
		Vector2(bx0 + bw * 0.72, by0),
		Vector2(bx0 + bw * 0.70 + sway * 0.78, by_tip - 24.0),
		Vector2(bxm + sway * 0.65, by_notch),
	])
	draw_colored_polygon(trough_c, Color(0.0, 0.0, 0.0, 0.28))

	var trough_l: PackedVector2Array = PackedVector2Array([
		Vector2(bx0 + 1.5, by0),
		Vector2(bx0 + bw * 0.12, by0),
		Vector2(bx0 + bw * 0.12 + sway * 0.88, by_tip - 14.0),
		Vector2(bx0 + 1.5 + sway, by_tip - 4.0),
	])
	draw_colored_polygon(trough_l, Color(0.0, 0.0, 0.0, 0.22))

	# Upper diagonal silk sheen across cloth chest
	draw_colored_polygon(PackedVector2Array([
		Vector2(bx0 + 2.0, by0 + 10.0),
		Vector2(bx1 - 2.0, by0 + 34.0),
		Vector2(bx1 - 2.0, by0 + 54.0),
		Vector2(bx0 + 2.0, by0 + 30.0),
	]), Color(1.0, 1.0, 1.0, 0.08))

	# Crisp 3D Golden Heraldic Emblem on upper-middle silk banner
	var crest_c: Vector2 = Vector2(bxm + sway * 0.30, by0 + (by_notch - by0) * 0.37)
	if team == 0:
		_draw_blue_aether_emblem(crest_c)
	else:
		_draw_crimson_war_emblem(crest_c)

	# Double braided gold embroidery + crisp outer dark silhouette
	var outer_emb: PackedVector2Array = PackedVector2Array([
		Vector2(bx0 + 3.2, by0 + 2.2),
		Vector2(bx1 - 3.2, by0 + 2.2),
		Vector2(bx1 - 3.2 + sway, by_tip - 7.5),
		Vector2(bxm + sway * 0.65, by_notch - 4.5),
		Vector2(bx0 + 3.2 + sway, by_tip - 7.5),
	])
	var inner_emb: PackedVector2Array = PackedVector2Array([
		Vector2(bx0 + 5.6, by0 + 4.5),
		Vector2(bx1 - 5.6, by0 + 4.5),
		Vector2(bx1 - 5.6 + sway * 0.94, by_tip - 14.5),
		Vector2(bxm + sway * 0.65, by_notch - 8.5),
		Vector2(bx0 + 5.6 + sway * 0.94, by_tip - 14.5),
	])
	draw_polyline(CcDraw.close_polyline(outer_emb), Color("#FACC15"), 1.8, true)
	draw_polyline(CcDraw.close_polyline(inner_emb), Color(0.99, 0.94, 0.56, 0.56), 1.0, true)
	draw_polyline(CcDraw.close_polyline(banner_pts), Color("#09070F"), 2.0, true)

	# Golden tip tassels hanging from both swallowtail points
	for tip_pt: Vector2 in [Vector2(bx0 + sway, by_tip), Vector2(bx1 + sway, by_tip)]:
		draw_circle(tip_pt + Vector2(0.0, 1.5), 2.6, Color(0.0, 0.0, 0.0, 0.55))
		var tassel: PackedVector2Array = PackedVector2Array([
			tip_pt + Vector2(-1.5, 1.5),
			tip_pt + Vector2(1.5, 1.5),
			tip_pt + Vector2(3.4, 9.5),
			tip_pt + Vector2(-3.4, 9.5),
		])
		CcDraw.draw_grad_poly(self, tassel, Color("#FEF08A"), Color("#B45309"))
		draw_polyline(CcDraw.close_polyline(tassel), Color("#271505"), 1.1, true)
		draw_circle(tip_pt + Vector2(0.0, 1.0), 2.3, Color("#FEF9C3"))
		draw_arc(tip_pt + Vector2(0.0, 1.0), 2.3, 0.0, TAU, 10, Color("#271505"), 1.0)

	# Silk loops wrapped over forged bronze crossbar
	for lx: float in [bx0 + 2.5, bxm - 3.3, bx1 - 9.2]:
		var lr: Rect2 = Rect2(lx, rod_y - 1.5, 6.6, 13.0)
		CcDraw.draw_grad_poly(self, PackedVector2Array([
			lr.position, Vector2(lr.end.x, lr.position.y), lr.end, Vector2(lr.position.x, lr.end.y),
		]), cloth_hi, cloth_bot)
		draw_line(Vector2(lr.position.x + 1.0, lr.end.y - 2.0), Vector2(lr.end.x - 1.0, lr.end.y - 2.0), Color("#FACC15"), 1.2)
		draw_rect(lr, Color("#09070F"), false, 1.2)


func _draw_blue_aether_emblem(c: Vector2) -> void:
	# Team 0 Blue: Crowned Sapphire Aether Shield + 8-Point Golden Starburst
	var r: float = 12.5
	draw_circle(c + Vector2(0.0, 2.0), r * 1.15, Color(0.0, 0.0, 0.0, 0.36))
	CcDraw.draw_crown_shield(self, c + Vector2(0.0, 2.0), r, Color("#0284C7"), Color("#FACC15"))

	var sc: Vector2 = c + Vector2(0.0, 3.8)
	var star: PackedVector2Array = PackedVector2Array()
	for i: int in range(16):
		var a: float = -PI * 0.5 + float(i) * (TAU / 16.0)
		var rad: float = (6.6 if i % 4 == 0 else (4.6 if i % 2 == 0 else 1.9))
		star.append(sc + Vector2(cos(a), sin(a)) * rad)
	draw_colored_polygon(star, Color("#FEF9C3"))
	draw_circle(sc, 2.0, Color("#38BDF8"))
	draw_circle(sc + Vector2(-0.5, -0.5), 0.8, Color("#FFFFFF"))


func _draw_crimson_war_emblem(c: Vector2) -> void:
	# Team 1 Crimson: Horned Ruby War-Crest + Crossed Blades
	var r: float = 12.5
	draw_circle(c + Vector2(0.0, 2.0), r * 1.15, Color(0.0, 0.0, 0.0, 0.38))

	# Crossed diagonal war-blades behind horned crest
	for sx: float in [-1.0, 1.0]:
		var p_tip: Vector2 = c + Vector2(sx * 13.5, -11.5)
		var p_hilt: Vector2 = c + Vector2(-sx * 11.5, 13.5)
		draw_line(p_hilt, p_tip, Color("#09070F"), 4.2, true)
		draw_line(p_hilt, p_tip, Color("#F1F5F9"), 2.2, true)
		var gd_c: Vector2 = p_hilt.lerp(p_tip, 0.24)
		var perp: Vector2 = Vector2(sx, 1.0).normalized() * 4.2
		draw_line(gd_c - perp, gd_c + perp, Color("#FACC15"), 2.2, true)
		draw_circle(p_hilt, 2.1, Color("#FACC15"))

	# Twin sweeping golden war-horns
	for side_h: float in [-1.0, 1.0]:
		var horn: PackedVector2Array = PackedVector2Array([
			c + Vector2(side_h * 5.0, -5.5),
			c + Vector2(side_h * 13.0, -8.5),
			c + Vector2(side_h * 14.5, -15.0),
			c + Vector2(side_h * 9.5, -10.5),
			c + Vector2(side_h * 4.0, -8.5),
		])
		CcDraw.draw_grad_poly(self, horn, Color("#FEF9C3"), Color("#B45309"))
		draw_polyline(CcDraw.close_polyline(horn), Color("#271505"), 1.1, true)

	# Forged gold-rimmed crimson escutcheon + faceted Ruby heart
	var crest: PackedVector2Array = PackedVector2Array([
		c + Vector2(-9.5, -6.5),
		c + Vector2(0.0, -9.0),
		c + Vector2(9.5, -6.5),
		c + Vector2(8.2, 4.0),
		c + Vector2(0.0, 12.5),
		c + Vector2(-8.2, 4.0),
	])
	draw_colored_polygon(CcDraw.shift_poly(crest, Vector2(0.0, 2.0)), Color(0.0, 0.0, 0.0, 0.55))
	CcDraw.draw_grad_poly(self, crest, Color("#FEF08A"), Color("#B45309"))
	var crest_in: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in crest:
		crest_in.append(c + (p - c) * 0.74)
	CcDraw.draw_grad_poly(self, crest_in, Color("#7F1D1D"), Color("#2A0406"))
	draw_polyline(CcDraw.close_polyline(crest), Color("#271505"), 1.4, true)
	CcDraw.draw_gem_3d(self, c + Vector2(0.0, 1.8), 5.2, Color("#EF4444"))
