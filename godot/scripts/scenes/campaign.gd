extends Control
## Castle Crush / Kingdom Rush style 10-Stage Campaign Map (2 Chapters)
## with Nightmare Mode tabs & skull pips, Daily Challenge modal, and responsive Detail Panel.

const MAP_COORDS: Array[Vector2] = [
	# Chapter 1: Whispering Forest (left -> right -> Boss 5)
	Vector2(0.11, 0.27),
	Vector2(0.29, 0.17),
	Vector2(0.47, 0.31),
	Vector2(0.66, 0.17),
	Vector2(0.83, 0.29),
	# Chapter 2: Void Fortress (right -> left -> Final Boss 10)
	Vector2(0.85, 0.67),
	Vector2(0.66, 0.79),
	Vector2(0.48, 0.64),
	Vector2(0.30, 0.79),
	Vector2(0.14, 0.72),
]

var _stages: Array[Dictionary] = []
var _progress: Dictionary = {}
var _selected_idx: int = 0
var _active_mode: String = "normal"
var _pulse_t: float = 0.0

var _header_stars_lbl: Label
var _daily_btn: CcBevelButton
var _daily_dot: Control
var _daily_overlay: Control = null
var _daily_panel: PanelContainer = null

var _map_scroll: ScrollContainer
var _map_canvas: Control
var _node_ctrls: Array[Control] = []
var _node_buttons: Array[Button] = []
var _detail_scroll: ScrollContainer
var _detail_panel: PanelContainer

# Detail panel widgets
var _tab_normal_btn: CcBevelButton
var _tab_nightmare_btn: CcBevelButton
var _det_nm_lock_lbl: Label
var _det_portrait: TextureRect
var _det_portrait_id: String = ""
var _det_portrait_frame: PanelContainer
var _det_stage_lbl: Label
var _det_boss_lbl: Label
var _det_chapter_lbl: Label
var _det_diff_pill: PanelContainer
var _det_diff_lbl: Label
var _det_mult_lbl: Label
var _det_stars_lbl: Label
var _det_deck_flow: HFlowContainer
var _det_phases_vb: VBoxContainer
var _det_rwd_first_lbl: Label
var _det_rwd_repeat_lbl: Label
var _det_play_btn: CcBevelButton

var _portrait_watchers: Dictionary = {}


func _ready() -> void:
	theme = ThemeFactory.build()
	if QA != null and QA.active and Session != null:
		Session.qa_seed_campaign_progress()
	if Session != null:
		_stages = Session.get_campaign_stages()
		_progress = Session.campaign_progress()
	else:
		_stages = []
		_progress = {
			"unlocked": 1,
			"stars": [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
			"cleared": [false, false, false, false, false, false, false, false, false, false],
			"nightmareStars": [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
			"nightmareCleared": [false, false, false, false, false, false, false, false, false, false],
			"dailyClaimedDay": -1,
		}

	if QA != null and QA.active:
		if QA.scenario == "campaign-stage":
			_selected_idx = 4
		elif QA.scenario == "campaign-nightmare":
			_selected_idx = 4
			_active_mode = "nightmare"
			_progress = _progress.duplicate(true)
			var qa_nclr: Array = _progress.get("nightmareCleared", []) as Array
			var qa_nst: Array = _progress.get("nightmareStars", []) as Array
			for qi: int in range(mini(5, qa_nclr.size())):
				qa_nclr[qi] = true
				if qi < qa_nst.size() and int(qa_nst[qi]) <= 0:
					qa_nst[qi] = 2 if qi == 4 else 3
		else:
			_selected_idx = clampi(int(_progress.get("unlocked", 1)) - 1, 0, maxi(0, _stages.size() - 1))
	else:
		_selected_idx = clampi(int(_progress.get("unlocked", 1)) - 1, 0, maxi(0, _stages.size() - 1))

	if Portraits != null and not Portraits.portrait_ready.is_connected(_on_portrait_ready):
		Portraits.portrait_ready.connect(_on_portrait_ready)
	if GameData != null and not GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.connect(_on_content_reloaded)

	_build_ui()
	_refresh_all()
	if QA != null and QA.active and QA.scenario == "campaign-daily":
		_open_daily_modal()
	resized.connect(_on_viewport_resized)
	call_deferred("_on_viewport_resized")


func _exit_tree() -> void:
	if Portraits != null and Portraits.portrait_ready.is_connected(_on_portrait_ready):
		Portraits.portrait_ready.disconnect(_on_portrait_ready)
	if GameData != null and GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.disconnect(_on_content_reloaded)


func _on_content_reloaded(_revision: int = -1) -> void:
	if Session != null:
		_stages = Session.get_campaign_stages()
		_progress = Session.campaign_progress()
	_selected_idx = clampi(_selected_idx, 0, maxi(0, _stages.size() - 1))
	if _map_canvas != null and is_instance_valid(_map_canvas):
		for ch: Node in _map_canvas.get_children():
			ch.queue_free()
		_portrait_watchers.clear()
		_build_map_nodes()
		_layout_map_nodes()
	_refresh_all()


func _process(delta: float) -> void:
	if QA != null and QA.active:
		return
	_pulse_t += delta
	if _map_canvas != null and is_instance_valid(_map_canvas):
		_map_canvas.queue_redraw()
	for n: Control in _node_ctrls:
		if is_instance_valid(n):
			n.queue_redraw()
	if _daily_dot != null and _daily_dot.visible:
		_daily_dot.queue_redraw()


func _build_ui() -> void:
	var bg: Control = Control.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.draw.connect(func() -> void:
		var s: Vector2 = bg.size
		CcDraw.draw_grad_poly(
			bg,
			PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0.0), s, Vector2(0.0, s.y)]),
			Color("#151128"),
			Color("#090710"),
		)
	)
	add_child(bg)

	var main_vb: VBoxContainer = VBoxContainer.new()
	main_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_vb.add_theme_constant_override("separation", 6)
	add_child(main_vb)

	# Top Campaign Header Bar
	var hdr_panel: PanelContainer = PanelContainer.new()
	hdr_panel.custom_minimum_size = Vector2(0.0, 56.0)
	hdr_panel.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#4A3626"), Color("#FACC15"), Color("#1E140C"), 3, 0, 12, 6))
	main_vb.add_child(hdr_panel)

	var hdr_hb: HBoxContainer = HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 8)
	hdr_panel.add_child(hdr_hb)

	var back_btn: CcBevelButton = CcBevelButton.new("← SẢNH", "purple", 10.0)
	back_btn.custom_minimum_size = Vector2(110.0, 40.0)
	back_btn.add_theme_font_size_override("font_size", 14)
	back_btn.pressed.connect(func() -> void:
		if Session != null:
			Session.end_campaign_run()
		Router.go("lobby")
	)
	hdr_hb.add_child(back_btn)

	var title_rib: CcRibbonHeader = CcRibbonHeader.new("CHIẾN DỊCH ELYNDRA", "gold")
	title_rib.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_rib.custom_minimum_size = Vector2(180.0, 40.0)
	hdr_hb.add_child(title_rib)

	_daily_btn = CcBevelButton.new("⚡ THỬ THÁCH NGÀY", "amber", 10.0)
	_daily_btn.custom_minimum_size = Vector2(204.0, 40.0)
	_daily_btn.add_theme_font_size_override("font_size", 13)
	_daily_btn.pressed.connect(_open_daily_modal)
	hdr_hb.add_child(_daily_btn)

	_daily_dot = Control.new()
	_daily_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_daily_dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_daily_dot.offset_left = -18.0
	_daily_dot.offset_top = -2.0
	_daily_dot.offset_right = 2.0
	_daily_dot.offset_bottom = 18.0
	_daily_dot.draw.connect(func() -> void:
		var pulse: float = 0.85 if (QA != null and QA.active) else (0.7 + 0.3 * sin(_pulse_t * 5.0))
		var dc: Vector2 = _daily_dot.size * 0.5
		_daily_dot.draw_circle(dc, 7.5 * pulse, Color(0.94, 0.27, 0.27, 0.38))
		_daily_dot.draw_circle(dc, 5.2, Color("#EF4444"))
		_daily_dot.draw_arc(dc, 5.2, 0.0, TAU, 14, Color("#FEF08A"), 1.5, true)
	)
	_daily_btn.add_child(_daily_dot)

	var star_pill: PanelContainer = PanelContainer.new()
	star_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	star_pill.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#1A1330"), Color("#FACC15"), Color("#0B0816"), 2, 10, 12, 5))
	hdr_hb.add_child(star_pill)

	var star_hb: HBoxContainer = HBoxContainer.new()
	star_hb.add_theme_constant_override("separation", 6)
	star_pill.add_child(star_hb)

	var star_icon: Control = Control.new()
	star_icon.custom_minimum_size = Vector2(18.0, 18.0)
	star_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	star_icon.draw.connect(func() -> void:
		_draw_star_poly(star_icon, star_icon.size * 0.5, 8.5, true)
	)
	star_hb.add_child(star_icon)

	_header_stars_lbl = Label.new()
	_header_stars_lbl.text = "0 / 30 ★"
	_header_stars_lbl.add_theme_font_size_override("font_size", 15)
	_header_stars_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
	star_hb.add_child(_header_stars_lbl)

	# Body Split: Winding Map (Left) + Stage Detail Panel (Right)
	var body_margin: MarginContainer = MarginContainer.new()
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_margin.add_theme_constant_override("margin_left", 12)
	body_margin.add_theme_constant_override("margin_right", 12)
	body_margin.add_theme_constant_override("margin_bottom", 10)
	main_vb.add_child(body_margin)

	var body_hb: HBoxContainer = HBoxContainer.new()
	body_hb.add_theme_constant_override("separation", 10)
	body_margin.add_child(body_hb)

	# Left: Map Frame
	var map_frame: PanelContainer = PanelContainer.new()
	map_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.size_flags_stretch_ratio = 1.55
	map_frame.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#121728"), Color("#C89B3C"), Color("#070912"), 3, 12, 4, 4))
	body_hb.add_child(map_frame)

	_map_scroll = ScrollContainer.new()
	_map_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.add_child(_map_scroll)

	_map_canvas = Control.new()
	_map_canvas.custom_minimum_size = Vector2(720.0, 560.0)
	_map_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_canvas.draw.connect(_draw_map_canvas)
	_map_canvas.resized.connect(_layout_map_nodes)
	_map_scroll.add_child(_map_canvas)

	_build_map_nodes()

	# Right: Stage Detail Panel
	_detail_panel = PanelContainer.new()
	_detail_panel.custom_minimum_size = Vector2(360.0, 0.0)
	_detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_panel.size_flags_stretch_ratio = 1.0
	_detail_panel.add_theme_stylebox_override("panel", ThemeFactory.violet_modal_style())
	body_hb.add_child(_detail_panel)

	_detail_scroll = ScrollContainer.new()
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_panel.add_child(_detail_scroll)

	var det_vb: VBoxContainer = VBoxContainer.new()
	det_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	det_vb.add_theme_constant_override("separation", 6)
	_detail_scroll.add_child(det_vb)

	# Mode Tabs: THƯỜNG | ☠ ÁC MỘNG
	var mode_hb: HBoxContainer = HBoxContainer.new()
	mode_hb.add_theme_constant_override("separation", 8)
	det_vb.add_child(mode_hb)

	_tab_normal_btn = CcBevelButton.new("THƯỜNG", "amber", 8.0)
	_tab_normal_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_normal_btn.custom_minimum_size = Vector2(0.0, 34.0)
	_tab_normal_btn.add_theme_font_size_override("font_size", 13)
	_tab_normal_btn.pressed.connect(func() -> void: set_mode("normal"))
	mode_hb.add_child(_tab_normal_btn)

	_tab_nightmare_btn = CcBevelButton.new("☠ ÁC MỘNG", "purple", 8.0)
	_tab_nightmare_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_nightmare_btn.custom_minimum_size = Vector2(0.0, 34.0)
	_tab_nightmare_btn.add_theme_font_size_override("font_size", 13)
	_tab_nightmare_btn.pressed.connect(func() -> void: set_mode("nightmare"))
	mode_hb.add_child(_tab_nightmare_btn)

	_det_nm_lock_lbl = Label.new()
	_det_nm_lock_lbl.text = "🔒 Hoàn thành chế độ Thường để mở"
	_det_nm_lock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_det_nm_lock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_det_nm_lock_lbl.add_theme_font_size_override("font_size", 12)
	_det_nm_lock_lbl.add_theme_color_override("font_color", Color("#FCA5A5"))
	_det_nm_lock_lbl.visible = false
	det_vb.add_child(_det_nm_lock_lbl)

	# Detail Top: Boss Portrait + Name + Difficulty
	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 10)
	det_vb.add_child(top_hb)

	_det_portrait_frame = PanelContainer.new()
	_det_portrait_frame.custom_minimum_size = Vector2(84.0, 102.0)
	_det_portrait_frame.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#120E22"), Color("#FACC15"), Color("#07050F"), 3, 10, 4, 4))
	top_hb.add_child(_det_portrait_frame)

	_det_portrait = TextureRect.new()
	_det_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_det_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_det_portrait_frame.add_child(_det_portrait)

	var meta_vb: VBoxContainer = VBoxContainer.new()
	meta_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	meta_vb.add_theme_constant_override("separation", 3)
	top_hb.add_child(meta_vb)

	_det_chapter_lbl = Label.new()
	_det_chapter_lbl.add_theme_font_size_override("font_size", 11)
	_det_chapter_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
	meta_vb.add_child(_det_chapter_lbl)

	_det_stage_lbl = Label.new()
	_det_stage_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_det_stage_lbl.add_theme_font_size_override("font_size", 16)
	_det_stage_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
	meta_vb.add_child(_det_stage_lbl)

	_det_boss_lbl = Label.new()
	_det_boss_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_det_boss_lbl.add_theme_font_size_override("font_size", 13)
	_det_boss_lbl.add_theme_color_override("font_color", Color("#E2E8F0"))
	meta_vb.add_child(_det_boss_lbl)

	var tag_hb: HBoxContainer = HBoxContainer.new()
	tag_hb.add_theme_constant_override("separation", 6)
	meta_vb.add_child(tag_hb)

	_det_diff_pill = PanelContainer.new()
	_det_diff_pill.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#1E1B2E"), Color("#38BDF8")))
	tag_hb.add_child(_det_diff_pill)
	_det_diff_lbl = Label.new()
	_det_diff_lbl.add_theme_font_size_override("font_size", 11)
	_det_diff_pill.add_child(_det_diff_lbl)

	_det_stars_lbl = Label.new()
	_det_stars_lbl.add_theme_font_size_override("font_size", 13)
	_det_stars_lbl.add_theme_color_override("font_color", Color("#FACC15"))
	tag_hb.add_child(_det_stars_lbl)

	_det_mult_lbl = Label.new()
	_det_mult_lbl.add_theme_font_size_override("font_size", 11)
	_det_mult_lbl.add_theme_color_override("font_color", Color("#FCA5A5"))
	meta_vb.add_child(_det_mult_lbl)

	# Enemy Deck Preview
	var deck_hdr: Label = Label.new()
	deck_hdr.text = "ĐỘI HÌNH ĐỊCH"
	deck_hdr.add_theme_font_size_override("font_size", 12)
	deck_hdr.add_theme_color_override("font_color", Color("#CBD5E1"))
	det_vb.add_child(deck_hdr)

	var deck_box: PanelContainer = PanelContainer.new()
	deck_box.add_theme_stylebox_override("panel", ThemeFactory.inset_box_style())
	det_vb.add_child(deck_box)

	_det_deck_flow = HFlowContainer.new()
	_det_deck_flow.add_theme_constant_override("h_separation", 6)
	_det_deck_flow.add_theme_constant_override("v_separation", 6)
	deck_box.add_child(_det_deck_flow)

	# Boss Phases
	var ph_hdr: Label = Label.new()
	ph_hdr.text = "GIAI ĐOẠN BOSS"
	ph_hdr.add_theme_font_size_override("font_size", 12)
	ph_hdr.add_theme_color_override("font_color", Color("#FDBA74"))
	det_vb.add_child(ph_hdr)

	var ph_box: PanelContainer = PanelContainer.new()
	ph_box.add_theme_stylebox_override("panel", ThemeFactory.inset_box_style())
	det_vb.add_child(ph_box)

	_det_phases_vb = VBoxContainer.new()
	_det_phases_vb.add_theme_constant_override("separation", 3)
	ph_box.add_child(_det_phases_vb)

	# Rewards Preview
	var rwd_hdr: Label = Label.new()
	rwd_hdr.text = "PHẦN THƯỞNG"
	rwd_hdr.add_theme_font_size_override("font_size", 12)
	rwd_hdr.add_theme_color_override("font_color", Color("#FEF08A"))
	det_vb.add_child(rwd_hdr)

	var rwd_box: PanelContainer = PanelContainer.new()
	rwd_box.add_theme_stylebox_override("panel", ThemeFactory.stat_row_style())
	det_vb.add_child(rwd_box)

	var rwd_vb: VBoxContainer = VBoxContainer.new()
	rwd_vb.add_theme_constant_override("separation", 3)
	rwd_box.add_child(rwd_vb)

	_det_rwd_first_lbl = Label.new()
	_det_rwd_first_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_det_rwd_first_lbl.add_theme_font_size_override("font_size", 12)
	_det_rwd_first_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
	rwd_vb.add_child(_det_rwd_first_lbl)

	_det_rwd_repeat_lbl = Label.new()
	_det_rwd_repeat_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_det_rwd_repeat_lbl.add_theme_font_size_override("font_size", 11)
	_det_rwd_repeat_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
	rwd_vb.add_child(_det_rwd_repeat_lbl)

	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	det_vb.add_child(spacer)

	_det_play_btn = CcBevelButton.new("XUẤT TRẬN", "green", 14.0)
	_det_play_btn.custom_minimum_size = Vector2(0.0, 52.0)
	_det_play_btn.add_theme_font_size_override("font_size", 20)
	_det_play_btn.pressed.connect(_on_play_pressed)
	det_vb.add_child(_det_play_btn)


func _build_map_nodes() -> void:
	_node_ctrls.clear()
	_node_buttons.clear()
	for i: int in range(_stages.size()):
		var st: Dictionary = _stages[i]
		var is_major: bool = bool(st.get("isMajorBoss", false))
		var node_sz: Vector2 = Vector2(88.0, 108.0) if is_major else Vector2(66.0, 82.0)

		var holder: Control = Control.new()
		holder.custom_minimum_size = node_sz
		holder.size = node_sz
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var idx_cap: int = i
		holder.draw.connect(func() -> void:
			_draw_stage_node(holder, idx_cap)
		)
		_map_canvas.add_child(holder)
		_node_ctrls.append(holder)

		if is_major:
			var boss_id: String = str(st.get("bossHero", ""))
			var portrait_clip: PanelContainer = PanelContainer.new()
			portrait_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			portrait_clip.position = Vector2(18.0, 14.0)
			portrait_clip.size = Vector2(52.0, 52.0)
			portrait_clip.add_theme_stylebox_override("panel", ThemeFactory._flat(Color("#120D1F"), Color("#FACC15"), 2, 26, 2, 2))
			holder.add_child(portrait_clip)

			var b_tex: TextureRect = TextureRect.new()
			b_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			b_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			b_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if Portraits != null and boss_id != "":
				b_tex.texture = Portraits.get_portrait(boss_id)
				_register_portrait_watch(boss_id, b_tex)
			portrait_clip.add_child(b_tex)
			holder.set_meta("boss_tex", b_tex)
			holder.set_meta("boss_clip", portrait_clip)

			var badge_ov: Control = Control.new()
			badge_ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
			badge_ov.size = node_sz
			badge_ov.draw.connect(func() -> void:
				var f_b: Font = ThemeFactory.font_bold()
				if f_b != null:
					var cx_b: float = node_sz.x * 0.5
					var badge_r: Rect2 = Rect2(cx_b - 19.0, 58.0, 38.0, 16.0)
					badge_ov.draw_rect(badge_r, Color("#09070FF2"))
					badge_ov.draw_rect(badge_r, Color("#FACC15"), false, 1.4)
					badge_ov.draw_string(f_b, badge_r.position + Vector2(0.0, 12.5), "Ải %d" % (idx_cap + 1), HORIZONTAL_ALIGNMENT_CENTER, badge_r.size.x, 10, Color("#FEF08A"))
				var nclr: Array = _progress.get("nightmareCleared", []) as Array
				if idx_cap < nclr.size() and bool(nclr[idx_cap]):
					_draw_skull_pip(badge_ov, Vector2(node_sz.x * 0.5 + 29.0, 22.0), 10.0)
			)
			holder.add_child(badge_ov)
			holder.set_meta("badge_ov", badge_ov)

		var hit: Button = Button.new()
		hit.flat = true
		for st_name: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			hit.add_theme_stylebox_override(st_name, StyleBoxEmpty.new())
		hit.position = Vector2.ZERO
		hit.size = node_sz
		hit.pressed.connect(func() -> void:
			if AudioBus != null:
				AudioBus.play_sfx("res://assets/audio/sfx/ui_click.wav", 0.05, -5.0)
			select_stage(idx_cap)
		)
		holder.add_child(hit)
		_node_buttons.append(hit)


func _on_viewport_resized() -> void:
	if not is_inside_tree():
		return
	var vp_sz: Vector2 = size
	if vp_sz.x < 100.0:
		vp_sz = get_viewport_rect().size
	var is_compact: bool = vp_sz.x < 980.0 or vp_sz.y < 520.0
	if _detail_panel != null:
		_detail_panel.custom_minimum_size = Vector2(290.0 if is_compact else 368.0, 0.0)
	if _map_canvas != null and _map_scroll != null:
		var target_w: float = maxf(680.0, _map_scroll.size.x - 8.0)
		var target_h: float = maxf(470.0 if is_compact else 540.0, _map_scroll.size.y - 8.0)
		_map_canvas.custom_minimum_size = Vector2(target_w, target_h)
		_map_canvas.size = _map_canvas.custom_minimum_size
		_layout_map_nodes()
	if _daily_panel != null and is_instance_valid(_daily_panel):
		_daily_panel.custom_minimum_size = Vector2(610.0, 326.0) if is_compact else Vector2(680.0, 404.0)


func _layout_map_nodes() -> void:
	if _map_canvas == null:
		return
	var s: Vector2 = _map_canvas.size
	if s.x < 100.0:
		s = _map_canvas.custom_minimum_size
	for i: int in range(mini(_node_ctrls.size(), MAP_COORDS.size())):
		var pt: Vector2 = Vector2(MAP_COORDS[i].x * s.x, MAP_COORDS[i].y * s.y)
		var n: Control = _node_ctrls[i]
		n.position = pt - Vector2(n.size.x * 0.5, n.size.y * 0.44)
	_map_canvas.queue_redraw()


func _draw_map_canvas() -> void:
	if _map_canvas == null:
		return
	var s: Vector2 = _map_canvas.size
	if s.x <= 10.0 or s.y <= 10.0:
		return

	var camp_gfx: Dictionary = {}
	if GameData != null:
		camp_gfx = GameData.presentation().get("campaign", {}) as Dictionary
	var c1_tint: Color = Color(str(camp_gfx.get("chapter1Tint", "#133429")))
	var c2_tint: Color = Color(str(camp_gfx.get("chapter2Tint", "#170B24")))
	var ley_speed: float = float(camp_gfx.get("leyLineSpeed", 1.2))
	var is_qa: bool = (QA != null and QA.active)
	var t_anim: float = 0.0 if is_qa else _pulse_t

	var split_y: float = s.y * 0.48
	# Chapter 1: Whispering Forest biome backdrop + 4 organic topographic contour plateaus + pine/moss clusters + misty ridges + fireflies
	CcDraw.draw_grad_poly(
		_map_canvas,
		PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0.0), Vector2(s.x, split_y), Vector2(0.0, split_y)]),
		c1_tint,
		c1_tint.darkened(0.28),
	)
	_draw_ch1_topography_and_pines(s, split_y, c1_tint)

	var ridge_back: PackedVector2Array = PackedVector2Array([Vector2(0.0, split_y - 12.0)])
	var ridge_front: PackedVector2Array = PackedVector2Array([Vector2(0.0, split_y - 10.0)])
	var ridge_steps: int = 18
	for r_i: int in range(ridge_steps + 1):
		var rx: float = (float(r_i) / float(ridge_steps)) * s.x
		var peak_b: float = 42.0 + 24.0 * absf(sin(float(r_i) * 1.35 + 0.5))
		var peak_f: float = 24.0 + 18.0 * absf(cos(float(r_i) * 1.9 + 1.1))
		ridge_back.append(Vector2(rx, split_y - peak_b))
		ridge_front.append(Vector2(rx, split_y - peak_f))
	ridge_back.append(Vector2(s.x, split_y - 12.0))
	ridge_front.append(Vector2(s.x, split_y - 10.0))
	_map_canvas.draw_colored_polygon(ridge_back, Color(c1_tint.lightened(0.12).r, c1_tint.lightened(0.12).g, c1_tint.lightened(0.12).b, 0.55))
	_map_canvas.draw_colored_polygon(ridge_front, Color(c1_tint.darkened(0.24).r, c1_tint.darkened(0.24).g, c1_tint.darkened(0.24).b, 0.72))

	for ff_i: int in range(14):
		var fx_base: float = (0.06 + float((ff_i * 73) % 88) * 0.01) * s.x
		var fy_base: float = (0.08 + float((ff_i * 41) % 32) * 0.01) * s.y
		var fx: float = fx_base + sin(t_anim * (0.9 + float(ff_i % 3) * 0.25) + float(ff_i) * 1.7) * 12.0
		var fy: float = fy_base + cos(t_anim * (0.7 + float(ff_i % 4) * 0.2) + float(ff_i) * 2.1) * 7.0
		var ff_a: float = 0.55 + 0.40 * sin(t_anim * 2.4 + float(ff_i) * 1.3)
		var ff_col: Color = Color("#86EFAC") if ff_i % 2 == 0 else Color("#FEF08A")
		_map_canvas.draw_circle(Vector2(fx, fy), 6.0, Color(ff_col.r, ff_col.g, ff_col.b, 0.20 * ff_a))
		_map_canvas.draw_circle(Vector2(fx, fy), 2.3, Color(ff_col.r, ff_col.g, ff_col.b, 0.85 * ff_a))

	# Chapter 2: Void Fortress biome backdrop + 4 fractured obsidian tectonic shelves + amethyst crystal clusters + spires + void embers
	CcDraw.draw_grad_poly(
		_map_canvas,
		PackedVector2Array([Vector2(0.0, split_y), Vector2(s.x, split_y), s, Vector2(0.0, s.y)]),
		c2_tint,
		c2_tint.darkened(0.32),
	)
	_draw_ch2_shelves_and_crystals(s, split_y, c2_tint)

	var spire_pts: PackedVector2Array = PackedVector2Array([Vector2(0.0, s.y)])
	var spire_steps: int = 16
	for sp_i: int in range(spire_steps + 1):
		var sx_p: float = (float(sp_i) / float(spire_steps)) * s.x
		var sp_h: float = (58.0 if sp_i % 2 == 1 else 18.0) + 16.0 * sin(float(sp_i) * 1.4)
		spire_pts.append(Vector2(sx_p, s.y - sp_h))
	spire_pts.append(Vector2(s.x, s.y))
	_map_canvas.draw_colored_polygon(spire_pts, c2_tint.darkened(0.48))
	_map_canvas.draw_polyline(spire_pts, Color(0.58, 0.20, 0.92, 0.22), 1.6, true)

	for r_idx: int in range(3):
		var rx0: float = s.x * (0.20 + float(r_idx) * 0.29)
		var ry0: float = split_y + s.y * (0.13 + float(r_idx % 2) * 0.22)
		var rift: PackedVector2Array = PackedVector2Array([
			Vector2(rx0 - 26.0, ry0 + 18.0),
			Vector2(rx0 - 6.0, ry0 + 4.0),
			Vector2(rx0 + 10.0, ry0 + 10.0),
			Vector2(rx0 + 34.0, ry0 - 12.0),
		])
		_map_canvas.draw_polyline(rift, Color(0.58, 0.20, 0.92, 0.32), 6.0, true)
		_map_canvas.draw_polyline(rift, Color(0.75, 0.52, 0.99, 0.72), 1.8, true)

	for ve_i: int in range(10):
		var vx_base: float = (0.08 + float((ve_i * 67) % 86) * 0.01) * s.x
		var vy_base: float = split_y + (0.09 + float((ve_i * 37) % 36) * 0.01) * s.y
		var vx: float = vx_base + sin(t_anim * 1.3 + float(ve_i) * 1.9) * 8.0
		var vy: float = vy_base - fposmod(t_anim * 14.0 + float(ve_i) * 7.0, 22.0)
		var ve_col: Color = Color("#C084FC") if ve_i % 2 == 0 else Color("#F43F5E")
		_map_canvas.draw_circle(Vector2(vx, vy), 5.0, Color(ve_col.r, ve_col.g, ve_col.b, 0.22))
		_map_canvas.draw_circle(Vector2(vx, vy), 2.0, Color(ve_col.r, ve_col.g, ve_col.b, 0.80))

	# Major Boss Landmark Silhouettes behind Stage 5 (World-Tree) and Stage 10 (Void Citadel + 6-arm Portal Vortex)
	if MAP_COORDS.size() >= 5:
		var p_stage5: Vector2 = Vector2(MAP_COORDS[4].x * s.x, MAP_COORDS[4].y * s.y)
		_draw_world_tree_landmark(p_stage5, s, split_y - 14.0, t_anim)
	if MAP_COORDS.size() >= 10:
		var p_stage10: Vector2 = Vector2(MAP_COORDS[9].x * s.x, MAP_COORDS[9].y * s.y)
		_draw_void_citadel_landmark(p_stage10, s, split_y, t_anim)

	# 26px-Wide Glowing Aether River / Rift Chasm separating Whispering Forest & Void Fortress
	_draw_aether_river_chasm(s, split_y, t_anim)

	# Precompute all 9 quadratic Bezier path curves
	var path_curves: Array[PackedVector2Array] = []
	var path_ctrls: Array[Vector2] = []
	for i: int in range(MAP_COORDS.size() - 1):
		var p0: Vector2 = Vector2(MAP_COORDS[i].x * s.x, MAP_COORDS[i].y * s.y)
		var p1: Vector2 = Vector2(MAP_COORDS[i + 1].x * s.x, MAP_COORDS[i + 1].y * s.y)
		var mid: Vector2 = (p0 + p1) * 0.5
		var perp: Vector2 = Vector2(-(p1.y - p0.y), p1.x - p0.x).normalized()
		var ctrl: Vector2 = mid + perp * (24.0 if i % 2 == 0 else -24.0)
		var pts: PackedVector2Array = PackedVector2Array()
		for step: int in range(17):
			var t: float = float(step) / 16.0
			pts.append(p0.lerp(ctrl, t).lerp(ctrl.lerp(p1, t), t))
		path_curves.append(pts)
		path_ctrls.append(ctrl)

	# Cobbled Forest Roads (Ch.1: i=0..3) & Forged Obsidian Causeways (Ch.2: i=4..8) under all 9 Ley-Line paths
	for i: int in range(path_curves.size()):
		if i < 4:
			_draw_cobbled_forest_road(path_curves[i])
		else:
			_draw_obsidian_causeway(path_curves[i])

	# Ancient Stone & Runic Causeway Bridge crossing the 26px Aether River between Stage 5 and Stage 6
	if path_curves.size() > 4:
		_draw_aether_causeway_bridge(path_curves[4], s, split_y, t_anim)

	var camp_cfg: Dictionary = (GameData.meta().get("campaign", {}) as Dictionary) if GameData != null else {}
	var raw_ch_titles: Variant = camp_cfg.get("chapterTitles", ["CHƯƠNG 1 · RỪNG THÌ THẦM", "CHƯƠNG 2 · PHÁO ĐÀI HƯ KHÔNG"])
	var ch_titles_arr: Array = (raw_ch_titles as Array) if raw_ch_titles is Array else []
	var ch1_title: String = str(ch_titles_arr[0]) if (ch_titles_arr.size() > 0 and str(ch_titles_arr[0]).strip_edges() != "") else "CHƯƠNG 1 · RỪNG THÌ THẦM"
	var ch2_title: String = str(ch_titles_arr[1]) if (ch_titles_arr.size() > 1 and str(ch_titles_arr[1]).strip_edges() != "") else "CHƯƠNG 2 · PHÁO ĐÀI HƯ KHÔNG"

	var f_bold: Font = ThemeFactory.font_bold()
	if f_bold != null:
		_draw_chapter_tag(Vector2(16.0, 12.0), ch1_title, Color("#22C55E"), f_bold)
		# Generous clearance (~18-22px) below the 26px Aether River's left bank and above Stage 10's Void Citadel
		_draw_chapter_tag(Vector2(16.0, split_y + 22.0), ch2_title, Color("#A855F7"), f_bold)

	var unlocked: int = int(_progress.get("unlocked", 1))
	for i: int in range(path_curves.size()):
		var pts: PackedVector2Array = path_curves[i]
		var p0: Vector2 = pts[0]
		var p1: Vector2 = pts[pts.size() - 1]
		var ctrl: Vector2 = path_ctrls[i]

		var seg_unlocked: bool = (i + 1) < unlocked
		_map_canvas.draw_polyline(pts, Color("#09070F"), 14.0, true)
		_map_canvas.draw_polyline(pts, Color("#B4842C") if seg_unlocked else Color("#333B4F"), 9.0, true)
		if seg_unlocked:
			_map_canvas.draw_polyline(pts, Color("#FEF08A"), 3.0, true)
			# Flowing Ley-Line Energy Orbs along unlocked path segments
			var orb_ts: Array[float] = []
			if is_qa:
				orb_ts = [0.35, 0.72]
			else:
				orb_ts = [
					fposmod(t_anim * 0.28 * ley_speed + float(i) * 0.17, 1.0),
					fposmod(t_anim * 0.28 * ley_speed + float(i) * 0.17 + 0.34, 1.0),
					fposmod(t_anim * 0.28 * ley_speed + float(i) * 0.17 + 0.68, 1.0),
				]
			for ot: float in orb_ts:
				var op: Vector2 = p0.lerp(ctrl, ot).lerp(ctrl.lerp(p1, ot), ot)
				_map_canvas.draw_circle(op, 6.8, Color(0.96, 0.62, 0.04, 0.42))
				_map_canvas.draw_circle(op, 3.2, Color("#FEF9C3"))


func _river_center_y(u: float, split_y: float, t_anim: float) -> float:
	# Gently bends higher on the left half so the CHƯƠNG 2 banner below has generous breathing room
	var left_lift: float = -8.0 * (1.0 - smoothstep(0.18, 0.62, u))
	return split_y - 2.0 + left_lift + sin(u * TAU * 2.0 + t_anim * 1.1) * 4.5


func _draw_ch1_topography_and_pines(s: Vector2, split_y: float, c1_tint: Color) -> void:
	# 4 Organic Topographic Elevation Contour Plateaus in Whispering Forest
	var specs: Array[Array] = [
		[Vector2(0.14, 0.25), Vector2(0.11, 0.11), 0.4],
		[Vector2(0.36, 0.20), Vector2(0.13, 0.10), 1.3],
		[Vector2(0.57, 0.28), Vector2(0.12, 0.11), 2.1],
		[Vector2(0.78, 0.22), Vector2(0.13, 0.12), 3.0],
	]
	var contour_rim: Color = Color(0.36, 0.84, 0.60, 0.20)
	for sp: Array in specs:
		var uv_c: Vector2 = sp[0] as Vector2
		var uv_r: Vector2 = sp[1] as Vector2
		var ph: float = float(sp[2])
		var center: Vector2 = Vector2(uv_c.x * s.x, uv_c.y * s.y)
		var rx: float = uv_r.x * s.x
		var ry: float = uv_r.y * s.y
		for tier_i: int in range(2):
			var sc: float = 1.0 if tier_i == 0 else 0.64
			var poly: PackedVector2Array = PackedVector2Array()
			for k: int in range(18):
				var a: float = float(k) * (TAU / 18.0)
				var wob: float = 1.0 + 0.13 * sin(a * 3.0 + ph) + 0.08 * cos(a * 2.0 - ph)
				var pt: Vector2 = center + Vector2(cos(a) * rx, sin(a) * ry) * (sc * wob)
				pt.y = clampf(pt.y, 10.0, split_y - 22.0)
				poly.append(pt)
			_map_canvas.draw_colored_polygon(CcDraw.shift_poly(poly, Vector2(0.0, 4.0)), Color(0.02, 0.08, 0.06, 0.36))
			var fill_c: Color = c1_tint.lightened(0.08 if tier_i == 0 else 0.15)
			_map_canvas.draw_colored_polygon(poly, Color(fill_c.r, fill_c.g, fill_c.b, 0.62))
			_map_canvas.draw_polyline(CcDraw.close_polyline(poly), contour_rim, 1.3, true)

	# Stylized Pine & Bioluminescent Moss Clusters clear of stage medallions
	var pine_uvs: Array[Vector2] = [
		Vector2(0.05, 0.15),
		Vector2(0.20, 0.12),
		Vector2(0.22, 0.36),
		Vector2(0.38, 0.37),
		Vector2(0.56, 0.12),
		Vector2(0.73, 0.35),
		Vector2(0.93, 0.16),
		Vector2(0.94, 0.37),
	]
	for pi: int in range(pine_uvs.size()):
		var pc: Vector2 = Vector2(pine_uvs[pi].x * s.x, minf(split_y - 26.0, pine_uvs[pi].y * s.y))
		# Moss cushion base
		_map_canvas.draw_circle(pc + Vector2(0.0, 5.0), 10.5, Color(0.04, 0.14, 0.10, 0.55))
		_map_canvas.draw_circle(pc + Vector2(-5.0, 4.0), 6.2, Color("#155E45"))
		_map_canvas.draw_circle(pc + Vector2(6.0, 4.5), 5.4, Color("#1E7A58"))
		_map_canvas.draw_circle(pc + Vector2(5.5, 3.5), 2.0, Color(0.53, 0.94, 0.67, 0.65))
		# Twin miniature layered pine trees
		for t_off: Vector2 in [Vector2(-3.5, 2.0), Vector2(4.5, 4.0)]:
			var tb: Vector2 = pc + t_off
			var h_scale: float = 1.0 if t_off.x < 0.0 else 0.82
			var low_tri: PackedVector2Array = PackedVector2Array([
				tb + Vector2(-8.0, 0.0) * h_scale,
				tb + Vector2(0.0, -14.0) * h_scale,
				tb + Vector2(8.0, 0.0) * h_scale,
			])
			var top_tri: PackedVector2Array = PackedVector2Array([
				tb + Vector2(-6.2, -7.0) * h_scale,
				tb + Vector2(0.0, -21.0) * h_scale,
				tb + Vector2(6.2, -7.0) * h_scale,
			])
			CcDraw.draw_grad_poly(_map_canvas, low_tri, Color("#1B6B50"), Color("#08261B"))
			CcDraw.draw_grad_poly(_map_canvas, top_tri, Color("#34D399"), Color("#0F4A36"))


func _draw_ch2_shelves_and_crystals(s: Vector2, split_y: float, c2_tint: Color) -> void:
	# 4 Fractured Obsidian Tectonic Shelves in Void Fortress
	var min_shelf_y: float = split_y + 56.0
	var shelf_specs: Array[Array] = [
		[Vector2(0.84, 0.69), Vector2(0.12, 0.10), 0.3],
		[Vector2(0.64, 0.78), Vector2(0.13, 0.11), 1.1],
		[Vector2(0.47, 0.66), Vector2(0.12, 0.10), 2.0],
		[Vector2(0.27, 0.78), Vector2(0.13, 0.11), 2.8],
	]
	var shelf_rim: Color = Color(0.72, 0.38, 0.98, 0.26)
	for sh_s: Array in shelf_specs:
		var uv_c: Vector2 = sh_s[0] as Vector2
		var uv_r: Vector2 = sh_s[1] as Vector2
		var ph: float = float(sh_s[2])
		var center: Vector2 = Vector2(uv_c.x * s.x, uv_c.y * s.y)
		var rx: float = uv_r.x * s.x
		var ry: float = uv_r.y * s.y
		var shelf_pts: PackedVector2Array = PackedVector2Array()
		for k: int in range(9):
			var a: float = float(k) * (TAU / 9.0) + ph * 0.25
			var jag: float = 0.84 + 0.24 * absf(cos(float(k) * 2.1 + ph))
			var pt: Vector2 = center + Vector2(cos(a) * rx, sin(a) * ry) * jag
			var top_guard: float = min_shelf_y if pt.x < s.x * 0.50 else (split_y + 24.0)
			pt.y = clampf(pt.y, top_guard, s.y - 14.0)
			shelf_pts.append(pt)
		# Extruded dark basalt cliff wall + flat obsidian shelf top
		_map_canvas.draw_colored_polygon(CcDraw.shift_poly(shelf_pts, Vector2(0.0, 9.0)), c2_tint.darkened(0.55))
		var top_c: Color = c2_tint.lightened(0.09)
		CcDraw.draw_grad_poly(_map_canvas, shelf_pts, top_c, c2_tint.darkened(0.16))
		_map_canvas.draw_polyline(CcDraw.close_polyline(shelf_pts), shelf_rim, 1.5, true)

	# Faceted Amethyst Crystal Clusters jutting from tectonic shelves
	var cry_uvs: Array[Vector2] = [
		Vector2(0.93, 0.60),
		Vector2(0.92, 0.82),
		Vector2(0.75, 0.86),
		Vector2(0.56, 0.86),
		Vector2(0.57, 0.58),
		Vector2(0.38, 0.87),
		Vector2(0.06, 0.86),
	]
	for ci: int in range(cry_uvs.size()):
		var cc: Vector2 = Vector2(cry_uvs[ci].x * s.x, maxf(min_shelf_y + 8.0, cry_uvs[ci].y * s.y))
		_map_canvas.draw_circle(cc, 11.0, Color(0.66, 0.24, 0.96, 0.18))
		var shards: Array[Array] = [
			[Vector2(-4.5, 2.0), -0.34, 13.0, Color("#C084FC")],
			[Vector2(4.5, 2.5), 0.36, 11.5, Color("#A855F7")],
			[Vector2(0.0, 1.0), 0.04, 17.0, Color("#E879F9")],
		]
		for sh_item: Array in shards:
			var base_p: Vector2 = cc + (sh_item[0] as Vector2)
			var tilt_a: float = float(sh_item[1])
			var len_h: float = float(sh_item[2])
			var c_col: Color = sh_item[3] as Color
			var up_v: Vector2 = Vector2(sin(tilt_a), -cos(tilt_a))
			var rt_v: Vector2 = Vector2(cos(tilt_a), sin(tilt_a))
			var sp_poly: PackedVector2Array = PackedVector2Array([
				base_p - rt_v * 3.4,
				base_p - rt_v * 2.4 + up_v * (len_h * 0.68),
				base_p + up_v * len_h,
				base_p + rt_v * 2.4 + up_v * (len_h * 0.68),
				base_p + rt_v * 3.4,
			])
			CcDraw.draw_grad_poly(_map_canvas, sp_poly, c_col.lightened(0.32), Color("#4C1D95"))
			_map_canvas.draw_line(base_p, base_p + up_v * len_h, Color(1.0, 0.92, 1.0, 0.55), 1.1, true)
			_map_canvas.draw_polyline(CcDraw.close_polyline(sp_poly), Color("#09070F"), 1.1, true)


func _draw_aether_river_chasm(s: Vector2, split_y: float, t_anim: float) -> void:
	# 26px-Wide Glowing Aether River / Rift Chasm between Chapters 1 and 2
	var segs: int = 24
	var half_w: float = 13.0
	var top_bank: PackedVector2Array = PackedVector2Array()
	var bot_bank: PackedVector2Array = PackedVector2Array()
	var mid_line: PackedVector2Array = PackedVector2Array()
	var stream_a: PackedVector2Array = PackedVector2Array()
	var stream_b: PackedVector2Array = PackedVector2Array()

	for i: int in range(segs + 1):
		var u: float = float(i) / float(segs)
		var x: float = u * s.x
		var cy: float = _river_center_y(u, split_y, t_anim)
		top_bank.append(Vector2(x, cy - half_w))
		bot_bank.append(Vector2(x, cy + half_w))
		mid_line.append(Vector2(x, cy))
		stream_a.append(Vector2(x, cy - 4.5 + sin(u * TAU * 3.0 - t_anim * 2.2) * 2.4))
		stream_b.append(Vector2(x, cy + 4.5 + cos(u * TAU * 2.5 + t_anim * 1.9) * 2.4))

	# Rocky chasm shadow & glowing Aether water quads (exact 26px width)
	for i: int in range(segs):
		var gorge_q: PackedVector2Array = PackedVector2Array([
			top_bank[i] + Vector2(0.0, -3.5),
			top_bank[i + 1] + Vector2(0.0, -3.5),
			bot_bank[i + 1] + Vector2(0.0, 3.5),
			bot_bank[i] + Vector2(0.0, 3.5),
		])
		_map_canvas.draw_colored_polygon(gorge_q, Color(0.03, 0.02, 0.07, 0.86))

		var water_top_q: PackedVector2Array = PackedVector2Array([
			top_bank[i], top_bank[i + 1], mid_line[i + 1], mid_line[i],
		])
		var water_bot_q: PackedVector2Array = PackedVector2Array([
			mid_line[i], mid_line[i + 1], bot_bank[i + 1], bot_bank[i],
		])
		CcDraw.draw_grad_poly(_map_canvas, water_top_q, Color(0.07, 0.42, 0.44, 0.88), Color(0.16, 0.78, 0.92, 0.92))
		CcDraw.draw_grad_poly(_map_canvas, water_bot_q, Color(0.16, 0.78, 0.92, 0.92), Color(0.42, 0.16, 0.68, 0.90))

	# Flowing luminous Aether ley-filaments & chasm cliff rims
	_map_canvas.draw_polyline(mid_line, Color(0.65, 0.95, 0.99, 0.50), 6.5, true)
	_map_canvas.draw_polyline(stream_a, Color(0.78, 0.97, 1.0, 0.72), 2.0, true)
	_map_canvas.draw_polyline(stream_b, Color(0.91, 0.68, 0.99, 0.66), 1.8, true)
	_map_canvas.draw_polyline(top_bank, Color("#061510"), 3.4, true)
	_map_canvas.draw_polyline(top_bank, Color(0.28, 0.85, 0.62, 0.68), 1.5, true)
	_map_canvas.draw_polyline(bot_bank, Color("#090414"), 3.6, true)
	_map_canvas.draw_polyline(bot_bank, Color(0.75, 0.45, 0.98, 0.68), 1.5, true)

	for m_i: int in range(11):
		var mu: float = fposmod(0.05 + float(m_i) * 0.088 + t_anim * 0.04, 0.96)
		var my: float = _river_center_y(mu, split_y, t_anim) + sin(float(m_i) * 2.3) * 5.0
		_map_canvas.draw_circle(Vector2(mu * s.x, my), 3.6, Color(0.65, 0.95, 0.99, 0.30))
		_map_canvas.draw_circle(Vector2(mu * s.x, my), 1.6, Color("#FEF9C3"))


func _draw_cobbled_forest_road(pts: PackedVector2Array) -> void:
	# Cobbled Forest Roadbed beneath Chapter 1 Ley-Lines
	_map_canvas.draw_polyline(pts, Color(0.03, 0.10, 0.07, 0.85), 25.0, true)
	_map_canvas.draw_polyline(pts, Color("#3E4C43"), 19.5, true)
	for k: int in range(1, pts.size() - 1):
		var tang: Vector2 = (pts[k + 1] - pts[k - 1]).normalized()
		var nrm: Vector2 = Vector2(-tang.y, tang.x)
		var side_f: float = 1.0 if k % 2 == 0 else -1.0
		var cob_c: Vector2 = pts[k] + nrm * (side_f * 6.8)
		_map_canvas.draw_circle(cob_c + Vector2(0.0, 1.0), 3.2, Color("#1D2721"))
		_map_canvas.draw_circle(cob_c, 2.7, Color("#687A6E") if k % 3 != 0 else Color("#526358"))


func _draw_obsidian_causeway(pts: PackedVector2Array) -> void:
	# Forged Obsidian Causeway beneath Chapter 2 Ley-Lines
	_map_canvas.draw_polyline(pts, Color(0.03, 0.01, 0.06, 0.90), 26.0, true)
	_map_canvas.draw_polyline(pts, Color("#58337A"), 21.0, true)
	_map_canvas.draw_polyline(pts, Color("#1E1230"), 17.5, true)
	for k: int in range(1, pts.size() - 1, 2):
		var tang: Vector2 = (pts[k + 1] - pts[k - 1]).normalized()
		var nrm: Vector2 = Vector2(-tang.y, tang.x)
		_map_canvas.draw_line(pts[k] - nrm * 9.5, pts[k] + nrm * 9.5, Color(0.76, 0.48, 0.99, 0.42), 1.6, true)


func _draw_aether_causeway_bridge(curve_pts: PackedVector2Array, s: Vector2, split_y: float, t_anim: float) -> void:
	# Find exact river intersection along the Stage 5 -> Stage 6 path curve
	var bridge_c: Vector2 = Vector2(0.84 * s.x, _river_center_y(0.84, split_y, t_anim))
	var bridge_dir: Vector2 = Vector2(0.05, 1.0).normalized()
	var best_d: float = INF
	for k: int in range(curve_pts.size()):
		var pt: Vector2 = curve_pts[k]
		var ry: float = _river_center_y(clampf(pt.x / maxf(1.0, s.x), 0.0, 1.0), split_y, t_anim)
		var d: float = absf(pt.y - ry)
		if d < best_d:
			best_d = d
			bridge_c = Vector2(pt.x, ry)
			var k0: int = maxi(0, k - 1)
			var k1: int = mini(curve_pts.size() - 1, k + 1)
			if curve_pts[k1].distance_squared_to(curve_pts[k0]) > 0.1:
				bridge_dir = (curve_pts[k1] - curve_pts[k0]).normalized()

	var nrm: Vector2 = Vector2(-bridge_dir.y, bridge_dir.x)
	var half_len: float = 23.0
	var half_wid: float = 17.5

	var deck: PackedVector2Array = PackedVector2Array([
		bridge_c - bridge_dir * half_len - nrm * half_wid,
		bridge_c - bridge_dir * half_len + nrm * half_wid,
		bridge_c + bridge_dir * half_len + nrm * half_wid,
		bridge_c + bridge_dir * half_len - nrm * half_wid,
	])
	# Chasm shadow cast onto Aether River
	_map_canvas.draw_colored_polygon(CcDraw.shift_poly(deck, Vector2(3.0, 5.5)), Color(0.02, 0.01, 0.06, 0.72))
	CcDraw.draw_grad_poly(_map_canvas, deck, Color("#64748B"), Color("#27233A"))
	_map_canvas.draw_polyline(CcDraw.close_polyline(deck), Color("#09070F"), 1.8, true)

	# Transverse carved stone masonry joints across bridge deck
	for si: int in range(-3, 4):
		var sc: Vector2 = bridge_c + bridge_dir * (float(si) * 6.0)
		_map_canvas.draw_line(sc - nrm * (half_wid - 3.5), sc + nrm * (half_wid - 3.5), Color(0.06, 0.05, 0.10, 0.55), 1.4, true)

	# Twin beveled stone parapets + 4 Runic Corner Pylons with glowing Aether crystals
	for side_s: float in [-1.0, 1.0]:
		var rail_off: Vector2 = nrm * (side_s * (half_wid - 2.6))
		var parapet: PackedVector2Array = PackedVector2Array([
			bridge_c - bridge_dir * (half_len + 1.5) + rail_off - nrm * 2.6,
			bridge_c - bridge_dir * (half_len + 1.5) + rail_off + nrm * 2.6,
			bridge_c + bridge_dir * (half_len + 1.5) + rail_off + nrm * 2.6,
			bridge_c + bridge_dir * (half_len + 1.5) + rail_off - nrm * 2.6,
		])
		CcDraw.draw_grad_poly(_map_canvas, parapet, Color("#E2E8F0"), Color("#475569"))
		_map_canvas.draw_polyline(CcDraw.close_polyline(parapet), Color("#09070F"), 1.3, true)

		for end_s: float in [-1.0, 1.0]:
			var pyl_c: Vector2 = bridge_c + bridge_dir * (end_s * (half_len + 0.5)) + rail_off
			_map_canvas.draw_circle(pyl_c + Vector2(0.0, 1.8), 5.2, Color(0, 0, 0, 0.60))
			_map_canvas.draw_circle(pyl_c, 4.8, Color("#334155"))
			_map_canvas.draw_arc(pyl_c, 4.8, 0.0, TAU, 12, Color("#FACC15"), 1.3, true)
			var rune_c: Color = Color("#34D399") if end_s < 0.0 else Color("#E879F9")
			_map_canvas.draw_circle(pyl_c, 2.3, rune_c)
			_map_canvas.draw_circle(pyl_c + Vector2(-0.5, -0.5), 0.9, Color("#FFFBEB"))


func _draw_world_tree_landmark(c: Vector2, canvas_sz: Vector2, split_y: float, t_anim: float) -> void:
	# Ancient Glowing World-Tree Canopy & Gnarled Roots Silhouette behind Stage 5 Boss
	var sway: float = sin(t_anim * 1.1) * 2.2
	var emerald_rim: Color = Color("#34D399")
	var gold_rim: Color = Color("#FDE047")
	_map_canvas.draw_circle(c + Vector2(0.0, -12.0), 98.0, Color(emerald_rim.r, emerald_rim.g, emerald_rim.b, 0.14))
	_map_canvas.draw_circle(c + Vector2(0.0, -16.0), 70.0, Color(gold_rim.r, gold_rim.g, gold_rim.b, 0.14))

	# Spreading gnarled roots anchoring into Whispering Forest ridge
	var root_max_y: float = minf(split_y - 6.0, c.y + 70.0)
	var right_root_lim: float = minf(74.0, canvas_sz.x - c.x - 8.0)
	var root_offsets: Array[Vector2] = [
		Vector2(-74.0, root_max_y - c.y - 6.0),
		Vector2(-46.0, root_max_y - c.y),
		Vector2(0.0, root_max_y - c.y + 3.0),
		Vector2(minf(46.0, right_root_lim * 0.68), root_max_y - c.y),
		Vector2(right_root_lim, root_max_y - c.y - 6.0),
	]
	for ri: int in range(root_offsets.size()):
		var tip: Vector2 = c + root_offsets[ri]
		var base_l: Vector2 = c + Vector2(-20.0 + float(ri) * 7.0, 18.0)
		var base_r: Vector2 = base_l + Vector2(13.0, 0.0)
		var mid_bend: Vector2 = (base_l + tip) * 0.5 + Vector2((float(ri) - 2.0) * 6.5, 6.0)
		var r_poly: PackedVector2Array = PackedVector2Array([base_l, mid_bend + Vector2(-4.0, 0.0), tip, mid_bend + Vector2(5.0, 0.0), base_r])
		CcDraw.draw_grad_poly(_map_canvas, r_poly, Color("#113A2B"), Color("#061711"))
		_map_canvas.draw_polyline(PackedVector2Array([base_l + Vector2(5.0, 2.0), mid_bend, tip]), Color(emerald_rim.r, emerald_rim.g, emerald_rim.b, 0.62), 1.8, true)

	# Monumental ancient heartwood trunk & sweeping upper boughs (±72px)
	var right_lim: float = minf(72.0, canvas_sz.x - c.x - 10.0)
	var trunk_pts: PackedVector2Array = PackedVector2Array([
		c + Vector2(-34.0, 34.0),
		c + Vector2(-24.0, -8.0),
		c + Vector2(-72.0, -40.0),
		c + Vector2(-58.0, -50.0),
		c + Vector2(-16.0, -24.0),
		c + Vector2(-11.0, -58.0),
		c + Vector2(11.0, -58.0),
		c + Vector2(16.0, -24.0),
		c + Vector2(right_lim * 0.80, -50.0),
		c + Vector2(right_lim, -40.0),
		c + Vector2(24.0, -8.0),
		c + Vector2(34.0, 34.0),
	])
	CcDraw.draw_grad_poly(_map_canvas, trunk_pts, Color("#1A4A37"), Color("#081D15"))
	_map_canvas.draw_polyline(CcDraw.close_polyline(trunk_pts), Color(emerald_rim.r, emerald_rim.g, emerald_rim.b, 0.58), 1.8, true)

	# Layered bioluminescent World-Tree foliage canopy crowns (±72px)
	var crowns: Array[Array] = [
		[Vector2(-72.0 + sway * 0.6, -32.0), 29.0],
		[Vector2(right_lim + sway * 0.6, -32.0), 28.0],
		[Vector2(-44.0 + sway * 0.8, -58.0), 33.0],
		[Vector2(minf(44.0, right_lim * 0.66) + sway * 0.8, -58.0), 33.0],
		[Vector2(sway, -74.0), 40.0],
	]
	for cr_item: Array in crowns:
		var cc_pos: Vector2 = c + (cr_item[0] as Vector2)
		var cr_r: float = float(cr_item[1])
		cc_pos.y = maxf(cr_r * 0.86 + 6.0, cc_pos.y)
		var leaf_pts: PackedVector2Array = PackedVector2Array()
		for li: int in range(14):
			var lang: float = float(li) * (TAU / 14.0)
			var scallop: float = 1.0 + 0.10 * sin(float(li) * 3.0)
			var lp: Vector2 = cc_pos + Vector2(cos(lang) * 1.18, sin(lang) * 0.84) * (cr_r * scallop)
			lp.x = minf(canvas_sz.x - 6.0, lp.x)
			leaf_pts.append(lp)
		CcDraw.draw_grad_poly(_map_canvas, leaf_pts, Color("#1E6F50"), Color("#09281D"))
		_map_canvas.draw_polyline(CcDraw.close_polyline(leaf_pts), Color(emerald_rim.r, emerald_rim.g, emerald_rim.b, 0.44), 1.4, true)
		_map_canvas.draw_arc(cc_pos, cr_r * 0.96, PI * 1.08, PI * 1.92, 18, Color(emerald_rim.r, emerald_rim.g, emerald_rim.b, 0.82), 2.5, true)
		_map_canvas.draw_arc(cc_pos + Vector2(0.0, -1.5), cr_r * 0.88, PI * 1.16, PI * 1.84, 14, Color(gold_rim.r, gold_rim.g, gold_rim.b, 0.56), 1.5, true)

	# Hanging bioluminescent emerald/gold spirit-lantern wisps around widened canopy
	var wisp_xs: Array[float] = [-70.0, -48.0, 48.0, 68.0]
	for wi: int in range(wisp_xs.size()):
		var wx: float = minf(wisp_xs[wi], canvas_sz.x - c.x - 10.0)
		var w_top: Vector2 = c + Vector2(wx, -24.0 - float(wi % 2) * 16.0)
		var w_tip: Vector2 = w_top + Vector2(sway * 0.5, 20.0)
		_map_canvas.draw_line(w_top, w_tip, Color(emerald_rim.r, emerald_rim.g, emerald_rim.b, 0.62), 1.4, true)
		_map_canvas.draw_circle(w_tip, 6.6, Color(emerald_rim.r, emerald_rim.g, emerald_rim.b, 0.30))
		_map_canvas.draw_circle(w_tip, 4.2, Color(gold_rim.r, gold_rim.g, gold_rim.b, 0.52))
		_map_canvas.draw_circle(w_tip, 2.2, gold_rim)


func _draw_void_citadel_landmark(c: Vector2, canvas_sz: Vector2, split_y: float, t_anim: float) -> void:
	# Shattered Obsidian Void Citadel Twin Spires (±66px) & Portal Arch (62px) behind Stage 10 Final Boss
	var min_landmark_y: float = split_y + 56.0
	var bob: float = sin(t_anim * 1.6) * 2.6
	var aura_cy: float = maxf(c.y, min_landmark_y + 62.0)
	_map_canvas.draw_circle(Vector2(c.x, aura_cy), 92.0, Color(0.58, 0.18, 0.92, 0.14))
	_map_canvas.draw_circle(Vector2(c.x, aura_cy), 66.0, Color(0.94, 0.22, 0.46, 0.12))

	# Jagged shattered obsidian dais & abyssal crags below Boss 10
	var max_dais_y: float = canvas_sz.y - 6.0
	var dais_pts: PackedVector2Array = PackedVector2Array([
		Vector2(maxf(8.0, c.x - 84.0), minf(max_dais_y, c.y + 38.0)),
		Vector2(maxf(12.0, c.x - 58.0), minf(max_dais_y, c.y + 24.0)),
		Vector2(c.x + 58.0, minf(max_dais_y, c.y + 24.0)),
		Vector2(c.x + 84.0, minf(max_dais_y, c.y + 38.0)),
		Vector2(c.x + 62.0, minf(max_dais_y, c.y + 62.0)),
		Vector2(c.x + 24.0, minf(max_dais_y, c.y + 52.0)),
		Vector2(c.x, minf(max_dais_y, c.y + 70.0)),
		Vector2(maxf(12.0, c.x - 24.0), minf(max_dais_y, c.y + 52.0)),
		Vector2(maxf(10.0, c.x - 62.0), minf(max_dais_y, c.y + 62.0)),
	])
	CcDraw.draw_grad_poly(_map_canvas, dais_pts, Color("#21113A"), Color("#07030E"))
	_map_canvas.draw_polyline(CcDraw.close_polyline(dais_pts), Color(0.80, 0.42, 0.99, 0.46), 1.6, true)

	# Gothic Void Portal Arch (radius 62px framing outside the 88x108 Boss medallion) & 6-Arm Swirling Abyssal Portal Vortex
	var arch_r: float = 62.0
	var arch_c: Vector2 = Vector2(c.x, maxf(c.y + 2.0, min_landmark_y + arch_r + 6.0))

	# 6-Arm Swirling Abyssal Portal Vortex inside the Void Citadel Arch
	_map_canvas.draw_circle(arch_c, 54.0, Color(0.03, 0.01, 0.08, 0.80))
	_map_canvas.draw_circle(arch_c, 45.0, Color(0.46, 0.12, 0.78, 0.24))
	for arm_i: int in range(6):
		var base_a: float = float(arm_i) * (TAU / 6.0) - t_anim * 1.15
		var is_alt: bool = (arm_i % 2 == 1)
		var arm_col: Color = Color(0.96, 0.26, 0.48, 0.56) if is_alt else Color(0.84, 0.46, 0.99, 0.62)
		var hi_col: Color = Color(0.99, 0.72, 0.82, 0.82) if is_alt else Color(0.96, 0.84, 1.0, 0.86)
		var left_e: PackedVector2Array = PackedVector2Array()
		var right_e: PackedVector2Array = PackedVector2Array()
		var spine: PackedVector2Array = PackedVector2Array()
		for st_i: int in range(9):
			var u: float = float(st_i) / 8.0
			var vr: float = lerpf(15.0, 53.0, u)
			var va: float = base_a + u * 1.48
			var dir_v: Vector2 = Vector2(cos(va), sin(va))
			var perp_v: Vector2 = Vector2(-dir_v.y, dir_v.x)
			var half_t: float = lerpf(1.4, 5.2, sin(u * PI))
			var pt_c: Vector2 = arch_c + dir_v * vr
			spine.append(pt_c)
			left_e.append(pt_c + perp_v * half_t)
			right_e.append(pt_c - perp_v * half_t)
		var rib_poly: PackedVector2Array = PackedVector2Array()
		for lp: Vector2 in left_e:
			rib_poly.append(lp)
		for ri_rev: int in range(right_e.size() - 1, -1, -1):
			rib_poly.append(right_e[ri_rev])
		_map_canvas.draw_colored_polygon(rib_poly, arm_col)
		_map_canvas.draw_polyline(spine, hi_col, 1.6, true)
		var mote_p: Vector2 = spine[6]
		_map_canvas.draw_circle(mote_p, 2.2, hi_col)

	_map_canvas.draw_arc(arch_c, arch_r, PI * 0.92, TAU + PI * 0.08, 32, Color("#0B0516"), 11.0, true)
	_map_canvas.draw_arc(arch_c, arch_r, PI * 0.94, TAU + PI * 0.06, 32, Color(0.84, 0.44, 0.99, 0.68), 2.6, true)
	_map_canvas.draw_arc(arch_c, 54.0, PI * 0.98, TAU + PI * 0.02, 28, Color(0.96, 0.36, 0.60, 0.54), 2.0, true)
	for ki: int in range(5):
		var kang: float = PI * (1.12 + float(ki) * 0.19)
		var kdir: Vector2 = Vector2(cos(kang), sin(kang))
		var kp: Vector2 = arch_c + kdir * (arch_r + 4.0)
		var kperp: Vector2 = Vector2(-kdir.y, kdir.x)
		var p_a: Vector2 = kp - kdir * 5.0 + kperp * 4.0
		var p_b: Vector2 = kp + kdir * 8.0
		var p_c: Vector2 = kp - kdir * 5.0 - kperp * 4.0
		p_a.y = maxf(min_landmark_y, p_a.y)
		p_b.y = maxf(min_landmark_y, p_b.y)
		p_c.y = maxf(min_landmark_y, p_c.y)
		_map_canvas.draw_colored_polygon(PackedVector2Array([p_a, p_b, p_c]), Color("#3B1A63"))
		_map_canvas.draw_polyline(PackedVector2Array([p_a, p_b, p_c]), Color(0.88, 0.54, 0.99, 0.62), 1.3, true)

	# Twin Shattered Obsidian Spires flanking Left & Right of Stage 10 (±66px, clamped to y >= split_y + 56.0)
	var spire_top_y: float = maxf(min_landmark_y, c.y - 66.0)
	for side_s: float in [-1.0, 1.0]:
		var sx: float = maxf(18.0, c.x + side_s * 66.0)
		var mid_y1: float = maxf(spire_top_y + 24.0, c.y - 18.0)
		var mid_y2: float = maxf(spire_top_y + 32.0, c.y - 8.0)
		var spire_pts: PackedVector2Array = PackedVector2Array([
			Vector2(sx - 13.0, minf(max_dais_y, c.y + 38.0)),
			Vector2(sx - 9.0, mid_y2),
			Vector2(sx - 14.0, mid_y1),
			Vector2(sx - 5.0, spire_top_y + 12.0),
			Vector2(sx + side_s * 2.0, spire_top_y),
			Vector2(sx + 7.0, spire_top_y + 16.0),
			Vector2(sx + 14.0, mid_y1 + 2.0),
			Vector2(sx + 10.0, mid_y2 + 2.0),
			Vector2(sx + 13.0, minf(max_dais_y, c.y + 38.0)),
		])
		CcDraw.draw_grad_poly(_map_canvas, spire_pts, Color("#311654"), Color("#080411"))
		_map_canvas.draw_polyline(CcDraw.close_polyline(spire_pts), Color(0.82, 0.46, 0.99, 0.62), 1.6, true)
		# Glowing Void Rune Slit along each spire
		_map_canvas.draw_line(
			Vector2(sx, spire_top_y + 16.0),
			Vector2(sx, c.y + 20.0),
			Color(0.94, 0.44, 0.99, 0.80),
			2.2,
			true,
		)
		# Floating shattered crystal shard hovering beside spire crown (clamped so top tip >= split_y + 56.0)
		var shard_cy: float = maxf(min_landmark_y + 7.0, spire_top_y + 8.0 + bob * side_s)
		var shard_c: Vector2 = Vector2(maxf(8.0, sx + side_s * 11.0), shard_cy)
		var shard_pts: PackedVector2Array = PackedVector2Array([
			shard_c + Vector2(0.0, -7.0),
			shard_c + Vector2(4.2, 0.0),
			shard_c + Vector2(0.0, 7.0),
			shard_c + Vector2(-4.2, 0.0),
		])
		CcDraw.draw_grad_poly(_map_canvas, shard_pts, Color("#FAE8FF"), Color("#A855F7"))


func _draw_chapter_tag(pos: Vector2, title: String, accent: Color, f_bold: Font) -> void:
	var text_w: float = f_bold.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var box_w: float = maxf(268.0, text_w + 28.0)
	var r: Rect2 = Rect2(pos, Vector2(box_w, 28.0))
	var pts: PackedVector2Array = CcDraw.chamfer_poly(r, 7.0)
	_map_canvas.draw_colored_polygon(pts, Color("#0C0916D8"))
	_map_canvas.draw_polyline(CcDraw.close_polyline(pts), accent, 1.8, true)
	_map_canvas.draw_string_outline(f_bold, pos + Vector2(12.0, 19.0), title, HORIZONTAL_ALIGNMENT_LEFT, box_w - 20.0, 12, 4, Color("#09070F"))
	_map_canvas.draw_string(f_bold, pos + Vector2(12.0, 19.0), title, HORIZONTAL_ALIGNMENT_LEFT, box_w - 20.0, 12, accent.lightened(0.32))


func _draw_stage_node(ctrl: Control, idx: int) -> void:
	if idx < 0 or idx >= _stages.size():
		return
	var st: Dictionary = _stages[idx]
	var is_major: bool = bool(st.get("isMajorBoss", false))
	var unlocked: int = int(_progress.get("unlocked", 1))
	var stars_arr: Array = _progress.get("stars", []) as Array
	var cleared_arr: Array = _progress.get("cleared", []) as Array
	var ncleared_arr: Array = _progress.get("nightmareCleared", []) as Array
	var is_locked: bool = idx >= unlocked
	var is_cleared: bool = bool(cleared_arr[idx]) if idx < cleared_arr.size() else false
	var is_nm_cleared: bool = bool(ncleared_arr[idx]) if idx < ncleared_arr.size() else false
	var earned_stars: int = clampi(int(stars_arr[idx]), 0, 3) if idx < stars_arr.size() else 0
	var is_current: bool = (not is_locked) and (not is_cleared)
	var is_selected: bool = (idx == _selected_idx)

	var c: Vector2 = Vector2(ctrl.size.x * 0.5, 40.0 if is_major else 32.0)
	var rad: float = 32.0 if is_major else 24.0

	# Rotating segmented octagonal arcane rune halo on Major Boss nodes (Stages 5 & 10)
	if is_major:
		var boss_aura_int: float = float(_campaign_meta_pres().get("bossAuraIntensity", 1.0))
		var nm_halo: bool = (_active_mode == "nightmare") or is_nm_cleared
		var halo_col: Color = Color("#E879F9") if nm_halo else Color("#FACC15")
		var halo_accent: Color = Color("#EF4444") if nm_halo else Color("#FEF08A")
		var rot_a: float = 0.35 if (QA != null and QA.active) else (_pulse_t * 0.65)
		var r_halo: float = rad + 12.0
		var halo_a: float = clampf(0.55 * boss_aura_int, 0.15, 0.95)
		ctrl.draw_circle(c, r_halo, Color(halo_col.r, halo_col.g, halo_col.b, 0.10 * halo_a))
		for seg: int in range(8):
			var a0: float = rot_a + float(seg) * (TAU / 8.0)
			var a1: float = a0 + (TAU / 16.0)
			ctrl.draw_arc(c, r_halo, a0, a1, 6, Color(halo_col.r, halo_col.g, halo_col.b, halo_a), 2.4, true)
			var tick_p: Vector2 = c + Vector2(cos(a0 + TAU / 32.0), sin(a0 + TAU / 32.0)) * (r_halo + 4.0)
			ctrl.draw_circle(tick_p, 2.0, Color(halo_accent.r, halo_accent.g, halo_accent.b, halo_a))

	if is_selected:
		ctrl.draw_arc(c, rad + 9.0, 0.0, TAU, 32, Color("#FDE047"), 3.2, true)
		ctrl.draw_circle(c, rad + 6.0, Color(0.98, 0.88, 0.25, 0.18))
	elif is_current:
		var pulse: float = 0.72 if (QA != null and QA.active) else (0.55 + 0.45 * sin(_pulse_t * 4.2))
		ctrl.draw_circle(c, rad + 8.0 + pulse * 4.0, Color(0.22, 0.74, 0.97, 0.24 * pulse))
		ctrl.draw_arc(c, rad + 5.0 + pulse * 3.0, 0.0, TAU, 28, Color("#38BDF8"), 2.2, true)

	ctrl.draw_circle(c + Vector2(0.0, 4.0), rad, Color(0.0, 0.0, 0.0, 0.58))

	var rim_col: Color = Color("#475569") if is_locked else (Color("#FACC15") if (is_major or is_cleared) else Color("#38BDF8"))
	var body_top: Color = Color("#334155") if is_locked else (Color("#7C2D12") if is_major else (Color("#15803D") if is_cleared else Color("#1D4ED8")))
	var body_bot: Color = Color("#1E293B") if is_locked else (Color("#450A0A") if is_major else (Color("#064E3B") if is_cleared else Color("#1E3A8A")))

	var rim_pts: PackedVector2Array = PackedVector2Array()
	var inner_pts: PackedVector2Array = PackedVector2Array()
	var sides: int = 8 if is_major else 16
	for k: int in range(sides):
		var ang: float = float(k) * TAU / float(sides) + (PI / 8.0 if is_major else 0.0)
		rim_pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
		inner_pts.append(c + Vector2(cos(ang), sin(ang)) * (rad - 4.5))
	CcDraw.draw_grad_poly(ctrl, rim_pts, rim_col.lightened(0.25), rim_col.darkened(0.35))
	CcDraw.draw_grad_poly(ctrl, inner_pts, body_top, body_bot)
	ctrl.draw_polyline(CcDraw.close_polyline(rim_pts), Color("#09070F"), 2.0, true)

	if is_major and ctrl.has_meta("boss_tex"):
		var b_tex: TextureRect = ctrl.get_meta("boss_tex") as TextureRect
		if b_tex != null:
			b_tex.modulate = Color(0.45, 0.45, 0.50, 0.72) if is_locked else Color.WHITE
		var cr: Vector2 = c + Vector2(0.0, -rad - 2.0)
		var crown: PackedVector2Array = PackedVector2Array([
			cr + Vector2(-14.0, 6.0), cr + Vector2(-16.0, -7.0), cr + Vector2(-6.0, -1.0),
			cr + Vector2(0.0, -11.0), cr + Vector2(6.0, -1.0), cr + Vector2(16.0, -7.0), cr + Vector2(14.0, 6.0),
		])
		CcDraw.draw_grad_poly(ctrl, crown, Color("#FEF08A"), Color("#B45309"))
		ctrl.draw_polyline(CcDraw.close_polyline(crown), Color("#09070F"), 1.5, true)

	var f_bold: Font = ThemeFactory.font_bold()
	if is_locked:
		var lc: Vector2 = c + Vector2(0.0, 2.0)
		ctrl.draw_arc(lc + Vector2(0.0, -5.0), 6.0, PI, TAU, 10, Color("#CBD5E1"), 2.4, true)
		ctrl.draw_rect(Rect2(lc.x - 8.0, lc.y - 4.0, 16.0, 12.0), Color("#64748B"))
		ctrl.draw_rect(Rect2(lc.x - 8.0, lc.y - 4.0, 16.0, 12.0), Color("#09070F"), false, 1.5)
	elif not is_major and f_bold != null:
		var num_s: String = str(idx + 1)
		ctrl.draw_string_outline(f_bold, Vector2(0.0, c.y + 7.0), num_s, HORIZONTAL_ALIGNMENT_CENTER, ctrl.size.x, 20, 5, Color("#09070F"))
		ctrl.draw_string(f_bold, Vector2(0.0, c.y + 7.0), num_s, HORIZONTAL_ALIGNMENT_CENTER, ctrl.size.x, 20, Color("#FFFFFF"))

	# Crimson Skull Pip on top-right of Nightmare-cleared nodes (both regular and Major Boss nodes)
	if is_nm_cleared:
		var skull_pos: Vector2 = Vector2(ctrl.size.x * 0.5 + 29.0, 22.0) if is_major else (c + Vector2(rad - 1.0, -rad + 3.0))
		_draw_skull_pip(ctrl, skull_pos, 10.0 if is_major else 9.5)

	# 3 Stars Strip below medallion with dark pill backdrop so path lines never wash out stars
	if is_cleared or not is_locked:
		var sy: float = c.y + rad + (20.0 if is_major else 13.0)
		var pill_r: Rect2 = Rect2(c.x - 24.0, sy - 8.5, 48.0, 17.0)
		var pill_pts: PackedVector2Array = CcDraw.chamfer_poly(pill_r, 6.0)
		ctrl.draw_colored_polygon(CcDraw.shift_poly(pill_pts, Vector2(0.0, 1.5)), Color(0.0, 0.0, 0.0, 0.65))
		ctrl.draw_colored_polygon(pill_pts, Color("#09070FEB"))
		ctrl.draw_polyline(CcDraw.close_polyline(pill_pts), Color("#FACC15") if is_cleared else Color("#64748B"), 1.3, true)
		for si: int in range(3):
			var sx: float = c.x + (float(si) - 1.0) * 14.0
			_draw_star_poly(ctrl, Vector2(sx, sy), 6.0, si < earned_stars)


static func _draw_skull_pip(ci: CanvasItem, center: Vector2, r: float) -> void:
	ci.draw_circle(center + Vector2(0.0, 1.5), r, Color(0.0, 0.0, 0.0, 0.65))
	ci.draw_circle(center, r, Color("#7F1D1D"))
	ci.draw_arc(center, r, 0.0, TAU, 16, Color("#F87171"), 1.6, true)
	# Procedural crisp skull cranium + eye sockets
	ci.draw_circle(center + Vector2(0.0, -r * 0.12), r * 0.50, Color("#F8FAFC"))
	ci.draw_rect(Rect2(center.x - r * 0.28, center.y + r * 0.16, r * 0.56, r * 0.28), Color("#F8FAFC"))
	ci.draw_circle(center + Vector2(-r * 0.18, -r * 0.10), r * 0.14, Color("#450A0A"))
	ci.draw_circle(center + Vector2(r * 0.18, -r * 0.10), r * 0.14, Color("#450A0A"))


static func _draw_star_poly(ci: CanvasItem, center: Vector2, r_out: float, lit: bool, is_nightmare: bool = false) -> void:
	var r_in: float = r_out * 0.44
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(10):
		var ang: float = -PI * 0.5 + float(i) * (PI / 5.0)
		var rad: float = r_out if i % 2 == 0 else r_in
		pts.append(center + Vector2(cos(ang), sin(ang)) * rad)
	ci.draw_colored_polygon(CcDraw.shift_poly(pts, Vector2(0.0, 1.5)), Color(0.0, 0.0, 0.0, 0.55))
	if lit:
		if is_nightmare:
			CcDraw.draw_grad_poly(ci, pts, Color("#E879F9"), Color("#991B1B"))
			ci.draw_polyline(CcDraw.close_polyline(pts), Color("#F43F5E"), 1.2, true)
		else:
			CcDraw.draw_grad_poly(ci, pts, Color("#FEF08A"), Color("#D97706"))
			ci.draw_polyline(CcDraw.close_polyline(pts), Color("#451A03"), 1.1, true)
	else:
		ci.draw_colored_polygon(pts, Color("#334155"))
		ci.draw_polyline(CcDraw.close_polyline(pts), Color("#0F172A"), 1.0, true)


func select_stage(idx: int) -> void:
	if _stages.is_empty():
		return
	_selected_idx = clampi(idx, 0, _stages.size() - 1)
	_refresh_all()


func set_mode(mode: String) -> void:
	_active_mode = "nightmare" if mode == "nightmare" else "normal"
	_refresh_detail_panel()


func _refresh_all() -> void:
	var stars_arr: Array = _progress.get("stars", []) as Array
	var total_stars: int = 0
	for sv: Variant in stars_arr:
		total_stars += clampi(int(sv), 0, 3)
	if _header_stars_lbl != null:
		var max_stars: int = maxi(1, _stages.size()) * 3
		_header_stars_lbl.text = "%d / %d ★" % [total_stars, max_stars]

	if _daily_dot != null:
		_daily_dot.visible = (Session != null and Session.daily_available())

	for n: Control in _node_ctrls:
		if is_instance_valid(n):
			n.queue_redraw()
			if n.has_meta("badge_ov"):
				var bov: Control = n.get_meta("badge_ov") as Control
				if bov != null and is_instance_valid(bov):
					bov.queue_redraw()
	if _map_canvas != null:
		_map_canvas.queue_redraw()
	_refresh_detail_panel()


static func _campaign_meta() -> Dictionary:
	if GameData != null:
		var m: Dictionary = GameData.meta()
		var c: Variant = m.get("campaign", null)
		if c is Dictionary:
			return c as Dictionary
	return {}


static func _campaign_meta_pres() -> Dictionary:
	if GameData != null:
		var p: Dictionary = GameData.presentation()
		var c: Variant = p.get("campaign", null)
		if c is Dictionary:
			return c as Dictionary
	return {}


static func _stage_view_data(base: Dictionary, mode: String) -> Dictionary:
	var out: Dictionary = base.duplicate(true)
	if mode == "nightmare":
		var nm_cfg: Dictionary = _campaign_meta().get("nightmare", {}) as Dictionary
		out["bossHpMult"] = float(out.get("bossHpMult", 2.5)) * float(nm_cfg.get("bossHpMult", 1.6))
		out["bossAtkMult"] = float(out.get("bossAtkMult", 1.2)) * float(nm_cfg.get("bossAtkMult", 1.35))
		out["towerHpMult"] = float(out.get("towerHpMult", 1.0)) * float(nm_cfg.get("towerHpMult", 1.25))
		out["difficulty"] = str(nm_cfg.get("difficulty", "hard"))
		out["bossStar"] = int(nm_cfg.get("bossStar", 3))
		var ph: Array = (out.get("phases", []) as Array).duplicate(true)
		var extra_ph: Variant = nm_cfg.get("extraPhase", null)
		if extra_ph is Dictionary and not (extra_ph as Dictionary).is_empty():
			ph.append((extra_ph as Dictionary).duplicate(true))
		else:
			ph.append({ "atHpRatio": 0.15, "kind": "shockwave", "label": "Ác Mộng Bùng Phát" })
		out["phases"] = ph
		var rwd_mult: Dictionary = nm_cfg.get("rewardMult", {}) as Dictionary
		var rwd: Dictionary = (out.get("rewards", {}) as Dictionary).duplicate()
		rwd["gold"] = int(round(float(rwd.get("gold", 0)) * float(rwd_mult.get("gold", 1.0))))
		rwd["gems"] = int(round(float(rwd.get("gems", 0)) * float(rwd_mult.get("gems", 1.5))))
		rwd["xp"] = int(round(float(rwd.get("xp", 0)) * float(rwd_mult.get("xp", 1.2))))
		out["rewards"] = rwd
	return out


func _refresh_detail_panel() -> void:
	if _stages.is_empty() or _selected_idx < 0 or _selected_idx >= _stages.size():
		return
	var base_st: Dictionary = _stages[_selected_idx]
	var st: Dictionary = _stage_view_data(base_st, _active_mode)
	var unlocked: int = int(_progress.get("unlocked", 1))
	var stars_arr: Array = _progress.get("stars", []) as Array
	var cleared_arr: Array = _progress.get("cleared", []) as Array
	var nstars_arr: Array = _progress.get("nightmareStars", []) as Array
	var ncleared_arr: Array = _progress.get("nightmareCleared", []) as Array

	var is_normal_locked: bool = _selected_idx >= unlocked
	var is_cleared: bool = bool(cleared_arr[_selected_idx]) if _selected_idx < cleared_arr.size() else false
	var is_nm_cleared: bool = bool(ncleared_arr[_selected_idx]) if _selected_idx < ncleared_arr.size() else false
	var normal_stars: int = clampi(int(stars_arr[_selected_idx]), 0, 3) if _selected_idx < stars_arr.size() else 0
	var nm_stars: int = clampi(int(nstars_arr[_selected_idx]), 0, 3) if _selected_idx < nstars_arr.size() else 0

	var is_nm: bool = (_active_mode == "nightmare")
	var nm_locked: bool = is_nm and not is_cleared
	var effective_locked: bool = nm_locked if is_nm else is_normal_locked
	var best_stars: int = nm_stars if is_nm else normal_stars
	var mode_cleared: bool = is_nm_cleared if is_nm else is_cleared

	# Mode tab styling
	if _tab_normal_btn != null:
		_tab_normal_btn.configure("purple" if is_nm else "amber")
	if _tab_nightmare_btn != null:
		_tab_nightmare_btn.configure("crimson" if is_nm else "purple")
	if _det_nm_lock_lbl != null:
		_det_nm_lock_lbl.visible = nm_locked

	var boss_id: String = str(st.get("bossHero", "solan"))
	_det_portrait_id = boss_id
	if Portraits != null:
		_det_portrait.texture = Portraits.get_portrait(boss_id)
	var boss_col: Color = Color("#DC2626") if is_nm else (Color("#FACC15") if bool(st.get("isMajorBoss", false)) else Color("#38BDF8"))
	_det_portrait_frame.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#120E22"), boss_col, Color("#07050F"), 3, 10, 4, 4))

	_det_chapter_lbl.text = str(st.get("chapter", ""))
	_det_stage_lbl.text = "ẢI %d · %s" % [_selected_idx + 1, str(st.get("name", ""))]
	var b_star: int = clampi(int(st.get("bossStar", 2)), 1, 3)
	_det_boss_lbl.text = "Boss: %s (%s)" % [str(st.get("bossName", "")), "★".repeat(b_star)]

	var diff: String = str(st.get("difficulty", "normal"))
	var diff_vi: String = "Cốt truyện" if diff == "story" else ("Khó" if diff == "hard" else "Thường")
	var diff_col: Color = Color("#22C55E") if diff == "story" else (Color("#EF4444") if diff == "hard" else Color("#38BDF8"))
	_det_diff_pill.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#120E24"), diff_col))
	_det_diff_lbl.text = diff_vi
	_det_diff_lbl.add_theme_color_override("font_color", diff_col.lightened(0.25))

	_det_stars_lbl.text = "%s%s" % ["★".repeat(best_stars), "☆".repeat(3 - best_stars)]
	_det_stars_lbl.add_theme_color_override("font_color", Color("#E879F9") if is_nm else Color("#FACC15"))
	_det_mult_lbl.text = "Boss HP x%.1f · ATK x%.2f · Trụ x%.2f" % [
		float(st.get("bossHpMult", 1.0)),
		float(st.get("bossAtkMult", 1.0)),
		float(st.get("towerHpMult", 1.0)),
	]

	for ch: Node in _det_deck_flow.get_children():
		ch.queue_free()
	var counts: Dictionary = {}
	var order: Array[String] = []
	for cid_v: Variant in (st.get("enemyDeck", []) as Array):
		var cid: String = str(cid_v)
		if not counts.has(cid):
			counts[cid] = 0
			order.append(cid)
		counts[cid] = int(counts[cid]) + 1

	for cid: String in order:
		var cnt: int = int(counts[cid])
		var slot: PanelContainer = PanelContainer.new()
		slot.custom_minimum_size = Vector2(36.0, 42.0)
		var is_sp: bool = DrawDeck.is_spell_id(cid)
		var border_c: Color = Color("#38BDF8")
		if is_sp:
			var sp_cfg: Dictionary = {}
			if GameData != null:
				sp_cfg = GameData.arena_spell(cid) if GameData.has_method("arena_spell") else {}
				if sp_cfg.is_empty() and GameData.has_method("get_spell"):
					sp_cfg = GameData.get_spell(cid)
			border_c = CcSpellArt.parse_color_value(sp_cfg.get("color", "#38BDF8"), Color("#38BDF8"))
		else:
			border_c = CardView.border_for_rarity(CardView.rarity_for_cost(int(GameData.get_hero(cid).get("cost", 3)) if GameData != null else 3))
		slot.add_theme_stylebox_override("panel", ThemeFactory._flat(Color("#141024"), border_c, 2, 6, 2, 2))
		_det_deck_flow.add_child(slot)

		if is_sp:
			var sa: CcSpellArt = CcSpellArt.new(cid)
			sa.custom_minimum_size = Vector2(28.0, 34.0)
			slot.add_child(sa)
		else:
			var tr: TextureRect = TextureRect.new()
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			if Portraits != null:
				tr.texture = Portraits.get_portrait(cid)
				_register_portrait_watch(cid, tr)
			slot.add_child(tr)

		var badge: Label = Label.new()
		badge.text = "x%d" % cnt
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		badge.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		badge.add_theme_font_size_override("font_size", 10)
		badge.add_theme_color_override("font_color", Color("#FEF08A"))
		slot.add_child(badge)

	for ch: Node in _det_phases_vb.get_children():
		ch.queue_free()
	var phases: Array = st.get("phases", []) as Array
	if phases.is_empty():
		var none_l: Label = Label.new()
		none_l.text = "Không có pha đặc biệt."
		none_l.add_theme_font_size_override("font_size", 12)
		none_l.add_theme_color_override("font_color", Color("#94A3B8"))
		_det_phases_vb.add_child(none_l)
	else:
		for ph_v: Variant in phases:
			var ph: Dictionary = ph_v as Dictionary
			var pct: int = int(round(float(ph.get("atHpRatio", 0.5)) * 100.0))
			var ph_l: Label = Label.new()
			ph_l.text = "• %d%% HP: %s" % [pct, str(ph.get("label", ""))]
			ph_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ph_l.add_theme_font_size_override("font_size", 12)
			ph_l.add_theme_color_override("font_color", Color("#F5D0FE") if str(ph.get("label", "")).contains("Ác Mộng") else Color("#FED7AA"))
			_det_phases_vb.add_child(ph_l)

	var rwd: Dictionary = st.get("rewards", {}) as Dictionary
	var repeat_ratio: float = maxf(0.0, float(_campaign_meta().get("repeatRewardRatio", 0.3)))
	var g0: int = int(rwd.get("gold", 0))
	var m0: int = int(rwd.get("gems", 0))
	var x0: int = int(rwd.get("xp", 0))
	var g1: int = int(round(float(g0) * repeat_ratio))
	var m1: int = int(round(float(m0) * repeat_ratio))
	var x1: int = int(round(float(x0) * repeat_ratio))

	_det_rwd_first_lbl.text = "%sLần đầu: +%d Vàng · +%d Ngọc · +%d XP" % ["[Chưa nhận] " if not mode_cleared else "[Đã nhận] ", g0, m0, x0]
	_det_rwd_repeat_lbl.text = "Tái đấu (%d%%): +%d Vàng · +%d Ngọc · +%d XP" % [int(round(repeat_ratio * 100.0)), g1, m1, x1]

	_det_play_btn.disabled = effective_locked
	if effective_locked:
		_det_play_btn.text = "CHƯA MỞ ÁC MỘNG" if is_nm else "CHƯA MỞ KHÓA"
		_det_play_btn.configure("purple")
		_det_play_btn.set_sparkle(false)
	else:
		_det_play_btn.text = "XUẤT TRẬN"
		_det_play_btn.configure("crimson" if is_nm else "green")
		_det_play_btn.set_sparkle(true)


func _on_play_pressed() -> void:
	if Session == null:
		return
	if Session.start_campaign_stage(_selected_idx, _active_mode):
		Router.go("mulligan")


func _open_daily_modal() -> void:
	if _daily_overlay != null and is_instance_valid(_daily_overlay):
		_daily_overlay.queue_free()
	var daily_meta: Dictionary = _campaign_meta().get("daily", {}) as Dictionary
	var daily: Dictionary = Session.get_daily_challenge() if Session != null else {
		"dayKey": 0,
		"stage": 0,
		"modifiers": (daily_meta.get("modifiers", [
			{ "id": "iron_towers", "label": "Tháp Sắt", "desc": "Máu trụ địch tăng 35%" },
			{ "id": "mana_surge", "label": "Trào Dâng Mana", "desc": "Hai bên khởi đầu tối đa 10 Mana" },
		]) as Array).slice(0, 2),
		"rewards": daily_meta.get("rewards", { "gold": 300, "gems": 40, "xp": 150 }),
		"claimed": false,
	}
	var st_idx: int = int(daily.get("stage", 0))
	var st_cfg: Dictionary = _stages[st_idx] if (st_idx >= 0 and st_idx < _stages.size()) else {}
	var claimed: bool = bool(daily.get("claimed", false))
	var mods: Array = daily.get("modifiers", []) as Array
	var rwd: Dictionary = daily.get("rewards", {}) as Dictionary

	_daily_overlay = Control.new()
	_daily_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_daily_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_daily_overlay.z_index = 80
	add_child(_daily_overlay)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color("#07050FC8")
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_daily_overlay.add_child(dim)

	var cc: CenterContainer = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_daily_overlay.add_child(cc)

	var vp_sz: Vector2 = size if size.x > 100.0 else get_viewport_rect().size
	var is_compact: bool = vp_sz.x < 980.0 or vp_sz.y < 520.0

	_daily_panel = PanelContainer.new()
	_daily_panel.custom_minimum_size = Vector2(610.0, 326.0) if is_compact else Vector2(680.0, 404.0)
	_daily_panel.add_theme_stylebox_override("panel", ThemeFactory.violet_modal_style())
	cc.add_child(_daily_panel)

	var sc: ScrollContainer = ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_daily_panel.add_child(sc)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)

	# Modal Header + Claimed Badge + [X] Close Button
	var m_hdr: HBoxContainer = HBoxContainer.new()
	m_hdr.add_theme_constant_override("separation", 10)
	vb.add_child(m_hdr)

	var m_title: Label = Label.new()
	m_title.text = "⚡ THỬ THÁCH NGÀY"
	m_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_title.add_theme_font_size_override("font_size", 22)
	m_title.add_theme_color_override("font_color", Color("#FEF08A"))
	m_hdr.add_child(m_title)

	if claimed:
		var cl_pill: PanelContainer = PanelContainer.new()
		cl_pill.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#14532D"), Color("#4ADE80")))
		m_hdr.add_child(cl_pill)
		var cl_l: Label = Label.new()
		cl_l.text = "ĐÃ NHẬN HÔM NAY"
		cl_l.add_theme_font_size_override("font_size", 11)
		cl_l.add_theme_color_override("font_color", Color("#BBF7D0"))
		cl_pill.add_child(cl_l)

	var close_btn: CcBevelButton = ThemeFactory.make_close_button(func() -> void:
		if _daily_overlay != null and is_instance_valid(_daily_overlay):
			_daily_overlay.queue_free()
			_daily_overlay = null
			_daily_panel = null
	, Vector2(36.0, 36.0))
	m_hdr.add_child(close_btn)

	# Stage & Boss Banner
	var stage_box: PanelContainer = PanelContainer.new()
	stage_box.add_theme_stylebox_override("panel", ThemeFactory.inset_box_style())
	vb.add_child(stage_box)

	var s_hb: HBoxContainer = HBoxContainer.new()
	s_hb.add_theme_constant_override("separation", 12)
	stage_box.add_child(s_hb)

	var b_frame: PanelContainer = PanelContainer.new()
	b_frame.custom_minimum_size = Vector2(70.0, 84.0)
	b_frame.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#120E22"), Color("#38BDF8"), Color("#07050F"), 2, 8, 3, 3))
	s_hb.add_child(b_frame)

	var boss_id: String = str(st_cfg.get("bossHero", "lyra"))
	var b_tr: TextureRect = TextureRect.new()
	b_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	b_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if Portraits != null:
		b_tr.texture = Portraits.get_portrait(boss_id)
		_register_portrait_watch(boss_id, b_tr)
	b_frame.add_child(b_tr)

	var s_vb: VBoxContainer = VBoxContainer.new()
	s_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	s_vb.add_theme_constant_override("separation", 3)
	s_hb.add_child(s_vb)

	var s_name: Label = Label.new()
	s_name.text = "ẢI %d · %s" % [st_idx + 1, str(st_cfg.get("name", ""))]
	s_name.add_theme_font_size_override("font_size", 18)
	s_name.add_theme_color_override("font_color", Color("#FFFFFF"))
	s_vb.add_child(s_name)

	var b_name: Label = Label.new()
	b_name.text = "Boss: %s · %s" % [str(st_cfg.get("bossName", "")), str(st_cfg.get("chapter", ""))]
	b_name.add_theme_font_size_override("font_size", 13)
	b_name.add_theme_color_override("font_color", Color("#BAE6FD"))
	s_vb.add_child(b_name)

	# 2 Modifier Cards
	var mod_hdr: Label = Label.new()
	mod_hdr.text = "HIỆU ỨNG ĐẶC BIỆT HÔM NAY"
	mod_hdr.add_theme_font_size_override("font_size", 12)
	mod_hdr.add_theme_color_override("font_color", Color("#CBD5E1"))
	vb.add_child(mod_hdr)

	var mod_hb: HBoxContainer = HBoxContainer.new()
	mod_hb.add_theme_constant_override("separation", 10)
	vb.add_child(mod_hb)

	var mod_colors: Array[Color] = [Color("#38BDF8"), Color("#F59E0B")]
	for mi: int in range(mods.size()):
		var md: Dictionary = mods[mi] as Dictionary
		var mc: Color = mod_colors[mi % mod_colors.size()]
		var m_card: PanelContainer = PanelContainer.new()
		m_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		m_card.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#151C2E"), mc, Color("#0A0D18"), 2, 10, 12, 8))
		mod_hb.add_child(m_card)

		var mvb: VBoxContainer = VBoxContainer.new()
		mvb.add_theme_constant_override("separation", 4)
		m_card.add_child(mvb)

		var mlbl: Label = Label.new()
		mlbl.text = "✦ %s" % str(md.get("label", ""))
		mlbl.add_theme_font_size_override("font_size", 15)
		mlbl.add_theme_color_override("font_color", mc.lightened(0.28))
		mvb.add_child(mlbl)

		var mdesc: Label = Label.new()
		mdesc.text = str(md.get("desc", ""))
		mdesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mdesc.add_theme_font_size_override("font_size", 12)
		mdesc.add_theme_color_override("font_color", Color("#E2E8F0"))
		mvb.add_child(mdesc)

	# Rewards Strip
	var rwd_p: PanelContainer = PanelContainer.new()
	rwd_p.add_theme_stylebox_override("panel", ThemeFactory.stat_row_style())
	vb.add_child(rwd_p)

	var r_hb: HBoxContainer = HBoxContainer.new()
	r_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	r_hb.add_theme_constant_override("separation", 18)
	rwd_p.add_child(r_hb)

	var g_ic: Control = Control.new()
	g_ic.custom_minimum_size = Vector2(20.0, 20.0)
	g_ic.draw.connect(func() -> void: CcDraw.draw_coin_3d(g_ic, g_ic.size * 0.5, 9.0))
	r_hb.add_child(g_ic)
	var g_l: Label = Label.new()
	g_l.text = "+%d Vàng" % int(rwd.get("gold", 300))
	g_l.add_theme_font_size_override("font_size", 14)
	g_l.add_theme_color_override("font_color", Color("#FEF08A"))
	r_hb.add_child(g_l)

	var m_ic: Control = Control.new()
	m_ic.custom_minimum_size = Vector2(20.0, 20.0)
	m_ic.draw.connect(func() -> void: CcDraw.draw_gem_3d(m_ic, m_ic.size * 0.5, 9.0, Color("#22C55E")))
	r_hb.add_child(m_ic)
	var m_l: Label = Label.new()
	m_l.text = "+%d Ngọc" % int(rwd.get("gems", 40))
	m_l.add_theme_font_size_override("font_size", 14)
	m_l.add_theme_color_override("font_color", Color("#86EFAC"))
	r_hb.add_child(m_l)

	var x_l: Label = Label.new()
	x_l.text = "+%d XP" % int(rwd.get("xp", 150))
	x_l.add_theme_font_size_override("font_size", 14)
	x_l.add_theme_color_override("font_color", Color("#BAE6FD"))
	r_hb.add_child(x_l)

	# Daily CTA
	var go_btn: CcBevelButton = CcBevelButton.new("ĐÃ NHẬN HÔM NAY" if claimed else "KHIÊU CHIẾN", "purple" if claimed else "green", 14.0)
	go_btn.custom_minimum_size = Vector2(0.0, 52.0)
	go_btn.add_theme_font_size_override("font_size", 20)
	go_btn.disabled = claimed
	go_btn.set_sparkle(not claimed)
	go_btn.pressed.connect(func() -> void:
		if Session != null and Session.start_campaign_stage(st_idx, "daily"):
			Router.go("mulligan")
	)
	vb.add_child(go_btn)


func _register_portrait_watch(hid: String, tr: TextureRect) -> void:
	if not _portrait_watchers.has(hid):
		_portrait_watchers[hid] = []
	(_portrait_watchers[hid] as Array).append(weakref(tr))


func _on_portrait_ready(hid: String, tex: Texture2D) -> void:
	if _det_portrait_id == hid and is_instance_valid(_det_portrait):
		_det_portrait.texture = tex
	if _portrait_watchers.has(hid):
		var alive: Array = []
		for wr_v: Variant in (_portrait_watchers[hid] as Array):
			var wr: WeakRef = wr_v as WeakRef
			if wr != null:
				var tr: TextureRect = wr.get_ref() as TextureRect
				if tr != null and is_instance_valid(tr):
					tr.texture = tex
					alive.append(wr)
		_portrait_watchers[hid] = alive
