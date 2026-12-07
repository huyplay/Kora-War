class_name CardTooltip
extends Control
## Castle Crush "Storm Elemental"-style Royal Violet Card Detail & Stat Inspector Modal.

var header_ref: CcHeaderBar = null
var _backdrop: ColorRect
var _dialog: PanelContainer
var _content_vb: VBoxContainer
var _fx_layer: Control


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

	_fx_layer = Control.new()
	_fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_layer.z_index = 96
	add_child(_fx_layer)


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

	var forge_cfg: Dictionary = Session.get_forge_config() if Session != null else {}
	var max_lv: int = int(forge_cfg.get("maxLevel", 20))
	var lv_growth: float = float(forge_cfg.get("levelStatGrowth", 0.05))
	var cost_per_mana: int = int(forge_cfg.get("costPerMana", 300))
	var cost_per_lv: int = int(forge_cfg.get("costPerLevel", 150))
	var xp_per_mana: int = int(forge_cfg.get("xpPerMana", 50))
	var cur_lv: int = Session.get_card_level(card_id) if Session != null else 1
	var lv_mult: float = 1.0 + float(cur_lv - 1) * lv_growth
	var next_mult: float = 1.0 + float(cur_lv) * lv_growth
	var xp_reward: int = cost * xp_per_mana

	if is_sp:
		var sp: Dictionary = GameData.arena_spell(card_id)
		cost = int(sp.get("cost", 3))
		xp_reward = cost * xp_per_mana
		title_txt = "Cấp %d · %s" % [cur_lv, str(sp.get("name", card_id))]
		var tier_s: int = CardView.rarity_for_cost(cost)
		rarity_txt = "%s · Phép Chiến Thuật (Arena v2)" % CardView.rarity_name_vi(tier_s)
		rarity_col = CardView.border_for_rarity(tier_s).lightened(0.25)
		desc_txt = str(sp.get("description", ""))
		var eff_row: Dictionary = _build_spell_effect_row(sp)
		stat_rows = [
			eff_row,
			{ "group": "stat", "icon": "mana", "label": "Năng lượng tiêu hao", "value": "%s Mana" % str(cost) },
			{ "group": "stat", "icon": "bow", "label": "Bán kính & Mục tiêu", "value": "%s m · %s" % [str(sp.get("radius", 2.5)), ("Đồng minh" if str(sp.get("target", "enemy")) == "ally" else "Kẻ địch")] },
			{ "group": "stat", "icon": "cooldown", "label": "Hồi chiêu phép", "value": "%s giây" % str(sp.get("cooldown", 8)) },
			{ "group": "stat", "icon": "star", "label": "Tinh thông Lò Rèn", "value": ("Cấp %d (Tối đa)" % cur_lv) if cur_lv >= max_lv else ("Cấp %d → Cấp %d (+%d XP)" % [cur_lv, cur_lv + 1, xp_reward]) },
		]
	else:
		var h: Dictionary = GameData.get_hero(card_id)
		cost = int(h.get("cost", 3))
		xp_reward = cost * xp_per_mana
		title_txt = "Cấp %d · %s" % [cur_lv, str(h.get("name", card_id))]
		var tier_h: int = CardView.rarity_for_cost(cost)
		role_badge_key = str(h.get("role", "vanguard"))
		origin_badge_key = str(h.get("origin", "dawn"))
		rarity_txt = "%s · %s" % [CardView.rarity_name_vi(tier_h), CcIcons.role_combat_title_vi(role_badge_key)]
		rarity_col = CardView.border_for_rarity(tier_h).lightened(0.25)
		var org_meta: Dictionary = GameData.traits_origins.get(origin_badge_key, {}) as Dictionary
		var role_meta: Dictionary = GameData.traits_roles.get(role_badge_key, {}) as Dictionary
		var sk_cd: String = str(h.get("skillCooldown", 8))
		desc_txt = "Tuyệt kỹ [%s · Hồi %ss]: %s" % [str(h.get("ability", "")), sk_cd, str(h.get("description", ""))]
		var hp_base: float = float(h.get("hp", 100))
		var atk_base: float = float(h.get("attack", 20))
		var hp_cur: int = int(round(hp_base * lv_mult))
		var hp_nxt: int = maxi(hp_cur + 1, int(round(hp_base * next_mult)))
		var atk_cur: int = int(round(atk_base * lv_mult))
		var atk_nxt: int = maxi(atk_cur + 1, int(round(atk_base * next_mult)))
		var gp_cfg: Dictionary = (GameData.call("gameplay") as Dictionary) if (GameData != null and GameData.has_method("gameplay")) else ((GameData.content.get("gameplay", {}) as Dictionary) if GameData != null else {})
		var stars_cfg: Dictionary = (gp_cfg.get("arena", {}) as Dictionary).get("stars", {}) as Dictionary
		var hp_stars: Array = stars_cfg.get("health", [1.0, 1.8, 3.24]) as Array
		var atk_stars: Array = stars_cfg.get("attack", [1.0, 1.8, 3.24]) as Array
		var hp_m2: float = float(hp_stars[1]) if hp_stars.size() > 1 else 1.8
		var hp_m3: float = float(hp_stars[2]) if hp_stars.size() > 2 else 3.24
		var atk_m2: float = float(atk_stars[1]) if atk_stars.size() > 1 else 1.8
		var atk_m3: float = float(atk_stars[2]) if atk_stars.size() > 2 else 3.24
		var hp_2s: int = int(round(float(hp_cur) * hp_m2))
		var hp_3s: int = int(round(float(hp_cur) * hp_m3))
		var atk_2s: int = int(round(float(atk_cur) * atk_m2))
		var atk_3s: int = int(round(float(atk_cur) * atk_m3))
		stat_rows = [
			{ "group": "stat", "icon": "sword", "label": "Sát thương đòn đánh", "value": "%d  (Rèn → %d  ▲+%d)" % [atk_cur, atk_nxt, atk_nxt - atk_cur], "highlight": true },
			{ "group": "stat", "icon": "heart", "label": "Sinh lực tối đa", "value": "%d  (Rèn → %d  ▲+%d)" % [hp_cur, hp_nxt, hp_nxt - hp_cur], "highlight": true },
			{ "group": "role", "icon": role_badge_key, "label": "Vai trò & Tầm đánh", "value": "%s (%s)" % [CcIcons.role_combat_title_vi(role_badge_key).split(" · ")[0], ("Cận chiến" if float(h.get("range", 1.2)) <= 2.0 else ("%sm" % str(h.get("range", 4.0))))] },
			{ "group": "stat", "icon": "boot", "label": "Tốc độ & Hồi kỹ năng", "value": "%s m/s · Kỹ năng %ss" % [str(h.get("speed", 2.0)), sk_cd] },
			{ "group": "stat", "icon": "star", "label": "Hợp thể 2★ / 3★", "value": "%d/%d Máu · %d/%d Công" % [hp_2s, hp_3s, atk_2s, atk_3s] },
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

	top_hb.add_child(ThemeFactory.make_close_button(hide_modal, Vector2(40.0, 40.0)))

	# Body Split: Large Hero Card (left) + 6 Beveled Stat Rows (right)
	var mid_hb: HBoxContainer = HBoxContainer.new()
	mid_hb.add_theme_constant_override("separation", 18)
	_content_vb.add_child(mid_hb)

	var left_vb: VBoxContainer = VBoxContainer.new()
	left_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	left_vb.add_theme_constant_override("separation", 8)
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
	if not is_sp and Session != null:
		var owned_shards: int = Session.get_card_copies(card_id)
		var shard_pill: PanelContainer = PanelContainer.new()
		shard_pill.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#1A1330E8"), Color("#FACC15")))
		left_vb.add_child(shard_pill)
		var shard_lbl: Label = Label.new()
		shard_lbl.text = "Mảnh sở hữu: %d" % owned_shards
		shard_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		shard_lbl.add_theme_font_size_override("font_size", 13)
		shard_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
		shard_pill.add_child(shard_lbl)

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
		sv.add_theme_font_size_override("font_size", 15)
		sv.add_theme_color_override("font_color", Color("#86EFAC") if bool(s_row.get("highlight", false)) else Color("#FFFFFF"))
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
	xp_val.text = "+%d XP" % xp_reward
	xp_val.add_theme_font_size_override("font_size", 20)
	xp_row.add_child(xp_val)

	var forge_cost: int = cost * cost_per_mana + (cur_lv - 1) * cost_per_lv
	var at_max_lv: bool = cur_lv >= max_lv
	var can_afford_forge: bool = (not at_max_lv) and (Session == null or int(Session.save_data.get("gold", 7320)) >= forge_cost)
	var forge_txt: String = ("ĐÃ ĐẠT CẤP TỐI ĐA (%d)" % max_lv) if at_max_lv else ("⚒ RÈN CẤP %d → %d\n%d VÀNG" % [cur_lv, cur_lv + 1, forge_cost])
	var forge_btn: CcBevelButton = CcBevelButton.new(forge_txt, "green" if can_afford_forge else "silver", 12.0)
	forge_btn.disabled = at_max_lv
	if can_afford_forge:
		forge_btn.set_sparkle(true)
		forge_btn.set_sheen(true)
	forge_btn.custom_minimum_size = Vector2(226.0, 56.0)
	forge_btn.add_theme_font_size_override("font_size", 15)
	forge_btn.pressed.connect(func() -> void:
		if not at_max_lv and Session != null and Session.forge_card(card_id, forge_cost, xp_reward):
			var nlv: int = Session.get_card_level(card_id)
			var card_center: Vector2 = big_card.global_position + big_card.size * 0.5
			show_for(card_id)
			play_forge_ceremony(card_id, nlv, card_center)
		else:
			if AudioBus != null:
				AudioBus.play_sfx("res://assets/audio/sfx/ui_error.wav", 0.02, -4.0)
			UiFx.shake_control(forge_btn, 6.0, 0.22)
			forge_btn.text = "KHÔNG ĐỦ VÀNG"
			forge_btn.set_sparkle(false)
			forge_btn.configure("silver")
	)
	footer_hb.add_child(forge_btn)

	visible = true
	_dialog.pivot_offset = _dialog.custom_minimum_size * 0.5
	_dialog.scale = Vector2(0.86, 0.86)
	var tw: Tween = create_tween()
	tw.tween_property(_dialog, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_forge_ceremony(card_id: String, new_lv: int, impact_pos: Vector2 = Vector2.ZERO) -> void:
	if _fx_layer == null:
		return
	for ch: Node in _fx_layer.get_children():
		ch.queue_free()
	var center: Vector2 = impact_pos if impact_pos.length() > 10.0 else (get_viewport_rect().size * 0.5 + Vector2(-185.0, 6.0))
	if AudioBus != null:
		AudioBus.duck_bgm(-7.0, 0.45)
		AudioBus.play_archetype_sfx("anvil_strike", 0.04, -2.0)
		AudioBus.play_archetype_sfx("hero_ascend", 0.02, -3.5)

	UiFx.shake_control(_dialog, 10.5, 0.34)
	UiFx.spawn_shockwave_sparks(_fx_layer, center, Color("#FACC15"), 22)
	UiFx.spawn_currency_burst(_fx_layer, center + Vector2(180.0, 180.0), header_ref, 0, 0, 4)

	# Animated 3D Golden Blacksmith Hammer Swing + Royal Ascension Ribbon!
	var hammer_ctrl: Control = Control.new()
	hammer_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hammer_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_layer.add_child(hammer_ctrl)

	var is_qa: bool = (QA != null and QA.active)
	var h_prog: Array[float] = [0.32 if is_qa else 0.0]
	var h_name: String = str(GameData.arena_spell(card_id).get("name", card_id)) if DrawDeck.is_spell_id(card_id) else str(GameData.get_hero(card_id).get("name", card_id))
	hammer_ctrl.draw.connect(func() -> void:
		var u: float = clampf(h_prog[0], 0.0, 1.0)
		var fade: float = 1.0 if is_qa else (1.0 - maxf(0.0, (u - 0.68) / 0.32))
		# Golden starlight aura behind forged card
		hammer_ctrl.draw_circle(center, 118.0 * (0.85 + 0.15 * sin(u * PI)), Color(1.0, 0.85, 0.22, 0.24 * fade))
		# Swinging 3D Blacksmith War-Hammer striking the card corner
		var swing_a: float = lerpf(-1.05, 0.22, clampf(u / 0.32, 0.0, 1.0)) if u <= 0.32 else lerpf(0.22, -0.15, clampf((u - 0.32) / 0.35, 0.0, 1.0))
		var hpiv: Vector2 = center + Vector2(104.0, 62.0)
		var dir_h: Vector2 = Vector2(cos(swing_a - PI * 0.72), sin(swing_a - PI * 0.72))
		var nrm_h: Vector2 = Vector2(-dir_h.y, dir_h.x)
		var head_c: Vector2 = hpiv + dir_h * 74.0
		# Oak war-hammer handle with pommel cap & specular highlight
		hammer_ctrl.draw_line(hpiv - dir_h * 8.0, head_c + dir_h * 14.0, Color(0.04, 0.03, 0.06, fade), 12.0, true)
		hammer_ctrl.draw_line(hpiv - dir_h * 6.0, head_c + dir_h * 12.0, Color(0.47, 0.21, 0.06, fade), 8.0, true)
		hammer_ctrl.draw_line(hpiv + nrm_h * 1.5, head_c + nrm_h * 1.5, Color(0.85, 0.56, 0.24, 0.65 * fade), 2.5, true)
		hammer_ctrl.draw_circle(hpiv - dir_h * 8.0, 6.5, Color(0.92, 0.70, 0.16, fade))
		hammer_ctrl.draw_arc(hpiv - dir_h * 8.0, 6.5, 0.0, TAU, 12, Color(0.04, 0.03, 0.06, fade), 1.8)
		# Beveled forged steel & gold war-hammer head silhouette
		var h_pts: PackedVector2Array = PackedVector2Array([
			head_c - dir_h * 15.0 - nrm_h * 26.0,
			head_c + dir_h * 12.0 - nrm_h * 30.0,
			head_c + dir_h * 17.0 - nrm_h * 22.0,
			head_c + dir_h * 17.0 + nrm_h * 22.0,
			head_c + dir_h * 12.0 + nrm_h * 30.0,
			head_c - dir_h * 15.0 + nrm_h * 26.0,
		])
		CcDraw.draw_grad_poly(hammer_ctrl, h_pts, Color(0.96, 0.98, 1.0, fade), Color(0.39, 0.45, 0.55, fade))
		var h_band: PackedVector2Array = PackedVector2Array([
			head_c - dir_h * 15.0 - nrm_h * 8.0,
			head_c + dir_h * 17.0 - nrm_h * 8.0,
			head_c + dir_h * 17.0 + nrm_h * 8.0,
			head_c - dir_h * 15.0 + nrm_h * 8.0,
		])
		CcDraw.draw_grad_poly(hammer_ctrl, h_band, Color(1.0, 0.96, 0.68, fade), Color(0.85, 0.52, 0.06, fade))
		hammer_ctrl.draw_polyline(CcDraw.close_polyline(h_pts), Color(0.04, 0.03, 0.06, fade), 2.4, true)

		# Ascension Ribbon Banner positioned cleanly above modal top border!
		var vp_c: Vector2 = hammer_ctrl.size * 0.5
		var ban_y: float = maxf(24.0, vp_c.y - 312.0)
		var ban_r: Rect2 = Rect2(Vector2(vp_c.x - 245.0, ban_y), Vector2(490.0, 44.0))
		CcDraw.draw_beveled_octagon(
			hammer_ctrl,
			ban_r,
			10.0,
			Color(0.85, 0.55, 0.06, fade),
			Color(1.0, 0.96, 0.68, fade),
			Color(0.47, 0.21, 0.05, fade),
			Color(1.0, 0.92, 0.35, fade),
			2.6,
		)
		var f: Font = ThemeFactory.font_bold()
		if f != null:
			var growth_pct: int = int(round(float(Session.get_forge_config().get("levelStatGrowth", 0.05) if Session != null else 0.05) * 100.0))
			var btxt: String = "⚒ THĂNG CẤP RÈN: %s CẤP %d! (+%d%% SỨC MẠNH)" % [h_name.to_upper(), new_lv, growth_pct]
			hammer_ctrl.draw_string_outline(f, Vector2(ban_r.position.x, ban_r.position.y + 29.0), btxt, HORIZONTAL_ALIGNMENT_CENTER, ban_r.size.x, 16, 5, Color(0.04, 0.03, 0.06, fade))
			hammer_ctrl.draw_string(f, Vector2(ban_r.position.x, ban_r.position.y + 29.0), btxt, HORIZONTAL_ALIGNMENT_CENTER, ban_r.size.x, 16, Color(1.0, 1.0, 1.0, fade))
	)

	if is_qa:
		hammer_ctrl.queue_redraw()
	else:
		var htw: Tween = hammer_ctrl.create_tween()
		htw.tween_method(func(v: float) -> void:
			h_prog[0] = v
			hammer_ctrl.queue_redraw()
		, h_prog[0], 1.0, 1.15)
		htw.tween_callback(hammer_ctrl.queue_free)


static func _fmt_num(v: float) -> String:
	if absf(v - round(v)) < 0.05:
		return str(int(round(v)))
	return "%.1f" % v


static func _build_spell_effect_row(sp: Dictionary) -> Dictionary:
	var gp: Dictionary = GameData.content.get("gameplay", {}) as Dictionary
	var arena_cfg: Dictionary = gp.get("arena", {}) as Dictionary
	var struct_pct: int = int(round(float(arena_cfg.get("spellStructureMultiplier", 0.35)) * 100.0))
	var sp_dur: float = float(sp.get("duration", 0.0))
	var effects: Array = sp.get("effects", []) as Array

	var dmg_amt: int = 0
	var push_m: float = 0.0
	var cc_txt: String = ""
	var heal_amt: int = 0
	var heal_pct: int = 0
	var sh_amt: int = 0
	var sh_pct: int = 0
	var sh_cap_pct: int = 0
	var wk_pct: int = 0
	var hs_pct: int = 0
	var eff_dur: float = 0.0

	for e_var: Variant in effects:
		if not (e_var is Dictionary):
			continue
		var eff: Dictionary = e_var as Dictionary
		var kind: String = str(eff.get("kind", ""))
		match kind:
			"damage":
				dmg_amt = int(round(float(eff.get("amount", 0))))
			"push":
				push_m = float(eff.get("amount", 0.0))
			"stun":
				cc_txt = "Choáng %ss" % _fmt_num(float(eff.get("duration", 0.0)))
			"freeze":
				cc_txt = "Đóng băng %ss" % _fmt_num(float(eff.get("duration", 0.0)))
			"heal":
				heal_amt = int(round(float(eff.get("amount", 0))))
				heal_pct = int(round(float(eff.get("percentMaxHp", 0.0)) * 100.0))
			"shield":
				sh_amt = int(round(float(eff.get("amount", 0))))
				sh_pct = int(round(float(eff.get("percentMaxHp", 0.0)) * 100.0))
				sh_cap_pct = int(round(float(eff.get("capPercentMaxHp", 0.0)) * 100.0))
			"weaken":
				wk_pct = int(round((1.0 - float(eff.get("amount", 1.0))) * 100.0))
				eff_dur = float(eff.get("duration", 0.0))
			"haste":
				hs_pct = int(round((float(eff.get("amount", 1.0)) - 1.0) * 100.0))
				eff_dur = float(eff.get("duration", 0.0))

	if heal_amt > 0 or heal_pct > 0:
		var v_heal: String = ("%d + %d%% HP tối đa" % [heal_amt, heal_pct]) if heal_pct > 0 else ("%d HP" % heal_amt)
		return { "group": "stat", "icon": "heart", "label": "Hồi phục vùng", "value": v_heal, "highlight": true }
	if sh_amt > 0 or sh_pct > 0:
		var v_sh: String = ("%d + %d%% HP tối đa" % [sh_amt, sh_pct]) if sh_pct > 0 else ("%d Lá chắn" % sh_amt)
		if sh_cap_pct > 0:
			v_sh += " (tối đa %d%%)" % sh_cap_pct
		return { "group": "stat", "icon": "star", "label": "Lá chắn Aether", "value": v_sh, "highlight": true }
	if wk_pct > 0:
		return { "group": "stat", "icon": "sword", "label": "Suy yếu địch", "value": "-%d%% sát thương · %ss" % [wk_pct, _fmt_num(eff_dur)], "highlight": true }
	if hs_pct > 0:
		return { "group": "stat", "icon": "boot", "label": "Gia tốc đồng minh", "value": "+%d%% tốc đi & đánh · %ss" % [hs_pct, _fmt_num(eff_dur)], "highlight": true }
	if sp_dur > 0.0:
		return { "group": "stat", "icon": "sword", "label": "Sát thương đốt vùng", "value": "%d/s × %ss · %d%% trụ/lõi" % [dmg_amt, _fmt_num(sp_dur), struct_pct], "highlight": true }

	var parts: Array[String] = []
	if dmg_amt > 0:
		parts.append("%d sát thương" % dmg_amt)
	if dmg_amt >= 200:
		parts.append("%d%% trụ/lõi" % struct_pct)
	if push_m > 0.0:
		parts.append("Đẩy %sm" % _fmt_num(push_m))
	if cc_txt != "":
		parts.append(cc_txt)
	return {
		"group": "stat",
		"icon": "sword",
		"label": "Hiệu ứng phép",
		"value": " · ".join(parts) if not parts.is_empty() else str(sp.get("description", "")),
		"highlight": true,
	}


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
