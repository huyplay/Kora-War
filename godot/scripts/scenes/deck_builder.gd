extends Control
## UI-baseline Castle Crush Deck & Forge Builder with Side Pillars, Bronze Header,
## Crimson Ribbon Headers, Folder Tabs, Copy Progress Bars, and Storm-Elemental Card Inspector.

var _cards: Array[String] = []
var _active_filter: String = "ALL"
var _catalog_views: Dictionary = {}

var _header: CcHeaderBar
var _deck_ribbon: CcRibbonHeader
var _scroll_left: ScrollContainer
var _grid: GridContainer
var _deck_list: VBoxContainer
var _synergy_flow: HFlowContainer
var _status_lbl: Label
var _save_btn: CcBevelButton
var _toast_lbl: Label
var _toast_tw: Tween
var _tooltip: CardTooltip
var _filter_btns: Dictionary = {}
var _slot_btns: Array[CcBevelButton] = []
var _mana_lbl: Label
var _mana_curve_ctrl: Control
var _mana_buckets: Array[int] = [0, 0, 0, 0]
var _meta_presets: Array[Dictionary] = []
var _meta_tabs_hb: HBoxContainer
var _meta_btns: Array[CcBevelButton] = []
var _meta_info_lbl: Label
var _apply_meta_btn: CcBevelButton
var _selected_meta_idx: int = 0


func _ready() -> void:
	theme = ThemeFactory.build()
	_cards = Session.get_deck() if Session != null else GameData.default_arena_deck.duplicate()
	_meta_presets = Session.get_meta_presets() if Session != null else []
	if GameData != null and not GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.connect(_on_content_reloaded)
	_build_ui()
	_populate_catalog()
	_refresh_all()
	var vp: Viewport = get_viewport()
	if vp != null and not vp.size_changed.is_connected(_update_grid_cols):
		vp.size_changed.connect(_update_grid_cols)
	call_deferred("_update_grid_cols")

	if QA != null and QA.active:
		if QA.scenario == "card-detail" or QA.scenario == "forge-upgrade":
			call_deferred("_open_qa_card_detail")
		elif QA.scenario == "deck-slots":
			_selected_meta_idx = 0
			if _apply_meta_btn != null:
				_apply_meta_btn.set_sparkle(true)
			_update_slot_and_meta_ui()


func _exit_tree() -> void:
	if GameData != null and GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.disconnect(_on_content_reloaded)
	var vp: Viewport = get_viewport()
	if vp != null and vp.size_changed.is_connected(_update_grid_cols):
		vp.size_changed.disconnect(_update_grid_cols)


func _on_content_reloaded(_revision: int = -1) -> void:
	_meta_presets = Session.get_meta_presets() if Session != null else []
	_cards = Session.get_deck() if Session != null else (GameData.default_arena_deck.duplicate() if GameData != null else _cards)
	_selected_meta_idx = clampi(_selected_meta_idx, 0, maxi(0, _meta_presets.size() - 1))
	_rebuild_meta_preset_buttons()
	_populate_catalog()
	_refresh_all()
	call_deferred("_update_grid_cols")


func _open_qa_card_detail() -> void:
	if _tooltip != null:
		if QA != null and QA.scenario == "forge-upgrade" and Session != null:
			var lv_map: Dictionary = Session.save_data.get("cardLevels", {}) as Dictionary
			lv_map["vesper"] = 2
			Session.save_data["cardLevels"] = lv_map
		_tooltip.show_for("vesper")
		if QA != null and QA.scenario == "forge-upgrade":
			_tooltip.play_forge_ceremony("vesper", 2)


func _build_ui() -> void:
	var bg: Control = Control.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.draw.connect(_draw_forge_sanctum_bg.bind(bg))
	add_child(bg)

	add_child(CcSidePillars.new(0, 0, 58.0))

	_header = CcHeaderBar.new(true, "BỘ BÀI & RÈN TƯỚNG")
	_header.refresh_from_session("BỘ BÀI & RÈN TƯỚNG")
	_header.left_pressed.connect(func() -> void: Router.go("lobby"))
	add_child(_header)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 68)
	margin.add_theme_constant_override("margin_right", 68)
	margin.add_theme_constant_override("margin_top", 66)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var main_vb: VBoxContainer = VBoxContainer.new()
	main_vb.add_theme_constant_override("separation", 8)
	margin.add_child(main_vb)

	# Filter Folder Tabs Row (matching Castle Crush "Regular / Ascended Collection" tabs!)
	var filter_hb: HBoxContainer = HBoxContainer.new()
	filter_hb.add_theme_constant_override("separation", 4)
	main_vb.add_child(filter_hb)

	var rib_cat: CcRibbonHeader = CcRibbonHeader.new("Kho Thẻ Elyndra", "crimson")
	rib_cat.custom_minimum_size = Vector2(196.0, 38.0)
	filter_hb.add_child(rib_cat)

	var sp_f: Control = Control.new()
	sp_f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter_hb.add_child(sp_f)

	var filters: Array[Array] = [
		["ALL", "TẤT CẢ", 70.0],
		["guardian", "ĐỠ ĐÒN", 72.0],
		["vanguard", "CẬN CHIẾN", 78.0],
		["ranger", "ĐÁNH XA", 72.0],
		["mage", "PHÁP SƯ", 72.0],
		["support", "HỖ TRỢ", 68.0],
		["SPELL", "PHÉP", 56.0],
		["1-2", "1-2⚡", 50.0],
		["3", "3⚡", 42.0],
		["4", "4⚡", 42.0],
		["5+", "5+⚡", 48.0],
	]
	for f_pair: Array in filters:
		var fid: String = str(f_pair[0])
		var fb_w: float = float(f_pair[2])
		var fb: CcBevelButton = CcBevelButton.new(str(f_pair[1]), "purple" if fid == "ALL" else "stone", 8.0)
		fb.custom_minimum_size = Vector2(fb_w, 36.0)
		fb.add_theme_font_size_override("font_size", 12)
		fb.pressed.connect(func() -> void:
			_active_filter = fid
			_update_filter_tabs()
			_populate_catalog()
			_refresh_all()
		)
		filter_hb.add_child(fb)
		_filter_btns[fid] = fb

	# Body Split: Left 28-Card Stone Vault | Right Active 14-Card Deck Rack
	var body_hb: HBoxContainer = HBoxContainer.new()
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 12)
	main_vb.add_child(body_hb)

	var left_panel: PanelContainer = PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 0.62
	var left_sb: StyleBoxFlat = ThemeFactory.stone_rack_style()
	left_sb.bg_color.a = 0.84
	left_sb.shadow_color.a = 0.36
	left_panel.add_theme_stylebox_override("panel", left_sb)
	body_hb.add_child(left_panel)

	_scroll_left = ScrollContainer.new()
	_scroll_left.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll_left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll_left.resized.connect(_update_grid_cols)
	left_panel.add_child(_scroll_left)

	var grid_center: CenterContainer = CenterContainer.new()
	grid_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll_left.add_child(grid_center)

	var grid_pad: MarginContainer = MarginContainer.new()
	grid_pad.add_theme_constant_override("margin_left", 4)
	grid_pad.add_theme_constant_override("margin_right", 4)
	grid_pad.add_theme_constant_override("margin_top", 8)
	grid_pad.add_theme_constant_override("margin_bottom", 8)
	grid_center.add_child(grid_pad)

	_grid = GridContainer.new()
	_grid.columns = 6
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 10)
	grid_pad.add_child(_grid)

	var right_col_vb: VBoxContainer = VBoxContainer.new()
	right_col_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col_vb.size_flags_stretch_ratio = 0.38
	right_col_vb.custom_minimum_size = Vector2(380.0, 0.0)
	right_col_vb.add_theme_constant_override("separation", 6)
	body_hb.add_child(right_col_vb)

	# 3 Deck Slot Tabs (BỘ 1 / BỘ 2 / BỘ 3) + Avg Mana/Split Pill
	var slot_tabs_hb: HBoxContainer = HBoxContainer.new()
	slot_tabs_hb.add_theme_constant_override("separation", 4)
	right_col_vb.add_child(slot_tabs_hb)

	_slot_btns.clear()
	for s_idx: int in range(3):
		var sb_tab: CcBevelButton = CcBevelButton.new("BỘ %d" % (s_idx + 1), "stone", 8.0)
		sb_tab.custom_minimum_size = Vector2(56.0, 34.0)
		sb_tab.add_theme_font_size_override("font_size", 12)
		var cap_s: int = s_idx
		sb_tab.pressed.connect(func() -> void: _on_slot_tab_pressed(cap_s))
		slot_tabs_hb.add_child(sb_tab)
		_slot_btns.append(sb_tab)

	var mana_sp: Control = Control.new()
	mana_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot_tabs_hb.add_child(mana_sp)

	var mana_pill: PanelContainer = PanelContainer.new()
	mana_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mana_pill.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#12263AE8"), Color("#38BDF8")))
	slot_tabs_hb.add_child(mana_pill)

	_mana_lbl = Label.new()
	_mana_lbl.text = "⚡3.1 · 10T/4P"
	_mana_lbl.add_theme_font_size_override("font_size", 12)
	_mana_lbl.add_theme_color_override("font_color", Color("#BAE6FD"))
	mana_pill.add_child(_mana_lbl)

	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var right_sb: StyleBoxFlat = ThemeFactory.violet_modal_style()
	right_sb.bg_color.a = 0.84
	right_sb.shadow_color.a = 0.40
	right_panel.add_theme_stylebox_override("panel", right_sb)
	right_col_vb.add_child(right_panel)

	var right_vb: VBoxContainer = VBoxContainer.new()
	right_vb.add_theme_constant_override("separation", 4)
	right_panel.add_child(right_vb)

	var gp_init: Dictionary = GameData.content.get("gameplay", {}) as Dictionary if GameData != null else {}
	var deck_size_init: int = maxi(1, int((gp_init.get("deck", {}) as Dictionary).get("size", 14)))
	_deck_ribbon = CcRibbonHeader.new("Bộ Bài Ra Trận (%d/%d)" % [deck_size_init, deck_size_init], "gold")
	right_vb.add_child(_deck_ribbon)

	# Meta Preset Bar (3 curated 14-card meta decks + ÁP DỤNG META)
	var meta_panel: PanelContainer = PanelContainer.new()
	meta_panel.add_theme_stylebox_override("panel", ThemeFactory._flat(Color("#241A38"), Color("#A855F7"), 2, 8, 6, 4))
	right_vb.add_child(meta_panel)

	var meta_vb: VBoxContainer = VBoxContainer.new()
	meta_vb.add_theme_constant_override("separation", 3)
	meta_panel.add_child(meta_vb)

	_meta_tabs_hb = HBoxContainer.new()
	_meta_tabs_hb.add_theme_constant_override("separation", 4)
	meta_vb.add_child(_meta_tabs_hb)
	_rebuild_meta_preset_buttons()

	var meta_apply_hb: HBoxContainer = HBoxContainer.new()
	meta_apply_hb.add_theme_constant_override("separation", 6)
	meta_vb.add_child(meta_apply_hb)

	_meta_info_lbl = Label.new()
	_meta_info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_meta_info_lbl.add_theme_font_size_override("font_size", 11)
	_meta_info_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
	_meta_info_lbl.clip_text = true
	meta_apply_hb.add_child(_meta_info_lbl)

	_apply_meta_btn = CcBevelButton.new("ÁP DỤNG META", "amber", 8.0)
	_apply_meta_btn.set_sheen(true)
	_apply_meta_btn.custom_minimum_size = Vector2(124.0, 28.0)
	_apply_meta_btn.add_theme_font_size_override("font_size", 11)
	_apply_meta_btn.pressed.connect(_on_apply_meta_pressed)
	meta_apply_hb.add_child(_apply_meta_btn)

	# Full-Width 42px Glowing Crystal Mana Curve Bar (1-2, 3, 4, 5+)
	_mana_curve_ctrl = Control.new()
	_mana_curve_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mana_curve_ctrl.custom_minimum_size = Vector2(0.0, 42.0)
	_mana_curve_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mana_curve_ctrl.draw.connect(_draw_mana_curve)
	right_vb.add_child(_mana_curve_ctrl)

	var scroll_right: ScrollContainer = ScrollContainer.new()
	scroll_right.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll_right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_child(scroll_right)

	_deck_list = VBoxContainer.new()
	_deck_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deck_list.add_theme_constant_override("separation", 3)
	scroll_right.add_child(_deck_list)

	_synergy_flow = HFlowContainer.new()
	_synergy_flow.add_theme_constant_override("h_separation", 6)
	_synergy_flow.add_theme_constant_override("v_separation", 4)
	right_vb.add_child(_synergy_flow)

	_status_lbl = Label.new()
	_status_lbl.add_theme_font_size_override("font_size", 13)
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_vb.add_child(_status_lbl)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	right_vb.add_child(btn_row)

	var reset_btn: CcBevelButton = CcBevelButton.new("MẶC ĐỊNH", "stone", 10.0)
	reset_btn.custom_minimum_size = Vector2(120.0, 44.0)
	reset_btn.add_theme_font_size_override("font_size", 15)
	reset_btn.pressed.connect(func() -> void:
		_cards = GameData.default_arena_deck.duplicate()
		_refresh_all()
	)
	btn_row.add_child(reset_btn)

	_save_btn = CcBevelButton.new("LƯU & VỀ SẢNH", "green", 12.0)
	_save_btn.set_sparkle(true)
	_save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_save_btn.custom_minimum_size = Vector2(170.0, 44.0)
	_save_btn.add_theme_font_size_override("font_size", 17)
	_save_btn.pressed.connect(_on_save_pressed)
	btn_row.add_child(_save_btn)

	_toast_lbl = Label.new()
	_toast_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_lbl.offset_top = 68.0
	_toast_lbl.offset_left = -260.0
	_toast_lbl.offset_right = 260.0
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.modulate.a = 0.0
	_toast_lbl.add_theme_color_override("font_color", Color("#FB7185"))
	_toast_lbl.add_theme_font_size_override("font_size", 20)
	add_child(_toast_lbl)

	_tooltip = CardTooltip.new()
	_tooltip.header_ref = _header
	add_child(_tooltip)


func _draw_forge_sanctum_bg(bg: Control) -> void:
	var s: Vector2 = bg.size
	if s.x <= 4.0 or s.y <= 4.0:
		return
	# 1. Deep Gothic dark-violet sanctum stone gradient base
	CcDraw.draw_grad_poly(
		bg,
		PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0.0), s, Vector2(0.0, s.y)]),
		Color("#1A122B"),
		Color("#0A0713"),
	)

	# 2. Warm radial forge-ember hearth glow rising from bottom-center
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

	# Subtle upper-arch Gothic vault framingribs
	var arch_col: Color = Color(0.50, 0.34, 0.80, 0.10)
	bg.draw_arc(Vector2(s.x * 0.5, s.y * 0.96), s.x * 0.48, PI * 1.06, PI * 1.94, 48, arch_col, 2.5, true)
	bg.draw_arc(Vector2(s.x * 0.5, s.y * 0.96), s.x * 0.40, PI * 1.08, PI * 1.92, 48, Color(0.98, 0.66, 0.20, 0.09), 1.8, true)

	# 3. Subtle Arcane Anvil & Compass Rings behind the Sanctum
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

	# Arcane Anvil crest watermark at center of compass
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
	if _meta_tabs_hb == null:
		return
	for ch: Node in _meta_tabs_hb.get_children():
		ch.queue_free()
	_meta_btns.clear()
	for m_idx: int in range(_meta_presets.size()):
		var p_dict: Dictionary = _meta_presets[m_idx]
		var s_title: String = str(p_dict.get("name", "")).strip_edges()
		if s_title == "":
			s_title = "Preset %d" % (m_idx + 1)
		var mb: CcBevelButton = CcBevelButton.new(s_title, "stone", 6.0)
		mb.clip_text = true
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.custom_minimum_size = Vector2(0.0, 26.0)
		mb.add_theme_font_size_override("font_size", 11)
		var cap_m: int = m_idx
		mb.pressed.connect(func() -> void:
			_selected_meta_idx = cap_m
			_update_slot_and_meta_ui()
		)
		_meta_tabs_hb.add_child(mb)
		_meta_btns.append(mb)


func _update_filter_tabs() -> void:
	for k_var: Variant in _filter_btns.keys():
		var k: String = str(k_var)
		var b: CcBevelButton = _filter_btns[k] as CcBevelButton
		b.configure("purple" if k == _active_filter else "stone")


func _update_grid_cols() -> void:
	if _scroll_left == null or _grid == null:
		return
	var avail_w: float = _scroll_left.size.x - 16.0
	if avail_w > 110.0:
		_grid.columns = maxi(1, int(floor((avail_w + 8.0) / 110.0)))


func _passes_filter(cid: String, cost: int, is_sp: bool) -> bool:
	match _active_filter:
		"HERO": return not is_sp
		"SPELL": return is_sp
		"guardian", "vanguard", "ranger", "mage", "support":
			if is_sp:
				return false
			var h: Dictionary = GameData.get_hero(cid) if GameData != null else {}
			return str(h.get("role", "")) == _active_filter
		"1-2": return cost <= 2
		"3": return cost == 3
		"4": return cost == 4
		"5+": return cost >= 5
		_: return true


func _populate_catalog() -> void:
	for ch: Node in _grid.get_children():
		ch.queue_free()
	_catalog_views.clear()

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
		cv.setup(cid, -1, false, Vector2(102.0, 136.0))
		cv.set_interactive(true)
		cv.tapped.connect(func(card: CardView) -> void:
			var err: String = add_card(card.card_id)
			if err != "":
				_show_toast(err)
				if AudioBus != null:
					AudioBus.play_sfx("res://assets/audio/sfx/ui_error.wav", 0.04, -5.0)
		)
		cv.long_pressed.connect(func(card: CardView) -> void:
			if _tooltip != null:
				_tooltip.show_for(card.card_id)
		)
		_catalog_views[cid] = cv


func add_card(cid: String) -> String:
	var gp: Dictionary = GameData.content.get("gameplay", {}) as Dictionary
	var deck_cfg: Dictionary = gp.get("deck", {}) as Dictionary
	var arena_cfg: Dictionary = gp.get("arena", {}) as Dictionary
	var max_size: int = int(deck_cfg.get("size", 14))
	if _cards.size() >= max_size:
		return "Bộ bài đã đủ %d thẻ." % max_size
	var is_sp: bool = DrawDeck.is_spell_id(cid)
	var limit: int = int(arena_cfg.get("spellCopies", 1)) if is_sp else int(arena_cfg.get("heroCopies", 3))
	var cnt: int = 0
	for c: String in _cards:
		if c == cid:
			cnt += 1
	if cnt >= limit:
		return "Mỗi %s tối đa %d bản trong bộ bài." % ["phép" if is_sp else "tướng", limit]
	_cards.append(cid)
	_refresh_all()
	return ""


func remove_card(cid: String) -> void:
	var idx: int = _cards.rfind(cid)
	if idx >= 0:
		_cards.remove_at(idx)
		_refresh_all()


func is_valid() -> bool:
	var gp: Dictionary = GameData.content.get("gameplay", {}) as Dictionary
	return DrawDeck.deck_error(_cards, gp, GameData.heroes_by_id, true) == ""


func _refresh_all() -> void:
	var gp: Dictionary = GameData.content.get("gameplay", {}) as Dictionary
	var err: String = DrawDeck.deck_error(_cards, gp, GameData.heroes_by_id, true)
	var ok: bool = (err == "")

	var deck_cfg: Dictionary = gp.get("deck", {}) as Dictionary
	var deck_size: int = maxi(1, int(deck_cfg.get("size", 14)))
	var active_slot: int = Session.get_active_deck_slot() if Session != null else 0
	if _deck_ribbon != null:
		_deck_ribbon.title_text = "Bộ Bài %d (%d/%d)" % [active_slot + 1, _cards.size(), deck_size]
		_deck_ribbon.queue_redraw()
	if _header != null:
		_header.refresh_from_session("BỘ BÀI %d (%d/%d)" % [active_slot + 1, _cards.size(), deck_size])
	var hero_cnt_d: int = 0
	var spell_cnt_d: int = 0
	_mana_buckets = [0, 0, 0, 0]
	for c_m: String in _cards:
		var is_sp_m: bool = DrawDeck.is_spell_id(c_m)
		if is_sp_m:
			spell_cnt_d += 1
		else:
			hero_cnt_d += 1
		var info_m: Dictionary = GameData.arena_spell(c_m) if is_sp_m else GameData.get_hero(c_m)
		var cst_m: int = int(info_m.get("cost", 3))
		if cst_m <= 2:
			_mana_buckets[0] += 1
		elif cst_m == 3:
			_mana_buckets[1] += 1
		elif cst_m == 4:
			_mana_buckets[2] += 1
		else:
			_mana_buckets[3] += 1
	if _mana_lbl != null:
		_mana_lbl.text = "⚡%.1f · %dT/%dP" % [_compute_avg_mana(_cards), hero_cnt_d, spell_cnt_d]
	if _mana_curve_ctrl != null:
		_mana_curve_ctrl.queue_redraw()
	_update_slot_and_meta_ui()

	_status_lbl.text = "Bộ bài hợp lệ ✓ · Giữ lì thẻ để xem chỉ số" if ok else err
	_status_lbl.add_theme_color_override("font_color", Color("#4ADE80") if ok else Color("#FCA5A5"))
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
		cv.set_marker("count:%d" % cnt if cnt > 0 else "")

	for ch: Node in _deck_list.get_children():
		ch.queue_free()
	var row_norm_sb: StyleBoxFlat = ThemeFactory.stat_row_style()
	row_norm_sb.content_margin_top = 4.0
	row_norm_sb.content_margin_bottom = 4.0
	var row_hover_sb: StyleBoxFlat = row_norm_sb.duplicate() as StyleBoxFlat
	row_hover_sb.bg_color = row_norm_sb.bg_color.lightened(0.08)
	row_hover_sb.border_color = Color("#FDE047")
	var row_press_sb: StyleBoxFlat = row_norm_sb.duplicate() as StyleBoxFlat
	row_press_sb.bg_color = row_norm_sb.bg_color.darkened(0.10)
	for cid: String in order:
		var row_btn: Button = Button.new()
		row_btn.custom_minimum_size = Vector2(0.0, 34.0)
		row_btn.add_theme_stylebox_override("normal", row_norm_sb)
		row_btn.add_theme_stylebox_override("hover", row_hover_sb)
		row_btn.add_theme_stylebox_override("pressed", row_press_sb)
		row_btn.add_theme_stylebox_override("focus", row_hover_sb)
		var row_hb: HBoxContainer = HBoxContainer.new()
		row_hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row_hb.offset_left = 6.0
		row_hb.offset_right = -10.0
		row_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_hb.add_theme_constant_override("separation", 8)
		row_btn.add_child(row_hb)

		var mini: CardView = CardView.new()
		mini.setup(cid, -1, true, Vector2(29.0, 31.0), true)
		mini.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_hb.add_child(mini)

		var is_sp: bool = DrawDeck.is_spell_id(cid)
		var info: Dictionary = GameData.arena_spell(cid) if is_sp else GameData.get_hero(cid)
		if not is_sp:
			var r_ic: Control = CcIcons.make_control("role", str(info.get("role", "vanguard")), Vector2(18.0, 18.0), true)
			row_hb.add_child(r_ic)

		var name_vb: VBoxContainer = VBoxContainer.new()
		name_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		name_vb.add_theme_constant_override("separation", -2)
		name_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_hb.add_child(name_vb)

		var name_lbl: Label = Label.new()
		name_lbl.text = str(info.get("name", cid))
		name_lbl.add_theme_font_size_override("font_size", 13)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_vb.add_child(name_lbl)

		var sub_lbl: Label = Label.new()
		sub_lbl.text = _spell_short_summary(info) if is_sp else CcIcons.role_combat_title_vi(str(info.get("role", "vanguard"))).split(" · ")[0]
		sub_lbl.clip_text = true
		sub_lbl.add_theme_font_size_override("font_size", 10)
		sub_lbl.add_theme_color_override("font_color", Color("#93C5FD") if is_sp else CcIcons.role_color(str(info.get("role", "vanguard"))).lightened(0.25))
		sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_vb.add_child(sub_lbl)

		var info_btn: Button = Button.new()
		info_btn.text = "ℹ"
		info_btn.custom_minimum_size = Vector2(26.0, 26.0)
		info_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var inspect_id: String = cid
		info_btn.pressed.connect(func() -> void:
			if _tooltip != null:
				_tooltip.show_for(inspect_id)
		)
		row_hb.add_child(info_btn)

		var cnt_lbl: Label = Label.new()
		cnt_lbl.text = "×%d  −" % int(counts[cid])
		cnt_lbl.add_theme_color_override("font_color", Color("#FDE047"))
		cnt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_hb.add_child(cnt_lbl)

		var rem_id: String = cid
		row_btn.pressed.connect(func() -> void: remove_card(rem_id))
		_deck_list.add_child(row_btn)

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
	for k_var: Variant in syn.keys():
		var tid: String = str(k_var)
		var cnt: int = int(syn[tid])
		var min_req: int = _synergy_min_required(tid, tiers_cfg, syn_cfg)
		var is_active_syn: bool = cnt >= min_req
		var is_near_syn: bool = (not is_active_syn) and min_req >= 2 and cnt == min_req - 1
		if not is_active_syn and not is_near_syn:
			continue
		var is_org: bool = GameData.traits_origins.has(tid)
		var meta: Dictionary = (GameData.traits_origins.get(tid, {}) if is_org else GameData.traits_roles.get(tid, {})) as Dictionary
		var t_col: Color = Color(str(meta.get("color", "#CBD5E1")))
		var p: PanelContainer = PanelContainer.new()
		var pill_border: Color = t_col if is_active_syn else t_col.lerp(Color("#475569"), 0.55)
		var pill_bg: Color = Color("#1E1B2EE8") if is_active_syn else Color("#14111FB8")
		p.add_theme_stylebox_override("panel", ThemeFactory.pill(pill_bg, pill_border))
		_synergy_flow.add_child(p)
		var l: Label = Label.new()
		l.text = ("%s %d" % [str(meta.get("name", tid)), cnt]) if is_active_syn else ("%s %d/%d" % [str(meta.get("name", tid)), cnt, min_req])
		l.add_theme_font_size_override("font_size", 13 if is_active_syn else 11)
		l.add_theme_color_override("font_color", t_col if is_active_syn else Color("#94A3B8"))
		p.add_child(l)


func _draw_mana_curve() -> void:
	if _mana_curve_ctrl == null:
		return
	var sz: Vector2 = _mana_curve_ctrl.size
	if sz.x < 40.0 or sz.y < 24.0:
		return

	# Recessed Glowing Crystal Mana Curve Housing
	var box_r: Rect2 = Rect2(Vector2.ZERO, sz)
	var box_pts: PackedVector2Array = CcDraw.chamfer_poly(box_r, 6.0)
	CcDraw.draw_grad_poly(_mana_curve_ctrl, box_pts, Color("#142238F0"), Color("#0A101EF2"))
	_mana_curve_ctrl.draw_polyline(CcDraw.close_polyline(box_pts), Color("#38BDF8"), 1.5, true)

	var pad_x: float = 8.0
	var inner_w: float = maxf(32.0, sz.x - pad_x * 2.0)
	var col_w: float = inner_w / 4.0
	var bar_bot: float = sz.y - 14.5
	var bar_top_min: float = 13.5
	var bar_max_h: float = maxf(6.0, bar_bot - bar_top_min)

	# Subtle baseline & mid crystal guide line
	_mana_curve_ctrl.draw_line(Vector2(pad_x + 2.0, bar_bot), Vector2(sz.x - pad_x - 2.0, bar_bot), Color(0.22, 0.74, 0.97, 0.25), 1.0)

	var max_b: int = 1
	for b_v: int in _mana_buckets:
		max_b = maxi(max_b, b_v)

	var labels: Array[String] = ["1-2", "3", "4", "5+"]
	var f: Font = ThemeFactory.font_bold()
	for i: int in range(4):
		var v: int = _mana_buckets[i]
		var col_x: float = pad_x + float(i) * col_w
		var bw: float = clampf(col_w - 18.0, 14.0, 52.0)
		var bx: float = col_x + (col_w - bw) * 0.5
		var bh: float = maxf(3.0, bar_max_h * (float(v) / float(max_b))) if v > 0 else 2.5
		var by: float = bar_bot - bh
		var bar_r: Rect2 = Rect2(bx, by, bw, bh)

		if v > 0:
			# Soft cyan-gold crystal aura behind active bar
			_mana_curve_ctrl.draw_rect(bar_r.grow(1.8), Color(0.22, 0.74, 0.97, 0.24))
			var b_pts: PackedVector2Array = PackedVector2Array([
				bar_r.position,
				Vector2(bar_r.end.x, bar_r.position.y),
				bar_r.end,
				Vector2(bar_r.position.x, bar_r.end.y),
			])
			# Cyan-gold gradient bevel bar fill
			CcDraw.draw_grad_poly(_mana_curve_ctrl, b_pts, Color("#FDE047"), Color("#06B6D4"))
			_mana_curve_ctrl.draw_rect(Rect2(bx + 1.0, by + 0.8, maxf(1.0, bw - 2.0), minf(2.4, bh * 0.45)), Color(1.0, 1.0, 1.0, 0.48))
			_mana_curve_ctrl.draw_rect(bar_r, Color("#7DD3FC"), false, 1.1)
		else:
			_mana_curve_ctrl.draw_rect(bar_r, Color("#1E293B"))
			_mana_curve_ctrl.draw_rect(bar_r, Color("#334155"), false, 1.0)

		if f != null:
			var cnt_col: Color = Color("#FEF08A") if v > 0 else Color("#64748B")
			_mana_curve_ctrl.draw_string_outline(f, Vector2(col_x, 11.5), str(v), HORIZONTAL_ALIGNMENT_CENTER, col_w, 11, 3, Color("#09070F"))
			_mana_curve_ctrl.draw_string(f, Vector2(col_x, 11.5), str(v), HORIZONTAL_ALIGNMENT_CENTER, col_w, 11, cnt_col)

			var lbl_col: Color = Color("#BAE6FD") if v > 0 else Color("#94A3B8")
			_mana_curve_ctrl.draw_string_outline(f, Vector2(col_x, sz.y - 3.0), labels[i], HORIZONTAL_ALIGNMENT_CENTER, col_w, 10, 3, Color("#09070F"))
			_mana_curve_ctrl.draw_string(f, Vector2(col_x, sz.y - 3.0), labels[i], HORIZONTAL_ALIGNMENT_CENTER, col_w, 10, lbl_col)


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


func _spell_short_summary(sp: Dictionary) -> String:
	var gp: Dictionary = GameData.content.get("gameplay", {}) as Dictionary
	var arena_cfg: Dictionary = gp.get("arena", {}) as Dictionary
	var struct_pct: int = int(round(float(arena_cfg.get("spellStructureMultiplier", 0.35)) * 100.0))
	var sp_dur: float = float(sp.get("duration", 0.0))
	var effects: Array = sp.get("effects", []) as Array
	var dmg: int = 0
	var push_m: float = 0.0
	var cc: String = ""
	for e_var: Variant in effects:
		if not (e_var is Dictionary):
			continue
		var eff: Dictionary = e_var as Dictionary
		var k: String = str(eff.get("kind", ""))
		if k == "heal":
			var hp_pct: int = int(round(float(eff.get("percentMaxHp", 0.0)) * 100.0))
			return "%d + %d%% HP tối đa" % [int(round(float(eff.get("amount", 0)))), hp_pct] if hp_pct > 0 else ("Hồi %d HP" % int(round(float(eff.get("amount", 0)))))
		elif k == "shield":
			var sh_pct: int = int(round(float(eff.get("percentMaxHp", 0.0)) * 100.0))
			return "%d + %d%% HP tối đa" % [int(round(float(eff.get("amount", 0)))), sh_pct] if sh_pct > 0 else ("Khiên %d" % int(round(float(eff.get("amount", 0)))))
		elif k == "weaken":
			return "-%d%% ST · %.1fs" % [int(round((1.0 - float(eff.get("amount", 1.0))) * 100.0)), float(eff.get("duration", 0.0))]
		elif k == "haste":
			return "+%d%% tốc · %.0fs" % [int(round((float(eff.get("amount", 1.0)) - 1.0) * 100.0)), float(eff.get("duration", 0.0))]
		elif k == "damage":
			dmg = int(round(float(eff.get("amount", 0))))
		elif k == "push":
			push_m = float(eff.get("amount", 0.0))
		elif k == "stun":
			cc = "Choáng %.1fs" % float(eff.get("duration", 0.0))
		elif k == "freeze":
			cc = "Băng %.1fs" % float(eff.get("duration", 0.0))
	if sp_dur > 0.0 and dmg > 0:
		return "%d/s × %.0fs · %d%% trụ/lõi" % [dmg, sp_dur, struct_pct]
	if dmg >= 200:
		return "%d sát thương · %d%% trụ/lõi" % [dmg, struct_pct]
	if dmg > 0 and push_m > 0.0:
		return "%d sát thương · Đẩy %.0fm" % [dmg, push_m]
	if dmg > 0 and cc != "":
		return "%d sát thương · %s" % [dmg, cc]
	return "Phép Chiến Thuật"


func _compute_avg_mana(cards_arr: Array) -> float:
	if cards_arr.is_empty():
		return 0.0
	var total: float = 0.0
	for cid_var: Variant in cards_arr:
		var cid: String = str(cid_var)
		var is_sp: bool = DrawDeck.is_spell_id(cid)
		var info: Dictionary = GameData.arena_spell(cid) if is_sp else GameData.get_hero(cid)
		total += float(info.get("cost", 3))
	return total / float(cards_arr.size())


func _update_slot_and_meta_ui() -> void:
	var active_slot: int = Session.get_active_deck_slot() if Session != null else 0
	for i: int in range(_slot_btns.size()):
		var sb: CcBevelButton = _slot_btns[i]
		var is_act: bool = (i == active_slot)
		sb.configure("amber" if is_act else "stone")
		sb.set_sparkle(is_act)
	for j: int in range(_meta_btns.size()):
		var mb: CcBevelButton = _meta_btns[j]
		var is_sel: bool = (j == _selected_meta_idx)
		mb.configure("purple" if is_sel else "stone")
		mb.set_sheen(is_sel)
	if _meta_info_lbl != null and _selected_meta_idx >= 0 and _selected_meta_idx < _meta_presets.size():
		var p: Dictionary = _meta_presets[_selected_meta_idx]
		var avg_m: float = _compute_avg_mana(p.get("cards", []) as Array)
		_meta_info_lbl.text = "✦ %s · %.1f⚡" % [str(p.get("name", "")), avg_m]


func _on_slot_tab_pressed(slot_idx: int) -> void:
	if Session != null:
		if is_valid():
			Session.set_deck(_cards)
		Session.switch_deck_slot(slot_idx)
		_cards = Session.get_deck()
	_refresh_all()
	_show_toast("Đã chuyển sang Bộ Bài %d" % (slot_idx + 1), Color("#86EFAC"))


func _on_apply_meta_pressed() -> void:
	if _selected_meta_idx < 0 or _selected_meta_idx >= _meta_presets.size():
		return
	var preset: Dictionary = _meta_presets[_selected_meta_idx]
	_cards.clear()
	for c_var: Variant in (preset.get("cards", []) as Array):
		_cards.append(str(c_var))
	if Session != null and is_valid():
		Session.set_deck(_cards)
	_refresh_all()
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
	_toast_lbl.text = msg
	_toast_lbl.add_theme_color_override("font_color", col)
	_toast_lbl.modulate.a = 1.0
	if _toast_tw != null:
		_toast_tw.kill()
	_toast_tw = create_tween()
	_toast_tw.tween_interval(0.9)
	_toast_tw.tween_property(_toast_lbl, "modulate:a", 0.0, 0.7)
