class_name CardTooltip
extends Control
## Castle Crush "Storm Elemental"-style Royal Violet Card Detail & Stat Inspector Modal
## with 3D Card Flip, Tactical Lore & 1★-2★-3★ Star-Scaling Back Plaque, and Prev/Next Swipe Cycling.

signal card_forged(card_id: String, new_level: int)

var header_ref: CcHeaderBar = null
var allow_forge: bool = true
var current_card_id: String = ""
var is_showing_back: bool = false
var big_card: CardView = null
var back_plaque: Control = null
var flip_btn: CcBevelButton = null
var prev_btn: CcBevelButton = null
var next_btn: CcBevelButton = null
var close_btn: CcBevelButton = null
var forge_btn: CcBevelButton = null
var dismiss_btn: CcBevelButton = null

var _touch_scale: float = 1.0

var _backdrop: ColorRect
var _outer_hb: HBoxContainer
var _dialog: PanelContainer
var _content_vb: VBoxContainer
var _fx_layer: Control
var _live_deck: Array[String] = []
var _has_live_deck: bool = false
var _collection_ids: Array[String] = []
var _flipping: bool = false

var _dlg_swiping: bool = false
var _dlg_swipe_start: Vector2 = Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	if z_index == 0:
		z_index = 90
	mouse_filter = Control.MOUSE_FILTER_STOP
	_touch_scale = _get_touch_scale()
	var nav_sz: float = maxf(46.0, roundf(46.0 * _touch_scale))

	_backdrop = ColorRect.new()
	_backdrop.color = Color(0.04, 0.03, 0.08, 0.74)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.gui_input.connect(_on_backdrop_gui_input)
	add_child(_backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_outer_hb = HBoxContainer.new()
	_outer_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_outer_hb.add_theme_constant_override("separation", 12)
	_outer_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_outer_hb)

	prev_btn = CcBevelButton.new("‹", "stone", 10.0)
	prev_btn.custom_minimum_size = Vector2(nav_sz, nav_sz)
	prev_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prev_btn.add_theme_font_size_override("font_size", 26)
	prev_btn.pressed.connect(func() -> void: navigate_relative(-1))
	_outer_hb.add_child(prev_btn)

	_dialog = PanelContainer.new()
	_dialog.custom_minimum_size = Vector2(656.0, 548.0)
	_dialog.mouse_filter = Control.MOUSE_FILTER_PASS
	_dialog.add_theme_stylebox_override("panel", ThemeFactory.violet_modal_style())
	_dialog.gui_input.connect(_on_dialog_gui_input)
	_outer_hb.add_child(_dialog)

	_content_vb = VBoxContainer.new()
	_content_vb.mouse_filter = Control.MOUSE_FILTER_PASS
	_content_vb.add_theme_constant_override("separation", 8)
	_dialog.add_child(_content_vb)

	next_btn = CcBevelButton.new("›", "stone", 10.0)
	next_btn.custom_minimum_size = Vector2(nav_sz, nav_sz)
	next_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	next_btn.add_theme_font_size_override("font_size", 26)
	next_btn.pressed.connect(func() -> void: navigate_relative(1))
	_outer_hb.add_child(next_btn)

	_fx_layer = Control.new()
	_fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_layer.z_index = 96
	add_child(_fx_layer)


func hide_modal() -> void:
	_flipping = false
	_dlg_swiping = false
	visible = false


func hide_tooltip() -> void:
	hide_modal()


func _on_backdrop_gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb: InputEventMouseButton = ev as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			hide_modal()
	elif ev is InputEventScreenTouch:
		var st: InputEventScreenTouch = ev as InputEventScreenTouch
		if st.pressed:
			hide_modal()


func _on_dialog_gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb: InputEventMouseButton = ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dlg_swiping = true
				_dlg_swipe_start = mb.global_position
			elif _dlg_swiping:
				_dlg_swiping = false
				_try_dialog_horizontal_swipe(mb.global_position - _dlg_swipe_start)
	elif ev is InputEventScreenTouch:
		var st: InputEventScreenTouch = ev as InputEventScreenTouch
		if st.pressed:
			_dlg_swiping = true
			_dlg_swipe_start = st.position
		elif _dlg_swiping:
			_dlg_swiping = false
			_try_dialog_horizontal_swipe(st.position - _dlg_swipe_start)


func _try_dialog_horizontal_swipe(delta_pos: Vector2) -> void:
	if _collection_ids.size() <= 1:
		return
	if absf(delta_pos.x) > 42.0 and absf(delta_pos.x) > absf(delta_pos.y) * 1.3:
		navigate_relative(1 if delta_pos.x < 0.0 else -1)


func show_for(
	card_id: String,
	p_arg2: Variant = null,
	p_arg3: Variant = null,
	p_arg4: Variant = null,
) -> void:
	var live_src: Variant = null
	var col_src: Variant = null
	if p_arg2 is Array:
		live_src = p_arg2
		col_src = p_arg3
	elif p_arg2 is Rect2:
		live_src = p_arg3
		col_src = p_arg4
	else:
		live_src = null
		col_src = p_arg3

	if live_src is Array:
		_live_deck.clear()
		for item_v: Variant in (live_src as Array):
			_live_deck.append(str(item_v))
		_has_live_deck = true
	else:
		_live_deck.clear()
		_has_live_deck = false

	if col_src is Array and not (col_src as Array).is_empty():
		_collection_ids.clear()
		for cid_v: Variant in (col_src as Array):
			var s_id: String = str(cid_v)
			if s_id != "" and not _collection_ids.has(s_id):
				_collection_ids.append(s_id)
	else:
		_collection_ids = _build_default_collection_ids()

	if card_id != "" and not _collection_ids.has(card_id):
		_collection_ids.append(card_id)

	var was_open: bool = visible
	var force_back: bool = (QA != null and QA.active and QA.scenario == "card-detail-back")
	_render_card(card_id, 1.0, force_back, not was_open)


func navigate_relative(step: int) -> void:
	if _collection_ids.size() <= 1 or step == 0:
		return
	var cur_idx: int = _collection_ids.find(current_card_id)
	if cur_idx < 0:
		cur_idx = 0
	var count: int = _collection_ids.size()
	var next_idx: int = ((cur_idx + step) % count + count) % count
	var next_id: String = _collection_ids[next_idx]
	var dir_f: float = 1.0 if step > 0 else -1.0
	_render_card(next_id, dir_f, false, false)


func toggle_card_back(immediate: bool = false, axis_val: float = 0.0, flip_dir: float = 1.0) -> void:
	if big_card == null or not is_instance_valid(big_card):
		return
	if _flipping and not immediate:
		return
	var target_back: bool = not is_showing_back
	var is_qa: bool = (QA != null and QA.active)
	if immediate or is_qa:
		_flipping = false
		_apply_face_state(target_back)
		big_card.reset_flip_3d()
		return

	_flipping = true
	var edge_sc: Vector2 = Vector2(1.0, 0.04) if axis_val > 0.5 else Vector2(0.04, 1.0)
	if not target_back and back_plaque != null and is_instance_valid(back_plaque):
		back_plaque.pivot_offset = Vector2(91.0, 118.0)
		var fold_tw: Tween = back_plaque.create_tween()
		fold_tw.tween_property(back_plaque, "scale", edge_sc, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)

	var mid_done: Array[bool] = [false]
	UiFx.play_card_flip_3d(big_card, {
		"from": 1.0,
		"to": 1.0,
		"duration": 0.28,
		"dir": flip_dir,
		"axis": axis_val,
		"fx_layer": _fx_layer,
		"on_midpoint": func() -> void:
			mid_done[0] = true
			_apply_face_state(target_back)
			if target_back and back_plaque != null and is_instance_valid(back_plaque):
				back_plaque.pivot_offset = Vector2(91.0, 118.0)
				back_plaque.scale = edge_sc
				var unfold_tw: Tween = back_plaque.create_tween()
				unfold_tw.tween_property(back_plaque, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT),
		"on_done": func() -> void:
			if not mid_done[0]:
				_apply_face_state(target_back)
			if back_plaque != null and is_instance_valid(back_plaque):
				back_plaque.scale = Vector2.ONE
			_flipping = false,
	})


func _apply_face_state(show_back: bool) -> void:
	is_showing_back = show_back
	if back_plaque != null and is_instance_valid(back_plaque):
		back_plaque.visible = show_back
		back_plaque.scale = Vector2.ONE
	if big_card != null and is_instance_valid(big_card):
		big_card.enable_touch_tilt = not show_back
		big_card.modulate.a = 0.0 if show_back else 1.0
	if flip_btn != null and is_instance_valid(flip_btn):
		if show_back:
			flip_btn.text = "↻ LẬT VỀ MẶT TRƯỚC"
			flip_btn.configure("amber")
		else:
			flip_btn.text = "↻ LẬT XEM CỐT TRUYỆN & SAO"
			flip_btn.configure("blue")
		flip_btn.queue_redraw()


func _render_card(card_id: String, nav_dir: float, start_on_back: bool, play_modal_pop: bool) -> void:
	current_card_id = card_id
	_flipping = false
	for ch: Node in _content_vb.get_children():
		ch.queue_free()

	var can_nav: bool = _collection_ids.size() > 1
	if prev_btn != null:
		prev_btn.disabled = not can_nav
		prev_btn.modulate.a = 1.0 if can_nav else 0.45
		prev_btn.queue_redraw()
	if next_btn != null:
		next_btn.disabled = not can_nav
		next_btn.modulate.a = 1.0 if can_nav else 0.45
		next_btn.queue_redraw()

	var touch_scale: float = _get_touch_scale()
	_touch_scale = touch_scale
	var nav_sz: float = maxf(46.0, roundf(46.0 * touch_scale))
	if prev_btn != null:
		prev_btn.custom_minimum_size = Vector2(nav_sz, nav_sz)
	if next_btn != null:
		next_btn.custom_minimum_size = Vector2(nav_sz, nav_sz)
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

	var gp_cfg: Dictionary = (GameData.call("gameplay") as Dictionary) if (GameData != null and GameData.has_method("gameplay")) else ((GameData.content.get("gameplay", {}) as Dictionary) if GameData != null else {})
	var arena_cfg: Dictionary = gp_cfg.get("arena", {}) as Dictionary

	var lore_data: Dictionary = {}

	if is_sp:
		var sp: Dictionary = GameData.arena_spell(card_id) if GameData != null else {}
		cost = int(sp.get("cost", 3))
		xp_reward = cost * xp_per_mana
		var sp_name: String = str(sp.get("name", card_id))
		title_txt = "Cấp %d · %s" % [cur_lv, sp_name]
		var tier_s: int = CardView.rarity_for_cost(cost)
		rarity_txt = "%s · Phép Chiến Thuật (Arena v2)" % CardView.rarity_name_vi(tier_s)
		rarity_col = CardView.border_for_rarity(tier_s).lightened(0.25)
		desc_txt = str(sp.get("description", ""))
		var eff_row: Dictionary = _build_spell_effect_row(sp)
		var struct_pct_sp: int = int(round(float(arena_cfg.get("spellStructureMultiplier", 0.35)) * 100.0))
		stat_rows = [
			eff_row,
			{ "group": "stat", "icon": "mana", "label": "Năng lượng tiêu hao", "value": "%s Mana" % str(cost) },
			{ "group": "stat", "icon": "bow", "label": "Bán kính & Mục tiêu", "value": "%s m · %s" % [str(sp.get("radius", 2.5)), ("Đồng minh" if str(sp.get("target", "enemy")) == "ally" else "Kẻ địch")] },
			{ "group": "stat", "icon": "cooldown", "label": "Hồi chiêu phép", "value": "%s giây" % str(sp.get("cooldown", 8)) },
			{ "group": "stat", "icon": "star", "label": "Tinh thông Lò Rèn", "value": ("Cấp %d (Tối đa)" % cur_lv) if cur_lv >= max_lv else ("Cấp %d → Cấp %d (+%d XP)" % [cur_lv, cur_lv + 1, xp_reward]) },
		]
		lore_data = {
			"is_spell": true,
			"name": sp_name,
			"epithet": "Cổ Ngữ Đấu Trường",
			"lore": _build_spell_lore(card_id, sp),
			"rows_header": "✦ THÔNG SỐ CHIẾN THUẬT",
			"rows": [
				{ "tag": "VÙNG", "val": "Bán kính %sm · %s" % [str(sp.get("radius", 2.5)), ("Hỗ trợ" if str(sp.get("target", "enemy")) == "ally" else "Công phá")], "col": Color("#E2E8F0") },
				{ "tag": "TRỤ", "val": "%d%% sát thương Trụ/Lõi" % struct_pct_sp, "col": Color("#7DD3FC") },
				{ "tag": "RÈN", "val": "Cấp %d/%d · Hồi %ss" % [cur_lv, max_lv, str(sp.get("cooldown", 8))], "col": Color("#FDE047") },
			],
			"footer": "Tối đa %d bản phép trong bộ bài" % maxi(1, int(arena_cfg.get("spellCopies", 1))),
		}
	else:
		var h: Dictionary = GameData.get_hero(card_id) if GameData != null else {}
		cost = int(h.get("cost", 3))
		xp_reward = cost * xp_per_mana
		var h_name: String = str(h.get("name", card_id))
		title_txt = "Cấp %d · %s" % [cur_lv, h_name]
		var tier_h: int = CardView.rarity_for_cost(cost)
		role_badge_key = str(h.get("role", "vanguard"))
		origin_badge_key = str(h.get("origin", "dawn"))
		rarity_txt = "%s · %s" % [CardView.rarity_name_vi(tier_h), CcIcons.role_combat_title_vi(role_badge_key)]
		rarity_col = CardView.border_for_rarity(tier_h).lightened(0.25)
		var org_meta: Dictionary = (GameData.traits_origins.get(origin_badge_key, {}) as Dictionary) if GameData != null else {}
		var role_meta: Dictionary = (GameData.traits_roles.get(role_badge_key, {}) as Dictionary) if GameData != null else {}
		var sk_cd: String = str(h.get("skillCooldown", 8))
		desc_txt = "Tuyệt kỹ [%s · Hồi %ss]: %s" % [str(h.get("ability", "")), sk_cd, str(h.get("description", ""))]
		var hp_base: float = float(h.get("hp", 100))
		var atk_base: float = float(h.get("attack", 20))
		var hp_cur: int = int(round(hp_base * lv_mult))
		var hp_nxt: int = maxi(hp_cur + 1, int(round(hp_base * next_mult)))
		var atk_cur: int = int(round(atk_base * lv_mult))
		var atk_nxt: int = maxi(atk_cur + 1, int(round(atk_base * next_mult)))
		var stars_cfg: Dictionary = arena_cfg.get("stars", {}) as Dictionary
		var hp_stars: Array = stars_cfg.get("health", [1.0, 1.8, 3.24]) as Array
		var atk_stars: Array = stars_cfg.get("attack", [1.0, 1.8, 3.24]) as Array
		var ab_stars: Array = stars_cfg.get("ability", [1.0, 1.5, 2.25]) as Array
		var hp_m2: float = float(hp_stars[1]) if hp_stars.size() > 1 else 1.8
		var hp_m3: float = float(hp_stars[2]) if hp_stars.size() > 2 else 3.24
		var atk_m2: float = float(atk_stars[1]) if atk_stars.size() > 1 else 1.8
		var atk_m3: float = float(atk_stars[2]) if atk_stars.size() > 2 else 3.24
		var ab_m2: float = float(ab_stars[1]) if ab_stars.size() > 1 else 1.5
		var ab_m3: float = float(ab_stars[2]) if ab_stars.size() > 2 else 2.25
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
		var epithet_s: String = str(h.get("title", "")).strip_edges()
		if epithet_s == "":
			epithet_s = "%s · %s" % [str(org_meta.get("name", origin_badge_key)), str(role_meta.get("name", role_badge_key))]
		lore_data = {
			"is_spell": false,
			"name": h_name,
			"epithet": epithet_s,
			"lore": _build_hero_lore(h, org_meta, role_meta),
			"rows_header": "★ THĂNG SAO HỢP THỂ",
			"rows": [
				{ "tag": "1★", "val": "❤ %d   ⚔ %d" % [hp_cur, atk_cur], "col": Color("#E2E8F0") },
				{ "tag": "2★", "val": "❤ %d   ⚔ %d" % [hp_2s, atk_2s], "col": Color("#7DD3FC") },
				{ "tag": "3★", "val": "❤ %d   ⚔ %d" % [hp_3s, atk_3s], "col": Color("#FDE047") },
			],
			"footer": "Kỹ năng: ×1.0 / ×%s / ×%s" % [_fmt_num(ab_m2), _fmt_num(ab_m3)],
		}

	# Header Row: Centered Title + 46x46 Close X button
	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.mouse_filter = Control.MOUSE_FILTER_PASS
	_content_vb.add_child(top_hb)

	var spacer_l: Control = Control.new()
	spacer_l.custom_minimum_size = Vector2(46.0, 0.0)
	spacer_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hb.add_child(spacer_l)

	var title_vb: VBoxContainer = VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_vb.add_theme_constant_override("separation", 1)
	top_hb.add_child(title_vb)

	var t_lbl: Label = Label.new()
	t_lbl.text = title_txt
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_lbl.add_theme_font_size_override("font_size", 23)
	title_vb.add_child(t_lbl)

	var r_lbl: Label = Label.new()
	r_lbl.text = rarity_txt
	r_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_lbl.add_theme_font_size_override("font_size", 16)
	r_lbl.add_theme_color_override("font_color", rarity_col)
	title_vb.add_child(r_lbl)

	var close_sz: float = maxf(46.0, roundf(46.0 * _touch_scale))
	close_btn = ThemeFactory.make_close_button(hide_tooltip, Vector2(close_sz, close_sz))
	top_hb.add_child(close_btn)

	# Body Split: Interactive 3D Flip-able Hero/Spell Card (left) + Beveled Stat Rows (right)
	var mid_hb: HBoxContainer = HBoxContainer.new()
	mid_hb.mouse_filter = Control.MOUSE_FILTER_PASS
	mid_hb.add_theme_constant_override("separation", 16)
	_content_vb.add_child(mid_hb)

	var left_vb: VBoxContainer = VBoxContainer.new()
	left_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	left_vb.mouse_filter = Control.MOUSE_FILTER_PASS
	left_vb.add_theme_constant_override("separation", 6)
	mid_hb.add_child(left_vb)

	var card_center_hb: HBoxContainer = HBoxContainer.new()
	card_center_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	card_center_hb.mouse_filter = Control.MOUSE_FILTER_PASS
	left_vb.add_child(card_center_hb)

	var card_stage: Control = Control.new()
	card_stage.custom_minimum_size = Vector2(182.0, 236.0)
	card_stage.mouse_filter = Control.MOUSE_FILTER_PASS
	card_center_hb.add_child(card_stage)

	big_card = CardView.new()
	card_stage.add_child(big_card)
	big_card.setup(card_id, -1, false, Vector2(182.0, 236.0), true)
	big_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	big_card.set_showcase_foil(true)
	big_card.set_interactive(true)
	big_card.swipe_axes_mask = Vector2.ONE

	var deck_copies: int = _count_equipped_copies(card_id)
	var max_copies: int = maxi(1, int(arena_cfg.get("spellCopies", 1)) if is_sp else int(arena_cfg.get("heroCopies", 3)))
	if deck_copies > 0 or cur_lv > 1:
		big_card.set_marker("equipped:%d/%d:%d" % [deck_copies, max_copies, cur_lv])
	else:
		big_card.set_marker("")

	back_plaque = _build_lore_back_plaque(lore_data)
	card_stage.add_child(back_plaque)

	big_card.tapped.connect(func(_cv: CardView) -> void:
		toggle_card_back()
	)
	big_card.swiped.connect(_on_big_card_swiped)

	var flip_h: float = maxf(44.0, roundf(44.0 * touch_scale))
	flip_btn = CcBevelButton.new("↻ LẬT XEM CỐT TRUYỆN & SAO", "blue", 10.0)
	flip_btn.custom_minimum_size = Vector2(206.0, flip_h)
	flip_btn.add_theme_font_size_override("font_size", 12)
	flip_btn.pressed.connect(func() -> void: toggle_card_back())
	left_vb.add_child(flip_btn)

	if not is_sp and Session != null:
		var owned_shards: int = Session.get_card_copies(card_id)
		var shard_pill: PanelContainer = PanelContainer.new()
		shard_pill.mouse_filter = Control.MOUSE_FILTER_PASS
		shard_pill.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#1A1330E8"), Color("#FACC15")))
		left_vb.add_child(shard_pill)
		var shard_lbl: Label = Label.new()
		shard_lbl.text = "Mảnh sở hữu: %d" % owned_shards
		shard_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		shard_lbl.add_theme_font_size_override("font_size", 12)
		shard_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
		shard_pill.add_child(shard_lbl)

	var stats_vb: VBoxContainer = VBoxContainer.new()
	stats_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	stats_vb.mouse_filter = Control.MOUSE_FILTER_PASS
	stats_vb.add_theme_constant_override("separation", 5)
	mid_hb.add_child(stats_vb)

	for s_row: Dictionary in stat_rows:
		var rp: PanelContainer = PanelContainer.new()
		rp.mouse_filter = Control.MOUSE_FILTER_PASS
		rp.add_theme_stylebox_override("panel", ThemeFactory.stat_row_style())
		stats_vb.add_child(rp)

		var rhb: HBoxContainer = HBoxContainer.new()
		rhb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rhb.add_theme_constant_override("separation", 10)
		rp.add_child(rhb)

		var ic: Control = CcIcons.make_control(str(s_row.get("group", "stat")), str(s_row["icon"]), Vector2(28.0, 28.0), true)
		rhb.add_child(ic)

		var rvb: VBoxContainer = VBoxContainer.new()
		rvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rvb.add_theme_constant_override("separation", 0)
		rhb.add_child(rvb)

		var sl: Label = Label.new()
		sl.text = str(s_row["label"])
		sl.add_theme_font_size_override("font_size", 12)
		sl.add_theme_color_override("font_color", Color("#E2E8F0"))
		rvb.add_child(sl)

		var sv: Label = Label.new()
		sv.text = str(s_row["value"])
		sv.add_theme_font_size_override("font_size", 14)
		sv.add_theme_color_override("font_color", Color("#86EFAC") if bool(s_row.get("highlight", false)) else Color("#FFFFFF"))
		rvb.add_child(sv)

	# Bottom Inset Ability Description Box
	var desc_panel: PanelContainer = PanelContainer.new()
	desc_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	desc_panel.add_theme_stylebox_override("panel", ThemeFactory.inset_box_style())
	_content_vb.add_child(desc_panel)

	var d_lbl: Label = Label.new()
	d_lbl.text = desc_txt
	d_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_lbl.custom_minimum_size = Vector2(560.0, 38.0)
	d_lbl.add_theme_font_size_override("font_size", 14)
	desc_panel.add_child(d_lbl)

	# Bottom Forge / Upgrade Action Row
	var footer_hb: HBoxContainer = HBoxContainer.new()
	footer_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	footer_hb.mouse_filter = Control.MOUSE_FILTER_PASS
	footer_hb.add_theme_constant_override("separation", 24)
	_content_vb.add_child(footer_hb)

	var xp_vb: VBoxContainer = VBoxContainer.new()
	xp_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	xp_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	xp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	forge_btn = CcBevelButton.new(forge_txt, "green" if can_afford_forge else "silver", 12.0)
	forge_btn.disabled = at_max_lv or (not allow_forge)
	if can_afford_forge and allow_forge:
		forge_btn.set_sparkle(true)
		forge_btn.set_sheen(true)
	forge_btn.custom_minimum_size = Vector2(226.0, maxf(54.0, roundf(54.0 * _touch_scale)))
	forge_btn.add_theme_font_size_override("font_size", 15)
	var keep_back_on_forge: bool = is_showing_back
	forge_btn.pressed.connect(func() -> void:
		if not allow_forge:
			return
		if not at_max_lv and Session != null and Session.forge_card(card_id, forge_cost, xp_reward):
			var nlv: int = Session.get_card_level(card_id)
			var card_center: Vector2 = big_card.global_position + big_card.size * 0.5
			card_forged.emit(card_id, nlv)
			_render_card(card_id, 1.0, keep_back_on_forge, false)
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
	xp_vb.visible = allow_forge
	forge_btn.visible = allow_forge

	if not allow_forge:
		dismiss_btn = CcBevelButton.new("✓ ĐÃ HIỂU · ĐÓNG", "blue", 12.0)
		dismiss_btn.custom_minimum_size = Vector2(220.0, maxf(48.0, roundf(48.0 * _touch_scale)))
		dismiss_btn.add_theme_font_size_override("font_size", 15)
		dismiss_btn.pressed.connect(hide_tooltip)
		footer_hb.add_child(dismiss_btn)
	else:
		dismiss_btn = null

	visible = true
	var is_qa: bool = (QA != null and QA.active)
	if is_qa:
		_dialog.scale = Vector2.ONE
		if QA.scenario == "card-detail-back" or start_on_back:
			_apply_face_state(true)
		else:
			_apply_face_state(false)
		big_card.reset_flip_3d()
	else:
		_apply_face_state(start_on_back)
		if play_modal_pop:
			_dialog.pivot_offset = _dialog.custom_minimum_size * 0.5
			_dialog.scale = Vector2(0.88, 0.88)
			var tw: Tween = create_tween()
			tw.tween_property(_dialog, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			_dialog.scale = Vector2.ONE
		if not start_on_back:
			UiFx.play_card_flip_3d(big_card, {
				"from": 0.0,
				"to": 1.0,
				"duration": 0.26,
				"dir": nav_dir,
				"axis": 0.0,
				"fx_layer": _fx_layer,
			})


func _on_big_card_swiped(_cv: CardView, dir: Vector2, _velocity_px_s: float) -> void:
	if absf(dir.y) >= absf(dir.x):
		toggle_card_back(false, 1.0, -1.0 if dir.y < 0.0 else 1.0)
	else:
		navigate_relative(1 if dir.x < 0.0 else -1)


func _build_lore_back_plaque(lore_data: Dictionary) -> Control:
	var plaque: Control = Control.new()
	plaque.name = "LoreBackPlaque"
	plaque.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plaque.custom_minimum_size = Vector2(182.0, 236.0)
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plaque.z_index = 22
	plaque.visible = false

	plaque.draw.connect(func() -> void:
		var s: Vector2 = plaque.size
		if s.x <= 8.0 or s.y <= 8.0:
			return
		var full_r: Rect2 = Rect2(Vector2.ZERO, s)
		# Gold-trimmed Royal Dark Sapphire Back Plaque
		var outer_pts: PackedVector2Array = CcDraw.chamfer_poly(full_r, 6.0)
		CcDraw.draw_grad_poly(plaque, outer_pts, Color("#FEF08A"), Color("#B45309"))
		var inner_r: Rect2 = full_r.grow(-3.0)
		var inner_pts: PackedVector2Array = CcDraw.chamfer_poly(inner_r, 4.5)
		CcDraw.draw_grad_poly(plaque, inner_pts, Color("#102247"), Color("#070F24"))
		# Subtle arcane astrolabe watermark in center
		var c: Vector2 = s * 0.5
		plaque.draw_arc(c, 58.0, 0.0, TAU, 36, Color(0.22, 0.74, 0.97, 0.12), 1.3, true)
		plaque.draw_arc(c, 42.0, 0.0, TAU, 32, Color(0.99, 0.88, 0.36, 0.11), 1.1, true)
		# Inner gold filigree border + corner sapphire rivets
		plaque.draw_rect(full_r.grow(-5.5), Color(0.99, 0.88, 0.42, 0.36), false, 1.1)
		plaque.draw_polyline(CcDraw.close_polyline(outer_pts), Color("#09070F"), 1.5, true)
		for cp: Vector2 in [Vector2(8.5, 8.5), Vector2(s.x - 8.5, 8.5), Vector2(8.5, s.y - 8.5), Vector2(s.x - 8.5, s.y - 8.5)]:
			CcDraw.draw_rivet(plaque, cp, 2.2, true)
	)

	var pad: MarginContainer = MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 9)
	pad.add_theme_constant_override("margin_right", 9)
	pad.add_theme_constant_override("margin_top", 8)
	pad.add_theme_constant_override("margin_bottom", 8)
	plaque.add_child(pad)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 3)
	pad.add_child(vb)

	var nm_lbl: Label = Label.new()
	nm_lbl.text = str(lore_data.get("name", "")).to_upper()
	nm_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm_lbl.clip_text = true
	nm_lbl.add_theme_font_size_override("font_size", 13)
	nm_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
	vb.add_child(nm_lbl)

	var ep_lbl: Label = Label.new()
	ep_lbl.text = str(lore_data.get("epithet", ""))
	ep_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ep_lbl.clip_text = true
	ep_lbl.add_theme_font_size_override("font_size", 10)
	ep_lbl.add_theme_color_override("font_color", Color("#93C5FD"))
	vb.add_child(ep_lbl)

	var lore_lbl: Label = Label.new()
	lore_lbl.text = str(lore_data.get("lore", ""))
	lore_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lore_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lore_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lore_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lore_lbl.add_theme_font_size_override("font_size", 10)
	lore_lbl.add_theme_color_override("font_color", Color("#E2E8F0"))
	vb.add_child(lore_lbl)

	var div_ctrl: Control = Control.new()
	div_ctrl.custom_minimum_size = Vector2(0.0, 7.0)
	div_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	div_ctrl.draw.connect(func() -> void:
		var ds: Vector2 = div_ctrl.size
		var cy: float = ds.y * 0.5
		div_ctrl.draw_line(Vector2(6.0, cy), Vector2(ds.x - 6.0, cy), Color(0.99, 0.85, 0.35, 0.48), 1.1)
		var cx: float = ds.x * 0.5
		div_ctrl.draw_colored_polygon(PackedVector2Array([
			Vector2(cx, cy - 3.0), Vector2(cx + 3.5, cy), Vector2(cx, cy + 3.0), Vector2(cx - 3.5, cy),
		]), Color("#FDE047"))
	)
	vb.add_child(div_ctrl)

	var sec_lbl: Label = Label.new()
	sec_lbl.text = str(lore_data.get("rows_header", "★ THĂNG SAO HỢP THỂ"))
	sec_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sec_lbl.add_theme_font_size_override("font_size", 10)
	sec_lbl.add_theme_color_override("font_color", Color("#FACC15"))
	vb.add_child(sec_lbl)

	var rows_arr: Array = lore_data.get("rows", []) as Array
	for r_var: Variant in rows_arr:
		if not (r_var is Dictionary):
			continue
		var rd: Dictionary = r_var as Dictionary
		var row_p: PanelContainer = PanelContainer.new()
		row_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_p.add_theme_stylebox_override("panel", ThemeFactory._flat(Color("#081226E6"), Color("#38BDF855"), 1, 5, 6, 2))
		vb.add_child(row_p)

		var rh: HBoxContainer = HBoxContainer.new()
		rh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rh.add_theme_constant_override("separation", 4)
		row_p.add_child(rh)

		var tag_l: Label = Label.new()
		tag_l.text = str(rd.get("tag", "1★"))
		tag_l.custom_minimum_size = Vector2(30.0, 0.0)
		tag_l.add_theme_font_size_override("font_size", 10)
		tag_l.add_theme_color_override("font_color", rd.get("col", Color("#FDE047")) as Color)
		rh.add_child(tag_l)

		var val_l: Label = Label.new()
		val_l.text = str(rd.get("val", ""))
		val_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		val_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val_l.clip_text = true
		val_l.add_theme_font_size_override("font_size", 10)
		val_l.add_theme_color_override("font_color", rd.get("col", Color("#FFFFFF")) as Color)
		rh.add_child(val_l)

	var foot_txt: String = str(lore_data.get("footer", ""))
	if foot_txt != "":
		var foot_l: Label = Label.new()
		foot_l.text = foot_txt
		foot_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		foot_l.clip_text = true
		foot_l.add_theme_font_size_override("font_size", 9)
		foot_l.add_theme_color_override("font_color", Color("#BAE6FD"))
		vb.add_child(foot_l)

	return plaque


static func _build_hero_lore(h: Dictionary, org_meta: Dictionary, role_meta: Dictionary) -> String:
	var origin_key: String = str(h.get("origin", "dawn"))
	var org_name: String = str(org_meta.get("name", "Bình Minh"))
	var role_name: String = str(role_meta.get("name", "Tiên Phong"))
	var ability_nm: String = str(h.get("ability", "Tuyệt Kỹ"))
	var realm_line: String = "Chiến binh thánh điện Elyndra."
	match origin_key:
		"dawn":
			realm_line = "Thề nguyện dưới thánh quang %s, dẫn đầu mũi nhọn %s." % [org_name, role_name]
		"grove":
			realm_line = "Thức tỉnh từ đại ngàn %s, hộ vệ sinh mệnh mạch nguồn %s." % [org_name, role_name]
		"void":
			realm_line = "Bước ra từ khe nứt %s, thao túng tinh vân với vai trò %s." % [org_name, role_name]
		"frost":
			realm_line = "Tôi luyện giữa vĩnh cửu %s, trấn giữ chiến tuyến %s." % [org_name, role_name]
		"storm":
			realm_line = "Mang huyết mạch sét thần %s, bùng nổ nhịp độ %s." % [org_name, role_name]
	return "%s Ghép 3 bản cùng làn để thăng 2★/3★ và khuếch đại %s." % [realm_line, ability_nm]


static func _build_spell_lore(spell_id: String, sp: Dictionary) -> String:
	var sp_name: String = str(sp.get("name", spell_id))
	var tgt: String = str(sp.get("target", "enemy"))
	if tgt == "ally":
		return "Cổ ngữ tiếp viện %s từ tháp Aether, bảo toàn chủ lực 2★/3★ ngay giữa giao tranh ác liệt." % sp_name
	return "Ấn chú %s giáng thẳng xuống làn đấu, phá vỡ đội hình địch và cấu máu Trụ/Lõi từ xa." % sp_name


func _count_equipped_copies(cid: String) -> int:
	var src: Array = []
	if _has_live_deck:
		src = _live_deck
	elif Session != null:
		src = Session.get_deck()
	var cnt: int = 0
	for c_var: Variant in src:
		if str(c_var) == cid:
			cnt += 1
	return cnt


func _build_default_collection_ids() -> Array[String]:
	var out: Array[String] = []
	if GameData == null:
		return out
	for h: Dictionary in GameData.heroes_list:
		var hid: String = str(h.get("id", ""))
		if hid != "" and not out.has(hid):
			out.append(hid)
	var gp: Dictionary = GameData.content.get("gameplay", {}) as Dictionary
	var spells_map: Dictionary = gp.get("spells", {}) as Dictionary
	for sp_id_var: Variant in spells_map.keys():
		var sp_id: String = str(sp_id_var)
		var sp: Dictionary = GameData.arena_spell(sp_id)
		if not sp.is_empty() and bool(sp.get("enabled", true)) and not out.has(sp_id):
			out.append(sp_id)
	return out


static func _get_touch_scale() -> float:
	var cui: Dictionary = GameData.combat_ui() if GameData != null else {}
	return clampf(float(cui.get("mobileTouchScale", 1.0)), 0.85, 1.35)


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
		var ban_y: float = maxf(24.0, vp_c.y - 318.0)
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
	var gp: Dictionary = (GameData.content.get("gameplay", {}) as Dictionary) if GameData != null else {}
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
