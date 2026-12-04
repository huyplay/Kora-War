extends Control
## Ban/Pick snake draft vs AI with countdown, quick-finish and 20-hero selection grid.

var rng: Prng
var draft: DraftState

var _selected_bans: Array[String] = []
var _time_left: float = 20.0
var _ai_pending: bool = false
var _ai_delay: float = 0.0

var _banner_lbl: Label
var _timer_lbl: Label
var _action_btn: Button
var _quick_btn: Button
var _ally_slots: VBoxContainer
var _ally_bans_lbl: Label
var _enemy_slots: VBoxContainer
var _enemy_bans_lbl: Label
var _grid: GridContainer
var _hero_views: Dictionary = {}
var _slot_icons: Dictionary = {}
var _tooltip: CardTooltip
var _toast_lbl: Label
var _toast_tw: Tween


func _ready() -> void:
	theme = ThemeFactory.build()
	var seed_val: int = Session.match_seed if Session != null else 2026
	if QA != null and QA.active:
		seed_val = 2026
	rng = Prng.new(seed_val)
	draft = DraftState.new(GameData.content, rng.next_float)
	if Portraits != null and not Portraits.portrait_ready.is_connected(_on_slot_portrait_ready):
		Portraits.portrait_ready.connect(_on_slot_portrait_ready)

	_build_ui()

	if QA != null and QA.active:
		if QA.scenario == "draft-ban":
			var sorted_h: Array = GameData.heroes_list.duplicate()
			sorted_h = StableSort.sort_cmp(sorted_h, func(a: Dictionary, b: Dictionary) -> float:
				return float(b.get("cost", 0)) - float(a.get("cost", 0))
			)
			if sorted_h.size() >= 2:
				_selected_bans = [str((sorted_h[0] as Dictionary)["id"]), str((sorted_h[1] as Dictionary)["id"])]
		elif QA.scenario == "draft-pick":
			var b0: Array[String] = DraftState.ai_draft_bans(GameData.content, 2, rng.next_float)
			var b1: Array[String] = DraftState.ai_draft_bans(GameData.content, 2, rng.next_float)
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
	if _timer_lbl != null:
		_timer_lbl.text = "%ds" % maxi(0, int(ceil(_time_left)))
	if _time_left <= 0.0:
		if draft.phase == "ban":
			_lock_bans()
		elif draft.phase == "pick":
			draft.timeout()
			_reset_phase_timer()
			_refresh_ui()
			_check_ai_turn()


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
	top_bar.add_theme_constant_override("separation", 12)
	main_vb.add_child(top_bar)

	var back_btn: Button = Button.new()
	back_btn.text = "◀ SẢNH"
	back_btn.custom_minimum_size = Vector2(120.0, 54.0)
	UiFx.wire_button(back_btn)
	back_btn.pressed.connect(func() -> void: Router.go("lobby"))
	top_bar.add_child(back_btn)

	_banner_lbl = UiFx.panel_title("GIAI ĐOẠN CẤM TƯỚNG")
	_banner_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_bar.add_child(_banner_lbl)

	var t_pill: PanelContainer = PanelContainer.new()
	t_pill.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#0F172AE0"), Color("#FACC15")))
	top_bar.add_child(t_pill)
	_timer_lbl = Label.new()
	_timer_lbl.text = "20s"
	_timer_lbl.custom_minimum_size = Vector2(48.0, 0.0)
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_pill.add_child(_timer_lbl)

	_quick_btn = Button.new()
	_quick_btn.text = "CHỌN NHANH"
	_quick_btn.custom_minimum_size = Vector2(150.0, 54.0)
	UiFx.wire_button(_quick_btn)
	_quick_btn.pressed.connect(quick_finish)
	top_bar.add_child(_quick_btn)

	# Middle split: Ally col | 20-Hero Grid | Enemy col
	var mid_hb: HBoxContainer = HBoxContainer.new()
	mid_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_theme_constant_override("separation", 12)
	main_vb.add_child(mid_hb)

	# Ally col
	var ally_panel: PanelContainer = PanelContainer.new()
	ally_panel.custom_minimum_size = Vector2(168.0, 0.0)
	ally_panel.add_theme_stylebox_override("panel", ThemeFactory.card_style(Color("#38BDF8"), Color("#0F172AE0")))
	mid_hb.add_child(ally_panel)
	var ally_vb: VBoxContainer = VBoxContainer.new()
	ally_vb.add_theme_constant_override("separation", 6)
	ally_panel.add_child(ally_vb)
	var a_hdr: Label = Label.new()
	a_hdr.text = "ĐỘI TA"
	a_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	a_hdr.add_theme_color_override("font_color", Color("#38BDF8"))
	if ThemeFactory.font_bold() != null:
		a_hdr.add_theme_font_override("font", ThemeFactory.font_bold())
	ally_vb.add_child(a_hdr)
	_ally_bans_lbl = Label.new()
	_ally_bans_lbl.add_theme_font_size_override("font_size", 13)
	_ally_bans_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ally_vb.add_child(_ally_bans_lbl)
	_ally_slots = VBoxContainer.new()
	_ally_slots.alignment = BoxContainer.ALIGNMENT_CENTER
	_ally_slots.add_theme_constant_override("separation", 6)
	ally_vb.add_child(_ally_slots)

	# Center 7-column Grid
	var center_panel: PanelContainer = PanelContainer.new()
	center_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_child(center_panel)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_panel.add_child(scroll)

	_grid = GridContainer.new()
	_grid.columns = 7
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_grid)

	for h: Dictionary in GameData.heroes_list:
		var hid: String = str(h.get("id", ""))
		var cv: CardView = CardView.new()
		_grid.add_child(cv)
		cv.setup(hid, -1, false, Vector2(96.0, 126.0))
		cv.set_interactive(true)
		cv.tapped.connect(_on_hero_tapped)
		cv.long_pressed.connect(func(c: CardView) -> void:
			if _tooltip != null:
				_tooltip.show_for(c.card_id, c.get_global_rect())
		)
		_hero_views[hid] = cv

	# Enemy col
	var enemy_panel: PanelContainer = PanelContainer.new()
	enemy_panel.custom_minimum_size = Vector2(168.0, 0.0)
	enemy_panel.add_theme_stylebox_override("panel", ThemeFactory.card_style(Color("#FB7185"), Color("#0F172AE0")))
	mid_hb.add_child(enemy_panel)
	var enemy_vb: VBoxContainer = VBoxContainer.new()
	enemy_vb.add_theme_constant_override("separation", 6)
	enemy_panel.add_child(enemy_vb)
	var e_hdr: Label = Label.new()
	e_hdr.text = "ĐỘI ĐỊCH"
	e_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	e_hdr.add_theme_color_override("font_color", Color("#FB7185"))
	if ThemeFactory.font_bold() != null:
		e_hdr.add_theme_font_override("font", ThemeFactory.font_bold())
	enemy_vb.add_child(e_hdr)
	_enemy_bans_lbl = Label.new()
	_enemy_bans_lbl.add_theme_font_size_override("font_size", 13)
	_enemy_bans_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	enemy_vb.add_child(_enemy_bans_lbl)
	_enemy_slots = VBoxContainer.new()
	_enemy_slots.alignment = BoxContainer.ALIGNMENT_CENTER
	_enemy_slots.add_theme_constant_override("separation", 6)
	enemy_vb.add_child(_enemy_slots)

	# Bottom CTA button
	var bottom_hb: HBoxContainer = HBoxContainer.new()
	bottom_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	main_vb.add_child(bottom_hb)

	_action_btn = Button.new()
	_action_btn.text = "KHÓA CẤM"
	_action_btn.custom_minimum_size = Vector2(280.0, 64.0)
	UiFx.primary(_action_btn)
	UiFx.wire_button(_action_btn)
	_action_btn.pressed.connect(_on_action_pressed)
	bottom_hb.add_child(_action_btn)

	_toast_lbl = Label.new()
	_toast_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_lbl.offset_top = 72.0
	_toast_lbl.offset_left = -260.0
	_toast_lbl.offset_right = 260.0
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.modulate.a = 0.0
	_toast_lbl.add_theme_color_override("font_color", Color("#FACC15"))
	add_child(_toast_lbl)

	_tooltip = CardTooltip.new()
	add_child(_tooltip)


func _on_hero_tapped(cv: CardView) -> void:
	var hid: String = cv.card_id
	if draft.phase == "ban":
		if _selected_bans.has(hid):
			_selected_bans.erase(hid)
		elif _selected_bans.size() < int((draft.arena.get("draft", {}) as Dictionary).get("bans", 2)):
			_selected_bans.append(hid)
		else:
			_show_toast("Chỉ được chọn tối đa 2 tướng cấm.")
		_refresh_ui()
	elif draft.phase == "pick":
		if draft.current_side() != 0:
			_show_toast("Đang là lượt đối thủ chọn.")
			return
		var err: String = draft.pick(0, hid)
		if err != "":
			_show_toast(err)
			return
		_reset_phase_timer()
		_refresh_ui()
		_check_ai_turn()


func _on_action_pressed() -> void:
	if draft.phase == "ban":
		_lock_bans()
	elif draft.phase == "done":
		proceed_to_mulligan()


func _lock_bans() -> void:
	draft.submit_bans(0, _selected_bans)
	var ai_bans: Array[String] = DraftState.ai_draft_bans(GameData.content, 2, rng.next_float)
	draft.submit_bans(1, ai_bans)
	_reset_phase_timer()
	_refresh_ui()
	_check_ai_turn()


func quick_finish() -> void:
	_ai_pending = false
	if draft.phase == "ban":
		draft.submit_bans(0, _selected_bans)
		draft.submit_bans(1, DraftState.ai_draft_bans(GameData.content, 2, rng.next_float))
	while draft.phase == "pick":
		draft.timeout()
	_refresh_ui()


func proceed_to_mulligan() -> void:
	if draft.phase != "done":
		return
	var pref_spells: Array[String] = []
	if Session != null:
		for cid: String in Session.get_deck():
			if DrawDeck.is_spell_id(cid):
				pref_spells.append(cid)
		Session.pending_player_deck = draft.deck(0, pref_spells)
		Session.pending_enemy_deck = draft.deck(1)
		Session.active_battle = null
	Router.go("mulligan")


func _check_ai_turn() -> void:
	if draft.phase == "pick" and draft.current_side() == 1:
		if QA != null and QA.active:
			return
		_ai_pending = true
		_ai_delay = 0.6


func _reset_phase_timer() -> void:
	var dc: Dictionary = draft.arena.get("draft", {}) as Dictionary
	if draft.phase == "ban":
		_time_left = float(dc.get("banSeconds", 20))
	elif draft.phase == "pick":
		_time_left = float(dc.get("pickSeconds", 20))
	else:
		_time_left = 0.0


func _refresh_ui() -> void:
	if draft.phase == "ban":
		_banner_lbl.text = "GIAI ĐOẠN CẤM TƯỚNG — chọn tối đa 2"
		_action_btn.visible = true
		_action_btn.text = "KHÓA CẤM (%d/2)" % _selected_bans.size()
	elif draft.phase == "pick":
		if draft.current_side() == 0:
			_banner_lbl.text = "LƯỢT CỦA BẠN — chọn 1 tướng"
		else:
			_banner_lbl.text = "ĐỐI THỦ ĐANG CHỌN…"
		_action_btn.visible = false
	else:
		_banner_lbl.text = "ĐÃ CHỐT ĐỘI HÌNH!"
		_action_btn.visible = true
		_action_btn.text = "XUẤT TRẬN ▶"
		_timer_lbl.text = "XONG"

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

	_ally_bans_lbl.text = "Cấm: %s" % _join_hero_names(draft.bans[0]) if not draft.bans[0].is_empty() else "Cấm: —"
	_enemy_bans_lbl.text = "Cấm: %s" % _join_hero_names(draft.bans[1]) if not draft.bans[1].is_empty() else "Cấm: —"

	_slot_icons.clear()
	_fill_side_slots(_ally_slots, draft.picks[0])
	_fill_side_slots(_enemy_slots, draft.picks[1])


func _fill_side_slots(box: VBoxContainer, picks: Array) -> void:
	for ch: Node in box.get_children():
		ch.queue_free()
	var total_slots: int = int((draft.arena.get("draft", {}) as Dictionary).get("picks", 5))
	for i: int in range(total_slots):
		if i < picks.size():
			var hid: String = str(picks[i])
			var h: Dictionary = GameData.get_hero(hid) if GameData != null else {}
			var cost: int = int(h.get("cost", 3))
			var border_c: Color = Color("#94A3B8") if cost <= 1 else (Color("#22C55E") if cost == 2 else (Color("#3B82F6") if cost == 3 else (Color("#A855F7") if cost == 4 else Color("#D4AF37"))))
			var slot_panel: PanelContainer = PanelContainer.new()
			slot_panel.custom_minimum_size = Vector2(148.0, 56.0)
			slot_panel.add_theme_stylebox_override("panel", ThemeFactory.card_style(border_c, Color("#0F172AF0")))
			box.add_child(slot_panel)

			var hb: HBoxContainer = HBoxContainer.new()
			hb.add_theme_constant_override("separation", 6)
			hb.alignment = BoxContainer.ALIGNMENT_BEGIN
			slot_panel.add_child(hb)

			var icon: TextureRect = TextureRect.new()
			icon.custom_minimum_size = Vector2(40.0, 42.0)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			if Portraits != null:
				icon.texture = Portraits.get_portrait(hid)
			_slot_icons[hid] = icon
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
			nl.add_theme_font_size_override("font_size", 14)
			if ThemeFactory.font_bold() != null:
				nl.add_theme_font_override("font", ThemeFactory.font_bold())
			info_vb.add_child(nl)

			var cl: Label = Label.new()
			cl.text = "%d💧" % cost
			cl.add_theme_font_size_override("font_size", 11)
			cl.add_theme_color_override("font_color", Color("#7DD3FC"))
			info_vb.add_child(cl)
		else:
			var empty: PanelContainer = PanelContainer.new()
			empty.custom_minimum_size = Vector2(148.0, 56.0)
			empty.add_theme_stylebox_override("panel", ThemeFactory.card_style(Color("#334155"), Color("#0F172A88")))
			box.add_child(empty)
			var l: Label = Label.new()
			l.text = "Vị trí %d" % (i + 1)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.add_theme_font_size_override("font_size", 13)
			l.add_theme_color_override("font_color", Color("#64748B"))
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
	if _slot_icons.has(hid):
		var ic: TextureRect = _slot_icons[hid] as TextureRect
		if ic != null and is_instance_valid(ic):
			ic.texture = tex
