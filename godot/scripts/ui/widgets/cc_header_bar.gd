class_name CcHeaderBar
extends Control
## Castle Crush bronze-and-gold top header beam with Gear/Back, Crown XP bar, Nameplate/Title, Gems & Gold.

signal left_pressed
signal gems_pressed
signal gold_pressed

const ICON_SETTINGS := "res://assets/ui/icons/settings.svg"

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


func _init(p_subscreen: bool = false, p_title: String = "Chiến Tướng") -> void:
	is_subscreen = p_subscreen
	center_title = p_title
	custom_minimum_size = Vector2(0.0, 68.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_bottom = 68.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_layout_buttons)
	var vp: Viewport = get_viewport()
	if vp != null and not vp.size_changed.is_connected(_layout_buttons):
		vp.size_changed.connect(_layout_buttons)

	left_btn = Button.new()
	left_btn.flat = true
	left_btn.custom_minimum_size = Vector2(54.0, 52.0)
	left_btn.pressed.connect(func() -> void:
		if AudioBus != null:
			AudioBus.play_sfx("res://assets/audio/sfx/ui_click.wav", 0.05, -5.0)
		left_pressed.emit()
	)
	add_child(left_btn)
	_layout_buttons()


func refresh_from_session(override_title: String = "") -> void:
	if override_title != "":
		center_title = override_title
	elif Session != null:
		var d: Dictionary = Session.save_data
		center_title = str(d.get("playerName", "Chiến Tướng"))
		var wins: int = int(d.get("wins", 0))
		var losses: int = int(d.get("losses", 0))
		trophy_count = maxi(0, 1200 + wins * 28 - losses * 16)
		castle_level = clampi(1 + int(d.get("highestStar", 1)) * 2 + wins / 3, 1, 12)
		var cur_xp: int = 1800 + (wins * 240) % 1200
		xp_text = "%d/3000" % cur_xp
		xp_ratio = float(cur_xp) / 3000.0
		gems_count = 440 + wins * 15
		gold_count = 7200 + wins * 120
	queue_redraw()


func _layout_buttons() -> void:
	if left_btn != null:
		left_btn.position = Vector2(72.0, 6.0)
		left_btn.size = Vector2(54.0, 52.0)
	queue_redraw()


func _draw() -> void:
	var w: float = size.x if size.x > 200.0 else get_viewport_rect().size.x
	var h: float = 58.0
	var pad_x: float = 62.0

	# Bronze-and-Gold top beam
	draw_rect(Rect2(pad_x, 0.0, w - pad_x * 2.0, h), Color("#4A3828"))
	draw_rect(Rect2(pad_x, 0.0, w - pad_x * 2.0, 5.0), Color("#785A3C"))
	draw_line(Vector2(pad_x, h), Vector2(w - pad_x, h), Color("#C89B3C"), 3.0)
	draw_line(Vector2(pad_x, h + 2.0), Vector2(w - pad_x, h + 2.0), Color(0, 0, 0, 0.55), 3.0)

	var f_bold: Font = ThemeFactory.font_bold()

	# 1. Left Gear or Back Arrow icon at (99, 30)
	var lc: Vector2 = Vector2(99.0, 30.0)
	if is_subscreen:
		# Chunky Golden Left Arrow matching Store screenshot
		var arr: PackedVector2Array = PackedVector2Array([
			lc + Vector2(-18.0, 0.0),
			lc + Vector2(-2.0, -16.0),
			lc + Vector2(-2.0, -7.0),
			lc + Vector2(18.0, -7.0),
			lc + Vector2(18.0, 7.0),
			lc + Vector2(-2.0, 7.0),
			lc + Vector2(-2.0, 16.0),
		])
		var sh_a: PackedVector2Array = PackedVector2Array()
		for p: Vector2 in arr:
			sh_a.append(p + Vector2(0, 3))
		draw_colored_polygon(sh_a, Color(0, 0, 0, 0.5))
		draw_colored_polygon(arr, Color("#F59E0B"))
		draw_polyline(CcDraw.close_polyline(arr), Color("#FEF08A"), 2.0, true)
	else:
		# 3D Golden Gear wheel
		draw_circle(lc + Vector2(0, 3), 18.0, Color(0, 0, 0, 0.5))
		for i: int in range(8):
			var a: float = float(i) * TAU / 8.0
			var tp: Vector2 = lc + Vector2(cos(a), sin(a)) * 16.0
			draw_circle(tp, 4.5, Color("#D97706"))
		draw_circle(lc, 14.5, Color("#F59E0B"))
		draw_arc(lc, 13.5, PI, TAU, 16, Color("#FEF08A"), 2.2)
		draw_circle(lc, 6.5, Color("#3B2B1E"))

	# 2. Castle Crown Shield + XP Bar (142..365)
	var xp_rect: Rect2 = Rect2(162.0, 16.0, 184.0, 26.0)
	draw_colored_polygon(CcDraw.chamfer_poly(xp_rect, 8.0), Color("#12101B"))
	var fill_w: float = maxf(12.0, (xp_rect.size.x - 6.0) * clampf(xp_ratio, 0.05, 1.0))
	draw_rect(Rect2(xp_rect.position.x + 3.0, xp_rect.position.y + 3.0, fill_w, xp_rect.size.y - 6.0), Color("#4338CA"))
	draw_rect(Rect2(xp_rect.position.x + 3.0, xp_rect.position.y + 3.0, fill_w, 6.0), Color("#6366F1"))
	draw_polyline(CcDraw.close_polyline(CcDraw.chamfer_poly(xp_rect, 8.0)), Color("#C89B3C"), 2.0, true)

	if f_bold != null:
		draw_string_outline(f_bold, Vector2(xp_rect.position.x + 12.0, xp_rect.position.y + 19.0), xp_text, HORIZONTAL_ALIGNMENT_CENTER, xp_rect.size.x - 14.0, 14, 4, Color("#09070F"))
		draw_string(f_bold, Vector2(xp_rect.position.x + 12.0, xp_rect.position.y + 19.0), xp_text, HORIZONTAL_ALIGNMENT_CENTER, xp_rect.size.x - 14.0, 14, Color("#FFFFFF"))

	var shield_c: Vector2 = Vector2(158.0, 30.0)
	CcDraw.draw_crown_shield(self, shield_c, 21.0, Color("#7C3AED"), Color("#DDD6FE"))
	if f_bold != null:
		draw_string_outline(f_bold, Vector2(shield_c.x - 20.0, shield_c.y + 7.0), str(castle_level), HORIZONTAL_ALIGNMENT_CENTER, 40.0, 17, 5, Color("#09070F"))
		draw_string(f_bold, Vector2(shield_c.x - 20.0, shield_c.y + 7.0), str(castle_level), HORIZONTAL_ALIGNMENT_CENTER, 40.0, 17, Color("#FFFFFF"))

	# 3. Center Chamfered Nameplate Plaque + Optional Trophy Drop Badge
	var plaque_w: float = clampf(w * 0.27, 260.0, 360.0)
	var plaque_r: Rect2 = Rect2((w - plaque_w) * 0.5, 4.0, plaque_w, 46.0)
	draw_colored_polygon(CcDraw.chamfer_poly(plaque_r, 16.0), Color("#2A222E"))
	draw_colored_polygon(CcDraw.chamfer_poly(plaque_r.grow(-3.0), 14.0), Color("#383040"))
	draw_polyline(CcDraw.close_polyline(CcDraw.chamfer_poly(plaque_r, 16.0)), Color("#D4AF37"), 2.5, true)
	if f_bold != null:
		draw_string_outline(f_bold, Vector2(plaque_r.position.x, plaque_r.position.y + 32.0), center_title, HORIZONTAL_ALIGNMENT_CENTER, plaque_r.size.x, 22, 6, Color("#09070F"))
		draw_string(f_bold, Vector2(plaque_r.position.x, plaque_r.position.y + 32.0), center_title, HORIZONTAL_ALIGNMENT_CENTER, plaque_r.size.x, 22, Color("#FFFFFF"))

	if show_trophy and not is_subscreen:
		var tr_w: float = 128.0
		var tr_r: Rect2 = Rect2((w - tr_w) * 0.5, 48.0, tr_w, 28.0)
		draw_colored_polygon(CcDraw.chamfer_poly(tr_r, 8.0), Color("#171321"))
		draw_polyline(CcDraw.close_polyline(CcDraw.chamfer_poly(tr_r, 8.0)), Color("#64748B"), 1.8, true)
		# Mini gold trophy cup
		var tc: Vector2 = Vector2(tr_r.position.x + 22.0, tr_r.position.y + 14.0)
		draw_colored_polygon(PackedVector2Array([
			tc + Vector2(-8, -8), tc + Vector2(8, -8), tc + Vector2(5, 2), tc + Vector2(-5, 2)
		]), Color("#FACC15"))
		draw_rect(Rect2(tc.x - 2.0, tc.y + 2.0, 4.0, 5.0), Color("#D97706"))
		draw_rect(Rect2(tc.x - 6.0, tc.y + 6.0, 12.0, 3.0), Color("#FACC15"))
		if f_bold != null:
			draw_string_outline(f_bold, Vector2(tr_r.position.x + 32.0, tr_r.position.y + 20.0), str(trophy_count), HORIZONTAL_ALIGNMENT_CENTER, tr_r.size.x - 36.0, 16, 4, Color("#09070F"))
			draw_string(f_bold, Vector2(tr_r.position.x + 32.0, tr_r.position.y + 20.0), str(trophy_count), HORIZONTAL_ALIGNMENT_CENTER, tr_r.size.x - 36.0, 16, Color("#FFFFFF"))

	# 4. Right Currency Slots: Gems & Gold
	var gold_r: Rect2 = Rect2(w - pad_x - 156.0, 13.0, 134.0, 32.0)
	var gems_r: Rect2 = Rect2(gold_r.position.x - 158.0, 13.0, 130.0, 32.0)
	_draw_currency_slot(gems_r, str(gems_count), true, f_bold)
	_draw_currency_slot(gold_r, _format_num(gold_count), false, f_bold)


func _draw_currency_slot(r: Rect2, txt: String, is_gem: bool, f_bold: Font) -> void:
	draw_colored_polygon(CcDraw.chamfer_poly(r, 9.0), Color("#110E18"))
	draw_polyline(CcDraw.close_polyline(CcDraw.chamfer_poly(r, 9.0)), Color("#785A3C"), 1.8, true)

	var ic: Vector2 = Vector2(r.position.x + 8.0, r.get_center().y)
	if is_gem:
		var gem_pts: PackedVector2Array = PackedVector2Array([
			ic + Vector2(0.0, -14.0),
			ic + Vector2(11.0, -5.0),
			ic + Vector2(11.0, 5.0),
			ic + Vector2(0.0, 14.0),
			ic + Vector2(-11.0, 5.0),
			ic + Vector2(-11.0, -5.0),
		])
		draw_colored_polygon(gem_pts, Color("#15803D"))
		var g_in: PackedVector2Array = PackedVector2Array()
		for p: Vector2 in gem_pts:
			g_in.append(ic + (p - ic) * 0.76)
		draw_colored_polygon(g_in, Color("#22C55E"))
		draw_colored_polygon(PackedVector2Array([ic, g_in[5], g_in[0], g_in[1]]), Color("#86EFAC"))
	else:
		draw_circle(ic + Vector2(0, 2), 13.0, Color(0, 0, 0, 0.45))
		draw_circle(ic, 13.0, Color("#D97706"))
		draw_circle(ic, 10.0, Color("#FACC15"))
		draw_arc(ic, 9.5, PI * 0.8, TAU * 0.9, 12, Color("#FEF9C3"), 2.0)

	if f_bold != null:
		draw_string_outline(f_bold, Vector2(r.position.x + 22.0, r.position.y + 22.0), txt, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 42.0, 16, 4, Color("#09070F"))
		draw_string(f_bold, Vector2(r.position.x + 22.0, r.position.y + 22.0), txt, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 42.0, 16, Color("#FFFFFF"))

	CcDraw.draw_diamond_plus(self, Vector2(r.end.x - 2.0, r.get_center().y), 14.0)


static func _format_num(v: int) -> String:
	if v < 1000:
		return str(v)
	return "%d %03d" % [v / 1000, v % 1000]
