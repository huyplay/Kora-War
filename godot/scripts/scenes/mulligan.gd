extends Node3D
## UI-baseline Opening-Hand Mulligan over dimmed 3D Castle Arena with Side Pillars,
## Gold Ribbon Header, Castle Crush Rarity Cards, and Octagonal Emerald CTA.

const HDRI_PATH := "res://assets/hdri/sky_1k.hdr"
const CcVsIntro := preload("res://scripts/ui/widgets/cc_vs_intro.gd")
const LEGACY_MULLIGAN_HINT := "Chạm thẻ chi phí cao để đổi bài · Giữ lì thẻ để xem chi tiết Kỹ năng"
const DEFAULT_MULLIGAN_HINT := "Chạm hoặc vuốt lên/xuống thẻ để đổi bài · Giữ lì thẻ để xem chi tiết Kỹ năng"

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var sun: DirectionalLight3D = get_node_or_null("Sun") as DirectionalLight3D
@onready var cam: Camera3D = $Camera3D
@onready var arena: ArenaBuilder = $Arena
@onready var root_ui: Control = $UILayer/RootUI

var selected_uids: Array[int] = []
var _sim: BattleSim
var _time_left: float = 15.0
var _confirmed: bool = false
var _max_swap: int = 2

var _card_views: Array[CardView] = []
var _header_bar: CcHeaderBar
var _banner_ribbon: CcRibbonHeader
var _hint_lbl: Label
var _timer_lbl: Label
var _timer_crystal: CcManaCrystal
var _swap_count_lbl: Label
var _avg_mana_lbl: Label
var _hand_curve_ctrl: Control
var _hand_mana_buckets: Array[int] = [0, 0, 0, 0]
var _confirm_btn: CcBevelButton
var _tooltip: CardTooltip
var _toast_lbl: Label
var _toast_tw: Tween
var _orbit_t: float = 0.0
var _rim_light: DirectionalLight3D = null


func _ready() -> void:
	_setup_env()
	if GameData != null and not GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.connect(_on_content_reloaded)
	_ensure_battle()
	var gp: Dictionary = GameData.content.get("gameplay", {}) as Dictionary
	var board: Dictionary = gp.get("board", LaneSpace.DEFAULT_SPACE) as Dictionary
	arena.build(board, null)
	_max_swap = int((gp.get("deck", {}) as Dictionary).get("mulligan", 2))
	_time_left = float((gp.get("match", {}) as Dictionary).get("openingSeconds", 15))

	_build_ui()

	if QA != null and QA.active and _sim != null:
		var hand: Array = _sim.hands[0]
		for i: int in range(mini(2, hand.size())):
			selected_uids.append(int((hand[i] as Dictionary)["uid"]))
	_refresh_cards()
	if QA != null and QA.active and QA.scenario == "mulligan-flip":
		_apply_qa_mulligan_flip(false)
		_refresh_qa_mulligan_flip_deferred()
	elif QA != null and QA.active and QA.scenario == "vs-intro":
		_show_vs_intro(Callable(), true)


func _process(delta: float) -> void:
	_orbit_t += delta
	if cam != null:
		var sway_x: float = sin(_orbit_t * 0.45) * 1.65
		cam.look_at_from_position(Vector3(sway_x, 19.5, 15.8), Vector3(0.0, 0.0, 0.8), Vector3.UP)
	if _confirmed or (QA != null and QA.active):
		return
	_time_left -= delta
	var secs_left: int = maxi(0, int(ceil(_time_left)))
	if _timer_lbl != null:
		_timer_lbl.text = "Xuất trận sau %ds" % secs_left
	if _timer_crystal != null:
		_timer_crystal.set_state(secs_left, true, false)
	if _time_left <= 0.0:
		confirm()


func _exit_tree() -> void:
	if GameData != null and GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.disconnect(_on_content_reloaded)
	HeroModel.clear_cached_shaders()


func _on_content_reloaded(_revision: int = -1) -> void:
	_setup_env()
	_refresh_copy_labels()


func _copy_cfg() -> Dictionary:
	if GameData != null:
		return GameData.meta().get("copy", {}) as Dictionary
	return {}


static func _resolve_mulligan_hint(copy_cfg: Dictionary) -> String:
	var raw_h: String = str(copy_cfg.get("mulliganHint", "")).strip_edges()
	if raw_h == "" or raw_h == LEGACY_MULLIGAN_HINT:
		return DEFAULT_MULLIGAN_HINT
	return raw_h


func _mobile_touch_scale() -> float:
	if GameData != null and GameData.has_method("combat_ui"):
		var cui: Dictionary = GameData.combat_ui()
		return clampf(float(cui.get("mobileTouchScale", 1.0)), 0.85, 1.35)
	return 1.0


func _apply_qa_mulligan_flip(recapture: bool) -> void:
	if _card_views.size() > 0 and is_instance_valid(_card_views[0]):
		if recapture:
			_card_views[0].reset_flip_3d()
		_card_views[0].set_flip_3d(0.36, 0.0, 0.07, 1.0, 1.0, false)
	if _card_views.size() > 1 and is_instance_valid(_card_views[1]):
		if recapture:
			_card_views[1].reset_flip_3d()
		_card_views[1].set_flip_3d(0.68, 0.0, -0.06, 1.0, 1.0, false)


func _refresh_qa_mulligan_flip_deferred() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_apply_qa_mulligan_flip(true)


func _refresh_copy_labels() -> void:
	var copy_cfg: Dictionary = _copy_cfg()
	var title_txt: String = str(copy_cfg.get("mulliganTitle", "CHUẨN BỊ XUẤT TRẬN"))
	var banner_txt: String = str(copy_cfg.get("mulliganBanner", "CHỌN BÀI KHỞI ĐẦU TRẬN ĐẤU"))
	var hint_txt: String = _resolve_mulligan_hint(copy_cfg)
	var cta_txt: String = str(copy_cfg.get("mulliganReadyCta", "XUẤT TRẬN NGAY!"))
	if _header_bar != null:
		_header_bar.refresh_from_session(title_txt)
	if _banner_ribbon != null:
		_banner_ribbon.title_text = banner_txt
		_banner_ribbon.queue_redraw()
	if _hint_lbl != null:
		_hint_lbl.text = hint_txt
	if _confirm_btn != null and not _confirmed:
		_confirm_btn.text = cta_txt
		_confirm_btn.queue_redraw()


func _setup_env() -> void:
	var env_cfg: Dictionary = {}
	var map_cfg: Dictionary = {}
	if GameData != null:
		env_cfg = GameData.presentation().get("environment", {}) as Dictionary
		map_cfg = GameData.map_cfg()

	if world_env != null and world_env.environment != null:
		var env: Environment = world_env.environment
		if env.sky == null:
			env.sky = Sky.new()
		if ResourceLoader.exists(HDRI_PATH):
			var hdr_tex: Texture2D = load(HDRI_PATH) as Texture2D
			if hdr_tex != null:
				var pano: PanoramaSkyMaterial = PanoramaSkyMaterial.new()
				pano.panorama = hdr_tex
				env.sky.sky_material = pano
			else:
				env.sky.sky_material = ProceduralSkyMaterial.new()
		else:
			env.sky.sky_material = ProceduralSkyMaterial.new()
		env.tonemap_mode = Environment.TONE_MAPPER_AGX
		env.tonemap_exposure = float(map_cfg.get("exposure", 1.25))
		env.background_energy_multiplier = float(env_cfg.get("skyEnergy", 0.95))
		env.ambient_light_color = Color(str(env_cfg.get("ambientColor", "#8B7EC8")))
		env.ambient_light_energy = float(env_cfg.get("ambientEnergy", 0.85))
		env.fog_enabled = bool(env_cfg.get("fogEnabled", true))
		env.fog_light_color = Color(str(env_cfg.get("fogColor", "#1A1124")))
		env.fog_density = float(env_cfg.get("fogDensity", 0.0075))
		env.fog_sky_affect = 0.22
		env.glow_enabled = bool(env_cfg.get("glowEnabled", true))
		env.glow_intensity = float(env_cfg.get("glowIntensity", 0.48))
		env.glow_bloom = float(env_cfg.get("glowBloom", 0.16))
		env.glow_hdr_threshold = float(env_cfg.get("glowHdrThreshold", 0.88))

	var sun_pitch: float = float(env_cfg.get("sunPitchDeg", 50.0))
	var sun_yaw: float = float(env_cfg.get("sunYawDeg", -30.0))
	if sun != null:
		sun.light_color = Color(str(env_cfg.get("sunColor", "#FFF2D6")))
		sun.light_energy = float(env_cfg.get("sunEnergy", 1.38))
		sun.rotation_degrees = Vector3(-absf(sun_pitch), sun_yaw, 0.0)
		if Session != null:
			var low_q: bool = str(Session.get_settings().get("quality", "high")) == "low"
			sun.shadow_enabled = not low_q

	if _rim_light == null:
		_rim_light = get_node_or_null("SkyRimLight") as DirectionalLight3D
	if _rim_light == null:
		_rim_light = DirectionalLight3D.new()
		_rim_light.name = "SkyRimLight"
		_rim_light.shadow_enabled = false
		add_child(_rim_light)
	_rim_light.light_color = Color(str(env_cfg.get("rimColor", "#7DD3FC")))
	_rim_light.light_energy = float(env_cfg.get("rimEnergy", 0.48))
	_rim_light.rotation_degrees = Vector3(-25.0, sun_yaw + 180.0, 0.0)

	if cam != null:
		cam.look_at_from_position(Vector3(0.0, 20.0, 16.0), Vector3(0.0, 0.0, 1.0), Vector3.UP)


func _ensure_battle() -> void:
	if Session != null and Session.active_battle != null and Session.active_battle.phase == "ready":
		_sim = Session.active_battle
		if PvpClient != null and PvpClient.is_room_active() and not PvpClient.latest_state.is_empty():
			_sync_hand_from_pvp(PvpClient.latest_state)
		return
	var p_deck: Array = Session.pending_player_deck if (Session != null and not Session.pending_player_deck.is_empty()) else (Session.get_deck() if Session != null else GameData.default_arena_deck.duplicate())
	var e_deck: Array = Session.pending_enemy_deck if (Session != null and not Session.pending_enemy_deck.is_empty()) else GameData.enemy_arena_deck.duplicate()
	var seed_val: int = 2026 if (QA != null and QA.active) else (Session.match_seed if Session != null else 20261013)
	var diff: String = Session.effective_difficulty() if Session != null else "normal"
	_sim = BattleFactory.arena_battle(p_deck, GameData.content, seed_val, e_deck, diff)
	if PvpClient != null and PvpClient.is_room_active() and not PvpClient.latest_state.is_empty():
		_sim.ai_enabled = false
		_sync_hand_from_pvp(PvpClient.latest_state)
	if Session != null:
		Session.active_replay = {}
		Session.last_match_meta = {
			"seed": seed_val,
			"playerDeck": p_deck.duplicate(),
			"enemyDeck": e_deck.duplicate(),
			"difficulty": diff,
			"mulligan": [],
		}
		Session.active_battle = _sim


func _sync_hand_from_pvp(st: Dictionary) -> void:
	if _sim == null:
		return
	var h_raw: Variant = st.get("hands", null)
	if h_raw is Array and (h_raw as Array).size() > 0:
		(_sim.hands[0] as Array).clear()
		for c_var: Variant in ((h_raw as Array)[0] as Array):
			(_sim.hands[0] as Array).append(c_var as Dictionary)


func _build_ui() -> void:
	root_ui.theme = ThemeFactory.build()
	var copy_cfg: Dictionary = (GameData.meta().get("copy", {}) as Dictionary) if GameData != null else {}
	var title_txt: String = str(copy_cfg.get("mulliganTitle", "CHUẨN BỊ XUẤT TRẬN"))
	var banner_txt: String = str(copy_cfg.get("mulliganBanner", "CHỌN BÀI KHỞI ĐẦU TRẬN ĐẤU"))
	var hint_txt: String = _resolve_mulligan_hint(copy_cfg)
	var cta_txt: String = str(copy_cfg.get("mulliganReadyCta", "XUẤT TRẬN NGAY!"))
	var touch_scale: float = _mobile_touch_scale()

	var vignette: Control = Control.new()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.clip_contents = true
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.draw.connect(_draw_spotlight_vignette.bind(vignette))
	root_ui.add_child(vignette)

	root_ui.add_child(CcSidePillars.new(0, 1, 58.0))

	var hdr: CcHeaderBar = CcHeaderBar.new(true, title_txt)
	_header_bar = hdr
	hdr.refresh_from_session(title_txt)
	hdr.left_pressed.connect(func() -> void:
		if PvpClient == null or not PvpClient.is_room_active():
			if Session != null:
				Session.active_battle = null
			Router.go("lobby")
	)
	root_ui.add_child(hdr)

	var cc: CenterContainer = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.offset_top = 48.0
	root_ui.add_child(cc)

	var modal: PanelContainer = PanelContainer.new()
	modal.custom_minimum_size = Vector2(948.0, 526.0)
	var modal_sb: StyleBoxFlat = ThemeFactory.violet_modal_style()
	modal_sb.bg_color = Color("#2A2142DF")
	modal.add_theme_stylebox_override("panel", modal_sb)
	cc.add_child(modal)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	modal.add_child(vb)

	var rivets_ov: Control = Control.new()
	rivets_ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rivets_ov.draw.connect(func() -> void:
		var ms: Vector2 = rivets_ov.size
		for rp: Vector2 in [Vector2(-4.0, -4.0), Vector2(ms.x + 4.0, -4.0), Vector2(-4.0, ms.y + 4.0), Vector2(ms.x + 4.0, ms.y + 4.0)]:
			CcDraw.draw_rivet(rivets_ov, rp, 4.2, true)
	)
	modal.add_child(rivets_ov)

	# Top Ribbon + 3D Timer Crystal Row
	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_hb.add_theme_constant_override("separation", 14)
	vb.add_child(top_hb)

	var swap_pill: PanelContainer = PanelContainer.new()
	swap_pill.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#2B2344"), Color("#FACC15"), Color("#151024"), 2, 8, 12, 6))
	top_hb.add_child(swap_pill)
	_swap_count_lbl = Label.new()
	_swap_count_lbl.text = "Đổi bài: 0/%d" % _max_swap
	_swap_count_lbl.add_theme_font_size_override("font_size", 15)
	_swap_count_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
	swap_pill.add_child(_swap_count_lbl)

	var rib: CcRibbonHeader = CcRibbonHeader.new(banner_txt, "gold")
	_banner_ribbon = rib
	rib.custom_minimum_size = Vector2(476.0, 42.0)
	top_hb.add_child(rib)

	var timer_hb: HBoxContainer = HBoxContainer.new()
	timer_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	timer_hb.add_theme_constant_override("separation", 6)
	top_hb.add_child(timer_hb)

	_timer_crystal = CcManaCrystal.new(int(ceil(_time_left)), true)
	_timer_crystal.custom_minimum_size = Vector2(42.0, 42.0)
	_timer_crystal.font_px = 16
	timer_hb.add_child(_timer_crystal)

	_timer_lbl = Label.new()
	_timer_lbl.text = "Xuất trận sau %ds" % int(ceil(_time_left))
	_timer_lbl.add_theme_font_size_override("font_size", 14)
	_timer_lbl.add_theme_color_override("font_color", Color("#BAE6FD"))
	timer_hb.add_child(_timer_lbl)

	var sub: Label = Label.new()
	_hint_lbl = sub
	sub.text = hint_txt
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", Color("#E2E8F0"))
	sub.add_theme_font_size_override("font_size", 15)
	vb.add_child(sub)

	# 6-Card Hand Pedestal Row with top clearance for -16px swap lift + protruding Mana Crystal
	var hand_pad: MarginContainer = MarginContainer.new()
	hand_pad.add_theme_constant_override("margin_top", 18)
	vb.add_child(hand_pad)

	var hand_row: HBoxContainer = HBoxContainer.new()
	hand_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hand_row.add_theme_constant_override("separation", 12)
	hand_pad.add_child(hand_row)

	var hand: Array = _sim.hands[0] if _sim != null else []
	var total_cost: float = 0.0
	for idx_c: int in range(hand.size()):
		var c: Dictionary = hand[idx_c] as Dictionary
		var cid: String = str(c["id"])
		var cuid: int = int(c["uid"])

		var slot_vb: VBoxContainer = VBoxContainer.new()
		slot_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		slot_vb.add_theme_constant_override("separation", 6)
		hand_row.add_child(slot_vb)

		var cv: CardView = CardView.new()
		slot_vb.add_child(cv)
		cv.setup(cid, cuid, false, Vector2(124.0, 166.0))
		cv.pivot_offset = Vector2(62.0, 83.0)
		cv.set_interactive(true)
		cv.enable_touch_tilt = true
		cv.swipe_axes_mask = Vector2(0.0, 1.0)
		cv.tapped.connect(func(card: CardView) -> void: toggle_swap(card.card_uid))
		cv.swiped.connect(func(card: CardView, dir: Vector2, _velocity_px_s: float) -> void:
			var swipe_dir: float = -1.0 if dir.y < 0.0 else 1.0
			toggle_swap(card.card_uid, 1.0, swipe_dir)
		)
		cv.long_pressed.connect(func(card: CardView) -> void:
			if _tooltip != null:
				_tooltip.show_for(card.card_id)
		)
		_card_views.append(cv)
		total_cost += float(cv.cost)

		# Staggered 3D deal-in flip animation when entering Mulligan interactively
		if (QA == null or not QA.active) and DisplayServer.get_name() != "headless":
			UiFx.play_card_flip_3d(cv, { "delay": float(idx_c) * 0.055 })

		# Origin / Spell Category Pill under card (Role icon is already on CardView top-right)
		var tag_pill: PanelContainer = PanelContainer.new()
		var is_sp: bool = DrawDeck.is_spell_id(cid)
		var tag_col: Color = Color("#38BDF8")
		var tag_txt: String = "Phép Chiến Thuật"
		var icon_group: String = "stat"
		var icon_key: String = "mana"
		if is_sp:
			var sp_cfg: Dictionary = GameData.arena_spell(cid) if GameData != null else {}
			var tgt: String = str(sp_cfg.get("target", ""))
			if tgt == "enemy":
				tag_txt = "Phép Sát Thương"
				tag_col = Color("#F97316")
			elif tgt == "ally":
				tag_txt = "Phép Hỗ Trợ"
				tag_col = Color("#22C55E")
		else:
			var h_cfg: Dictionary = GameData.get_hero(cid) if GameData != null else {}
			var orig_id: String = str(h_cfg.get("origin", "dawn"))
			var orig_meta: Dictionary = (GameData.traits_origins.get(orig_id, {}) as Dictionary) if GameData != null else {}
			tag_txt = str(orig_meta.get("name", orig_id))
			tag_col = Color(str(orig_meta.get("color", "#FACC15")))
			icon_group = "origin"
			icon_key = orig_id
		tag_pill.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#141024E8"), tag_col))
		tag_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		slot_vb.add_child(tag_pill)

		var rp_hb: HBoxContainer = HBoxContainer.new()
		rp_hb.alignment = BoxContainer.ALIGNMENT_CENTER
		rp_hb.add_theme_constant_override("separation", 4)
		tag_pill.add_child(rp_hb)
		rp_hb.add_child(CcIcons.make_control(icon_group, icon_key, Vector2(14.0, 14.0), false))
		var rl: Label = Label.new()
		rl.text = tag_txt
		rl.add_theme_font_size_override("font_size", 11)
		rl.add_theme_color_override("font_color", tag_col.lightened(0.28))
		rp_hb.add_child(rl)

	# Footer Row: Average Mana + Compact 4-Bar Opening Hand Mana Curve Badge + Emerald Battle CTA
	var foot_hb: HBoxContainer = HBoxContainer.new()
	foot_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	foot_hb.add_theme_constant_override("separation", 22)
	vb.add_child(foot_hb)

	var mana_info_p: PanelContainer = PanelContainer.new()
	mana_info_p.add_theme_stylebox_override("panel", ThemeFactory.stat_row_style())
	mana_info_p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot_hb.add_child(mana_info_p)

	var mana_info_hb: HBoxContainer = HBoxContainer.new()
	mana_info_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	mana_info_hb.add_theme_constant_override("separation", 10)
	mana_info_p.add_child(mana_info_hb)

	_avg_mana_lbl = Label.new()
	_avg_mana_lbl.add_theme_font_size_override("font_size", 15)
	_avg_mana_lbl.add_theme_color_override("font_color", Color("#7DD3FC"))
	mana_info_hb.add_child(_avg_mana_lbl)

	_hand_curve_ctrl = Control.new()
	_hand_curve_ctrl.custom_minimum_size = Vector2(96.0, 32.0)
	_hand_curve_ctrl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hand_curve_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hand_curve_ctrl.draw.connect(_draw_hand_mana_curve)
	mana_info_hb.add_child(_hand_curve_ctrl)

	_update_avg_mana_label()

	_confirm_btn = CcBevelButton.new(cta_txt, "green", 18.0)
	_confirm_btn.set_sparkle(true)
	_confirm_btn.custom_minimum_size = Vector2(310.0, maxf(72.0, round(72.0 * touch_scale)))
	_confirm_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_confirm_btn.add_theme_font_size_override("font_size", 25)
	_confirm_btn.pressed.connect(confirm)
	foot_hb.add_child(_confirm_btn)

	_toast_lbl = Label.new()
	_toast_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_lbl.offset_top = 68.0
	_toast_lbl.offset_left = -260.0
	_toast_lbl.offset_right = 260.0
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.modulate.a = 0.0
	_toast_lbl.add_theme_color_override("font_color", Color("#FCA5A5"))
	root_ui.add_child(_toast_lbl)

	_tooltip = CardTooltip.new()
	root_ui.add_child(_tooltip)


func toggle_swap(uid: int, p_axis: float = 1.0, p_dir: float = 0.0) -> bool:
	var adding: bool = not selected_uids.has(uid)
	if not adding:
		selected_uids.erase(uid)
	else:
		if selected_uids.size() >= _max_swap:
			_show_toast("Chỉ được đổi tối đa %d thẻ." % _max_swap)
			return false
		selected_uids.append(uid)
	var use_axis: float = p_axis
	var use_dir: float = p_dir if not is_zero_approx(p_dir) else (-1.0 if adding else 1.0)
	_animate_card_flip(uid, use_axis, use_dir)
	return true


func _animate_card_flip(uid: int, use_axis: float = 1.0, use_dir: float = 1.0) -> void:
	var is_instant: bool = (QA != null and QA.active) or DisplayServer.get_name() == "headless"
	if is_instant:
		_refresh_cards()
		return
	var matched_cv: CardView = null
	for cv: CardView in _card_views:
		if cv.card_uid == uid:
			matched_cv = cv
			break
	if matched_cv == null or not is_instance_valid(matched_cv):
		_refresh_cards()
		return
	if AudioBus != null:
		AudioBus.play_sfx("res://assets/audio/sfx/ui_click.wav", 0.05, -5.0)
	UiFx.play_card_flip_3d(matched_cv, {
		"axis": use_axis,
		"dir": use_dir,
		"duration": 0.26,
		"on_midpoint": func() -> void:
			if is_inside_tree():
				_refresh_cards()
	})


func _refresh_cards() -> void:
	for cv: CardView in _card_views:
		cv.set_marker("swap" if selected_uids.has(cv.card_uid) else "")
	if _swap_count_lbl != null:
		_swap_count_lbl.text = "Đổi bài: %d/%d" % [selected_uids.size(), _max_swap]
	_update_avg_mana_label()


func _draw_spotlight_vignette(ctrl: Control) -> void:
	var s: Vector2 = ctrl.size
	if s.x <= 4.0 or s.y <= 4.0:
		return
	var c: Vector2 = s * 0.5
	var rx: float = s.x * 0.52
	var ry: float = s.y * 0.52
	var rings: Array[float] = [0.0, 0.22, 0.44, 0.66, 0.85, 1.0, 1.48]
	var sectors: int = 32
	for ri: int in range(rings.size() - 1):
		var u0: float = rings[ri]
		var u1: float = rings[ri + 1]
		var t0: float = clampf(u0, 0.0, 1.0)
		var t1: float = clampf(u1, 0.0, 1.0)
		var a0: float = lerpf(0.24, 0.80, t0 * t0 * (3.0 - 2.0 * t0))
		var a1: float = lerpf(0.24, 0.80, t1 * t1 * (3.0 - 2.0 * t1))
		var col0: Color = Color(0.05, 0.035, 0.10, a0)
		var col1: Color = Color(0.05, 0.035, 0.10, a1)
		for si: int in range(sectors):
			var ang0: float = float(si) * (TAU / float(sectors))
			var ang1: float = float(si + 1) * (TAU / float(sectors))
			var d0: Vector2 = Vector2(cos(ang0) * rx, sin(ang0) * ry)
			var d1: Vector2 = Vector2(cos(ang1) * rx, sin(ang1) * ry)
			if ri == 0:
				ctrl.draw_polygon(
					PackedVector2Array([c, c + d0 * u1, c + d1 * u1]),
					PackedColorArray([col0, col1, col1]),
				)
			else:
				ctrl.draw_polygon(
					PackedVector2Array([c + d0 * u0, c + d1 * u0, c + d1 * u1, c + d0 * u1]),
					PackedColorArray([col0, col0, col1, col1]),
				)


func _draw_hand_mana_curve() -> void:
	if _hand_curve_ctrl == null:
		return
	var sz: Vector2 = _hand_curve_ctrl.size
	if sz.x < 24.0 or sz.y < 18.0:
		return
	var box_pts: PackedVector2Array = CcDraw.chamfer_poly(Rect2(Vector2.ZERO, sz), 5.0)
	CcDraw.draw_grad_poly(_hand_curve_ctrl, box_pts, Color("#132136F0"), Color("#0A101EF2"))
	_hand_curve_ctrl.draw_polyline(CcDraw.close_polyline(box_pts), Color("#38BDF8"), 1.3, true)

	var max_b: int = 1
	for b_v: int in _hand_mana_buckets:
		max_b = maxi(max_b, b_v)
	var labels: Array[String] = ["1-2", "3", "4", "5+"]
	var pad_x: float = 4.0
	var col_w: float = (sz.x - pad_x * 2.0) / 4.0
	var bar_bot: float = sz.y - 10.5
	var bar_max_h: float = maxf(4.0, bar_bot - 10.0)
	var f: Font = ThemeFactory.font_bold()

	for i: int in range(4):
		var v: int = _hand_mana_buckets[i]
		var col_x: float = pad_x + float(i) * col_w
		var bw: float = maxf(6.0, col_w - 6.0)
		var bx: float = col_x + (col_w - bw) * 0.5
		var bh: float = maxf(2.5, bar_max_h * (float(v) / float(max_b))) if v > 0 else 2.0
		var by: float = bar_bot - bh
		var br: Rect2 = Rect2(bx, by, bw, bh)
		if v > 0:
			CcDraw.draw_grad_poly(
				_hand_curve_ctrl,
				PackedVector2Array([br.position, Vector2(br.end.x, br.position.y), br.end, Vector2(br.position.x, br.end.y)]),
				Color("#FDE047"),
				Color("#06B6D4"),
			)
			_hand_curve_ctrl.draw_rect(br, Color("#7DD3FC"), false, 1.0)
		else:
			_hand_curve_ctrl.draw_rect(br, Color("#334155"))
		if f != null:
			if v > 0:
				_hand_curve_ctrl.draw_string_outline(f, Vector2(col_x, 9.0), str(v), HORIZONTAL_ALIGNMENT_CENTER, col_w, 8, 2, Color("#09070F"))
				_hand_curve_ctrl.draw_string(f, Vector2(col_x, 9.0), str(v), HORIZONTAL_ALIGNMENT_CENTER, col_w, 8, Color("#FEF08A"))
			_hand_curve_ctrl.draw_string(f, Vector2(col_x, sz.y - 2.0), labels[i], HORIZONTAL_ALIGNMENT_CENTER, col_w, 8, Color("#BAE6FD") if v > 0 else Color("#64748B"))


func _update_avg_mana_label() -> void:
	if _avg_mana_lbl == null:
		return
	var total: float = 0.0
	var count: int = 0
	var has_swaps: bool = not selected_uids.is_empty()
	_hand_mana_buckets = [0, 0, 0, 0]
	for cv: CardView in _card_views:
		if has_swaps and selected_uids.has(cv.card_uid):
			continue
		total += float(cv.cost)
		count += 1
		if cv.cost <= 2:
			_hand_mana_buckets[0] += 1
		elif cv.cost == 3:
			_hand_mana_buckets[1] += 1
		elif cv.cost == 4:
			_hand_mana_buckets[2] += 1
		else:
			_hand_mana_buckets[3] += 1
	var avg: float = (total / float(count)) if count > 0 else 0.0
	if has_swaps:
		_avg_mana_lbl.text = "⚡ Mana giữ lại: %.1f" % avg
	else:
		_avg_mana_lbl.text = "⚡ Mana trung bình: %.1f" % avg
	if _hand_curve_ctrl != null:
		_hand_curve_ctrl.queue_redraw()


func confirm() -> String:
	if _confirmed:
		return ""
	if _sim == null:
		return "Chưa tạo trận đấu."
	if PvpClient != null and PvpClient.is_room_active() and (QA == null or not QA.active):
		_confirmed = true
		_confirm_btn.text = "ĐANG ĐỒNG BỘ PvP..."
		_submit_pvp_mulligan()
		return ""
	var err: String = _sim.mulligan(0, selected_uids)
	if err != "":
		_show_toast(err)
		return err
	if not _sim.mulligan_done[1]:
		_sim.mulligan(1, [])
	_sim.start()
	if Session != null and not Session.last_match_meta.is_empty():
		Session.last_match_meta["mulligan"] = selected_uids.duplicate()
	_confirmed = true
	if AudioBus != null:
		AudioBus.play_sfx("res://assets/audio/sfx/ui_confirm.wav", 0.04, -3.0)
	if not _should_play_vs_intro():
		Router.go("battle")
		return ""
	if _confirm_btn != null:
		_confirm_btn.disabled = true
	_show_vs_intro(func() -> void:
		if is_inside_tree():
			Router.go("battle")
	, false)
	return ""


func _should_play_vs_intro() -> bool:
	if Router.suppress_navigation or (QA != null and QA.active) or OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		return false
	var slam_scale: float = 1.0
	if GameData != null:
		var pres: Dictionary = GameData.presentation()
		var j_var: Variant = pres.get("juice", {})
		if j_var is Dictionary:
			slam_scale = clampf(float((j_var as Dictionary).get("vsIntroSlamScale", 1.0)), 0.0, 2.0)
	return slam_scale > 0.01


func _show_vs_intro(on_done: Callable, instant_qa: bool) -> void:
	var p_cards: Array = []
	var e_cards: Array = []
	if _sim != null:
		if _sim.hands.size() > 0:
			p_cards.append_array(_sim.hands[0] as Array)
		if _sim.decks.size() > 0:
			p_cards.append_array(_sim.decks[0] as Array)
		if _sim.hands.size() > 1:
			e_cards.append_array(_sim.hands[1] as Array)
		if _sim.decks.size() > 1:
			e_cards.append_array(_sim.decks[1] as Array)
	var vs: Control = CcVsIntro.new()
	root_ui.add_child(vs)
	vs.call("setup", p_cards, e_cards)
	vs.call("play_intro", on_done, instant_qa)


func _submit_pvp_mulligan() -> void:
	var err: String = await PvpClient.send_mulligan(selected_uids)
	if not is_inside_tree():
		return
	if err != "":
		_confirmed = false
		if _confirm_btn != null:
			_confirm_btn.disabled = false
			_confirm_btn.text = str(_copy_cfg().get("mulliganReadyCta", "XUẤT TRẬN NGAY!"))
		_show_toast(err)
		return
	if PvpClient != null and not PvpClient.latest_state.is_empty():
		_sync_hand_from_pvp(PvpClient.latest_state)
	if AudioBus != null:
		AudioBus.play_sfx("res://assets/audio/sfx/ui_confirm.wav", 0.04, -3.0)
	if not _should_play_vs_intro():
		Router.go("battle")
		return
	if _confirm_btn != null:
		_confirm_btn.disabled = true
	_show_vs_intro(func() -> void:
		if is_inside_tree():
			Router.go("battle")
	, false)


func _show_toast(msg: String) -> void:
	_toast_lbl.text = msg
	_toast_lbl.modulate.a = 1.0
	if _toast_tw != null:
		_toast_tw.kill()
	_toast_tw = create_tween()
	_toast_tw.tween_interval(0.7)
	_toast_tw.tween_property(_toast_lbl, "modulate:a", 0.0, 0.7)
