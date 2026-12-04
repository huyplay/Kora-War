extends Control
## UI-baseline Royal Violet Settings Modal with Gold Ribbon Header, Yellow X,
## Beveled Stat Rows, Chamfered Segmented Toggles, and Emerald OK CTA.

var close_btn: Button


func _ready() -> void:
	theme = ThemeFactory.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.07, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			if Router != null:
				Router.pop_overlay()
	)
	add_child(dim)

	var cc: CenterContainer = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cc)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(740.0, 588.0)
	panel.add_theme_stylebox_override("panel", ThemeFactory.violet_modal_style())
	cc.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 7)
	panel.add_child(vb)

	# Header Row with Gold Ribbon + Yellow X
	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 8)
	vb.add_child(top_hb)

	var rib: CcRibbonHeader = CcRibbonHeader.new("CÀI ĐẶT HỆ THỐNG & HỒ SƠ CHIẾN TƯỚNG", "gold")
	rib.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(rib)

	top_hb.add_child(ThemeFactory.make_close_button(func() -> void:
		if Router != null:
			Router.pop_overlay()
	, Vector2(40.0, 40.0)))

	var settings: Dictionary = Session.get_settings() if Session != null else {}

	# Warlord Name & PvP Server URL Row
	var prof_p: PanelContainer = PanelContainer.new()
	prof_p.add_theme_stylebox_override("panel", ThemeFactory.stat_row_style())
	vb.add_child(prof_p)

	var prof_hb: HBoxContainer = HBoxContainer.new()
	prof_hb.add_theme_constant_override("separation", 10)
	prof_p.add_child(prof_hb)

	var nm_lbl: Label = Label.new()
	nm_lbl.text = "Danh hiệu:"
	nm_lbl.add_theme_font_size_override("font_size", 14)
	prof_hb.add_child(nm_lbl)

	var nm_in: LineEdit = LineEdit.new()
	nm_in.text = str(Session.save_data.get("playerName", "Chiến Tướng")) if Session != null else "Chiến Tướng"
	nm_in.max_length = 22
	nm_in.custom_minimum_size = Vector2(164.0, 32.0)
	nm_in.add_theme_font_size_override("font_size", 14)
	nm_in.text_changed.connect(func(txt: String) -> void:
		if Session != null and txt.strip_edges() != "":
			Session.set_player_name(txt)
	)
	prof_hb.add_child(nm_in)

	var srv_lbl: Label = Label.new()
	srv_lbl.text = "Máy chủ PvP:"
	srv_lbl.add_theme_font_size_override("font_size", 14)
	prof_hb.add_child(srv_lbl)

	var srv_in: LineEdit = LineEdit.new()
	srv_in.text = str(settings.get("serverUrl", "http://127.0.0.1:8787"))
	srv_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	srv_in.custom_minimum_size = Vector2(210.0, 32.0)
	srv_in.add_theme_font_size_override("font_size", 13)
	srv_in.text_changed.connect(func(txt: String) -> void:
		var clean_u: String = txt.strip_edges().trim_suffix("/")
		if clean_u != "":
			if Session != null:
				Session.update_settings({ "serverUrl": clean_u })
			if PvpClient != null:
				PvpClient.base_url = clean_u
	)
	prof_hb.add_child(srv_in)

	var sliders: Array[Array] = [
		["masterVolume", "Âm lượng tổng", 0.9],
		["sfxVolume", "Hiệu ứng chiến đấu", 0.9],
		["bgmVolume", "Nhạc nền lâu đài", 0.7],
		["voiceVolume", "Giọng tướng", 0.85],
		["shakeStrength", "Độ rung chấn màn hình", 1.0],
	]
	for item: Array in sliders:
		var key: String = str(item[0])
		var cur_val: float = float(settings.get(key, item[2]))
		var row_p: PanelContainer = PanelContainer.new()
		row_p.add_theme_stylebox_override("panel", ThemeFactory.stat_row_style())
		vb.add_child(row_p)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row_p.add_child(row)

		var lbl: Label = Label.new()
		lbl.text = str(item[1])
		lbl.custom_minimum_size = Vector2(210.0, 0.0)
		lbl.add_theme_font_size_override("font_size", 16)
		row.add_child(lbl)

		var sl: HSlider = HSlider.new()
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.value = cur_val
		sl.custom_minimum_size = Vector2(200.0, 22.0)
		row.add_child(sl)

		var pct: Label = Label.new()
		pct.text = "%d%%" % int(round(cur_val * 100.0))
		pct.custom_minimum_size = Vector2(58.0, 0.0)
		pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pct.add_theme_color_override("font_color", Color("#FEF08A"))
		row.add_child(pct)

		sl.value_changed.connect(func(v: float) -> void:
			pct.text = "%d%%" % int(round(v * 100.0))
			if Session != null:
				Session.update_settings({ key: v })
		)

	# Quality segmented row
	var q_row: HBoxContainer = HBoxContainer.new()
	q_row.add_theme_constant_override("separation", 10)
	vb.add_child(q_row)
	var q_lbl: Label = Label.new()
	q_lbl.text = "Chất lượng đồ hoạ"
	q_lbl.custom_minimum_size = Vector2(200.0, 0.0)
	q_row.add_child(q_lbl)
	var cur_q: String = str(settings.get("quality", "high"))
	var q_btns: Array[CcBevelButton] = []
	for q_item: Array in [["high", "CAO"], ["low", "THẤP"]]:
		var q_val: String = str(q_item[0])
		var qb: CcBevelButton = CcBevelButton.new(str(q_item[1]), "amber" if cur_q == q_val else "stone", 10.0)
		qb.custom_minimum_size = Vector2(118.0, 42.0)
		qb.add_theme_font_size_override("font_size", 16)
		q_btns.append(qb)
		qb.pressed.connect(func() -> void:
			for b: CcBevelButton in q_btns:
				b.configure("amber" if b == qb else "stone")
			if Session != null:
				Session.update_settings({ "quality": q_val })
		)
		q_row.add_child(qb)

	# Difficulty segmented row
	var d_row: HBoxContainer = HBoxContainer.new()
	d_row.add_theme_constant_override("separation", 10)
	vb.add_child(d_row)
	var d_lbl: Label = Label.new()
	d_lbl.text = "Độ khó AI"
	d_lbl.custom_minimum_size = Vector2(200.0, 0.0)
	d_row.add_child(d_lbl)
	var cur_d: String = str(settings.get("difficulty", "normal"))
	var d_btns: Array[CcBevelButton] = []
	for d_item: Array in [["story", "DỄ"], ["normal", "THƯỜNG"], ["hard", "KHÓ"]]:
		var d_val: String = str(d_item[0])
		var db_btn: CcBevelButton = CcBevelButton.new(str(d_item[1]), "amber" if cur_d == d_val else "stone", 10.0)
		db_btn.custom_minimum_size = Vector2(118.0, 42.0)
		db_btn.add_theme_font_size_override("font_size", 16)
		d_btns.append(db_btn)
		db_btn.pressed.connect(func() -> void:
			for b: CcBevelButton in d_btns:
				b.configure("amber" if b == db_btn else "stone")
			if Session != null:
				Session.update_settings({ "difficulty": d_val })
		)
		d_row.add_child(db_btn)

	# Reduce Flash & Voice Announcer toggles + Footer Action Row
	var toggles_hb: HBoxContainer = HBoxContainer.new()
	toggles_hb.add_theme_constant_override("separation", 18)
	vb.add_child(toggles_hb)

	var fl_btn: CheckButton = CheckButton.new()
	fl_btn.text = "Giảm nháy sáng hiệu ứng"
	fl_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fl_btn.button_pressed = bool(settings.get("reduceFlash", false))
	fl_btn.toggled.connect(func(on: bool) -> void:
		if Session != null:
			Session.update_settings({ "reduceFlash": on })
	)
	toggles_hb.add_child(fl_btn)

	var va_btn: CheckButton = CheckButton.new()
	va_btn.text = "Giọng thuyết minh"
	va_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	va_btn.button_pressed = bool(settings.get("voiceAnnouncer", true))
	va_btn.toggled.connect(func(on: bool) -> void:
		if Session != null:
			Session.update_settings({ "voiceAnnouncer": on })
	)
	toggles_hb.add_child(va_btn)

	var foot_hb: HBoxContainer = HBoxContainer.new()
	foot_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	foot_hb.add_theme_constant_override("separation", 16)
	vb.add_child(foot_hb)

	var tut_btn: CcBevelButton = CcBevelButton.new("📖 HỌC LẠI TÂN THỦ", "blue", 12.0)
	tut_btn.custom_minimum_size = Vector2(220.0, 50.0)
	tut_btn.add_theme_font_size_override("font_size", 16)
	tut_btn.pressed.connect(func() -> void:
		if Session != null:
			Session.save_data["tutorialSeen"] = false
			Session.active_replay = {}
			Session.active_battle = null
			Session.save_to_disk()
		if Router != null:
			Router.go("mulligan")
	)
	foot_hb.add_child(tut_btn)

	var ok_btn: CcBevelButton = CcBevelButton.new("OK · ĐÓNG", "green", 14.0)
	ok_btn.custom_minimum_size = Vector2(220.0, 50.0)
	ok_btn.add_theme_font_size_override("font_size", 20)
	ok_btn.pressed.connect(func() -> void:
		if Router != null:
			Router.pop_overlay()
	)
	foot_hb.add_child(ok_btn)
	close_btn = ok_btn

	panel.pivot_offset = panel.custom_minimum_size * 0.5
	panel.scale = Vector2(0.86, 0.86)
	panel.create_tween().tween_property(panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
