extends Control
## Liên Quân-style Diagonal Split Royal Confrontation VS Loading Intro.
## Intentionally omits class_name so preload() works without --import cache refresh.

const SPARK_COUNT := 16

var _player_name: String = "Chiến Tướng"
var _player_rank: String = "Cao Thủ I"
var _enemy_name: String = "Azael · AI Cao Thủ"
var _enemy_rank: String = "Cao Thủ · AI"
var _enemy_mode_sub: String = ""
var _enemy_mode_kind: String = "normal"
var _player_heroes: Array[String] = []
var _enemy_heroes: Array[String] = []

var _left_wing: Control
var _right_wing: Control
var _slash_ctrl: Control
var _vs_emblem: Control
var _impact_flash: ColorRect
var _skip_lbl: Label
var _left_cards: Array[CardView] = []
var _right_cards: Array[CardView] = []

var _intro_tw: Tween = null
var _exit_tw: Tween = null
var _flash_tw: Tween = null
var _on_done: Callable = Callable()
var _finished: bool = false
var _instant_qa: bool = false
var _built: bool = false
var _live_anim: bool = false
var _slam_landed: bool = false
var _anim_t: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 90
	if GameData != null and not GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.connect(_on_content_reloaded)
	if not _built:
		_build_visuals()


func _exit_tree() -> void:
	_live_anim = false
	if _intro_tw != null and _intro_tw.is_valid():
		_intro_tw.kill()
	_intro_tw = null
	if _exit_tw != null and _exit_tw.is_valid():
		_exit_tw.kill()
	_exit_tw = null
	if _flash_tw != null and _flash_tw.is_valid():
		_flash_tw.kill()
	_flash_tw = null
	if GameData != null and GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.disconnect(_on_content_reloaded)


func _process(delta: float) -> void:
	if _instant_qa or _finished or not _live_anim:
		return
	if OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		return
	_anim_t += delta
	if _slash_ctrl != null and is_instance_valid(_slash_ctrl):
		_slash_ctrl.queue_redraw()


static func _vs_slam_scale() -> float:
	if GameData != null:
		var pres: Dictionary = GameData.presentation()
		var j_var: Variant = pres.get("juice", {})
		if j_var is Dictionary:
			return clampf(float((j_var as Dictionary).get("vsIntroSlamScale", 1.0)), 0.0, 2.0)
	return 1.0


static func _is_reduce_flash() -> bool:
	if Session != null:
		return bool(Session.get_settings().get("reduceFlash", false))
	return false


func _on_content_reloaded(_revision: int = 0) -> void:
	if not _built:
		return
	if Session == null or Session.campaign_stage < 0:
		if PvpClient == null or not PvpClient.is_room_active():
			_enemy_name = str(GameData.meta().get("aiOpponentName", "Azael · AI Cao Thủ")) if GameData != null else "Azael · AI Cao Thủ"
	_rebuild_visuals()


func setup(
	p_player_heroes: Array,
	p_enemy_heroes: Array,
	p_player_name: String = "",
	p_enemy_name: String = "",
	p_player_rank: String = "",
	p_enemy_rank: String = "",
) -> void:
	var camp_stage: Dictionary = {}
	_enemy_mode_sub = ""
	_enemy_mode_kind = "normal"
	if Session != null and Session.campaign_stage >= 0:
		camp_stage = Session.get_active_campaign_stage()
		if camp_stage.is_empty():
			camp_stage = Session.get_campaign_stage(Session.campaign_stage)
		_enemy_mode_kind = str(camp_stage.get("mode", Session.campaign_mode))
		if _enemy_mode_kind == "nightmare":
			_enemy_mode_sub = "☠ CHẾ ĐỘ ÁC MỘNG"
		elif _enemy_mode_kind == "daily":
			var mod_names: PackedStringArray = PackedStringArray()
			for mv: Variant in (camp_stage.get("modifiers", []) as Array):
				var md: Dictionary = mv as Dictionary
				var lbl_m: String = str(md.get("label", ""))
				if lbl_m != "":
					mod_names.append(lbl_m)
			_enemy_mode_sub = ("⚡ THỬ THÁCH NGÀY · %s" % " & ".join(mod_names)) if not mod_names.is_empty() else "⚡ THỬ THÁCH NGÀY"
	var boss_first: String = str(camp_stage.get("bossHero", ""))

	_player_heroes = _pick_top_heroes(p_player_heroes, GameData.default_arena_deck if GameData != null else [])
	_enemy_heroes = _pick_top_heroes(p_enemy_heroes, GameData.enemy_arena_deck if GameData != null else [], boss_first)

	if p_player_name != "":
		_player_name = p_player_name
	elif Session != null:
		_player_name = str(Session.save_data.get("playerName", "Chiến Tướng"))

	if p_player_rank != "":
		_player_rank = p_player_rank
	elif Session != null:
		var starter_rp: int = int(Session.get_starter_profile().get("rankPoints", 1212))
		var rp: int = maxi(0, int(Session.save_data.get("rankPoints", starter_rp)))
		var tier_d: Dictionary = Session.get_rank_tier_for_points(rp)
		_player_rank = "%s · %d LP" % [str(tier_d.get("name", "Cao Thủ")), rp]

	if p_enemy_name != "":
		_enemy_name = p_enemy_name
	elif not camp_stage.is_empty():
		_enemy_name = "ẢI %d · %s" % [Session.campaign_stage + 1, str(camp_stage.get("bossName", ""))]
		_enemy_rank = p_enemy_rank if p_enemy_rank != "" else str(camp_stage.get("chapter", "Chiến Dịch"))
	elif PvpClient != null and PvpClient.is_room_active():
		var opp: String = str(PvpClient.packet.get("opponentName", "Đấu Sĩ PvP")).strip_edges()
		_enemy_name = opp if opp != "" else "Đấu Sĩ PvP"
		_enemy_rank = "Đấu Trường PvP"
	else:
		_enemy_name = str(GameData.meta().get("aiOpponentName", "Azael · AI Cao Thủ")) if GameData != null else "Azael · AI Cao Thủ"
		_enemy_rank = p_enemy_rank if p_enemy_rank != "" else "Cao Thủ · AI"

	if _built:
		_rebuild_visuals()


func play_intro(on_done: Callable, instant_qa: bool = false) -> void:
	_on_done = on_done
	_instant_qa = instant_qa
	_finished = false
	_slam_landed = false
	_anim_t = 0.0
	modulate.a = 1.0
	if not _built:
		_build_visuals()

	var vp_w: float = size.x if size.x > 100.0 else 1280.0
	var vp_h: float = size.y if size.y > 100.0 else 720.0

	if instant_qa:
		_live_anim = false
		_left_wing.position.x = 0.0
		_right_wing.position.x = 0.0
		_vs_emblem.scale = Vector2.ONE
		_vs_emblem.modulate.a = 1.0
		_slash_ctrl.modulate.a = 1.0
		if _impact_flash != null:
			_impact_flash.visible = false
			_impact_flash.modulate.a = 0.0
		for cv_l: CardView in _left_cards:
			if is_instance_valid(cv_l):
				cv_l.reset_flip_3d()
		for cv_r: CardView in _right_cards:
			if is_instance_valid(cv_r):
				cv_r.reset_flip_3d()
		if _skip_lbl != null:
			_skip_lbl.visible = false
		_slash_ctrl.queue_redraw()
		_vs_emblem.queue_redraw()
		return

	_live_anim = true
	_left_wing.position.x = -vp_w * 0.62
	_right_wing.position.x = vp_w * 0.62
	_vs_emblem.scale = Vector2(2.4, 2.4)
	_vs_emblem.modulate.a = 0.0
	_slash_ctrl.modulate.a = 0.0
	if _impact_flash != null:
		_impact_flash.visible = false
		_impact_flash.modulate.a = 0.0

	var slam_scale: float = _vs_slam_scale()
	var reduce_fl: bool = _is_reduce_flash()
	var flip_fx_layer: Control = null if (reduce_fl or slam_scale <= 0.01) else self

	# Staggered 3D card-flip reveal as the Sapphire & Crimson wings slam in
	for i: int in range(_left_cards.size()):
		var cv_l: CardView = _left_cards[i]
		if is_instance_valid(cv_l):
			cv_l.set_flip_3d(0.0, 0.0, 0.0, 1.0, 0.0, false)
			UiFx.play_card_flip_3d(cv_l, {
				"from": 0.0,
				"to": 1.0,
				"duration": 0.30,
				"delay": 0.14 + float(i) * 0.075,
				"dir": 1.0,
				"axis": 0.0,
				"red_back": false,
				"fx_layer": flip_fx_layer,
			})
	for j: int in range(_right_cards.size()):
		var cv_r: CardView = _right_cards[j]
		if is_instance_valid(cv_r):
			var mirror_idx: int = (_right_cards.size() - 1) - j
			cv_r.set_flip_3d(0.0, 0.0, 0.0, -1.0, 0.0, true)
			UiFx.play_card_flip_3d(cv_r, {
				"from": 0.0,
				"to": 1.0,
				"duration": 0.30,
				"delay": 0.14 + float(mirror_idx) * 0.075,
				"dir": -1.0,
				"axis": 0.0,
				"red_back": true,
				"fx_layer": flip_fx_layer,
			})

	if _intro_tw != null and _intro_tw.is_valid():
		_intro_tw.kill()
	_intro_tw = create_tween()
	_intro_tw.tween_property(_left_wing, "position:x", 0.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_intro_tw.parallel().tween_property(_right_wing, "position:x", 0.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_intro_tw.tween_property(_slash_ctrl, "modulate:a", 1.0, 0.08)
	_intro_tw.parallel().tween_property(_vs_emblem, "modulate:a", 1.0, 0.06)
	_intro_tw.parallel().tween_property(_vs_emblem, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_intro_tw.tween_callback(func() -> void:
		_slam_landed = true
		_anim_t = 0.0
		var live_slam: float = _vs_slam_scale()
		var live_reduce_fl: bool = _is_reduce_flash()
		if AudioBus != null:
			AudioBus.play_archetype_sfx("vs_slam", 0.03, -2.5)
		if live_slam > 0.01:
			var spark_n: int = clampi(int(round(20.0 * live_slam)), 4, 42)
			UiFx.spawn_shockwave_sparks(self, Vector2(vp_w * 0.5, vp_h * 0.5), Color("#FACC15"), spark_n)
			UiFx.shake_control(self, 9.0 * live_slam, 0.26)
			if not live_reduce_fl and _impact_flash != null and is_instance_valid(_impact_flash):
				if _flash_tw != null and _flash_tw.is_valid():
					_flash_tw.kill()
				_impact_flash.visible = true
				_impact_flash.modulate.a = clampf(0.32 * live_slam, 0.0, 0.55)
				_flash_tw = create_tween()
				_flash_tw.tween_property(_impact_flash, "modulate:a", 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				_flash_tw.tween_callback(func() -> void:
					if _impact_flash != null and is_instance_valid(_impact_flash):
						_impact_flash.visible = false
				)
	)
	_intro_tw.tween_interval(0.64)
	_intro_tw.tween_callback(_complete_intro)


func _gui_input(event: InputEvent) -> void:
	if _instant_qa or _finished:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		accept_event()
		_complete_intro()
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		accept_event()
		_complete_intro()


func _complete_intro() -> void:
	if _finished or _instant_qa:
		return
	_finished = true
	_live_anim = false
	if _intro_tw != null and _intro_tw.is_valid():
		_intro_tw.kill()
	_intro_tw = null
	if _flash_tw != null and _flash_tw.is_valid():
		_flash_tw.kill()
	_flash_tw = null
	if _impact_flash != null and is_instance_valid(_impact_flash):
		_impact_flash.visible = false

	var cb: Callable = _on_done
	_on_done = Callable()

	var is_instant: bool = (
		(QA != null and QA.active)
		or OS.has_feature("headless")
		or DisplayServer.get_name() == "headless"
		or not is_inside_tree()
	)
	if is_instant:
		if cb.is_valid():
			cb.call()
		return

	if _skip_lbl != null and is_instance_valid(_skip_lbl):
		_skip_lbl.visible = false
	var vp_w: float = size.x if size.x > 100.0 else 1280.0
	if _exit_tw != null and _exit_tw.is_valid():
		_exit_tw.kill()
	_exit_tw = create_tween().set_parallel(true)
	if _left_wing != null and is_instance_valid(_left_wing):
		_exit_tw.tween_property(_left_wing, "position:x", -vp_w * 0.58, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	if _right_wing != null and is_instance_valid(_right_wing):
		_exit_tw.tween_property(_right_wing, "position:x", vp_w * 0.58, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	if _vs_emblem != null and is_instance_valid(_vs_emblem):
		_exit_tw.tween_property(_vs_emblem, "scale", Vector2(1.36, 1.36), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_exit_tw.tween_property(_vs_emblem, "modulate:a", 0.0, 0.14)
	if _slash_ctrl != null and is_instance_valid(_slash_ctrl):
		_exit_tw.tween_property(_slash_ctrl, "modulate:a", 0.0, 0.12)
	_exit_tw.tween_property(self, "modulate:a", 0.0, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_exit_tw.chain().tween_callback(func() -> void:
		if cb.is_valid():
			cb.call()
	)


func _rebuild_visuals() -> void:
	for ch: Node in get_children():
		remove_child(ch)
		ch.queue_free()
	_left_cards.clear()
	_right_cards.clear()
	_built = false
	_build_visuals()


func _build_visuals() -> void:
	_built = true
	_left_cards.clear()
	_right_cards.clear()
	if _player_heroes.is_empty():
		_player_heroes = _pick_top_heroes([], GameData.default_arena_deck if GameData != null else [])
	if _enemy_heroes.is_empty():
		_enemy_heroes = _pick_top_heroes([], GameData.enemy_arena_deck if GameData != null else [])

	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color("#080512EB")
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	# Left Sapphire Wing (#0C1E3EF2, border #38BDF8)
	_left_wing = Control.new()
	_left_wing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_left_wing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_wing.draw.connect(_draw_left_wing)
	add_child(_left_wing)
	_populate_wing(_left_wing, true)

	# Right Crimson Wing (#2A0D18F2, border #EF4444)
	_right_wing = Control.new()
	_right_wing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_right_wing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_wing.draw.connect(_draw_right_wing)
	add_child(_right_wing)
	_populate_wing(_right_wing, false)

	# Center Golden Diagonal Lightning Slash + Pulsing VS Shockwave Rings
	_slash_ctrl = Control.new()
	_slash_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_slash_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slash_ctrl.draw.connect(_draw_lightning_slash)
	add_child(_slash_ctrl)

	# Center Chunky Beveled "VS" Emblem
	_vs_emblem = Control.new()
	_vs_emblem.custom_minimum_size = Vector2(184.0, 184.0)
	_vs_emblem.size = Vector2(184.0, 184.0)
	_vs_emblem.pivot_offset = Vector2(92.0, 92.0)
	_vs_emblem.set_anchors_preset(Control.PRESET_CENTER)
	_vs_emblem.offset_left = -92.0
	_vs_emblem.offset_top = -92.0
	_vs_emblem.offset_right = 92.0
	_vs_emblem.offset_bottom = 92.0
	_vs_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vs_emblem.draw.connect(_draw_vs_emblem)
	add_child(_vs_emblem)

	# Brief golden slam impact flash (respects reduceFlash & vsIntroSlamScale)
	_impact_flash = ColorRect.new()
	_impact_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_impact_flash.color = Color("#FEF9C3")
	_impact_flash.modulate.a = 0.0
	_impact_flash.visible = false
	_impact_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_impact_flash)

	_skip_lbl = Label.new()
	_skip_lbl.text = "Chạm bất kỳ đâu để bỏ qua ▸▸"
	_skip_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_skip_lbl.offset_left = -180.0
	_skip_lbl.offset_right = 180.0
	_skip_lbl.offset_top = -38.0
	_skip_lbl.offset_bottom = -12.0
	_skip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skip_lbl.add_theme_font_size_override("font_size", 14)
	_skip_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
	add_child(_skip_lbl)


func _populate_wing(wing: Control, is_left: bool) -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	if is_left:
		box.set_anchors_preset(Control.PRESET_LEFT_WIDE)
		box.offset_left = 54.0
		box.offset_right = 540.0
		box.offset_top = 48.0
		box.offset_bottom = -48.0
	else:
		box.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
		box.offset_left = -540.0
		box.offset_right = -54.0
		box.offset_top = 48.0
		box.offset_bottom = -48.0
	wing.add_child(box)

	var side_col: Color = Color("#38BDF8") if is_left else Color("#EF4444")
	var dark_col: Color = Color("#08152D") if is_left else Color("#230812")
	var tag_rib: CcRibbonHeader = CcRibbonHeader.new(
		"PHE ĐỒNG MINH" if is_left else "PHE ĐỐI THỦ",
		"gold" if is_left else "crimson",
	)
	tag_rib.custom_minimum_size = Vector2(270.0, 38.0)
	tag_rib.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(tag_rib)

	# Nameplate with VN Flag (left) or AI/PvP Crest (right) + Player/Opponent Name
	var name_panel: PanelContainer = PanelContainer.new()
	name_panel.custom_minimum_size = Vector2(416.0, 0.0)
	name_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	name_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_panel.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(dark_col, side_col, Color("#05040A"), 3, 12, 16, 10))
	box.add_child(name_panel)

	var nhb: HBoxContainer = HBoxContainer.new()
	nhb.alignment = BoxContainer.ALIGNMENT_CENTER
	nhb.add_theme_constant_override("separation", 12)
	nhb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_panel.add_child(nhb)

	if is_left:
		var vn_flag: Control = Control.new()
		vn_flag.custom_minimum_size = Vector2(44.0, 30.0)
		vn_flag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		vn_flag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vn_flag.draw.connect(func() -> void:
			_draw_vn_flag(vn_flag, Rect2(Vector2.ZERO, vn_flag.size))
		)
		nhb.add_child(vn_flag)
	else:
		var opp_crest: Control = Control.new()
		opp_crest.custom_minimum_size = Vector2(36.0, 36.0)
		opp_crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		opp_crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
		opp_crest.draw.connect(func() -> void:
			CcDraw.draw_crown_shield(opp_crest, opp_crest.size * 0.5 + Vector2(0.0, 2.0), 16.0, Color("#B91C1C"), Color("#FACC15"))
		)
		nhb.add_child(opp_crest)

	var n_vb: VBoxContainer = VBoxContainer.new()
	n_vb.add_theme_constant_override("separation", 2)
	n_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nhb.add_child(n_vb)

	var name_lbl: Label = Label.new()
	name_lbl.text = _player_name if is_left else _enemy_name
	name_lbl.add_theme_font_size_override("font_size", 24)
	name_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	n_vb.add_child(name_lbl)

	var rank_pill: PanelContainer = PanelContainer.new()
	rank_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rank_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rank_pill.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#120D22"), Color("#FACC15") if is_left else Color("#FCA5A5")))
	n_vb.add_child(rank_pill)

	var rank_hb: HBoxContainer = HBoxContainer.new()
	rank_hb.add_theme_constant_override("separation", 6)
	rank_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rank_pill.add_child(rank_hb)
	rank_hb.add_child(CcDraw.make_trophy_control(Vector2(18.0, 18.0)))
	var rank_lbl: Label = Label.new()
	rank_lbl.text = _player_rank if is_left else _enemy_rank
	rank_lbl.add_theme_font_size_override("font_size", 13)
	rank_lbl.add_theme_color_override("font_color", Color("#FEF08A") if is_left else Color("#FECACA"))
	rank_hb.add_child(rank_lbl)

	if not is_left and _enemy_mode_sub != "":
		var is_nm: bool = (_enemy_mode_kind == "nightmare")
		var mode_pill: PanelContainer = PanelContainer.new()
		mode_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		mode_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mode_pill.add_theme_stylebox_override(
			"panel",
			ThemeFactory.pill(Color("#3B0A2A") if is_nm else Color("#0A253D"), Color("#E879F9") if is_nm else Color("#38BDF8")),
		)
		box.add_child(mode_pill)
		var mode_lbl: Label = Label.new()
		mode_lbl.text = _enemy_mode_sub
		mode_lbl.add_theme_font_size_override("font_size", 13)
		mode_lbl.add_theme_color_override("font_color", Color("#F5D0FE") if is_nm else Color("#FDE047"))
		mode_pill.add_child(mode_lbl)

	# Top 3 Featured Hero Cards (CardView with protruding CcManaCrystal, 4-tier rarity corner accents & 3D flip support)
	var row_pad: MarginContainer = MarginContainer.new()
	row_pad.add_theme_constant_override("margin_top", 8)
	row_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row_pad)

	var hero_row: HBoxContainer = HBoxContainer.new()
	hero_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_row.add_theme_constant_override("separation", 14)
	hero_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row_pad.add_child(hero_row)

	var heroes: Array[String] = _player_heroes if is_left else _enemy_heroes
	for idx: int in range(mini(3, heroes.size())):
		var hid: String = heroes[idx]
		var h_cfg: Dictionary = GameData.get_hero(hid) if GameData != null else {}
		var h_cost: int = int(h_cfg.get("cost", 3))

		var cv: CardView = CardView.new()
		hero_row.add_child(cv)
		cv.setup(hid, -1, false, Vector2(128.0, 174.0))
		cv.set_interactive(false)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.set_showcase_foil(h_cost >= 4)
		if is_left:
			_left_cards.append(cv)
		else:
			_right_cards.append(cv)


func _draw_wing_spark(ci: CanvasItem, center: Vector2, rad: float, col: Color) -> void:
	ci.draw_circle(center, rad * 1.65, Color(col.r, col.g, col.b, col.a * 0.24))
	var pts: PackedVector2Array = PackedVector2Array([
		center + Vector2(0.0, -rad * 1.45),
		center + Vector2(rad * 0.42, -rad * 0.42),
		center + Vector2(rad * 1.45, 0.0),
		center + Vector2(rad * 0.42, rad * 0.42),
		center + Vector2(0.0, rad * 1.45),
		center + Vector2(-rad * 0.42, rad * 0.42),
		center + Vector2(-rad * 1.45, 0.0),
		center + Vector2(-rad * 0.42, -rad * 0.42),
	])
	ci.draw_colored_polygon(pts, col)


func _draw_left_wing_watermark(c: Vector2) -> void:
	# Sapphire Valkyrie Eagle-Wing + Dawn Astrolabe Shield Watermark Crest
	var cyan_line: Color = Color(0.22, 0.74, 0.97, 0.16)
	var cyan_fill: Color = Color(0.16, 0.58, 0.92, 0.11)
	var gold_line: Color = Color(0.99, 0.88, 0.38, 0.14)

	# Concentric Dawn Astrolabe rings + 12 degree ticks + 4 cardinal pointers
	_left_wing.draw_arc(c, 156.0, 0.0, TAU, 48, cyan_line, 2.2, true)
	_left_wing.draw_arc(c, 134.0, 0.0, TAU, 48, gold_line, 1.4, true)
	_left_wing.draw_arc(c, 98.0, 0.0, TAU, 36, cyan_line, 1.6, true)
	for ti: int in range(12):
		var tang: float = float(ti) * (TAU / 12.0)
		var dir_t: Vector2 = Vector2(cos(tang), sin(tang))
		var is_card: bool = (ti % 3 == 0)
		_left_wing.draw_line(
			c + dir_t * (126.0 if is_card else 134.0),
			c + dir_t * (166.0 if is_card else 154.0),
			gold_line if is_card else cyan_line,
			2.4 if is_card else 1.4,
			true,
		)

	# Twin Sweeping Valkyrie Eagle-Wings (5 layered primary pinion feathers per side)
	for side_s: float in [-1.0, 1.0]:
		for fi: int in range(5):
			var u: float = float(fi) / 4.0
			var root_p: Vector2 = c + Vector2(side_s * (36.0 + u * 16.0), -18.0 + u * 38.0)
			var span_x: float = 192.0 - u * 44.0
			var lift_y: float = -96.0 + u * 46.0
			var tip_p: Vector2 = c + Vector2(side_s * span_x, lift_y)
			var feather: PackedVector2Array = PackedVector2Array([
				root_p,
				root_p.lerp(tip_p, 0.52) + Vector2(0.0, -14.0 + u * 3.0),
				tip_p,
				root_p.lerp(tip_p, 0.58) + Vector2(-side_s * 8.0, 11.0),
			])
			_left_wing.draw_colored_polygon(feather, cyan_fill)
			_left_wing.draw_polyline(CcDraw.close_polyline(feather), cyan_line, 1.4, true)

	# Central Dawn Heater Shield + 8-Ray Rising Sun Crest
	var sh_r: float = 64.0
	var shield: PackedVector2Array = PackedVector2Array([
		c + Vector2(-sh_r * 0.82, -sh_r * 0.68),
		c + Vector2(sh_r * 0.82, -sh_r * 0.68),
		c + Vector2(sh_r * 0.72, sh_r * 0.28),
		c + Vector2(0.0, sh_r * 0.96),
		c + Vector2(-sh_r * 0.72, sh_r * 0.28),
	])
	_left_wing.draw_colored_polygon(shield, Color(0.05, 0.16, 0.34, 0.34))
	_left_wing.draw_polyline(CcDraw.close_polyline(shield), gold_line, 2.4, true)
	_left_wing.draw_circle(c + Vector2(0.0, -4.0), 16.0, gold_line)
	for ri: int in range(8):
		var rang: float = float(ri) * (TAU / 8.0)
		var rdir: Vector2 = Vector2(cos(rang), sin(rang))
		_left_wing.draw_line(c + Vector2(0.0, -4.0) + rdir * 20.0, c + Vector2(0.0, -4.0) + rdir * 38.0, gold_line, 2.0, true)


func _draw_right_wing_watermark(c: Vector2, is_nm: bool) -> void:
	# Crimson / Nightmare Abyssal War-Wheel + Dragon-Wing Citadel Crest Watermark
	var rim_c: Color = Color(0.91, 0.47, 0.98, 0.16) if is_nm else Color(0.96, 0.28, 0.30, 0.16)
	var fill_c: Color = Color(0.66, 0.22, 0.88, 0.11) if is_nm else Color(0.82, 0.16, 0.22, 0.11)
	var acc_c: Color = Color(0.98, 0.72, 0.99, 0.14) if is_nm else Color(0.98, 0.75, 0.22, 0.13)

	# 8-Spoke Spiked Abyssal War-Wheel
	_right_wing.draw_arc(c, 150.0, 0.0, TAU, 48, rim_c, 2.4, true)
	_right_wing.draw_arc(c, 118.0, 0.0, TAU, 40, acc_c, 1.5, true)
	for wi: int in range(8):
		var wang: float = float(wi) * (TAU / 8.0) + PI * 0.125
		var wdir: Vector2 = Vector2(cos(wang), sin(wang))
		var wperp: Vector2 = Vector2(-wdir.y, wdir.x)
		_right_wing.draw_line(c + wdir * 56.0, c + wdir * 148.0, rim_c, 2.0, true)
		var spike: PackedVector2Array = PackedVector2Array([
			c + wdir * 146.0 - wperp * 9.0,
			c + wdir * 174.0,
			c + wdir * 146.0 + wperp * 9.0,
		])
		_right_wing.draw_colored_polygon(spike, fill_c)
		_right_wing.draw_polyline(CcDraw.close_polyline(spike), rim_c, 1.4, true)

	# Flanking Horned Dragon-Wing Membranes
	for side_s: float in [-1.0, 1.0]:
		var shoulder: Vector2 = c + Vector2(side_s * 42.0, -24.0)
		var horn_elbow: Vector2 = c + Vector2(side_s * 124.0, -104.0)
		var wing_tip: Vector2 = c + Vector2(side_s * 194.0, -48.0)
		var mid_claw: Vector2 = c + Vector2(side_s * 154.0, 14.0)
		var low_claw: Vector2 = c + Vector2(side_s * 96.0, 48.0)
		var web: PackedVector2Array = PackedVector2Array([
			shoulder,
			horn_elbow,
			wing_tip,
			c + Vector2(side_s * 158.0, -22.0),
			mid_claw,
			c + Vector2(side_s * 116.0, 22.0),
			low_claw,
			c + Vector2(side_s * 46.0, 18.0),
		])
		_right_wing.draw_colored_polygon(web, fill_c)
		_right_wing.draw_polyline(CcDraw.close_polyline(web), rim_c, 1.5, true)
		_right_wing.draw_line(horn_elbow, mid_claw, acc_c, 1.3, true)
		_right_wing.draw_line(horn_elbow, low_claw, acc_c, 1.3, true)

	# Central 3-Spire Citadel Bastion Crest Shield
	var cit_r: float = 64.0
	var citadel: PackedVector2Array = PackedVector2Array([
		c + Vector2(-cit_r * 0.78, -cit_r * 0.42),
		c + Vector2(-cit_r * 0.56, -cit_r * 0.84),
		c + Vector2(-cit_r * 0.28, -cit_r * 0.50),
		c + Vector2(0.0, -cit_r * 1.02),
		c + Vector2(cit_r * 0.28, -cit_r * 0.50),
		c + Vector2(cit_r * 0.56, -cit_r * 0.84),
		c + Vector2(cit_r * 0.78, -cit_r * 0.42),
		c + Vector2(cit_r * 0.66, cit_r * 0.36),
		c + Vector2(0.0, cit_r * 0.95),
		c + Vector2(-cit_r * 0.66, cit_r * 0.36),
	])
	_right_wing.draw_colored_polygon(citadel, Color(0.22, 0.04, 0.12, 0.36))
	_right_wing.draw_polyline(CcDraw.close_polyline(citadel), acc_c, 2.2, true)


func _draw_left_wing() -> void:
	var s: Vector2 = _left_wing.size
	if s.x <= 1.0:
		return
	var poly: PackedVector2Array = PackedVector2Array([
		Vector2(-32.0, 0.0),
		Vector2(s.x * 0.565, 0.0),
		Vector2(s.x * 0.435, s.y),
		Vector2(-32.0, s.y),
	])
	CcDraw.draw_grad_poly(_left_wing, poly, Color("#0C1E3EF2"), Color("#071228F5"))

	# 5 Tapered Diagonal Energy Ribbons
	for k: int in range(5):
		var tx: float = 44.0 + float(k) * (s.x * 0.105)
		var bx: float = tx - 135.0 - float(k % 2) * 18.0
		var w_top: float = 10.0 + float(k % 3) * 7.0
		var w_bot: float = 28.0 - float(k % 2) * 9.0
		var rib: PackedVector2Array = PackedVector2Array([
			Vector2(tx, 0.0),
			Vector2(tx + w_top, 0.0),
			Vector2(bx + w_bot, s.y),
			Vector2(bx, s.y),
		])
		CcDraw.draw_grad_poly(_left_wing, rib, Color(0.22, 0.74, 0.97, 0.12), Color(0.99, 0.88, 0.38, 0.02))

	# Heraldic Sapphire Valkyrie Eagle-Wing + Dawn Astrolabe Watermark Crest
	_draw_left_wing_watermark(Vector2(s.x * 0.245, s.y * 0.52))

	# 14 Deterministic Diamond Starlight Sparks across Left Wing
	for sp_i: int in range(14):
		var ux: float = 0.035 + float((sp_i * 37 + 11) % 43) * 0.01
		var uy: float = 0.06 + float((sp_i * 53 + 7) % 86) * 0.01
		var sp_col: Color = Color(0.99, 0.94, 0.54, 0.56) if sp_i % 3 == 0 else Color(0.73, 0.90, 0.99, 0.52)
		var sp_r: float = 4.2 if sp_i % 4 == 0 else 2.8
		_draw_wing_spark(_left_wing, Vector2(ux * s.x, uy * s.y), sp_r, sp_col)

	# Top & Bottom Metallic Sapphire-Gold Border Rails + Forged Rivets
	var rail_h: float = 10.0
	var top_rail: PackedVector2Array = PackedVector2Array([
		Vector2(-32.0, 0.0),
		Vector2(s.x * 0.565, 0.0),
		Vector2(s.x * 0.563, rail_h),
		Vector2(-32.0, rail_h),
	])
	var bot_rail: PackedVector2Array = PackedVector2Array([
		Vector2(-32.0, s.y - rail_h),
		Vector2(s.x * 0.437, s.y - rail_h),
		Vector2(s.x * 0.435, s.y),
		Vector2(-32.0, s.y),
	])
	CcDraw.draw_grad_poly(_left_wing, top_rail, Color("#38BDF8"), Color("#0F264A"))
	CcDraw.draw_grad_poly(_left_wing, bot_rail, Color("#0F264A"), Color("#38BDF8"))
	_left_wing.draw_line(Vector2(-32.0, rail_h), Vector2(s.x * 0.563, rail_h), Color("#FACC15"), 1.6, true)
	_left_wing.draw_line(Vector2(-32.0, s.y - rail_h), Vector2(s.x * 0.437, s.y - rail_h), Color("#FACC15"), 1.6, true)
	for ri: int in range(6):
		var rx_t: float = 36.0 + float(ri) * (s.x * 0.09)
		if rx_t < s.x * 0.54:
			CcDraw.draw_rivet(_left_wing, Vector2(rx_t, rail_h * 0.5), 2.4, true)
		if rx_t < s.x * 0.41:
			CcDraw.draw_rivet(_left_wing, Vector2(rx_t, s.y - rail_h * 0.5), 2.4, true)

	# Royal sapphire diagonal edge highlight
	_left_wing.draw_line(poly[1], poly[2], Color(0.22, 0.74, 0.97, 0.34), 10.0, true)
	_left_wing.draw_line(poly[1], poly[2], Color("#38BDF8"), 4.5, true)


func _draw_right_wing() -> void:
	var s: Vector2 = _right_wing.size
	if s.x <= 1.0:
		return
	var is_nm: bool = (_enemy_mode_kind == "nightmare")
	var poly: PackedVector2Array = PackedVector2Array([
		Vector2(s.x * 0.565, 0.0),
		Vector2(s.x + 32.0, 0.0),
		Vector2(s.x + 32.0, s.y),
		Vector2(s.x * 0.435, s.y),
	])
	var bg_top: Color = Color("#2B0B2AF2") if is_nm else Color("#2A0D18F2")
	var bg_bot: Color = Color("#160518F5") if is_nm else Color("#18060DF5")
	CcDraw.draw_grad_poly(_right_wing, poly, bg_top, bg_bot)

	# 5 Tapered Diagonal Energy Ribbons
	var rib_hi: Color = Color(0.91, 0.47, 0.98, 0.12) if is_nm else Color(0.94, 0.27, 0.27, 0.12)
	var rib_lo: Color = Color(0.96, 0.25, 0.37, 0.02) if is_nm else Color(0.98, 0.75, 0.14, 0.02)
	for k: int in range(5):
		var tx: float = s.x - 36.0 - float(k) * (s.x * 0.095)
		var bx: float = tx - 132.0 + float(k % 2) * 16.0
		var w_top: float = 26.0 - float(k % 3) * 6.0
		var w_bot: float = 11.0 + float(k % 2) * 8.0
		var rib: PackedVector2Array = PackedVector2Array([
			Vector2(tx - w_top, 0.0),
			Vector2(tx, 0.0),
			Vector2(bx, s.y),
			Vector2(bx - w_bot, s.y),
		])
		CcDraw.draw_grad_poly(_right_wing, rib, rib_hi, rib_lo)

	# Heraldic Crimson/Nightmare Abyssal War-Wheel + Dragon-Wing Citadel Watermark Crest
	_draw_right_wing_watermark(Vector2(s.x * 0.755, s.y * 0.52), is_nm)

	# 14 Deterministic Diamond Starlight Sparks across Right Wing
	for sp_i: int in range(14):
		var ux: float = 0.56 + float((sp_i * 41 + 9) % 41) * 0.01
		var uy: float = 0.06 + float((sp_i * 59 + 13) % 86) * 0.01
		var sp_col: Color = (Color(0.96, 0.82, 0.99, 0.56) if is_nm else Color(0.99, 0.90, 0.48, 0.55)) if sp_i % 3 == 0 else Color(0.99, 0.70, 0.72, 0.52)
		var sp_r: float = 4.2 if sp_i % 4 == 1 else 2.8
		_draw_wing_spark(_right_wing, Vector2(ux * s.x, uy * s.y), sp_r, sp_col)

	# Top & Bottom Metallic Crimson-Gold Border Rails + Forged Rivets
	var rail_h: float = 10.0
	var edge_c: Color = Color("#E879F9") if is_nm else Color("#EF4444")
	var dark_rail: Color = Color("#3B0A2A") if is_nm else Color("#450A0A")
	var trim_c: Color = Color("#F5D0FE") if is_nm else Color("#FACC15")
	var top_rail: PackedVector2Array = PackedVector2Array([
		Vector2(s.x * 0.565, 0.0),
		Vector2(s.x + 32.0, 0.0),
		Vector2(s.x + 32.0, rail_h),
		Vector2(s.x * 0.563, rail_h),
	])
	var bot_rail: PackedVector2Array = PackedVector2Array([
		Vector2(s.x * 0.437, s.y - rail_h),
		Vector2(s.x + 32.0, s.y - rail_h),
		Vector2(s.x + 32.0, s.y),
		Vector2(s.x * 0.435, s.y),
	])
	CcDraw.draw_grad_poly(_right_wing, top_rail, edge_c, dark_rail)
	CcDraw.draw_grad_poly(_right_wing, bot_rail, dark_rail, edge_c)
	_right_wing.draw_line(Vector2(s.x * 0.563, rail_h), Vector2(s.x + 32.0, rail_h), trim_c, 1.6, true)
	_right_wing.draw_line(Vector2(s.x * 0.437, s.y - rail_h), Vector2(s.x + 32.0, s.y - rail_h), trim_c, 1.6, true)
	for ri: int in range(6):
		var rx_r: float = s.x - 36.0 - float(ri) * (s.x * 0.09)
		if rx_r > s.x * 0.585:
			CcDraw.draw_rivet(_right_wing, Vector2(rx_r, rail_h * 0.5), 2.4, true)
		if rx_r > s.x * 0.455:
			CcDraw.draw_rivet(_right_wing, Vector2(rx_r, s.y - rail_h * 0.5), 2.4, true)

	_right_wing.draw_line(poly[0], poly[3], Color(edge_c.r, edge_c.g, edge_c.b, 0.34), 10.0, true)
	_right_wing.draw_line(poly[0], poly[3], edge_c, 4.5, true)


func _draw_lightning_slash() -> void:
	var s: Vector2 = _slash_ctrl.size
	if s.x <= 1.0:
		return
	var c: Vector2 = s * 0.5
	var live_on: bool = (not _instant_qa) and _live_anim
	var reduce_fl: bool = _is_reduce_flash()
	var flick_step: int = int(floor(_anim_t * 24.0)) if live_on else 0
	var jitter_amp: float = 0.0
	if live_on:
		jitter_amp = 2.6 if reduce_fl else 7.2
	var glow_flick: float = 1.0
	if live_on and not reduce_fl:
		glow_flick = 0.84 + 0.24 * (0.5 + 0.5 * sin(_anim_t * 42.0))

	# 12 Radial Clash Wedges + Confrontation Shock-Rings radiating behind the central VS emblem
	var wedge_rot: float = (_anim_t * 0.35) if live_on else 0.0
	_slash_ctrl.draw_circle(c, 136.0, Color(0.98, 0.78, 0.14, 0.13 * glow_flick))
	for wi: int in range(12):
		var wang: float = float(wi) * (TAU / 12.0) + 0.13 + wedge_rot
		var wlen: float = 218.0 if wi % 2 == 0 else 156.0
		var half_a: float = 0.068 if wi % 2 == 0 else 0.046
		var wcol: Color = Color(0.99, 0.88, 0.32, 0.24)
		if cos(wang) < -0.25 and wi % 2 == 1:
			wcol = Color(0.22, 0.74, 0.97, 0.22)
		elif cos(wang) > 0.25 and wi % 2 == 1:
			wcol = Color(0.96, 0.32, 0.38, 0.22)
		var wedge: PackedVector2Array = PackedVector2Array([
			c,
			c + Vector2(cos(wang - half_a), sin(wang - half_a)) * wlen,
			c + Vector2(cos(wang + half_a), sin(wang + half_a)) * wlen,
		])
		_slash_ctrl.draw_colored_polygon(wedge, wcol)
	_slash_ctrl.draw_arc(c, 118.0, 0.0, TAU, 48, Color(0.98, 0.82, 0.22, 0.52), 2.8, true)
	_slash_ctrl.draw_arc(c, 156.0, 0.0, TAU, 48, Color(0.98, 0.96, 0.78, 0.28), 1.8, true)

	# Live pulsing VS shockwave rings during hold window after slam
	if live_on and _slam_landed:
		for ring_i: int in range(2):
			var u: float = fposmod(_anim_t * 1.85 + float(ring_i) * 0.5, 1.0)
			var inv: float = 1.0 - u
			var rad: float = lerpf(88.0, 228.0, ease(u, 0.45))
			var ring_a: float = inv * (0.30 if reduce_fl else 0.56)
			var ring_col: Color = Color(0.99, 0.86, 0.26, ring_a) if ring_i == 0 else Color(0.99, 0.96, 0.78, ring_a * 0.82)
			_slash_ctrl.draw_arc(c, rad, 0.0, TAU, 48, ring_col, lerpf(4.2, 1.1, u), true)

	var top_p: Vector2 = Vector2(s.x * 0.565, -8.0)
	var bot_p: Vector2 = Vector2(s.x * 0.435, s.y + 8.0)
	var bolt_base_off: Array[float] = [8.0, -9.0, 5.0, -8.0, 9.0]
	var bolt_fracs: Array[float] = [0.18, 0.34, 0.50, 0.66, 0.84]
	var bolt: PackedVector2Array = PackedVector2Array([top_p])
	for bi: int in range(bolt_fracs.size()):
		var jx: float = sin(float(flick_step * 17 + bi * 11)) * jitter_amp if live_on else 0.0
		var jy: float = cos(float(flick_step * 13 + bi * 7)) * (jitter_amp * 0.45) if live_on else 0.0
		bolt.append(top_p.lerp(bot_p, bolt_fracs[bi]) + Vector2(bolt_base_off[bi] + jx, jy))
	bolt.append(bot_p)

	# 6 Crackling Forked Sub-Arcs splitting off the main diagonal lightning trunk
	var sub_arcs: Array[PackedVector2Array] = [
		PackedVector2Array([bolt[1], bolt[1] + Vector2(-42.0, 26.0), bolt[1] + Vector2(-78.0, 18.0), bolt[1] + Vector2(-114.0, 44.0)]),
		PackedVector2Array([bolt[1], bolt[1] + Vector2(46.0, 32.0), bolt[1] + Vector2(88.0, 24.0), bolt[1] + Vector2(124.0, 52.0)]),
		PackedVector2Array([bolt[2], bolt[2] + Vector2(-54.0, -18.0), bolt[2] + Vector2(-96.0, -4.0), bolt[2] + Vector2(-138.0, -24.0)]),
		PackedVector2Array([bolt[3], bolt[3] + Vector2(68.0, -24.0), bolt[3] + Vector2(114.0, -8.0), bolt[3] + Vector2(152.0, -28.0)]),
		PackedVector2Array([bolt[4], bolt[4] + Vector2(-58.0, 24.0), bolt[4] + Vector2(-102.0, 14.0), bolt[4] + Vector2(-142.0, 38.0)]),
		PackedVector2Array([bolt[5], bolt[5] + Vector2(48.0, -22.0), bolt[5] + Vector2(92.0, -12.0), bolt[5] + Vector2(128.0, -34.0)]),
	]
	for sa_idx: int in range(sub_arcs.size()):
		var arc_pts: PackedVector2Array = sub_arcs[sa_idx]
		var sa_alpha: float = 1.0
		if live_on:
			var jitter_tip: Vector2 = Vector2(
				sin(float(flick_step * 19 + sa_idx * 9)) * jitter_amp * 0.8,
				cos(float(flick_step * 23 + sa_idx * 5)) * jitter_amp * 0.65,
			)
			arc_pts[2] += jitter_tip * 0.55
			arc_pts[3] += jitter_tip
			if not reduce_fl:
				sa_alpha = 0.64 + 0.36 * (0.5 + 0.5 * sin(float(flick_step * 7 + sa_idx * 13)))
		var glow_c: Color = Color(0.22, 0.74, 0.97, 0.36 * sa_alpha) if sa_idx % 2 == 0 else Color(0.96, 0.42, 0.24, 0.36 * sa_alpha)
		_slash_ctrl.draw_polyline(arc_pts, Color(0.035, 0.027, 0.059, sa_alpha), 5.2, true)
		_slash_ctrl.draw_polyline(arc_pts, glow_c, 9.5, true)
		_slash_ctrl.draw_polyline(arc_pts, Color(0.98, 0.80, 0.082, sa_alpha), 2.8, true)
		_slash_ctrl.draw_polyline(arc_pts, Color(0.996, 0.976, 0.765, sa_alpha), 1.3, true)

	_slash_ctrl.draw_polyline(bolt, Color("#09070F"), 10.5, true)
	_slash_ctrl.draw_polyline(bolt, Color(0.96, 0.62, 0.04, 0.44 * glow_flick), 19.0 * glow_flick, true)
	_slash_ctrl.draw_polyline(bolt, Color("#FACC15"), 6.8, true)
	_slash_ctrl.draw_polyline(bolt, Color("#FEF9C3"), 2.6, true)

	# Docked golden burst sparks around clash center
	for i: int in range(SPARK_COUNT):
		var a: float = float(i) * TAU / float(SPARK_COUNT) + 0.18 + (wedge_rot * 0.6)
		var dir: Vector2 = Vector2(cos(a), sin(a))
		var dist: float = 104.0 + float((i * 29) % 58) + (sin(_anim_t * 5.0 + float(i)) * 6.0 if live_on else 0.0)
		var sp: Vector2 = c + dir * dist
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		var r_s: float = 6.5 if i % 2 == 0 else 4.5
		var d_pts: PackedVector2Array = PackedVector2Array([
			sp + dir * r_s * 1.9,
			sp + perp * r_s * 0.7,
			sp - dir * r_s * 1.4,
			sp - perp * r_s * 0.7,
		])
		_slash_ctrl.draw_colored_polygon(d_pts, Color("#FEF9C3") if i % 2 == 0 else Color("#FACC15"))


func _draw_vs_emblem() -> void:
	var c: Vector2 = _vs_emblem.size * 0.5
	# Crossed golden blades behind VS octagon
	for sx: float in [-1.0, 1.0]:
		var hilt: Vector2 = c + Vector2(-sx * 64.0, 52.0)
		var tip: Vector2 = c + Vector2(sx * 68.0, -56.0)
		_vs_emblem.draw_line(hilt, tip, Color("#09070F"), 11.0, true)
		_vs_emblem.draw_line(hilt, tip, Color("#E2E8F0"), 6.0, true)
		_vs_emblem.draw_circle(hilt, 7.5, Color("#FACC15"))

	var box_r: Rect2 = Rect2(c - Vector2(60.0, 52.0), Vector2(120.0, 104.0))
	CcDraw.draw_beveled_octagon(
		_vs_emblem,
		box_r,
		22.0,
		Color("#B91C1C"),
		Color("#FEF08A"),
		Color("#450A0A"),
		Color("#FACC15"),
		4.0,
		false,
	)
	var f_bold: Font = ThemeFactory.font_bold()
	if f_bold != null:
		_vs_emblem.draw_string_outline(f_bold, Vector2(0.0, c.y + 18.0), "VS", HORIZONTAL_ALIGNMENT_CENTER, _vs_emblem.size.x, 52, 8, Color("#09070F"))
		_vs_emblem.draw_string(f_bold, Vector2(0.0, c.y + 18.0), "VS", HORIZONTAL_ALIGNMENT_CENTER, _vs_emblem.size.x, 52, Color("#FEF08A"))


static func _draw_vn_flag(ci: CanvasItem, rect: Rect2) -> void:
	ci.draw_rect(Rect2(rect.position + Vector2(0.0, 2.0), rect.size), Color(0.0, 0.0, 0.0, 0.5))
	ci.draw_rect(rect, Color("#DA251D"))
	ci.draw_rect(rect, Color("#FACC15"), false, 1.6)
	var c: Vector2 = rect.get_center()
	var r_out: float = minf(rect.size.x, rect.size.y) * 0.34
	var r_in: float = r_out * 0.39
	var star: PackedVector2Array = PackedVector2Array()
	for i: int in range(10):
		var ang: float = -PI * 0.5 + float(i) * (PI / 5.0)
		var rad: float = r_out if i % 2 == 0 else r_in
		star.append(c + Vector2(cos(ang), sin(ang)) * rad)
	ci.draw_colored_polygon(star, Color("#FFFF00"))


static func _pick_top_heroes(cards: Array, fallback: Array, priority_first: String = "") -> Array[String]:
	var unique_ids: Array[String] = []
	for src: Array in [cards, fallback]:
		for item: Variant in src:
			var cid: String = str((item as Dictionary).get("id", "")) if item is Dictionary else str(item)
			if cid == "" or DrawDeck.is_spell_id(cid) or unique_ids.has(cid):
				continue
			if GameData != null and GameData.get_hero(cid).is_empty():
				continue
			unique_ids.append(cid)
		if unique_ids.size() >= 3:
			break
	if priority_first != "" and not DrawDeck.is_spell_id(priority_first) and (GameData == null or not GameData.get_hero(priority_first).is_empty()):
		unique_ids.erase(priority_first)
	unique_ids.sort_custom(func(a: String, b: String) -> bool:
		var ca: int = int(GameData.get_hero(a).get("cost", 0)) if GameData != null else 0
		var cb: int = int(GameData.get_hero(b).get("cost", 0)) if GameData != null else 0
		return ca > cb
	)
	if priority_first != "" and not DrawDeck.is_spell_id(priority_first) and (GameData == null or not GameData.get_hero(priority_first).is_empty()):
		unique_ids.push_front(priority_first)
	var out: Array[String] = []
	for i: int in range(mini(3, unique_ids.size())):
		out.append(unique_ids[i])
	return out
