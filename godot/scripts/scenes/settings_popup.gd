extends Control
## 2-Column Landscape Royal Violet Settings Modal (880x504) with Gold Ribbon Header,
## >=46px Close X, Left Audio/Feel Column (>=38px HSlider touch tracks), Right Profile/Sync/Gameplay Column
## (>=44px LineEdits, Segmented Buttons & CheckButtons), and >=50px Footer CTAs.

var close_btn: Button
var modal_panel: PanelContainer


func _ready() -> void:
	theme = ThemeFactory.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()


func _mobile_touch_scale() -> float:
	if GameData != null and GameData.has_method("combat_ui"):
		var cui: Dictionary = GameData.combat_ui()
		return clampf(float(cui.get("mobileTouchScale", 1.0)), 0.85, 1.35)
	return 1.0


func _build_ui() -> void:
	var touch_scale: float = _mobile_touch_scale()
	var h38: float = maxf(38.0, roundf(38.0 * touch_scale))
	var h44: float = maxf(44.0, roundf(44.0 * touch_scale))
	var h46: float = maxf(46.0, roundf(46.0 * touch_scale))
	var h50: float = maxf(50.0, roundf(50.0 * touch_scale))
	var is_instant_qa: bool = (QA != null and QA.active) or DisplayServer.get_name() == "headless"

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.07, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		var should_close: bool = false
		if ev is InputEventMouseButton:
			var mb: InputEventMouseButton = ev as InputEventMouseButton
			should_close = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
		elif ev is InputEventScreenTouch:
			should_close = (ev as InputEventScreenTouch).pressed
		if should_close and Router != null:
			Router.pop_overlay()
	)
	add_child(dim)

	var cc: CenterContainer = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cc)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(880.0, 504.0)
	panel.add_theme_stylebox_override("panel", ThemeFactory.violet_modal_style())
	cc.add_child(panel)
	modal_panel = panel

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	# Header Row with Gold Ribbon + >=46x46 Close Button
	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 10)
	vb.add_child(top_hb)

	var rib: CcRibbonHeader = CcRibbonHeader.new("CÀI ĐẶT HỆ THỐNG & HỒ SƠ CHIẾN TƯỚNG", "gold")
	rib.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(rib)

	top_hb.add_child(ThemeFactory.make_close_button(func() -> void:
		if Router != null:
			Router.pop_overlay()
	, Vector2(h46, h46)))

	var settings: Dictionary = Session.get_settings() if Session != null else {}

	# 2-Column Landscape Body
	var cols_hb: HBoxContainer = HBoxContainer.new()
	cols_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols_hb.add_theme_constant_override("separation", 16)
	vb.add_child(cols_hb)

	# =========================================================================
	# LEFT COLUMN: Audio & Game Feel (5 Beveled Slider Rows with >=38px Tracks)
	# =========================================================================
	var left_vb: VBoxContainer = VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.size_flags_stretch_ratio = 0.98
	left_vb.add_theme_constant_override("separation", 7)
	cols_hb.add_child(left_vb)

	var audio_hdr: Label = Label.new()
	audio_hdr.text = "🔊 ÂM THANH & CẢM GIÁC CHIẾN ĐẤU"
	audio_hdr.add_theme_font_size_override("font_size", 14)
	audio_hdr.add_theme_color_override("font_color", Color("#FEF08A"))
	left_vb.add_child(audio_hdr)

	var slider_row_sb: StyleBoxFlat = ThemeFactory._bevel_box(Color("#615887"), Color("#7E74A8"), Color("#2E2846"), 2, 8, 10, 4)
	var sliders: Array[Array] = [
		["masterVolume", "Âm lượng tổng", 0.9],
		["sfxVolume", "Hiệu ứng chiến đấu", 0.9],
		["bgmVolume", "Nhạc nền lâu đài", 0.7],
		["voiceVolume", "Giọng tướng", 0.85],
		["shakeStrength", "Rung chấn màn hình", 1.0],
	]
	for item: Array in sliders:
		var key: String = str(item[0])
		var cur_val: float = float(settings.get(key, item[2]))
		var row_p: PanelContainer = PanelContainer.new()
		row_p.add_theme_stylebox_override("panel", slider_row_sb)
		left_vb.add_child(row_p)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row_p.add_child(row)

		var lbl: Label = Label.new()
		lbl.text = str(item[1])
		lbl.custom_minimum_size = Vector2(150.0, 0.0)
		lbl.add_theme_font_size_override("font_size", 14)
		row.add_child(lbl)

		var sl: HSlider = HSlider.new()
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.size_flags_vertical = Control.SIZE_FILL
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.value = cur_val
		sl.custom_minimum_size = Vector2(140.0, h38)
		row.add_child(sl)

		var pct: Label = Label.new()
		pct.text = "%d%%" % int(round(cur_val * 100.0))
		pct.custom_minimum_size = Vector2(48.0, 0.0)
		pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pct.add_theme_font_size_override("font_size", 14)
		pct.add_theme_color_override("font_color", Color("#FEF08A"))
		row.add_child(pct)

		sl.value_changed.connect(func(v: float) -> void:
			pct.text = "%d%%" % int(round(v * 100.0))
			if Session != null:
				Session.update_settings({ key: v })
		)

	# Vertical Divider
	var vsep: VSeparator = VSeparator.new()
	cols_hb.add_child(vsep)

	# =========================================================================
	# RIGHT COLUMN: Profile, Server Sync & Gameplay
	# =========================================================================
	var right_vb: VBoxContainer = VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_stretch_ratio = 1.05
	right_vb.add_theme_constant_override("separation", 8)
	cols_hb.add_child(right_vb)

	var gp_hdr: Label = Label.new()
	gp_hdr.text = "⚙ HỒ SƠ, MÁY CHỦ & LỐI CHƠI"
	gp_hdr.add_theme_font_size_override("font_size", 14)
	gp_hdr.add_theme_color_override("font_color", Color("#93C5FD"))
	right_vb.add_child(gp_hdr)

	# Warlord Name Row (>=44px LineEdit)
	var name_hb: HBoxContainer = HBoxContainer.new()
	name_hb.add_theme_constant_override("separation", 8)
	right_vb.add_child(name_hb)

	var nm_lbl: Label = Label.new()
	nm_lbl.text = "Danh hiệu:"
	nm_lbl.custom_minimum_size = Vector2(90.0, 0.0)
	nm_lbl.add_theme_font_size_override("font_size", 14)
	name_hb.add_child(nm_lbl)

	var nm_in: LineEdit = LineEdit.new()
	nm_in.text = str(Session.save_data.get("playerName", "Chiến Tướng")) if Session != null else "Chiến Tướng"
	nm_in.max_length = 22
	nm_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm_in.custom_minimum_size = Vector2(180.0, h44)
	nm_in.add_theme_font_size_override("font_size", 15)
	nm_in.text_changed.connect(func(txt: String) -> void:
		if Session != null and txt.strip_edges() != "":
			Session.set_player_name(txt)
	)
	name_hb.add_child(nm_in)

	# PvP Server URL (>=44px LineEdit) + Sync Button (>=44px)
	var srv_hb: HBoxContainer = HBoxContainer.new()
	srv_hb.add_theme_constant_override("separation", 8)
	right_vb.add_child(srv_hb)

	var srv_in: LineEdit = LineEdit.new()
	srv_in.text = str(settings.get("serverUrl", "http://127.0.0.1:8787"))
	srv_in.placeholder_text = "Máy chủ PvP (http://...)"
	srv_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	srv_in.custom_minimum_size = Vector2(180.0, h44)
	srv_in.add_theme_font_size_override("font_size", 13)
	srv_in.text_changed.connect(func(txt: String) -> void:
		var clean_u: String = txt.strip_edges().trim_suffix("/")
		if clean_u != "":
			if Session != null:
				Session.update_settings({ "serverUrl": clean_u })
			if PvpClient != null:
				PvpClient.base_url = clean_u
	)
	srv_hb.add_child(srv_in)

	var sync_status_lbl: Label = Label.new()
	sync_status_lbl.add_theme_font_size_override("font_size", 12)
	_apply_sync_status_label(sync_status_lbl)

	var sync_btn: CcBevelButton = CcBevelButton.new("🔄 ĐỒNG BỘ", "amber", 8.0)
	sync_btn.custom_minimum_size = Vector2(maxf(132.0, roundf(132.0 * touch_scale)), h44)
	sync_btn.add_theme_font_size_override("font_size", 13)
	sync_btn.pressed.connect(func() -> void:
		var clean_url: String = srv_in.text.strip_edges().trim_suffix("/")
		if clean_url == "" and PvpClient != null:
			clean_url = str(PvpClient.base_url).strip_edges().trim_suffix("/")
		if clean_url == "":
			clean_url = "http://127.0.0.1:8787"
		if Session != null:
			Session.update_settings({ "serverUrl": clean_url })
		if PvpClient != null:
			PvpClient.base_url = clean_url
		sync_btn.disabled = true
		sync_status_lbl.text = "Đang tải…"
		sync_status_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
		var ok: bool = false
		if GameData != null:
			ok = await GameData.sync_remote(clean_url, 4.0, true)
		if not is_inside_tree():
			return
		sync_btn.disabled = false
		if ok and GameData != null:
			sync_status_lbl.text = "✓ Đã đồng bộ · v%d" % GameData.content_revision
			sync_status_lbl.add_theme_color_override("font_color", Color("#4ADE80"))
		else:
			sync_status_lbl.text = "⚠ Không kết nối được máy chủ"
			sync_status_lbl.add_theme_color_override("font_color", Color("#FBBF24"))
	)
	srv_hb.add_child(sync_btn)
	right_vb.add_child(sync_status_lbl)

	# Quality Segmented Row (>=44px)
	var q_row: HBoxContainer = HBoxContainer.new()
	q_row.add_theme_constant_override("separation", 8)
	right_vb.add_child(q_row)

	var q_lbl: Label = Label.new()
	q_lbl.text = "Đồ hoạ:"
	q_lbl.custom_minimum_size = Vector2(90.0, 0.0)
	q_lbl.add_theme_font_size_override("font_size", 14)
	q_row.add_child(q_lbl)

	var cur_q: String = str(settings.get("quality", "high"))
	var q_btns: Array[CcBevelButton] = []
	for q_item: Array in [["high", "CAO"], ["low", "THẤP"]]:
		var q_val: String = str(q_item[0])
		var qb: CcBevelButton = CcBevelButton.new(str(q_item[1]), "amber" if cur_q == q_val else "stone", 10.0)
		qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qb.custom_minimum_size = Vector2(104.0, h44)
		qb.add_theme_font_size_override("font_size", 15)
		q_btns.append(qb)
		qb.pressed.connect(func() -> void:
			for b: CcBevelButton in q_btns:
				b.configure("amber" if b == qb else "stone")
			if Session != null:
				Session.update_settings({ "quality": q_val })
		)
		q_row.add_child(qb)

	# AI Difficulty Segmented Row (>=44px)
	var d_row: HBoxContainer = HBoxContainer.new()
	d_row.add_theme_constant_override("separation", 8)
	right_vb.add_child(d_row)

	var d_lbl: Label = Label.new()
	d_lbl.text = "Độ khó AI:"
	d_lbl.custom_minimum_size = Vector2(90.0, 0.0)
	d_lbl.add_theme_font_size_override("font_size", 14)
	d_row.add_child(d_lbl)

	var cur_d: String = str(settings.get("difficulty", "normal"))
	var d_btns: Array[CcBevelButton] = []
	for d_item: Array in [["story", "DỄ"], ["normal", "THƯỜNG"], ["hard", "KHÓ"]]:
		var d_val: String = str(d_item[0])
		var db_btn: CcBevelButton = CcBevelButton.new(str(d_item[1]), "amber" if cur_d == d_val else "stone", 10.0)
		db_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		db_btn.custom_minimum_size = Vector2(86.0, h44)
		db_btn.add_theme_font_size_override("font_size", 14)
		d_btns.append(db_btn)
		db_btn.pressed.connect(func() -> void:
			for b: CcBevelButton in d_btns:
				b.configure("amber" if b == db_btn else "stone")
			if Session != null:
				Session.update_settings({ "difficulty": d_val })
		)
		d_row.add_child(db_btn)

	# Reduce Flash & Voice Announcer CheckButtons (>=44px)
	var toggles_hb: HBoxContainer = HBoxContainer.new()
	toggles_hb.add_theme_constant_override("separation", 10)
	right_vb.add_child(toggles_hb)

	var fl_btn: CheckButton = CheckButton.new()
	fl_btn.text = "Giảm nháy hiệu ứng"
	fl_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fl_btn.custom_minimum_size = Vector2(0.0, h44)
	fl_btn.add_theme_font_size_override("font_size", 13)
	fl_btn.button_pressed = bool(settings.get("reduceFlash", false))
	fl_btn.toggled.connect(func(on: bool) -> void:
		if Session != null:
			Session.update_settings({ "reduceFlash": on })
	)
	toggles_hb.add_child(fl_btn)

	var va_btn: CheckButton = CheckButton.new()
	va_btn.text = "Giọng thuyết minh"
	va_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	va_btn.custom_minimum_size = Vector2(0.0, h44)
	va_btn.add_theme_font_size_override("font_size", 13)
	va_btn.button_pressed = bool(settings.get("voiceAnnouncer", true))
	va_btn.toggled.connect(func(on: bool) -> void:
		if Session != null:
			Session.update_settings({ "voiceAnnouncer": on })
	)
	toggles_hb.add_child(va_btn)

	# Footer Action Row (>=50px CTAs)
	var foot_hb: HBoxContainer = HBoxContainer.new()
	foot_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	foot_hb.add_theme_constant_override("separation", 18)
	vb.add_child(foot_hb)

	var tut_btn: CcBevelButton = CcBevelButton.new("📖 HỌC LẠI TÂN THỦ", "blue", 12.0)
	tut_btn.custom_minimum_size = Vector2(236.0, h50)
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
	ok_btn.custom_minimum_size = Vector2(236.0, h50)
	ok_btn.add_theme_font_size_override("font_size", 20)
	ok_btn.pressed.connect(func() -> void:
		if Router != null:
			Router.pop_overlay()
	)
	foot_hb.add_child(ok_btn)
	close_btn = ok_btn

	panel.pivot_offset = panel.custom_minimum_size * 0.5
	if not is_instant_qa:
		panel.scale = Vector2(0.86, 0.86)
		panel.create_tween().tween_property(panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		panel.scale = Vector2.ONE
	if is_inside_tree():
		ok_btn.call_deferred("grab_focus")


static func _apply_sync_status_label(lbl: Label) -> void:
	if GameData == null:
		lbl.text = "Cấu hình: Mặc định"
		lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
		return
	var src: String = str(GameData.content_source)
	var rev: int = int(GameData.content_revision)
	if src == "remote":
		lbl.text = "Cấu hình: Máy chủ · v%d" % rev if rev >= 0 else "Cấu hình: Máy chủ"
		lbl.add_theme_color_override("font_color", Color("#4ADE80"))
	elif src == "cache":
		lbl.text = "Cấu hình: Cache · v%d" % rev if rev >= 0 else "Cấu hình: Cache"
		lbl.add_theme_color_override("font_color", Color("#7DD3FC"))
	else:
		lbl.text = "Cấu hình: Mặc định"
		lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
