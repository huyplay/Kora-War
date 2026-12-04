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


func _ready() -> void:
	theme = ThemeFactory.build()
	_cards = Session.get_deck() if Session != null else GameData.default_arena_deck.duplicate()
	_build_ui()
	_populate_catalog()
	_refresh_all()
	var vp: Viewport = get_viewport()
	if vp != null and not vp.size_changed.is_connected(_update_grid_cols):
		vp.size_changed.connect(_update_grid_cols)
	call_deferred("_update_grid_cols")

	if QA != null and QA.active and (QA.scenario == "card-detail" or QA.scenario == "forge-upgrade"):
		call_deferred("_open_qa_card_detail")


func _open_qa_card_detail() -> void:
	if _tooltip != null:
		_tooltip.show_for("vesper")
		if QA != null and QA.scenario == "forge-upgrade":
			_tooltip.play_forge_ceremony("vesper", 2)


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color("#120E1D")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	filter_hb.add_theme_constant_override("separation", 6)
	main_vb.add_child(filter_hb)

	var rib_cat: CcRibbonHeader = CcRibbonHeader.new("Kho Thẻ Elyndra", "crimson")
	rib_cat.custom_minimum_size = Vector2(220.0, 38.0)
	filter_hb.add_child(rib_cat)

	var sp_f: Control = Control.new()
	sp_f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter_hb.add_child(sp_f)

	var filters: Array[Array] = [
		["ALL", "TẤT CẢ"],
		["guardian", "ĐỠ ĐÒN"],
		["vanguard", "CẬN CHIẾN"],
		["ranger", "ĐÁNH XA"],
		["mage", "PHÁP SƯ"],
		["support", "HỖ TRỢ"],
		["SPELL", "PHÉP"],
	]
	for f_pair: Array in filters:
		var fid: String = str(f_pair[0])
		var fb: CcBevelButton = CcBevelButton.new(str(f_pair[1]), "purple" if fid == "ALL" else "stone", 8.0)
		fb.custom_minimum_size = Vector2(84.0, 38.0)
		fb.add_theme_font_size_override("font_size", 13)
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
	left_panel.add_theme_stylebox_override("panel", ThemeFactory.stone_rack_style())
	body_hb.add_child(left_panel)

	_scroll_left = ScrollContainer.new()
	_scroll_left.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll_left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.add_child(_scroll_left)

	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	_scroll_left.add_child(_grid)

	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 0.38
	right_panel.custom_minimum_size = Vector2(336.0, 0.0)
	right_panel.add_theme_stylebox_override("panel", ThemeFactory.violet_modal_style())
	body_hb.add_child(right_panel)

	var right_vb: VBoxContainer = VBoxContainer.new()
	right_vb.add_theme_constant_override("separation", 6)
	right_panel.add_child(right_vb)

	_deck_ribbon = CcRibbonHeader.new("Bộ Bài Ra Trận (14/14)", "gold")
	right_vb.add_child(_deck_ribbon)

	var scroll_right: ScrollContainer = ScrollContainer.new()
	scroll_right.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll_right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_child(scroll_right)

	_deck_list = VBoxContainer.new()
	_deck_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deck_list.add_theme_constant_override("separation", 5)
	scroll_right.add_child(_deck_list)

	_synergy_flow = HFlowContainer.new()
	_synergy_flow.add_theme_constant_override("h_separation", 6)
	_synergy_flow.add_theme_constant_override("v_separation", 4)
	right_vb.add_child(_synergy_flow)

	_status_lbl = Label.new()
	_status_lbl.add_theme_font_size_override("font_size", 15)
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_vb.add_child(_status_lbl)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	right_vb.add_child(btn_row)

	var reset_btn: CcBevelButton = CcBevelButton.new("MẶC ĐỊNH", "stone", 10.0)
	reset_btn.custom_minimum_size = Vector2(124.0, 54.0)
	reset_btn.add_theme_font_size_override("font_size", 16)
	reset_btn.pressed.connect(func() -> void:
		_cards = GameData.default_arena_deck.duplicate()
		_refresh_all()
	)
	btn_row.add_child(reset_btn)

	_save_btn = CcBevelButton.new("LƯU & VỀ SẢNH", "green", 12.0)
	_save_btn.set_sparkle(true)
	_save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_save_btn.custom_minimum_size = Vector2(180.0, 54.0)
	_save_btn.add_theme_font_size_override("font_size", 18)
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


func _update_filter_tabs() -> void:
	for k_var: Variant in _filter_btns.keys():
		var k: String = str(k_var)
		var b: CcBevelButton = _filter_btns[k] as CcBevelButton
		b.configure("purple" if k == _active_filter else "stone")


func _update_grid_cols() -> void:
	if _scroll_left == null or _grid == null:
		return
	var w: float = _scroll_left.size.x
	if w > 120.0:
		_grid.columns = maxi(1, int(floor(w / 116.0)))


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
		var sp: Dictionary = spells_map[sp_id_var] as Dictionary
		all_entries.append({ "id": sp_id, "cost": int(sp.get("cost", 2)), "spell": true })

	for entry: Dictionary in all_entries:
		var cid: String = str(entry["id"])
		var cost: int = int(entry["cost"])
		var is_sp: bool = bool(entry["spell"])
		if not _passes_filter(cid, cost, is_sp):
			continue
		var cv: CardView = CardView.new()
		_grid.add_child(cv)
		cv.setup(cid, -1, false, Vector2(104.0, 138.0))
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

	if _deck_ribbon != null:
		_deck_ribbon.title_text = "Bộ Bài Ra Trận (%d/14)" % _cards.size()
		_deck_ribbon.queue_redraw()
	if _header != null:
		_header.refresh_from_session("BỘ BÀI & RÈN (%d/14)" % _cards.size())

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
	for cid: String in order:
		var row_btn: Button = Button.new()
		row_btn.custom_minimum_size = Vector2(0.0, 58.0)
		row_btn.add_theme_stylebox_override("normal", ThemeFactory.stat_row_style())
		var row_hb: HBoxContainer = HBoxContainer.new()
		row_hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row_hb.offset_left = 6.0
		row_hb.offset_right = -10.0
		row_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_hb.add_theme_constant_override("separation", 10)
		row_btn.add_child(row_hb)

		var mini: CardView = CardView.new()
		mini.setup(cid, -1, true, Vector2(46.0, 52.0), true)
		mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_hb.add_child(mini)

		var is_sp: bool = DrawDeck.is_spell_id(cid)
		var info: Dictionary = GameData.get_spell(cid) if is_sp else GameData.get_hero(cid)
		if not is_sp:
			var r_ic: Control = CcIcons.make_control("role", str(info.get("role", "vanguard")), Vector2(24.0, 24.0), true)
			row_hb.add_child(r_ic)

		var name_vb: VBoxContainer = VBoxContainer.new()
		name_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		name_vb.add_theme_constant_override("separation", 0)
		name_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_hb.add_child(name_vb)

		var name_lbl: Label = Label.new()
		name_lbl.text = str(info.get("name", cid))
		name_lbl.add_theme_font_size_override("font_size", 16)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_vb.add_child(name_lbl)

		var sub_lbl: Label = Label.new()
		sub_lbl.text = "Phép Chiến Thuật" if is_sp else CcIcons.role_combat_title_vi(str(info.get("role", "vanguard"))).split(" · ")[0]
		sub_lbl.add_theme_font_size_override("font_size", 11)
		sub_lbl.add_theme_color_override("font_color", Color("#93C5FD") if is_sp else CcIcons.role_color(str(info.get("role", "vanguard"))).lightened(0.25))
		sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_vb.add_child(sub_lbl)

		var info_btn: Button = Button.new()
		info_btn.text = "ℹ"
		info_btn.custom_minimum_size = Vector2(32.0, 32.0)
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
	for k_var: Variant in syn.keys():
		var tid: String = str(k_var)
		var cnt: int = int(syn[tid])
		if cnt < 2:
			continue
		var is_org: bool = GameData.traits_origins.has(tid)
		var meta: Dictionary = (GameData.traits_origins.get(tid, {}) if is_org else GameData.traits_roles.get(tid, {})) as Dictionary
		var t_col: Color = Color(str(meta.get("color", "#CBD5E1")))
		var p: PanelContainer = PanelContainer.new()
		p.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#1E1B2EE8"), t_col))
		_synergy_flow.add_child(p)
		var l: Label = Label.new()
		l.text = "%s %d" % [str(meta.get("name", tid)), cnt]
		l.add_theme_font_size_override("font_size", 13)
		l.add_theme_color_override("font_color", t_col)
		p.add_child(l)


func _on_save_pressed() -> void:
	if not is_valid():
		return
	if Session != null:
		Session.set_deck(_cards)
		if AudioBus != null:
			AudioBus.play_sfx("res://assets/audio/sfx/ui_confirm.wav", 0.03, -4.0)
		Router.go("lobby")


func _show_toast(msg: String) -> void:
	_toast_lbl.text = msg
	_toast_lbl.modulate.a = 1.0
	if _toast_tw != null:
		_toast_tw.kill()
	_toast_tw = create_tween()
	_toast_tw.tween_interval(0.7)
	_toast_tw.tween_property(_toast_lbl, "modulate:a", 0.0, 0.7)
