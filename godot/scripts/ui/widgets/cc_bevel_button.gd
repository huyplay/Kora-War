class_name CcBevelButton
extends Button
## Chamfered 8-sided octagonal / plaque button modeled 100% on Castle Crush UI-baseline.

const SFX_CLICK := "res://assets/audio/sfx/ui_click.wav"

var preset: String = "purple"
var chamfer: float = 16.0
var rim_width: float = 3.2
var badge_text: String = ""
var badge_color: Color = Color("#DC2626")
var subtitle: String = ""
var draw_chest_tier: String = ""
var draw_emblem_kind: String = ""
var emblem_align: String = "left" # "left", "right", "top", "center"
var sparkle: bool = false
var sheen: bool = false
var _sparkle_t: float = 0.48
var _press_tw: Tween = null


func _init(p_text: String = "", p_preset: String = "purple", p_chamfer: float = 16.0) -> void:
	text = p_text
	preset = p_preset
	chamfer = p_chamfer
	flat = true
	focus_mode = Control.FOCUS_ALL


func _ready() -> void:
	_apply_font_theme()
	set_process(sparkle or sheen)
	resized.connect(func() -> void:
		pivot_offset = size * 0.5
		queue_redraw()
	)
	pivot_offset = custom_minimum_size * 0.5
	button_down.connect(func() -> void:
		queue_redraw()
		if not disabled:
			if _press_tw != null and _press_tw.is_valid():
				_press_tw.kill()
			_press_tw = create_tween()
			_press_tw.tween_property(self, "scale", Vector2(0.93, 0.93), 0.06)
	)
	button_up.connect(func() -> void:
		queue_redraw()
		if _press_tw != null and _press_tw.is_valid():
			_press_tw.kill()
		_press_tw = create_tween()
		_press_tw.tween_property(self, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	pressed.connect(func() -> void:
		if AudioBus != null:
			AudioBus.play_sfx(SFX_CLICK, 0.05, -5.0)
	)


func configure(p_preset: String, p_chamfer: float = -1.0, p_font_size: int = -1) -> CcBevelButton:
	preset = p_preset
	if p_chamfer >= 0.0:
		chamfer = p_chamfer
	if p_font_size > 0:
		add_theme_font_size_override("font_size", p_font_size)
	_apply_font_theme()
	queue_redraw()
	return self


func set_badge(txt: String, col: Color = Color("#DC2626")) -> CcBevelButton:
	badge_text = txt
	badge_color = col
	queue_redraw()
	return self


func set_sparkle(on: bool = true) -> CcBevelButton:
	sparkle = on
	set_process(sparkle or sheen)
	queue_redraw()
	return self


func set_sheen(on: bool = true) -> CcBevelButton:
	sheen = on
	set_process(sparkle or sheen)
	queue_redraw()
	return self


func _process(delta: float) -> void:
	if (not sparkle and not sheen) or disabled or not is_visible_in_tree():
		return
	_sparkle_t += delta
	queue_redraw()


func _apply_font_theme() -> void:
	var empty_sb: StyleBoxEmpty = StyleBoxEmpty.new()
	empty_sb.content_margin_left = 16.0
	empty_sb.content_margin_right = 16.0
	empty_sb.content_margin_top = 8.0
	empty_sb.content_margin_bottom = 12.0
	for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(st, empty_sb)
	if ThemeFactory.font_bold() != null:
		add_theme_font_override("font", ThemeFactory.font_bold())
	# Suppress native Button behind-canvas label so _draw() paints crisp outlined text ON TOP of the octagon
	for col_key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color", "font_outline_color", "font_shadow_color"]:
		add_theme_color_override(col_key, Color(0.0, 0.0, 0.0, 0.0))
	add_theme_constant_override("outline_size", 0)


func _palette() -> Dictionary:
	if disabled:
		return {
			"face": Color("#475569"),
			"hi": Color("#94A3B8"),
			"lip": Color("#1E293B"),
			"rim": Color("#64748B"),
		}
	var hov: bool = is_hovered()
	match preset:
		"green":
			return {
				"face": Color("#22C55E").lightened(0.08 if hov else 0.0),
				"hi": Color("#86EFAC"),
				"lip": Color("#15803D"),
				"rim": Color("#BBF7D0"),
			}
		"blue":
			return {
				"face": Color("#0EA5E9").lightened(0.08 if hov else 0.0),
				"hi": Color("#7DD3FC"),
				"lip": Color("#0369A1"),
				"rim": Color("#F59E0B"),
			}
		"amber", "gold":
			return {
				"face": Color("#F59E0B").lightened(0.08 if hov else 0.0),
				"hi": Color("#FEF08A"),
				"lip": Color("#B45309"),
				"rim": Color("#FDE047"),
			}
		"magenta":
			return {
				"face": Color("#9333EA").lightened(0.08 if hov else 0.0),
				"hi": Color("#E879F9"),
				"lip": Color("#581C87"),
				"rim": Color("#3B0764"),
			}
		"crimson":
			return {
				"face": Color("#DC2626").lightened(0.08 if hov else 0.0),
				"hi": Color("#FCA5A5"),
				"lip": Color("#7F1D1D"),
				"rim": Color("#F59E0B"),
			}
		"stone":
			return {
				"face": Color("#524C5E").lightened(0.08 if hov else 0.0),
				"hi": Color("#94A3B8"),
				"lip": Color("#2A2633"),
				"rim": Color("#231F2B"),
			}
		"silver":
			return {
				"face": Color("#94A3B8").lightened(0.08 if hov else 0.0),
				"hi": Color("#F1F5F9"),
				"lip": Color("#475569"),
				"rim": Color("#1E293B"),
			}
		"ivory":
			return {
				"face": Color("#EDEAF4").lightened(0.06 if hov else 0.0),
				"hi": Color("#FFFFFF"),
				"lip": Color("#94A3B8"),
				"rim": Color("#F59E0B"),
			}
		_: # "purple" Royal Battle CTA
			return {
				"face": Color("#6D28D9").lightened(0.08 if hov else 0.0),
				"hi": Color("#A78BFA"),
				"lip": Color("#3B0764"),
				"rim": Color("#F59E0B"),
			}


func _draw() -> void:
	var pal: Dictionary = _palette()
	var r: Rect2 = Rect2(Vector2(2.0, 2.0), Vector2(maxf(12.0, size.x - 4.0), maxf(12.0, size.y - 4.0)))
	CcDraw.draw_beveled_octagon(
		self,
		r,
		chamfer,
		pal["face"] as Color,
		pal["hi"] as Color,
		pal["lip"] as Color,
		pal["rim"] as Color,
		rim_width,
		button_pressed,
	)

	if draw_chest_tier != "":
		var ch_sz: float = minf(size.y * 0.64, 54.0)
		var ch_x: float = (size.x - ch_sz * 1.10 - 14.0) if emblem_align == "right" else 14.0
		var ch_rect: Rect2 = Rect2(Vector2(ch_x, (size.y - ch_sz) * 0.5 - 1.0), Vector2(ch_sz * 1.10, ch_sz))
		CcDraw.draw_chest(self, ch_rect, draw_chest_tier)

	if draw_emblem_kind != "":
		if emblem_align == "center":
			var pad_c: float = 7.0
			var emb_h: float = (size.y - pad_c * 2.0) if text == "" else (size.y * 0.64)
			var emb_r: Rect2 = Rect2(Vector2(pad_c, 4.0), Vector2(size.x - pad_c * 2.0, emb_h))
			CcDraw.draw_emblem(self, emb_r, draw_emblem_kind)
		elif emblem_align == "top":
			var emb_rt: Rect2 = Rect2(Vector2(size.x * 0.18, 6.0), Vector2(size.x * 0.64, size.y * 0.56))
			CcDraw.draw_emblem(self, emb_rt, draw_emblem_kind)
		elif emblem_align == "right":
			var esz_r: float = minf(size.y * 0.66, 54.0)
			CcDraw.draw_emblem(self, Rect2(Vector2(size.x - esz_r - 14.0, (size.y - esz_r) * 0.5), Vector2(esz_r, esz_r)), draw_emblem_kind)
		else:
			var esz_l: float = minf(size.y * 0.66, 54.0)
			CcDraw.draw_emblem(self, Rect2(Vector2(14.0, (size.y - esz_l) * 0.5), Vector2(esz_l, esz_l)), draw_emblem_kind)

	_draw_foreground_label()

	if (sparkle or sheen) and not disabled and size.x >= 60.0 and size.y >= 28.0:
		_draw_sparkle_fx()

	if subtitle != "" and ThemeFactory.font_semi() != null:
		var f: Font = ThemeFactory.font_semi()
		draw_string(
			f,
			Vector2(0.0, size.y - 12.0),
			subtitle,
			HORIZONTAL_ALIGNMENT_CENTER,
			size.x,
			12,
			Color("#FEF08A"),
		)

	if badge_text != "":
		var bc: Vector2 = Vector2(16.0, 16.0)
		if size.x < 34.0:
			bc = Vector2(size.x * 0.5, 14.0)
		elif size.y < 60.0 or emblem_align == "center":
			bc = Vector2(size.x - 14.0, 14.0)
		var br: float = 10.5 if size.x < 34.0 else 12.0
		draw_circle(bc + Vector2(0.0, 2.0), br + 2.0, Color(0, 0, 0, 0.5))
		draw_circle(bc, br + 2.0, Color("#0F172A"))
		draw_circle(bc, br, badge_color)
		draw_arc(bc, br, PI, TAU, 12, badge_color.lightened(0.32), 2.0)
		if ThemeFactory.font_bold() != null:
			var bfs: int = 11 if size.x < 34.0 else 13
			draw_string_outline(
				ThemeFactory.font_bold(),
				Vector2(bc.x - 14.0, bc.y + 4.5),
				badge_text,
				HORIZONTAL_ALIGNMENT_CENTER,
				28.0,
				bfs,
				4,
				Color("#0F172A"),
			)
			draw_string(
				ThemeFactory.font_bold(),
				Vector2(bc.x - 14.0, bc.y + 4.5),
				badge_text,
				HORIZONTAL_ALIGNMENT_CENTER,
				28.0,
				bfs,
				Color("#FFFFFF"),
			)


func _draw_foreground_label() -> void:
	if text == "":
		return
	var f_bold: Font = ThemeFactory.font_bold()
	if f_bold == null:
		return
	var raw_lines: PackedStringArray = text.split("\n")
	var lines: Array[String] = []
	for rl: String in raw_lines:
		var trimmed: String = rl.strip_edges()
		if trimmed != "":
			lines.append(trimmed)
	if lines.is_empty():
		return

	var tx0: float = 8.0
	var tx1: float = size.x - 8.0
	var ty0: float = 0.0
	var ty1: float = size.y
	if draw_chest_tier != "":
		var ch_sz: float = minf(size.y * 0.64, 54.0)
		if emblem_align == "right":
			tx0 = 12.0
			tx1 = size.x - ch_sz * 1.10 - 18.0
		else:
			tx0 = 14.0 + ch_sz * 1.10 + 8.0
			tx1 = size.x - 10.0
	elif draw_emblem_kind != "":
		if emblem_align == "top":
			ty0 = size.y * 0.55
		elif emblem_align == "center":
			ty0 = size.y * 0.62
		elif emblem_align == "right":
			var esz_r: float = minf(size.y * 0.66, 54.0)
			tx1 = size.x - esz_r - 18.0
		else:
			var esz_l: float = minf(size.y * 0.66, 54.0)
			tx0 = 14.0 + esz_l + 8.0
	if badge_text != "" and size.x >= 40.0 and emblem_align != "center" and emblem_align != "top":
		if size.y < 60.0:
			tx1 = minf(tx1, size.x - 28.0)
		else:
			tx0 = maxf(tx0, 28.0)
	var avail_w: float = maxf(24.0, tx1 - tx0)
	var avail_h: float = maxf(16.0, ty1 - ty0)

	var fs: int = get_theme_font_size("font_size")
	if fs <= 0:
		fs = 18
	while fs > 10:
		var max_w: float = 0.0
		for ln: String in lines:
			max_w = maxf(max_w, f_bold.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs).x)
		if max_w <= avail_w and float(lines.size()) * (float(fs) + 3.0) <= avail_h + 6.0:
			break
		fs -= 1

	var line_step: float = float(fs) + 3.5
	var block_h: float = float(lines.size()) * line_step
	var press_y: float = 3.0 if button_pressed else -1.0
	var sub_shift: float = -7.0 if subtitle != "" else 0.0
	var start_baseline_y: float = ty0 + (avail_h - block_h) * 0.5 + float(fs) * 0.84 + press_y + sub_shift

	var fill_col: Color = Color("#CBD5E1") if disabled else (Color("#FEF9C3") if is_hovered() else Color("#FFFFFF"))
	var out_sz: int = maxi(4, int(round(float(fs) * 0.28)))

	for idx: int in range(lines.size()):
		var by: float = start_baseline_y + float(idx) * line_step
		var ln_col: Color = fill_col
		if idx > 0 and lines.size() > 1:
			# Secondary line on multi-line plaques gets warm gold/ice tint for hierarchy
			ln_col = Color("#FEF08A") if (preset != "amber" and preset != "gold" and preset != "ivory") else Color("#FFFFFF")
		var line_fs: int = maxi(11, fs - 2) if (idx > 0 and lines.size() > 1) else fs
		draw_string(
			f_bold,
			Vector2(tx0, by + 2.5),
			lines[idx],
			HORIZONTAL_ALIGNMENT_CENTER,
			avail_w,
			line_fs,
			Color(0.0, 0.0, 0.0, 0.68),
		)
		draw_string_outline(
			f_bold,
			Vector2(tx0, by),
			lines[idx],
			HORIZONTAL_ALIGNMENT_CENTER,
			avail_w,
			line_fs,
			out_sz,
			Color("#09070F"),
		)
		draw_string(
			f_bold,
			Vector2(tx0, by),
			lines[idx],
			HORIZONTAL_ALIGNMENT_CENTER,
			avail_w,
			line_fs,
			ln_col,
		)


func _draw_sparkle_fx() -> void:
	if size.x < 12.0 or size.y < 12.0:
		return
	# Sweeping diagonal crystal sheen + 3 twinkling 4-point golden star glints
	var cyc: float = fmod(_sparkle_t * 0.44, 1.0)
	if cyc < 0.62 and size.y > 22.0:
		var u: float = cyc / 0.62
		var sx: float = lerpf(16.0, size.x - 26.0, u)
		var sheen: PackedVector2Array = PackedVector2Array([
			Vector2(sx - 10.0, 8.0),
			Vector2(sx + 8.0, 8.0),
			Vector2(sx - 6.0, size.y - 12.0),
			Vector2(sx - 24.0, size.y - 12.0),
		])
		draw_colored_polygon(sheen, Color(1.0, 0.98, 0.86, 0.16 * sin(u * PI)))

	if not sparkle:
		return
	var anchors: Array[Vector2] = [
		Vector2(size.x * 0.16, size.y * 0.24),
		Vector2(size.x * 0.85, size.y * 0.26),
		Vector2(size.x * 0.76, size.y * 0.74),
	]
	for i: int in range(anchors.size()):
		var ph: float = sin(_sparkle_t * 3.8 + float(i) * 2.15)
		if ph > 0.27:
			var amp: float = (ph - 0.15) / 0.85
			if amp <= 0.14:
				continue
			var sc: Vector2 = anchors[i]
			var r_long: float = 6.8 * amp
			var r_short: float = 1.9 * amp
			if r_long < 0.9 or r_short < 0.25:
				continue
			var star_pts: PackedVector2Array = PackedVector2Array([
				sc + Vector2(0.0, -r_long),
				sc + Vector2(r_short, -r_short),
				sc + Vector2(r_long, 0.0),
				sc + Vector2(r_short, r_short),
				sc + Vector2(0.0, r_long),
				sc + Vector2(-r_short, r_short),
				sc + Vector2(-r_long, 0.0),
				sc + Vector2(-r_short, -r_short),
			])
			draw_colored_polygon(star_pts, Color(1.0, 0.97, 0.75, 0.88 * amp))
