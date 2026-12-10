extends Control
## Mobile-First Kora War v24 Deck & Forge Builder:
## Clean Static Header, 8 >=44px Composable Filter Chips, Breathable 5-Col Kinetic Collection Grid,
## 4-Zone Visual Active Deck Mini-Card Tray (Zero Scroll), Floating Quick-Action Popover,
## Floating Strategy & Meta Drawer, 1-Tap Swap Mode, Drag-to-Equip/Swap, and Horizontal Slot Swipe.

const MANA_FILTER_KEYS: Array[String] = ["ALL", "1-2", "3", "4", "5+"]
const MANA_FILTER_LABELS: Array[String] = ["⚡ Mọi Mana", "⚡ 1-2", "⚡ 3", "⚡ 4", "⚡ 5+"]

var _cards: Array[String] = []
var _active_filter: String = "ALL"
var _role_filter: String = "ALL"
var _mana_filter_idx: int = 0
var _touch_scale: float = 1.0
var _catalog_views: Dictionary = {}
var _catalog_order: Array[String] = []
var _active_tile_views: Dictionary = {}

var _header: CcHeaderBar
var _main_margin: MarginContainer
var _filter_flow: HFlowContainer
var _filter_btns: Dictionary = {}
var _mana_chip_btn: CcBevelButton
var _scroll_left: ScrollContainer
var _grid: GridContainer

var _slot_btns: Array[CcBevelButton] = []
var _strategy_toggle_btn: CcBevelButton
var _right_panel: PanelContainer
var _right_panel_sb: StyleBoxFlat
var _swap_banner: PanelContainer
var _swap_banner_lbl: Label
var _swap_cancel_btn: CcBevelButton
var _deck_grid: GridContainer
var _synergy_flow: HFlowContainer
var _status_lbl: Label
var _meta_footer_btn: CcBevelButton
var _save_btn: CcBevelButton

var _strategy_backdrop: Control
var _strategy_drawer: PanelContainer
var _strategy_open: bool = false
var _drawer_summary_lbl: Label
var _mana_curve_ctrl: Control
var _mana_buckets: Array[int] = [0, 0, 0, 0]
var _meta_presets: Array[Dictionary] = []
var _meta_list_vb: VBoxContainer
var _meta_btns: Array[CcBevelButton] = []
var _meta_info_lbl: Label
var _apply_meta_btn: CcBevelButton
var _reset_default_btn: CcBevelButton
var _selected_meta_idx: int = 0

var _action_popover: PanelContainer
var _action_hb: HBoxContainer
var _selected_card_id: String = ""
var _selected_card_view: CardView = null
var _dismissed_card_on_press: CardView = null

var _pending_swap_cid: String = ""
var _swap_pulse_t: float = 0.0

var _pointer_source: String = ""
var _press_cat_cv: CardView = null
var _press_start_pos: Vector2 = Vector2.ZERO
var _drag_ghost: CardView = null
var _drag_cid: String = ""
var _drag_hover_tile_cid: String = ""
var _tray_gesture_active: bool = false
var _tray_start_pos: Vector2 = Vector2.ZERO
var _tray_pressed_tile_cid: String = ""

var _fx_layer: Control
var _toast_lbl: Label
var _toast_tw: Tween
var _tooltip: CardTooltip


func _ready() -> void:
	theme = ThemeFactory.build()
	_touch_scale = _resolve_touch_scale()
	_cards = Session.get_deck() if Session != null else GameData.default_arena_deck.duplicate()
	_meta_presets = Session.get_meta_presets() if Session != null else []
	if GameData != null and not GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.connect(_on_content_reloaded)

	_build_ui()
	_apply_safe_area_margins()
	_populate_catalog()
	_refresh_all()

	var vp: Viewport = get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.connect(_on_viewport_resized)
	call_deferred("_on_viewport_resized")

	if QA != null and QA.active:
		call_deferred("_setup_qa_scenario")


func _exit_tree() -> void:
	if GameData != null and GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.disconnect(_on_content_reloaded)
	var vp: Viewport = get_viewport()
	if vp != null and vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.disconnect(_on_viewport_resized)


func _process(delta: float) -> void:
	if _pending_swap_cid != "" and _right_panel_sb != null and _right_panel != null:
		_swap_pulse_t += delta * 4.2
		var pulse: float = 0.5 + 0.5 * sin(_swap_pulse_t)
		_right_panel_sb.border_color = Color("#F59E0B").lerp(Color("#FEF08A"), pulse)
		_right_panel.queue_redraw()


func _resolve_touch_scale() -> float:
	var cui: Dictionary = GameData.combat_ui() if GameData != null else {}
	return clampf(float(cui.get("mobileTouchScale", 1.0)), 0.85, 1.35)


func _on_content_reloaded(_revision: int = -1) -> void:
	_touch_scale = _resolve_touch_scale()
	_meta_presets = Session.get_meta_presets() if Session != null else []
	_cards = Session.get_deck() if Session != null else (GameData.default_arena_deck.duplicate() if GameData != null else _cards)
	_selected_meta_idx = clampi(_selected_meta_idx, 0, maxi(0, _meta_presets.size() - 1))
	_apply_touch_scale_metrics()
	_rebuild_meta_preset_buttons()
	_populate_catalog()
	_refresh_all()
	call_deferred("_on_viewport_resized")


func _on_viewport_resized() -> void:
	_apply_safe_area_margins()
	_update_grid_cols()
	_refresh_active_deck_grid()
	if _strategy_open:
		_position_strategy_drawer()
	if _action_popover != null and _action_popover.visible and _selected_card_view != null and is_instance_valid(_selected_card_view):
		_position_action_popover(_selected_card_view.get_global_rect())


func _setup_qa_scenario() -> void:
	if QA == null or not QA.active:
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_on_viewport_resized()
	await get_tree().process_frame
	if not is_inside_tree():
		return

	match QA.scenario:
		"card-detail", "card-detail-back":
			if _tooltip != null:
				_tooltip.show_for("vesper", _cards, _catalog_order)
		"forge-upgrade":
			if _tooltip != null:
				if Session != null:
					var lv_map: Dictionary = Session.save_data.get("cardLevels", {}) as Dictionary
					lv_map["vesper"] = 2
					Session.save_data["cardLevels"] = lv_map
				_refresh_all()
				_tooltip.show_for("vesper", _cards, _catalog_order)
				_tooltip.play_forge_ceremony("vesper", 2)
		"deck-slots":
			_selected_meta_idx = 0
			if _apply_meta_btn != null:
				_apply_meta_btn.set_sparkle(true)
			_update_slot_and_meta_ui()
			_set_strategy_drawer_open(true)
		"deck-card-action":
			var target_cid: String = "vesper" if _catalog_views.has("vesper") else ("aurelia" if _catalog_views.has("aurelia") else (_catalog_order[0] if not _catalog_order.is_empty() else ""))
			if target_cid != "" and _catalog_views.has(target_cid):
				var target_cv: CardView = _catalog_views[target_cid] as CardView
				_open_action_popover_for(target_cv, target_cid)
		"deck", "deck-clean":
			_hide_action_popover()
			_set_strategy_drawer_open(false)


func _apply_safe_area_margins() -> void:
	if _main_margin == null:
		return
	var base_l: int = 60
	var base_r: int = 60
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


func _build_ui() -> void:
	var bg: Control = Control.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.draw.connect(_draw_forge_sanctum_bg.bind(bg))
	add_child(bg)

	add_child(CcSidePillars.new(0, 0, 58.0))

	_header = CcHeaderBar.new(true, "BỘ BÀI & LÒ RÈN")
	_header.refresh_from_session("BỘ BÀI & LÒ RÈN")
	_header.left_pressed.connect(func() -> void: Router.go("lobby"))
	add_child(_header)

	_main_margin = MarginContainer.new()
	_main_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_main_margin)

	var body_hb: HBoxContainer = HBoxContainer.new()
	body_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 12)
	_main_margin.add_child(body_hb)

	# =========================================================================
	# LEFT COLUMN (~58% width): 8 >=44px Filter Chips + 5-Col Kinetic Vault Grid
	# =========================================================================
	var left_col_vb: VBoxContainer = VBoxContainer.new()
	left_col_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col_vb.size_flags_stretch_ratio = 0.592
	left_col_vb.add_theme_constant_override("separation", 6)
	body_hb.add_child(left_col_vb)

	_filter_flow = HFlowContainer.new()
	_filter_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_filter_flow.add_theme_constant_override("h_separation", 4)
	_filter_flow.add_theme_constant_override("v_separation", 5)
	left_col_vb.add_child(_filter_flow)

	var chip_h: float = maxf(44.0, roundf(44.0 * _touch_scale))
	var role_chips: Array[Array] = [
		["ALL", "TẤT CẢ", 62.0],
		["guardian", "Đỡ Đòn", 62.0],
		["vanguard", "Cận Chiến", 72.0],
		["ranger", "Đánh Xa", 64.0],
		["mage", "Pháp Sư", 64.0],
		["support", "Hỗ Trợ", 58.0],
		["SPELL", "Phép", 52.0],
	]
	_filter_btns.clear()
	for f_pair: Array in role_chips:
		var fid: String = str(f_pair[0])
		var f_lbl: String = str(f_pair[1])
		var fb_w: float = maxf(52.0, float(f_pair[2]))
		var fb: CcBevelButton = CcBevelButton.new(f_lbl, "purple" if fid == "ALL" else "stone", 9.0)
		fb.custom_minimum_size = Vector2(fb_w, chip_h)
		fb.add_theme_font_size_override("font_size", 12)
		fb.pressed.connect(func() -> void: _on_role_chip_pressed(fid))
		_filter_flow.add_child(fb)
		_filter_btns[fid] = fb

	_mana_chip_btn = CcBevelButton.new(MANA_FILTER_LABELS[0], "stone", 9.0)
	_mana_chip_btn.custom_minimum_size = Vector2(78.0, chip_h)
	_mana_chip_btn.add_theme_font_size_override("font_size", 12)
	_mana_chip_btn.pressed.connect(_on_mana_chip_pressed)
	_filter_flow.add_child(_mana_chip_btn)

	var left_panel: PanelContainer = PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left_sb: StyleBoxFlat = ThemeFactory.stone_rack_style()
	left_sb.bg_color.a = 0.86
	left_sb.shadow_color.a = 0.36
	left_sb.content_margin_left = 8.0
	left_sb.content_margin_right = 8.0
	left_sb.content_margin_top = 8.0
	left_sb.content_margin_bottom = 8.0
	left_panel.add_theme_stylebox_override("panel", left_sb)
	left_col_vb.add_child(left_panel)

	_scroll_left = ScrollContainer.new()
	_scroll_left.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll_left.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll_left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll_left.resized.connect(_update_grid_cols)
	var v_bar: VScrollBar = _scroll_left.get_v_scroll_bar()
	if v_bar != null:
		v_bar.value_changed.connect(func(_v: float) -> void: _hide_action_popover())
	left_panel.add_child(_scroll_left)

	var grid_center: CenterContainer = CenterContainer.new()
	grid_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll_left.add_child(grid_center)

	var grid_pad: MarginContainer = MarginContainer.new()
	grid_pad.add_theme_constant_override("margin_left", 4)
	grid_pad.add_theme_constant_override("margin_right", 4)
	grid_pad.add_theme_constant_override("margin_top", 8)
	grid_pad.add_theme_constant_override("margin_bottom", 12)
	grid_center.add_child(grid_pad)

	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 16)
	grid_pad.add_child(_grid)

	# =========================================================================
	# RIGHT COLUMN (~42% width): 4-Zone Visual Active Deck Tray (ZERO Scroll!)
	# =========================================================================
	var right_col_vb: VBoxContainer = VBoxContainer.new()
	right_col_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col_vb.size_flags_stretch_ratio = 0.408
	right_col_vb.add_theme_constant_override("separation", 6)
	body_hb.add_child(right_col_vb)

	# Zone 1 (>= 44px tall): Segmented Deck Switcher (BỘ 1..3) + Strategy Toggle Button
	var slot_tabs_hb: HBoxContainer = HBoxContainer.new()
	slot_tabs_hb.add_theme_constant_override("separation", 6)
	right_col_vb.add_child(slot_tabs_hb)

	_slot_btns.clear()
	for s_idx: int in range(3):
		var sb_tab: CcBevelButton = CcBevelButton.new("BỘ %d" % (s_idx + 1), "stone", 9.0)
		sb_tab.custom_minimum_size = Vector2(maxf(74.0, roundf(74.0 * _touch_scale)), chip_h)
		sb_tab.add_theme_font_size_override("font_size", 14)
		var cap_s: int = s_idx
		sb_tab.pressed.connect(func() -> void: _on_slot_tab_pressed(cap_s))
		slot_tabs_hb.add_child(sb_tab)
		_slot_btns.append(sb_tab)

	var slot_sp: Control = Control.new()
	slot_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot_tabs_hb.add_child(slot_sp)

	_strategy_toggle_btn = CcBevelButton.new("⚡ 3.0 · Chiến Thuật ▾", "blue", 9.0)
	_strategy_toggle_btn.custom_minimum_size = Vector2(maxf(156.0, roundf(156.0 * _touch_scale)), chip_h)
	_strategy_toggle_btn.add_theme_font_size_override("font_size", 13)
	_strategy_toggle_btn.pressed.connect(func() -> void: _set_strategy_drawer_open(not _strategy_open))
	slot_tabs_hb.add_child(_strategy_toggle_btn)

	# Main Right Tray Housing Zones 2, 3, 4 (ZERO ScrollContainer!)
	_right_panel = PanelContainer.new()
	_right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_panel_sb = ThemeFactory.violet_modal_style()
	_right_panel_sb.bg_color.a = 0.88
	_right_panel_sb.shadow_color.a = 0.42
	_right_panel_sb.content_margin_left = 10.0
	_right_panel_sb.content_margin_right = 10.0
	_right_panel_sb.content_margin_top = 10.0
	_right_panel_sb.content_margin_bottom = 10.0
	_right_panel.add_theme_stylebox_override("panel", _right_panel_sb)
	right_col_vb.add_child(_right_panel)

	var right_vb: VBoxContainer = VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 6)
	_right_panel.add_child(right_vb)

	# Optional 1-Tap Swap Mode Banner (visible when _pending_swap_cid != "")
	_swap_banner = PanelContainer.new()
	_swap_banner.visible = false
	_swap_banner.add_theme_stylebox_override("panel", ThemeFactory._flat(Color("#2E1D08F2"), Color("#FACC15"), 2, 8, 8, 4))
	right_vb.add_child(_swap_banner)

	var swap_hb: HBoxContainer = HBoxContainer.new()
	swap_hb.add_theme_constant_override("separation", 8)
	_swap_banner.add_child(swap_hb)

	_swap_banner_lbl = Label.new()
	_swap_banner_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_swap_banner_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_swap_banner_lbl.add_theme_font_size_override("font_size", 12)
	_swap_banner_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
	swap_hb.add_child(_swap_banner_lbl)

	_swap_cancel_btn = CcBevelButton.new("HỦY", "crimson", 8.0)
	_swap_cancel_btn.custom_minimum_size = Vector2(maxf(66.0, roundf(66.0 * _touch_scale)), chip_h)
	_swap_cancel_btn.add_theme_font_size_override("font_size", 13)
	_swap_cancel_btn.pressed.connect(_cancel_swap_mode)
	swap_hb.add_child(_swap_cancel_btn)

	# Zone 2 (~450px tall — ZERO Scroll): 5-Col x up to 3-Row Visual Active Deck Mini-Card Grid
	var deck_grid_center: CenterContainer = CenterContainer.new()
	deck_grid_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deck_grid_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_child(deck_grid_center)

	_deck_grid = GridContainer.new()
	_deck_grid.columns = 5
	_deck_grid.add_theme_constant_override("h_separation", 9)
	_deck_grid.add_theme_constant_override("v_separation", 10)
	deck_grid_center.add_child(_deck_grid)

	# Zone 3 (38px tall): Active-Only Synergy Bar
	var syn_housing: PanelContainer = PanelContainer.new()
	syn_housing.custom_minimum_size = Vector2(0.0, 38.0)
	syn_housing.add_theme_stylebox_override("panel", ThemeFactory._flat(Color("#151124D8"), Color("#473F68"), 1, 8, 8, 4))
	right_vb.add_child(syn_housing)

	_synergy_flow = HFlowContainer.new()
	_synergy_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_synergy_flow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_synergy_flow.add_theme_constant_override("h_separation", 6)
	_synergy_flow.add_theme_constant_override("v_separation", 4)
	syn_housing.add_child(_synergy_flow)

	# Zone 4 (50px thumb-zone footer + 1-line validation status label)
	var footer_vb: VBoxContainer = VBoxContainer.new()
	footer_vb.add_theme_constant_override("separation", 4)
	right_vb.add_child(footer_vb)

	_status_lbl = Label.new()
	_status_lbl.clip_text = true
	_status_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_status_lbl.add_theme_font_size_override("font_size", 13)
	footer_vb.add_child(_status_lbl)

	var footer_h: float = maxf(50.0, roundf(50.0 * _touch_scale))
	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	footer_vb.add_child(btn_row)

	_meta_footer_btn = CcBevelButton.new("⚡ MẪU META", "purple", 10.0)
	_meta_footer_btn.custom_minimum_size = Vector2(128.0, footer_h)
	_meta_footer_btn.add_theme_font_size_override("font_size", 14)
	_meta_footer_btn.pressed.connect(func() -> void: _set_strategy_drawer_open(not _strategy_open))
	btn_row.add_child(_meta_footer_btn)

	_save_btn = CcBevelButton.new("LƯU & VỀ SẢNH", "green", 12.0)
	_save_btn.set_sparkle(true)
	_save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_save_btn.custom_minimum_size = Vector2(190.0, footer_h)
	_save_btn.add_theme_font_size_override("font_size", 16)
	_save_btn.pressed.connect(_on_save_pressed)
	btn_row.add_child(_save_btn)

	# =========================================================================
	# FLOATING OVERLAYS: Strategy Drawer (z=45), Action Popover (z=65), FX (z=80), Tooltip (z=90)
	# =========================================================================
	_build_strategy_drawer()
	_build_action_popover()

	_fx_layer = Control.new()
	_fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_layer.z_index = 80
	add_child(_fx_layer)

	_toast_lbl = Label.new()
	_toast_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_lbl.offset_top = 68.0
	_toast_lbl.offset_left = -280.0
	_toast_lbl.offset_right = 280.0
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.modulate.a = 0.0
	_toast_lbl.z_index = 88
	_toast_lbl.add_theme_color_override("font_color", Color("#FB7185"))
	_toast_lbl.add_theme_font_size_override("font_size", 19)
	add_child(_toast_lbl)

	_tooltip = CardTooltip.new()
	_tooltip.header_ref = _header
	_tooltip.card_forged.connect(_on_tooltip_card_forged)
	add_child(_tooltip)


func _build_strategy_drawer() -> void:
	_strategy_backdrop = Control.new()
	_strategy_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_strategy_backdrop.visible = false
	_strategy_backdrop.z_index = 44
	_strategy_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_strategy_backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_set_strategy_drawer_open(false)
		elif ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed:
			_set_strategy_drawer_open(false)
	)
	add_child(_strategy_backdrop)

	_strategy_drawer = PanelContainer.new()
	_strategy_drawer.visible = false
	_strategy_drawer.z_index = 45
	_strategy_drawer.custom_minimum_size = Vector2(416.0, 0.0)
	var dr_sb: StyleBoxFlat = ThemeFactory._bevel_box(Color("#1E1633FA"), Color("#F59E0B"), Color("#0C0818"), 3, 14, 14, 12)
	dr_sb.shadow_color = Color(0.01, 0.01, 0.04, 0.86)
	dr_sb.shadow_size = 18
	_strategy_drawer.add_theme_stylebox_override("panel", dr_sb)
	add_child(_strategy_drawer)

	var dr_vb: VBoxContainer = VBoxContainer.new()
	dr_vb.add_theme_constant_override("separation", 8)
	_strategy_drawer.add_child(dr_vb)

	var head_hb: HBoxContainer = HBoxContainer.new()
	head_hb.add_theme_constant_override("separation", 8)
	dr_vb.add_child(head_hb)

	var head_vb: VBoxContainer = VBoxContainer.new()
	head_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_vb.add_theme_constant_override("separation", 1)
	head_hb.add_child(head_vb)

	var dr_title: Label = Label.new()
	dr_title.text = "⚡ CHIẾN THUẬT & ĐƯỜNG CONG MANA"
	dr_title.add_theme_font_size_override("font_size", 14)
	dr_title.add_theme_color_override("font_color", Color("#FEF08A"))
	head_vb.add_child(dr_title)

	_drawer_summary_lbl = Label.new()
	_drawer_summary_lbl.text = "14/14 · 10 Tướng / 4 Phép"
	_drawer_summary_lbl.add_theme_font_size_override("font_size", 12)
	_drawer_summary_lbl.add_theme_color_override("font_color", Color("#BAE6FD"))
	head_vb.add_child(_drawer_summary_lbl)

	var btn_h44: float = maxf(44.0, roundf(44.0 * _touch_scale))
	var close_dr_btn: CcBevelButton = ThemeFactory.make_close_button(func() -> void: _set_strategy_drawer_open(false), Vector2(btn_h44, btn_h44))
	head_hb.add_child(close_dr_btn)

	_mana_curve_ctrl = Control.new()
	_mana_curve_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mana_curve_ctrl.custom_minimum_size = Vector2(0.0, 64.0)
	_mana_curve_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mana_curve_ctrl.draw.connect(_draw_mana_curve)
	dr_vb.add_child(_mana_curve_ctrl)

	var preset_hdr: Label = Label.new()
	preset_hdr.text = "✦ BỘ BÀI MẪU META CHUẨN"
	preset_hdr.add_theme_font_size_override("font_size", 12)
	preset_hdr.add_theme_color_override("font_color", Color("#C4B5FD"))
	dr_vb.add_child(preset_hdr)

	_meta_list_vb = VBoxContainer.new()
	_meta_list_vb.add_theme_constant_override("separation", 6)
	dr_vb.add_child(_meta_list_vb)
	_rebuild_meta_preset_buttons()

	_meta_info_lbl = Label.new()
	_meta_info_lbl.clip_text = true
	_meta_info_lbl.add_theme_font_size_override("font_size", 12)
	_meta_info_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
	dr_vb.add_child(_meta_info_lbl)

	var act_hb: HBoxContainer = HBoxContainer.new()
	act_hb.add_theme_constant_override("separation", 8)
	dr_vb.add_child(act_hb)

	_reset_default_btn = CcBevelButton.new("↺ MẶC ĐỊNH", "stone", 10.0)
	_reset_default_btn.custom_minimum_size = Vector2(maxf(128.0, roundf(128.0 * _touch_scale)), btn_h44)
	_reset_default_btn.add_theme_font_size_override("font_size", 13)
	_reset_default_btn.pressed.connect(func() -> void:
		_cards = GameData.default_arena_deck.duplicate()
		_pending_swap_cid = ""
		_refresh_all()
		_set_strategy_drawer_open(false)
		_show_toast("Đã khôi phục bộ bài mặc định ✓", Color("#BAE6FD"))
	)
	act_hb.add_child(_reset_default_btn)

	_apply_meta_btn = CcBevelButton.new("ÁP DỤNG META", "amber", 10.0)
	_apply_meta_btn.set_sheen(true)
	_apply_meta_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_meta_btn.custom_minimum_size = Vector2(maxf(144.0, roundf(144.0 * _touch_scale)), btn_h44)
	_apply_meta_btn.add_theme_font_size_override("font_size", 14)
	_apply_meta_btn.pressed.connect(_on_apply_meta_pressed)
	act_hb.add_child(_apply_meta_btn)


func _build_action_popover() -> void:
	_action_popover = PanelContainer.new()
	_action_popover.visible = false
	_action_popover.z_index = 65
	var pop_sb: StyleBoxFlat = ThemeFactory._bevel_box(Color("#120D20FA"), Color("#FACC15"), Color("#07050E"), 3, 12, 10, 8)
	pop_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.82)
	pop_sb.shadow_size = 14
	_action_popover.add_theme_stylebox_override("panel", pop_sb)
	add_child(_action_popover)

	_action_hb = HBoxContainer.new()
	_action_hb.add_theme_constant_override("separation", 8)
	_action_popover.add_child(_action_hb)


func _apply_touch_scale_metrics() -> void:
	var h44: float = maxf(44.0, roundf(44.0 * _touch_scale))
	var h50: float = maxf(50.0, roundf(50.0 * _touch_scale))
	for k_var: Variant in _filter_btns.keys():
		var fb: CcBevelButton = _filter_btns[k_var] as CcBevelButton
		fb.custom_minimum_size.y = h44
	if _mana_chip_btn != null:
		_mana_chip_btn.custom_minimum_size.y = h44
	for sb: CcBevelButton in _slot_btns:
		sb.custom_minimum_size = Vector2(maxf(74.0, roundf(74.0 * _touch_scale)), h44)
	if _strategy_toggle_btn != null:
		_strategy_toggle_btn.custom_minimum_size = Vector2(maxf(156.0, roundf(156.0 * _touch_scale)), h44)
	if _swap_cancel_btn != null:
		_swap_cancel_btn.custom_minimum_size = Vector2(maxf(66.0, roundf(66.0 * _touch_scale)), h44)
	if _meta_footer_btn != null:
		_meta_footer_btn.custom_minimum_size.y = h50
	if _save_btn != null:
		_save_btn.custom_minimum_size.y = h50
	if _reset_default_btn != null:
		_reset_default_btn.custom_minimum_size = Vector2(maxf(128.0, roundf(128.0 * _touch_scale)), h44)
	if _apply_meta_btn != null:
		_apply_meta_btn.custom_minimum_size = Vector2(maxf(144.0, roundf(144.0 * _touch_scale)), h44)


func _set_strategy_drawer_open(open: bool) -> void:
	_strategy_open = open
	if open:
		_hide_action_popover()
	if _strategy_backdrop != null:
		_strategy_backdrop.visible = open
	if _strategy_drawer != null:
		_strategy_drawer.visible = open
		if open:
			_position_strategy_drawer()
			if QA == null or not QA.active:
				_strategy_drawer.pivot_offset = Vector2(_strategy_drawer.size.x * 0.8, 0.0)
				_strategy_drawer.scale = Vector2(0.94, 0.94)
				var tw: Tween = create_tween()
				tw.tween_property(_strategy_drawer, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			else:
				_strategy_drawer.scale = Vector2.ONE
	_update_slot_and_meta_ui()


func _position_strategy_drawer() -> void:
	if _strategy_drawer == null:
		return
	var vp_sz: Vector2 = get_viewport_rect().size
	var rp_rect: Rect2 = _right_panel.get_global_rect() if _right_panel != null else Rect2(vp_sz.x - 460.0, 118.0, 400.0, 560.0)
	var target_w: float = clampf(rp_rect.size.x, 388.0, 468.0)
	_strategy_drawer.custom_minimum_size.x = target_w
	_strategy_drawer.reset_size()
	var dr_sz: Vector2 = _strategy_drawer.get_combined_minimum_size()
	dr_sz.x = maxf(target_w, dr_sz.x)
	_strategy_drawer.size = dr_sz
	var px: float = clampf(rp_rect.end.x - dr_sz.x, 14.0, maxf(14.0, vp_sz.x - dr_sz.x - 14.0))
	var py: float = clampf(rp_rect.position.y, 74.0, maxf(74.0, vp_sz.y - dr_sz.y - 14.0))
	_strategy_drawer.global_position = Vector2(px, py)


func _open_action_popover_for(cv: CardView, cid: String) -> void:
	if _action_popover == null or _action_hb == null or cv == null or not is_instance_valid(cv):
		return
	if _strategy_open:
		_set_strategy_drawer_open(false)
	if _selected_card_view != null and is_instance_valid(_selected_card_view) and _selected_card_view != cv:
		_selected_card_view.set_selected_lift(false)
	_selected_card_id = cid
	_selected_card_view = cv
	cv.set_selected_lift(true)

	for ch: Node in _action_hb.get_children():
		ch.queue_free()

	var gp: Dictionary = GameData.content.get("gameplay", {}) as Dictionary if GameData != null else {}
	var deck_cfg: Dictionary = gp.get("deck", {}) as Dictionary
	var arena_cfg: Dictionary = gp.get("arena", {}) as Dictionary
	var max_size: int = maxi(1, int(deck_cfg.get("size", 14)))
	var is_sp: bool = DrawDeck.is_spell_id(cid)
	var limit: int = maxi(1, int(arena_cfg.get("spellCopies", 1)) if is_sp else int(arena_cfg.get("heroCopies", 3)))
	var cnt: int = _count_card_in_deck(cid)
	var btn_h: float = maxf(44.0, roundf(44.0 * _touch_scale))

	if _cards.size() < max_size and cnt < limit:
		var add_btn: CcBevelButton = CcBevelButton.new("+ THÊM", "green", 9.0)
		add_btn.custom_minimum_size = Vector2(maxf(94.0, roundf(94.0 * _touch_scale)), btn_h)
		add_btn.add_theme_font_size_override("font_size", 13)
		add_btn.pressed.connect(func() -> void:
			_hide_action_popover()
			var err: String = add_card(cid)
			if err != "":
				_show_toast(err)
			else:
				_flip_active_tile_if_present(cid)
		)
		_action_hb.add_child(add_btn)
	elif _cards.size() >= max_size and cnt < limit:
		var sw_btn: CcBevelButton = CcBevelButton.new("⇄ THAY", "amber", 9.0)
		sw_btn.custom_minimum_size = Vector2(maxf(94.0, roundf(94.0 * _touch_scale)), btn_h)
		sw_btn.add_theme_font_size_override("font_size", 13)
		sw_btn.pressed.connect(func() -> void:
			_hide_action_popover()
			_start_swap_mode(cid)
		)
		_action_hb.add_child(sw_btn)

	if cnt > 0:
		var rem_btn: CcBevelButton = CcBevelButton.new("− BỚT", "crimson", 9.0)
		rem_btn.custom_minimum_size = Vector2(maxf(88.0, roundf(88.0 * _touch_scale)), btn_h)
		rem_btn.add_theme_font_size_override("font_size", 13)
		rem_btn.pressed.connect(func() -> void:
			_hide_action_popover()
			remove_card(cid)
		)
		_action_hb.add_child(rem_btn)

	var det_btn: CcBevelButton = CcBevelButton.new("⚒ CHI TIẾT", "purple", 9.0)
	det_btn.custom_minimum_size = Vector2(maxf(114.0, roundf(114.0 * _touch_scale)), btn_h)
	det_btn.add_theme_font_size_override("font_size", 13)
	det_btn.pressed.connect(func() -> void:
		_hide_action_popover()
		if _tooltip != null:
			_tooltip.show_for(cid, _cards, _catalog_order)
	)
	_action_hb.add_child(det_btn)

	_action_popover.visible = true
	_action_popover.reset_size()
	_position_action_popover(cv.get_global_rect())


func _position_action_popover(anchor_rect: Rect2) -> void:
	if _action_popover == null or not _action_popover.visible:
		return
	var vp_sz: Vector2 = get_viewport_rect().size
	var pop_sz: Vector2 = _action_popover.get_combined_minimum_size()
	_action_popover.size = pop_sz
	var px: float = anchor_rect.get_center().x - pop_sz.x * 0.5
	px = clampf(px, 64.0, maxf(64.0, vp_sz.x - pop_sz.x - 64.0))
	# Account for set_selected_lift(true) (-18px y + 1.06x scale) and protruding top-left Mana Crystal (~29px total).
	var lift_top_pad: float = 29.0
	var py_above: float = (anchor_rect.position.y - lift_top_pad) - pop_sz.y - 8.0
	var py_below: float = anchor_rect.end.y + 8.0
	var py: float = py_above if py_above >= 70.0 else py_below
	py = clampf(py, 70.0, maxf(70.0, vp_sz.y - pop_sz.y - 12.0))
	_action_popover.global_position = Vector2(px, py)


func _hide_action_popover() -> void:
	if _selected_card_view != null and is_instance_valid(_selected_card_view):
		_selected_card_view.set_selected_lift(false)
	_selected_card_view = null
	_selected_card_id = ""
	if _action_popover != null:
		_action_popover.visible = false


func _start_swap_mode(new_cid: String) -> void:
	_pending_swap_cid = new_cid
	_swap_pulse_t = 0.0
	_update_swap_mode_ui()


func _cancel_swap_mode() -> void:
	_pending_swap_cid = ""
	_update_swap_mode_ui()


func _update_swap_mode_ui() -> void:
	var active: bool = (_pending_swap_cid != "")
	if _swap_banner != null:
		_swap_banner.visible = active
	if active and _swap_banner_lbl != null:
		_swap_banner_lbl.text = "⇄ Chạm 1 thẻ trong Bộ Bài để thay bằng %s (hoặc chạm Hủy)" % _card_display_name(_pending_swap_cid)
	if _right_panel_sb != null and _right_panel != null:
		_right_panel_sb.border_color = Color("#FACC15") if active else Color("#EAC165")
		_right_panel.queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if _tooltip != null and _tooltip.visible:
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if _pointer_source == "":
					_pointer_source = "mouse"
					_on_pointer_down(mb.global_position)
			elif _pointer_source == "mouse":
				_on_pointer_up(mb.global_position)
				_pointer_source = ""
	elif event is InputEventMouseMotion and _pointer_source == "mouse":
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_on_pointer_move(mm.global_position)
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			if _pointer_source == "":
				_pointer_source = "touch"
				_on_pointer_down(st.position)
		elif _pointer_source == "touch":
			_on_pointer_up(st.position)
			_pointer_source = ""
	elif event is InputEventScreenDrag and _pointer_source == "touch":
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		_on_pointer_move(sd.position)


func _on_pointer_down(gpos: Vector2) -> void:
	_dismissed_card_on_press = null
	if _action_popover != null and _action_popover.visible:
		if not _action_popover.get_global_rect().has_point(gpos):
			if _selected_card_view != null and is_instance_valid(_selected_card_view) and _selected_card_view.get_global_rect().has_point(gpos):
				_dismissed_card_on_press = _selected_card_view
			_hide_action_popover()

	if _strategy_open:
		return

	_press_cat_cv = null
	_tray_gesture_active = false
	_tray_pressed_tile_cid = ""
	_press_start_pos = gpos

	if _scroll_left != null and _scroll_left.get_global_rect().has_point(gpos):
		for cid_v: Variant in _catalog_views.keys():
			var cv: CardView = _catalog_views[cid_v] as CardView
			if cv != null and is_instance_valid(cv) and cv.is_visible_in_tree() and cv.get_global_rect().has_point(gpos):
				_press_cat_cv = cv
				break
	elif _right_panel != null and _right_panel.get_global_rect().has_point(gpos):
		_tray_gesture_active = true
		_tray_start_pos = gpos
		_tray_pressed_tile_cid = _hit_test_active_tile(gpos)


func _on_pointer_move(gpos: Vector2) -> void:
	if _drag_ghost != null and is_instance_valid(_drag_ghost):
		_drag_ghost.global_position = gpos - _drag_ghost.size * 0.5
		_update_drag_hover_highlight(gpos)
		return

	if _press_cat_cv != null and is_instance_valid(_press_cat_cv):
		var d: Vector2 = gpos - _press_start_pos
		if absf(d.y) > 16.0 and absf(d.y) >= absf(d.x):
			_press_cat_cv = null
		elif d.x > 18.0 and absf(d.x) > absf(d.y) * 1.2:
			var drag_card: CardView = _press_cat_cv
			_press_cat_cv = null
			drag_card._pressing = false
			drag_card._cancel_tap_and_hold()
			_hide_action_popover()
			_spawn_drag_ghost(drag_card.card_id, gpos)

	if _tray_gesture_active and _tray_pressed_tile_cid != "":
		var dt: Vector2 = gpos - _tray_start_pos
		if dt.length() > 18.0 and _active_tile_views.has(_tray_pressed_tile_cid):
			var tcv: CardView = _active_tile_views[_tray_pressed_tile_cid] as CardView
			if tcv != null and is_instance_valid(tcv):
				tcv._pressing = false
				tcv._cancel_tap_and_hold()


func _on_pointer_up(gpos: Vector2) -> void:
	_press_cat_cv = null

	if _drag_ghost != null and is_instance_valid(_drag_ghost):
		var dropped_cid: String = _drag_cid
		_clear_drag_hover_highlight()
		_drag_ghost.queue_free()
		_drag_ghost = null
		_drag_cid = ""
		_handle_drag_drop(dropped_cid, gpos)
		return

	if _tray_gesture_active:
		_tray_gesture_active = false
		var d: Vector2 = gpos - _tray_start_pos
		var tile_cid: String = _tray_pressed_tile_cid
		_tray_pressed_tile_cid = ""
		var tray_left_x: float = _right_panel.get_global_rect().position.x if _right_panel != null else 0.0
		if tile_cid != "" and ((d.y > 36.0 and absf(d.y) > absf(d.x) * 1.1) or (d.x < -46.0 and gpos.x < tray_left_x)):
			_hide_action_popover()
			var nm: String = _card_display_name(tile_cid)
			remove_card(tile_cid)
			_show_toast("Đã bớt 1 × %s" % nm, Color("#FCA5A5"))
			return
		if absf(d.x) > 46.0 and absf(d.x) > absf(d.y) * 1.4:
			_hide_action_popover()
			var cur_slot: int = Session.get_active_deck_slot() if Session != null else 0
			var step: int = 1 if d.x < 0.0 else -1
			var next_slot: int = ((cur_slot + step) % 3 + 3) % 3
			_switch_slot_with_transition(next_slot, -1.0 if d.x < 0.0 else 1.0)


func _spawn_drag_ghost(cid: String, gpos: Vector2) -> void:
	if _drag_ghost != null and is_instance_valid(_drag_ghost):
		_drag_ghost.queue_free()
	_drag_cid = cid
	_drag_ghost = CardView.new()
	_drag_ghost.z_index = 85
	add_child(_drag_ghost)
	_drag_ghost.setup(cid, -1, false, Vector2(92.0, 122.0), false)
	_drag_ghost.size = Vector2(92.0, 122.0)
	_drag_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drag_ghost.set_showcase_foil(true)
	_drag_ghost.modulate.a = 0.94
	_drag_ghost.global_position = gpos - Vector2(46.0, 61.0)
	_update_drag_hover_highlight(gpos)


func _update_drag_hover_highlight(gpos: Vector2) -> void:
	var hit_cid: String = _hit_test_active_tile(gpos)
	if hit_cid == _drag_hover_tile_cid:
		return
	if _drag_hover_tile_cid != "" and _active_tile_views.has(_drag_hover_tile_cid):
		var old_t: CardView = _active_tile_views[_drag_hover_tile_cid] as CardView
		if old_t != null and is_instance_valid(old_t):
			old_t.set_selected_lift(false)
	_drag_hover_tile_cid = hit_cid
	if _drag_hover_tile_cid != "" and _active_tile_views.has(_drag_hover_tile_cid):
		var new_t: CardView = _active_tile_views[_drag_hover_tile_cid] as CardView
		if new_t != null and is_instance_valid(new_t):
			new_t.set_selected_lift(true)


func _clear_drag_hover_highlight() -> void:
	if _drag_hover_tile_cid != "" and _active_tile_views.has(_drag_hover_tile_cid):
		var old_t: CardView = _active_tile_views[_drag_hover_tile_cid] as CardView
		if old_t != null and is_instance_valid(old_t):
			old_t.set_selected_lift(false)
	_drag_hover_tile_cid = ""


func _handle_drag_drop(dragged_cid: String, gpos: Vector2) -> void:
	if dragged_cid == "" or _right_panel == null or not _right_panel.get_global_rect().has_point(gpos):
		return
	var gp: Dictionary = GameData.content.get("gameplay", {}) as Dictionary if GameData != null else {}
	var max_size: int = maxi(1, int((gp.get("deck", {}) as Dictionary).get("size", 14)))
	var target_tile_cid: String = _hit_test_active_tile(gpos)
	if _cards.size() < max_size:
		var err_add: String = add_card(dragged_cid)
		if err_add != "":
			if target_tile_cid != "" and target_tile_cid != dragged_cid:
				var err_sw_fb: String = swap_card(target_tile_cid, dragged_cid)
				if err_sw_fb != "":
					_show_toast(err_sw_fb)
				else:
					_flip_active_tile_if_present(dragged_cid)
			else:
				_show_toast(err_add)
		else:
			_flip_active_tile_if_present(dragged_cid)
	elif target_tile_cid != "":
		var err_sw: String = swap_card(target_tile_cid, dragged_cid)
		if err_sw != "":
			_show_toast(err_sw)
		else:
			_show_toast("Đã thay %s → %s ✓" % [_card_display_name(target_tile_cid), _card_display_name(dragged_cid)], Color("#86EFAC"))
			_flip_active_tile_if_present(dragged_cid)
	else:
		_start_swap_mode(dragged_cid)


func _hit_test_active_tile(gpos: Vector2) -> String:
	for cid_v: Variant in _active_tile_views.keys():
		var tcv: CardView = _active_tile_views[cid_v] as CardView
		if tcv != null and is_instance_valid(tcv) and tcv.is_visible_in_tree() and tcv.get_global_rect().has_point(gpos):
			return str(cid_v)
	return ""


func _on_tooltip_card_forged(_cid: String, _new_lv: int) -> void:
	if _header != null:
		_header.refresh_from_session("BỘ BÀI & LÒ RÈN")
	_refresh_all()


func _draw_forge_sanctum_bg(bg: Control) -> void:
	var s: Vector2 = bg.size
	if s.x <= 4.0 or s.y <= 4.0:
		return
	CcDraw.draw_grad_poly(
		bg,
		PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0.0), s, Vector2(0.0, s.y)]),
		Color("#1A122B"),
		Color("#0A0713"),
	)
	var hearth_c: Vector2 = Vector2(s.x * 0.46, s.y * 0.94)
	var ember_rings: Array[Array] = [
		[s.x * 0.46, Color(0.82, 0.24, 0.08, 0.08)],
		[s.x * 0.35, Color(0.94, 0.36, 0.09, 0.11)],
		[s.x * 0.25, Color(0.98, 0.52, 0.14, 0.14)],
		[s.x * 0.16, Color(0.99, 0.70, 0.22, 0.17)],
		[s.x * 0.09, Color(1.00, 0.86, 0.44, 0.20)],
	]
	for er: Array in ember_rings:
		bg.draw_circle(hearth_c, float(er[0]), er[1] as Color)

	var arch_col: Color = Color(0.50, 0.34, 0.80, 0.10)
	bg.draw_arc(Vector2(s.x * 0.5, s.y * 0.96), s.x * 0.48, PI * 1.06, PI * 1.94, 48, arch_col, 2.5, true)
	bg.draw_arc(Vector2(s.x * 0.5, s.y * 0.96), s.x * 0.40, PI * 1.08, PI * 1.92, 48, Color(0.98, 0.66, 0.20, 0.09), 1.8, true)

	var comp_c: Vector2 = Vector2(s.x * 0.44, s.y * 0.55)
	bg.draw_arc(comp_c, 195.0, 0.0, TAU, 64, Color(0.99, 0.76, 0.28, 0.13), 1.9, true)
	bg.draw_arc(comp_c, 265.0, 0.0, TAU, 64, Color(0.98, 0.52, 0.16, 0.11), 1.6, true)
	bg.draw_arc(comp_c, 335.0, 0.0, TAU, 64, Color(0.62, 0.42, 0.98, 0.11), 1.5, true)
	for ti: int in range(24):
		var ang: float = float(ti) * (TAU / 24.0)
		var dir: Vector2 = Vector2(cos(ang), sin(ang))
		var r_in: float = 253.0 if (ti % 3 == 0) else 258.0
		var t_col: Color = Color(0.99, 0.82, 0.36, 0.16 if (ti % 6 == 0) else 0.09)
		bg.draw_line(comp_c + dir * r_in, comp_c + dir * 265.0, t_col, 1.8 if (ti % 6 == 0) else 1.1, true)
		if ti % 6 == 0:
			var dp: Vector2 = comp_c + dir * 195.0
			bg.draw_colored_polygon(PackedVector2Array([
				dp + Vector2(0.0, -5.0), dp + Vector2(5.0, 0.0), dp + Vector2(0.0, 5.0), dp + Vector2(-5.0, 0.0),
			]), Color(0.99, 0.80, 0.30, 0.18))

	var av: Vector2 = comp_c + Vector2(0.0, 12.0)
	var anvil_pts: PackedVector2Array = PackedVector2Array([
		av + Vector2(-68.0, -24.0),
		av + Vector2(58.0, -24.0),
		av + Vector2(82.0, -14.0),
		av + Vector2(54.0, -4.0),
		av + Vector2(28.0, 12.0),
		av + Vector2(46.0, 36.0),
		av + Vector2(-46.0, 36.0),
		av + Vector2(-28.0, 12.0),
		av + Vector2(-52.0, -4.0),
	])
	bg.draw_colored_polygon(anvil_pts, Color(0.98, 0.62, 0.18, 0.045))
	bg.draw_polyline(CcDraw.close_polyline(anvil_pts), Color(0.99, 0.78, 0.32, 0.085), 1.6, true)


func _rebuild_meta_preset_buttons() -> void:
	if _meta_list_vb == null:
		return
	for ch: Node in _meta_list_vb.get_children():
		ch.queue_free()
	_meta_btns.clear()
	var btn_h: float = maxf(44.0, roundf(44.0 * _touch_scale))
	for m_idx: int in range(_meta_presets.size()):
		var p_dict: Dictionary = _meta_presets[m_idx]
		var s_title: String = str(p_dict.get("name", "")).strip_edges()
		if s_title == "":
			s_title = "Preset %d" % (m_idx + 1)
		var tag_s: String = str(p_dict.get("tag", "")).strip_edges()
		var avg_p: float = _compute_avg_mana(p_dict.get("cards", []) as Array)
		var full_lbl: String = ("%s · %s (⚡%.1f)" % [s_title, tag_s, avg_p]) if tag_s != "" else ("%s (⚡%.1f)" % [s_title, avg_p])
		var mb: CcBevelButton = CcBevelButton.new(full_lbl, "stone", 9.0)
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.custom_minimum_size = Vector2(0.0, btn_h)
		mb.add_theme_font_size_override("font_size", 13)
		var cap_m: int = m_idx
		mb.pressed.connect(func() -> void:
			_selected_meta_idx = cap_m
			_update_slot_and_meta_ui()
		)
		_meta_list_vb.add_child(mb)
		_meta_btns.append(mb)


func _on_role_chip_pressed(fid: String) -> void:
	_hide_action_popover()
	if fid == "ALL":
		_role_filter = "ALL"
		_mana_filter_idx = 0
	else:
		_role_filter = "ALL" if _role_filter == fid else fid
	_active_filter = _role_filter
	_update_filter_tabs()
	_populate_catalog()
	_refresh_all()


func _on_mana_chip_pressed() -> void:
	_hide_action_popover()
	_mana_filter_idx = (_mana_filter_idx + 1) % MANA_FILTER_KEYS.size()
	_active_filter = MANA_FILTER_KEYS[_mana_filter_idx] if _role_filter == "ALL" else _role_filter
	_update_filter_tabs()
	_populate_catalog()
	_refresh_all()


func _update_filter_tabs() -> void:
	var all_clear: bool = (_role_filter == "ALL" and _mana_filter_idx == 0)
	for k_var: Variant in _filter_btns.keys():
		var k: String = str(k_var)
		var b: CcBevelButton = _filter_btns[k] as CcBevelButton
		var is_on: bool = all_clear if k == "ALL" else (_role_filter == k)
		b.configure("purple" if is_on else "stone")
		b.set_sheen(is_on and k != "ALL")
	if _mana_chip_btn != null:
		var mana_active: bool = _mana_filter_idx > 0
		_mana_chip_btn.text = MANA_FILTER_LABELS[_mana_filter_idx]
		_mana_chip_btn.configure("amber" if mana_active else "stone")
		_mana_chip_btn.set_sheen(mana_active)
		_mana_chip_btn.queue_redraw()


func _update_grid_cols() -> void:
	if _grid == null:
		return
	var vp_w: float = get_viewport_rect().size.x
	var pad_l: float = float(_main_margin.get_theme_constant("margin_left")) if _main_margin != null else 60.0
	var pad_r: float = float(_main_margin.get_theme_constant("margin_right")) if _main_margin != null else 60.0
	var body_w: float = maxf(640.0, vp_w - pad_l - pad_r - 12.0)
	var right_min_w: float = 424.0
	var left_target_w: float = minf(body_w * 0.575, body_w - right_min_w)
	var avail_w: float = maxf(360.0, left_target_w - 24.0)
	var max_fit: int = maxi(1, int(floor((avail_w + 14.0) / 126.0)))
	var cfg_cols: int = int((GameData.combat_ui() if GameData != null else {}).get("deckGridColumns", 0))
	if cfg_cols >= 3:
		_grid.columns = mini(clampi(cfg_cols, 3, 8), maxi(3, max_fit))
	else:
		_grid.columns = clampi(max_fit, 4, 6)


func _passes_filter(cid: String, cost: int, is_sp: bool) -> bool:
	var role_ok: bool = true
	match _role_filter:
		"SPELL":
			role_ok = is_sp
		"guardian", "vanguard", "ranger", "mage", "support":
			if is_sp:
				role_ok = false
			else:
				var h: Dictionary = GameData.get_hero(cid) if GameData != null else {}
				role_ok = (str(h.get("role", "")) == _role_filter)
		_:
			role_ok = true
	if not role_ok:
		return false

	var mana_key: String = MANA_FILTER_KEYS[_mana_filter_idx]
	match mana_key:
		"1-2":
			return cost <= 2
		"3":
			return cost == 3
		"4":
			return cost == 4
		"5+":
			return cost >= 5
		_:
			return true


func _populate_catalog() -> void:
	_hide_action_popover()
	for ch: Node in _grid.get_children():
		ch.queue_free()
	_catalog_views.clear()
	_catalog_order.clear()

	if GameData == null:
		return

	var all_entries: Array[Dictionary] = []
	for h: Dictionary in GameData.heroes_list:
		all_entries.append({ "id": str(h.get("id", "")), "cost": int(h.get("cost", 2)), "spell": false })
	var spells_map: Dictionary = ((GameData.content.get("gameplay", {}) as Dictionary).get("spells", {})) as Dictionary
	for sp_id_var: Variant in spells_map.keys():
		var sp_id: String = str(sp_id_var)
		var sp: Dictionary = GameData.arena_spell(sp_id)
		if sp.is_empty() or not bool(sp.get("enabled", true)):
			continue
		all_entries.append({ "id": sp_id, "cost": int(sp.get("cost", 2)), "spell": true })

	for entry: Dictionary in all_entries:
		var cid: String = str(entry["id"])
		var cost: int = int(entry["cost"])
		var is_sp: bool = bool(entry["spell"])
		if not _passes_filter(cid, cost, is_sp):
			continue
		var cv: CardView = CardView.new()
		_grid.add_child(cv)
		cv.setup(cid, -1, false, Vector2(112.0, 148.0))
		cv.set_interactive(true)
		cv.tapped.connect(func(card: CardView) -> void:
			if _dismissed_card_on_press == card:
				_dismissed_card_on_press = null
				return
			_open_action_popover_for(card, card.card_id)
		)
		cv.long_pressed.connect(func(card: CardView) -> void:
			_hide_action_popover()
			if _tooltip != null:
				_tooltip.show_for(card.card_id, _cards, _catalog_order)
		)
		_catalog_views[cid] = cv
		_catalog_order.append(cid)


func add_card(cid: String) -> String:
	var gp: Dictionary = GameData.content.get("gameplay", {}) as Dictionary
	var deck_cfg: Dictionary = gp.get("deck", {}) as Dictionary
	var arena_cfg: Dictionary = gp.get("arena", {}) as Dictionary
	var max_size: int = int(deck_cfg.get("size", 14))
	if _cards.size() >= max_size:
		return "Bộ bài đã đủ %d thẻ." % max_size
	var is_sp: bool = DrawDeck.is_spell_id(cid)
	var limit: int = int(arena_cfg.get("spellCopies", 1)) if is_sp else int(arena_cfg.get("heroCopies", 3))
	var cnt: int = _count_card_in_deck(cid)
	if cnt >= limit:
		return "Mỗi %s tối đa %d bản trong bộ bài." % ["phép" if is_sp else "tướng", limit]
	_cards.append(cid)
	if _cards.size() >= max_size and _pending_swap_cid == cid and _count_card_in_deck(cid) >= limit:
		_pending_swap_cid = ""
	_refresh_all()
	return ""


func remove_card(cid: String) -> void:
	var idx: int = _cards.rfind(cid)
	if idx >= 0:
		_cards.remove_at(idx)
		if _pending_swap_cid != "" and _cards.size() < maxi(1, int(((GameData.content.get("gameplay", {}) as Dictionary).get("deck", {}) as Dictionary).get("size", 14))):
			_pending_swap_cid = ""
		_refresh_all()


func swap_card(old_cid: String, new_cid: String) -> String:
	if old_cid == new_cid:
		return "Thẻ thay thế trùng với thẻ hiện tại."
	var idx: int = _cards.rfind(old_cid)
	if idx < 0:
		return "Không tìm thấy thẻ cần thay trong bộ bài."
	var gp: Dictionary = GameData.content.get("gameplay", {}) as Dictionary
	var deck_cfg: Dictionary = gp.get("deck", {}) as Dictionary
	var arena_cfg: Dictionary = gp.get("arena", {}) as Dictionary
	var spells_cfg: Dictionary = gp.get("spells", {}) as Dictionary
	var is_sp_new: bool = DrawDeck.is_spell_id(new_cid)
	if is_sp_new:
		var sc: Dictionary = spells_cfg.get(new_cid, {}) as Dictionary
		if sc.is_empty() or not bool(sc.get("enabled", false)):
			return "Phép không hợp lệ hoặc đã bị tắt."
	elif not GameData.heroes_by_id.has(new_cid):
		return "Tướng thay thế không hợp lệ."

	var limit: int = int(arena_cfg.get("spellCopies", 1)) if is_sp_new else int(arena_cfg.get("heroCopies", 3))
	var cand: Array[String] = _cards.duplicate()
	cand[idx] = new_cid
	var new_cnt: int = 0
	var hero_cnt: int = 0
	var spell_cnt: int = 0
	for c_id: String in cand:
		if c_id == new_cid:
			new_cnt += 1
		if DrawDeck.is_spell_id(c_id):
			spell_cnt += 1
		else:
			hero_cnt += 1
	if new_cnt > limit:
		return "Mỗi %s tối đa %d bản trong bộ bài." % ["phép" if is_sp_new else "tướng", limit]

	var req_size: int = int(deck_cfg.get("size", 14))
	if cand.size() == req_size:
		var min_h: int = int(deck_cfg.get("minHeroes", 4))
		var min_s: int = int(deck_cfg.get("minSpells", 1))
		if hero_cnt < min_h or spell_cnt < min_s:
			return "Deck cần ít nhất %d tướng và %d phép." % [min_h, min_s]

	_cards[idx] = new_cid
	_pending_swap_cid = ""
	_refresh_all()
	return ""


func is_valid() -> bool:
	var gp: Dictionary = GameData.content.get("gameplay", {}) as Dictionary
	return DrawDeck.deck_error(_cards, gp, GameData.heroes_by_id, true) == ""


func _count_card_in_deck(cid: String) -> int:
	var cnt: int = 0
	for c: String in _cards:
		if c == cid:
			cnt += 1
	return cnt


func _card_display_name(cid: String) -> String:
	if GameData == null:
		return cid
	if DrawDeck.is_spell_id(cid):
		return str(GameData.arena_spell(cid).get("name", cid))
	return str(GameData.get_hero(cid).get("name", cid))


func _active_tile_metrics() -> Dictionary:
	var vp_w: float = get_viewport_rect().size.x
	if vp_w >= 1460.0:
		return { "size": Vector2(90.0, 120.0), "h_sep": 10, "v_sep": 10 }
	if vp_w < 1220.0:
		return { "size": Vector2(74.0, 98.0), "h_sep": 8, "v_sep": 10 }
	return { "size": Vector2(78.0, 104.0), "h_sep": 9, "v_sep": 10 }


func _refresh_all() -> void:
	var gp: Dictionary = GameData.content.get("gameplay", {}) as Dictionary if GameData != null else {}
	var err: String = DrawDeck.deck_error(_cards, gp, GameData.heroes_by_id, true) if GameData != null else ""
	var ok: bool = (err == "")

	var deck_cfg: Dictionary = gp.get("deck", {}) as Dictionary
	var arena_cfg: Dictionary = gp.get("arena", {}) as Dictionary
	var deck_size: int = maxi(1, int(deck_cfg.get("size", 14)))
	var hero_limit: int = maxi(1, int(arena_cfg.get("heroCopies", 3)))
	var spell_limit: int = maxi(1, int(arena_cfg.get("spellCopies", 1)))

	if _header != null:
		_header.refresh_from_session("BỘ BÀI & LÒ RÈN")

	var hero_cnt_d: int = 0
	var spell_cnt_d: int = 0
	_mana_buckets = [0, 0, 0, 0]
	for c_m: String in _cards:
		var is_sp_m: bool = DrawDeck.is_spell_id(c_m)
		if is_sp_m:
			spell_cnt_d += 1
		else:
			hero_cnt_d += 1
		var info_m: Dictionary = (GameData.arena_spell(c_m) if is_sp_m else GameData.get_hero(c_m)) if GameData != null else {}
		var cst_m: int = int(info_m.get("cost", 3))
		if cst_m <= 2:
			_mana_buckets[0] += 1
		elif cst_m == 3:
			_mana_buckets[1] += 1
		elif cst_m == 4:
			_mana_buckets[2] += 1
		else:
			_mana_buckets[3] += 1

	var avg_mana: float = _compute_avg_mana(_cards)
	if _strategy_toggle_btn != null:
		_strategy_toggle_btn.text = "⚡ %.1f · Chiến Thuật %s" % [avg_mana, ("▴" if _strategy_open else "▾")]
		_strategy_toggle_btn.queue_redraw()
	if _drawer_summary_lbl != null:
		_drawer_summary_lbl.text = "%d/%d · %d Tướng / %d Phép · TB %.1f⚡" % [_cards.size(), deck_size, hero_cnt_d, spell_cnt_d, avg_mana]
	if _mana_curve_ctrl != null:
		_mana_curve_ctrl.queue_redraw()

	_update_slot_and_meta_ui()
	_update_swap_mode_ui()

	if _status_lbl != null:
		_status_lbl.text = ("✓ Bộ bài hợp lệ (%d/%d · %dT/%dP)" % [_cards.size(), deck_size, hero_cnt_d, spell_cnt_d]) if ok else err
		_status_lbl.add_theme_color_override("font_color", Color("#4ADE80") if ok else Color("#FCA5A5"))
	if _save_btn != null:
		_save_btn.disabled = not ok
		_save_btn.queue_redraw()

	var counts: Dictionary = {}
	var order: Array[String] = []
	for c: String in _cards:
		if not counts.has(c):
			order.append(c)
		counts[c] = int(counts.get(c, 0)) + 1

	for cid_var: Variant in _catalog_views.keys():
		var cid: String = str(cid_var)
		var cv: CardView = _catalog_views[cid] as CardView
		var cnt: int = int(counts.get(cid, 0))
		var is_sp_cat: bool = DrawDeck.is_spell_id(cid)
		var lim_cat: int = spell_limit if is_sp_cat else hero_limit
		var lv_cat: int = Session.get_card_level(cid) if Session != null else 1
		cv.set_marker("equipped:%d/%d:%d" % [cnt, lim_cat, lv_cat])

	_refresh_active_deck_grid()
	_refresh_synergy_bar(order, gp)


func _refresh_active_deck_grid() -> void:
	if _deck_grid == null:
		return
	for ch: Node in _deck_grid.get_children():
		ch.queue_free()
	_active_tile_views.clear()

	var gp: Dictionary = GameData.content.get("gameplay", {}) as Dictionary if GameData != null else {}
	var deck_cfg: Dictionary = gp.get("deck", {}) as Dictionary
	var arena_cfg: Dictionary = gp.get("arena", {}) as Dictionary
	var deck_size: int = maxi(1, int(deck_cfg.get("size", 14)))
	var hero_limit: int = maxi(1, int(arena_cfg.get("heroCopies", 3)))
	var spell_limit: int = maxi(1, int(arena_cfg.get("spellCopies", 1)))

	var metrics: Dictionary = _active_tile_metrics()
	var tile_sz: Vector2 = metrics["size"] as Vector2
	_deck_grid.add_theme_constant_override("h_separation", int(metrics["h_sep"]))
	_deck_grid.add_theme_constant_override("v_separation", int(metrics["v_sep"]))

	var counts: Dictionary = {}
	var order: Array[String] = []
	for c: String in _cards:
		if not counts.has(c):
			order.append(c)
		counts[c] = int(counts.get(c, 0)) + 1

	for cid: String in order:
		var cnt: int = int(counts[cid])
		var lim: int = spell_limit if DrawDeck.is_spell_id(cid) else hero_limit
		var tile_cv: CardView = CardView.new()
		_deck_grid.add_child(tile_cv)
		tile_cv.setup(cid, -1, true, tile_sz, false)
		tile_cv.set_interactive(true)
		tile_cv.set_marker("deck_stack:%d/%d" % [cnt, lim])
		var cap_cid: String = cid
		tile_cv.tapped.connect(func(card: CardView) -> void:
			if _pending_swap_cid != "":
				var new_id: String = _pending_swap_cid
				var old_nm: String = _card_display_name(cap_cid)
				var new_nm: String = _card_display_name(new_id)
				var sw_err: String = swap_card(cap_cid, new_id)
				if sw_err != "":
					_show_toast(sw_err)
				else:
					_show_toast("Đã thay %s → %s ✓" % [old_nm, new_nm], Color("#86EFAC"))
					_flip_active_tile_if_present(new_id)
				return
			if _dismissed_card_on_press == card:
				_dismissed_card_on_press = null
				return
			_open_action_popover_for(card, cap_cid)
		)
		tile_cv.long_pressed.connect(func(_card: CardView) -> void:
			_hide_action_popover()
			if _tooltip != null:
				_tooltip.show_for(cap_cid, _cards, _catalog_order)
		)
		_active_tile_views[cid] = tile_cv

	if _cards.size() < deck_size and order.size() < 15:
		var missing: int = deck_size - _cards.size()
		var empty_frames: int = mini(missing, 15 - order.size())
		for e_idx: int in range(empty_frames):
			var label_txt: String = ("+ Thiếu %d" % missing) if e_idx == 0 else "+"
			var slot_ctrl: Control = _make_empty_slot_frame(tile_sz, label_txt)
			_deck_grid.add_child(slot_ctrl)


func _make_empty_slot_frame(tile_sz: Vector2, label_txt: String) -> Control:
	var frame: Control = Control.new()
	frame.custom_minimum_size = tile_sz
	frame.mouse_filter = Control.MOUSE_FILTER_PASS
	frame.draw.connect(func() -> void:
		var s: Vector2 = frame.size
		if s.x <= 8.0 or s.y <= 8.0:
			return
		var r: Rect2 = Rect2(Vector2(1.5, 1.5), s - Vector2(3.0, 3.0))
		frame.draw_rect(r, Color(0.08, 0.06, 0.14, 0.42))
		var dash_col: Color = Color(0.58, 0.64, 0.78, 0.55)
		var step: float = 9.0
		var dash: float = 5.0
		var x: float = r.position.x
		while x < r.end.x:
			var x2: float = minf(r.end.x, x + dash)
			frame.draw_line(Vector2(x, r.position.y), Vector2(x2, r.position.y), dash_col, 1.5)
			frame.draw_line(Vector2(x, r.end.y), Vector2(x2, r.end.y), dash_col, 1.5)
			x += step
		var y: float = r.position.y
		while y < r.end.y:
			var y2: float = minf(r.end.y, y + dash)
			frame.draw_line(Vector2(r.position.x, y), Vector2(r.position.x, y2), dash_col, 1.5)
			frame.draw_line(Vector2(r.end.x, y), Vector2(r.end.x, y2), dash_col, 1.5)
			y += step
		var f: Font = ThemeFactory.font_bold()
		if f != null:
			var fs: int = 11 if label_txt.length() > 2 else 18
			frame.draw_string_outline(f, Vector2(2.0, s.y * 0.5 + float(fs) * 0.36), label_txt, HORIZONTAL_ALIGNMENT_CENTER, s.x - 4.0, fs, 4, Color("#09070F"))
			frame.draw_string(f, Vector2(2.0, s.y * 0.5 + float(fs) * 0.36), label_txt, HORIZONTAL_ALIGNMENT_CENTER, s.x - 4.0, fs, Color("#BAE6FD"))
	)
	return frame


func _refresh_synergy_bar(order: Array[String], gp: Dictionary) -> void:
	if _synergy_flow == null or GameData == null:
		return
	for ch: Node in _synergy_flow.get_children():
		ch.queue_free()

	var unique_heroes: Array[String] = []
	for cid: String in order:
		if not DrawDeck.is_spell_id(cid):
			unique_heroes.append(cid)

	var syn: Dictionary = SynergySystem.deck_traits(unique_heroes, GameData.heroes_by_id)
	var arena_cfg_s: Dictionary = gp.get("arena", {}) as Dictionary
	var tiers_cfg: Dictionary = arena_cfg_s.get("tiers", {}) as Dictionary
	var syn_cfg: Dictionary = gp.get("synergies", {}) as Dictionary

	var active_count: int = 0
	for k_var: Variant in syn.keys():
		var tid: String = str(k_var)
		var cnt: int = int(syn[tid])
		var min_req: int = _synergy_min_required(tid, tiers_cfg, syn_cfg)
		if cnt < min_req:
			continue
		active_count += 1
		var is_org: bool = GameData.traits_origins.has(tid)
		var meta: Dictionary = (GameData.traits_origins.get(tid, {}) if is_org else GameData.traits_roles.get(tid, {})) as Dictionary
		var t_col: Color = Color(str(meta.get("color", "#CBD5E1")))
		var p: PanelContainer = PanelContainer.new()
		p.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#1E1834F0"), t_col))
		_synergy_flow.add_child(p)
		var l: Label = Label.new()
		l.text = "%s %d" % [str(meta.get("name", tid)), cnt]
		l.add_theme_font_size_override("font_size", 12)
		l.add_theme_color_override("font_color", t_col.lightened(0.18))
		p.add_child(l)

	if active_count == 0:
		var hint_lbl: Label = Label.new()
		hint_lbl.text = "Chưa kích hoạt Tộc/Hệ (cần ≥2 tướng cùng hệ)"
		hint_lbl.add_theme_font_size_override("font_size", 12)
		hint_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
		_synergy_flow.add_child(hint_lbl)


func _flip_active_tile_if_present(cid: String) -> void:
	if _active_tile_views.has(cid):
		var tcv: CardView = _active_tile_views[cid] as CardView
		if tcv != null and is_instance_valid(tcv) and (QA == null or not QA.active):
			UiFx.play_card_flip_3d(tcv, {
				"from": 0.0,
				"to": 1.0,
				"duration": 0.25,
				"dir": 1.0,
				"axis": 0.0,
				"fx_layer": _fx_layer,
			})


func _draw_mana_curve() -> void:
	if _mana_curve_ctrl == null:
		return
	var sz: Vector2 = _mana_curve_ctrl.size
	if sz.x < 40.0 or sz.y < 24.0:
		return

	var box_r: Rect2 = Rect2(Vector2.ZERO, sz)
	var box_pts: PackedVector2Array = CcDraw.chamfer_poly(box_r, 6.0)
	CcDraw.draw_grad_poly(_mana_curve_ctrl, box_pts, Color("#142238F0"), Color("#0A101EF2"))
	_mana_curve_ctrl.draw_polyline(CcDraw.close_polyline(box_pts), Color("#38BDF8"), 1.5, true)

	var pad_x: float = 10.0
	var inner_w: float = maxf(32.0, sz.x - pad_x * 2.0)
	var col_w: float = inner_w / 4.0
	var bar_bot: float = sz.y - 16.0
	var bar_top_min: float = 16.0
	var bar_max_h: float = maxf(8.0, bar_bot - bar_top_min)

	_mana_curve_ctrl.draw_line(Vector2(pad_x + 2.0, bar_bot), Vector2(sz.x - pad_x - 2.0, bar_bot), Color(0.22, 0.74, 0.97, 0.28), 1.0)

	var max_b: int = 1
	for b_v: int in _mana_buckets:
		max_b = maxi(max_b, b_v)

	var labels: Array[String] = ["1-2⚡", "3⚡", "4⚡", "5+⚡"]
	var f: Font = ThemeFactory.font_bold()
	for i: int in range(4):
		var v: int = _mana_buckets[i]
		var col_x: float = pad_x + float(i) * col_w
		var bw: float = clampf(col_w - 22.0, 16.0, 56.0)
		var bx: float = col_x + (col_w - bw) * 0.5
		var bh: float = maxf(4.0, bar_max_h * (float(v) / float(max_b))) if v > 0 else 3.0
		var by: float = bar_bot - bh
		var bar_r: Rect2 = Rect2(bx, by, bw, bh)

		if v > 0:
			_mana_curve_ctrl.draw_rect(bar_r.grow(2.0), Color(0.22, 0.74, 0.97, 0.24))
			var b_pts: PackedVector2Array = PackedVector2Array([
				bar_r.position,
				Vector2(bar_r.end.x, bar_r.position.y),
				bar_r.end,
				Vector2(bar_r.position.x, bar_r.end.y),
			])
			CcDraw.draw_grad_poly(_mana_curve_ctrl, b_pts, Color("#FDE047"), Color("#06B6D4"))
			_mana_curve_ctrl.draw_rect(Rect2(bx + 1.0, by + 0.8, maxf(1.0, bw - 2.0), minf(2.6, bh * 0.45)), Color(1.0, 1.0, 1.0, 0.48))
			_mana_curve_ctrl.draw_rect(bar_r, Color("#7DD3FC"), false, 1.2)
		else:
			_mana_curve_ctrl.draw_rect(bar_r, Color("#1E293B"))
			_mana_curve_ctrl.draw_rect(bar_r, Color("#334155"), false, 1.0)

		if f != null:
			var cnt_col: Color = Color("#FEF08A") if v > 0 else Color("#64748B")
			_mana_curve_ctrl.draw_string_outline(f, Vector2(col_x, 13.0), str(v), HORIZONTAL_ALIGNMENT_CENTER, col_w, 12, 3, Color("#09070F"))
			_mana_curve_ctrl.draw_string(f, Vector2(col_x, 13.0), str(v), HORIZONTAL_ALIGNMENT_CENTER, col_w, 12, cnt_col)

			var lbl_col: Color = Color("#BAE6FD") if v > 0 else Color("#94A3B8")
			_mana_curve_ctrl.draw_string_outline(f, Vector2(col_x, sz.y - 3.5), labels[i], HORIZONTAL_ALIGNMENT_CENTER, col_w, 11, 3, Color("#09070F"))
			_mana_curve_ctrl.draw_string(f, Vector2(col_x, sz.y - 3.5), labels[i], HORIZONTAL_ALIGNMENT_CENTER, col_w, 11, lbl_col)


func _synergy_min_required(tid: String, tiers_cfg: Dictionary, syn_cfg: Dictionary) -> int:
	var t_var: Variant = tiers_cfg.get(tid, null)
	if t_var is Array and not (t_var as Array).is_empty():
		var min_v: int = 999
		for entry_v: Variant in (t_var as Array):
			if entry_v is Dictionary:
				min_v = mini(min_v, maxi(1, int((entry_v as Dictionary).get("required", 2))))
		if min_v < 999:
			return min_v
	var s_var: Variant = syn_cfg.get(tid, null)
	if s_var is Dictionary:
		return maxi(1, int((s_var as Dictionary).get("required", 2)))
	return 2


func _compute_avg_mana(cards_arr: Array) -> float:
	if cards_arr.is_empty():
		return 0.0
	var total: float = 0.0
	for cid_var: Variant in cards_arr:
		var cid: String = str(cid_var)
		var is_sp: bool = DrawDeck.is_spell_id(cid)
		var info: Dictionary = (GameData.arena_spell(cid) if is_sp else GameData.get_hero(cid)) if GameData != null else {}
		total += float(info.get("cost", 3))
	return total / float(cards_arr.size())


func _update_slot_and_meta_ui() -> void:
	var active_slot: int = Session.get_active_deck_slot() if Session != null else 0
	for i: int in range(_slot_btns.size()):
		var sb: CcBevelButton = _slot_btns[i]
		var is_act: bool = (i == active_slot)
		sb.configure("amber" if is_act else "stone")
		sb.set_sparkle(is_act)
	if _strategy_toggle_btn != null:
		_strategy_toggle_btn.configure("amber" if _strategy_open else "blue")
	if _meta_footer_btn != null:
		_meta_footer_btn.configure("amber" if _strategy_open else "purple")
	for j: int in range(_meta_btns.size()):
		var mb: CcBevelButton = _meta_btns[j]
		var is_sel: bool = (j == _selected_meta_idx)
		mb.configure("purple" if is_sel else "stone")
		mb.set_sheen(is_sel)
	if _meta_info_lbl != null and _selected_meta_idx >= 0 and _selected_meta_idx < _meta_presets.size():
		var p: Dictionary = _meta_presets[_selected_meta_idx]
		var avg_m: float = _compute_avg_mana(p.get("cards", []) as Array)
		var tag_s: String = str(p.get("tag", "")).strip_edges()
		_meta_info_lbl.text = ("✦ Đang chọn: %s · %s (%.1f⚡)" % [str(p.get("name", "")), tag_s, avg_m]) if tag_s != "" else ("✦ Đang chọn: %s · %.1f⚡" % [str(p.get("name", "")), avg_m])


func _on_slot_tab_pressed(slot_idx: int) -> void:
	var cur_slot: int = Session.get_active_deck_slot() if Session != null else 0
	if slot_idx == cur_slot:
		return
	var dir_f: float = 1.0 if slot_idx > cur_slot else -1.0
	_switch_slot_with_transition(slot_idx, dir_f)


func _switch_slot_with_transition(slot_idx: int, slide_dir: float) -> void:
	_hide_action_popover()
	_pending_swap_cid = ""
	if Session != null:
		if is_valid():
			Session.set_deck(_cards)
		Session.switch_deck_slot(slot_idx)
		_cards = Session.get_deck()
	_refresh_all()
	_show_toast("Đã chuyển sang Bộ Bài %d" % (slot_idx + 1), Color("#86EFAC"))

	if _deck_grid != null and (QA == null or not QA.active):
		_deck_grid.offset_transform_enabled = true
		_deck_grid.offset_transform_position = Vector2(slide_dir * 34.0, 0.0)
		var g_tw: Tween = create_tween()
		g_tw.tween_property(_deck_grid, "offset_transform_position", Vector2.ZERO, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		var idx: int = 0
		for cid_v: Variant in _active_tile_views.keys():
			var tcv: CardView = _active_tile_views[cid_v] as CardView
			if tcv != null and is_instance_valid(tcv):
				UiFx.play_card_flip_3d(tcv, {
					"from": 0.0,
					"to": 1.0,
					"duration": 0.22,
					"delay": float(idx) * 0.016,
					"dir": slide_dir,
					"axis": 0.0,
					"fx_layer": _fx_layer,
				})
				idx += 1


func _on_apply_meta_pressed() -> void:
	if _selected_meta_idx < 0 or _selected_meta_idx >= _meta_presets.size():
		return
	var preset: Dictionary = _meta_presets[_selected_meta_idx]
	_cards.clear()
	for c_var: Variant in (preset.get("cards", []) as Array):
		_cards.append(str(c_var))
	_pending_swap_cid = ""
	if Session != null and is_valid():
		Session.set_deck(_cards)
	_refresh_all()
	_set_strategy_drawer_open(false)
	_show_toast("Đã áp dụng Meta: %s ✓" % str(preset.get("name", "")), Color("#FDE047"))
	if AudioBus != null:
		AudioBus.play_sfx("res://assets/audio/sfx/ui_confirm.wav", 0.04, -4.0)


func _on_save_pressed() -> void:
	if not is_valid():
		return
	if Session != null:
		Session.set_deck(_cards)
		if AudioBus != null:
			AudioBus.play_sfx("res://assets/audio/sfx/ui_confirm.wav", 0.03, -4.0)
		Router.go("lobby")


func _show_toast(msg: String, col: Color = Color("#FB7185")) -> void:
	if _toast_lbl == null:
		return
	_toast_lbl.text = msg
	_toast_lbl.add_theme_color_override("font_color", col)
	_toast_lbl.modulate.a = 1.0
	if _toast_tw != null:
		_toast_tw.kill()
	_toast_tw = create_tween()
	_toast_tw.tween_interval(0.9)
	_toast_tw.tween_property(_toast_lbl, "modulate:a", 0.0, 0.7)
