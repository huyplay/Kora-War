extends Control
## Castle Crush / Kingdom Rush style 10-Stage Campaign Map (2 Chapters)
## with winding stone path, Boss Medallions, Star progress, and responsive Detail Panel.

const MAP_COORDS: Array[Vector2] = [
	# Chapter 1: Whispering Forest (left -> right -> Boss 5)
	Vector2(0.11, 0.27),
	Vector2(0.29, 0.17),
	Vector2(0.47, 0.31),
	Vector2(0.66, 0.17),
	Vector2(0.86, 0.28),
	# Chapter 2: Void Fortress (right -> left -> Final Boss 10)
	Vector2(0.85, 0.67),
	Vector2(0.66, 0.79),
	Vector2(0.48, 0.64),
	Vector2(0.30, 0.79),
	Vector2(0.13, 0.66),
]

var _stages: Array[Dictionary] = []
var _progress: Dictionary = {}
var _selected_idx: int = 0
var _pulse_t: float = 0.0

var _header_stars_lbl: Label
var _map_scroll: ScrollContainer
var _map_canvas: Control
var _node_ctrls: Array[Control] = []
var _node_buttons: Array[Button] = []
var _detail_scroll: ScrollContainer
var _detail_panel: PanelContainer

# Detail panel widgets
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
		_progress = { "unlocked": 1, "stars": [0, 0, 0, 0, 0, 0, 0, 0, 0, 0], "cleared": [false, false, false, false, false, false, false, false, false, false] }

	if QA != null and QA.active and QA.scenario == "campaign-stage":
		_selected_idx = 4
	else:
		_selected_idx = clampi(int(_progress.get("unlocked", 1)) - 1, 0, maxi(0, _stages.size() - 1))

	if Portraits != null and not Portraits.portrait_ready.is_connected(_on_portrait_ready):
		Portraits.portrait_ready.connect(_on_portrait_ready)

	_build_ui()
	_refresh_all()
	resized.connect(_on_viewport_resized)
	call_deferred("_on_viewport_resized")


func _exit_tree() -> void:
	if Portraits != null and Portraits.portrait_ready.is_connected(_on_portrait_ready):
		Portraits.portrait_ready.disconnect(_on_portrait_ready)


func _process(delta: float) -> void:
	if QA != null and QA.active:
		return
	_pulse_t += delta
	for n: Control in _node_ctrls:
		if is_instance_valid(n):
			n.queue_redraw()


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
	hdr_panel.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#4A3626"), Color("#FACC15"), Color("#1E140C"), 3, 0, 14, 6))
	main_vb.add_child(hdr_panel)

	var hdr_hb: HBoxContainer = HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 12)
	hdr_panel.add_child(hdr_hb)

	var back_btn: CcBevelButton = CcBevelButton.new("← SẢNH", "purple", 10.0)
	back_btn.custom_minimum_size = Vector2(124.0, 40.0)
	back_btn.add_theme_font_size_override("font_size", 15)
	back_btn.pressed.connect(func() -> void:
		if Session != null:
			Session.end_campaign_run()
		Router.go("lobby")
	)
	hdr_hb.add_child(back_btn)

	var title_rib: CcRibbonHeader = CcRibbonHeader.new("CHIẾN DỊCH ELYNDRA", "gold")
	title_rib.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_rib.custom_minimum_size = Vector2(260.0, 40.0)
	hdr_hb.add_child(title_rib)

	var star_pill: PanelContainer = PanelContainer.new()
	star_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	star_pill.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#1A1330"), Color("#FACC15"), Color("#0B0816"), 2, 10, 14, 5))
	hdr_hb.add_child(star_pill)

	var star_hb: HBoxContainer = HBoxContainer.new()
	star_hb.add_theme_constant_override("separation", 6)
	star_pill.add_child(star_hb)

	var star_icon: Control = Control.new()
	star_icon.custom_minimum_size = Vector2(20.0, 20.0)
	star_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	star_icon.draw.connect(func() -> void:
		_draw_star_poly(star_icon, star_icon.size * 0.5, 9.0, true)
	)
	star_hb.add_child(star_icon)

	_header_stars_lbl = Label.new()
	_header_stars_lbl.text = "0 / 30 ★"
	_header_stars_lbl.add_theme_font_size_override("font_size", 16)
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
	det_vb.add_theme_constant_override("separation", 8)
	_detail_scroll.add_child(det_vb)

	# Detail Top: Boss Portrait + Name + Difficulty
	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 10)
	det_vb.add_child(top_hb)

	_det_portrait_frame = PanelContainer.new()
	_det_portrait_frame.custom_minimum_size = Vector2(88.0, 108.0)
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
	_det_stage_lbl.add_theme_font_size_override("font_size", 17)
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
	_det_phases_vb.add_theme_constant_override("separation", 4)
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
	_det_play_btn.custom_minimum_size = Vector2(0.0, 56.0)
	_det_play_btn.add_theme_font_size_override("font_size", 21)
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
				if f_b == null:
					return
				var cx_b: float = node_sz.x * 0.5
				var badge_r: Rect2 = Rect2(cx_b - 19.0, 58.0, 38.0, 16.0)
				badge_ov.draw_rect(badge_r, Color("#09070FF2"))
				badge_ov.draw_rect(badge_r, Color("#FACC15"), false, 1.4)
				badge_ov.draw_string(f_b, badge_r.position + Vector2(0.0, 12.5), "Ải %d" % (idx_cap + 1), HORIZONTAL_ALIGNMENT_CENTER, badge_r.size.x, 10, Color("#FEF08A"))
			)
			holder.add_child(badge_ov)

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

	# Chapter 1 (Whispering Forest) top backdrop & Chapter 2 (Void Fortress) bottom backdrop
	var split_y: float = s.y * 0.48
	CcDraw.draw_grad_poly(
		_map_canvas,
		PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0.0), Vector2(s.x, split_y), Vector2(0.0, split_y)]),
		Color("#132A24"),
		Color("#102026"),
	)
	CcDraw.draw_grad_poly(
		_map_canvas,
		PackedVector2Array([Vector2(0.0, split_y), Vector2(s.x, split_y), s, Vector2(0.0, s.y)]),
		Color("#1D1128"),
		Color("#2A0F20"),
	)
	# Subtle stone divider ridge between Chapters
	_map_canvas.draw_line(Vector2(18.0, split_y), Vector2(s.x - 18.0, split_y), Color(0.98, 0.80, 0.22, 0.22), 2.0, true)

	# Chapter Banner Labels
	var f_bold: Font = ThemeFactory.font_bold()
	if f_bold != null:
		_draw_chapter_tag(Vector2(16.0, 12.0), "CHƯƠNG 1 · RỪNG THÌ THẦM", Color("#22C55E"), f_bold)
		_draw_chapter_tag(Vector2(16.0, split_y + 12.0), "CHƯƠNG 2 · PHÁO ĐÀI HƯ KHÔNG", Color("#A855F7"), f_bold)

	# Winding Stone Path between nodes 0..9
	var unlocked: int = int(_progress.get("unlocked", 1))
	for i: int in range(MAP_COORDS.size() - 1):
		var p0: Vector2 = Vector2(MAP_COORDS[i].x * s.x, MAP_COORDS[i].y * s.y)
		var p1: Vector2 = Vector2(MAP_COORDS[i + 1].x * s.x, MAP_COORDS[i + 1].y * s.y)
		var mid: Vector2 = (p0 + p1) * 0.5
		var perp: Vector2 = Vector2(-(p1.y - p0.y), p1.x - p0.x).normalized()
		var ctrl: Vector2 = mid + perp * (24.0 if i % 2 == 0 else -24.0)
		var pts: PackedVector2Array = PackedVector2Array()
		for step: int in range(15):
			var t: float = float(step) / 14.0
			pts.append(p0.lerp(ctrl, t).lerp(ctrl.lerp(p1, t), t))

		var seg_unlocked: bool = (i + 1) < unlocked
		_map_canvas.draw_polyline(pts, Color("#09070F"), 16.0, true)
		_map_canvas.draw_polyline(pts, Color("#B4842C") if seg_unlocked else Color("#333B4F"), 10.0, true)
		if seg_unlocked:
			_map_canvas.draw_polyline(pts, Color("#FEF08A"), 3.0, true)


func _draw_chapter_tag(pos: Vector2, title: String, accent: Color, f_bold: Font) -> void:
	var r: Rect2 = Rect2(pos, Vector2(268.0, 28.0))
	var pts: PackedVector2Array = CcDraw.chamfer_poly(r, 7.0)
	_map_canvas.draw_colored_polygon(pts, Color("#0C0916D8"))
	_map_canvas.draw_polyline(CcDraw.close_polyline(pts), accent, 1.8, true)
	_map_canvas.draw_string_outline(f_bold, pos + Vector2(12.0, 19.0), title, HORIZONTAL_ALIGNMENT_LEFT, 248.0, 12, 4, Color("#09070F"))
	_map_canvas.draw_string(f_bold, pos + Vector2(12.0, 19.0), title, HORIZONTAL_ALIGNMENT_LEFT, 248.0, 12, accent.lightened(0.32))


func _draw_stage_node(ctrl: Control, idx: int) -> void:
	if idx < 0 or idx >= _stages.size():
		return
	var st: Dictionary = _stages[idx]
	var is_major: bool = bool(st.get("isMajorBoss", false))
	var unlocked: int = int(_progress.get("unlocked", 1))
	var stars_arr: Array = _progress.get("stars", []) as Array
	var cleared_arr: Array = _progress.get("cleared", []) as Array
	var is_locked: bool = idx >= unlocked
	var is_cleared: bool = bool(cleared_arr[idx]) if idx < cleared_arr.size() else false
	var earned_stars: int = clampi(int(stars_arr[idx]), 0, 3) if idx < stars_arr.size() else 0
	var is_current: bool = (not is_locked) and (not is_cleared)
	var is_selected: bool = (idx == _selected_idx)

	var c: Vector2 = Vector2(ctrl.size.x * 0.5, 40.0 if is_major else 32.0)
	var rad: float = 32.0 if is_major else 24.0

	# Selected target halo or pulsing current-frontier aura
	if is_selected:
		ctrl.draw_arc(c, rad + 9.0, 0.0, TAU, 32, Color("#FDE047"), 3.2, true)
		ctrl.draw_circle(c, rad + 6.0, Color(0.98, 0.88, 0.25, 0.18))
	elif is_current:
		var pulse: float = 0.72 if (QA != null and QA.active) else (0.55 + 0.45 * sin(_pulse_t * 4.2))
		ctrl.draw_circle(c, rad + 8.0 + pulse * 4.0, Color(0.22, 0.74, 0.97, 0.24 * pulse))
		ctrl.draw_arc(c, rad + 5.0 + pulse * 3.0, 0.0, TAU, 28, Color("#38BDF8"), 2.2, true)

	# Drop shadow
	ctrl.draw_circle(c + Vector2(0.0, 4.0), rad, Color(0.0, 0.0, 0.0, 0.58))

	# Outer rim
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

	# Major boss portrait tint & crown spike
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

	# Stage number or lock badge
	var f_bold: Font = ThemeFactory.font_bold()
	if is_locked:
		# Padlock silhouette
		var lc: Vector2 = c + Vector2(0.0, 2.0)
		ctrl.draw_arc(lc + Vector2(0.0, -5.0), 6.0, PI, TAU, 10, Color("#CBD5E1"), 2.4, true)
		ctrl.draw_rect(Rect2(lc.x - 8.0, lc.y - 4.0, 16.0, 12.0), Color("#64748B"))
		ctrl.draw_rect(Rect2(lc.x - 8.0, lc.y - 4.0, 16.0, 12.0), Color("#09070F"), false, 1.5)
	elif not is_major and f_bold != null:
		var num_s: String = str(idx + 1)
		ctrl.draw_string_outline(f_bold, Vector2(0.0, c.y + 7.0), num_s, HORIZONTAL_ALIGNMENT_CENTER, ctrl.size.x, 20, 5, Color("#09070F"))
		ctrl.draw_string(f_bold, Vector2(0.0, c.y + 7.0), num_s, HORIZONTAL_ALIGNMENT_CENTER, ctrl.size.x, 20, Color("#FFFFFF"))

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


static func _draw_star_poly(ci: CanvasItem, center: Vector2, r_out: float, lit: bool) -> void:
	var r_in: float = r_out * 0.44
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(10):
		var ang: float = -PI * 0.5 + float(i) * (PI / 5.0)
		var rad: float = r_out if i % 2 == 0 else r_in
		pts.append(center + Vector2(cos(ang), sin(ang)) * rad)
	ci.draw_colored_polygon(CcDraw.shift_poly(pts, Vector2(0.0, 1.5)), Color(0.0, 0.0, 0.0, 0.55))
	if lit:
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


func _refresh_all() -> void:
	var stars_arr: Array = _progress.get("stars", []) as Array
	var total_stars: int = 0
	for sv: Variant in stars_arr:
		total_stars += clampi(int(sv), 0, 3)
	if _header_stars_lbl != null:
		_header_stars_lbl.text = "%d / 30 ★" % total_stars

	for n: Control in _node_ctrls:
		if is_instance_valid(n):
			n.queue_redraw()
	if _map_canvas != null:
		_map_canvas.queue_redraw()
	_refresh_detail_panel()


func _refresh_detail_panel() -> void:
	if _stages.is_empty() or _selected_idx < 0 or _selected_idx >= _stages.size():
		return
	var st: Dictionary = _stages[_selected_idx]
	var unlocked: int = int(_progress.get("unlocked", 1))
	var stars_arr: Array = _progress.get("stars", []) as Array
	var cleared_arr: Array = _progress.get("cleared", []) as Array
	var is_locked: bool = _selected_idx >= unlocked
	var is_cleared: bool = bool(cleared_arr[_selected_idx]) if _selected_idx < cleared_arr.size() else false
	var best_stars: int = clampi(int(stars_arr[_selected_idx]), 0, 3) if _selected_idx < stars_arr.size() else 0

	var boss_id: String = str(st.get("bossHero", "solan"))
	_det_portrait_id = boss_id
	if Portraits != null:
		_det_portrait.texture = Portraits.get_portrait(boss_id)
	var boss_col: Color = Color("#FACC15") if bool(st.get("isMajorBoss", false)) else Color("#38BDF8")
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
	_det_mult_lbl.text = "Boss HP x%.1f · ATK x%.2f · Trụ x%.2f" % [
		float(st.get("bossHpMult", 1.0)),
		float(st.get("bossAtkMult", 1.0)),
		float(st.get("towerHpMult", 1.0)),
	]

	# Enemy Deck unique mini-icons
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
		var border_c: Color = Color("#38BDF8") if is_sp else CardView.border_for_rarity(CardView.rarity_for_cost(int(GameData.get_hero(cid).get("cost", 3)) if GameData != null else 3))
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

	# Boss Phases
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
			ph_l.add_theme_color_override("font_color", Color("#FED7AA"))
			_det_phases_vb.add_child(ph_l)

	# Rewards preview (First Clear vs 30% Repeat Clear)
	var rwd: Dictionary = st.get("rewards", {}) as Dictionary
	var g0: int = int(rwd.get("gold", 0))
	var m0: int = int(rwd.get("gems", 0))
	var x0: int = int(rwd.get("xp", 0))
	var g1: int = int(round(float(g0) * 0.3))
	var m1: int = int(round(float(m0) * 0.3))
	var x1: int = int(round(float(x0) * 0.3))

	_det_rwd_first_lbl.text = "%sLần đầu: +%d Vàng · +%d Ngọc · +%d XP" % ["[Chưa nhận] " if not is_cleared else "[Đã nhận] ", g0, m0, x0]
	_det_rwd_repeat_lbl.text = "Tái đấu (30%%): +%d Vàng · +%d Ngọc · +%d XP" % [g1, m1, x1]

	# Play CTA
	_det_play_btn.disabled = is_locked
	if is_locked:
		_det_play_btn.text = "CHƯA MỞ KHÓA"
		_det_play_btn.configure("purple")
		_det_play_btn.set_sparkle(false)
	else:
		_det_play_btn.text = "XUẤT TRẬN"
		_det_play_btn.configure("green")
		_det_play_btn.set_sparkle(true)


func _on_play_pressed() -> void:
	if Session == null:
		return
	if Session.start_campaign_stage(_selected_idx):
		Router.go("mulligan")


func _register_portrait_watch(hid: String, tr: TextureRect) -> void:
	if not _portrait_watchers.has(hid):
		_portrait_watchers[hid] = []
	(_portrait_watchers[hid] as Array).append(tr)


func _on_portrait_ready(hid: String, tex: Texture2D) -> void:
	if _det_portrait_id == hid and is_instance_valid(_det_portrait):
		_det_portrait.texture = tex
	if _portrait_watchers.has(hid):
		for tr_v: Variant in (_portrait_watchers[hid] as Array):
			var tr: TextureRect = tr_v as TextureRect
			if tr != null and is_instance_valid(tr):
				tr.texture = tex
