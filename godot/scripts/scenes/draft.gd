extends Control
## UI-baseline Castle Crush Ban/Pick Snake Draft vs AI with Side Pillars, Bronze Header,
## Hexagonal Timer Crystal, Stone Team Racks, and Octagonal Bevel CTAs.

const SHADER_PORTRAIT := "res://assets/shaders/ui/card_portrait.gdshader"

var rng: Prng
var draft: DraftState

var _bans_per_side: int = 2
var _selected_bans: Array[String] = []
var _time_left: float = 20.0
var _ai_pending: bool = false
var _ai_delay: float = 0.0
var _is_online_draft: bool = false
var _online_current_side: int = -1
var _online_submitting: bool = false

var _header: CcHeaderBar
var _ally_ribbon: CcRibbonHeader
var _enemy_ribbon: CcRibbonHeader
var _phase_ribbon: CcRibbonHeader
var _timer_crystal: CcManaCrystal
var _action_btn: CcBevelButton
var _quick_btn: CcBevelButton
var _ally_slots: VBoxContainer
var _ally_bans_hb: HBoxContainer
var _ally_syn_flow: HFlowContainer
var _enemy_slots: VBoxContainer
var _enemy_bans_hb: HBoxContainer
var _enemy_syn_flow: HFlowContainer
var _turn_track_ctrl: Control
var _grid: GridContainer
var _hero_views: Dictionary = {}
var _slot_icons: Dictionary = {}
var _portrait_shader: Shader = null
var _tooltip: CardTooltip
var _toast_lbl: Label
var _toast_tw: Tween


func _ready() -> void:
	theme = ThemeFactory.build()
	if ResourceLoader.exists(SHADER_PORTRAIT):
		_portrait_shader = load(SHADER_PORTRAIT) as Shader
	var seed_val: int = Session.match_seed if Session != null else 2026
	if QA != null and QA.active:
		seed_val = 2026
	rng = Prng.new(seed_val)
	draft = DraftState.new(GameData.content, rng.next_float)
	_bans_per_side = _max_bans_per_side()
	_is_online_draft = (PvpClient != null and PvpClient.is_room_active() and str(PvpClient.packet.get("mode", "")) == "draft" and (QA == null or not QA.active))
	if Portraits != null and not Portraits.portrait_ready.is_connected(_on_slot_portrait_ready):
		Portraits.portrait_ready.connect(_on_slot_portrait_ready)
	if GameData != null and not GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.connect(_on_content_reloaded)

	_build_ui()
	if _is_online_draft:
		_quick_btn.visible = false
		if not PvpClient.room_updated.is_connected(_on_online_draft_packet):
			PvpClient.room_updated.connect(_on_online_draft_packet)
		_sync_from_online_packet(PvpClient.packet)
		return

	if QA != null and QA.active:
		var qa_bans: int = _max_bans_per_side()
		if QA.scenario == "draft-ban" and qa_bans > 0:
			var sorted_h: Array = GameData.heroes_list.duplicate()
			sorted_h = StableSort.sort_cmp(sorted_h, func(a: Dictionary, b: Dictionary) -> float:
				return float(b.get("cost", 0)) - float(a.get("cost", 0))
			)
			_selected_bans.clear()
			for bi: int in range(mini(qa_bans, sorted_h.size())):
				_selected_bans.append(str((sorted_h[bi] as Dictionary)["id"]))
		elif QA.scenario == "draft-pick":
			if draft.phase == "ban":
				var b0: Array[String] = DraftState.ai_draft_bans(GameData.content, qa_bans, rng.next_float)
				var b1: Array[String] = DraftState.ai_draft_bans(GameData.content, qa_bans, rng.next_float)
				draft.submit_bans(0, b0)
				draft.submit_bans(1, b1)
			while draft.phase == "pick" and draft.turn < 4:
				var side: int = draft.current_side()
				draft.pick(side, DraftState.ai_draft_choice(draft, side, GameData.content, rng.next_float))

	_reset_phase_timer()
	_refresh_ui()
	_check_ai_turn()


func _process(delta: float) -> void:
	if QA != null and QA.active:
		return
	if _is_online_draft:
		_time_left = maxf(0.0, _time_left - delta)
		if _timer_crystal != null:
			_timer_crystal.set_state(maxi(0, int(ceil(_time_left))), true, false)
		return
	if draft == null or draft.phase == "done":
		return
	if _ai_pending:
		_ai_delay -= delta
		if _ai_delay <= 0.0:
			_ai_pending = false
			if draft.phase == "pick" and draft.current_side() == 1:
				var pick_id: String = DraftState.ai_draft_choice(draft, 1, GameData.content, rng.next_float)
				draft.pick(1, pick_id)
				_reset_phase_timer()
				_refresh_ui()
				_check_ai_turn()
		return

	_time_left -= delta
	if _timer_crystal != null:
		_timer_crystal.set_state(maxi(0, int(ceil(_time_left))), true, false)
	if _time_left <= 0.0:
		if draft.phase == "ban":
			lock_bans()
		elif draft.phase == "pick" and draft.current_side() == 0:
			var auto_id: String = DraftState.ai_draft_choice(draft, 0, GameData.content, rng.next_float)
			draft.pick(0, auto_id)
			_reset_phase_timer()
			_refresh_ui()
			_check_ai_turn()


func _build_ui() -> void:
	var bg: Control = Control.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.draw.connect(_draw_war_table_bg.bind(bg))
	add_child(bg)

	add_child(CcSidePillars.new(0, 1, 58.0))

	_header = CcHeaderBar.new(true, "ĐẤU TRƯỜNG CẤM & CHỌN")
	_header.refresh_from_session("ĐẤU TRƯỜNG CẤM & CHỌN")
	_header.left_pressed.connect(func() -> void: Router.go("lobby"))
	add_child(_header)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 64)
	margin.add_theme_constant_override("margin_right", 64)
	margin.add_theme_constant_override("margin_top", 62)
	margin.add_theme_constant_override("margin_bottom", 8)
	add_child(margin)

	var main_vb: VBoxContainer = VBoxContainer.new()
	main_vb.add_theme_constant_override("separation", 5)
	margin.add_child(main_vb)

	# Sub-header: Crimson/Gold Phase Ribbon + Snake Turn Pips + Mana Timer Crystal + Quick Finish CTA
	var sub_bar: HBoxContainer = HBoxContainer.new()
	sub_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	sub_bar.add_theme_constant_override("separation", 10)
	main_vb.add_child(sub_bar)

	_phase_ribbon = CcRibbonHeader.new("GIAI ĐOẠN CẤM TƯỚNG — CHỌN TỐI ĐA 2", "crimson")
	_phase_ribbon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_phase_ribbon.custom_minimum_size = Vector2(360.0, 40.0)
	sub_bar.add_child(_phase_ribbon)

	_turn_track_ctrl = Control.new()
	_turn_track_ctrl.custom_minimum_size = Vector2(236.0, 38.0)
	_turn_track_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_turn_track_ctrl.draw.connect(_draw_snake_turn_track)
	sub_bar.add_child(_turn_track_ctrl)

	_timer_crystal = CcManaCrystal.new(20, true)
	_timer_crystal.custom_minimum_size = Vector2(44.0, 44.0)
	_timer_crystal.font_px = 17
	sub_bar.add_child(_timer_crystal)

	_quick_btn = CcBevelButton.new("CHỌN NHANH", "amber", 10.0)
	_quick_btn.custom_minimum_size = Vector2(142.0, 42.0)
	_quick_btn.add_theme_font_size_override("font_size", 15)
	_quick_btn.pressed.connect(quick_finish)
	sub_bar.add_child(_quick_btn)

	# Middle 3-Column Split: Ally Royal Sapphire Rack | 20-Hero Stone Vault | Enemy Crimson Rack
	var mid_hb: HBoxContainer = HBoxContainer.new()
	mid_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_theme_constant_override("separation", 8)
	main_vb.add_child(mid_hb)

	# Ally Rack
	var ally_panel: PanelContainer = PanelContainer.new()
	ally_panel.custom_minimum_size = Vector2(188.0, 0.0)
	ally_panel.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#1B2842"), Color("#38BDF8"), Color("#0D1526"), 3, 10, 8, 8))
	mid_hb.add_child(ally_panel)
	var ally_vb: VBoxContainer = VBoxContainer.new()
	ally_vb.add_theme_constant_override("separation", 4)
	ally_panel.add_child(ally_vb)
	var a_rib: CcRibbonHeader = CcRibbonHeader.new("🛡 ĐỘI TA", "gold")
	_ally_ribbon = a_rib
	a_rib.custom_minimum_size = Vector2(160.0, 28.0)
	ally_vb.add_child(a_rib)

	_ally_bans_hb = HBoxContainer.new()
	_ally_bans_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_ally_bans_hb.add_theme_constant_override("separation", 6)
	ally_vb.add_child(_ally_bans_hb)

	_ally_slots = VBoxContainer.new()
	_ally_slots.alignment = BoxContainer.ALIGNMENT_CENTER
	_ally_slots.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ally_slots.add_theme_constant_override("separation", 4)
	ally_vb.add_child(_ally_slots)

	_ally_syn_flow = HFlowContainer.new()
	_ally_syn_flow.alignment = FlowContainer.ALIGNMENT_CENTER
	_ally_syn_flow.add_theme_constant_override("h_separation", 4)
	_ally_syn_flow.add_theme_constant_override("v_separation", 3)
	ally_vb.add_child(_ally_syn_flow)

	# Center Hero Vault with Corner Rivets
	var center_panel: PanelContainer = PanelContainer.new()
	center_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_panel.add_theme_stylebox_override("panel", ThemeFactory.stone_rack_style())
	mid_hb.add_child(center_panel)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_panel.add_child(scroll)

	var vault_rivets: Control = Control.new()
	vault_rivets.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vault_rivets.draw.connect(func() -> void:
		var vs: Vector2 = vault_rivets.size
		for rp: Vector2 in [Vector2(-2.0, -2.0), Vector2(vs.x + 2.0, -2.0), Vector2(-2.0, vs.y + 2.0), Vector2(vs.x + 2.0, vs.y + 2.0)]:
			CcDraw.draw_rivet(vault_rivets, rp, 3.8, true)
	)
	center_panel.add_child(vault_rivets)

	var grid_wrap: CenterContainer = CenterContainer.new()
	grid_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid_wrap)

	var grid_pad: MarginContainer = MarginContainer.new()
	grid_pad.add_theme_constant_override("margin_left", 6)
	grid_pad.add_theme_constant_override("margin_right", 6)
	grid_pad.add_theme_constant_override("margin_top", 8)
	grid_pad.add_theme_constant_override("margin_bottom", 4)
	grid_wrap.add_child(grid_pad)

	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 6)
	grid_pad.add_child(_grid)

	scroll.resized.connect(func() -> void:
		if scroll.size.x > 200.0:
			_grid.columns = clampi(int(floor((scroll.size.x - 16.0) / 146.0)), 5, 7)
	)

	var hero_idx: int = 0
	var is_interactive: bool = (QA == null or not QA.active) and DisplayServer.get_name() != "headless"
	for h: Dictionary in GameData.heroes_list:
		var hid: String = str(h.get("id", ""))
		var cv: CardView = CardView.new()
		_grid.add_child(cv)
		cv.setup(hid, -1, false, Vector2(102.0, 120.0))
		cv.pivot_offset = Vector2(51.0, 60.0)
		cv.set_interactive(true)
		cv.tapped.connect(_on_hero_tapped)
		cv.long_pressed.connect(func(c: CardView) -> void:
			if _tooltip != null:
				_tooltip.show_for(c.card_id)
		)
		_hero_views[hid] = cv
		if is_interactive:
			cv.scale = Vector2(0.72, 0.72)
			cv.modulate.a = 0.0
			var pop_tw: Tween = cv.create_tween()
			pop_tw.tween_interval(float(hero_idx) * 0.016)
			pop_tw.tween_property(cv, "modulate:a", 1.0, 0.12)
			pop_tw.parallel().tween_property(cv, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		hero_idx += 1

	# Enemy Rack
	var enemy_panel: PanelContainer = PanelContainer.new()
	enemy_panel.custom_minimum_size = Vector2(188.0, 0.0)
	enemy_panel.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#381926"), Color("#EF4444"), Color("#1C0B13"), 3, 10, 8, 8))
	mid_hb.add_child(enemy_panel)
	var enemy_vb: VBoxContainer = VBoxContainer.new()
	enemy_vb.add_theme_constant_override("separation", 4)
	enemy_panel.add_child(enemy_vb)
	var e_rib: CcRibbonHeader = CcRibbonHeader.new("⚔ ĐỘI ĐỊCH", "crimson")
	_enemy_ribbon = e_rib
	e_rib.custom_minimum_size = Vector2(160.0, 28.0)
	enemy_vb.add_child(e_rib)

	_enemy_bans_hb = HBoxContainer.new()
	_enemy_bans_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_enemy_bans_hb.add_theme_constant_override("separation", 6)
	enemy_vb.add_child(_enemy_bans_hb)

	_enemy_slots = VBoxContainer.new()
	_enemy_slots.alignment = BoxContainer.ALIGNMENT_CENTER
	_enemy_slots.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_enemy_slots.add_theme_constant_override("separation", 4)
	enemy_vb.add_child(_enemy_slots)

	_enemy_syn_flow = HFlowContainer.new()
	_enemy_syn_flow.alignment = FlowContainer.ALIGNMENT_CENTER
	_enemy_syn_flow.add_theme_constant_override("h_separation", 4)
	_enemy_syn_flow.add_theme_constant_override("v_separation", 3)
	enemy_vb.add_child(_enemy_syn_flow)

	# Bottom Octagonal Action CTA + Helper Hint
	var bottom_hb: HBoxContainer = HBoxContainer.new()
	bottom_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_hb.add_theme_constant_override("separation", 16)
	main_vb.add_child(bottom_hb)

	var hint_lbl: Label = Label.new()
	hint_lbl.text = "💡 Giữ lì thẻ tướng bất kỳ để xem Kỹ năng & Tộc/Hệ"
	hint_lbl.add_theme_font_size_override("font_size", 13)
	hint_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
	bottom_hb.add_child(hint_lbl)

	_action_btn = CcBevelButton.new("KHÓA CẤM (0/2)", "purple", 16.0)
	_action_btn.custom_minimum_size = Vector2(264.0, 52.0)
	_action_btn.add_theme_font_size_override("font_size", 20)
	_action_btn.pressed.connect(_on_action_pressed)
	bottom_hb.add_child(_action_btn)

	_toast_lbl = Label.new()
	_toast_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_lbl.offset_top = 68.0
	_toast_lbl.offset_left = -240.0
	_toast_lbl.offset_right = 240.0
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.modulate.a = 0.0
	_toast_lbl.add_theme_color_override("font_color", Color("#FCA5A5"))
	add_child(_toast_lbl)

	_tooltip = CardTooltip.new()
	add_child(_tooltip)


func _exit_tree() -> void:
	if PvpClient != null and PvpClient.room_updated.is_connected(_on_online_draft_packet):
		PvpClient.room_updated.disconnect(_on_online_draft_packet)
	if Portraits != null and Portraits.portrait_ready.is_connected(_on_slot_portrait_ready):
		Portraits.portrait_ready.disconnect(_on_slot_portrait_ready)
	if GameData != null and GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.disconnect(_on_content_reloaded)


func _on_content_reloaded(_revision: int = -1) -> void:
	if GameData != null and draft != null:
		draft.content = GameData.content
		draft.gameplay = GameData.content.get("gameplay", {}) as Dictionary
		draft.arena = draft.gameplay.get("arena", {}) as Dictionary
	_bans_per_side = _max_bans_per_side()
	while _selected_bans.size() > _bans_per_side:
		_selected_bans.pop_back()
	if _header != null:
		_header.refresh_from_session("ĐẤU TRƯỜNG CẤM & CHỌN")
	for hid_var: Variant in _hero_views.keys():
		var hid: String = str(hid_var)
		var cv: CardView = _hero_views[hid] as CardView
		if cv != null and is_instance_valid(cv):
			cv.setup(hid, -1, false, Vector2(102.0, 120.0))
			cv.pivot_offset = Vector2(51.0, 60.0)
			cv.set_interactive(true)
	_refresh_ui()


func _draw_war_table_bg(bg: Control) -> void:
	var s: Vector2 = bg.size
	if s.x <= 4.0 or s.y <= 4.0:
		return
	CcDraw.draw_grad_poly(
		bg,
		PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0.0), s, Vector2(0.0, s.y)]),
		Color("#19122A"),
		Color("#0A0813"),
	)

	# Sapphire-left vs Crimson-right Heraldic Radial Glows framing Ally & Enemy Racks
	var left_c: Vector2 = Vector2(s.x * 0.13, s.y * 0.53)
	var right_c: Vector2 = Vector2(s.x * 0.87, s.y * 0.53)
	var herald_radii: Array[float] = [360.0, 255.0, 165.0, 90.0]
	var herald_alphas: Array[float] = [0.045, 0.07, 0.095, 0.12]
	for gi: int in range(herald_radii.size()):
		var rad_g: float = herald_radii[gi]
		var a_g: float = herald_alphas[gi]
		bg.draw_circle(left_c, rad_g, Color(0.10, 0.52, 0.96, a_g))
		bg.draw_circle(right_c, rad_g, Color(0.92, 0.15, 0.24, a_g))

	# Tactical Arcane War-Table Compass Rings & Astrolabe Crosshairs
	var c: Vector2 = s * 0.5 + Vector2(0.0, 22.0)
	bg.draw_line(c + Vector2(-340.0, 0.0), c + Vector2(340.0, 0.0), Color(0.98, 0.80, 0.25, 0.045), 1.2, true)
	bg.draw_line(c + Vector2(0.0, -245.0), c + Vector2(0.0, 245.0), Color(0.98, 0.80, 0.25, 0.045), 1.2, true)
	bg.draw_arc(c, 195.0, 0.0, TAU, 64, Color(0.98, 0.80, 0.24, 0.075), 1.8, true)
	bg.draw_arc(c, 265.0, 0.0, TAU, 64, Color(0.22, 0.74, 0.97, 0.065), 1.6, true)
	bg.draw_arc(c, 335.0, PI * 0.55, PI * 1.45, 48, Color(0.22, 0.74, 0.97, 0.08), 2.0, true)
	bg.draw_arc(c, 335.0, -PI * 0.45, PI * 0.45, 48, Color(0.94, 0.24, 0.30, 0.08), 2.0, true)

	for ti: int in range(24):
		var ang: float = float(ti) * (TAU / 24.0)
		var dir: Vector2 = Vector2(cos(ang), sin(ang))
		var is_cardinal: bool = (ti % 6 == 0)
		var r0: float = 250.0 if is_cardinal else 257.0
		var tick_col: Color = Color(0.99, 0.84, 0.34, 0.12 if is_cardinal else 0.06)
		bg.draw_line(c + dir * r0, c + dir * 265.0, tick_col, 2.0 if is_cardinal else 1.1, true)
		if is_cardinal:
			var tip: Vector2 = c + dir * 204.0
			var perp: Vector2 = Vector2(-dir.y, dir.x)
			bg.draw_colored_polygon(PackedVector2Array([
				tip + dir * 7.0,
				tip + perp * 4.5,
				tip - dir * 5.0,
				tip - perp * 4.5,
			]), Color(0.99, 0.82, 0.30, 0.11))


func _effective_current_side() -> int:
	return _online_current_side if _is_online_draft else draft.current_side()


func _on_online_draft_packet(pkt: Dictionary) -> void:
	_sync_from_online_packet(pkt)


func _sync_from_online_packet(pkt: Dictionary) -> void:
	if pkt.is_empty():
		return
	if not pkt.has("draft") and pkt.get("state", null) is Dictionary:
		if Session != null:
			Session.active_battle = null
		Router.go("mulligan")
		return
	var dv_var: Variant = pkt.get("draft", null)
	if not (dv_var is Dictionary):
		return
	var dv: Dictionary = dv_var as Dictionary
	draft.phase = str(dv.get("phase", draft.phase))
	draft.turn = int(dv.get("turn", draft.turn))
	var cs_var: Variant = dv.get("currentSide", null)
	_online_current_side = int(cs_var) if cs_var != null else -1
	if dv.get("banSubmitted", null) is Array and (dv["banSubmitted"] as Array).size() >= 2:
		draft.ban_submitted[0] = bool((dv["banSubmitted"] as Array)[0])
		draft.ban_submitted[1] = bool((dv["banSubmitted"] as Array)[1])
	if dv.get("bans", null) is Array and (dv["bans"] as Array).size() >= 2:
		(draft.bans[0] as Array).clear()
		for b0: Variant in ((dv["bans"] as Array)[0] as Array):
			(draft.bans[0] as Array).append(str(b0))
		(draft.bans[1] as Array).clear()
		for b1: Variant in ((dv["bans"] as Array)[1] as Array):
			(draft.bans[1] as Array).append(str(b1))
	if dv.get("picks", null) is Array and (dv["picks"] as Array).size() >= 2:
		(draft.picks[0] as Array).clear()
		for p0: Variant in ((dv["picks"] as Array)[0] as Array):
			(draft.picks[0] as Array).append(str(p0))
		(draft.picks[1] as Array).clear()
		for p1: Variant in ((dv["picks"] as Array)[1] as Array):
			(draft.picks[1] as Array).append(str(p1))
	if pkt.has("draftSeconds"):
		_time_left = float(pkt.get("draftSeconds", 15.0))
	_refresh_ui()


func _on_hero_tapped(cv: CardView) -> void:
	if _online_submitting:
		return
	var hid: String = cv.card_id
	if draft.phase == "ban":
		if _is_online_draft and draft.ban_submitted[0]:
			_show_toast("Đã khóa lượt cấm, đang chờ đối thủ.")
			return
		var max_bans: int = _max_bans_per_side()
		if _selected_bans.has(hid):
			_selected_bans.erase(hid)
		elif _selected_bans.size() < max_bans:
			_selected_bans.append(hid)
		else:
			if (QA == null or not QA.active) and DisplayServer.get_name() != "headless":
				UiFx.shake_control(cv, 5.0, 0.18)
			_show_toast("Tối đa %d tướng cấm." % max_bans)
		_refresh_ui()
	elif draft.phase == "pick":
		if _effective_current_side() != 0:
			_show_toast("Đang chờ lượt đối thủ.")
			return
		if _is_online_draft:
			_submit_online_pick(hid)
			return
		var err: String = draft.pick(0, hid)
		if err != "":
			_show_toast(err)
			return
		if AudioBus != null:
			AudioBus.play_sfx("res://assets/audio/sfx/ui_confirm.wav", 0.04, -4.0)
		_reset_phase_timer()
		_refresh_ui()
		_check_ai_turn()


func _submit_online_pick(hid: String) -> void:
	_online_submitting = true
	var err: String = await PvpClient.send_draft_pick(hid)
	_online_submitting = false
	if not is_inside_tree():
		return
	if err != "":
		_show_toast(err)
	elif AudioBus != null:
		AudioBus.play_sfx("res://assets/audio/sfx/ui_confirm.wav", 0.04, -4.0)


func _submit_online_bans() -> void:
	_online_submitting = true
	var err: String = await PvpClient.send_draft_bans(_selected_bans)
	_online_submitting = false
	if not is_inside_tree():
		return
	if err != "":
		_show_toast(err)
	else:
		_refresh_ui()


func _on_action_pressed() -> void:
	if draft.phase == "ban":
		lock_bans()
	elif draft.phase == "done":
		proceed_to_mulligan()


func lock_bans() -> void:
	if draft.phase != "ban":
		return
	if _is_online_draft:
		if not draft.ban_submitted[0] and not _online_submitting:
			_submit_online_bans()
		return
	var ai_bans: Array[String] = DraftState.ai_draft_bans(
		GameData.content,
		_max_bans_per_side(),
		rng.next_float,
	)
	draft.submit_bans(0, _selected_bans)
	draft.submit_bans(1, ai_bans)
	if (QA == null or not QA.active) and DisplayServer.get_name() != "headless" and _max_bans_per_side() > 0:
		UiFx.shake_control(_ally_bans_hb, 6.0, 0.22)
		UiFx.shake_control(_enemy_bans_hb, 6.0, 0.22)
	_reset_phase_timer()
	_refresh_ui()
	_check_ai_turn()


func quick_finish() -> void:
	if draft.phase == "ban":
		var max_b: int = _max_bans_per_side()
		if max_b > 0 and _selected_bans.is_empty():
			_selected_bans = DraftState.ai_draft_bans(GameData.content, max_b, rng.next_float)
		lock_bans()
	while draft.phase == "pick":
		var s: int = draft.current_side()
		var choice: String = DraftState.ai_draft_choice(draft, s, GameData.content, rng.next_float)
		if draft.pick(s, choice) != "":
			break
	_ai_pending = false
	_refresh_ui()


func proceed_to_mulligan() -> void:
	if draft.phase != "done":
		return
	var player_spells: Array[String] = []
	if Session != null:
		for cid: String in Session.get_deck():
			if DrawDeck.is_spell_id(cid) and not player_spells.has(cid):
				player_spells.append(cid)
	if Session != null:
		Session.active_draft = draft
		Session.pending_player_deck = draft.deck(0, player_spells)
		Session.pending_enemy_deck = draft.deck(1)
		Session.active_battle = null
	Router.go("mulligan")


func _check_ai_turn() -> void:
	if draft.phase == "pick" and draft.current_side() == 1:
		if QA != null and QA.active:
			return
		var dc: Dictionary = draft.arena.get("draft", {}) as Dictionary
		_ai_pending = true
		_ai_delay = maxf(0.1, float(dc.get("aiThinkSeconds", 0.6)))


func _reset_phase_timer() -> void:
	var dc: Dictionary = draft.arena.get("draft", {}) as Dictionary
	if draft.phase == "ban":
		_time_left = float(dc.get("banSeconds", 20))
	elif draft.phase == "pick":
		_time_left = float(dc.get("pickSeconds", 20))
	else:
		_time_left = 0.0
	if _timer_crystal != null:
		_timer_crystal.set_state(maxi(0, int(ceil(_time_left))), draft.phase != "done", false)


func _refresh_ui() -> void:
	if draft.phase == "ban":
		if _is_online_draft and draft.ban_submitted[0]:
			_phase_ribbon.title_text = "ĐÃ KHÓA CẤM — ĐANG CHỜ ĐỐI THỦ…"
			_action_btn.visible = false
		else:
			var max_b_ui: int = _max_bans_per_side()
			_phase_ribbon.title_text = "GIAI ĐOẠN CẤM TƯỚNG — CHỌN TỐI ĐA %d" % max_b_ui
			_action_btn.visible = true
			_action_btn.text = "KHÓA CẤM (%d/%d)" % [_selected_bans.size(), max_b_ui]
			_action_btn.configure("purple")
		_phase_ribbon.style_kind = "crimson"
		_phase_ribbon.queue_redraw()
	elif draft.phase == "pick":
		var my_turn: bool = (_effective_current_side() == 0)
		_phase_ribbon.title_text = "LƯỢT CỦA BẠN — CHỌN 1 TƯỚNG" if my_turn else "ĐỐI THỦ ĐANG CHỌN…"
		_phase_ribbon.style_kind = "gold" if my_turn else "crimson"
		_phase_ribbon.queue_redraw()
		_action_btn.visible = false
	else:
		_phase_ribbon.title_text = "ĐÃ CHỐT ĐỘI HÌNH CHIẾN ĐẤU!"
		_phase_ribbon.style_kind = "gold"
		_phase_ribbon.queue_redraw()
		_action_btn.visible = true
		_action_btn.text = "XUẤT TRẬN ▶"
		_action_btn.configure("green")

	for hid_var: Variant in _hero_views.keys():
		var hid: String = str(hid_var)
		var cv: CardView = _hero_views[hid] as CardView
		if draft.bans[0].has(hid) or draft.bans[1].has(hid):
			cv.set_marker("ban")
		elif draft.picks[0].has(hid):
			cv.set_marker("pick_ally")
		elif draft.picks[1].has(hid):
			cv.set_marker("pick_enemy")
		elif draft.phase == "ban" and _selected_bans.has(hid):
			cv.set_marker("selected")
		else:
			cv.set_marker("")

	if _turn_track_ctrl != null:
		_turn_track_ctrl.queue_redraw()
	_slot_icons.clear()
	_fill_ban_badges(_ally_bans_hb, draft.bans[0] if draft.phase != "ban" else _selected_bans)
	_fill_ban_badges(_enemy_bans_hb, draft.bans[1])
	_fill_side_slots(_ally_slots, draft.picks[0], 0)
	_fill_side_slots(_enemy_slots, draft.picks[1], 1)
	_fill_draft_synergies(_ally_syn_flow, draft.picks[0])
	_fill_draft_synergies(_enemy_syn_flow, draft.picks[1])


func _draw_snake_turn_track() -> void:
	if _turn_track_ctrl == null or draft == null:
		return
	var s: Vector2 = _turn_track_ctrl.size
	var order: Array = ((draft.arena.get("draft", {}) as Dictionary).get("order", [0, 1, 1, 0, 0, 1, 1, 0, 0, 1])) as Array
	var n: int = order.size()
	if n <= 0:
		return
	var bg_r: Rect2 = Rect2(Vector2(2.0, 4.0), s - Vector2(4.0, 8.0))
	_turn_track_ctrl.draw_colored_polygon(CcDraw.chamfer_poly(bg_r, 6.0), Color("#130E22E8"))
	_turn_track_ctrl.draw_polyline(CcDraw.close_polyline(CcDraw.chamfer_poly(bg_r, 6.0)), Color("#D97706"), 1.6, true)

	var step_w: float = (s.x - 16.0) / float(n)
	for i: int in range(n):
		var side_i: int = int(order[i])
		var cx: float = 8.0 + step_w * (float(i) + 0.5)
		var cy: float = s.y * 0.5
		var done_step: bool = (draft.phase == "done") or (draft.phase == "pick" and i < draft.turn)
		var cur_step: bool = (draft.phase == "pick" and i == draft.turn)
		var base_c: Color = Color("#38BDF8") if side_i == 0 else Color("#EF4444")
		var r_pip: float = 8.8 if cur_step else 6.6
		if cur_step:
			_turn_track_ctrl.draw_circle(Vector2(cx, cy), 11.5, Color("#FDE047"))
		_turn_track_ctrl.draw_circle(
			Vector2(cx, cy),
			r_pip,
			base_c if (done_step or cur_step) else base_c.darkened(0.62),
		)
		_turn_track_ctrl.draw_arc(Vector2(cx, cy), r_pip, 0.0, TAU, 14, Color("#09070F"), 1.4)
		var f: Font = ThemeFactory.font_bold()
		if f != null:
			var lbl_s: String = "T" if side_i == 0 else "Đ"
			_turn_track_ctrl.draw_string(f, Vector2(cx - 6.0, cy + 3.5), lbl_s, HORIZONTAL_ALIGNMENT_CENTER, 12.0, 9, Color("#FFFFFF") if (done_step or cur_step) else Color("#94A3B8"))


func _fill_ban_badges(hb: HBoxContainer, bans: Array) -> void:
	for ch: Node in hb.get_children():
		ch.queue_free()
	var ban_slots: int = _max_bans_per_side()
	if ban_slots <= 0:
		hb.visible = false
		return
	hb.visible = true
	hb.add_theme_constant_override("separation", 3 if ban_slots >= 5 else (4 if ban_slots == 4 else 6))
	var slot_px: float = 22.0 if ban_slots >= 5 else (26.0 if ban_slots == 4 else 30.0)
	var ban_lbl: Label = Label.new()
	ban_lbl.text = "✕:" if ban_slots >= 5 else "Cấm:"
	ban_lbl.add_theme_font_size_override("font_size", 10 if ban_slots >= 5 else 11)
	ban_lbl.add_theme_color_override("font_color", Color("#FCA5A5"))
	hb.add_child(ban_lbl)
	for i: int in range(ban_slots):
		var slot: PanelContainer = PanelContainer.new()
		slot.custom_minimum_size = Vector2(slot_px, slot_px)
		slot.add_theme_stylebox_override("panel", ThemeFactory._flat(Color("#1A1020"), Color("#EF4444") if i < bans.size() else Color("#475569"), 2, 5, 2, 2))
		hb.add_child(slot)
		if i < bans.size():
			var hid: String = str(bans[i])
			var tr: TextureRect = TextureRect.new()
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tr.modulate = Color(0.85, 0.55, 0.55, 0.90)
			if Portraits != null:
				tr.texture = Portraits.get_portrait(hid)
			_slot_icons["ban_%s_%d" % [hid, hb.get_instance_id()]] = weakref(tr)
			slot.add_child(tr)
			var x_ov: Control = Control.new()
			x_ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
			x_ov.draw.connect(func() -> void:
				var sz: Vector2 = x_ov.size
				x_ov.draw_line(Vector2(3.0, 3.0), sz - Vector2(3.0, 3.0), Color("#EF4444"), 2.2, true)
				x_ov.draw_line(Vector2(sz.x - 3.0, 3.0), Vector2(3.0, sz.y - 3.0), Color("#EF4444"), 2.2, true)
			)
			slot.add_child(x_ov)
		else:
			var dash: Label = Label.new()
			dash.text = "✕"
			dash.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			dash.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			dash.add_theme_font_size_override("font_size", 10 if ban_slots >= 5 else 12)
			dash.add_theme_color_override("font_color", Color("#64748B"))
			slot.add_child(dash)


func _fill_draft_synergies(flow: HFlowContainer, picks: Array) -> void:
	for ch: Node in flow.get_children():
		ch.queue_free()
	if picks.is_empty():
		return
	var counts: Dictionary = {}
	for hid_v: Variant in picks:
		var h: Dictionary = GameData.get_hero(str(hid_v)) if GameData != null else {}
		for k: String in [str(h.get("origin", "")), str(h.get("role", ""))]:
			if k != "":
				counts[k] = int(counts.get(k, 0)) + 1
	var tiers_map: Dictionary = draft.arena.get("tiers", {}) as Dictionary
	var active_syns: Array[Dictionary] = []
	for tid_v: Variant in counts.keys():
		var tid: String = str(tid_v)
		var cnt: int = int(counts[tid])
		var min_req: int = 2
		var t_list: Variant = tiers_map.get(tid, null)
		if t_list is Array and not (t_list as Array).is_empty() and (t_list as Array)[0] is Dictionary:
			min_req = maxi(1, int(((t_list as Array)[0] as Dictionary).get("required", 2)))
		if cnt < min_req or active_syns.size() >= 5:
			continue
		active_syns.append({ "tid": tid, "cnt": cnt })

	var use_compact: bool = active_syns.size() > 3
	for syn: Dictionary in active_syns:
		var tid: String = str(syn["tid"])
		var cnt: int = int(syn["cnt"])
		var is_orig: bool = GameData.traits_origins.has(tid)
		var meta: Dictionary = (GameData.traits_origins.get(tid, {}) if is_orig else GameData.traits_roles.get(tid, {})) as Dictionary
		var t_col: Color = Color(str(meta.get("color", "#FACC15")))
		var pill_p: PanelContainer = PanelContainer.new()
		var sb: StyleBoxFlat = ThemeFactory._flat(Color("#120E1EE8"), t_col, 2, 999, 8 if use_compact else 12, 2 if use_compact else 4)
		pill_p.add_theme_stylebox_override("panel", sb)
		flow.add_child(pill_p)
		var l: Label = Label.new()
		l.text = "%s %d" % [str(meta.get("name", tid)), cnt]
		l.add_theme_font_size_override("font_size", 9 if use_compact else 10)
		l.add_theme_color_override("font_color", t_col.lightened(0.25))
		pill_p.add_child(l)


func _max_bans_per_side() -> int:
	if draft == null:
		return _bans_per_side
	var dc: Dictionary = draft.arena.get("draft", {}) as Dictionary
	_bans_per_side = clampi(int(dc.get("bans", dc.get("bansPerSide", 2))), 0, 6)
	return _bans_per_side


func _fill_side_slots(box: VBoxContainer, picks: Array, side_idx: int) -> void:
	for ch: Node in box.get_children():
		ch.queue_free()
	var total_slots: int = int((draft.arena.get("draft", {}) as Dictionary).get("picks", 5))
	var order: Array = ((draft.arena.get("draft", {}) as Dictionary).get("order", [])) as Array
	var active_pick_idx: int = -1
	if draft.phase == "pick" and _effective_current_side() == side_idx:
		active_pick_idx = picks.size()

	for i: int in range(total_slots):
		if i < picks.size():
			var hid: String = str(picks[i])
			var h: Dictionary = GameData.get_hero(hid) if GameData != null else {}
			var cost: int = int(h.get("cost", 3))
			var role_id: String = str(h.get("role", "vanguard"))
			var orig_id: String = str(h.get("origin", "dawn"))
			var border_c: Color = CardView.border_for_rarity(CardView.rarity_for_cost(cost))
			var slot_panel: PanelContainer = PanelContainer.new()
			slot_panel.custom_minimum_size = Vector2(166.0, 50.0)
			slot_panel.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#251E3A"), border_c, Color("#120D1F"), 2, 7, 6, 4))
			box.add_child(slot_panel)

			var hb: HBoxContainer = HBoxContainer.new()
			hb.add_theme_constant_override("separation", 5)
			hb.alignment = BoxContainer.ALIGNMENT_BEGIN
			slot_panel.add_child(hb)

			var icon: TextureRect = TextureRect.new()
			icon.custom_minimum_size = Vector2(36.0, 38.0)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			if _portrait_shader != null:
				var orig_meta: Dictionary = (GameData.traits_origins.get(orig_id, {}) as Dictionary) if GameData != null else {}
				var aura_col: Color = Color(str(orig_meta.get("color", "#38BDF8")))
				var p_mat: ShaderMaterial = ShaderMaterial.new()
				p_mat.shader = _portrait_shader
				p_mat.set_shader_parameter("desaturate", 0.0)
				p_mat.set_shader_parameter("sheen_strength", 0.24)
				p_mat.set_shader_parameter("aura_color", aura_col)
				if Portraits != null and Portraits.has_method("apply_portrait_shader_params"):
					Portraits.call("apply_portrait_shader_params", p_mat, hid)
				elif GameData != null:
					var juice_p: Dictionary = GameData.presentation().get("juice", {}) as Dictionary
					var origin_tint: float = clampf(float(juice_p.get("portraitOriginTintStrength", 0.72)), 0.0, 2.0)
					var vig: float = clampf(float(juice_p.get("portraitBackdropVignette", 0.48)), 0.0, 1.0)
					p_mat.set_shader_parameter("origin_tint_strength", origin_tint)
					p_mat.set_shader_parameter("backdrop_vignette", vig)
					p_mat.set_shader_parameter("vignette_strength", vig)
				icon.material = p_mat
			if Portraits != null:
				icon.texture = Portraits.get_portrait(hid)
			_slot_icons["%s_%d" % [hid, side_idx]] = weakref(icon)
			hb.add_child(icon)

			var info_vb: VBoxContainer = VBoxContainer.new()
			info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info_vb.alignment = BoxContainer.ALIGNMENT_CENTER
			info_vb.add_theme_constant_override("separation", 1)
			hb.add_child(info_vb)

			var nl: Label = Label.new()
			nl.text = str(h.get("name", hid))
			nl.clip_text = true
			nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			nl.add_theme_font_size_override("font_size", 13)
			info_vb.add_child(nl)

			var meta_hb: HBoxContainer = HBoxContainer.new()
			meta_hb.add_theme_constant_override("separation", 3)
			info_vb.add_child(meta_hb)
			meta_hb.add_child(CcIcons.make_control("role", role_id, Vector2(14.0, 14.0), false))
			meta_hb.add_child(CcIcons.make_control("origin", orig_id, Vector2(14.0, 14.0), false))
			var cl: Label = Label.new()
			cl.text = "%dM" % cost
			cl.add_theme_font_size_override("font_size", 11)
			cl.add_theme_color_override("font_color", Color("#7DD3FC"))
			meta_hb.add_child(cl)
		else:
			var is_next_here: bool = (i == active_pick_idx and not order.is_empty())
			var empty: PanelContainer = PanelContainer.new()
			empty.custom_minimum_size = Vector2(166.0, 50.0)
			empty.add_theme_stylebox_override(
				"panel",
				ThemeFactory._bevel_box(Color("#31274D"), Color("#FDE047"), Color("#19122B"), 2, 7, 6, 4) if is_next_here else ThemeFactory.stat_row_style(),
			)
			box.add_child(empty)
			var l: Label = Label.new()
			l.text = "▶ ĐANG CHỌN…" if is_next_here else ("Vị trí %d" % (i + 1))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.add_theme_font_size_override("font_size", 12)
			l.add_theme_color_override("font_color", Color("#FEF08A") if is_next_here else Color("#94A3B8"))
			empty.add_child(l)


static func _join_hero_names(ids: Array) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for id_var: Variant in ids:
		var h: Dictionary = GameData.get_hero(str(id_var))
		parts.append(str(h.get("name", id_var)))
	return ", ".join(parts)


func _show_toast(msg: String) -> void:
	_toast_lbl.text = msg
	_toast_lbl.modulate.a = 1.0
	if _toast_tw != null:
		_toast_tw.kill()
	_toast_tw = create_tween()
	_toast_tw.tween_interval(0.7)
	_toast_tw.tween_property(_toast_lbl, "modulate:a", 0.0, 0.7)


func _on_slot_portrait_ready(hid: String, tex: Texture2D) -> void:
	for k_var: Variant in _slot_icons.keys():
		var k: String = str(k_var)
		if k == hid or k.begins_with(hid + "_") or k.begins_with("ban_" + hid + "_"):
			var wr: WeakRef = _slot_icons[k_var] as WeakRef
			if wr != null:
				var ic: TextureRect = wr.get_ref() as TextureRect
				if ic != null and is_instance_valid(ic):
					ic.texture = tex
