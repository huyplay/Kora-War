extends Control
## Interactive 14-card Arena deck builder with filters, synergy preview and long-press tooltips.

var _cards: Array[String] = []
var _active_filter: String = "ALL"

var _counter_lbl: Label
var _grid: GridContainer
var _scroll_left: ScrollContainer
var _catalog_views: Dictionary = {}
var _deck_list: VBoxContainer
var _deck_panel_title: Label
var _synergy_flow: HFlowContainer
var _status_lbl: Label
var _save_btn: Button
var _toast_lbl: Label
var _toast_tw: Tween
var _tooltip: CardTooltip


func _ready() -> void:
	theme = ThemeFactory.build()
	_cards = Session.get_deck() if Session != null else GameData.default_arena_deck.duplicate()
	_build_ui()
	_populate_catalog()
	_refresh_all()


func _build_ui() -> void:
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var main_vb: VBoxContainer = VBoxContainer.new()
	main_vb.add_theme_constant_override("separation", 10)
	margin.add_child(main_vb)

	# Top Bar
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	main_vb.add_child(top_bar)

	var back_btn: Button = Button.new()
	back_btn.text = "◀ SẢNH"
	back_btn.custom_minimum_size = Vector2(126.0, 56.0)
	UiFx.wire_button(back_btn)
	back_btn.pressed.connect(func() -> void: Router.go("lobby"))
	top_bar.add_child(back_btn)

	top_bar.add_child(UiFx.panel_title("XÂY DỰNG BỘ BÀI"))

	_counter_lbl = Label.new()
	_counter_lbl.add_theme_font_size_override("font_size", 24)
	if ThemeFactory.font_bold() != null:
		_counter_lbl.add_theme_font_override("font", ThemeFactory.font_bold())
	top_bar.add_child(_counter_lbl)

	var sp: Control = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(sp)

	var filter_group: ButtonGroup = ButtonGroup.new()
	var filters: Array[Array] = [
		["ALL", "TẤT CẢ"],
		["HERO", "TƯỚNG"],
		["SPELL", "PHÉP"],
		["1-2", "1-2"],
		["3", "3"],
		["4", "4"],
		["5+", "5+"],
	]
	for f: Array in filters:
		var chip: Button = Button.new()
		chip.text = str(f[1])
		chip.toggle_mode = true
		chip.button_group = filter_group
		chip.custom_minimum_size = Vector2(68.0, 48.0)
		chip.button_pressed = (str(f[0]) == "ALL")
		var f_key: String = str(f[0])
		chip.pressed.connect(func() -> void:
			_active_filter = f_key
			_populate_catalog()
			_refresh_all()
		)
		top_bar.add_child(chip)

	# Body split: Left 62% Collection Grid | Right 38% Current Deck
	var body_hb: HBoxContainer = HBoxContainer.new()
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 12)
	main_vb.add_child(body_hb)

	var left_panel: PanelContainer = PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 0.62
	body_hb.add_child(left_panel)

	_scroll_left = ScrollContainer.new()
	_scroll_left.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll_left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll_left.resized.connect(_update_grid_cols)
	left_panel.add_child(_scroll_left)

	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	_scroll_left.add_child(_grid)

	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 0.38
	body_hb.add_child(right_panel)

	var right_vb: VBoxContainer = VBoxContainer.new()
	right_vb.add_theme_constant_override("separation", 8)
	right_panel.add_child(right_vb)

	_deck_panel_title = Label.new()
	_deck_panel_title.add_theme_font_size_override("font_size", 20)
	_deck_panel_title.add_theme_color_override("font_color", Color("#FACC15"))
	if ThemeFactory.font_bold() != null:
		_deck_panel_title.add_theme_font_override("font", ThemeFactory.font_bold())
	right_vb.add_child(_deck_panel_title)

	var scroll_right: ScrollContainer = ScrollContainer.new()
	scroll_right.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll_right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_child(scroll_right)

	_deck_list = VBoxContainer.new()
	_deck_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deck_list.add_theme_constant_override("separation", 6)
	scroll_right.add_child(_deck_list)

	_synergy_flow = HFlowContainer.new()
	_synergy_flow.add_theme_constant_override("h_separation", 6)
	_synergy_flow.add_theme_constant_override("v_separation", 4)
	right_vb.add_child(_synergy_flow)

	_status_lbl = Label.new()
	_status_lbl.add_theme_font_size_override("font_size", 16)
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_vb.add_child(_status_lbl)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	right_vb.add_child(btn_row)

	var reset_btn: Button = Button.new()
	reset_btn.text = "MẶC ĐỊNH"
	reset_btn.custom_minimum_size = Vector2(140.0, 60.0)
	UiFx.wire_button(reset_btn)
	reset_btn.pressed.connect(func() -> void:
		_cards = GameData.default_arena_deck.duplicate()
		_refresh_all()
	)
	btn_row.add_child(reset_btn)

	_save_btn = Button.new()
	_save_btn.text = "LƯU & QUAY LẠI"
	_save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_save_btn.custom_minimum_size = Vector2(200.0, 60.0)
	UiFx.primary(_save_btn)
	UiFx.wire_button(_save_btn)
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
	add_child(_tooltip)


func _update_grid_cols() -> void:
	if _scroll_left == null or _grid == null:
		return
	var w: float = _scroll_left.size.x
	if w > 120.0:
		_grid.columns = maxi(1, int(floor(w / 118.0)))


func _passes_filter(cid: String, cost: int, is_sp: bool) -> bool:
	match _active_filter:
		"HERO": return not is_sp
		"SPELL": return is_sp
		"1-2": return cost <= 2
		"3": return cost == 3
		"4": return cost == 4
		"5+": return cost >= 5
		_: return true


func _populate_catalog() -> void:
	for ch: Node in _grid.get_children():
		ch.queue_free()
	_catalog_views.clear()

	for h: Dictionary in GameData.heroes_list:
		var hid: String = str(h.get("id", ""))
		var h_cost: int = int(h.get("cost", 2))
		if _passes_filter(hid, h_cost, false):
			_add_catalog_card(hid)

	var gp: Dictionary = GameData.content.get("gameplay", {}) as Dictionary
	var spells: Dictionary = gp.get("spells", {}) as Dictionary
	for sp_id_var: Variant in spells.keys():
		var sp_id: String = str(sp_id_var)
		var sp: Dictionary = spells[sp_id_var] as Dictionary
		if not bool(sp.get("enabled", false)):
			continue
		if _passes_filter(sp_id, int(sp.get("cost", 2)), true):
			_add_catalog_card(sp_id)


func _add_catalog_card(cid: String) -> void:
	var cv: CardView = CardView.new()
	_grid.add_child(cv)
	cv.setup(cid, -1, false, Vector2(108.0, 142.0))
	cv.set_interactive(true)
	cv.tapped.connect(func(c: CardView) -> void:
		var err: String = add_card(c.card_id)
		if err != "":
			_show_toast(err)
	)
	cv.long_pressed.connect(func(c: CardView) -> void:
		if _tooltip != null:
			_tooltip.show_for(c.card_id, c.get_global_rect())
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

	_counter_lbl.text = "%d/14" % _cards.size()
	_counter_lbl.add_theme_color_override("font_color", Color("#4ADE80") if ok else Color("#FB7185"))
	_deck_panel_title.text = "BỘ BÀI (%d/14)" % _cards.size()
	_status_lbl.text = "Hợp lệ ✓" if ok else err
	_status_lbl.add_theme_color_override("font_color", Color("#4ADE80") if ok else Color("#FB7185"))
	_save_btn.disabled = not ok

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
		row_btn.custom_minimum_size = Vector2(0.0, 66.0)
		var row_hb: HBoxContainer = HBoxContainer.new()
		row_hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_hb.add_theme_constant_override("separation", 10)
		row_btn.add_child(row_hb)

		var mini: CardView = CardView.new()
		mini.setup(cid, -1, true, Vector2(54.0, 60.0), true)
		mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_hb.add_child(mini)

		var is_sp: bool = DrawDeck.is_spell_id(cid)
		var info: Dictionary = GameData.get_spell(cid) if is_sp else GameData.get_hero(cid)
		var name_lbl: Label = Label.new()
		name_lbl.text = "%s (%s💧)" % [str(info.get("name", cid)), str(info.get("cost", 0))]
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_hb.add_child(name_lbl)

		var cnt_lbl: Label = Label.new()
		cnt_lbl.text = "×%d  −" % int(counts[cid])
		cnt_lbl.add_theme_color_override("font_color", Color("#FACC15"))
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
		p.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#0F172AE0"), t_col))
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
	Router.go("lobby")


func _show_toast(msg: String) -> void:
	_toast_lbl.text = msg
	_toast_lbl.modulate.a = 1.0
	if _toast_tw != null:
		_toast_tw.kill()
	_toast_tw = create_tween()
	_toast_tw.tween_interval(0.7)
	_toast_tw.tween_property(_toast_lbl, "modulate:a", 0.0, 0.7)
