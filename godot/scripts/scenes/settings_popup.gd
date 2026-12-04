extends Control
## Modal settings overlay updating audio volumes, quality, difficulty and flash reduction live.

var close_btn: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = ThemeFactory.build()
	_build_ui()


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.02, 0.05, 0.75)
	add_child(dim)

	var cc: CenterContainer = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(640.0, 560.0)
	panel.add_theme_stylebox_override("panel", ThemeFactory.card_style(Color("#D4AF37"), Color("#0F172AF5")))
	cc.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var title: Label = UiFx.panel_title("CÀI ĐẶT")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	var settings: Dictionary = Session.get_settings() if Session != null else {}
	var sliders: Array[Array] = [
		["masterVolume", "Âm lượng tổng"],
		["sfxVolume", "Hiệu ứng"],
		["bgmVolume", "Nhạc nền"],
		["voiceVolume", "Giọng nói"],
		["shakeStrength", "Rung màn hình"],
	]
	for item: Array in sliders:
		var key: String = str(item[0])
		var lbl_txt: String = str(item[1])
		var cur_val: float = float(settings.get(key, 0.9))

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		vb.add_child(row)

		var l: Label = Label.new()
		l.text = lbl_txt
		l.custom_minimum_size = Vector2(180.0, 0.0)
		row.add_child(l)

		var sl: HSlider = HSlider.new()
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.value = cur_val
		sl.custom_minimum_size = Vector2(220.0, 32.0)
		row.add_child(sl)

		var pct: Label = Label.new()
		pct.text = "%d%%" % int(round(cur_val * 100.0))
		pct.custom_minimum_size = Vector2(60.0, 0.0)
		pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(pct)

		sl.value_changed.connect(func(v: float) -> void:
			pct.text = "%d%%" % int(round(v * 100.0))
			if Session != null:
				Session.update_settings({ key: v })
		)

	# Quality segmented row
	var q_row: HBoxContainer = HBoxContainer.new()
	q_row.add_theme_constant_override("separation", 12)
	vb.add_child(q_row)
	var q_lbl: Label = Label.new()
	q_lbl.text = "Chất lượng đồ họa"
	q_lbl.custom_minimum_size = Vector2(180.0, 0.0)
	q_row.add_child(q_lbl)
	var q_group: ButtonGroup = ButtonGroup.new()
	var cur_q: String = str(settings.get("quality", "high"))
	var q_btns: Array[Button] = []
	for q_item: Array in [["high", "CAO"], ["low", "THẤP"]]:
		var qb: Button = Button.new()
		qb.text = str(q_item[1])
		qb.toggle_mode = true
		qb.button_group = q_group
		qb.custom_minimum_size = Vector2(110.0, 44.0)
		var q_val: String = str(q_item[0])
		qb.button_pressed = (cur_q == q_val)
		q_btns.append(qb)
		qb.pressed.connect(func() -> void:
			_style_segmented(q_btns, qb)
			if Session != null:
				Session.update_settings({ "quality": q_val })
		)
		q_row.add_child(qb)
	for qb: Button in q_btns:
		if qb.button_pressed:
			_style_segmented(q_btns, qb)

	# Difficulty segmented row
	var d_row: HBoxContainer = HBoxContainer.new()
	d_row.add_theme_constant_override("separation", 12)
	vb.add_child(d_row)
	var d_lbl: Label = Label.new()
	d_lbl.text = "Độ khó AI"
	d_lbl.custom_minimum_size = Vector2(180.0, 0.0)
	d_row.add_child(d_lbl)
	var d_group: ButtonGroup = ButtonGroup.new()
	var cur_d: String = str(settings.get("difficulty", "normal"))
	var d_btns: Array[Button] = []
	for d_item: Array in [["story", "DỄ"], ["normal", "THƯỜNG"], ["hard", "KHÓ"]]:
		var db_btn: Button = Button.new()
		db_btn.text = str(d_item[1])
		db_btn.toggle_mode = true
		db_btn.button_group = d_group
		db_btn.custom_minimum_size = Vector2(110.0, 44.0)
		var d_val: String = str(d_item[0])
		db_btn.button_pressed = (cur_d == d_val)
		d_btns.append(db_btn)
		db_btn.pressed.connect(func() -> void:
			_style_segmented(d_btns, db_btn)
			if Session != null:
				Session.update_settings({ "difficulty": d_val })
		)
		d_row.add_child(db_btn)
	for db_btn: Button in d_btns:
		if db_btn.button_pressed:
			_style_segmented(d_btns, db_btn)

	# Reduce Flash
	var fl_btn: CheckButton = CheckButton.new()
	fl_btn.text = "Giảm nháy sáng (bảo vệ mắt)"
	fl_btn.button_pressed = bool(settings.get("reduceFlash", false))
	fl_btn.toggled.connect(func(on: bool) -> void:
		if Session != null:
			Session.update_settings({ "reduceFlash": on })
	)
	vb.add_child(fl_btn)

	var sp: Control = Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sp)

	close_btn = Button.new()
	close_btn.text = "ĐÓNG"
	close_btn.custom_minimum_size = Vector2(220.0, 56.0)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UiFx.primary(close_btn)
	UiFx.wire_button(close_btn)
	close_btn.pressed.connect(func() -> void:
		if Router != null:
			Router.pop_overlay()
	)
	vb.add_child(close_btn)


func _style_segmented(buttons: Array[Button], active_btn: Button) -> void:
	for b: Button in buttons:
		var is_active: bool = (b == active_btn)
		if is_active:
			var st: StyleBoxFlat = ThemeFactory.pill(Color("#D4AF37"), Color("#FEF08A"))
			st.content_margin_left = 10.0
			st.content_margin_right = 10.0
			st.content_margin_top = 6.0
			st.content_margin_bottom = 6.0
			b.add_theme_stylebox_override("normal", st)
			b.add_theme_stylebox_override("hover", st)
			b.add_theme_stylebox_override("pressed", st)
			b.add_theme_color_override("font_color", Color("#1C1917"))
			b.add_theme_color_override("font_hover_color", Color("#1C1917"))
			b.add_theme_color_override("font_pressed_color", Color("#1C1917"))
		else:
			b.remove_theme_stylebox_override("normal")
			b.remove_theme_stylebox_override("hover")
			b.remove_theme_stylebox_override("pressed")
			b.remove_theme_color_override("font_color")
			b.remove_theme_color_override("font_hover_color")
			b.remove_theme_color_override("font_pressed_color")
