class_name UiFx
extends RefCounted
## Tactile mobile UI animations, primary gold CTA styling, and Vietnamese section titles.

const SFX_CLICK := "res://assets/audio/sfx/ui_click.wav"


static func wire_button(btn: Button) -> void:
	if btn == null:
		return
	btn.resized.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5
	)
	btn.pivot_offset = btn.custom_minimum_size * 0.5
	btn.button_down.connect(func() -> void:
		if not btn.disabled:
			var tw: Tween = btn.create_tween()
			tw.tween_property(btn, "scale", Vector2(0.94, 0.94), 0.06)
	)
	btn.button_up.connect(func() -> void:
		var tw: Tween = btn.create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	btn.pressed.connect(func() -> void:
		if AudioBus != null:
			AudioBus.play_sfx(SFX_CLICK, 0.05, -6.0)
	)


static func primary(btn: Button) -> void:
	if btn == null:
		return
	var normal: StyleBoxFlat = _gold_box(Color("#D4AF37"), Color("#FDE68A"))
	var hover: StyleBoxFlat = _gold_box(Color("#FACC15"), Color("#FEF08A"))
	var pressed: StyleBoxFlat = _gold_box(Color("#B48A1E"), Color("#FDE68A"))
	var dis: StyleBoxFlat = _gold_box(Color("#475569"), Color("#64748B"))
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", dis)
	btn.add_theme_color_override("font_color", Color("#1C1917"))
	btn.add_theme_color_override("font_hover_color", Color("#1C1917"))
	btn.add_theme_color_override("font_pressed_color", Color("#1C1917"))
	btn.add_theme_color_override("font_disabled_color", Color("#94A3B8"))
	if ThemeFactory.font_bold() != null:
		btn.add_theme_font_override("font", ThemeFactory.font_bold())
	btn.add_theme_font_size_override("font_size", 24)


static func panel_title(text_val: String) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text_val
	lbl.add_theme_color_override("font_color", Color("#FACC15"))
	lbl.add_theme_color_override("font_outline_color", Color("#0F172A"))
	lbl.add_theme_constant_override("outline_size", 6)
	lbl.add_theme_font_size_override("font_size", 30)
	if ThemeFactory.font_bold() != null:
		lbl.add_theme_font_override("font", ThemeFactory.font_bold())
	return lbl


static func _gold_box(bg: Color, border: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 20.0
	sb.content_margin_right = 20.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0
	return sb

