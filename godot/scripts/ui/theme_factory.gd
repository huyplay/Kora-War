class_name ThemeFactory
extends RefCounted
## Builds mobile-first dark-slate + gold metallic Theme matching Art Bible & UX Spec.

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

	# Buttons (14px rounded, #1E293B bg, 3px gold border)
	var btn_normal: StyleBoxFlat = _flat(Color("#1E293B"), Color("#D4AF37"), 3, 14, 18, 10)
	var btn_hover: StyleBoxFlat = _flat(Color("#293850"), Color("#FACC15"), 3, 14, 18, 10)
	var btn_pressed: StyleBoxFlat = _flat(Color("#0F172A"), Color("#B48A1E"), 3, 14, 18, 10)
	var btn_disabled: StyleBoxFlat = _flat(Color("#1E293B99"), Color("#475569"), 2, 14, 18, 10)
	var btn_focus: StyleBoxFlat = _flat(Color("#1E293B"), Color("#38BDF8"), 3, 14, 18, 10)

	th.set_stylebox("normal", "Button", btn_normal)
	th.set_stylebox("hover", "Button", btn_hover)
	th.set_stylebox("pressed", "Button", btn_pressed)
	th.set_stylebox("disabled", "Button", btn_disabled)
	th.set_stylebox("focus", "Button", btn_focus)
	th.set_color("font_color", "Button", Color("#F8FAFC"))
	th.set_color("font_hover_color", "Button", Color("#FFFFFF"))
	th.set_color("font_pressed_color", "Button", Color("#E2E8F0"))
	th.set_color("font_disabled_color", "Button", Color("#94A3B8"))
	if bold != null:
		th.set_font("font", "Button", bold)
	th.set_font_size("font_size", "Button", 20)

	# Panel & PanelContainer (#0F172ACC bg, r16, 2px slate border)
	var panel_sb: StyleBoxFlat = _flat(Color("#0F172ACC"), Color("#475569"), 2, 16, 12, 10)
	th.set_stylebox("panel", "Panel", panel_sb)
	th.set_stylebox("panel", "PanelContainer", panel_sb)

	# ProgressBar
	var pb_bg: StyleBoxFlat = _flat(Color("#0B1220"), Color("#334155"), 1, 8, 0, 0)
	var pb_fill: StyleBoxFlat = _flat(Color("#38BDF8"), Color("#7DD3FC"), 0, 8, 0, 0)
	th.set_stylebox("background", "ProgressBar", pb_bg)
	th.set_stylebox("fill", "ProgressBar", pb_fill)
	th.set_color("font_color", "ProgressBar", Color("#FFFFFF"))

	# Label
	th.set_color("font_color", "Label", Color("#F8FAFC"))
	th.set_color("font_outline_color", "Label", Color("#0F172A"))
	th.set_constant("outline_size", "Label", 4)
	if semi != null:
		th.set_font("font", "Label", semi)
	th.set_font_size("font_size", "Label", 18)

	return th


static func card_style(border_color: Color, bg_color: Color = Color("#111827E8")) -> StyleBoxFlat:
	return _flat(bg_color, border_color, 3, 14, 6, 6)


static func pill(bg_color: Color, border_color: Color = Color("#F8FAFC66")) -> StyleBoxFlat:
	return _flat(bg_color, border_color, 2, 999, 12, 5)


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

