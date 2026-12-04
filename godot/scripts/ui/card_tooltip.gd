class_name CardTooltip
extends Control
## Castle Crush "Storm Elemental"-style Royal Violet Card Detail & Stat Inspector Modal.

var _backdrop: ColorRect
var _dialog: PanelContainer
var _content_vb: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	z_index = 90
	mouse_filter = Control.MOUSE_FILTER_STOP

	_backdrop = ColorRect.new()
	_backdrop.color = Color(0.04, 0.03, 0.08, 0.72)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			hide_modal()
	)
	add_child(_backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_dialog = PanelContainer.new()
	_dialog.custom_minimum_size = Vector2(640.0, 526.0)
	_dialog.add_theme_stylebox_override("panel", ThemeFactory.violet_modal_style())
	center.add_child(_dialog)

	_content_vb = VBoxContainer.new()
	_content_vb.add_theme_constant_override("separation", 10)
	_dialog.add_child(_content_vb)


func hide_modal() -> void:
	visible = false


func show_for(card_id: String, _anchor_rect: Rect2 = Rect2()) -> void:
	for ch: Node in _content_vb.get_children():
		ch.queue_free()

	var is_sp: bool = DrawDeck.is_spell_id(card_id)
	var cost: int = 3
	var title_txt: String = card_id
	var rarity_txt: String = "Thẻ Hiếm"
	var rarity_col: Color = Color("#FDE047")
	var desc_txt: String = ""
	var role_badge_key: String = ""
	var origin_badge_key: String = ""
	var stat_rows: Array[Dictionary] = []

	if is_sp:
		var sp: Dictionary = GameData.get_spell(card_id)
		cost = int(sp.get("cost", 3))
		title_txt = str(sp.get("name", card_id))
		var tier_s: int = CardView.rarity_for_cost(cost)
		rarity_txt = "%s · Phép Chiến Thuật" % CardView.rarity_name_vi(tier_s)
		rarity_col = CardView.border_for_rarity(tier_s).lightened(0.25)
		desc_txt = str(sp.get("description", ""))
		stat_rows = [
			{ "group": "stat", "icon": "mana", "label": "Năng lượng tiêu hao", "value": "%s Mana" % str(cost) },
			{ "group": "stat", "icon": "bow", "label": "Bán kính tác dụng", "value": "%s m" % str(sp.get("radius", 2.5)) },
			{ "group": "stat", "icon": "cooldown", "label": "Hồi chiêu phép", "value": "%s giây" % str(sp.get("cooldown", 8)) },
			{ "group": "stat", "icon": "star", "label": "Độ trễ cảnh báo", "value": "%s giây" % str(sp.get("warning", 0.4)) },
		]
	else:
		var h: Dictionary = GameData.get_hero(card_id)
		cost = int(h.get("cost", 3))
		title_txt = "Cấp 1 · %s" % str(h.get("name", card_id))
		var tier_h: int = CardView.rarity_for_cost(cost)
		role_badge_key = str(h.get("role", "vanguard"))
		origin_badge_key = str(h.get("origin", "dawn"))
		rarity_txt = "%s · %s" % [CardView.rarity_name_vi(tier_h), CcIcons.role_combat_title_vi(role_badge_key)]
		rarity_col = CardView.border_for_rarity(tier_h).lightened(0.25)
		var org_meta: Dictionary = GameData.traits_origins.get(origin_badge_key, {}) as Dictionary
		var role_meta: Dictionary = GameData.traits_roles.get(role_badge_key, {}) as Dictionary
		var sk_cd: String = str(h.get("skillCooldown", 8))
		desc_txt = "Tuyệt kỹ [%s · Hồi %ss]: %s" % [str(h.get("ability", "")), sk_cd, str(h.get("description", ""))]
		var hp1: int = int(h.get("hp", 100))
		var atk1: int = int(h.get("attack", 20))
		stat_rows = [
			{ "group": "stat", "icon": "sword", "label": "Sát thương đòn đánh", "value": str(atk1) },
			{ "group": "stat", "icon": "heart", "label": "Sinh lực tối đa", "value": str(hp1) },
			{ "group": "role", "icon": role_badge_key, "label": "Vai trò & Tầm đánh", "value": "%s (%s)" % [CcIcons.role_combat_title_vi(role_badge_key).split(" · ")[0], ("Cận chiến" if float(h.get("range", 1.2)) <= 2.0 else ("%sm" % str(h.get("range", 4.0))))] },
			{ "group": "stat", "icon": "boot", "label": "Tốc độ & Hồi kỹ năng", "value": "%s m/s · Kỹ năng %ss" % [str(h.get("speed", 2.0)), sk_cd] },
			{ "group": "stat", "icon": "star", "label": "Hợp thể 2★ / 3★", "value": "%d / %d Máu" % [int(round(float(hp1) * 1.8)), int(round(float(hp1) * 3.24))] },
			{ "group": "origin", "icon": origin_badge_key, "label": "Tộc & Hệ Cộng Hưởng", "value": "%s · %s" % [str(org_meta.get("name", origin_badge_key)), str(role_meta.get("name", role_badge_key))] },
		]

	# Header Row: Centered Title + Yellow X button
	var top_hb: HBoxContainer = HBoxContainer.new()
	_content_vb.add_child(top_hb)

	var spacer_l: Control = Control.new()
	spacer_l.custom_minimum_size = Vector2(36.0, 0.0)
	top_hb.add_child(spacer_l)

	var title_vb: VBoxContainer = VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 1)
	top_hb.add_child(title_vb)

	var t_lbl: Label = Label.new()
	t_lbl.text = title_txt
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_lbl.add_theme_font_size_override("font_size", 24)
	title_vb.add_child(t_lbl)

	var r_lbl: Label = Label.new()
	r_lbl.text = rarity_txt
	r_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_lbl.add_theme_font_size_override("font_size", 17)
	r_lbl.add_theme_color_override("font_color", rarity_col)
	title_vb.add_child(r_lbl)

	var x_btn: Button = Button.new()
	x_btn.text = "✕"
	x_btn.flat = true
	x_btn.custom_minimum_size = Vector2(38.0, 38.0)
	x_btn.add_theme_font_size_override("font_size", 24)
	x_btn.add_theme_color_override("font_color", Color("#FACC15"))
	x_btn.pressed.connect(hide_modal)
	top_hb.add_child(x_btn)

	# Body Split: Large Hero Card (left) + 6 Beveled Stat Rows (right)
	var mid_hb: HBoxContainer = HBoxContainer.new()
	mid_hb.add_theme_constant_override("separation", 18)
	_content_vb.add_child(mid_hb)

	var left_vb: VBoxContainer = VBoxContainer.new()
	left_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	mid_hb.add_child(left_vb)

	var big_card: CardView = CardView.new()
	left_vb.add_child(big_card)
	big_card.setup(card_id, -1, false, Vector2(182.0, 236.0), true)
	var deck_copies: int = 0
	if Session != null:
		for c_str: String in Session.get_deck():
			if c_str == card_id:
				deck_copies += 1
	big_card.set_marker("count:%d" % maxi(1, deck_copies))

	var stats_vb: VBoxContainer = VBoxContainer.new()
	stats_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	stats_vb.add_theme_constant_override("separation", 6)
	mid_hb.add_child(stats_vb)

	for s_row: Dictionary in stat_rows:
		var rp: PanelContainer = PanelContainer.new()
		rp.add_theme_stylebox_override("panel", ThemeFactory.stat_row_style())
		stats_vb.add_child(rp)

		var rhb: HBoxContainer = HBoxContainer.new()
		rhb.add_theme_constant_override("separation", 10)
		rp.add_child(rhb)

		var ic: Control = CcIcons.make_control(str(s_row.get("group", "stat")), str(s_row["icon"]), Vector2(30.0, 30.0), true)
		rhb.add_child(ic)

		var rvb: VBoxContainer = VBoxContainer.new()
		rvb.add_theme_constant_override("separation", 0)
		rhb.add_child(rvb)

		var sl: Label = Label.new()
		sl.text = str(s_row["label"])
		sl.add_theme_font_size_override("font_size", 12)
		sl.add_theme_color_override("font_color", Color("#E2E8F0"))
		rvb.add_child(sl)

		var sv: Label = Label.new()
		sv.text = str(s_row["value"])
		sv.add_theme_font_size_override("font_size", 16)
		sv.add_theme_color_override("font_color", Color("#FFFFFF"))
		rvb.add_child(sv)

	# Bottom Inset Ability Description Box (#2B394C)
	var desc_panel: PanelContainer = PanelContainer.new()
	desc_panel.add_theme_stylebox_override("panel", ThemeFactory.inset_box_style())
	_content_vb.add_child(desc_panel)

	var d_lbl: Label = Label.new()
	d_lbl.text = desc_txt
	d_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_lbl.custom_minimum_size = Vector2(560.0, 42.0)
	d_lbl.add_theme_font_size_override("font_size", 15)
	desc_panel.add_child(d_lbl)

	# Bottom Castle Crush Forge / Upgrade Action Row ("Upgrade Gives +250 XP | [Upgrade 1000 Gold]")
	var footer_hb: HBoxContainer = HBoxContainer.new()
	footer_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	footer_hb.add_theme_constant_override("separation", 28)
	_content_vb.add_child(footer_hb)

	var xp_vb: VBoxContainer = VBoxContainer.new()
	xp_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	xp_vb.add_theme_constant_override("separation", 2)
	footer_hb.add_child(xp_vb)

	var xp_top: Label = Label.new()
	xp_top.text = "Rèn Thẻ Nhận"
	xp_top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	xp_top.add_theme_font_size_override("font_size", 13)
	xp_top.add_theme_color_override("font_color", Color("#C4B5FD"))
	xp_vb.add_child(xp_top)

	var xp_row: HBoxContainer = HBoxContainer.new()
	xp_row.alignment = BoxContainer.ALIGNMENT_CENTER
	xp_row.add_theme_constant_override("separation", 6)
	xp_vb.add_child(xp_row)

	var crown_ic: Control = Control.new()
	crown_ic.custom_minimum_size = Vector2(28.0, 26.0)
	crown_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crown_ic.draw.connect(func() -> void:
		CcDraw.draw_crown_shield(crown_ic, crown_ic.size * 0.5 + Vector2(0, 2), 11.0, Color("#7C3AED"), Color("#DDD6FE"))
	)
	xp_row.add_child(crown_ic)

	var xp_val: Label = Label.new()
	xp_val.text = "+%d XP" % (cost * 50)
	xp_val.add_theme_font_size_override("font_size", 20)
	xp_row.add_child(xp_val)

	var cur_lv: int = Session.get_card_level(card_id) if Session != null else 1
	var forge_cost: int = cost * 300 + (cur_lv - 1) * 150
	var forge_btn: CcBevelButton = CcBevelButton.new("RÈN CẤP %d → %d\n%d VÀNG" % [cur_lv, cur_lv + 1, forge_cost], "green" if deck_copies >= 1 else "silver", 12.0)
	forge_btn.custom_minimum_size = Vector2(216.0, 56.0)
	forge_btn.add_theme_font_size_override("font_size", 15)
	forge_btn.pressed.connect(func() -> void:
		if Session != null and Session.forge_card(card_id, forge_cost, cost * 50):
			if AudioBus != null:
				AudioBus.play_sfx("res://assets/audio/sfx/merge.wav", 0.04, -2.0)
			var nlv: int = Session.get_card_level(card_id)
			forge_btn.text = "ĐÃ RÈN CẤP %d ✓" % nlv
			forge_btn.configure("amber")
		else:
			if AudioBus != null:
				AudioBus.play_sfx("res://assets/audio/sfx/ui_error.wav", 0.02, -4.0)
			forge_btn.text = "KHÔNG ĐỦ VÀNG"
			forge_btn.configure("stone")
	)
	footer_hb.add_child(forge_btn)

	visible = true
	_dialog.pivot_offset = _dialog.custom_minimum_size * 0.5
	_dialog.scale = Vector2(0.86, 0.86)
	var tw: Tween = create_tween()
	tw.tween_property(_dialog, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _make_stat_icon(kind: String, col: Color) -> Control:
	var ctrl: Control = Control.new()
	ctrl.custom_minimum_size = Vector2(28.0, 28.0)
	ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctrl.draw.connect(func() -> void:
		var c: Vector2 = ctrl.size * 0.5
		match kind:
			"heart":
				ctrl.draw_circle(c + Vector2(-4.5, -2.5), 6.0, Color("#EF4444"))
				ctrl.draw_circle(c + Vector2(4.5, -2.5), 6.0, Color("#EF4444"))
				ctrl.draw_colored_polygon(PackedVector2Array([
					c + Vector2(-10.0, -0.5), c + Vector2(10.0, -0.5), c + Vector2(0.0, 11.0)
				]), Color("#EF4444"))
			"sword":
				ctrl.draw_line(c + Vector2(-8, 8), c + Vector2(8, -8), Color("#E2E8F0"), 4.0)
				ctrl.draw_line(c + Vector2(-6, 2), c + Vector2(-2, 6), Color("#FACC15"), 3.5)
			"bow":
				ctrl.draw_arc(c + Vector2(-2, 0), 9.0, -PI * 0.42, PI * 0.42, 12, Color("#D97706"), 3.0)
				ctrl.draw_line(c + Vector2(-2, -8), c + Vector2(-2, 8), Color("#E2E8F0"), 1.5)
				ctrl.draw_line(c + Vector2(-6, 0), c + Vector2(9, 0), Color("#FACC15"), 2.2)
			"boot":
				ctrl.draw_rect(Rect2(c.x - 6, c.y - 6, 8, 12), col)
				ctrl.draw_rect(Rect2(c.x - 6, c.y + 2, 14, 6), col)
			_:
				CcDraw.draw_mana_hex(ctrl, c, 10.5, true, false)
	)
	return ctrl
