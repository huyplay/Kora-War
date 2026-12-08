class_name CcHeaderBar
extends Control
## Castle Crush stepped gothic bronze-and-gold top header beam with 3D Gear/Back, Crown XP bar,
## chamfered Nameplate + Trophy drop badge, and faceted 3D Gems & Gold wells.

signal left_pressed
signal gems_pressed
signal gold_pressed

var is_subscreen: bool = false
var center_title: String = "Chiến Tướng"
var trophy_count: int = 1200
var show_trophy: bool = true
var castle_level: int = 9
var xp_text: String = "2450/3000"
var xp_ratio: float = 0.82
var gems_count: int = 450
var gold_count: int = 7250

var left_btn: Button
var gems_btn: Button
var gold_btn: Button
var _pulse_kind: String = ""
var _pulse_alpha: float = 0.0
var _pulse_tw: Tween = null


func _init(p_subscreen: bool = false, p_title: String = "Chiến Tướng") -> void:
	is_subscreen = p_subscreen
	center_title = p_title
	custom_minimum_size = Vector2(0.0, 74.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_bottom = 74.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_layout_buttons)
	var vp: Viewport = get_viewport()
	if vp != null and not vp.size_changed.is_connected(_layout_buttons):
		vp.size_changed.connect(_layout_buttons)

	left_btn = Button.new()
	left_btn.flat = true
	for st: String in ["normal", "hover", "pressed", "focus"]:
		left_btn.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	left_btn.pressed.connect(func() -> void:
		if AudioBus != null:
			AudioBus.play_sfx("res://assets/audio/sfx/ui_click.wav", 0.05, -5.0)
		left_pressed.emit()
	)
	add_child(left_btn)

	gems_btn = Button.new()
	gems_btn.flat = true
	for st: String in ["normal", "hover", "pressed", "focus"]:
		gems_btn.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	gems_btn.pressed.connect(func() -> void:
		if AudioBus != null:
			AudioBus.play_sfx("res://assets/audio/sfx/ui_click.wav", 0.05, -5.0)
		gems_pressed.emit()
	)
	add_child(gems_btn)

	gold_btn = Button.new()
	gold_btn.flat = true
	for st: String in ["normal", "hover", "pressed", "focus"]:
		gold_btn.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	gold_btn.pressed.connect(func() -> void:
		if AudioBus != null:
			AudioBus.play_sfx("res://assets/audio/sfx/ui_click.wav", 0.05, -5.0)
		gold_pressed.emit()
	)
	add_child(gold_btn)
	if Session != null and not Session.stats_changed.is_connected(_on_session_stats_changed):
		Session.stats_changed.connect(_on_session_stats_changed)
	if GameData != null and GameData.has_signal("content_reloaded") and not GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.connect(_on_content_reloaded)
	_layout_buttons()


func _exit_tree() -> void:
	if Session != null and Session.stats_changed.is_connected(_on_session_stats_changed):
		Session.stats_changed.disconnect(_on_session_stats_changed)
	if GameData != null and GameData.has_signal("content_reloaded") and GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.disconnect(_on_content_reloaded)
	var vp: Viewport = get_viewport()
	if vp != null and vp.size_changed.is_connected(_layout_buttons):
		vp.size_changed.disconnect(_layout_buttons)


func _on_content_reloaded(_rev: int = -1) -> void:
	_layout_buttons()
	refresh_from_session(center_title if is_subscreen else "")


func _on_session_stats_changed() -> void:
	refresh_from_session(center_title if is_subscreen else "")


func refresh_from_session(override_title: String = "") -> void:
	if Session != null:
		var d: Dictionary = Session.save_data
		if override_title == "":
			center_title = str(d.get("playerName", "Chiến Tướng"))
		var sp: Dictionary = Session.get_starter_profile()
		var mr: Dictionary = Session.get_match_rewards_config()
		var win_rp: int = int((mr["win"] as Dictionary).get("rankPoints", 28))
		var loss_rp: int = int((mr["loss"] as Dictionary).get("rankPoints", 16))
		var wins: int = int(d.get("wins", 0))
		var losses: int = int(d.get("losses", 0))
		var base_rp: int = int(sp.get("rankPoints", 1212))
		trophy_count = maxi(0, int(d.get("rankPoints", base_rp + wins * win_rp - losses * loss_rp)))
		var total_xp: int = int(d.get("xp", int(sp.get("xp", 2040))))
		var cl_cfg: Dictionary = Session.get_castle_level_config()
		var xp_per_lv: int = maxi(1, int(cl_cfg.get("xpPerLevel", 3000)))
		castle_level = Session.get_castle_level(total_xp)
		var cur_xp: int = total_xp % xp_per_lv
		xp_text = "%d/%d" % [cur_xp, xp_per_lv]
		xp_ratio = float(cur_xp) / float(xp_per_lv)
		gems_count = int(d.get("gems", int(sp.get("gems", 455))))
		gold_count = int(d.get("gold", int(sp.get("gold", 7320))))
	if override_title != "":
		center_title = override_title
	if is_inside_tree():
		_layout_buttons()
		queue_redraw()


func gold_target_pos() -> Vector2:
	return global_position + (gold_btn.position + gold_btn.size * 0.35 if gold_btn != null else Vector2(_effective_w() - 140.0, 28.0))


func gems_target_pos() -> Vector2:
	return global_position + (gems_btn.position + gems_btn.size * 0.35 if gems_btn != null else Vector2(_effective_w() - 295.0, 28.0))


func xp_target_pos() -> Vector2:
	return global_position + Vector2(_pad_left() + 107.0, 28.0)


func pulse_well(kind: String) -> void:
	_pulse_kind = kind
	_pulse_alpha = 1.0
	refresh_from_session(center_title if is_subscreen else "")
	if _pulse_tw != null and _pulse_tw.is_valid():
		_pulse_tw.kill()
	_pulse_tw = create_tween()
	_pulse_tw.tween_method(func(v: float) -> void:
		_pulse_alpha = v
		queue_redraw()
	, 1.0, 0.0, 0.28)


func _effective_w() -> float:
	return size.x if size.x > 200.0 else (get_viewport_rect().size.x if is_inside_tree() else 1280.0)


func _mobile_touch_scale() -> float:
	if GameData != null and GameData.has_method("combat_ui"):
		var cui: Dictionary = GameData.combat_ui()
		return clampf(float(cui.get("mobileTouchScale", 1.0)), 0.85, 1.35)
	return 1.0


func _safe_area_inset_x() -> Vector2:
	if not OS.has_feature("mobile"):
		return Vector2.ZERO
	var safe_r: Rect2 = Rect2(DisplayServer.get_display_safe_area())
	var win_sz: Vector2i = DisplayServer.window_get_size()
	if win_sz.x <= 1 or win_sz.y <= 1 or safe_r.size.x <= 1.0:
		return Vector2.ZERO
	var win_r: Rect2 = Rect2(Vector2(DisplayServer.window_get_position()), Vector2(win_sz))
	var inner: Rect2 = safe_r.intersection(win_r)
	if inner.size.x <= 1.0:
		return Vector2.ZERO
	var sx: float = _effective_w() / float(win_sz.x)
	var left_in: float = clampf((inner.position.x - win_r.position.x) * sx, 0.0, 96.0)
	var right_in: float = clampf((win_r.end.x - inner.end.x) * sx, 0.0, 96.0)
	return Vector2(left_in, right_in)


func _pad_left() -> float:
	return maxf(58.0, _safe_area_inset_x().x + 16.0)


func _pad_right() -> float:
	return maxf(58.0, _safe_area_inset_x().y + 16.0)


func _layout_buttons() -> void:
	var w: float = _effective_w()
	var pad_l: float = _pad_left()
	var pad_r: float = _pad_right()
	var touch_scale: float = _mobile_touch_scale()
	var slot_w: float = clampf(w * 0.115, 122.0, 146.0)
	var pill_h: float = maxf(44.0, roundf(44.0 * touch_scale))
	var pill_y: float = 8.0 if pill_h <= 50.0 else clampf(roundf(30.5 - pill_h * 0.5), 2.0, 8.0)
	var left_w: float = maxf(56.0, roundf(56.0 * touch_scale))
	var left_h: float = maxf(52.0, roundf(52.0 * touch_scale))
	var left_y: float = 4.0 if left_h <= 56.0 else clampf(roundf(30.0 - left_h * 0.5), 1.0, 4.0)
	if left_btn != null:
		left_btn.position = Vector2(roundf(pad_l + 38.0 - left_w * 0.5), left_y)
		left_btn.custom_minimum_size = Vector2(left_w, left_h)
		left_btn.size = Vector2(left_w, left_h)
	var gold_x: float = w - pad_r - slot_w - 20.0
	var gems_x: float = gold_x - slot_w - 28.0
	if gold_btn != null:
		gold_btn.position = Vector2(gold_x - 6.0, pill_y)
		gold_btn.custom_minimum_size = Vector2(slot_w + 18.0, pill_h)
		gold_btn.size = Vector2(slot_w + 18.0, pill_h)
	if gems_btn != null:
		gems_btn.position = Vector2(gems_x - 6.0, pill_y)
		gems_btn.custom_minimum_size = Vector2(slot_w + 14.0, pill_h)
		gems_btn.size = Vector2(slot_w + 14.0, pill_h)
	queue_redraw()


func _draw() -> void:
	var w: float = _effective_w()
	var pad_l: float = _pad_left()
	var pad_r: float = _pad_right()
	var wing_h: float = 62.0
	var arch_h: float = 44.0
	var plaque_w: float = clampf(w * 0.27, 256.0, 356.0)
	var arch_l: float = (w - plaque_w) * 0.5 - 10.0
	var arch_r: float = (w + plaque_w) * 0.5 + 10.0

	# 1. Stepped 45-degree Gothic Bronze-and-Gold Beam (exact UI-baseline architecture!)
	var beam_pts: PackedVector2Array = PackedVector2Array([
		Vector2(pad_l, 0.0),
		Vector2(w - pad_r, 0.0),
		Vector2(w - pad_r, wing_h),
		Vector2(arch_r + 18.0, wing_h),
		Vector2(arch_r, arch_h),
		Vector2(arch_l, arch_h),
		Vector2(arch_l - 18.0, wing_h),
		Vector2(pad_l, wing_h),
	])
	draw_colored_polygon(CcDraw.shift_poly(beam_pts, Vector2(0.0, 5.0)), Color(0.01, 0.01, 0.04, 0.62))
	CcDraw.draw_grad_poly(self, beam_pts, Color("#6E5239"), Color("#2E1F14"))
	# Top bevel metallic sheen
	draw_rect(Rect2(pad_l, 0.0, maxf(10.0, w - pad_l - pad_r), 5.0), Color("#9C7650"))
	draw_line(Vector2(pad_l, 1.5), Vector2(w - pad_r, 1.5), Color("#FDE68A"), 1.5)

	# Stepped metallic gold bottom rim polyline
	var bottom_rim: PackedVector2Array = PackedVector2Array([
		Vector2(pad_l, wing_h),
		Vector2(arch_l - 18.0, wing_h),
		Vector2(arch_l, arch_h),
		Vector2(arch_r, arch_h),
		Vector2(arch_r + 18.0, wing_h),
		Vector2(w - pad_r, wing_h),
	])
	draw_polyline(bottom_rim, Color("#09070F"), 5.5, true)
	draw_polyline(bottom_rim, Color("#FDE047"), 2.8, true)
	CcDraw.draw_rivet(self, Vector2(arch_l - 22.0, wing_h - 8.0), 3.4, true)
	CcDraw.draw_rivet(self, Vector2(arch_r + 22.0, wing_h - 8.0), 3.4, true)

	var f_bold: Font = ThemeFactory.font_bold()

	# 2. Left 3D Sculpted Golden Gear or Back Arrow at (96, 30)
	var lc: Vector2 = Vector2(pad_l + 38.0, 30.0)
	if is_subscreen:
		var arr: PackedVector2Array = PackedVector2Array([
			lc + Vector2(-19.0, 0.0),
			lc + Vector2(-2.0, -17.0),
			lc + Vector2(-2.0, -7.5),
			lc + Vector2(18.0, -7.5),
			lc + Vector2(18.0, 7.5),
			lc + Vector2(-2.0, 7.5),
			lc + Vector2(-2.0, 17.0),
		])
		draw_colored_polygon(CcDraw.shift_poly(arr, Vector2(0, 3)), Color(0, 0, 0, 0.58))
		CcDraw.draw_grad_poly(self, arr, Color("#FEF08A"), Color("#B45309"))
		draw_polyline(CcDraw.close_polyline(arr), Color("#271505"), 2.0, true)
	else:
		draw_circle(lc + Vector2(0, 3.5), 19.5, Color(0, 0, 0, 0.58))
		for i: int in range(8):
			var a: float = float(i) * TAU / 8.0
			var tp: Vector2 = lc + Vector2(cos(a), sin(a)) * 16.5
			draw_circle(tp, 4.8, Color("#B45309"))
			draw_circle(tp + Vector2(0, -1.0), 3.8, Color("#F59E0B"))
		var g_disc: PackedVector2Array = PackedVector2Array()
		for j: int in range(16):
			var aj: float = float(j) * TAU / 16.0
			g_disc.append(lc + Vector2(cos(aj), sin(aj)) * 14.5)
		CcDraw.draw_grad_poly(self, g_disc, Color("#FEF08A"), Color("#B45309"))
		draw_arc(lc, 14.5, 0, TAU, 20, Color("#271505"), 1.8)
		draw_circle(lc, 6.8, Color("#1E1510"))
		draw_arc(lc, 6.8, 0, TAU, 14, Color("#FDE047"), 1.4)

	# 3. Castle Crown Shield + Recessed XP Progress Well
	var xp_w: float = clampf(w * 0.15, 148.0, 202.0)
	var xp_rect: Rect2 = Rect2(pad_l + 98.0, 16.0, xp_w, 28.0)
	var xp_poly: PackedVector2Array = CcDraw.chamfer_poly(xp_rect, 9.0)
	draw_colored_polygon(CcDraw.shift_poly(xp_poly, Vector2(0, 2)), Color(0, 0, 0, 0.55))
	CcDraw.draw_grad_poly(self, xp_poly, Color("#07060D"), Color("#181429"))

	var fill_w: float = maxf(14.0, (xp_rect.size.x - 8.0) * clampf(xp_ratio, 0.06, 1.0))
	var fill_r: Rect2 = Rect2(xp_rect.position.x + 4.0, xp_rect.position.y + 4.0, fill_w, xp_rect.size.y - 8.0)
	CcDraw.draw_grad_poly(self, CcDraw.chamfer_poly(fill_r, 5.0), Color("#6366F1"), Color("#312E81"))
	draw_rect(Rect2(fill_r.position.x + 2.0, fill_r.position.y + 1.0, maxf(4.0, fill_w - 4.0), 4.0), Color(1, 1, 1, 0.28))
	draw_polyline(CcDraw.close_polyline(xp_poly), Color("#C89B3C"), 2.0, true)

	if f_bold != null:
		draw_string_outline(f_bold, Vector2(xp_rect.position.x + 14.0, xp_rect.position.y + 20.0), xp_text, HORIZONTAL_ALIGNMENT_CENTER, xp_rect.size.x - 16.0, 14, 4, Color("#09070F"))
		draw_string(f_bold, Vector2(xp_rect.position.x + 14.0, xp_rect.position.y + 20.0), xp_text, HORIZONTAL_ALIGNMENT_CENTER, xp_rect.size.x - 16.0, 14, Color("#FFFFFF"))

	var shield_c: Vector2 = Vector2(xp_rect.position.x - 2.0, 30.0)
	CcDraw.draw_crown_shield(self, shield_c, 22.0, Color("#7C3AED"), Color("#DDD6FE"))
	if f_bold != null:
		draw_string_outline(f_bold, Vector2(shield_c.x - 20.0, shield_c.y + 7.0), str(castle_level), HORIZONTAL_ALIGNMENT_CENTER, 40.0, 17, 5, Color("#09070F"))
		draw_string(f_bold, Vector2(shield_c.x - 20.0, shield_c.y + 7.0), str(castle_level), HORIZONTAL_ALIGNMENT_CENTER, 40.0, 17, Color("#FFFFFF"))

	# 4. Center Chamfered Stone-Slate Nameplate + Hanging Trophy Trapezoid
	var plaque_r: Rect2 = Rect2((w - plaque_w) * 0.5, 3.0, plaque_w, 46.0)
	var p_outer: PackedVector2Array = CcDraw.chamfer_poly(plaque_r, 18.0)
	draw_colored_polygon(CcDraw.shift_poly(p_outer, Vector2(0, 3)), Color(0, 0, 0, 0.58))
	CcDraw.draw_grad_poly(self, p_outer, Color("#FDE68A"), Color("#855E21"))
	var p_inner: PackedVector2Array = CcDraw.chamfer_poly(plaque_r.grow(-3.0), 15.0)
	CcDraw.draw_grad_poly(self, p_inner, Color("#4D4359"), Color("#231D2B"))
	draw_polyline(CcDraw.close_polyline(p_outer), Color("#09070F"), 1.6, true)

	if f_bold != null:
		var t_fs: int = 21 if center_title.length() <= 16 else 18
		draw_string(f_bold, Vector2(plaque_r.position.x, plaque_r.position.y + 33.5), center_title, HORIZONTAL_ALIGNMENT_CENTER, plaque_r.size.x, t_fs, Color(0, 0, 0, 0.65))
		draw_string_outline(f_bold, Vector2(plaque_r.position.x, plaque_r.position.y + 31.0), center_title, HORIZONTAL_ALIGNMENT_CENTER, plaque_r.size.x, t_fs, 6, Color("#09070F"))
		draw_string(f_bold, Vector2(plaque_r.position.x, plaque_r.position.y + 31.0), center_title, HORIZONTAL_ALIGNMENT_CENTER, plaque_r.size.x, t_fs, Color("#FFFFFF"))

	if show_trophy and not is_subscreen:
		var tr_w: float = 144.0
		var tr_r: Rect2 = Rect2((w - tr_w) * 0.5, 47.0, tr_w, 29.0)
		var tr_pts: PackedVector2Array = PackedVector2Array([
			Vector2(tr_r.position.x - 6.0, tr_r.position.y),
			Vector2(tr_r.end.x + 6.0, tr_r.position.y),
			Vector2(tr_r.end.x - 9.0, tr_r.end.y),
			Vector2(tr_r.position.x + 9.0, tr_r.end.y),
		])
		draw_colored_polygon(CcDraw.shift_poly(tr_pts, Vector2(0, 3.0)), Color(0, 0, 0, 0.62))
		CcDraw.draw_grad_poly(self, tr_pts, Color("#241D34"), Color("#0B0812"))
		draw_polyline(CcDraw.close_polyline(tr_pts), Color("#94A3B8"), 1.8, true)
		CcDraw.draw_trophy_3d(self, Vector2(tr_r.position.x + 22.0, tr_r.position.y + 14.5), 11.5)
		if f_bold != null:
			draw_string_outline(f_bold, Vector2(tr_r.position.x + 34.0, tr_r.position.y + 20.5), str(trophy_count), HORIZONTAL_ALIGNMENT_CENTER, tr_r.size.x - 38.0, 17, 5, Color("#09070F"))
			draw_string(f_bold, Vector2(tr_r.position.x + 34.0, tr_r.position.y + 20.5), str(trophy_count), HORIZONTAL_ALIGNMENT_CENTER, tr_r.size.x - 38.0, 17, Color("#FEF9C3"))

	# 5. Right Currency Wells: Faceted 8-Cut Emerald & 3D Crown-Stamped Gold Coin + Diamond Plus
	var slot_w: float = clampf(w * 0.115, 122.0, 146.0)
	var gold_r: Rect2 = Rect2(w - pad_r - slot_w - 20.0, 14.0, slot_w, 33.0)
	var gems_r: Rect2 = Rect2(gold_r.position.x - slot_w - 28.0, 14.0, slot_w - 4.0, 33.0)
	_draw_currency_slot(gems_r, str(gems_count), true, f_bold)
	_draw_currency_slot(gold_r, _format_num(gold_count), false, f_bold)

	if _pulse_alpha > 0.02:
		var p_rect: Rect2 = gold_r if _pulse_kind == "gold" else (gems_r if _pulse_kind == "gem" else Rect2(pad_l + 76.0, 14.0, 166.0, 32.0))
		var p_col: Color = Color("#FDE047") if _pulse_kind == "gold" else (Color("#4ADE80") if _pulse_kind == "gem" else Color("#C084FC"))
		p_col.a = _pulse_alpha * 0.85
		draw_rect(p_rect.grow(4.0 * (1.2 - _pulse_alpha * 0.5)), p_col, false, 3.2)


func _draw_currency_slot(r: Rect2, txt: String, is_gem: bool, f_bold: Font) -> void:
	var cpoly: PackedVector2Array = CcDraw.chamfer_poly(r, 9.0)
	draw_colored_polygon(CcDraw.shift_poly(cpoly, Vector2(0, 2.5)), Color(0, 0, 0, 0.58))
	CcDraw.draw_grad_poly(self, cpoly, Color("#06050B"), Color("#1E182B"))
	draw_line(Vector2(r.position.x + 10.0, r.position.y + 2.0), Vector2(r.end.x - 10.0, r.position.y + 2.0), Color(0, 0, 0, 0.65), 2.2)
	draw_polyline(CcDraw.close_polyline(cpoly), Color("#A47D4B"), 2.0, true)

	var ic: Vector2 = Vector2(r.position.x + 5.0, r.get_center().y)
	if is_gem:
		CcDraw.draw_gem_3d(self, ic, 16.0, Color("#22C55E"))
	else:
		CcDraw.draw_coin_3d(self, ic, 15.8)

	if f_bold != null:
		draw_string_outline(f_bold, Vector2(r.position.x + 22.0, r.position.y + 23.0), txt, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 38.0, 17, 5, Color("#09070F"))
		draw_string(f_bold, Vector2(r.position.x + 22.0, r.position.y + 23.0), txt, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 38.0, 17, Color("#FFFFFF"))

	CcDraw.draw_diamond_plus(self, Vector2(r.end.x, r.get_center().y), 15.8)


static func _format_num(v: int) -> String:
	if v < 1000:
		return str(v)
	return "%d %03d" % [v / 1000, v % 1000]
