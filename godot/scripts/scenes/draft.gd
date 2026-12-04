extends Control
## UI-baseline Castle Crush Ban/Pick Snake Draft vs AI with Side Pillars, Bronze Header,
## Hexagonal Timer Crystal, Stone Team Racks, and Octagonal Bevel CTAs.

var rng: Prng
var draft: DraftState

var _selected_bans: Array[String] = []
var _time_left: float = 20.0
var _ai_pending: bool = false
var _ai_delay: float = 0.0
var _is_online_draft: bool = false
var _online_current_side: int = -1
var _online_submitting: bool = false

var _header: CcHeaderBar
var _phase_ribbon: CcRibbonHeader
var _timer_crystal: CcManaCrystal
var _action_btn: CcBevelButton
var _quick_btn: CcBevelButton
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
	_is_online_draft = (PvpClient != null and PvpClient.is_room_active() and str(PvpClient.packet.get("mode", "")) == "draft" and (QA == null or not QA.active))
	if Portraits != null and not Portraits.portrait_ready.is_connected(_on_slot_portrait_ready):
		Portraits.portrait_ready.connect(_on_slot_portrait_ready)

	_build_ui()
	if _is_online_draft:
		_quick_btn.visible = false
		if not PvpClient.room_updated.is_connected(_on_online_draft_packet):
			PvpClient.room_updated.connect(_on_online_draft_packet)
		_sync_from_online_packet(PvpClient.packet)
		return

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
	var bg: ColorRect = ColorRect.new()
	bg.color = Color("#120E1D")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	add_child(CcSidePillars.new(0, 1, 58.0))

	_header = CcHeaderBar.new(true, "ĐẤU TRƯỜNG CẤM & CHỌN")
	_header.refresh_from_session("ĐẤU TRƯỜNG CẤM & CHỌN")
	_header.left_pressed.connect(func() -> void: Router.go("lobby"))
	add_child(_header)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 66)
	margin.add_theme_constant_override("margin_right", 66)
	margin.add_theme_constant_override("margin_top", 64)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)

	var main_vb: VBoxContainer = VBoxContainer.new()
	main_vb.add_theme_constant_override("separation", 6)
	margin.add_child(main_vb)

	# Sub-header: Crimson Phase Ribbon + Mana Timer Crystal + Quick Finish Bevel Button
	var sub_bar: HBoxContainer = HBoxContainer.new()
	sub_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	sub_bar.add_theme_constant_override("separation", 12)
	main_vb.add_child(sub_bar)

	_phase_ribbon = CcRibbonHeader.new("GIAI ĐOẠN CẤM TƯỚNG — CHỌN TỐI ĐA 2", "crimson")
	_phase_ribbon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_bar.add_child(_phase_ribbon)

	_timer_crystal = CcManaCrystal.new(20, true)
	_timer_crystal.custom_minimum_size = Vector2(46.0, 46.0)
	_timer_crystal.font_px = 17
	sub_bar.add_child(_timer_crystal)

	_quick_btn = CcBevelButton.new("CHỌN NHANH", "amber", 10.0)
	_quick_btn.custom_minimum_size = Vector2(154.0, 44.0)
	_quick_btn.add_theme_font_size_override("font_size", 16)
	_quick_btn.pressed.connect(quick_finish)
	sub_bar.add_child(_quick_btn)

	# Middle 3-Column Split: Ally Stone Rack | 20-Hero Vault | Enemy Stone Rack
	var mid_hb: HBoxContainer = HBoxContainer.new()
	mid_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_theme_constant_override("separation", 10)
	main_vb.add_child(mid_hb)

	# Ally Rack
	var ally_panel: PanelContainer = PanelContainer.new()
	ally_panel.custom_minimum_size = Vector2(166.0, 0.0)
	ally_panel.add_theme_stylebox_override("panel", ThemeFactory.card_style(Color("#38BDF8"), Color("#1E293BE8")))
	mid_hb.add_child(ally_panel)
	var ally_vb: VBoxContainer = VBoxContainer.new()
	ally_vb.add_theme_constant_override("separation", 5)
	ally_panel.add_child(ally_vb)
	var a_hdr: Label = Label.new()
	a_hdr.text = "🛡 ĐỘI TA"
	a_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	a_hdr.add_theme_color_override("font_color", Color("#7DD3FC"))
	ally_vb.add_child(a_hdr)
	_ally_bans_lbl = Label.new()
	_ally_bans_lbl.add_theme_font_size_override("font_size", 12)
	_ally_bans_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ally_vb.add_child(_ally_bans_lbl)
	_ally_slots = VBoxContainer.new()
	_ally_slots.alignment = BoxContainer.ALIGNMENT_CENTER
	_ally_slots.add_theme_constant_override("separation", 5)
	ally_vb.add_child(_ally_slots)

	# Center 7-Column Hero Grid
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
		cv.setup(hid, -1, false, Vector2(92.0, 120.0))
		cv.set_interactive(true)
		cv.tapped.connect(_on_hero_tapped)
		cv.long_pressed.connect(func(c: CardView) -> void:
			if _tooltip != null:
				_tooltip.show_for(c.card_id)
		)
		_hero_views[hid] = cv

	# Enemy Rack
	var enemy_panel: PanelContainer = PanelContainer.new()
	enemy_panel.custom_minimum_size = Vector2(166.0, 0.0)
	enemy_panel.add_theme_stylebox_override("panel", ThemeFactory.card_style(Color("#EF4444"), Color("#2C1622E8")))
	mid_hb.add_child(enemy_panel)
	var enemy_vb: VBoxContainer = VBoxContainer.new()
	enemy_vb.add_theme_constant_override("separation", 5)
	enemy_panel.add_child(enemy_vb)
	var e_hdr: Label = Label.new()
	e_hdr.text = "⚔ ĐỘI ĐỊCH"
	e_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	e_hdr.add_theme_color_override("font_color", Color("#FCA5A5"))
	enemy_vb.add_child(e_hdr)
	_enemy_bans_lbl = Label.new()
	_enemy_bans_lbl.add_theme_font_size_override("font_size", 12)
	_enemy_bans_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	enemy_vb.add_child(_enemy_bans_lbl)
	_enemy_slots = VBoxContainer.new()
	_enemy_slots.alignment = BoxContainer.ALIGNMENT_CENTER
	_enemy_slots.add_theme_constant_override("separation", 5)
	enemy_vb.add_child(_enemy_slots)

	# Bottom Octagonal Action CTA
	var bottom_hb: HBoxContainer = HBoxContainer.new()
	bottom_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	main_vb.add_child(bottom_hb)

	_action_btn = CcBevelButton.new("KHÓA CẤM (0/2)", "purple", 16.0)
	_action_btn.custom_minimum_size = Vector2(280.0, 58.0)
	_action_btn.add_theme_font_size_override("font_size", 22)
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
		var max_bans: int = int((draft.arena.get("draft", {}) as Dictionary).get("bansPerSide", 2))
		if _selected_bans.has(hid):
			_selected_bans.erase(hid)
		elif _selected_bans.size() < max_bans:
			_selected_bans.append(hid)
		else:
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
		int((draft.arena.get("draft", {}) as Dictionary).get("bansPerSide", 2)),
		rng.next_float,
	)
	draft.submit_bans(0, _selected_bans)
	draft.submit_bans(1, ai_bans)
	_reset_phase_timer()
	_refresh_ui()
	_check_ai_turn()


func quick_finish() -> void:
	if draft.phase == "ban":
		var max_b: int = int((draft.arena.get("draft", {}) as Dictionary).get("bansPerSide", 2))
		if _selected_bans.is_empty():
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
	if _timer_crystal != null:
		_timer_crystal.set_state(maxi(0, int(ceil(_time_left))), draft.phase != "done", false)


func _refresh_ui() -> void:
	if draft.phase == "ban":
		if _is_online_draft and draft.ban_submitted[0]:
			_phase_ribbon.title_text = "ĐÃ KHÓA CẤM — ĐANG CHỜ ĐỐI THỦ…"
			_action_btn.visible = false
		else:
			_phase_ribbon.title_text = "GIAI ĐOẠN CẤM TƯỚNG — CHỌN TỐI ĐA 2"
			_action_btn.visible = true
			_action_btn.text = "KHÓA CẤM (%d/2)" % _selected_bans.size()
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
			var border_c: Color = CardView.border_for_rarity(CardView.rarity_for_cost(cost))
			var slot_panel: PanelContainer = PanelContainer.new()
			slot_panel.custom_minimum_size = Vector2(146.0, 52.0)
			slot_panel.add_theme_stylebox_override("panel", ThemeFactory.card_style(border_c, Color("#181525F2")))
			box.add_child(slot_panel)

			var hb: HBoxContainer = HBoxContainer.new()
			hb.add_theme_constant_override("separation", 6)
			hb.alignment = BoxContainer.ALIGNMENT_BEGIN
			slot_panel.add_child(hb)

			var icon: TextureRect = TextureRect.new()
			icon.custom_minimum_size = Vector2(38.0, 40.0)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			if Portraits != null:
				icon.texture = Portraits.get_portrait(hid)
			_slot_icons[hid] = icon
			hb.add_child(icon)

			var info_vb: VBoxContainer = VBoxContainer.new()
			info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info_vb.alignment = BoxContainer.ALIGNMENT_CENTER
			info_vb.add_theme_constant_override("separation", 0)
			hb.add_child(info_vb)

			var nl: Label = Label.new()
			nl.text = str(h.get("name", hid))
			nl.clip_text = true
			nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			nl.add_theme_font_size_override("font_size", 14)
			info_vb.add_child(nl)

			var cl: Label = Label.new()
			cl.text = "%d Mana" % cost
			cl.add_theme_font_size_override("font_size", 11)
			cl.add_theme_color_override("font_color", Color("#7DD3FC"))
			info_vb.add_child(cl)
		else:
			var empty: PanelContainer = PanelContainer.new()
			empty.custom_minimum_size = Vector2(146.0, 52.0)
			empty.add_theme_stylebox_override("panel", ThemeFactory.stat_row_style())
			box.add_child(empty)
			var l: Label = Label.new()
			l.text = "Vị trí %d" % (i + 1)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.add_theme_font_size_override("font_size", 13)
			l.add_theme_color_override("font_color", Color("#94A3B8"))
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
