class_name ThemeFactory
extends RefCounted
## Builds Castle Crush / UI-baseline royal stone, violet-slate & metallic gold Theme.

const FONT_REGULAR := "res://assets/fonts/BeVietnamPro-Regular.ttf"
const FONT_SEMI := "res://assets/fonts/BeVietnamPro-SemiBold.ttf"
const FONT_BOLD := "res://assets/fonts/BeVietnamPro-Bold.ttf"


static func font_regular() -> Font:
	return load(FONT_REGULAR) as Font if ResourceLoader.exists(FONT_REGULAR) else null


static func font_semi() -> Font:
	return load(FONT_SEMI) as Font if ResourceLoader.exists(FONT_SEMI) else null


static func font_bold() -> Font:
	return load(FONT_BOLD) as Font if ResourceLoader.exists(FONT_BOLD) else null


static func build() -> Theme:
	var th: Theme = Theme.new()
	var semi: Font = font_semi()
	var bold: Font = font_bold()
	if semi != null:
		th.default_font = semi
	th.default_font_size = 20

	# Beveled medieval stone/violet Buttons
	var btn_normal: StyleBoxFlat = _bevel_box(Color("#47405E"), Color("#D4AF37"), Color("#292438"), 3, 10, 16, 8)
	var btn_hover: StyleBoxFlat = _bevel_box(Color("#585075"), Color("#FDE047"), Color("#322C45"), 3, 10, 16, 8)
	var btn_pressed: StyleBoxFlat = _bevel_box(Color("#322C45"), Color("#B48A1E"), Color("#1E1A2B"), 3, 10, 16, 8)
	var btn_disabled: StyleBoxFlat = _bevel_box(Color("#33303E"), Color("#64748B"), Color("#1F1D26"), 2, 10, 16, 8)
	var btn_focus: StyleBoxFlat = _bevel_box(Color("#585075"), Color("#38BDF8"), Color("#292438"), 3, 10, 16, 8)

	th.set_stylebox("normal", "Button", btn_normal)
	th.set_stylebox("hover", "Button", btn_hover)
	th.set_stylebox("pressed", "Button", btn_pressed)
	th.set_stylebox("disabled", "Button", btn_disabled)
	th.set_stylebox("focus", "Button", btn_focus)
	th.set_color("font_color", "Button", Color("#FFFFFF"))
	th.set_color("font_hover_color", "Button", Color("#FEF9C3"))
	th.set_color("font_pressed_color", "Button", Color("#E2E8F0"))
	th.set_color("font_disabled_color", "Button", Color("#94A3B8"))
	th.set_color("font_outline_color", "Button", Color("#09070F"))
	th.set_constant("outline_size", "Button", 5)
	if bold != null:
		th.set_font("font", "Button", bold)
	th.set_font_size("font_size", "Button", 19)

	# Panel & PanelContainer (Castle Crush dark stone / royal violet)
	var panel_sb: StyleBoxFlat = _bevel_box(Color("#2D283CE8"), Color("#9A7B3E"), Color("#171421"), 3, 10, 12, 10)
	th.set_stylebox("panel", "Panel", panel_sb)
	th.set_stylebox("panel", "PanelContainer", panel_sb)

	# ProgressBar
	var pb_bg: StyleBoxFlat = _flat(Color("#12101B"), Color("#475569"), 2, 6, 0, 0)
	var pb_fill: StyleBoxFlat = _flat(Color("#2563EB"), Color("#60A5FA"), 1, 6, 0, 0)
	th.set_stylebox("background", "ProgressBar", pb_bg)
	th.set_stylebox("fill", "ProgressBar", pb_fill)
	th.set_color("font_color", "ProgressBar", Color("#FFFFFF"))

	# HSlider (Castle Crush golden energy bar instead of grey default slider)
	var sl_bg: StyleBoxFlat = _flat(Color("#161124"), Color("#09070F"), 2, 7, 4, 6)
	sl_bg.border_width_top = 3
	var sl_fill: StyleBoxFlat = _bevel_box(Color("#F59E0B"), Color("#FEF08A"), Color("#92400E"), 2, 7, 4, 6)
	th.set_stylebox("slider", "HSlider", sl_bg)
	th.set_stylebox("grabber_area", "HSlider", sl_fill)
	th.set_stylebox("grabber_area_highlight", "HSlider", sl_fill)

	# LineEdit (Recessed dark obsidian-violet stone well with gold focus border)
	var le_norm: StyleBoxFlat = _flat(Color("#151024"), Color("#64748B"), 2, 8, 12, 6)
	le_norm.border_width_top = 4
	le_norm.border_color = Color("#475569")
	var le_foc: StyleBoxFlat = _flat(Color("#1B1430"), Color("#FACC15"), 2, 8, 12, 6)
	le_foc.border_width_top = 3
	th.set_stylebox("normal", "LineEdit", le_norm)
	th.set_stylebox("focus", "LineEdit", le_foc)
	th.set_stylebox("read_only", "LineEdit", le_norm)
	th.set_color("font_color", "LineEdit", Color("#F8FAFC"))
	th.set_color("font_placeholder_color", "LineEdit", Color("#94A3B8"))
	th.set_color("caret_color", "LineEdit", Color("#FACC15"))
	if semi != null:
		th.set_font("font", "LineEdit", semi)

	# Label (thick dark stroke + crisp downward hard shadow for mobile readability matching UI-baseline)
	th.set_color("font_color", "Label", Color("#FFFFFF"))
	th.set_color("font_outline_color", "Label", Color("#09070F"))
	th.set_constant("outline_size", "Label", 5)
	th.set_color("font_shadow_color", "Label", Color(0.0, 0.0, 0.0, 0.72))
	th.set_constant("shadow_offset_x", "Label", 0)
	th.set_constant("shadow_offset_y", "Label", 2)
	if bold != null:
		th.set_font("font", "Label", bold)
	th.set_font_size("font_size", "Label", 18)

	return th


static func make_close_button(on_close: Callable, sz: Vector2 = Vector2(44.0, 44.0)) -> CcBevelButton:
	var clamped_sz: Vector2 = Vector2(maxf(44.0, sz.x), maxf(44.0, sz.y))
	var xb: CcBevelButton = CcBevelButton.new("✕", "crimson", 8.0)
	xb.custom_minimum_size = clamped_sz
	xb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	xb.add_theme_font_size_override("font_size", 18)
	if on_close.is_valid():
		xb.pressed.connect(on_close)
	return xb


static func violet_modal_style() -> StyleBoxFlat:
	var sb: StyleBoxFlat = _bevel_box(Color("#473F68"), Color("#EAC165"), Color("#171128"), 4, 14, 20, 16)
	sb.border_width_bottom = 8
	sb.shadow_color = Color(0.01, 0.01, 0.05, 0.84)
	sb.shadow_size = 20
	sb.shadow_offset = Vector2(0.0, 10.0)
	return sb


static func stone_rack_style() -> StyleBoxFlat:
	var sb: StyleBoxFlat = _bevel_box(Color("#4A4455"), Color("#787089"), Color("#1E1A26"), 4, 12, 10, 10)
	sb.shadow_color = Color(0.02, 0.01, 0.05, 0.68)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0.0, 5.0)
	return sb


static func stat_row_style() -> StyleBoxFlat:
	return _bevel_box(Color("#615887"), Color("#7E74A8"), Color("#2E2846"), 2, 8, 10, 5)


static func inset_box_style() -> StyleBoxFlat:
	var sb: StyleBoxFlat = _flat(Color("#263547"), Color("#141E2B"), 2, 8, 14, 10)
	sb.border_width_top = 4
	return sb


static func card_style(border_color: Color, bg_color: Color = Color("#181523F4")) -> StyleBoxFlat:
	return _bevel_box(bg_color, border_color, border_color.darkened(0.45), 3, 8, 4, 4)


static func pill(bg_color: Color, border_color: Color = Color("#F8FAFC66")) -> StyleBoxFlat:
	return _flat(bg_color, border_color, 2, 999, 12, 4)


static func _bevel_box(
	bg: Color,
	border: Color,
	bottom_border: Color,
	border_w: int,
	radius: int,
	pad_x: int,
	pad_y: int,
) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_top = border_w
	sb.border_width_right = border_w
	sb.border_width_bottom = border_w + 3
	sb.shadow_color = Color(bottom_border.r, bottom_border.g, bottom_border.b, 0.82)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(0.0, 2.0)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = float(pad_x)
	sb.content_margin_right = float(pad_x)
	sb.content_margin_top = float(pad_y)
	sb.content_margin_bottom = float(pad_y)
	return sb


static func _flat(
	bg: Color,
	border: Color,
	border_w: int,
	radius: int,
	pad_x: int,
	pad_y: int,
) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = float(pad_x)
	sb.content_margin_right = float(pad_x)
	sb.content_margin_top = float(pad_y)
	sb.content_margin_bottom = float(pad_y)
	return sb
