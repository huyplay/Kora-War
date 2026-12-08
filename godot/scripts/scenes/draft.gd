extends Control
## Prestige Castle Crush Ban/Pick Snake Draft War-Room with 25th Shader (arcane_war_table.gdshader),
## Responsive 5/6/7-Col Vault, 3D Ban/Pick Card Flips, Read-Only Slot/Grid CardTooltip Inspect, and Mobile Ergonomics.

const SHADER_PORTRAIT := "res://assets/shaders/ui/card_portrait.gdshader"
const SHADER_WAR_TABLE := "res://assets/shaders/ui/arcane_war_table.gdshader"

var rng: Prng
var draft: DraftState

var _bans_per_side: int = 2
var _selected_bans: Array[String] = []
var _all_hero_ids: Array[String] = []
var _time_left: float = 20.0
var _ai_pending: bool = false
var _ai_delay: float = 0.0
var _is_online_draft: bool = false
var _online_current_side: int = -1
var _online_submitting: bool = false
var _touch_scale: float = 1.0

var _war_table_rect: ColorRect
var _war_table_mat: ShaderMaterial
var _war_table_tw: Tween
var _cur_turn_bias: float = 0.0
var _cur_ban_mode: float = 1.0
var _war_table_initialized: bool = false

var _main_margin: MarginContainer
var _bottom_hb: HBoxContainer
var _center_scroll: ScrollContainer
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
var _fx_layer: Control
var _tooltip: CardTooltip
var _toast_lbl: Label
var _toast_tw: Tween

var _prev_locked_bans_0: Array[String] = []
var _prev_locked_bans_1: Array[String] = []
var _prev_picks_0: Array[String] = []
var _prev_picks_1: Array[String] = []


func _ready() -> void:
	theme = ThemeFactory.build()
	_touch_scale = _resolve_touch_scale()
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
	_apply_safe_area_margins()
	_update_grid_columns()

	var vp: Viewport = get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.connect(_on_viewport_resized)
	resized.connect(_on_viewport_resized)
	call_deferred("_on_viewport_resized")

	if _is_online_draft:
		_quick_btn.visible = false
		if not PvpClient.room_updated.is_connected(_on_online_draft_packet):
			PvpClient.room_updated.connect(_on_online_draft_packet)
		_sync_from_online_packet(PvpClient.packet, false)
		_sync_fx_tracking()
		return

	var is_qa_flip_mid: bool = false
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
		elif QA.scenario == "draft-flip-mid":
			is_qa_flip_mid = true
			if draft.phase == "ban":
				var target_ban_cnt: int = mini(2, qa_bans)
				var b0_mid: Array[String] = _qa_non_solan_bans(target_ban_cnt, [])
				var b1_mid: Array[String] = _qa_non_solan_bans(target_ban_cnt, b0_mid)
				draft.submit_bans(0, b0_mid)
				draft.submit_bans(1, b1_mid)
			if draft.phase == "pick":
				var first_side: int = draft.current_side()
				var pick_hero: String = "solan" if _hero_views.has("solan") else (_all_hero_ids[0] if not _all_hero_ids.is_empty() else "solan")
				draft.pick(first_side, pick_hero)

	_reset_phase_timer()
	_refresh_ui()
	_sync_fx_tracking()
	if is_qa_flip_mid:
		_apply_qa_draft_flip_mid(false)
		_setup_qa_draft_flip_mid_deferred()
	_check_ai_turn()


func _qa_non_solan_bans(count: int, exclude: Array[String]) -> Array[String]:
	var result: Array[String] = []
	if count <= 0:
		return result
	var candidates: Array[String] = DraftState.ai_draft_bans(GameData.content, count + 4, rng.next_float)
	for hid: String in candidates:
		if hid != "solan" and not exclude.has(hid) and not result.has(hid):
			result.append(hid)
			if result.size() >= count:
				return result
	for hid_all: String in _all_hero_ids:
		if hid_all != "solan" and not exclude.has(hid_all) and not result.has(hid_all):
			result.append(hid_all)
			if result.size() >= count:
				return result
	return result


func _apply_qa_draft_flip_mid(with_burst: bool) -> void:
	if not _hero_views.has("solan"):
		return
	var solan_cv: CardView = _hero_views["solan"] as CardView
	if solan_cv == null or not is_instance_valid(solan_cv):
		return
	if with_burst:
		solan_cv.reset_flip_3d()
	solan_cv.set_flip_3d(0.62, -0.04, 0.10, 1.0, 0.0, false)
	if with_burst and _fx_layer != null and is_instance_valid(_fx_layer):
		var g_rect: Rect2 = solan_cv.get_global_rect()
		var g_center: Vector2 = g_rect.get_center()
		if g_rect.size.x < 4.0:
			g_center = solan_cv.global_position + solan_cv.custom_minimum_size * 0.5
		var tier_i: int = maxi(2, int(solan_cv.get("_rarity_tier")))
		UiFx.spawn_rarity_flip_burst(_fx_layer, g_center, str(tier_i))


func _setup_qa_draft_flip_mid_deferred() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_on_viewport_resized()
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_apply_qa_draft_flip_mid(true)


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
				var slot_idx_ai: int = (draft.picks[1] as Array).size()
				if draft.pick(1, pick_id) == "":
					_reset_phase_timer()
					_refresh_ui()
					_trigger_pick_fx(pick_id, 1, slot_idx_ai)
					_sync_fx_tracking()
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
			var slot_idx_auto: int = (draft.picks[0] as Array).size()
			if draft.pick(0, auto_id) == "":
				_reset_phase_timer()
				_refresh_ui()
				_trigger_pick_fx(auto_id, 0, slot_idx_auto)
				_sync_fx_tracking()
				_check_ai_turn()


func _resolve_touch_scale() -> float:
	if GameData != null and GameData.has_method("combat_ui"):
		return clampf(float(GameData.combat_ui().get("mobileTouchScale", 1.0)), 0.85, 1.35)
	return 1.0


func _is_interactive_fx() -> bool:
	return (QA == null or not QA.active) and DisplayServer.get_name() != "headless"


func _apply_safe_area_margins() -> void:
	if _main_margin == null:
		return
	var base_l: int = 64
	var base_r: int = 64
	var base_t: int = 66
	var base_b: int = 10
	if OS.has_feature("mobile"):
		var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
		var win: Rect2 = Rect2(Rect2i(DisplayServer.window_get_position(), DisplayServer.window_get_size()))
		if win.size.x > 1.0 and win.size.y > 1.0:
			var inner: Rect2 = safe.intersection(win)
			var vp_sz: Vector2 = get_viewport_rect().size
			var to_ui: Vector2 = Vector2(vp_sz.x / win.size.x, vp_sz.y / win.size.y)
			var sl: int = clampi(int(round((inner.position.x - win.position.x) * to_ui.x)), 0, 96)
			var st: int = clampi(int(round((inner.position.y - win.position.y) * to_ui.y)), 0, 64)
			var sr: int = clampi(int(round((win.end.x - inner.end.x) * to_ui.x)), 0, 96)
			var sb: int = clampi(int(round((win.end.y - inner.end.y) * to_ui.y)), 0, 48)
			base_l = maxi(base_l, sl + 12)
			base_r = maxi(base_r, sr + 12)
			base_t = maxi(base_t, st + 58)
			base_b = maxi(base_b, sb + 8)
	_main_margin.add_theme_constant_override("margin_left", base_l)
	_main_margin.add_theme_constant_override("margin_right", base_r)
	_main_margin.add_theme_constant_override("margin_top", base_t)
	_main_margin.add_theme_constant_override("margin_bottom", base_b)


func _apply_touch_scale_metrics() -> void:
	if _quick_btn != null:
		_quick_btn.custom_minimum_size = Vector2(
			maxf(148.0, roundf(148.0 * _touch_scale)),
			maxf(44.0, roundf(44.0 * _touch_scale)),
		)
	if _action_btn != null:
		_action_btn.custom_minimum_size = Vector2(
			maxf(264.0, roundf(264.0 * _touch_scale)),
			maxf(52.0, roundf(52.0 * _touch_scale)),
		)
	if _bottom_hb != null:
		_bottom_hb.custom_minimum_size.y = maxf(52.0, roundf(52.0 * _touch_scale))


func _on_viewport_resized() -> void:
	if not is_inside_tree():
		return
	_apply_safe_area_margins()
	_update_grid_columns()


func _update_grid_columns() -> void:
	if _grid == null:
		return
	var cfg_cols: int = 0
	if GameData != null and GameData.has_method("combat_ui"):
		cfg_cols = int(GameData.combat_ui().get("deckGridColumns", 0))
	if cfg_cols > 0:
		_grid.columns = clampi(cfg_cols, 5, 7)
		return

	var avail_w: float = 0.0
	if _center_scroll != null and _center_scroll.size.x > 200.0:
		avail_w = _center_scroll.size.x
	else:
		var vp_w: float = size.x if size.x > 100.0 else get_viewport_rect().size.x
		var pad_l: float = float(_main_margin.get_theme_constant("margin_left")) if _main_margin != null else 64.0
		var pad_r: float = float(_main_margin.get_theme_constant("margin_right")) if _main_margin != null else 64.0
		avail_w = vp_w - pad_l - pad_r - 376.0 - 16.0 - 20.0

	var cols: int = 5
	if avail_w >= 820.0:
		cols = 7
	elif avail_w >= 680.0:
		cols = 6
	_grid.columns = clampi(cols, 5, 7)


func _refresh_war_table_shader(immediate: bool = false) -> void:
	if _war_table_mat == null:
		return
	var env_cfg: Dictionary = {}
	if GameData != null:
		env_cfg = GameData.presentation().get("environment", {}) as Dictionary
	var reduce_fl: bool = (Session != null and bool(Session.get_settings().get("reduceFlash", false)))
	var is_qa: bool = (QA != null and QA.active)
	var table_glow: float = clampf(float(env_cfg.get("draftTableGlow", 1.15)), 0.0, 3.0)
	var table_speed: float = 0.0 if (is_qa or reduce_fl) else clampf(float(env_cfg.get("draftTableSpeed", 1.0)), 0.0, 3.0)

	_war_table_mat.set_shader_parameter("table_glow", table_glow)
	_war_table_mat.set_shader_parameter("ring_speed", table_speed)

	var target_ban: float = 0.0
	var target_bias: float = -1.0
	if draft != null:
		if draft.phase == "ban":
			target_ban = 1.0
			target_bias = 0.0
		elif draft.phase == "pick":
			target_ban = 0.0
			target_bias = -1.0 if _effective_current_side() == 0 else 1.0
		else:
			target_ban = 0.0
			target_bias = -1.0

	if immediate or not _war_table_initialized or not _is_interactive_fx():
		if _war_table_tw != null and _war_table_tw.is_valid():
			_war_table_tw.kill()
		_cur_turn_bias = target_bias
		_cur_ban_mode = target_ban
		_war_table_initialized = true
		_war_table_mat.set_shader_parameter("turn_bias", _cur_turn_bias)
		_war_table_mat.set_shader_parameter("ban_mode", _cur_ban_mode)
		return

	if is_equal_approx(_cur_turn_bias, target_bias) and is_equal_approx(_cur_ban_mode, target_ban):
		return
	if _war_table_tw != null and _war_table_tw.is_valid():
		_war_table_tw.kill()
	var start_bias: float = _cur_turn_bias
	var start_ban: float = _cur_ban_mode
	_war_table_tw = create_tween()
	_war_table_tw.tween_method(func(u: float) -> void:
		_cur_turn_bias = lerpf(start_bias, target_bias, u)
		_cur_ban_mode = lerpf(start_ban, target_ban, u)
		if _war_table_mat != null:
			_war_table_mat.set_shader_parameter("turn_bias", _cur_turn_bias)
			_war_table_mat.set_shader_parameter("ban_mode", _cur_ban_mode)
	, 0.0, 1.0, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _build_ui() -> void:
	var legacy_bg: CanvasItem = get_node_or_null("Bg") as CanvasItem
	if legacy_bg != null:
		legacy_bg.visible = false

	_war_table_rect = ColorRect.new()
	_war_table_rect.name = "ArcaneWarTable"
	_war_table_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_war_table_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_war_table_rect.color = Color("#0D0A18")
	if ResourceLoader.exists(SHADER_WAR_TABLE):
		var wt_shader: Shader = load(SHADER_WAR_TABLE) as Shader
		if wt_shader != null:
			_war_table_mat = ShaderMaterial.new()
			_war_table_mat.shader = wt_shader
			_war_table_rect.material = _war_table_mat
	add_child(_war_table_rect)
	_refresh_war_table_shader(true)

	add_child(CcSidePillars.new(0, 1, 58.0))

	_header = CcHeaderBar.new(true, "ĐẤU TRƯỜNG CẤM & CHỌN")
	_header.refresh_from_session("ĐẤU TRƯỜNG CẤM & CHỌN")
	_header.left_pressed.connect(func() -> void: Router.go("lobby"))
	add_child(_header)

	_main_margin = MarginContainer.new()
	_main_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_main_margin)

	var main_vb: VBoxContainer = VBoxContainer.new()
	main_vb.add_theme_constant_override("separation", 5)
	_main_margin.add_child(main_vb)

	# Sub-header: Crimson/Gold Phase Ribbon + Segmented Turn Track + Mana Timer Crystal + Quick Finish CTA
	var sub_bar: HBoxContainer = HBoxContainer.new()
	sub_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	sub_bar.add_theme_constant_override("separation", 10)
	main_vb.add_child(sub_bar)

	_phase_ribbon = CcRibbonHeader.new("GIAI ĐOẠN CẤM TƯỚNG — CHỌN TỐI ĐA 2", "crimson")
	_phase_ribbon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_phase_ribbon.custom_minimum_size = Vector2(320.0, 40.0)
	sub_bar.add_child(_phase_ribbon)

	_turn_track_ctrl = Control.new()
	_turn_track_ctrl.custom_minimum_size = Vector2(242.0, 38.0)
	_turn_track_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_turn_track_ctrl.visible = false
	_turn_track_ctrl.draw.connect(_draw_snake_turn_track)
	sub_bar.add_child(_turn_track_ctrl)

	_timer_crystal = CcManaCrystal.new(20, true)
	_timer_crystal.custom_minimum_size = Vector2(44.0, 44.0)
	_timer_crystal.font_px = 17
	sub_bar.add_child(_timer_crystal)

	_quick_btn = CcBevelButton.new("CHỌN NHANH", "amber", 10.0)
	_quick_btn.add_theme_font_size_override("font_size", 15)
	_quick_btn.pressed.connect(quick_finish)
	sub_bar.add_child(_quick_btn)

	# Middle 3-Column Split: Ally Royal Sapphire Rack | Hero Stone Vault | Enemy Crimson Rack
	var mid_hb: HBoxContainer = HBoxContainer.new()
	mid_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_theme_constant_override("separation", 8)
	main_vb.add_child(mid_hb)

	# Ally Rack
	var ally_panel: PanelContainer = PanelContainer.new()
	ally_panel.custom_minimum_size = Vector2(188.0, 0.0)
	ally_panel.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#1B2842EB"), Color("#38BDF8"), Color("#0D1526"), 3, 10, 8, 8))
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
	var center_sb: StyleBoxFlat = ThemeFactory.stone_rack_style()
	center_sb.bg_color.a = 0.82
	center_panel.add_theme_stylebox_override("panel", center_sb)
	mid_hb.add_child(center_panel)

	var scroll: ScrollContainer = ScrollContainer.new()
	_center_scroll = scroll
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
	grid_pad.add_theme_constant_override("margin_bottom", 6)
	grid_wrap.add_child(grid_pad)

	_grid = GridContainer.new()
	_grid.columns = 6
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 6)
	grid_pad.add_child(_grid)

	scroll.resized.connect(_update_grid_columns)

	_rebuild_hero_grid(true)

	# Enemy Rack
	var enemy_panel: PanelContainer = PanelContainer.new()
	enemy_panel.custom_minimum_size = Vector2(188.0, 0.0)
	enemy_panel.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#381926EB"), Color("#EF4444"), Color("#1C0B13"), 3, 10, 8, 8))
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

	# Bottom Pinned Octagonal Action CTA + Helper Hint (pinned height prevents mid_hb vertical shift!)
	_bottom_hb = HBoxContainer.new()
	_bottom_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_bottom_hb.add_theme_constant_override("separation", 16)
	main_vb.add_child(_bottom_hb)

	var hint_lbl: Label = Label.new()
	hint_lbl.text = "💡 Chạm tướng đã chọn/cấm hoặc giữ lì thẻ bất kỳ để xem Kỹ năng & Cốt truyện"
	hint_lbl.add_theme_font_size_override("font_size", 13)
	hint_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
	_bottom_hb.add_child(hint_lbl)

	_action_btn = CcBevelButton.new("KHÓA CẤM (0/2)", "purple", 16.0)
	_action_btn.add_theme_font_size_override("font_size", 20)
	_action_btn.pressed.connect(_on_action_pressed)
	_bottom_hb.add_child(_action_btn)

	_apply_touch_scale_metrics()

	_fx_layer = Control.new()
	_fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_layer.z_index = 85
	add_child(_fx_layer)

	_toast_lbl = Label.new()
	_toast_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_lbl.offset_top = 68.0
	_toast_lbl.offset_left = -240.0
	_toast_lbl.offset_right = 240.0
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.modulate.a = 0.0
	_toast_lbl.z_index = 90
	_toast_lbl.add_theme_color_override("font_color", Color("#FCA5A5"))
	add_child(_toast_lbl)

	_tooltip = CardTooltip.new()
	_tooltip.z_index = 95
	add_child(_tooltip)
	_tooltip.set("allow_forge", false)


func _rebuild_hero_grid(play_intro_pop: bool) -> void:
	if _grid == null:
		return
	for ch: Node in _grid.get_children():
		ch.queue_free()
	_hero_views.clear()
	_all_hero_ids.clear()

	var hero_idx: int = 0
	var is_interactive: bool = play_intro_pop and _is_interactive_fx()
	if GameData == null:
		return
	for h: Dictionary in GameData.heroes_list:
		var hid: String = str(h.get("id", ""))
		if hid == "":
			continue
		_all_hero_ids.append(hid)
		var cv: CardView = CardView.new()
		_grid.add_child(cv)
		cv.setup(hid, -1, false, Vector2(102.0, 120.0))
		cv.pivot_offset = Vector2(51.0, 60.0)
		cv.set_interactive(true)
		cv.tapped.connect(_on_hero_tapped)
		cv.long_pressed.connect(func(c: CardView) -> void:
			_inspect_hero(c.card_id)
		)
		_hero_views[hid] = cv
		if is_interactive:
			cv.scale = Vector2(0.72, 0.72)
			cv.modulate.a = 0.0
			var pop_tw: Tween = cv.create_tween()
			pop_tw.tween_interval(float(hero_idx) * 0.014)
			pop_tw.tween_property(cv, "modulate:a", 1.0, 0.12)
			pop_tw.parallel().tween_property(cv, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		hero_idx += 1


func _exit_tree() -> void:
	if PvpClient != null and PvpClient.room_updated.is_connected(_on_online_draft_packet):
		PvpClient.room_updated.disconnect(_on_online_draft_packet)
	if Portraits != null and Portraits.portrait_ready.is_connected(_on_slot_portrait_ready):
		Portraits.portrait_ready.disconnect(_on_slot_portrait_ready)
	if GameData != null and GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.disconnect(_on_content_reloaded)
	var vp: Viewport = get_viewport()
	if vp != null and vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.disconnect(_on_viewport_resized)


func _on_content_reloaded(_revision: int = -1) -> void:
	_touch_scale = _resolve_touch_scale()
	_apply_touch_scale_metrics()
	_apply_safe_area_margins()
	_update_grid_columns()
	if GameData != null and draft != null:
		draft.content = GameData.content
		draft.gameplay = GameData.content.get("gameplay", {}) as Dictionary
		draft.arena = draft.gameplay.get("arena", {}) as Dictionary
	_bans_per_side = _max_bans_per_side()
	while _selected_bans.size() > _bans_per_side:
		_selected_bans.pop_back()
	if _header != null:
		_header.refresh_from_session("ĐẤU TRƯỜNG CẤM & CHỌN")
	_all_hero_ids.clear()
	if GameData != null:
		for h: Dictionary in GameData.heroes_list:
			var hid_list: String = str(h.get("id", ""))
			if hid_list != "":
				_all_hero_ids.append(hid_list)
	for hid_var: Variant in _hero_views.keys():
		var hid: String = str(hid_var)
		var cv: CardView = _hero_views[hid] as CardView
		if cv != null and is_instance_valid(cv):
			cv.setup(hid, -1, false, Vector2(102.0, 120.0))
			cv.pivot_offset = Vector2(51.0, 60.0)
			cv.set_interactive(true)
	_refresh_war_table_shader(true)
	_refresh_ui()


func _inspect_hero(hid: String) -> void:
	if hid == "" or _tooltip == null:
		return
	_tooltip.set("allow_forge", false)
	var ally_picks: Array = draft.picks[0] if draft != null else []
	_tooltip.show_for(hid, ally_picks, _all_hero_ids)


func _sync_fx_tracking() -> void:
	_prev_locked_bans_0.clear()
	_prev_locked_bans_1.clear()
	_prev_picks_0.clear()
	_prev_picks_1.clear()
	if draft == null:
		return
	for b0_v: Variant in (draft.bans[0] as Array):
		_prev_locked_bans_0.append(str(b0_v))
	for b1_v: Variant in (draft.bans[1] as Array):
		_prev_locked_bans_1.append(str(b1_v))
	for p0_v: Variant in (draft.picks[0] as Array):
		_prev_picks_0.append(str(p0_v))
	for p1_v: Variant in (draft.picks[1] as Array):
		_prev_picks_1.append(str(p1_v))


func _trigger_ban_lock_fx(bans_0: Array, bans_1: Array) -> void:
	if not _is_interactive_fx():
		return
	var unique_bans: Array[String] = []
	for b0_v: Variant in bans_0:
		var s0: String = str(b0_v)
		if s0 != "" and not unique_bans.has(s0):
			unique_bans.append(s0)
	for b1_v: Variant in bans_1:
		var s1: String = str(b1_v)
		if s1 != "" and not unique_bans.has(s1):
			unique_bans.append(s1)

	for i: int in range(unique_bans.size()):
		var hid: String = unique_bans[i]
		if _hero_views.has(hid):
			var cv: CardView = _hero_views[hid] as CardView
			if cv != null and is_instance_valid(cv):
				UiFx.play_card_flip_3d(cv, {
					"duration": 0.30,
					"delay": float(i) * 0.04,
					"dir": -1.0,
					"red_back": true,
					"fx_layer": _fx_layer,
				})

	if not bans_0.is_empty():
		call_deferred("_spawn_control_sparks", _ally_bans_hb, Color("#EF4444"), 14)
	if not bans_1.is_empty():
		call_deferred("_spawn_control_sparks", _enemy_bans_hb, Color("#EF4444"), 14)


func _trigger_pick_fx(hid: String, side: int, slot_idx: int) -> void:
	if not _is_interactive_fx() or hid == "":
		return
	if _hero_views.has(hid):
		var cv: CardView = _hero_views[hid] as CardView
		if cv != null and is_instance_valid(cv):
			UiFx.play_card_flip_3d(cv, {
				"duration": 0.30,
				"dir": -1.0 if side == 1 else 1.0,
				"red_back": (side == 1),
				"fx_layer": _fx_layer,
			})
	var accent: Color = Color("#38BDF8") if side == 0 else Color("#EF4444")
	call_deferred("_spawn_pick_slot_sparks", side, slot_idx, accent)


func _spawn_control_sparks(target_ctrl: Control, col: Color, spark_cnt: int) -> void:
	if _fx_layer == null or not is_instance_valid(_fx_layer):
		return
	if target_ctrl == null or not is_instance_valid(target_ctrl):
		return
	var g_center: Vector2 = target_ctrl.get_global_rect().get_center()
	var local_pt: Vector2 = _fx_layer.get_global_transform().affine_inverse() * g_center
	UiFx.spawn_shockwave_sparks(_fx_layer, local_pt, col, spark_cnt)


func _spawn_pick_slot_sparks(side: int, slot_idx: int, col: Color) -> void:
	var box: VBoxContainer = _ally_slots if side == 0 else _enemy_slots
	if box == null or not is_instance_valid(box):
		return
	if slot_idx >= 0 and slot_idx < box.get_child_count():
		var slot_ctrl: Control = box.get_child(slot_idx) as Control
		_spawn_control_sparks(slot_ctrl, col, 16)
	else:
		_spawn_control_sparks(box, col, 14)


func _effective_current_side() -> int:
	return _online_current_side if _is_online_draft else draft.current_side()


func _on_online_draft_packet(pkt: Dictionary) -> void:
	_sync_from_online_packet(pkt, true)


func _sync_from_online_packet(pkt: Dictionary, play_fx: bool = true) -> void:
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

	if play_fx and _is_interactive_fx():
		var new_bans_0: Array[String] = []
		var new_bans_1: Array[String] = []
		for b0_s: Variant in (draft.bans[0] as Array):
			var bs0: String = str(b0_s)
			if not _prev_locked_bans_0.has(bs0):
				new_bans_0.append(bs0)
		for b1_s: Variant in (draft.bans[1] as Array):
			var bs1: String = str(b1_s)
			if not _prev_locked_bans_1.has(bs1):
				new_bans_1.append(bs1)
		if not new_bans_0.is_empty() or not new_bans_1.is_empty():
			_trigger_ban_lock_fx(new_bans_0, new_bans_1)

		for pi0: int in range((draft.picks[0] as Array).size()):
			var ps0: String = str((draft.picks[0] as Array)[pi0])
			if not _prev_picks_0.has(ps0):
				_trigger_pick_fx(ps0, 0, pi0)
		for pi1: int in range((draft.picks[1] as Array).size()):
			var ps1: String = str((draft.picks[1] as Array)[pi1])
			if not _prev_picks_1.has(ps1):
				_trigger_pick_fx(ps1, 1, pi1)

	_sync_fx_tracking()


func _on_hero_tapped(cv: CardView) -> void:
	if _online_submitting or draft == null:
		return
	var hid: String = cv.card_id
	var is_locked_ban: bool = (draft.phase != "ban") and ((draft.bans[0] as Array).has(hid) or (draft.bans[1] as Array).has(hid))
	var is_already_picked: bool = (draft.picks[0] as Array).has(hid) or (draft.picks[1] as Array).has(hid)
	if draft.phase == "done" or is_locked_ban or is_already_picked:
		_inspect_hero(hid)
		return

	if draft.phase == "ban":
		if _is_online_draft and draft.ban_submitted[0]:
			_inspect_hero(hid)
			return
		var max_bans: int = _max_bans_per_side()
		if _selected_bans.has(hid):
			_selected_bans.erase(hid)
		elif _selected_bans.size() < max_bans:
			_selected_bans.append(hid)
		else:
			if _is_interactive_fx():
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
		var slot_idx: int = (draft.picks[0] as Array).size()
		var err: String = draft.pick(0, hid)
		if err != "":
			_show_toast(err)
			return
		if AudioBus != null:
			AudioBus.play_sfx("res://assets/audio/sfx/ui_confirm.wav", 0.04, -4.0)
		_reset_phase_timer()
		_refresh_ui()
		_trigger_pick_fx(hid, 0, slot_idx)
		_sync_fx_tracking()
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
	if _is_interactive_fx() and _max_bans_per_side() > 0:
		UiFx.shake_control(_ally_bans_hb, 6.0, 0.22)
		UiFx.shake_control(_enemy_bans_hb, 6.0, 0.22)
	_reset_phase_timer()
	_refresh_ui()
	_trigger_ban_lock_fx(draft.bans[0] as Array, draft.bans[1] as Array)
	_sync_fx_tracking()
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
	_sync_fx_tracking()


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
	if draft == null:
		return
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

	if _turn_track_ctrl != null:
		_turn_track_ctrl.visible = (draft.phase != "ban")
		if _turn_track_ctrl.visible:
			_turn_track_ctrl.queue_redraw()

	_refresh_war_table_shader(false)

	for hid_var: Variant in _hero_views.keys():
		var hid: String = str(hid_var)
		var cv: CardView = _hero_views[hid] as CardView
		if (draft.bans[0] as Array).has(hid) or (draft.bans[1] as Array).has(hid):
			cv.set_marker("ban")
		elif (draft.picks[0] as Array).has(hid):
			cv.set_marker("pick_ally")
		elif (draft.picks[1] as Array).has(hid):
			cv.set_marker("pick_enemy")
		elif draft.phase == "ban" and _selected_bans.has(hid):
			cv.set_marker("selected")
		else:
			cv.set_marker("")

	_slot_icons.clear()
	_fill_ban_badges(_ally_bans_hb, draft.bans[0] if draft.phase != "ban" else _selected_bans, draft.phase != "ban")
	_fill_ban_badges(_enemy_bans_hb, draft.bans[1], true)
	_fill_side_slots(_ally_slots, draft.picks[0], 0)
	_fill_side_slots(_enemy_slots, draft.picks[1], 1)
	_fill_draft_synergies(_ally_syn_flow, draft.picks[0])
	_fill_draft_synergies(_enemy_syn_flow, draft.picks[1])


func _draw_snake_turn_track() -> void:
	if _turn_track_ctrl == null or draft == null or draft.phase == "ban":
		return
	var s: Vector2 = _turn_track_ctrl.size
	var order: Array = ((draft.arena.get("draft", {}) as Dictionary).get("order", [0, 1, 1, 0, 0, 1, 1, 0, 0, 1])) as Array
	var n: int = order.size()
	if n <= 0 or s.x <= 16.0:
		return

	var bg_r: Rect2 = Rect2(Vector2(1.0, 3.0), s - Vector2(2.0, 6.0))
	var bg_poly: PackedVector2Array = CcDraw.chamfer_poly(bg_r, 6.0)
	_turn_track_ctrl.draw_colored_polygon(bg_poly, Color("#110D1EEB"))
	_turn_track_ctrl.draw_polyline(CcDraw.close_polyline(bg_poly), Color("#B4842C"), 1.5, true)

	var pad_x: float = 6.0
	var gap: float = 3.0
	var seg_w: float = maxf(10.0, (s.x - pad_x * 2.0 - gap * float(n - 1)) / float(n))
	var seg_h: float = maxf(16.0, s.y - 14.0)
	var seg_y: float = (s.y - seg_h) * 0.5
	var f: Font = ThemeFactory.font_bold()

	for i: int in range(n):
		var side_i: int = int(order[i])
		var sx: float = pad_x + float(i) * (seg_w + gap)
		var seg_r: Rect2 = Rect2(Vector2(sx, seg_y), Vector2(seg_w, seg_h))
		var done_step: bool = (draft.phase == "done") or (draft.phase == "pick" and i < draft.turn)
		var cur_step: bool = (draft.phase == "pick" and i == draft.turn)
		var base_c: Color = Color("#38BDF8") if side_i == 0 else Color("#EF4444")

		if cur_step:
			var glow_r: Rect2 = seg_r.grow(2.2)
			_turn_track_ctrl.draw_colored_polygon(CcDraw.chamfer_poly(glow_r, 4.0), Color(0.99, 0.88, 0.28, 0.35))

		var seg_poly: PackedVector2Array = CcDraw.chamfer_poly(seg_r, 3.5)
		var fill_top: Color = base_c.lightened(0.18) if cur_step else (base_c if done_step else base_c.darkened(0.68))
		var fill_bot: Color = base_c.darkened(0.22) if (cur_step or done_step) else base_c.darkened(0.80)
		CcDraw.draw_grad_poly(_turn_track_ctrl, seg_poly, fill_top, fill_bot)

		var rim_c: Color = Color("#FDE047") if cur_step else (base_c.lightened(0.22) if done_step else Color("#334155"))
		_turn_track_ctrl.draw_polyline(CcDraw.close_polyline(seg_poly), rim_c, 1.8 if cur_step else 1.1, true)

		if f != null:
			var lbl_s: String = "T" if side_i == 0 else "Đ"
			var txt_c: Color = Color("#FFFFFF") if (done_step or cur_step) else Color("#94A3B8")
			_turn_track_ctrl.draw_string(
				f,
				Vector2(sx, seg_y + seg_h * 0.5 + 4.0),
				lbl_s,
				HORIZONTAL_ALIGNMENT_CENTER,
				seg_w,
				10,
				txt_c,
			)


func _fill_ban_badges(hb: HBoxContainer, bans: Array, inspect_on_tap: bool = true) -> void:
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
			slot.mouse_filter = Control.MOUSE_FILTER_STOP
			var hid_cap: String = hid
			var allow_inspect: bool = inspect_on_tap
			slot.gui_input.connect(func(ev: InputEvent) -> void:
				var tapped_ban: bool = false
				if ev is InputEventMouseButton:
					var mb: InputEventMouseButton = ev as InputEventMouseButton
					if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
						tapped_ban = true
				elif ev is InputEventScreenTouch:
					if (ev as InputEventScreenTouch).pressed:
						tapped_ban = true
				if tapped_ban:
					if allow_inspect:
						_inspect_hero(hid_cap)
					elif draft != null and draft.phase == "ban" and _selected_bans.has(hid_cap):
						_selected_bans.erase(hid_cap)
						_refresh_ui()
			)
			var tr: TextureRect = TextureRect.new()
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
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

	for syn: Dictionary in active_syns:
		var tid: String = str(syn["tid"])
		var cnt: int = int(syn["cnt"])
		var is_orig: bool = GameData != null and GameData.traits_origins.has(tid)
		var meta: Dictionary = ((GameData.traits_origins.get(tid, {}) if is_orig else GameData.traits_roles.get(tid, {})) as Dictionary) if GameData != null else {}
		var t_col: Color = Color(str(meta.get("color", "#FACC15")))

		var pill_p: PanelContainer = PanelContainer.new()
		var sb: StyleBoxFlat = ThemeFactory._flat(Color("#120E1EE8"), t_col, 1, 999, 6, 2)
		pill_p.add_theme_stylebox_override("panel", sb)
		pill_p.tooltip_text = "%s (%d)" % [str(meta.get("name", tid)), cnt]
		flow.add_child(pill_p)

		var phb: HBoxContainer = HBoxContainer.new()
		phb.alignment = BoxContainer.ALIGNMENT_CENTER
		phb.add_theme_constant_override("separation", 3)
		phb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill_p.add_child(phb)

		var icon_group: String = "origin" if is_orig else "role"
		phb.add_child(CcIcons.make_control(icon_group, tid, Vector2(14.0, 14.0), false))

		var l: Label = Label.new()
		l.text = str(cnt)
		l.add_theme_font_size_override("font_size", 11)
		l.add_theme_color_override("font_color", t_col.lightened(0.28))
		phb.add_child(l)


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

	var btn_h44: float = maxf(44.0, roundf(44.0 * _touch_scale))
	var slot_h: float = btn_h44 + 6.0

	for i: int in range(total_slots):
		if i < picks.size():
			var hid: String = str(picks[i])
			var h: Dictionary = GameData.get_hero(hid) if GameData != null else {}
			var cost: int = int(h.get("cost", 3))
			var role_id: String = str(h.get("role", "vanguard"))
			var orig_id: String = str(h.get("origin", "dawn"))
			var border_c: Color = CardView.border_for_rarity(CardView.rarity_for_cost(cost))
			var slot_panel: PanelContainer = PanelContainer.new()
			slot_panel.custom_minimum_size = Vector2(166.0, slot_h)
			slot_panel.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#251E3A"), border_c, Color("#120D1F"), 2, 7, 6, 3))
			box.add_child(slot_panel)

			var overlay_wrap: Control = Control.new()
			overlay_wrap.mouse_filter = Control.MOUSE_FILTER_PASS
			slot_panel.add_child(overlay_wrap)

			var hb: HBoxContainer = HBoxContainer.new()
			hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.add_theme_constant_override("separation", 5)
			hb.alignment = BoxContainer.ALIGNMENT_BEGIN
			overlay_wrap.add_child(hb)

			var icon: TextureRect = TextureRect.new()
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
			info_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info_vb.alignment = BoxContainer.ALIGNMENT_CENTER
			info_vb.add_theme_constant_override("separation", 1)
			hb.add_child(info_vb)

			var nl: Label = Label.new()
			nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			nl.text = str(h.get("name", hid))
			nl.clip_text = true
			nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			nl.add_theme_font_size_override("font_size", 13)
			info_vb.add_child(nl)

			var meta_hb: HBoxContainer = HBoxContainer.new()
			meta_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			meta_hb.add_theme_constant_override("separation", 3)
			info_vb.add_child(meta_hb)
			meta_hb.add_child(CcIcons.make_control("role", role_id, Vector2(14.0, 14.0), false))
			meta_hb.add_child(CcIcons.make_control("origin", orig_id, Vector2(14.0, 14.0), false))
			var cl: Label = Label.new()
			cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cl.text = "%dM" % cost
			cl.add_theme_font_size_override("font_size", 11)
			cl.add_theme_color_override("font_color", Color("#7DD3FC"))
			meta_hb.add_child(cl)

			# Full-slot >= 44px * _touch_scale transparent hit button for 1-tap CardTooltip inspect
			var slot_btn: Button = Button.new()
			slot_btn.flat = true
			slot_btn.custom_minimum_size = Vector2(152.0, btn_h44)
			for st_key: String in ["normal", "hover", "pressed", "focus", "disabled"]:
				slot_btn.add_theme_stylebox_override(st_key, StyleBoxEmpty.new())
			var hid_cap: String = hid
			slot_btn.pressed.connect(func() -> void:
				if AudioBus != null:
					AudioBus.play_sfx("res://assets/audio/sfx/ui_click.wav", 0.04, -6.0)
				_inspect_hero(hid_cap)
			)
			slot_panel.add_child(slot_btn)
		else:
			var is_next_here: bool = (i == active_pick_idx and not order.is_empty())
			var empty: PanelContainer = PanelContainer.new()
			empty.custom_minimum_size = Vector2(166.0, slot_h)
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
