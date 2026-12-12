class_name BattleHud
extends Control
## 100% UI-baseline (Castle Crush) Battle HUD:
## - Flanking Blue & Red Royal Banners on Stone Pillars
## - Top Blue/Red Crown Shields + Castle HP Bars (HP centered inside bar) + Trophies + Flags & Fanned Red Enemy Hand
## - Bottom-Left White `...` Emote/Quick-Chat Button (with 6 Phrases + 8 Reaction Emotes Drawer),
##   Pause/Trash Stone Icon, Large 6-sided Mana Crystal + 10 Faceted Mana Gems
## - Bottom-Center 6-Card Hand (desaturated grayscale when unaffordable, lifted active card)
## - Bottom-Right Stacked Blue Deck Pile + Resonance Status
## - Castle Crush Heraldic Victory/Defeat Shield Overlay

const EMOTE_FILES: Array[Array] = [
	["cheer", "res://assets/ui/reactions/cheer.webp"],
	["cry", "res://assets/ui/reactions/cry.webp"],
	["fire", "res://assets/ui/reactions/fire.webp"],
	["wow", "res://assets/ui/reactions/wow.webp"],
	["happy", "res://assets/ui/reactions/happy.webp"],
	["respect", "res://assets/ui/reactions/respect.webp"],
	["heart", "res://assets/ui/reactions/heart.webp"],
	["laugh", "res://assets/ui/reactions/laugh.webp"],
]

const QUICK_PHRASES: Array[String] = [
	"Xin chào!",
	"Chúc may mắn!",
	"Cảm ơn!",
	"Ấy chà!",
	"Đánh hay lắm!",
	"Trận đấu hay!",
]

const QUICK_PHRASE_IDS: Array[String] = [
	"hello",
	"luck",
	"thanks",
	"oops",
	"well-played",
	"good-game",
]

const DEFAULT_EMOJI_TEXT: Dictionary = {
	"happy": "😄",
	"cheer": "🥳",
	"wow": "😮",
	"cry": "😭",
	"laugh": "😂",
	"respect": "👏",
	"fire": "🔥",
	"heart": "💙",
}

const SHADER_MANA_BAR := "res://assets/shaders/ui/mana_bar_fill.gdshader"

var controller: BattleController
var card_drag: CardDrag
var camera_rig: CameraRig
var arena: ArenaBuilder = null

var _safe_margin: MarginContainer
var _ghost_layer: Control
var _top_bar: Control
var _bottom_bar: Control
var _hand_box: HBoxContainer
var _synergy_box: HBoxContainer

var _p_core_bar: ProgressBar
var _p_core_lbl: Label
var _p_crown_ctrl: Control = null
var _p_castle_lvl: int = 5
var _p_name_lbl: Label = null
var _p_trophy_lbl: Label = null
var _e_core_bar: ProgressBar
var _e_core_lbl: Label
var _e_name_lbl: Label = null
var _p_pips: Array[Panel] = []
var _e_pips: Array[Panel] = []
var _pip_sb_ally_alive: StyleBoxFlat = null
var _pip_sb_enemy_alive: StyleBoxFlat = null
var _pip_sb_destroyed: StyleBoxFlat = null
var _last_tower_pip_mask: int = -1
var _enemy_fan_ctrl: Control
var _enemy_hand_count: int = 6
var _timer_lbl: Label
var _last_timer_text: String = ""
var _last_timer_ot: bool = false
var _phase_pill: PanelContainer = null
var _phase_lbl: Label = null
var _phase_track: Control = null
var _last_phase_track_q: int = -1
var _x2_countdown_wrap: CenterContainer = null
var _x2_countdown_pill: PanelContainer = null
var _x2_countdown_lbl: Label = null
var _speed_btn: Button
var _pause_btn: Button
var _cam_btn: Button = null
var _last_cam_modified: bool = false

var _mana_big_crystal: CcManaCrystal
var _mana_max_lbl: Label
var _mana_gems_wrap: Control = null
var _mana_bar_fill: ColorRect = null
var _mana_bar_mat: ShaderMaterial = null
var _mana_gems_hb: HBoxContainer = null
var _mana_x2_glow: Control = null
var _mana_gems: Array[CcManaCrystal] = []
var _last_pacing_id: String = ""
var _last_phase_pill_id: String = ""
var _is_double_mana_phase: bool = false
var _last_drawn_mana_q: int = -1
var _last_drawn_max_mana_q: int = -1
var _last_drawn_x2: bool = false
var _qa_spell_chip: PanelContainer = null
var _qa_spell_chip_lbl: Label = null
var _hand_cards: Array[CardView] = []
var _pulse_btn: Button
var _deck_status_lbl: Label
var _resonance_ready: bool = false
var _resonance_seeded: bool = false
var _res_ready_tw: Tween = null
var perf_profiling: bool = false
var last_hud_usec: int = 0

var _chat_btn: Button
var _emote_drawer: PanelContainer
var _mute_enemy: bool = false
var _emote_bubble: PanelContainer
var _emote_bubble_tw: Tween
var _enemy_emote_bubble: PanelContainer = null
var _enemy_emote_tw: Tween = null
var _comm_sent_count: int = 0
var _last_comm_sent_ms: int = -100000
var _comm_phrase_map: Dictionary = {}
var _comm_custom_emoji_text: Dictionary = {}

var _toast_lbl: Label
var _toast_tw: Tween
var _pause_overlay: ColorRect
var _pause_btns: Array[CcBevelButton] = []
var _end_overlay: ColorRect
var _end_shield: CcHeraldicShield
var _end_btns: HBoxContainer
var _end_ok_btn: CcBevelButton = null
var _cancel_zone_banner: Control = null
var _cancel_zone_lbl: Label = null
var _cancel_in_zone: bool = false
var _cancel_is_spell: bool = false
var _card_tooltip: CardTooltip = null

var _last_whole_mana: int = 0
var _last_syn_ms: int = -1000
var _hand_signature: String = ""
var _last_slot_uids: Array[int] = [-99, -99, -99, -99, -99, -99]
var _hand_draw_tweens: Array[Tween] = [null, null, null, null, null, null]
var _enemy_fan_flash: float = 0.0
var _enemy_fan_tw: Tween = null
var _edge_vignette: Control = null
var _vignette_t: float = 0.0
var _core_hit_flash: float = 0.0
var _spell_edge_col: Color = Color.WHITE
var _spell_edge_alpha: float = 0.0
var _vignette_was_active: bool = false
var _prev_synergy_tiers: Dictionary = {}
var _synergy_hud_seeded: bool = false
var _kill_banner_wrap: CenterContainer = null
var _kill_banner_panel: Control = null
var _kill_banner_tw: Tween = null
var _kill_timestamps: Array[float] = []
var _last_known_kills: int = 0
var _kill_streak_count: int = 0
var _kill_title_text: String = ""
var _kill_sub_text: String = ""
var _kill_victim_id: String = ""
var _ult_splash_wrap: Control = null
var _ult_splash_panel: Control = null
var _ult_portrait_rect: TextureRect = null
var _ult_portrait_frame: Control = null
var _ult_tw: Tween = null
var _last_ult_cutin_ms: int = -10000
var _ult_hero_id: String = ""
var _ult_skill_text: String = ""
var _ult_hero_sub: String = ""
var _ult_accent_col: Color = Color("#F59E0B")
var _ult_lines_alpha: float = 0.0
var _dps_btn: CcBevelButton = null
var _dps_drawer: PanelContainer = null
var _dps_close_btn: CcBevelButton = null
var _dps_rows_vb: VBoxContainer = null
var _herald_wrap: CenterContainer = null
var _herald_rib: CcRibbonHeader = null
var _herald_tw: Tween = null
var _overtime_announced: bool = false
var _first_blood_announced: bool = false

var _boss_bar_wrap: CenterContainer = null
var _boss_bar_ctrl: Control = null
var _boss_mods_wrap: CenterContainer = null
var _boss_mods_box: HBoxContainer = null
var _boss_splash_wrap: Control = null
var _boss_splash_panel: Control = null
var _boss_splash_portrait: TextureRect = null
var _boss_splash_frame: Control = null
var _boss_splash_tw: Tween = null
var _boss_splash_hero_id: String = ""
var _boss_splash_title: String = "BOSS XUẤT HIỆN!"
var _boss_splash_tag: String = "🔥 THỦ LĨNH ẢI"
var _boss_splash_name: String = ""
var _boss_splash_accent: Color = Color("#FACC15")
var _boss_name_text: String = ""
var _boss_hp: float = 0.0
var _boss_trail_hp: float = 0.0
var _boss_max_hp: float = 1.0
var _boss_phase_ratios: Array[float] = []
var _campaign_mode: String = "normal"

var _tut_layer: Control = null
var _tut_panel: PanelContainer = null
var _tut_title_lbl: Label = null
var _tut_body_lbl: Label = null
var _tut_icon_wrap: CenterContainer = null
var _tut_hand: Control = null
var _tut_skip_btn: CcBevelButton = null
var _tut_step: int = 0
var _tut_spawns: int = 0
var _tut_anim_t: float = 0.0
var _tut_active: bool = false

var _replay_wrap: CenterContainer = null
var _replay_bar: PanelContainer = null
var _replay_play_btn: CcBevelButton = null
var _replay_track: Control = null
var _replay_paused: bool = false
var _replay_info_lbl: Label = null
var _replay_spd_btns: Array[CcBevelButton] = []
var _replay_exit_btn: CcBevelButton = null

var _sandbox_toggle_btn: CcBevelButton = null
var _sandbox_drawer: PanelContainer = null
var _sandbox_star: int = 3
var _sandbox_lane: int = 1
var _sandbox_side: int = 0
var _sandbox_target_mode: String = "auto"
var _sandbox_ai_btn: CcBevelButton = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = ThemeFactory.build()
	_build_ui()
	_apply_safe_area()
	var vp: Viewport = get_viewport()
	if vp != null and not vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.connect(_apply_safe_area)

	if QA != null and QA.active and QA.scenario == "battle-emote":
		call_deferred("_toggle_emote_drawer")
	elif QA != null and QA.active and QA.scenario == "battle-dps":
		call_deferred("_open_qa_dps_and_banner")
	elif QA != null and QA.active and QA.scenario == "battle-multikill":
		call_deferred("_open_qa_multikill")
	elif QA != null and QA.active and QA.scenario == "battle-ult":
		call_deferred("_open_qa_ult_splash")
	elif QA != null and QA.active and QA.scenario == "battle-tutorial":
		call_deferred("_start_tutorial_coach")
	elif QA != null and QA.active and QA.scenario == "sandbox":
		call_deferred("_open_qa_sandbox")
	elif QA != null and QA.active and QA.scenario == "battle-cancel":
		call_deferred("set_drag_cancel_state", true, true, true)
	elif (QA == null or not QA.active) and Session != null and not Session.sandbox_mode and not bool(Session.save_data.get("tutorialSeen", false)) and _is_tutorial_enabled():
		call_deferred("_start_tutorial_coach")

	if PvpClient != null and not PvpClient.reaction_received.is_connected(_on_pvp_reaction_received):
		PvpClient.reaction_received.connect(_on_pvp_reaction_received)
	if Portraits != null and not Portraits.portrait_ready.is_connected(_on_hud_portrait_ready):
		Portraits.portrait_ready.connect(_on_hud_portrait_ready)
	if GameData != null and GameData.has_signal("content_reloaded") and not GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.connect(_on_content_reloaded)


func _exit_tree() -> void:
	if _res_ready_tw != null and _res_ready_tw.is_valid():
		_res_ready_tw.kill()
	_res_ready_tw = null
	if AudioBus != null and AudioBus.has_method("set_bgm_muffled"):
		AudioBus.call("set_bgm_muffled", false)
	var vp: Viewport = get_viewport()
	if vp != null and vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.disconnect(_apply_safe_area)
	if PvpClient != null and PvpClient.reaction_received.is_connected(_on_pvp_reaction_received):
		PvpClient.reaction_received.disconnect(_on_pvp_reaction_received)
	if Portraits != null and Portraits.portrait_ready.is_connected(_on_hud_portrait_ready):
		Portraits.portrait_ready.disconnect(_on_hud_portrait_ready)
	if GameData != null and GameData.has_signal("content_reloaded") and GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.disconnect(_on_content_reloaded)


func _on_content_reloaded(_rev: int = -1) -> void:
	refresh_from_config()


func refresh_from_config() -> void:
	_last_tower_pip_mask = -1
	_last_drawn_mana_q = -1
	_last_drawn_max_mana_q = -1
	_last_phase_track_q = -1
	_apply_touch_ergonomics()
	if not bool(_combat_ui_cfg().get("cancelZoneEnabled", true)) and _cancel_zone_banner != null:
		_cancel_zone_banner.visible = false
	var comm_on: bool = bool(_comm_config().get("enabled", true))
	if _chat_btn != null:
		_chat_btn.visible = comm_on
	if not comm_on and _emote_drawer != null:
		_emote_drawer.visible = false
	if _emote_drawer != null:
		_populate_emote_drawer()
	_p_castle_lvl = _player_castle_level()
	if _p_crown_ctrl != null:
		_p_crown_ctrl.queue_redraw()
	if _p_name_lbl != null:
		_p_name_lbl.text = _resolve_player_name()
	if _p_trophy_lbl != null and Session != null:
		_p_trophy_lbl.text = str(int(Session.save_data.get("rankPoints", 1212)))
	var is_camp: bool = controller != null and bool(controller.get("is_campaign"))
	var is_pvp_room: bool = PvpClient != null and PvpClient.is_room_active()
	if _e_name_lbl != null and not is_camp and not is_pvp_room:
		_e_name_lbl.text = _default_ai_opponent_name()
	var target_hand_sz: int = _active_hand_size()
	if _hand_box != null and _hand_cards.size() != target_hand_sz:
		_rebuild_hand_slots(target_hand_sz)
	var max_mf: float = _active_max_mana_f()
	if _mana_gems_hb != null:
		_rebuild_mana_gems(max_mf)
	if _mana_max_lbl != null:
		var max_m_int: int = int(round(max_mf))
		_mana_max_lbl.text = ("⚡ MANA X2 · TỐI ĐA: %d" % max_m_int) if _is_double_mana_phase else ("TỐI ĐA: %d" % max_m_int)
	_apply_core_hp_bar_colors()
	var cur_m_cfg: float = controller.sim.mana[0] if (controller != null and controller.sim != null) else minf(3.0, max_mf)
	_update_mana_bar_shader(cur_m_cfg, max_mf)
	if _mana_gems_wrap != null:
		_mana_gems_wrap.queue_redraw()
	if _phase_track != null:
		_phase_track.queue_redraw()
	if controller != null and controller.sim != null:
		_hand_signature = ""
		_refresh_hand()
		_on_state_changed()


func _process(delta: float) -> void:
	var t_hud0: int = Time.get_ticks_usec() if perf_profiling else 0
	if _tut_active and _tut_hand != null and _tut_hand.visible:
		_tut_anim_t += delta
		_tut_hand.queue_redraw()
	_vignette_t += delta
	var freeze_anim: bool = _is_reduce_flash() or (QA != null and QA.active)
	if _is_double_mana_phase and not freeze_anim:
		if _mana_gems_wrap != null and _mana_bar_mat == null:
			_mana_gems_wrap.queue_redraw()
		if _mana_x2_glow != null:
			_mana_x2_glow.queue_redraw()
	if _resonance_ready and _pulse_btn != null and not freeze_anim:
		_pulse_btn.queue_redraw()
	if _cam_btn != null and camera_rig != null and camera_rig.has_method("is_view_modified"):
		var cam_mod: bool = camera_rig.is_view_modified()
		if cam_mod != _last_cam_modified:
			_last_cam_modified = cam_mod
			_cam_btn.queue_redraw()
	if _boss_bar_wrap != null and _boss_bar_wrap.visible and _boss_trail_hp > _boss_hp:
		_boss_trail_hp = move_toward(_boss_trail_hp, _boss_hp, maxf(1.0, _boss_max_hp) * 0.45 * delta)
		if _boss_bar_ctrl != null:
			_boss_bar_ctrl.queue_redraw()
	if _core_hit_flash > 0.0:
		_core_hit_flash = maxf(0.0, _core_hit_flash - delta * 2.8)
	if _spell_edge_alpha > 0.0:
		_spell_edge_alpha = move_toward(_spell_edge_alpha, 0.0, delta * 0.62)
	var is_danger: bool = false
	var is_overtime: bool = false
	if controller != null and controller.sim != null:
		var s: BattleSim = controller.sim
		is_danger = (s.cores[0] / maxf(1.0, s.max_core)) < _core_danger_hp_ratio()
		var overtime_at: float = float(s.rules.get("overtimeAt", 180.0))
		is_overtime = s.time >= overtime_at
	if is_overtime and _phase_track != null and not freeze_anim:
		_phase_track.queue_redraw()
	if _edge_vignette != null:
		var active_now: bool = is_danger or is_overtime or _core_hit_flash > 0.005 or _spell_edge_alpha > 0.005
		if active_now:
			_vignette_was_active = true
			_edge_vignette.queue_redraw()
		elif _vignette_was_active:
			_vignette_was_active = false
			_edge_vignette.queue_redraw()
	if perf_profiling:
		last_hud_usec += Time.get_ticks_usec() - t_hud0


func bind(p_ctrl: BattleController, p_drag: CardDrag, p_cam: CameraRig, p_arena: ArenaBuilder) -> void:
	controller = p_ctrl
	card_drag = p_drag
	camera_rig = p_cam
	arena = p_arena

	if card_drag != null:
		card_drag.bind(controller, camera_rig, p_arena, _bottom_bar, _ghost_layer, show_toast, _pulse_btn, self)
		card_drag.register_hand_cards(_hand_cards)

	if not controller.state_changed.is_connected(_on_state_changed):
		controller.state_changed.connect(_on_state_changed)
	if not controller.hand_changed.is_connected(_refresh_hand):
		controller.hand_changed.connect(_refresh_hand)
	if not controller.match_ended.is_connected(_on_match_ended):
		controller.match_ended.connect(_on_match_ended)
	if not controller.toast.is_connected(show_toast):
		controller.toast.connect(show_toast)
	if not controller.event_dispatched.is_connected(_on_combat_event):
		controller.event_dispatched.connect(_on_combat_event)
	if controller.has_signal("boss_spawned") and not controller.is_connected("boss_spawned", _on_boss_spawned):
		controller.connect("boss_spawned", _on_boss_spawned)
	if controller.has_signal("boss_hp_changed") and not controller.is_connected("boss_hp_changed", _on_boss_hp_changed):
		controller.connect("boss_hp_changed", _on_boss_hp_changed)
	if controller.has_signal("boss_phase") and not controller.is_connected("boss_phase", _on_boss_phase):
		controller.connect("boss_phase", _on_boss_phase)
	if controller.has_signal("boss_defeated") and not controller.is_connected("boss_defeated", _on_boss_defeated):
		controller.connect("boss_defeated", _on_boss_defeated)
	if controller.has_signal("spell_impacted") and not controller.is_connected("spell_impacted", _on_spell_impacted):
		controller.connect("spell_impacted", _on_spell_impacted)

	_kill_timestamps.clear()
	_first_blood_announced = false
	_comm_sent_count = 0
	_last_comm_sent_ms = -100000
	_last_pacing_id = ""
	_last_phase_pill_id = ""
	_last_tower_pip_mask = -1
	_last_drawn_mana_q = -1
	_last_drawn_max_mana_q = -1
	_last_drawn_x2 = false
	_last_phase_track_q = -1
	_last_timer_text = ""
	_last_timer_ot = false
	_is_double_mana_phase = false
	_resonance_ready = false
	_resonance_seeded = false
	_replay_paused = false
	_last_cam_modified = false
	_spell_edge_alpha = 0.0
	_prev_synergy_tiers.clear()
	_synergy_hud_seeded = false
	_last_known_kills = int(controller.sim.stats[0].get("kills", 0)) if controller.sim != null else 0

	var is_camp: bool = bool(controller.get("is_campaign"))
	var c_info_var: Variant = controller.get("campaign_info")
	var c_info: Dictionary = c_info_var as Dictionary if c_info_var is Dictionary else {}
	if is_camp and not c_info.is_empty():
		_apply_campaign_boss_info(c_info, true)
	else:
		_reset_campaign_boss_ui()

	_refresh_hand()
	_on_state_changed()
	if QA != null and QA.active and QA.scenario == "battle-cancel":
		set_drag_cancel_state(true, true, true)
	else:
		set_drag_cancel_state(false, false, false)
	if _speed_btn != null:
		_speed_btn.visible = not controller.is_replay
	if _replay_play_btn != null:
		_replay_play_btn.text = "⏸"
		_replay_play_btn.configure("blue")
	if _replay_bar != null:
		_replay_bar.visible = controller.is_replay
		if _replay_track != null:
			_replay_track.queue_redraw()
		if controller.is_replay and _tut_layer != null:
			_tut_active = false
			_tut_layer.visible = false
	if _cam_btn != null:
		_cam_btn.queue_redraw()
	if _phase_track != null:
		_phase_track.queue_redraw()
	if _sandbox_toggle_btn != null:
		_sandbox_toggle_btn.visible = controller.is_sandbox
	if _sandbox_drawer != null:
		_sandbox_drawer.visible = controller.is_sandbox
		if controller.is_sandbox and _tut_layer != null:
			_tut_active = false
			_tut_layer.visible = false


func _build_ui() -> void:
	# 1. Flanking Castle Stone Pillars (Blue Banner Left, Red Banner Right)
	add_child(CcSidePillars.new(0, 1, 56.0))

	_safe_margin = MarginContainer.new()
	_safe_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_margin)

	var root_ctrl: Control = Control.new()
	root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_margin.add_child(root_ctrl)

	_build_top_bar(root_ctrl)
	_build_bottom_bar(root_ctrl)
	_build_dps_drawer(root_ctrl)
	_build_boss_bar(root_ctrl)
	_build_boss_splash(root_ctrl)
	_build_herald_banner(root_ctrl)
	_build_kill_banner(root_ctrl)
	_build_ult_splash(root_ctrl)
	_build_emote_drawer(root_ctrl)
	_build_emote_bubble(root_ctrl)
	_build_tutorial_coach(root_ctrl)
	_build_replay_bar(root_ctrl)
	_build_sandbox_console(root_ctrl)
	_build_toast(root_ctrl)

	_ghost_layer = Control.new()
	_ghost_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ghost_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ghost_layer)

	_edge_vignette = Control.new()
	_edge_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_edge_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge_vignette.draw.connect(_draw_edge_vignette)
	add_child(_edge_vignette)

	_build_pause_overlay()
	_build_end_overlay()

	_card_tooltip = CardTooltip.new()
	_card_tooltip.allow_forge = false
	_card_tooltip.z_index = 96
	add_child(_card_tooltip)
	_card_tooltip.z_index = 96

	_apply_touch_ergonomics()


func _build_top_bar(parent: Control) -> void:
	_top_bar = Control.new()
	_top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_top_bar.offset_bottom = 96.0
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(_top_bar)

	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_hb.offset_bottom = 68.0
	top_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hb.add_theme_constant_override("separation", 8)
	_top_bar.add_child(top_hb)

	# LEFT PLAYER CASTLE HUD (Crown Shield 9 + Blue HP Bar w/ centered HP + Trophy + Flag/Name + Synergies)
	var p_vb: VBoxContainer = VBoxContainer.new()
	p_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_vb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	p_vb.add_theme_constant_override("separation", 2)
	top_hb.add_child(p_vb)

	var p_row1: HBoxContainer = HBoxContainer.new()
	p_row1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_row1.add_theme_constant_override("separation", 6)
	p_vb.add_child(p_row1)

	_p_castle_lvl = _player_castle_level()
	_p_crown_ctrl = _make_player_crown_badge()
	p_row1.add_child(_p_crown_ctrl)

	var p_bar_wrap: Control = Control.new()
	p_bar_wrap.custom_minimum_size = Vector2(168.0, 28.0)
	p_bar_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_row1.add_child(p_bar_wrap)

	_p_core_bar = ProgressBar.new()
	_p_core_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_p_core_bar.show_percentage = false
	_p_core_bar.add_theme_stylebox_override("background", ThemeFactory.pill(Color("#09070FE6"), Color("#1E293B")))
	_p_core_bar.add_theme_stylebox_override("fill", ThemeFactory.pill(Color("#2563EB"), Color("#60A5FA")))
	p_bar_wrap.add_child(_p_core_bar)
	p_bar_wrap.add_child(_make_hp_glass_overlay())

	_p_core_lbl = Label.new()
	_p_core_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_p_core_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_p_core_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_p_core_lbl.text = "1500"
	_p_core_lbl.add_theme_font_size_override("font_size", 17)
	p_bar_wrap.add_child(_p_core_lbl)

	var p_tr_hb: HBoxContainer = HBoxContainer.new()
	p_tr_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_tr_hb.add_theme_constant_override("separation", 3)
	p_row1.add_child(p_tr_hb)
	p_tr_hb.add_child(CcDraw.make_trophy_control(Vector2(22.0, 24.0)))
	var p_trophy: Label = Label.new()
	_p_trophy_lbl = p_trophy
	var p_tr_num: int = int(Session.save_data.get("rankPoints", 1212)) if Session != null else 1212
	p_trophy.text = str(p_tr_num)
	p_trophy.add_theme_font_size_override("font_size", 16)
	p_trophy.add_theme_color_override("font_color", Color("#FEF08A"))
	p_tr_hb.add_child(p_trophy)

	var p_row2: HBoxContainer = HBoxContainer.new()
	p_row2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_row2.add_theme_constant_override("separation", 6)
	p_vb.add_child(p_row2)

	var vn_flag: Control = _make_vn_flag()
	p_row2.add_child(vn_flag)

	var p_name: Label = Label.new()
	_p_name_lbl = p_name
	p_name.text = _resolve_player_name()
	p_name.add_theme_font_size_override("font_size", 15)
	p_row2.add_child(p_name)

	for i: int in range(3):
		var pip: Panel = Panel.new()
		pip.custom_minimum_size = Vector2(14.0, 8.0)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#38BDF8"), Color("#E0F2FE")))
		p_row2.add_child(pip)
		_p_pips.append(pip)

	var syn_row: HBoxContainer = HBoxContainer.new()
	syn_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	syn_row.add_theme_constant_override("separation", 5)
	p_vb.add_child(syn_row)

	var ts_top: float = _touch_scale()
	var th_top: float = _min_touch_px(44.0)
	_dps_btn = CcBevelButton.new("⚔ DPS", "amber", 6.0)
	_dps_btn.custom_minimum_size = Vector2(maxf(72.0, roundf(72.0 * ts_top)), th_top)
	_dps_btn.add_theme_font_size_override("font_size", 12)
	_dps_btn.pressed.connect(_toggle_dps_drawer)
	syn_row.add_child(_dps_btn)

	_sandbox_toggle_btn = CcBevelButton.new("🎯 SANDBOX 3D", "green", 6.0)
	_sandbox_toggle_btn.visible = false
	_sandbox_toggle_btn.custom_minimum_size = Vector2(maxf(104.0, roundf(104.0 * ts_top)), th_top)
	_sandbox_toggle_btn.add_theme_font_size_override("font_size", 11)
	_sandbox_toggle_btn.pressed.connect(func() -> void:
		if _sandbox_drawer != null:
			_sandbox_drawer.visible = not _sandbox_drawer.visible
	)
	syn_row.add_child(_sandbox_toggle_btn)

	_synergy_box = HBoxContainer.new()
	_synergy_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_synergy_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_synergy_box.add_theme_constant_override("separation", 4)
	syn_row.add_child(_synergy_box)

	var sp_l: Control = Control.new()
	sp_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hb.add_child(sp_l)

	# TOP-CENTER: Fanned Red Opponent Hand + Compact Clock & Speed Pill
	var center_hb: HBoxContainer = HBoxContainer.new()
	center_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	center_hb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	center_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_hb.add_theme_constant_override("separation", 10)
	top_hb.add_child(center_hb)

	_enemy_fan_ctrl = Control.new()
	_enemy_fan_ctrl.custom_minimum_size = Vector2(118.0, 52.0)
	_enemy_fan_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enemy_fan_ctrl.draw.connect(_draw_enemy_fan)
	center_hb.add_child(_enemy_fan_ctrl)

	var clock_vb: VBoxContainer = VBoxContainer.new()
	clock_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	clock_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock_vb.add_theme_constant_override("separation", 1)
	center_hb.add_child(clock_vb)

	_timer_lbl = Label.new()
	_timer_lbl.text = "03:00"
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_lbl.add_theme_font_size_override("font_size", 15)
	clock_vb.add_child(_timer_lbl)

	_phase_pill = PanelContainer.new()
	_phase_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ph_sb: StyleBoxFlat = ThemeFactory.pill(Color("#0C1A2EE8"), Color("#38BDF8"))
	ph_sb.content_margin_left = 8.0
	ph_sb.content_margin_right = 8.0
	ph_sb.content_margin_top = 1.0
	ph_sb.content_margin_bottom = 1.0
	_phase_pill.add_theme_stylebox_override("panel", ph_sb)
	clock_vb.add_child(_phase_pill)

	_phase_lbl = Label.new()
	_phase_lbl.text = "KHAI CUỘC · 0.7/s"
	_phase_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phase_lbl.add_theme_font_size_override("font_size", 11)
	_phase_lbl.add_theme_color_override("font_color", Color("#BAE6FD"))
	_phase_pill.add_child(_phase_lbl)

	_phase_track = Control.new()
	_phase_track.name = "PhaseTrack"
	_phase_track.custom_minimum_size = Vector2(136.0, 8.0)
	_phase_track.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_phase_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phase_track.draw.connect(_draw_phase_track)
	clock_vb.add_child(_phase_track)

	_speed_btn = CcBevelButton.new("1×", "stone", 8.0)
	_speed_btn.custom_minimum_size = Vector2(maxf(60.0, roundf(60.0 * ts_top)), th_top)
	_speed_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_speed_btn.add_theme_font_size_override("font_size", 14)
	_speed_btn.pressed.connect(_on_toggle_speed)
	center_hb.add_child(_speed_btn)

	_x2_countdown_wrap = CenterContainer.new()
	_x2_countdown_wrap.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_x2_countdown_wrap.offset_top = maxf(54.0, th_top + 8.0)
	_x2_countdown_wrap.offset_bottom = _x2_countdown_wrap.offset_top + 22.0
	_x2_countdown_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_x2_countdown_wrap.visible = false
	_top_bar.add_child(_x2_countdown_wrap)

	_x2_countdown_pill = PanelContainer.new()
	_x2_countdown_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var x2_sb: StyleBoxFlat = ThemeFactory.pill(Color("#2A0D1EE8"), Color("#F43F5E"))
	x2_sb.content_margin_left = 10.0
	x2_sb.content_margin_right = 10.0
	x2_sb.content_margin_top = 1.0
	x2_sb.content_margin_bottom = 2.0
	_x2_countdown_pill.add_theme_stylebox_override("panel", x2_sb)
	_x2_countdown_wrap.add_child(_x2_countdown_pill)

	_x2_countdown_lbl = Label.new()
	_x2_countdown_lbl.text = "MANA X2 sau 0:10"
	_x2_countdown_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_x2_countdown_lbl.add_theme_font_size_override("font_size", 11)
	_x2_countdown_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
	_x2_countdown_pill.add_child(_x2_countdown_lbl)

	var sp_r: Control = Control.new()
	sp_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hb.add_child(sp_r)

	# RIGHT ENEMY CASTLE HUD (Mirrored: Trophy + Red HP Bar + Red Crown Shield 9 + AI Name)
	var e_vb: VBoxContainer = VBoxContainer.new()
	e_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	e_vb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	e_vb.alignment = BoxContainer.ALIGNMENT_BEGIN
	e_vb.add_theme_constant_override("separation", 2)
	top_hb.add_child(e_vb)

	var e_row1: HBoxContainer = HBoxContainer.new()
	e_row1.alignment = BoxContainer.ALIGNMENT_END
	e_row1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	e_row1.add_theme_constant_override("separation", 6)
	e_vb.add_child(e_row1)

	var e_tr_hb: HBoxContainer = HBoxContainer.new()
	e_tr_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	e_tr_hb.add_theme_constant_override("separation", 3)
	e_row1.add_child(e_tr_hb)
	var e_trophy: Label = Label.new()
	e_trophy.text = "1260"
	e_trophy.add_theme_font_size_override("font_size", 16)
	e_trophy.add_theme_color_override("font_color", Color("#FEF08A"))
	e_tr_hb.add_child(e_trophy)
	e_tr_hb.add_child(CcDraw.make_trophy_control(Vector2(22.0, 24.0)))

	var e_bar_wrap: Control = Control.new()
	e_bar_wrap.custom_minimum_size = Vector2(168.0, 28.0)
	e_bar_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	e_row1.add_child(e_bar_wrap)

	_e_core_bar = ProgressBar.new()
	_e_core_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_e_core_bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	_e_core_bar.show_percentage = false
	_e_core_bar.add_theme_stylebox_override("background", ThemeFactory.pill(Color("#09070FE6"), Color("#1E293B")))
	_e_core_bar.add_theme_stylebox_override("fill", ThemeFactory.pill(Color("#DC2626"), Color("#F87171")))
	e_bar_wrap.add_child(_e_core_bar)
	e_bar_wrap.add_child(_make_hp_glass_overlay())

	_e_core_lbl = Label.new()
	_e_core_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_e_core_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_e_core_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_e_core_lbl.text = "1500"
	_e_core_lbl.add_theme_font_size_override("font_size", 17)
	e_bar_wrap.add_child(_e_core_lbl)

	var e_crown: Control = _make_crown_badge(1, 9)
	e_row1.add_child(e_crown)

	var e_row2: HBoxContainer = HBoxContainer.new()
	e_row2.alignment = BoxContainer.ALIGNMENT_END
	e_row2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	e_row2.add_theme_constant_override("separation", 8)
	e_vb.add_child(e_row2)

	for i: int in range(3):
		var epip: Panel = Panel.new()
		epip.custom_minimum_size = Vector2(14.0, 8.0)
		epip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		epip.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#EF4444"), Color("#FECACA")))
		e_row2.add_child(epip)
		_e_pips.append(epip)

	var e_pip_gap: Control = Control.new()
	e_pip_gap.custom_minimum_size = Vector2(4.0, 1.0)
	e_pip_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	e_row2.add_child(e_pip_gap)

	_e_name_lbl = Label.new()
	_e_name_lbl.text = _default_ai_opponent_name()
	_e_name_lbl.add_theme_font_size_override("font_size", 15)
	e_row2.add_child(_e_name_lbl)

	_apply_core_hp_bar_colors()


func _build_bottom_bar(parent: Control) -> void:
	_bottom_bar = Control.new()
	_bottom_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom_bar.offset_top = -176.0
	_bottom_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(_bottom_bar)

	_cancel_zone_banner = Control.new()
	_cancel_zone_banner.name = "CancelZoneBanner"
	_cancel_zone_banner.anchor_left = 0.5
	_cancel_zone_banner.anchor_right = 0.5
	_cancel_zone_banner.anchor_top = 0.0
	_cancel_zone_banner.anchor_bottom = 0.0
	_cancel_zone_banner.offset_left = -196.0
	_cancel_zone_banner.offset_right = 196.0
	_cancel_zone_banner.offset_top = -44.0
	_cancel_zone_banner.offset_bottom = -6.0
	_cancel_zone_banner.custom_minimum_size = Vector2(392.0, 38.0)
	_cancel_zone_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cancel_zone_banner.z_index = 42
	_cancel_zone_banner.visible = false
	_cancel_zone_banner.draw.connect(_draw_cancel_zone_banner)
	_bottom_bar.add_child(_cancel_zone_banner)

	_cancel_zone_lbl = Label.new()
	_cancel_zone_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cancel_zone_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cancel_zone_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cancel_zone_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cancel_zone_lbl.text = "↩ KÉO VỀ KHAY BÀI ĐỂ HỦY"
	_cancel_zone_lbl.add_theme_font_size_override("font_size", 14)
	_cancel_zone_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
	_cancel_zone_lbl.add_theme_color_override("font_outline_color", Color("#09070F"))
	_cancel_zone_lbl.add_theme_constant_override("outline_size", 5)
	if ThemeFactory.font_bold() != null:
		_cancel_zone_lbl.add_theme_font_override("font", ThemeFactory.font_bold())
	_cancel_zone_banner.add_child(_cancel_zone_lbl)

	var main_hb: HBoxContainer = HBoxContainer.new()
	main_hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	main_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_hb.add_theme_constant_override("separation", 10)
	_bottom_bar.add_child(main_hb)

	# BOTTOM-LEFT: Tactical Camera Zoom/Recenter Octagon + Chamfered Dark-Fantasy Chat & Stone Pause Buttons
	var left_tools_vb: VBoxContainer = VBoxContainer.new()
	left_tools_vb.alignment = BoxContainer.ALIGNMENT_END
	left_tools_vb.add_theme_constant_override("separation", 6)
	main_hb.add_child(left_tools_vb)

	_cam_btn = Button.new()
	_cam_btn.name = "CamZoomBtn"
	_cam_btn.flat = true
	_cam_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_cam_btn.custom_minimum_size = Vector2(maxf(54.0, roundf(54.0 * _touch_scale())), _min_touch_px(44.0))
	_cam_btn.pressed.connect(_on_cam_zoom_pressed)
	_cam_btn.draw.connect(_draw_cam_btn)
	left_tools_vb.add_child(_cam_btn)

	var tools_hb: HBoxContainer = HBoxContainer.new()
	tools_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	tools_hb.add_theme_constant_override("separation", 10)
	left_tools_vb.add_child(tools_hb)

	_chat_btn = Button.new()
	_chat_btn.name = "ChatEmoteBtn"
	_chat_btn.flat = true
	_chat_btn.custom_minimum_size = Vector2(maxf(56.0, roundf(56.0 * _touch_scale())), _min_touch_px(56.0))
	_chat_btn.visible = bool(_comm_config().get("enabled", true))
	_chat_btn.pressed.connect(_toggle_emote_drawer)
	_chat_btn.draw.connect(_draw_chat_btn)
	tools_hb.add_child(_chat_btn)

	_pause_btn = Button.new()
	_pause_btn.flat = true
	_pause_btn.custom_minimum_size = Vector2(maxf(54.0, roundf(54.0 * _touch_scale())), _min_touch_px(56.0))
	_pause_btn.pressed.connect(_on_pause_pressed)
	_pause_btn.draw.connect(func() -> void:
		# Chiseled 3D Octagonal Stone Pause Crest (`❚❚`) with Gold Rivets
		var pr: Rect2 = Rect2(Vector2(3.0, 4.0), _pause_btn.size - Vector2(6.0, 8.0))
		CcDraw.draw_beveled_octagon(
			_pause_btn,
			pr,
			9.0,
			Color("#575366"),
			Color("#CBD5E1"),
			Color("#272433"),
			Color("#D97706"),
			2.6,
			_pause_btn.button_pressed,
		)
		var c: Vector2 = pr.get_center() + (Vector2(0.0, 1.5) if _pause_btn.button_pressed else Vector2.ZERO)
		for bx: float in [-7.0, 7.0]:
			var bar_r: Rect2 = Rect2(c.x + bx - 3.6, c.y - 10.5, 7.2, 21.0)
			_pause_btn.draw_rect(Rect2(bar_r.position + Vector2(0.0, 2.0), bar_r.size), Color(0, 0, 0, 0.62))
			_pause_btn.draw_rect(bar_r, Color("#FEF9C3"))
			_pause_btn.draw_rect(bar_r, Color("#09070F"), false, 1.8)
	)
	tools_hb.add_child(_pause_btn)

	# BOTTOM-CENTER: 6 Tightly-Packed Cards on Top + Large Mana Hexagon & 10 Crystal Gems Underneath!
	var center_stack: VBoxContainer = VBoxContainer.new()
	center_stack.alignment = BoxContainer.ALIGNMENT_END
	center_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_stack.add_theme_constant_override("separation", 2)
	main_hb.add_child(center_stack)

	_hand_box = HBoxContainer.new()
	_hand_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_hand_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hand_box.add_theme_constant_override("separation", 5)
	center_stack.add_child(_hand_box)

	var init_hand_sz: int = _configured_hand_size()
	_enemy_hand_count = init_hand_sz
	_rebuild_hand_slots(init_hand_sz)

	# Mana Crystal Track Row directly beneath the hand cards!
	var init_max_mana_f: float = _configured_max_mana_f()
	var mana_row_wrap: Control = Control.new()
	mana_row_wrap.custom_minimum_size = Vector2(312.0, 48.0)
	mana_row_wrap.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mana_row_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_stack.add_child(mana_row_wrap)

	_mana_x2_glow = Control.new()
	_mana_x2_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mana_x2_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mana_x2_glow.draw.connect(func() -> void:
		if not _is_double_mana_phase:
			return
		var p: float = 0.65 if _is_reduce_flash() else (0.5 + 0.5 * sin(_vignette_t * 6.5))
		var gs: Vector2 = _mana_x2_glow.size
		var aura_c: Color = Color("#EC4899").lerp(Color("#FACC15"), p)
		var rim_c: Color = Color("#FACC15").lerp(Color("#F43F5E"), p)
		var gr: Rect2 = Rect2(Vector2(-4.0, 0.0), gs + Vector2(2.0, 2.0))
		_mana_x2_glow.draw_rect(gr, Color(aura_c.r, aura_c.g, aura_c.b, 0.14 + 0.10 * p))
		_mana_x2_glow.draw_rect(gr, rim_c, false, 2.4)
		_mana_x2_glow.draw_rect(gr.grow(-2.0), Color("#FEF08A", 0.45 + 0.35 * p), false, 1.2)
	)
	mana_row_wrap.add_child(_mana_x2_glow)

	var mana_row: HBoxContainer = HBoxContainer.new()
	mana_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mana_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	mana_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mana_row.add_theme_constant_override("separation", 4)
	mana_row_wrap.add_child(mana_row)

	_mana_big_crystal = CcManaCrystal.new(4, true)
	_mana_big_crystal.custom_minimum_size = Vector2(46.0, 46.0)
	_mana_big_crystal.font_px = 24
	mana_row.add_child(_mana_big_crystal)

	var track_vb: VBoxContainer = VBoxContainer.new()
	track_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	track_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track_vb.add_theme_constant_override("separation", 0)
	mana_row.add_child(track_vb)

	_mana_max_lbl = Label.new()
	_mana_max_lbl.text = "TỐI ĐA: %d" % int(round(init_max_mana_f))
	_mana_max_lbl.add_theme_font_size_override("font_size", 11)
	_mana_max_lbl.add_theme_color_override("font_color", Color("#7DD3FC"))
	track_vb.add_child(_mana_max_lbl)

	var gems_wrap: Control = Control.new()
	_mana_gems_wrap = gems_wrap
	gems_wrap.custom_minimum_size = Vector2(256.0, 24.0)
	gems_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gems_wrap.draw.connect(func() -> void:
		if _mana_bar_mat != null:
			return
		# Fallback procedural Mana Conduit Pipe if shader resource is unavailable
		var py: float = gems_wrap.size.y * 0.5
		gems_wrap.draw_line(Vector2(-8.0, py), Vector2(gems_wrap.size.x - 8.0, py), Color("#09070F"), 7.0)
		gems_wrap.draw_line(Vector2(-8.0, py), Vector2(gems_wrap.size.x - 8.0, py), Color("#2E1025") if _is_double_mana_phase else Color("#1E293B"), 3.6)
		var max_mf: float = _active_max_mana_f()
		var sim_m: float = controller.sim.mana[0] if (controller != null and controller.sim != null) else minf(3.0, max_mf)
		var active_x: float = clampf(sim_m / max_mf, 0.0, 1.0) * (gems_wrap.size.x - 12.0)
		if active_x > 2.0:
			if _is_double_mana_phase:
				var p: float = 0.65 if _is_reduce_flash() else (0.5 + 0.5 * sin(_vignette_t * 6.5))
				var x2_pipe: Color = Color("#F43F5E").lerp(Color("#FACC15"), p)
				gems_wrap.draw_line(Vector2(-6.0, py), Vector2(active_x, py), Color(x2_pipe.r, x2_pipe.g, x2_pipe.b, 0.42), 7.5)
				gems_wrap.draw_line(Vector2(-6.0, py), Vector2(active_x, py), x2_pipe, 4.2)
				gems_wrap.draw_line(Vector2(-6.0, py - 1.0), Vector2(active_x, py - 1.0), Color("#FEF9C3"), 1.6)
			else:
				gems_wrap.draw_line(Vector2(-6.0, py), Vector2(active_x, py), Color("#38BDF8"), 4.0)
				gems_wrap.draw_line(Vector2(-6.0, py - 1.0), Vector2(active_x, py - 1.0), Color("#E0F2FE"), 1.5)
	)
	track_vb.add_child(gems_wrap)

	if ResourceLoader.exists(SHADER_MANA_BAR):
		var m_sh: Shader = load(SHADER_MANA_BAR) as Shader
		if m_sh != null:
			_mana_bar_fill = ColorRect.new()
			_mana_bar_fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_mana_bar_fill.offset_left = -8.0
			_mana_bar_fill.offset_right = -4.0
			_mana_bar_fill.offset_top = 1.0
			_mana_bar_fill.offset_bottom = -1.0
			_mana_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_mana_bar_mat = ShaderMaterial.new()
			_mana_bar_mat.shader = m_sh
			_mana_bar_fill.material = _mana_bar_mat
			gems_wrap.add_child(_mana_bar_fill)

	var gems_hb: HBoxContainer = HBoxContainer.new()
	_mana_gems_hb = gems_hb
	gems_hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gems_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gems_hb.add_theme_constant_override("separation", 3)
	gems_wrap.add_child(gems_hb)

	_rebuild_mana_gems(init_max_mana_f)
	_update_mana_bar_shader(minf(3.0, init_max_mana_f), init_max_mana_f)

	# BOTTOM-RIGHT: Stacked Blue Shield Deck Pile + "ĐẦY TAY! / CỘNG HƯỞNG!" Status
	var deck_col: VBoxContainer = VBoxContainer.new()
	deck_col.alignment = BoxContainer.ALIGNMENT_END
	deck_col.add_theme_constant_override("separation", 4)
	main_hb.add_child(deck_col)

	_deck_status_lbl = Label.new()
	_deck_status_lbl.text = "ĐẦY TAY!"
	_deck_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_deck_status_lbl.add_theme_font_size_override("font_size", 14)
	_deck_status_lbl.add_theme_color_override("font_color", Color("#FCA5A5"))
	deck_col.add_child(_deck_status_lbl)

	_pulse_btn = Button.new()
	_pulse_btn.flat = true
	_pulse_btn.custom_minimum_size = Vector2(maxf(74.0, roundf(74.0 * _touch_scale())), _min_touch_px(84.0))
	_pulse_btn.pressed.connect(_on_pulse_pressed)
	_pulse_btn.draw.connect(_draw_blue_deck_stack)
	deck_col.add_child(_pulse_btn)


func _rebuild_hand_slots(slot_count: int) -> void:
	if _hand_box == null:
		return
	var clamped_cnt: int = clampi(slot_count, 2, 10)
	for tw: Tween in _hand_draw_tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	for ch: Node in _hand_box.get_children():
		_hand_box.remove_child(ch)
		ch.queue_free()
	_hand_cards.clear()
	_last_slot_uids.clear()
	_hand_draw_tweens.clear()
	var sep_px: int = 5 if clamped_cnt <= 6 else (4 if clamped_cnt <= 8 else 3)
	_hand_box.add_theme_constant_override("separation", sep_px)
	for _i: int in range(clamped_cnt):
		var cv: CardView = CardView.new()
		cv.set_battle_hand_mode(true)
		cv.visible = false
		_hand_box.add_child(cv)
		_hand_cards.append(cv)
		_last_slot_uids.append(-99)
		_hand_draw_tweens.append(null)
	if card_drag != null:
		card_drag.register_hand_cards(_hand_cards)


func _rebuild_mana_gems(max_mana_f: float) -> void:
	if _mana_gems_hb == null:
		return
	var gem_cnt: int = clampi(int(round(maxf(1.0, max_mana_f))), 1, 14)
	if _mana_gems.size() == gem_cnt and _mana_gems_hb.get_child_count() == gem_cnt:
		return
	for ch: Node in _mana_gems_hb.get_children():
		_mana_gems_hb.remove_child(ch)
		ch.queue_free()
	_mana_gems.clear()
	var sep_px: int = 3 if gem_cnt <= 10 else 2
	_mana_gems_hb.add_theme_constant_override("separation", sep_px)
	var gem_sz: float = 22.0 if gem_cnt <= 10 else clampf(floor((252.0 - float(gem_cnt - 1) * float(sep_px)) / float(gem_cnt)), 15.0, 21.0)
	for i: int in range(gem_cnt):
		var gem_num: int = i + 1 if max_mana_f <= 14.0 else int(round(float(i + 1) * max_mana_f / float(gem_cnt)))
		var gem: CcManaCrystal = CcManaCrystal.new(gem_num, false)
		gem.custom_minimum_size = Vector2(gem_sz, gem_sz)
		_mana_gems_hb.add_child(gem)
		_mana_gems.append(gem)


func _build_emote_drawer(parent: Control) -> void:
	# Exact Castle Crush Quick-Chat + 8 Reaction Emotes Drawer (`2aOboRH7DtebZf8ofBZlK8hYpHKWDxXWUB1m9DMW.jpg`)
	_emote_drawer = PanelContainer.new()
	_emote_drawer.visible = false
	_emote_drawer.z_index = 40
	var th_em: float = _min_touch_px(44.0)
	_emote_drawer.position = Vector2(8.0, maxf(108.0, 64.0 + th_em))
	_emote_drawer.custom_minimum_size = Vector2(368.0, 418.0)
	var d_sb: StyleBoxFlat = ThemeFactory._flat(Color(0.11, 0.10, 0.14, 0.94), Color("#09070F"), 3, 10, 12, 8)
	_emote_drawer.add_theme_stylebox_override("panel", d_sb)
	parent.add_child(_emote_drawer)
	_populate_emote_drawer()


func _populate_emote_drawer() -> void:
	if _emote_drawer == null:
		return
	for ch: Node in _emote_drawer.get_children():
		_emote_drawer.remove_child(ch)
		ch.queue_free()

	var ts: float = _touch_scale()
	var touch_h: float = _min_touch_px(44.0)
	_emote_drawer.position = Vector2(8.0, maxf(108.0, 64.0 + touch_h))

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_emote_drawer.add_child(vb)

	# Top Mute Switch Row
	var mute_hb: HBoxContainer = HBoxContainer.new()
	mute_hb.alignment = BoxContainer.ALIGNMENT_BEGIN
	mute_hb.add_theme_constant_override("separation", 12)
	vb.add_child(mute_hb)

	var mute_toggle: Button = Button.new()
	mute_toggle.flat = true
	mute_toggle.custom_minimum_size = Vector2(maxf(86.0, roundf(86.0 * ts)), touch_h)
	mute_toggle.pressed.connect(func() -> void:
		_mute_enemy = not _mute_enemy
		mute_toggle.queue_redraw()
	)
	mute_toggle.draw.connect(func() -> void:
		# Exact Castle Crush 2-Half 3D Sliding Rocker Switch (`[🟩|⬜]` active vs `[⬜|🟥]` muted)
		var tr: Rect2 = Rect2(Vector2(2.0, 2.0), mute_toggle.size - Vector2(4.0, 4.0))
		mute_toggle.draw_rect(Rect2(tr.position + Vector2(0, 2.5), tr.size), Color(0, 0, 0, 0.55))
		mute_toggle.draw_rect(tr, Color("#09070F"))
		var inner: Rect2 = tr.grow(-2.5)
		var half_w: float = inner.size.x * 0.5
		var well_r: Rect2 = Rect2(inner.position + Vector2(half_w if _mute_enemy else 0.0, 0.0), Vector2(half_w, inner.size.y))
		var knob_r: Rect2 = Rect2(inner.position + Vector2(0.0 if _mute_enemy else half_w, 0.0), Vector2(half_w, inner.size.y))
		CcDraw.draw_grad_poly(
			mute_toggle,
			CcDraw.chamfer_poly(well_r, 3.0),
			Color("#EF4444") if _mute_enemy else Color("#4ADE80"),
			Color("#991B1B") if _mute_enemy else Color("#15803D"),
		)
		var wc: Vector2 = well_r.get_center()
		if _mute_enemy:
			mute_toggle.draw_line(wc + Vector2(-5.0, -5.0), wc + Vector2(5.0, 5.0), Color("#FFFFFF"), 2.4, true)
			mute_toggle.draw_line(wc + Vector2(5.0, -5.0), wc + Vector2(-5.0, 5.0), Color("#FFFFFF"), 2.4, true)
		else:
			mute_toggle.draw_polyline(PackedVector2Array([wc + Vector2(-5.5, 0.5), wc + Vector2(-1.5, 4.5), wc + Vector2(6.0, -4.5)]), Color("#FFFFFF"), 2.4, true)
		CcDraw.draw_grad_poly(mute_toggle, CcDraw.chamfer_poly(knob_r, 3.0), Color("#FFFFFF"), Color("#94A3B8"))
		mute_toggle.draw_rect(knob_r, Color("#09070F"), false, 1.6)
		var kc: Vector2 = knob_r.get_center()
		for gx: float in [-4.0, 0.0, 4.0]:
			mute_toggle.draw_line(kc + Vector2(gx, -6.0), kc + Vector2(gx, 6.0), Color("#64748B"), 1.4)
		mute_toggle.draw_rect(tr, Color("#475569"), false, 1.4)
	)
	mute_hb.add_child(mute_toggle)

	var mute_lbl: Label = Label.new()
	mute_lbl.text = "Tắt biểu cảm đối thủ"
	mute_lbl.add_theme_font_size_override("font_size", 16)
	mute_hb.add_child(mute_lbl)

	# Columns: Left 6 White Quick-Chat Buttons | Right 2x4 Reaction Emotes Grid
	var body_hb: HBoxContainer = HBoxContainer.new()
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 12)
	vb.add_child(body_hb)

	var phrases_vb: VBoxContainer = VBoxContainer.new()
	phrases_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	phrases_vb.add_theme_constant_override("separation", 6)
	body_hb.add_child(phrases_vb)

	var white_sb: StyleBoxFlat = ThemeFactory._bevel_box(Color("#F1F5F9"), Color("#0F172A"), Color("#94A3B8"), 2, 6, 8, 6)
	_comm_phrase_map.clear()
	_comm_custom_emoji_text.clear()
	var comm_cfg: Dictionary = _comm_config()
	var phrases_cfg: Array[Dictionary] = []
	var emojis_cfg: Array[Dictionary] = []
	var raw_rx: Variant = comm_cfg.get("reactions", [])
	var has_explicit_rx: bool = raw_rx is Array and not (raw_rx as Array).is_empty()
	if raw_rx is Array:
		for rv: Variant in (raw_rx as Array):
			if not (rv is Dictionary):
				continue
			var rd: Dictionary = rv as Dictionary
			if not bool(rd.get("enabled", true)):
				continue
			var r_id: String = str(rd.get("id", ""))
			if r_id == "":
				continue
			var r_kind: String = str(rd.get("kind", "phrase"))
			var r_disp: String = str(rd.get("text", rd.get("label", ""))).strip_edges()
			if r_disp == "":
				r_disp = str(rd.get("label", r_id)).strip_edges()
			if r_disp == "":
				r_disp = r_id
			_comm_phrase_map[r_id] = r_disp
			if r_kind == "emoji":
				var def_em: String = str(DEFAULT_EMOJI_TEXT.get(r_id, ""))
				var is_custom_em: bool = (def_em == "" or r_disp != def_em)
				if is_custom_em:
					_comm_custom_emoji_text[r_id] = r_disp
				emojis_cfg.append({ "id": r_id, "text": r_disp, "custom_text": is_custom_em })
			else:
				phrases_cfg.append({ "id": r_id, "text": r_disp })
	if not has_explicit_rx and phrases_cfg.is_empty():
		for pi: int in range(QUICK_PHRASES.size()):
			var pid_fb: String = QUICK_PHRASE_IDS[pi] if pi < QUICK_PHRASE_IDS.size() else "hello"
			phrases_cfg.append({ "id": pid_fb, "text": QUICK_PHRASES[pi] })
			_comm_phrase_map[pid_fb] = QUICK_PHRASES[pi]
	if not has_explicit_rx and emojis_cfg.is_empty():
		for pair: Array in EMOTE_FILES:
			var eid_fb: String = str(pair[0])
			var etxt_fb: String = str(DEFAULT_EMOJI_TEXT.get(eid_fb, eid_fb))
			emojis_cfg.append({ "id": eid_fb, "text": etxt_fb, "custom_text": false })
			_comm_phrase_map[eid_fb] = etxt_fb

	for ph_d: Dictionary in phrases_cfg:
		var phrase: String = str(ph_d["text"])
		var pid: String = str(ph_d["id"])
		var pb: Button = Button.new()
		pb.text = phrase
		pb.custom_minimum_size = Vector2(146.0, maxf(46.0, touch_h))
		pb.add_theme_stylebox_override("normal", white_sb)
		pb.add_theme_stylebox_override("hover", white_sb)
		pb.add_theme_color_override("font_color", Color("#09070F"))
		pb.add_theme_color_override("font_hover_color", Color("#1E293B"))
		pb.add_theme_constant_override("outline_size", 0)
		pb.add_theme_font_size_override("font_size", 15)
		var msg_cap: String = phrase
		var pid_cap: String = pid
		pb.pressed.connect(func() -> void:
			_emote_drawer.visible = false
			if _chat_btn != null:
				_chat_btn.queue_redraw()
			if _try_send_comm(pid_cap):
				_pop_emote_bubble(msg_cap, "")
		)
		phrases_vb.add_child(pb)

	var emote_grid: GridContainer = GridContainer.new()
	emote_grid.columns = 2
	emote_grid.add_theme_constant_override("h_separation", 8)
	emote_grid.add_theme_constant_override("v_separation", 6)
	body_hb.add_child(emote_grid)

	for em_d: Dictionary in emojis_cfg:
		var eid: String = str(em_d["id"])
		var etext: String = str(em_d["text"])
		var use_custom_txt: bool = bool(em_d.get("custom_text", false))
		var tex_path: String = "" if use_custom_txt else _emote_texture_for_id(eid)
		var eb: Button = Button.new()
		eb.custom_minimum_size = Vector2(82.0, maxf(66.0, touch_h))
		eb.add_theme_stylebox_override("normal", white_sb)
		eb.add_theme_stylebox_override("hover", white_sb)
		if tex_path != "" and ResourceLoader.exists(tex_path):
			var tr: TextureRect = TextureRect.new()
			tr.texture = load(tex_path) as Texture2D
			tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			tr.offset_left = 4.0
			tr.offset_right = -4.0
			tr.offset_top = 4.0
			tr.offset_bottom = -4.0
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			eb.add_child(tr)
		else:
			tex_path = ""
			eb.text = etext
			eb.add_theme_color_override("font_color", Color("#09070F"))
			eb.add_theme_constant_override("outline_size", 0)
			eb.add_theme_font_size_override("font_size", 24 if etext.length() <= 4 else 14)
		var p_cap: String = tex_path
		var l_cap: String = etext
		var eid_cap: String = eid
		eb.pressed.connect(func() -> void:
			_emote_drawer.visible = false
			if _chat_btn != null:
				_chat_btn.queue_redraw()
			if _try_send_comm(eid_cap):
				_pop_emote_bubble(l_cap if p_cap == "" else "", p_cap)
		)
		emote_grid.add_child(eb)

	var close_chat: CcBevelButton = CcBevelButton.new("••• ĐÓNG", "stone", 8.0)
	close_chat.custom_minimum_size = Vector2(maxf(126.0, roundf(126.0 * ts)), touch_h)
	close_chat.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	close_chat.add_theme_font_size_override("font_size", 13)
	close_chat.pressed.connect(_toggle_emote_drawer)
	vb.add_child(close_chat)


func _build_emote_bubble(parent: Control) -> void:
	_emote_bubble = PanelContainer.new()
	_emote_bubble.visible = false
	_emote_bubble.position = Vector2(96.0, 96.0)
	_emote_bubble.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#FFFFFF"), Color("#0F172A"), Color("#CBD5E1"), 3, 14, 14, 10))
	parent.add_child(_emote_bubble)

	_enemy_emote_bubble = PanelContainer.new()
	_enemy_emote_bubble.visible = false
	_enemy_emote_bubble.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_enemy_emote_bubble.offset_left = -220.0
	_enemy_emote_bubble.offset_right = -80.0
	_enemy_emote_bubble.offset_top = 86.0
	_enemy_emote_bubble.offset_bottom = 164.0
	_enemy_emote_bubble.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#FFF1F2"), Color("#991B1B"), Color("#FECDD3"), 3, 14, 14, 10))
	parent.add_child(_enemy_emote_bubble)


func _on_pvp_reaction_received(side: int, reaction_id: String) -> void:
	if side == 0 or _mute_enemy or _enemy_emote_bubble == null:
		return
	for ch: Node in _enemy_emote_bubble.get_children():
		ch.queue_free()
	var found_tex: String = ""
	if not _comm_custom_emoji_text.has(reaction_id):
		found_tex = _emote_texture_for_id(reaction_id)
	if found_tex != "" and ResourceLoader.exists(found_tex):
		var tr: TextureRect = TextureRect.new()
		tr.texture = load(found_tex) as Texture2D
		tr.custom_minimum_size = Vector2(60.0, 60.0)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_enemy_emote_bubble.add_child(tr)
	else:
		var txt: String = str(_comm_phrase_map.get(reaction_id, ""))
		if txt == "":
			var idx: int = QUICK_PHRASE_IDS.find(reaction_id)
			txt = QUICK_PHRASES[idx] if idx >= 0 else reaction_id
		var l: Label = Label.new()
		l.text = txt
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_color", Color("#7F1D1D"))
		l.add_theme_constant_override("outline_size", 0)
		l.add_theme_font_size_override("font_size", 24 if txt.length() <= 3 else 16)
		_enemy_emote_bubble.add_child(l)
	_enemy_emote_bubble.visible = true
	_enemy_emote_bubble.modulate.a = 1.0
	_enemy_emote_bubble.scale = Vector2(0.3, 0.3)
	if _enemy_emote_tw != null and _enemy_emote_tw.is_valid():
		_enemy_emote_tw.kill()
	var disp_sec: float = maxf(0.5, float(_comm_config().get("displaySeconds", 4.0)))
	_enemy_emote_tw = create_tween()
	_enemy_emote_tw.tween_property(_enemy_emote_bubble, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_enemy_emote_tw.tween_interval(disp_sec)
	_enemy_emote_tw.tween_property(_enemy_emote_bubble, "modulate:a", 0.0, 0.35)
	_enemy_emote_tw.tween_callback(func() -> void: _enemy_emote_bubble.visible = false)


func _pop_emote_bubble(txt: String, icon_path: String) -> void:
	for ch: Node in _emote_bubble.get_children():
		ch.queue_free()
	if icon_path != "" and ResourceLoader.exists(icon_path):
		var tr: TextureRect = TextureRect.new()
		tr.texture = load(icon_path) as Texture2D
		tr.custom_minimum_size = Vector2(68.0, 68.0)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_emote_bubble.add_child(tr)
	else:
		var l: Label = Label.new()
		l.text = txt
		l.add_theme_color_override("font_color", Color("#09070F"))
		l.add_theme_constant_override("outline_size", 0)
		l.add_theme_font_size_override("font_size", 26 if txt.length() <= 3 else 18)
		_emote_bubble.add_child(l)
	_emote_bubble.visible = true
	_emote_bubble.modulate.a = 1.0
	_emote_bubble.scale = Vector2(0.3, 0.3)
	if _emote_bubble_tw != null:
		_emote_bubble_tw.kill()
	var disp_sec: float = maxf(0.5, float(_comm_config().get("displaySeconds", 4.0)))
	_emote_bubble_tw = create_tween()
	_emote_bubble_tw.tween_property(_emote_bubble, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_emote_bubble_tw.tween_interval(disp_sec)
	_emote_bubble_tw.tween_property(_emote_bubble, "modulate:a", 0.0, 0.35)
	_emote_bubble_tw.tween_callback(func() -> void: _emote_bubble.visible = false)


func _toggle_emote_drawer() -> void:
	if _emote_drawer != null:
		_emote_drawer.visible = not _emote_drawer.visible
		if _chat_btn != null:
			_chat_btn.queue_redraw()


func _draw_chat_btn() -> void:
	if _chat_btn == null:
		return
	var is_open: bool = (_emote_drawer != null and _emote_drawer.visible)
	var pr: Rect2 = Rect2(Vector2(3.0, 4.0), _chat_btn.size - Vector2(6.0, 8.0))
	if is_open:
		var glow_pts: PackedVector2Array = CcDraw.chamfer_poly(pr.grow(2.2), 10.2)
		_chat_btn.draw_colored_polygon(glow_pts, Color(0.22, 0.74, 0.97, 0.28))
	CcDraw.draw_beveled_octagon(
		_chat_btn,
		pr,
		9.0,
		Color("#1E3A5F") if is_open else Color("#3B3552"),
		Color("#7DD3FC") if is_open else Color("#C4B5FD"),
		Color("#0F172A") if is_open else Color("#1E182F"),
		Color("#38BDF8") if is_open else Color("#D97706"),
		2.6,
		_chat_btn.button_pressed,
	)
	var c: Vector2 = pr.get_center() + (Vector2(0.0, 1.5) if _chat_btn.button_pressed else Vector2.ZERO)
	var bw: float = 24.0
	var bh: float = 15.5
	var bx0: float = c.x - bw * 0.5
	var by0: float = c.y - bh * 0.5 - 2.0
	var bx1: float = bx0 + bw
	var by1: float = by0 + bh
	var bc: float = 3.2
	var bubble_pts: PackedVector2Array = PackedVector2Array([
		Vector2(bx0 + bc, by0),
		Vector2(bx1 - bc, by0),
		Vector2(bx1, by0 + bc),
		Vector2(bx1, by1 - bc),
		Vector2(bx1 - bc, by1),
		Vector2(c.x - 1.5, by1),
		Vector2(c.x - 6.8, by1 + 5.2),
		Vector2(c.x - 5.8, by1),
		Vector2(bx0 + bc, by1),
		Vector2(bx0, by1 - bc),
		Vector2(bx0, by0 + bc),
	])
	_chat_btn.draw_colored_polygon(CcDraw.shift_poly(bubble_pts, Vector2(0.0, 1.8)), Color(0.0, 0.0, 0.0, 0.58))
	_chat_btn.draw_colored_polygon(bubble_pts, Color("#FEF9C3"))
	_chat_btn.draw_polyline(CcDraw.close_polyline(bubble_pts), Color("#09070F"), 1.8, true)
	var dot_y: float = by0 + bh * 0.5
	for dx_off: float in [-5.8, 0.0, 5.8]:
		_chat_btn.draw_circle(Vector2(c.x + dx_off, dot_y), 1.9, Color("#1E1B4B"))


func _on_cam_zoom_pressed() -> void:
	if camera_rig != null and camera_rig.has_method("step_zoom"):
		camera_rig.step_zoom()
	if AudioBus != null:
		AudioBus.play_sfx(UiFx.SFX_CLICK, 0.05, -6.0)
	if _cam_btn != null:
		_cam_btn.queue_redraw()


func _draw_cam_btn() -> void:
	if _cam_btn == null:
		return
	var modified: bool = (camera_rig != null and camera_rig.has_method("is_view_modified") and camera_rig.is_view_modified())
	var pr: Rect2 = Rect2(Vector2(3.0, 3.0), _cam_btn.size - Vector2(6.0, 6.0))
	if modified:
		var glow_pts: PackedVector2Array = CcDraw.chamfer_poly(pr.grow(2.2), 9.2)
		_cam_btn.draw_colored_polygon(glow_pts, Color(0.22, 0.74, 0.97, 0.34))
	CcDraw.draw_beveled_octagon(
		_cam_btn,
		pr,
		8.0,
		Color("#1E3A5F") if modified else Color("#575366"),
		Color("#7DD3FC") if modified else Color("#CBD5E1"),
		Color("#0F172A") if modified else Color("#272433"),
		Color("#38BDF8") if modified else Color("#D97706"),
		2.4,
		_cam_btn.button_pressed,
	)
	var c: Vector2 = pr.get_center() + (Vector2(0.0, 1.5) if _cam_btn.button_pressed else Vector2.ZERO)
	var lens_c: Vector2 = c + Vector2(-2.2, -1.6)
	var lens_r: float = 6.8
	var glyph_col: Color = Color("#E0F2FE") if modified else Color("#FEF9C3")
	# Magnifier handle + shadow
	_cam_btn.draw_line(lens_c + Vector2(4.6, 4.6), lens_c + Vector2(10.6, 10.6), Color("#09070F"), 4.6, true)
	_cam_btn.draw_line(lens_c + Vector2(4.6, 4.6), lens_c + Vector2(10.0, 10.0), glyph_col, 2.6, true)
	# Lens ring + crisp tactical crosshair
	_cam_btn.draw_circle(lens_c, lens_r + 1.1, Color("#09070F"))
	_cam_btn.draw_circle(lens_c, lens_r - 0.6, Color("#0C4A6E") if modified else Color("#1E1B2E"))
	_cam_btn.draw_arc(lens_c, lens_r, 0.0, TAU, 20, glyph_col, 2.0, true)
	if modified:
		_cam_btn.draw_line(lens_c + Vector2(-3.2, 0.0), lens_c + Vector2(3.2, 0.0), Color("#38BDF8"), 1.6, true)
		_cam_btn.draw_line(lens_c + Vector2(0.0, -3.2), lens_c + Vector2(0.0, 3.2), Color("#38BDF8"), 1.6, true)
		_cam_btn.draw_circle(lens_c, 1.6, Color("#FEF9C3"))
	else:
		_cam_btn.draw_circle(lens_c + Vector2(-1.8, -1.8), 1.6, Color(1.0, 1.0, 1.0, 0.72))


func _draw_phase_track() -> void:
	if _phase_track == null:
		return
	var s: Vector2 = _phase_track.size
	if s.x <= 10.0 or s.y <= 3.0:
		return
	var sim: BattleSim = controller.sim if controller != null else null
	var overtime_at: float = maxf(10.0, float(sim.rules.get("overtimeAt", 180.0)) if sim != null else 180.0)
	var cur_t: float = sim.time if sim != null else 0.0
	var is_ot: bool = cur_t >= overtime_at
	var freeze_anim: bool = _is_reduce_flash() or (QA != null and QA.active)

	var outer_r: Rect2 = Rect2(Vector2.ZERO, s)
	var outer_poly: PackedVector2Array = CcDraw.chamfer_poly(outer_r, 2.5)
	_phase_track.draw_colored_polygon(outer_poly, Color("#09070F"))

	var inner_r: Rect2 = Rect2(Vector2(1.5, 1.5), Vector2(maxf(4.0, s.x - 3.0), maxf(2.0, s.y - 3.0)))
	_phase_track.draw_rect(inner_r, Color("#141022"))

	if is_ot:
		var ot_p: float = 0.65 if freeze_anim else (0.5 + 0.5 * sin(_vignette_t * 6.0))
		var c_top: Color = Color("#FACC15").lerp(Color("#F97316"), 0.35 + 0.45 * ot_p)
		var c_bot: Color = Color("#EF4444").lerp(Color("#B91C1C"), 0.40)
		CcDraw.draw_grad_poly(_phase_track, CcDraw.chamfer_poly(inner_r, 1.5), c_top, c_bot)
		_phase_track.draw_rect(Rect2(inner_r.position, Vector2(inner_r.size.x, inner_r.size.y * 0.42)), Color(1.0, 0.98, 0.80, 0.28 + 0.24 * ot_p))
		_phase_track.draw_polyline(CcDraw.close_polyline(outer_poly), Color("#FACC15"), 1.3, true)
		return

	var gp: Dictionary = sim.gameplay if (sim != null and not sim.gameplay.is_empty()) else _gameplay_cfg()
	var arena_cfg: Dictionary = gp.get("arena", {}) as Dictionary
	var pacing_cfg: Dictionary = arena_cfg.get("pacing", {}) as Dictionary
	var phases_raw: Variant = pacing_cfg.get("phases", [])
	var boundaries: Array[float] = [0.0, 60.0, 120.0]
	if phases_raw is Array and (phases_raw as Array).size() >= 2:
		boundaries.clear()
		for pv: Variant in (phases_raw as Array):
			if pv is Dictionary:
				boundaries.append(float((pv as Dictionary).get("fromSec", 0.0)))
		boundaries.sort()

	var prog_ratio: float = clampf(cur_t / overtime_at, 0.0, 1.0)
	var cur_x: float = inner_r.position.x + inner_r.size.x * prog_ratio
	var band_cols: Array[Color] = [Color("#38BDF8"), Color("#F59E0B"), Color("#F43F5E")]
	var band_cnt: int = boundaries.size()
	for bi: int in range(band_cnt):
		var start_sec: float = clampf(boundaries[bi], 0.0, overtime_at)
		var end_sec: float = clampf(boundaries[bi + 1], start_sec, overtime_at) if (bi + 1) < band_cnt else overtime_at
		if end_sec <= start_sec + 0.01:
			continue
		var bx0: float = inner_r.position.x + inner_r.size.x * (start_sec / overtime_at)
		var bx1: float = inner_r.position.x + inner_r.size.x * (end_sec / overtime_at)
		var bcol: Color = band_cols[mini(bi, band_cols.size() - 1)]
		var bcol_hi: Color = Color("#FACC15") if bi >= 2 else bcol.lightened(0.22)
		# Dimmed track preview band
		_phase_track.draw_rect(Rect2(Vector2(bx0, inner_r.position.y), Vector2(maxf(1.0, bx1 - bx0), inner_r.size.y)), Color(bcol.r, bcol.g, bcol.b, 0.24))
		# Active filled progress segment
		if cur_x > bx0:
			var fx1: float = minf(cur_x, bx1)
			var fill_r: Rect2 = Rect2(Vector2(bx0, inner_r.position.y), Vector2(maxf(1.0, fx1 - bx0), inner_r.size.y))
			if bi >= 2:
				var fpts: PackedVector2Array = PackedVector2Array([
					fill_r.position, Vector2(fill_r.end.x, fill_r.position.y),
					fill_r.end, Vector2(fill_r.position.x, fill_r.end.y),
				])
				_phase_track.draw_polygon(fpts, PackedColorArray([bcol, bcol_hi, bcol_hi, bcol]))
			else:
				_phase_track.draw_rect(fill_r, bcol)
			_phase_track.draw_rect(Rect2(fill_r.position, Vector2(fill_r.size.x, fill_r.size.y * 0.38)), Color(1.0, 1.0, 1.0, 0.28))

	# Gold divider ticks at phase boundaries
	for bi_t: int in range(1, band_cnt):
		var t_sec: float = clampf(boundaries[bi_t], 0.0, overtime_at)
		if t_sec <= 0.1 or t_sec >= overtime_at - 0.1:
			continue
		var tx: float = inner_r.position.x + inner_r.size.x * (t_sec / overtime_at)
		_phase_track.draw_line(Vector2(tx, 0.5), Vector2(tx, s.y - 0.5), Color("#09070F"), 3.0)
		_phase_track.draw_line(Vector2(tx, 1.0), Vector2(tx, s.y - 1.0), Color("#FDE047"), 1.5)

	# Glowing progress cursor
	var cy: float = s.y * 0.5
	var cx: float = clampf(cur_x, inner_r.position.x + 1.5, inner_r.end.x - 1.5)
	_phase_track.draw_circle(Vector2(cx, cy), 4.2, Color(0.99, 0.92, 0.45, 0.42))
	_phase_track.draw_circle(Vector2(cx, cy), 2.5, Color("#FEF9C3"))
	_phase_track.draw_polyline(CcDraw.close_polyline(outer_poly), Color("#475569"), 1.1, true)


func _draw_enemy_fan() -> void:
	var max_fan: int = clampi(maxi(6, _active_hand_size()), 2, 10)
	var n: int = clampi(_enemy_hand_count, 1, max_fan)
	var step_x: float = 14.5 if n <= 6 else (72.5 / float(maxi(1, n - 1)))
	var start_x: float = 14.0
	if _enemy_fan_flash > 0.01:
		var fl_a: float = _enemy_fan_flash * (0.24 if _is_reduce_flash() else 0.52)
		_enemy_fan_ctrl.draw_circle(_enemy_fan_ctrl.size * 0.5, 42.0, Color(0.94, 0.22, 0.24, fl_a * 0.45))
		_enemy_fan_ctrl.draw_rect(Rect2(Vector2(6.0, 0.0), _enemy_fan_ctrl.size - Vector2(12.0, 4.0)), Color(0.99, 0.45, 0.35, fl_a), false, 2.2)
	for i: int in range(n):
		var rx: float = start_x + float(i) * step_x
		var ry: float = -3.0 + absf(float(i) - float(n - 1) * 0.5) * 2.4
		var card_r: Rect2 = Rect2(Vector2(rx, ry), Vector2(32.0, 44.0))
		CcDraw.draw_card_back(_enemy_fan_ctrl, card_r, true)
		if _enemy_fan_flash > 0.05 and i == n - 1:
			_enemy_fan_ctrl.draw_rect(card_r.grow(1.5), Color(1.0, 0.85, 0.35, _enemy_fan_flash * 0.72), false, 1.8)


func _draw_blue_deck_stack() -> void:
	var sim: BattleSim = controller.sim if controller != null else null
	var r_cap: float = 100.0
	var r_val: float = 0.0
	if sim != null:
		r_cap = float((sim.gameplay.get("resonance", {}) as Dictionary).get("cap", 100.0))
		r_val = sim.resonance[0]
	var ratio: float = clampf(r_val / maxf(1.0, r_cap), 0.0, 1.0)
	var ready: bool = ratio >= 1.0
	var pct: int = clampi(int(round(ratio * 100.0)), 0, 100)
	var btn_sz: Vector2 = _pulse_btn.size if _pulse_btn.size.x > 10.0 else _pulse_btn.custom_minimum_size
	var dc: Vector2 = Vector2(btn_sz.x * 0.5, btn_sz.y * 0.47)
	var freeze_anim: bool = _is_reduce_flash() or (QA != null and QA.active)
	var anim_t: float = 0.0 if freeze_anim else _vignette_t
	var pulse: float = 0.65 if freeze_anim else (0.5 + 0.5 * sin(anim_t * 5.2))

	# Arcane Resonance Charge Halo & Progress Ring behind 3-stacked Sapphire Deck
	_pulse_btn.draw_circle(dc, 36.0, Color(0.05, 0.08, 0.16, 0.55))
	if ready:
		var halo_c: Color = Color("#FACC15").lerp(Color("#38BDF8"), 0.35 + 0.30 * pulse)
		_pulse_btn.draw_circle(dc, 41.0 + 2.5 * pulse, Color(0.22, 0.74, 0.97, 0.16 + 0.14 * pulse))
		_pulse_btn.draw_circle(dc, 37.5, Color(0.99, 0.84, 0.20, 0.22 + 0.16 * pulse))
		_pulse_btn.draw_arc(dc, 36.5, 0.0, TAU, 32, halo_c, 3.0, true)
		# Rotating 8-tick arcane compass ring
		var rot_base: float = anim_t * 1.15
		for ti: int in range(8):
			var ang: float = rot_base + float(ti) * (TAU / 8.0)
			var dir_v: Vector2 = Vector2(cos(ang), sin(ang))
			var is_cardinal: bool = (ti % 2 == 0)
			var r0: float = 33.0 if is_cardinal else 34.5
			var r1: float = 40.5 if is_cardinal else 39.0
			var tick_c: Color = Color("#FEF08A") if is_cardinal else Color("#38BDF8")
			_pulse_btn.draw_line(dc + dir_v * r0, dc + dir_v * r1, tick_c, 2.2 if is_cardinal else 1.6, true)
	elif ratio > 0.02:
		_pulse_btn.draw_arc(dc, 36.5, -PI * 0.5, -PI * 0.5 + TAU * ratio, 28, Color("#38BDF8"), 2.8, true)

	var card_x0: float = (btn_sz.x - 57.0) * 0.5
	for layer_i: int in [2, 1, 0]:
		var off: Vector2 = Vector2(float(layer_i) * 3.5, float(layer_i) * 2.8)
		var cr: Rect2 = Rect2(Vector2(card_x0, 3.0) + off, Vector2(50.0, 64.0))
		CcDraw.draw_card_back(_pulse_btn, cr, false)
		if ready and layer_i == 0:
			var rim_col: Color = Color("#FDE047").lerp(Color("#7DD3FC"), pulse * 0.45)
			_pulse_btn.draw_rect(cr.grow(1.5), rim_col, false, 2.4)

	# Base chamfered badge pill: "⚡ XUNG LÕI" when 100% ready, compact "%" always visible (even when "ĐẦY TAY!")
	var f: Font = ThemeFactory.font_bold()
	if ready:
		var pill_r: Rect2 = Rect2(Vector2(1.5, btn_sz.y - 18.0), Vector2(maxf(52.0, btn_sz.x - 3.0), 17.0))
		var pill_pts: PackedVector2Array = CcDraw.chamfer_poly(pill_r, 4.0)
		_pulse_btn.draw_colored_polygon(CcDraw.shift_poly(pill_pts, Vector2(0.0, 1.5)), Color(0.0, 0.0, 0.0, 0.65))
		CcDraw.draw_grad_poly(_pulse_btn, pill_pts, Color("#B45309").lerp(Color("#0369A1"), pulse * 0.35), Color("#451A03"))
		_pulse_btn.draw_polyline(CcDraw.close_polyline(pill_pts), Color("#FEF08A"), 1.6, true)
		if f != null:
			var by: float = pill_r.position.y + 12.2
			_pulse_btn.draw_string_outline(f, Vector2(pill_r.position.x, by), "⚡ XUNG LÕI", HORIZONTAL_ALIGNMENT_CENTER, pill_r.size.x, 9, 3, Color("#09070F"))
			_pulse_btn.draw_string(f, Vector2(pill_r.position.x, by), "⚡ XUNG LÕI", HORIZONTAL_ALIGNMENT_CENTER, pill_r.size.x, 9, Color("#FEF9C3"))
	else:
		var pw: float = 42.0
		var pct_r: Rect2 = Rect2(Vector2((btn_sz.x - pw) * 0.5, btn_sz.y - 17.0), Vector2(pw, 16.0))
		var pct_pts: PackedVector2Array = CcDraw.chamfer_poly(pct_r, 3.5)
		_pulse_btn.draw_colored_polygon(pct_pts, Color(0.07, 0.10, 0.20, 0.92))
		_pulse_btn.draw_polyline(CcDraw.close_polyline(pct_pts), Color("#38BDF8"), 1.3, true)
		if f != null:
			var pct_s: String = "%d%%" % pct
			var py: float = pct_r.position.y + 11.8
			_pulse_btn.draw_string_outline(f, Vector2(pct_r.position.x, py), pct_s, HORIZONTAL_ALIGNMENT_CENTER, pct_r.size.x, 10, 3, Color("#09070F"))
			_pulse_btn.draw_string(f, Vector2(pct_r.position.x, py), pct_s, HORIZONTAL_ALIGNMENT_CENTER, pct_r.size.x, 10, Color("#BAE6FD"))


static func _make_hp_glass_overlay() -> Control:
	var gl: Control = Control.new()
	gl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gl.draw.connect(func() -> void:
		var s: Vector2 = gl.size
		if s.x <= 8.0 or s.y <= 6.0:
			return
		# Glossy upper cylindrical glass reflection band
		gl.draw_rect(Rect2(Vector2(3.5, 2.5), Vector2(maxf(4.0, s.x - 7.0), s.y * 0.34)), Color(1.0, 1.0, 1.0, 0.24))

		# 25% / 50% / 75% engraved notches along top & bottom rails (clear of centered HP number)
		for frac: float in [0.25, 0.50, 0.75]:
			var nx: float = round(s.x * frac)
			var nh: float = 6.2 if is_equal_approx(frac, 0.50) else 4.6
			gl.draw_line(Vector2(nx, 1.5), Vector2(nx, 1.5 + nh), Color(0.03, 0.02, 0.06, 0.80), 2.0)
			gl.draw_line(Vector2(nx + 1.0, 1.5), Vector2(nx + 1.0, 1.0 + nh), Color(1.0, 0.96, 0.82, 0.42), 1.0)
			gl.draw_line(Vector2(nx, s.y - 1.5 - nh), Vector2(nx, s.y - 1.5), Color(0.03, 0.02, 0.06, 0.80), 2.0)
			gl.draw_line(Vector2(nx + 1.0, s.y - 1.0 - nh), Vector2(nx + 1.0, s.y - 1.5), Color(1.0, 0.96, 0.82, 0.42), 1.0)

		# Castle Crush double rim (metallic inner highlight + dark obsidian outer border)
		gl.draw_rect(Rect2(Vector2(2.0, 2.0), s - Vector2(4.0, 4.0)), Color(1.0, 1.0, 1.0, 0.78), false, 1.6)
		gl.draw_rect(Rect2(Vector2(0.5, 0.5), s - Vector2(1.0, 1.0)), Color("#09070F"), false, 2.0)

		# 4 Burnished-Bronze Corner Clasps
		var arm: float = minf(8.0, minf(s.x, s.y) * 0.30)
		var thk: float = 3.0
		for sx: float in [0.0, 1.0]:
			for sy: float in [0.0, 1.0]:
				var cx: float = 0.5 if sx < 0.5 else (s.x - 0.5)
				var cy: float = 0.5 if sy < 0.5 else (s.y - 0.5)
				var dx: float = 1.0 if sx < 0.5 else -1.0
				var dy: float = 1.0 if sy < 0.5 else -1.0
				var clasp: PackedVector2Array = PackedVector2Array([
					Vector2(cx, cy),
					Vector2(cx + dx * arm, cy),
					Vector2(cx + dx * (arm - 1.2), cy + dy * thk),
					Vector2(cx + dx * thk, cy + dy * thk),
					Vector2(cx + dx * thk, cy + dy * (arm - 1.2)),
					Vector2(cx, cy + dy * arm),
				])
				CcDraw.draw_grad_poly(gl, clasp, Color("#FEF08A"), Color("#92400E"))
				gl.draw_polyline(CcDraw.close_polyline(clasp), Color("#271505"), 1.1, true)
				gl.draw_circle(Vector2(cx + dx * 2.1, cy + dy * 2.1), 0.95, Color("#FFFBEB"))
	)
	return gl


func _make_player_crown_badge() -> Control:
	var ctrl: Control = Control.new()
	ctrl.custom_minimum_size = Vector2(36.0, 34.0)
	ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctrl.draw.connect(func() -> void:
		var c: Vector2 = ctrl.size * 0.5 + Vector2(0, 2)
		CcDraw.draw_crown_shield(ctrl, c, 15.5, Color("#0284C7"), Color("#F8FAFC"))
		var f: Font = ThemeFactory.font_bold()
		if f != null:
			var lvl_str: String = str(_p_castle_lvl)
			ctrl.draw_string_outline(f, Vector2(0.0, c.y + 6.0), lvl_str, HORIZONTAL_ALIGNMENT_CENTER, ctrl.size.x, 14, 4, Color("#09070F"))
			ctrl.draw_string(f, Vector2(0.0, c.y + 6.0), lvl_str, HORIZONTAL_ALIGNMENT_CENTER, ctrl.size.x, 14, Color("#FFFFFF"))
	)
	return ctrl


static func _make_crown_badge(side: int, lvl: int) -> Control:
	var ctrl: Control = Control.new()
	ctrl.custom_minimum_size = Vector2(36.0, 34.0)
	ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctrl.draw.connect(func() -> void:
		var c: Vector2 = ctrl.size * 0.5 + Vector2(0, 2)
		var fill_c: Color = Color("#0284C7") if side == 0 else Color("#DC2626")
		CcDraw.draw_crown_shield(ctrl, c, 15.5, fill_c, Color("#F8FAFC"))
		var f: Font = ThemeFactory.font_bold()
		if f != null:
			ctrl.draw_string_outline(f, Vector2(0.0, c.y + 6.0), str(lvl), HORIZONTAL_ALIGNMENT_CENTER, ctrl.size.x, 14, 4, Color("#09070F"))
			ctrl.draw_string(f, Vector2(0.0, c.y + 6.0), str(lvl), HORIZONTAL_ALIGNMENT_CENTER, ctrl.size.x, 14, Color("#FFFFFF"))
	)
	return ctrl


static func _make_vn_flag() -> Control:
	var ctrl: Control = Control.new()
	ctrl.custom_minimum_size = Vector2(26.0, 18.0)
	ctrl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctrl.draw.connect(func() -> void:
		var r: Rect2 = Rect2(Vector2.ZERO, ctrl.size)
		ctrl.draw_rect(r, Color("#DA251D"))
		ctrl.draw_circle(r.get_center(), 4.2, Color("#FFFF00"))
		ctrl.draw_rect(r, Color("#F8FAFC"), false, 1.2)
	)
	return ctrl


func _build_toast(parent: Control) -> void:
	_toast_lbl = Label.new()
	_toast_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_lbl.offset_top = 86.0
	_toast_lbl.offset_left = -260.0
	_toast_lbl.offset_right = 260.0
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.modulate.a = 0.0
	_toast_lbl.add_theme_color_override("font_color", Color("#FDE047"))
	_toast_lbl.add_theme_font_size_override("font_size", 20)
	parent.add_child(_toast_lbl)


func _build_pause_overlay() -> void:
	_pause_overlay = ColorRect.new()
	_pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.color = Color(0.03, 0.02, 0.07, 0.78)
	_pause_overlay.visible = false
	add_child(_pause_overlay)

	var cc: CenterContainer = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(cc)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(420.0, 340.0)
	panel.add_theme_stylebox_override("panel", ThemeFactory.violet_modal_style())
	cc.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	vb.add_child(CcRibbonHeader.new("TẠM DỪNG TRẬN ĐẤU", "gold"))

	_pause_btns.clear()
	var p_btn_h: float = _min_touch_px(52.0)
	var resume_btn: CcBevelButton = CcBevelButton.new("TIẾP TỤC CHIẾN ĐẤU", "green", 12.0)
	resume_btn.custom_minimum_size = Vector2(280.0, maxf(54.0, p_btn_h))
	resume_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	resume_btn.pressed.connect(func() -> void: _set_paused(false))
	vb.add_child(resume_btn)
	_pause_btns.append(resume_btn)

	var settings_btn: CcBevelButton = CcBevelButton.new("CÀI ĐẶT ÂM THANH", "blue", 12.0)
	settings_btn.custom_minimum_size = Vector2(280.0, p_btn_h)
	settings_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	settings_btn.pressed.connect(func() -> void:
		if Router != null:
			Router.push_overlay(str(Router.SCENES["settings"]))
	)
	vb.add_child(settings_btn)
	_pause_btns.append(settings_btn)

	var restart_btn: CcBevelButton = CcBevelButton.new("CHƠI LẠI TRẬN NÀY", "amber", 12.0)
	restart_btn.custom_minimum_size = Vector2(280.0, p_btn_h)
	restart_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	restart_btn.pressed.connect(_on_restart_pressed)
	vb.add_child(restart_btn)
	_pause_btns.append(restart_btn)

	var surrender_btn: CcBevelButton = CcBevelButton.new("ĐẦU HÀNG", "crimson", 12.0)
	surrender_btn.custom_minimum_size = Vector2(280.0, p_btn_h)
	surrender_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	surrender_btn.pressed.connect(_on_surrender_pressed)
	vb.add_child(surrender_btn)
	_pause_btns.append(surrender_btn)


func _build_end_overlay() -> void:
	_end_overlay = ColorRect.new()
	_end_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end_overlay.color = Color(0.03, 0.02, 0.07, 0.68)
	_end_overlay.visible = false
	add_child(_end_overlay)

	var cc: CenterContainer = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end_overlay.add_child(cc)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	cc.add_child(vb)

	_end_shield = CcHeraldicShield.new(true, _match_rp_delta(true))
	_end_shield.custom_minimum_size = Vector2(480.0, 320.0)
	vb.add_child(_end_shield)

	_end_btns = HBoxContainer.new()
	_end_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	_end_btns.add_theme_constant_override("separation", 18)
	_end_btns.visible = false
	vb.add_child(_end_btns)

	var ok_btn: CcBevelButton = CcBevelButton.new("OK", "green", 16.0)
	_end_ok_btn = ok_btn
	ok_btn.custom_minimum_size = Vector2(220.0, _min_touch_px(74.0))
	ok_btn.add_theme_font_size_override("font_size", 28)
	ok_btn.pressed.connect(func() -> void:
		if Router != null and ResourceLoader.exists(str(Router.SCENES.get("result", ""))):
			Router.go("result")
		else:
			_on_replay_new_seed()
	)
	_end_btns.add_child(ok_btn)


func _on_state_changed() -> void:
	if controller == null or controller.sim == null:
		return
	var t_hud0: int = Time.get_ticks_usec() if perf_profiling else 0
	var sim: BattleSim = controller.sim

	# Core HP & Tower pips (cached StyleBoxFlats + 6-bit mask guard)
	_p_core_bar.max_value = sim.max_core
	_p_core_bar.value = sim.cores[0]
	_p_core_lbl.text = str(int(ceil(sim.cores[0])))
	_e_core_bar.max_value = sim.max_core
	_e_core_bar.value = sim.cores[1]
	_e_core_lbl.text = str(int(ceil(sim.cores[1])))

	if sim.hands.size() > 1 and _enemy_hand_count != (sim.hands[1] as Array).size():
		_enemy_hand_count = (sim.hands[1] as Array).size()
		_enemy_fan_ctrl.queue_redraw()

	if _pip_sb_ally_alive == null or _pip_sb_enemy_alive == null or _pip_sb_destroyed == null:
		_rebuild_tower_pip_styles()
	var pip_mask: int = 0
	for t: Dictionary in sim.towers:
		var t_side: int = int(t.get("side", 0))
		var t_lane: int = int(t.get("lane", 0))
		if t_lane >= 0 and t_lane < 3 and float(t.get("hp", 0.0)) > 0.0:
			pip_mask |= (1 << (t_side * 3 + t_lane))
	if pip_mask != _last_tower_pip_mask:
		_last_tower_pip_mask = pip_mask
		for side_i: int in range(2):
			var pips: Array[Panel] = _p_pips if side_i == 0 else _e_pips
			var alive_sb: StyleBoxFlat = _pip_sb_ally_alive if side_i == 0 else _pip_sb_enemy_alive
			for lane_i: int in range(mini(3, pips.size())):
				var is_alive: bool = (pip_mask & (1 << (side_i * 3 + lane_i))) != 0
				pips[lane_i].add_theme_stylebox_override("panel", alive_sb if is_alive else _pip_sb_destroyed)

	# Timer & Pacing Phase Pill + Phase Progress Track
	var overtime_at: float = float(sim.rules.get("overtimeAt", 180.0))
	var is_overtime: bool = sim.time >= overtime_at
	var next_timer_txt: String = ""
	if not is_overtime:
		var rem: int = maxi(0, int(ceil(overtime_at - sim.time)))
		next_timer_txt = "%02d:%02d" % [rem / 60, rem % 60]
	else:
		var ot: int = int(sim.time - overtime_at)
		next_timer_txt = "2× MANA +%ds" % ot
		if not _overtime_announced:
			_overtime_announced = true
			var copy_cfg: Dictionary = _copy_cfg()
			var ot_banner: String = str(copy_cfg.get("overtimeBanner", "🔥 QUÁ TẢI LÕI AETHER!")).strip_edges()
			show_herald_banner(ot_banner if ot_banner != "" else "🔥 QUÁ TẢI LÕI AETHER!", "gold")
			if AudioBus != null:
				AudioBus.play_archetype_sfx("banner_horn", 0.02, -4.0)
	if next_timer_txt != _last_timer_text or is_overtime != _last_timer_ot:
		_last_timer_text = next_timer_txt
		_last_timer_ot = is_overtime
		_timer_lbl.text = next_timer_txt
		_timer_lbl.add_theme_color_override("font_color", Color("#FEF08A") if is_overtime else Color("#F8FAFC"))

	var phase_track_q: int = -2 if is_overtime else int(floor(sim.time * 4.0))
	if _phase_track != null and phase_track_q != _last_phase_track_q:
		_last_phase_track_q = phase_track_q
		_phase_track.queue_redraw()

	var phase_dict: Dictionary = PacingSystem.current_phase(sim.gameplay, sim.time) if sim.has_arena else {}
	var phase_id: String = str(phase_dict.get("id", "clash"))
	var phase_label: String = str(phase_dict.get("label", "GIAO TRANH"))
	var phase_mps: float = float(phase_dict.get("manaPerSecond", sim.rules.get("manaPerSecond", 1.05)))
	var total_cd_ref: float = float(phase_dict.get("cardCooldown", sim.rules.get("cardCooldown", 1.8)))
	_is_double_mana_phase = (phase_id == "double")

	if _phase_pill != null and _phase_lbl != null:
		var rate_s: String = _format_rate(phase_mps)
		_phase_lbl.text = ("⚡ %s · %s/s" if phase_id == "double" else "%s · %s/s") % [phase_label, rate_s]
		if phase_id != _last_phase_pill_id:
			_last_phase_pill_id = phase_id
			var p_bg: Color = Color("#0C1A2EE8")
			var p_bd: Color = Color("#38BDF8")
			var p_tx: Color = Color("#BAE6FD")
			if phase_id == "clash":
				p_bg = Color("#261A0CE8")
				p_bd = Color("#F59E0B")
				p_tx = Color("#FDE68A")
			elif phase_id == "double":
				p_bg = Color("#2E0B22EE")
				p_bd = Color("#F43F5E")
				p_tx = Color("#FEF08A")
			var ph_sb: StyleBoxFlat = ThemeFactory.pill(p_bg, p_bd)
			ph_sb.content_margin_left = 8.0
			ph_sb.content_margin_right = 8.0
			ph_sb.content_margin_top = 1.0
			ph_sb.content_margin_bottom = 1.0
			_phase_pill.add_theme_stylebox_override("panel", ph_sb)
			_phase_lbl.add_theme_color_override("font_color", p_tx)

	if _x2_countdown_wrap != null and _x2_countdown_lbl != null:
		var x2_sec: float = _double_mana_start_sec()
		var show_x2_cd: bool = sim.has_arena and sim.phase == "playing" and sim.time >= (x2_sec - 10.0) and sim.time < x2_sec
		_x2_countdown_wrap.visible = show_x2_cd
		if show_x2_cd:
			var rem_x2: int = clampi(int(ceil(x2_sec - sim.time)), 1, 10)
			_x2_countdown_lbl.text = "MANA X2 sau 0:%02d" % rem_x2

	if _last_pacing_id != "" and _last_pacing_id != "double" and phase_id == "double":
		var copy_cfg_dm: Dictionary = _copy_cfg()
		var dm_banner: String = str(copy_cfg_dm.get("doubleManaBanner", "⚡ MANA X2!")).strip_edges()
		show_herald_banner(dm_banner if dm_banner != "" else "⚡ MANA X2!", "gold")
		if _is_live_combat_for_announce():
			AudioBus.announce("mana_double")
	_last_pacing_id = phase_id

	# Mana Hexagon + Dynamic Faceted Crystal Gems
	var cur_mana: float = sim.mana[0]
	var whole: int = int(floor(cur_mana))
	var max_mana_f: float = _active_max_mana_f()
	var max_m: int = int(round(max_mana_f))
	var target_gem_cnt: int = clampi(max_m, 1, 14)
	if _mana_gems.size() != target_gem_cnt:
		_rebuild_mana_gems(max_mana_f)
	if whole > _last_whole_mana:
		_last_whole_mana = whole
		_mana_big_crystal.pivot_offset = _mana_big_crystal.size * 0.5
		_mana_big_crystal.scale = Vector2(1.22, 1.22)
		create_tween().tween_property(_mana_big_crystal, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK)
	elif whole < _last_whole_mana:
		_last_whole_mana = whole
	_mana_big_crystal.set_state(whole, whole > 0, false, -1.0, _is_double_mana_phase)
	var mana_q: int = int(round(cur_mana * 20.0))
	var max_mana_q: int = int(round(max_mana_f * 10.0))
	var mana_changed: bool = (mana_q != _last_drawn_mana_q or max_mana_q != _last_drawn_max_mana_q or _is_double_mana_phase != _last_drawn_x2)
	if mana_changed:
		var x2_or_max_changed: bool = (max_mana_q != _last_drawn_max_mana_q or _is_double_mana_phase != _last_drawn_x2)
		_last_drawn_mana_q = mana_q
		_last_drawn_max_mana_q = max_mana_q
		_last_drawn_x2 = _is_double_mana_phase
		if x2_or_max_changed:
			if _is_double_mana_phase:
				_mana_max_lbl.text = "⚡ MANA X2 · TỐI ĐA: %d" % max_m
				_mana_max_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
			else:
				_mana_max_lbl.text = "TỐI ĐA: %d" % max_m
				_mana_max_lbl.add_theme_color_override("font_color", Color("#7DD3FC"))
		_update_mana_bar_shader(cur_mana, max_mana_f)
		if _mana_gems_wrap != null and _mana_bar_mat == null:
			_mana_gems_wrap.queue_redraw()
		if _mana_x2_glow != null and (x2_or_max_changed or _is_double_mana_phase):
			_mana_x2_glow.queue_redraw()

	var gem_total: int = maxi(1, _mana_gems.size())
	if max_mana_f <= 14.0:
		for i: int in range(_mana_gems.size()):
			var filled: bool = i < whole
			var frac: float = clampf(cur_mana - float(whole), 0.0, 1.0) if i == whole else (1.0 if filled else 0.0)
			var is_empty: bool = (not filled) and (frac <= 0.02)
			_mana_gems[i].set_state(i + 1, filled, is_empty, frac, _is_double_mana_phase)
	else:
		var scaled_mana: float = clampf(cur_mana / max_mana_f, 0.0, 1.0) * float(gem_total)
		var scaled_whole: int = int(floor(scaled_mana + 1e-6))
		for i: int in range(_mana_gems.size()):
			var filled: bool = i < scaled_whole
			var frac: float = clampf(scaled_mana - float(scaled_whole), 0.0, 1.0) if i == scaled_whole else (1.0 if filled else 0.0)
			var is_empty: bool = (not filled) and (frac <= 0.02)
			var gem_num: int = int(round(float(i + 1) * max_mana_f / float(gem_total)))
			_mana_gems[i].set_state(gem_num, filled, is_empty, frac, _is_double_mana_phase)

	# Hand affordability (grayscale shader when unaffordable; lift only while actively dragged)
	var cd_map: Dictionary = sim.cooldowns[0]
	for i: int in range(_hand_cards.size()):
		var cv: CardView = _hand_cards[i]
		if not cv.visible:
			continue
		var ok_mana: bool = cur_mana + 1e-8 >= float(cv.cost)
		var cd_end: float = float(cd_map.get(cv.card_id, 0.0))
		var on_cd: bool = cd_end > sim.time
		cv.set_affordable(ok_mana and not on_cd)
		if on_cd:
			var sp_cd: float = _resolve_spell_cooldown(sim, cv.card_id, total_cd_ref) if cv.is_spell else total_cd_ref
			cv.set_cooldown(clampf((cd_end - sim.time) / maxf(0.1, sp_cd), 0.0, 1.0))
		else:
			cv.set_cooldown(0.0)
		var draw_running: bool = (i < _hand_draw_tweens.size() and _hand_draw_tweens[i] != null and _hand_draw_tweens[i].is_valid() and _hand_draw_tweens[i].is_running())
		if not draw_running:
			var is_active: bool = (card_drag != null and card_drag._dragging_card == cv)
			cv.set_selected_lift(is_active)

	_refresh_hand_merge_hints()

	# Fallback delta check on kills (e.g. online snapshot)
	if sim.stats.size() > 0:
		var sim_kills: int = int((sim.stats[0] as Dictionary).get("kills", 0))
		if sim_kills > _last_known_kills:
			var delta_k: int = sim_kills - _last_known_kills
			_last_known_kills = sim_kills
			for _k: int in range(mini(delta_k, 5)):
				_register_player_kill("")
		elif sim_kills < _last_known_kills:
			_last_known_kills = sim_kills
			_kill_timestamps.clear()

	# Deck / Resonance status + Animated 100% Ready Feedback
	var r_cap: float = maxf(1.0, float((sim.gameplay.get("resonance", {}) as Dictionary).get("cap", 100.0)))
	var r_val: float = sim.resonance[0]
	var is_res_ready: bool = r_val >= r_cap
	if not _resonance_seeded:
		_resonance_seeded = true
		_resonance_ready = is_res_ready
	elif is_res_ready and not _resonance_ready:
		_resonance_ready = true
		if QA == null or not QA.active:
			if _pulse_btn != null:
				_pulse_btn.pivot_offset = _pulse_btn.size * 0.5
				if _res_ready_tw != null and _res_ready_tw.is_valid():
					_res_ready_tw.kill()
				_res_ready_tw = create_tween()
				_res_ready_tw.tween_property(_pulse_btn, "scale", Vector2(1.16, 1.16), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				_res_ready_tw.tween_property(_pulse_btn, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				if _ghost_layer != null and is_instance_valid(_ghost_layer) and _pulse_btn.size.x > 1.0:
					UiFx.spawn_shockwave_sparks(_ghost_layer, _pulse_btn.get_global_rect().get_center(), Color("#FACC15"), 18)
			if AudioBus != null and not controller.is_replay:
				AudioBus.play_archetype_sfx("card_reveal_rare", 0.03, -4.5)
	elif not is_res_ready:
		_resonance_ready = false

	if is_res_ready:
		_deck_status_lbl.text = "CỘNG HƯỞNG!"
		_deck_status_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
	else:
		var visible_cnt: int = 0
		for cv: CardView in _hand_cards:
			if cv.visible:
				visible_cnt += 1
		var hand_cap: int = maxi(1, _hand_cards.size())
		_deck_status_lbl.text = "ĐẦY TAY!" if visible_cnt >= hand_cap else ("%d%% LÕI" % int(round(r_val)))
		_deck_status_lbl.add_theme_color_override("font_color", Color("#FCA5A5") if visible_cnt >= hand_cap else Color("#7DD3FC"))
	_pulse_btn.queue_redraw()

	_check_hand_sync()
	if _replay_bar != null and _replay_bar.visible:
		if _replay_info_lbl != null:
			_replay_info_lbl.text = "🎬 REPLAY · T%d (%ds)" % [sim.tick, int(sim.time)]
		if _replay_track != null:
			_replay_track.queue_redraw()

	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_syn_ms >= 250:
		_last_syn_ms = now_ms
		_refresh_synergies()
		if _dps_drawer != null and _dps_drawer.visible:
			_refresh_dps_drawer()
	if perf_profiling:
		last_hud_usec += Time.get_ticks_usec() - t_hud0


func _check_hand_sync() -> void:
	if controller == null or controller.sim == null:
		return
	var sig: String = ""
	for c_var: Variant in controller.sim.hands[0]:
		var c: Dictionary = c_var as Dictionary
		sig += "%s:%s," % [str(c.get("id", "")), str(c.get("uid", 0))]
	if sig != _hand_signature:
		_refresh_hand()


func _refresh_hand() -> void:
	if controller == null or controller.sim == null:
		return
	var hand: Array = controller.sim.hands[0]
	var target_slots: int = clampi(maxi(_active_hand_size(), hand.size()), 2, 10)
	if _hand_cards.size() != target_slots:
		_rebuild_hand_slots(target_slots)
	var slot_cnt: int = _hand_cards.size()
	var card_sz: Vector2 = Vector2(96.0, 122.0) if slot_cnt <= 6 else Vector2(clampf(floor(580.0 / float(slot_cnt)), 66.0, 92.0), 114.0 if slot_cnt <= 8 else 104.0)
	var sig: String = ""
	var had_prev_hand: bool = (_hand_signature != "")
	var played_draw_sfx: bool = false
	for i: int in range(_hand_cards.size()):
		if i < hand.size():
			var c: Dictionary = hand[i] as Dictionary
			var cid: String = str(c.get("id", ""))
			var cuid: int = int(c.get("uid", -1))
			var prev_uid: int = _last_slot_uids[i]
			_last_slot_uids[i] = cuid
			_hand_cards[i].visible = true
			_hand_cards[i].set_battle_hand_mode(true)
			_hand_cards[i].setup(cid, cuid, false, card_sz, true)
			if had_prev_hand and prev_uid != cuid and (QA == null or not QA.active):
				if AudioBus != null and not played_draw_sfx:
					played_draw_sfx = true
					AudioBus.play_archetype_sfx("card_flip", 0.05, -7.0)
				# Castle Crush card draw quadratic Bezier arc from bottom-right draw pile into slot!
				var slot_cv: CardView = _hand_cards[i]
				if _hand_draw_tweens[i] != null and _hand_draw_tweens[i].is_valid():
					_hand_draw_tweens[i].kill()
				var to_center: Vector2 = slot_cv.get_global_rect().get_center()
				var has_rects: bool = slot_cv.size.x > 1.0 and _pulse_btn != null and _pulse_btn.size.x > 1.0
				var start_off: Vector2 = (_pulse_btn.get_global_rect().get_center() - to_center) if has_rects else Vector2(220.0, 24.0)
				var ctrl_off: Vector2 = start_off * 0.5 + Vector2(0.0, -76.0)
				slot_cv.offset_transform_enabled = true
				slot_cv.offset_transform_position = start_off
				slot_cv.offset_transform_scale = Vector2(0.48, 0.48)
				slot_cv.offset_transform_rotation = deg_to_rad(-12.0)
				slot_cv.set_flip_3d(0.0, -0.14, 0.18)
				var ctw: Tween = create_tween().set_parallel(true)
				_hand_draw_tweens[i] = ctw
				ctw.tween_method(func(u: float) -> void:
					if is_instance_valid(slot_cv):
						slot_cv.offset_transform_position = start_off.lerp(ctrl_off, u).lerp(ctrl_off.lerp(Vector2.ZERO, u), u)
						slot_cv.set_flip_3d(u, lerpf(-0.14, 0.0, u), lerpf(0.18, 0.0, u))
				, 0.0, 1.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				ctw.tween_property(slot_cv, "offset_transform_scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				ctw.tween_property(slot_cv, "offset_transform_rotation", 0.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				ctw.chain().tween_callback(func() -> void:
					if is_instance_valid(slot_cv):
						slot_cv.offset_transform_rotation = 0.0
						slot_cv.reset_flip_3d()
					_on_state_changed()
				)
			sig += "%s:%s," % [cid, str(cuid)]
		else:
			if _hand_draw_tweens[i] != null and _hand_draw_tweens[i].is_valid():
				_hand_draw_tweens[i].kill()
			_hand_draw_tweens[i] = null
			_hand_cards[i].reset_flip_3d()
			_hand_cards[i].visible = false
			_last_slot_uids[i] = -99
	_hand_signature = sig
	_refresh_hand_merge_hints()


func _refresh_hand_merge_hints() -> void:
	if controller == null or controller.sim == null:
		return
	var best_star_by_id: Dictionary = {}
	for u: Dictionary in controller.sim.units:
		if int(u.get("side", -1)) != 0 or float(u.get("hp", 0.0)) <= 0.0:
			continue
		var hid: String = str(u.get("heroId", ""))
		var st: int = int(u.get("star", 1))
		if hid != "" and st < 3:
			best_star_by_id[hid] = maxi(int(best_star_by_id.get(hid, 0)), st)
	for cv: CardView in _hand_cards:
		if not cv.visible or cv.is_spell:
			cv.set_merge_hint(0)
			continue
		var match_star: int = int(best_star_by_id.get(cv.card_id, 0))
		cv.set_merge_hint(match_star + 1 if match_star > 0 and match_star < 3 else 0)


func _on_combat_event(ev: Dictionary) -> void:
	var kind: String = str(ev.get("type", ""))
	var ev_side: int = int(ev.get("side", 0))
	if kind == "core":
		var target_bar: ProgressBar = _p_core_bar if ev_side == 0 else _e_core_bar
		if target_bar != null and target_bar.get_parent() is Control:
			var wrap: Control = target_bar.get_parent() as Control
			wrap.pivot_offset = wrap.size * 0.5
			wrap.scale = Vector2(1.12, 1.16)
			create_tween().tween_property(wrap, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if ev_side == 0:
			_core_hit_flash = 0.12 if _is_reduce_flash() else 0.34
			if _edge_vignette != null:
				_edge_vignette.queue_redraw()
	elif kind == "death" and ev_side == 1:
		_last_known_kills += 1
		_register_player_kill(str(ev.get("heroId", "")))
	elif kind == "skill" and ev_side == 0:
		var sk_hero: String = str(ev.get("heroId", ""))
		if sk_hero != "" and (QA == null or not QA.active):
			var now_ms: int = Time.get_ticks_msec()
			var ult_cd_ms: int = maxi(0, int(round(float(_combat_ui_cfg().get("ultCutinCooldownSec", 4.5)) * 1000.0)))
			if now_ms - _last_ult_cutin_ms >= ult_cd_ms:
				_last_ult_cutin_ms = now_ms
				show_ult_splash(sk_hero, str(ev.get("label", "")), false)
	elif (kind == "spawn" or kind == "skill") and ev_side == 1:
		_trigger_enemy_fan_flash()
	elif kind == "tower":
		if ev_side == 1:
			show_herald_banner("⚔ PHÁ HỦY TRỤ ĐỊCH — +NĂNG LƯỢNG!", "gold")
			if _is_live_combat_for_announce():
				AudioBus.announce("tower_down")
		else:
			show_herald_banner("⚠ MẤT TRỤ PHÒNG THỦ!", "red")
			if _is_live_combat_for_announce():
				AudioBus.announce("ally_tower_down")
	elif kind == "merge" and ev_side == 0:
		var m_star: int = int(ev.get("value", 2))
		var m_hid: String = str(ev.get("heroId", ""))
		var m_name: String = str(GameData.get_hero(m_hid).get("name", m_hid)).to_upper()
		if m_star >= 3:
			show_herald_banner("★★★ THÁNH HOÁ 3 SAO: %s!" % m_name, "gold")
		elif m_star == 2:
			show_herald_banner("★★ HỢP NHẤT 2 SAO: %s!" % m_name, "blue")
	if _tut_active:
		_advance_tutorial_on_event(kind, ev_side)


func _build_dps_drawer(parent: Control) -> void:
	var th_dps: float = _min_touch_px(44.0)
	_dps_drawer = PanelContainer.new()
	_dps_drawer.visible = false
	_dps_drawer.offset_left = 4.0
	_dps_drawer.offset_top = maxf(108.0, 64.0 + th_dps)
	_dps_drawer.offset_right = 260.0
	_dps_drawer.offset_bottom = _dps_drawer.offset_top + 250.0
	var dps_sb: StyleBoxFlat = ThemeFactory.violet_modal_style()
	dps_sb.content_margin_left = 10.0
	dps_sb.content_margin_right = 10.0
	dps_sb.content_margin_top = 10.0
	dps_sb.content_margin_bottom = 12.0
	_dps_drawer.add_theme_stylebox_override("panel", dps_sb)
	parent.add_child(_dps_drawer)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_dps_drawer.add_child(vb)

	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 6)
	vb.add_child(top_hb)
	var rib: CcRibbonHeader = CcRibbonHeader.new("⚔ SÁT THƯƠNG", "gold")
	rib.custom_minimum_size = Vector2(154.0, 34.0)
	rib.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rib.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_hb.add_child(rib)
	_dps_close_btn = ThemeFactory.make_close_button(func() -> void: _dps_drawer.visible = false, Vector2(th_dps, th_dps))
	top_hb.add_child(_dps_close_btn)

	_dps_rows_vb = VBoxContainer.new()
	_dps_rows_vb.add_theme_constant_override("separation", 5)
	vb.add_child(_dps_rows_vb)


func _toggle_dps_drawer() -> void:
	if _dps_drawer == null:
		return
	_dps_drawer.visible = not _dps_drawer.visible
	if _dps_drawer.visible:
		_refresh_dps_drawer()
		_dps_drawer.pivot_offset = Vector2(0.0, 40.0)
		_dps_drawer.scale = Vector2(0.88, 0.88)
		create_tween().tween_property(_dps_drawer, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _refresh_dps_drawer() -> void:
	if _dps_rows_vb == null or controller == null:
		return
	for ch: Node in _dps_rows_vb.get_children():
		ch.queue_free()
	var rows: Array[Dictionary] = controller.get_hero_breakdown()
	if rows.is_empty():
		var empty_l: Label = Label.new()
		empty_l.text = "Chưa có sát thương ghi nhận."
		empty_l.add_theme_font_size_override("font_size", 12)
		empty_l.add_theme_color_override("font_color", Color("#CBD5E1"))
		_dps_rows_vb.add_child(empty_l)
		return
	var top_dmg: float = maxf(1.0, float((rows[0] as Dictionary).get("damage", 1)))
	var limit: int = mini(5, rows.size())
	for i: int in range(limit):
		var r: Dictionary = rows[i] as Dictionary
		var hid: String = str(r.get("heroId", "solan"))
		var dmg: int = int(r.get("damage", 0))
		var st: int = clampi(int(r.get("star", 1)), 1, 3)
		var h_cfg: Dictionary = GameData.get_hero(hid) if GameData != null else {}
		var h_name: String = str(h_cfg.get("name", hid))
		var role_id: String = str(h_cfg.get("role", "vanguard"))
		var r_col: Color = CcIcons.role_color(role_id)
		var st_str: String = "★".repeat(st)

		var rhb: HBoxContainer = HBoxContainer.new()
		rhb.add_theme_constant_override("separation", 6)
		_dps_rows_vb.add_child(rhb)

		rhb.add_child(CcIcons.make_control("role", role_id, Vector2(18.0, 18.0), true))

		var rvb: VBoxContainer = VBoxContainer.new()
		rvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rvb.add_theme_constant_override("separation", 2)
		rhb.add_child(rvb)

		var l_hb: HBoxContainer = HBoxContainer.new()
		rvb.add_child(l_hb)
		var nl: Label = Label.new()
		nl.text = "%s %s" % [h_name, st_str]
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.add_theme_font_size_override("font_size", 12)
		nl.add_theme_color_override("font_color", Color("#F8FAFC"))
		l_hb.add_child(nl)
		var dl: Label = Label.new()
		dl.text = str(dmg)
		dl.add_theme_font_size_override("font_size", 12)
		dl.add_theme_color_override("font_color", Color("#FEF08A"))
		l_hb.add_child(dl)

		var bar: ProgressBar = ProgressBar.new()
		bar.custom_minimum_size = Vector2(0.0, 8.0)
		bar.max_value = top_dmg
		bar.value = float(dmg)
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background", ThemeFactory.pill(Color("#140F24"), Color("#334155")))
		bar.add_theme_stylebox_override("fill", ThemeFactory.pill(r_col, r_col.lightened(0.32)))
		rvb.add_child(bar)


func _build_herald_banner(parent: Control) -> void:
	_herald_wrap = CenterContainer.new()
	_herald_wrap.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_herald_wrap.offset_top = 64.0
	_herald_wrap.offset_bottom = 112.0
	_herald_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_herald_wrap.visible = false
	parent.add_child(_herald_wrap)

	_herald_rib = CcRibbonHeader.new("⚔ PHÁ HỦY TRỤ ĐỊCH!", "gold")
	_herald_rib.custom_minimum_size = Vector2(430.0, 40.0)
	_herald_wrap.add_child(_herald_rib)


func show_herald_banner(msg: String, tone: String = "gold") -> void:
	if _herald_wrap == null or _herald_rib == null:
		return
	if _herald_tw != null and _herald_tw.is_valid():
		_herald_tw.kill()
	var sandbox_open: bool = (_sandbox_drawer != null and _sandbox_drawer.visible)
	var dps_open: bool = (_dps_drawer != null and _dps_drawer.visible)
	var boss_open: bool = (_boss_bar_wrap != null and _boss_bar_wrap.visible)
	var mods_open: bool = (_boss_mods_wrap != null and _boss_mods_wrap.visible)
	var x2_cd_open: bool = (_x2_countdown_wrap != null and _x2_countdown_wrap.visible)
	if sandbox_open:
		_herald_rib.custom_minimum_size = Vector2(340.0, 40.0)
		_herald_rib.pivot_offset = Vector2(170.0, 20.0)
		_herald_wrap.offset_left = 264.0 if dps_open else 0.0
		_herald_wrap.offset_right = -424.0
		_herald_wrap.offset_top = 108.0
		_herald_wrap.offset_bottom = 156.0
	else:
		_herald_rib.custom_minimum_size = Vector2(430.0, 40.0)
		_herald_rib.pivot_offset = Vector2(215.0, 20.0)
		_herald_wrap.offset_left = 0.0
		_herald_wrap.offset_right = 0.0
		var top_y: float = 144.0 if (boss_open and mods_open) else (118.0 if boss_open else (80.0 if x2_cd_open else 64.0))
		_herald_wrap.offset_top = top_y
		_herald_wrap.offset_bottom = top_y + 48.0
	_herald_rib.title_text = msg
	_herald_rib.style_kind = "crimson" if tone == "red" else "gold"
	_herald_rib.queue_redraw()
	_herald_wrap.visible = true
	_herald_wrap.modulate.a = 1.0
	if QA != null and QA.active:
		_herald_rib.scale = Vector2.ONE
		return
	_herald_rib.scale = Vector2(1.18, 1.18)
	_herald_tw = create_tween()
	_herald_tw.tween_property(_herald_rib, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_herald_tw.tween_interval(1.45)
	_herald_tw.tween_property(_herald_wrap, "modulate:a", 0.0, 0.35)
	_herald_tw.tween_callback(func() -> void: _herald_wrap.visible = false)


static func _format_rate(v: float) -> String:
	var s: String = "%.2f" % v
	while s.contains(".") and (s.ends_with("0") or s.ends_with(".")):
		var drop_dot: bool = s.ends_with(".")
		s = s.substr(0, s.length() - 1)
		if drop_dot:
			break
	return s


## Formats spell preview summary payload into Vietnamese chip text + tone ("gold" | "emerald" | "cyan" | "crimson").
static func format_spell_summary(res: Dictionary) -> Dictionary:
	if not bool(res.get("valid", false)):
		var err_txt: String = str(res.get("error", "Không hợp lệ"))
		return { "text": err_txt if err_txt != "" else "Không hợp lệ", "tone": "crimson" }

	var summary: Dictionary = res.get("summary", {}) as Dictionary
	var spell_id: String = str(res.get("spell_id", ""))
	var raw_targets: Variant = res.get("targets", [])
	var fallback_cnt: int = (raw_targets as Array).size() if raw_targets is Array else 0
	var targets_cnt: int = int(summary.get("targets", fallback_cnt))
	var lethal_cnt: int = int(summary.get("lethal", 0))
	var struct_dmg: int = int(summary.get("structure_dmg", 0))
	var heal_tot: int = int(summary.get("heal_total", 0))
	var shield_tot: int = int(summary.get("shield_total", 0))

	if heal_tot > 0 or spell_id == "heal":
		if targets_cnt <= 0:
			return { "text": "⚠ 0 đồng minh trong vùng", "tone": "amber" }
		if heal_tot > 0:
			return { "text": "%d đồng minh · Hồi +%d" % [targets_cnt, heal_tot], "tone": "emerald" }
		return { "text": "%d đồng minh trong vùng" % targets_cnt, "tone": "emerald" }
	if shield_tot > 0 or spell_id == "shield":
		if targets_cnt <= 0:
			return { "text": "⚠ 0 đồng minh trong vùng", "tone": "amber" }
		if shield_tot > 0:
			return { "text": "%d đồng minh · Khiên +%d" % [targets_cnt, shield_tot], "tone": "cyan" }
		return { "text": "%d đồng minh trong vùng" % targets_cnt, "tone": "cyan" }

	if targets_cnt <= 0 and struct_dmg <= 0:
		return { "text": "⚠ 0 mục tiêu trong vùng", "tone": "amber" }
	var parts: Array[String] = []
	if targets_cnt > 0:
		parts.append("%d mục tiêu" % targets_cnt)
	if lethal_cnt > 0:
		parts.append("%d hạ gục" % lethal_cnt)
	if struct_dmg > 0:
		parts.append("Trụ -%d" % struct_dmg)
	return { "text": " · ".join(parts), "tone": "gold" }


static func create_spell_summary_chip() -> Dictionary:
	var panel: PanelContainer = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 98
	panel.visible = false
	var lbl: Label = Label.new()
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_outline_color", Color("#09070F"))
	lbl.add_theme_constant_override("outline_size", 4)
	if ThemeFactory.font_bold() != null:
		lbl.add_theme_font_override("font", ThemeFactory.font_bold())
	panel.add_child(lbl)
	return { "panel": panel, "label": lbl }


static func update_spell_summary_chip(panel: PanelContainer, lbl: Label, res: Dictionary) -> void:
	if panel == null or lbl == null:
		return
	var fmt: Dictionary = format_spell_summary(res)
	var tone: String = str(fmt.get("tone", "gold"))
	var chip_txt: String = str(fmt.get("text", ""))
	if chip_txt.begins_with("0 mục tiêu") or chip_txt.begins_with("0 đồng minh"):
		if not chip_txt.begins_with("⚠ "):
			chip_txt = "⚠ " + chip_txt
		tone = "amber"
	lbl.text = chip_txt
	var bg_col: Color = Color("#181228F2")
	var bd_col: Color = Color("#FACC15")
	var sh_col: Color = Color("#451A03")
	var tx_col: Color = Color("#FEF9C3")
	if tone == "emerald":
		bg_col = Color("#0D241CF2")
		bd_col = Color("#34D399")
		sh_col = Color("#064E3B")
		tx_col = Color("#D1FAE5")
	elif tone == "cyan":
		bg_col = Color("#0D1F2EF2")
		bd_col = Color("#38BDF8")
		sh_col = Color("#0C4A6E")
		tx_col = Color("#E0F2FE")
	elif tone == "amber":
		bg_col = Color("#241908F2")
		bd_col = Color("#F59E0B")
		sh_col = Color("#78350F")
		tx_col = Color("#FDE047")
	elif tone == "crimson":
		bg_col = Color("#2A0E14F2")
		bd_col = Color("#EF4444")
		sh_col = Color("#450A0A")
		tx_col = Color("#FECACA")
	lbl.add_theme_color_override("font_color", tx_col)
	var sb: StyleBoxFlat = ThemeFactory._bevel_box(bg_col, bd_col, sh_col, 2, 7, 12, 5)
	panel.add_theme_stylebox_override("panel", sb)


## Displays a static spell preview summary chip cleanly below the AoE ground disc (or high above if near bottom hand) for QA screenshot capture.
func qa_show_spell_preview_summary(res: Dictionary, screen_pos: Vector2) -> void:
	if _qa_spell_chip == null or not is_instance_valid(_qa_spell_chip):
		var built: Dictionary = create_spell_summary_chip()
		_qa_spell_chip = built["panel"] as PanelContainer
		_qa_spell_chip_lbl = built["label"] as Label
		var host: Control = _ghost_layer if (_ghost_layer != null and is_instance_valid(_ghost_layer)) else self
		host.add_child(_qa_spell_chip)
	update_spell_summary_chip(_qa_spell_chip, _qa_spell_chip_lbl, res)
	_qa_spell_chip.visible = true
	_qa_spell_chip.reset_size()
	var chip_sz: Vector2 = _qa_spell_chip.get_combined_minimum_size()
	var vp_sz: Vector2 = get_viewport_rect().size
	var cx: float = clampf(screen_pos.x - chip_sz.x * 0.5, 12.0, maxf(12.0, vp_sz.x - chip_sz.x - 12.0))

	var summary: Dictionary = res.get("summary", {}) as Dictionary
	var raw_targets: Variant = res.get("targets", [])
	var fallback_cnt: int = (raw_targets as Array).size() if raw_targets is Array else 0
	var targets_cnt: int = int(summary.get("targets", fallback_cnt))
	var struct_dmg: int = int(summary.get("structure_dmg", 0))

	var cy: float
	if targets_cnt > 0 or struct_dmg > 0:
		var hand_limit_y: float = (_bottom_bar.get_global_rect().position.y - 10.0) if (_bottom_bar != null and _bottom_bar.size.y > 1.0) else (vp_sz.y - 188.0)
		var aoe_below_off: float = maxf(46.0, vp_sz.y * 0.25)
		cy = screen_pos.y + aoe_below_off
		if cy + chip_sz.y > hand_limit_y:
			cy = clampf(screen_pos.y - chip_sz.y - maxf(96.0, vp_sz.y * 0.14), 68.0, maxf(68.0, hand_limit_y - chip_sz.y))
	else:
		cy = clampf(screen_pos.y - chip_sz.y - 44.0, 12.0, maxf(12.0, vp_sz.y - chip_sz.y - 12.0))
	_qa_spell_chip.position = Vector2(cx, cy)


func _is_live_combat_for_announce() -> bool:
	return AudioBus != null and (QA == null or not QA.active) and (controller == null or not controller.is_replay)


func _build_boss_bar(parent: Control) -> void:
	_boss_bar_wrap = CenterContainer.new()
	_boss_bar_wrap.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_boss_bar_wrap.offset_top = 78.0
	_boss_bar_wrap.offset_bottom = 114.0
	_boss_bar_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar_wrap.z_index = 24
	_boss_bar_wrap.visible = false
	parent.add_child(_boss_bar_wrap)

	_boss_bar_ctrl = Control.new()
	_boss_bar_ctrl.custom_minimum_size = Vector2(420.0, 34.0)
	_boss_bar_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar_ctrl.draw.connect(_draw_boss_bar)
	_boss_bar_wrap.add_child(_boss_bar_ctrl)

	_boss_mods_wrap = CenterContainer.new()
	_boss_mods_wrap.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_boss_mods_wrap.offset_top = 116.0
	_boss_mods_wrap.offset_bottom = 140.0
	_boss_mods_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_mods_wrap.z_index = 24
	_boss_mods_wrap.visible = false
	parent.add_child(_boss_mods_wrap)

	_boss_mods_box = HBoxContainer.new()
	_boss_mods_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_boss_mods_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_mods_box.add_theme_constant_override("separation", 8)
	_boss_mods_wrap.add_child(_boss_mods_box)


func _draw_boss_bar() -> void:
	if _boss_bar_ctrl == null:
		return
	var s: Vector2 = _boss_bar_ctrl.size
	if s.x <= 8.0 or s.y <= 8.0:
		return
	var is_nm: bool = (_campaign_mode == "nightmare")
	var is_daily: bool = (_campaign_mode == "daily")
	var outer_r: Rect2 = Rect2(Vector2(2.0, 2.0), s - Vector2(4.0, 4.0))
	var outer_poly: PackedVector2Array = CcDraw.chamfer_poly(outer_r, 6.0)
	if is_nm:
		_boss_bar_ctrl.draw_colored_polygon(CcDraw.chamfer_poly(outer_r.grow(3.5), 8.0), Color(0.75, 0.25, 0.98, 0.36))
	_boss_bar_ctrl.draw_colored_polygon(CcDraw.shift_poly(outer_poly, Vector2(0.0, 3.0)), Color(0.0, 0.0, 0.0, 0.65))
	var rim_top: Color = Color("#C084FC") if is_nm else Color("#FDE047")
	var rim_bot: Color = Color("#DC2626") if is_nm else Color("#92400E")
	CcDraw.draw_grad_poly(_boss_bar_ctrl, outer_poly, rim_top, rim_bot)

	var track_r: Rect2 = outer_r.grow(-3.0)
	var track_poly: PackedVector2Array = CcDraw.chamfer_poly(track_r, 4.0)
	_boss_bar_ctrl.draw_colored_polygon(track_poly, Color("#180A20") if is_nm else Color("#140B14"))

	var max_v: float = maxf(1.0, _boss_max_hp)
	var hp_ratio: float = clampf(_boss_hp / max_v, 0.0, 1.0)
	var trail_ratio: float = clampf(_boss_trail_hp / max_v, hp_ratio, 1.0)

	# Trailing buffered-damage white/gold strip
	if trail_ratio > hp_ratio + 0.003:
		var tw: float = maxf(2.0, track_r.size.x * trail_ratio)
		var tr_rect: Rect2 = Rect2(track_r.position, Vector2(tw, track_r.size.y))
		CcDraw.draw_grad_poly(_boss_bar_ctrl, CcDraw.chamfer_poly(tr_rect, 3.0), Color("#F5D0FE") if is_nm else Color("#FEF9C3"), Color("#C084FC") if is_nm else Color("#FDE047"))

	# Crimson (or Nightmare Purple-Crimson) Boss HP fill
	if hp_ratio > 0.002:
		var hw: float = maxf(4.0, track_r.size.x * hp_ratio)
		var hp_rect: Rect2 = Rect2(track_r.position, Vector2(hw, track_r.size.y))
		var fill_top: Color = Color("#DC2626") if is_nm else Color("#EF4444")
		var fill_bot: Color = Color("#581C87") if is_nm else Color("#7F1D1D")
		CcDraw.draw_grad_poly(_boss_bar_ctrl, CcDraw.chamfer_poly(hp_rect, 3.0), fill_top, fill_bot)
		_boss_bar_ctrl.draw_rect(Rect2(track_r.position + Vector2(2.0, 1.5), Vector2(maxf(2.0, hw - 4.0), track_r.size.y * 0.34)), Color(1.0, 1.0, 1.0, 0.24))

	_boss_bar_ctrl.draw_polyline(CcDraw.close_polyline(track_poly), Color("#09070F"), 1.6, true)
	_boss_bar_ctrl.draw_polyline(CcDraw.close_polyline(outer_poly), Color("#09070F"), 1.8, true)

	# Compact bottom phase threshold tick marks + notch triangles (clear of center text)
	var tick_col: Color = Color("#E9D5FF") if is_nm else Color("#FEF08A")
	var tri_col: Color = Color("#C084FC") if is_nm else Color("#FDE047")
	for ratio: float in _boss_phase_ratios:
		var clamped_r: float = clampf(ratio, 0.03, 0.97)
		var nx: float = track_r.position.x + track_r.size.x * clamped_r
		_boss_bar_ctrl.draw_line(Vector2(nx, track_r.end.y - 6.0), Vector2(nx, track_r.end.y), Color("#09070F"), 3.6)
		_boss_bar_ctrl.draw_line(Vector2(nx, track_r.end.y - 5.5), Vector2(nx, track_r.end.y - 0.5), tick_col, 1.8)
		var tri: PackedVector2Array = PackedVector2Array([
			Vector2(nx, track_r.end.y - 4.0),
			Vector2(nx + 4.0, track_r.end.y + 2.5),
			Vector2(nx - 4.0, track_r.end.y + 2.5),
		])
		_boss_bar_ctrl.draw_colored_polygon(tri, tri_col)
		_boss_bar_ctrl.draw_polyline(CcDraw.close_polyline(tri), Color("#09070F"), 1.2, true)

	var f: Font = ThemeFactory.font_bold()
	if f != null:
		var ty: float = s.y * 0.5 + 3.5
		var prefix_s: String = "☠ ÁC MỘNG · " if is_nm else ("⚡ THỬ THÁCH · " if is_daily else "BOSS · ")
		var title_s: String = "%s%s" % [prefix_s, _boss_name_text]
		var hp_s: String = "%d / %d" % [int(ceil(_boss_hp)), int(ceil(max_v))]
		var title_col: Color = Color("#F5D0FE") if is_nm else Color("#FEF9C3")
		_boss_bar_ctrl.draw_string_outline(f, Vector2(track_r.position.x + 10.0, ty), title_s, HORIZONTAL_ALIGNMENT_LEFT, track_r.size.x * 0.68, 13, 4, Color("#09070F"))
		_boss_bar_ctrl.draw_string(f, Vector2(track_r.position.x + 10.0, ty), title_s, HORIZONTAL_ALIGNMENT_LEFT, track_r.size.x * 0.68, 13, title_col)
		_boss_bar_ctrl.draw_string_outline(f, Vector2(track_r.position.x, ty), hp_s, HORIZONTAL_ALIGNMENT_RIGHT, track_r.size.x - 10.0, 12, 4, Color("#09070F"))
		_boss_bar_ctrl.draw_string(f, Vector2(track_r.position.x, ty), hp_s, HORIZONTAL_ALIGNMENT_RIGHT, track_r.size.x - 10.0, 12, Color("#FFFFFF"))


func _apply_campaign_boss_info(info: Dictionary, sync_from_sim: bool = false) -> void:
	var stage_num: int = int(info.get("index", 0)) + 1
	var b_name: String = str(info.get("bossName", "Boss"))
	var mode: String = str(info.get("mode", Session.campaign_mode if Session != null else "normal"))
	_campaign_mode = mode
	_boss_name_text = b_name.to_upper()
	if _e_name_lbl != null:
		match mode:
			"nightmare":
				_e_name_lbl.text = "☠ Ác Mộng · Ải %d · %s" % [stage_num, b_name]
				_e_name_lbl.add_theme_color_override("font_color", Color("#F5D0FE"))
			"daily":
				_e_name_lbl.text = "⚡ Thử Thách · Ải %d · %s" % [stage_num, b_name]
				_e_name_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
			_:
				_e_name_lbl.text = "Ải %d · %s" % [stage_num, b_name]
				_e_name_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))

	var mods_var: Variant = info.get("modifiers", [])
	_refresh_boss_modifiers(mods_var as Array if mods_var is Array else [])

	_boss_phase_ratios.clear()
	var phases_var: Variant = info.get("phases", [])
	if phases_var is Array:
		for ph_v: Variant in (phases_var as Array):
			if ph_v is Dictionary:
				_boss_phase_ratios.append(float((ph_v as Dictionary).get("atHpRatio", 0.5)))

	var max_hp_val: float = float(info.get("maxHp", 1000.0))
	var cur_hp_val: float = max_hp_val
	var boss_alive: bool = false
	var boss_uid: int = int(info.get("uid", -1))

	if sync_from_sim and controller != null and controller.sim != null:
		for u: Dictionary in controller.sim.units:
			var u_id: int = int(u.get("id", -1))
			var is_b: bool = bool(u.get("isBoss", false)) or (boss_uid >= 0 and u_id == boss_uid)
			if is_b and int(u.get("side", -1)) == 1:
				max_hp_val = maxf(1.0, float(u.get("maxHp", max_hp_val)))
				cur_hp_val = clampf(float(u.get("hp", max_hp_val)), 0.0, max_hp_val)
				boss_alive = cur_hp_val > 0.0
				break
	else:
		boss_alive = true

	_boss_max_hp = maxf(1.0, max_hp_val)
	_boss_hp = cur_hp_val
	_boss_trail_hp = cur_hp_val
	var is_boss_qa: bool = QA != null and QA.active and QA.scenario in ["battle-boss", "battle-nightmare", "battle-daily", "battle-boss-vfx"]
	if _boss_bar_wrap != null:
		_boss_bar_wrap.visible = boss_alive or (is_boss_qa and cur_hp_val > 0.0)
	if _boss_bar_ctrl != null:
		_boss_bar_ctrl.queue_redraw()
	if sync_from_sim and is_boss_qa and cur_hp_val > 0.0:
		show_boss_appear_splash(info, true)


func _refresh_boss_modifiers(mods: Array) -> void:
	if _boss_mods_box == null or _boss_mods_wrap == null:
		return
	for ch: Node in _boss_mods_box.get_children():
		ch.queue_free()
	var shown: int = 0
	for mv: Variant in mods:
		if shown >= 2:
			break
		if not (mv is Dictionary):
			continue
		var m: Dictionary = mv as Dictionary
		var mid: String = str(m.get("id", ""))
		var mlabel: String = str(m.get("label", mid))
		if mlabel == "":
			continue
		shown += 1
		var dot_col: Color = Color("#F59E0B")
		match mid:
			"iron_towers": dot_col = Color("#94A3B8")
			"berserk_boss": dot_col = Color("#EF4444")
			"swift_foes": dot_col = Color("#38BDF8")
			"mana_surge": dot_col = Color("#818CF8")
			"fragile_core": dot_col = Color("#FB7185")
			"twin_boss": dot_col = Color("#C084FC")

		var pill_p: PanelContainer = PanelContainer.new()
		pill_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb: StyleBoxFlat = ThemeFactory.pill(Color("#150F24EC"), dot_col)
		sb.content_margin_left = 8.0
		sb.content_margin_right = 8.0
		sb.content_margin_top = 2.0
		sb.content_margin_bottom = 2.0
		pill_p.add_theme_stylebox_override("panel", sb)
		_boss_mods_box.add_child(pill_p)

		var hb: HBoxContainer = HBoxContainer.new()
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_theme_constant_override("separation", 5)
		pill_p.add_child(hb)

		var dot: Control = Control.new()
		dot.custom_minimum_size = Vector2(10.0, 10.0)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var dot_c_cap: Color = dot_col
		dot.draw.connect(func() -> void:
			var dc: Vector2 = dot.size * 0.5
			dot.draw_circle(dc, 4.6, Color("#09070F"))
			dot.draw_circle(dc, 3.6, dot_c_cap)
			dot.draw_circle(dc + Vector2(-1.0, -1.0), 1.2, Color(1.0, 1.0, 1.0, 0.75))
		)
		hb.add_child(dot)

		var lbl: Label = Label.new()
		lbl.text = mlabel
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color("#F8FAFC"))
		hb.add_child(lbl)
	_boss_mods_wrap.visible = shown > 0


func _build_boss_splash(parent: Control) -> void:
	_boss_splash_wrap = Control.new()
	_boss_splash_wrap.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_boss_splash_wrap.offset_left = 4.0
	_boss_splash_wrap.offset_top = 114.0
	_boss_splash_wrap.offset_right = 278.0
	_boss_splash_wrap.offset_bottom = 190.0
	_boss_splash_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_splash_wrap.z_index = 25
	_boss_splash_wrap.visible = false
	parent.add_child(_boss_splash_wrap)

	_boss_splash_panel = Control.new()
	_boss_splash_panel.position = Vector2.ZERO
	_boss_splash_panel.size = Vector2(270.0, 74.0)
	_boss_splash_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_splash_panel.draw.connect(_draw_boss_splash)
	_boss_splash_wrap.add_child(_boss_splash_panel)

	_boss_splash_portrait = TextureRect.new()
	_boss_splash_portrait.position = Vector2(12.0, 10.0)
	_boss_splash_portrait.size = Vector2(52.0, 54.0)
	_boss_splash_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_boss_splash_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_boss_splash_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_splash_panel.add_child(_boss_splash_portrait)

	_boss_splash_frame = Control.new()
	_boss_splash_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_boss_splash_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_splash_frame.draw.connect(func() -> void:
		var ps: Vector2 = _boss_splash_frame.size
		_boss_splash_frame.draw_rect(Rect2(Vector2.ZERO, ps), Color("#09070F"), false, 2.5)
		_boss_splash_frame.draw_rect(Rect2(Vector2(1.5, 1.5), ps - Vector2(3.0, 3.0)), _boss_splash_accent.lightened(0.22), false, 1.8)
	)
	_boss_splash_portrait.add_child(_boss_splash_frame)


## Shows the compact upper-left "BOSS XUẤT HIỆN!" cut-in splash card.
func show_boss_appear_splash(info: Dictionary, qa_static: bool = false) -> void:
	if _boss_splash_wrap == null or _boss_splash_panel == null:
		return
	var mode: String = str(info.get("mode", _campaign_mode))
	var b_hero: String = str(info.get("bossHero", ""))
	var b_name: String = str(info.get("bossName", "Thủ Lĩnh"))
	_boss_splash_hero_id = b_hero
	_boss_splash_title = "BOSS XUẤT HIỆN!"
	_boss_splash_name = b_name
	match mode:
		"nightmare":
			_boss_splash_tag = "☠ ÁC MỘNG BOSS"
			_boss_splash_accent = Color("#C084FC")
		"daily":
			_boss_splash_tag = "⚡ THỬ THÁCH BOSS"
			_boss_splash_accent = Color("#F59E0B")
		_:
			_boss_splash_tag = "🔥 THỦ LĨNH ẢI"
			_boss_splash_accent = Color("#EF4444")

	if _boss_splash_portrait != null and Portraits != null and b_hero != "":
		_boss_splash_portrait.texture = Portraits.get_portrait(b_hero)
		_boss_splash_portrait.queue_redraw()
	if _boss_splash_frame != null:
		_boss_splash_frame.queue_redraw()

	if _boss_splash_tw != null and _boss_splash_tw.is_valid():
		_boss_splash_tw.kill()

	_boss_splash_wrap.visible = true
	_boss_splash_wrap.modulate.a = 1.0
	_boss_splash_panel.queue_redraw()

	if qa_static or (QA != null and QA.active):
		_boss_splash_panel.position = Vector2.ZERO
		return

	_boss_splash_panel.position = Vector2(-286.0, 0.0)
	_boss_splash_tw = create_tween()
	_boss_splash_tw.tween_property(_boss_splash_panel, "position:x", 0.0, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_boss_splash_tw.tween_interval(1.12)
	var exit_tw: Tween = _boss_splash_tw.parallel()
	exit_tw.tween_property(_boss_splash_wrap, "modulate:a", 0.0, 0.26)
	exit_tw.tween_property(_boss_splash_panel, "position:x", -90.0, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_boss_splash_tw.tween_callback(func() -> void: _boss_splash_wrap.visible = false)


func _draw_boss_splash() -> void:
	if _boss_splash_panel == null:
		return
	var s: Vector2 = _boss_splash_panel.size
	var poly: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, 2.0),
		Vector2(s.x - 4.0, 2.0),
		Vector2(s.x - 20.0, s.y - 2.0),
		Vector2(0.0, s.y - 2.0),
	])
	_boss_splash_panel.draw_colored_polygon(CcDraw.shift_poly(poly, Vector2(3.0, 4.0)), Color(0.0, 0.0, 0.0, 0.65))
	var bg_top: Color = Color("#24112E") if _campaign_mode == "nightmare" else Color("#2A1216")
	var bg_bot: Color = Color("#0B0714")
	CcDraw.draw_grad_poly(_boss_splash_panel, poly, bg_top, bg_bot)

	# Left accent stripe + portrait dark backing plate
	var stripe: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, 2.0), Vector2(7.0, 2.0), Vector2(7.0, s.y - 2.0), Vector2(0.0, s.y - 2.0)
	])
	CcDraw.draw_grad_poly(_boss_splash_panel, stripe, _boss_splash_accent.lightened(0.28), _boss_splash_accent.darkened(0.25))
	_boss_splash_panel.draw_rect(Rect2(Vector2(12.0, 10.0), Vector2(52.0, 54.0)), Color("#0F172A"))

	var rim_col: Color = Color("#C084FC") if _campaign_mode == "nightmare" else Color("#FACC15")
	_boss_splash_panel.draw_polyline(CcDraw.close_polyline(poly), rim_col, 2.0, true)

	var f: Font = ThemeFactory.font_bold()
	if f != null:
		var tx: float = 72.0
		var tw: float = s.x - tx - 20.0
		_boss_splash_panel.draw_string_outline(f, Vector2(tx, 21.0), _boss_splash_tag, HORIZONTAL_ALIGNMENT_LEFT, tw, 10, 3, Color("#09070F"))
		_boss_splash_panel.draw_string(f, Vector2(tx, 21.0), _boss_splash_tag, HORIZONTAL_ALIGNMENT_LEFT, tw, 10, _boss_splash_accent.lightened(0.32))
		_boss_splash_panel.draw_string_outline(f, Vector2(tx, 43.0), _boss_splash_title, HORIZONTAL_ALIGNMENT_LEFT, tw, 15, 5, Color("#09070F"))
		_boss_splash_panel.draw_string(f, Vector2(tx, 43.0), _boss_splash_title, HORIZONTAL_ALIGNMENT_LEFT, tw, 15, Color("#FEF08A"))
		var name_fs: int = 11 if _boss_splash_name.length() > 18 else 12
		_boss_splash_panel.draw_string_outline(f, Vector2(tx, 61.0), _boss_splash_name, HORIZONTAL_ALIGNMENT_LEFT, tw, name_fs, 3, Color("#09070F"))
		_boss_splash_panel.draw_string(f, Vector2(tx, 61.0), _boss_splash_name, HORIZONTAL_ALIGNMENT_LEFT, tw, name_fs, Color("#F8FAFC"))


func _reset_campaign_boss_ui() -> void:
	_campaign_mode = "normal"
	if _e_name_lbl != null:
		_e_name_lbl.text = _default_ai_opponent_name()
		_e_name_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	if _boss_bar_wrap != null:
		_boss_bar_wrap.visible = false
	if _boss_mods_wrap != null:
		_boss_mods_wrap.visible = false
	if _boss_splash_wrap != null:
		_boss_splash_wrap.visible = false
	_boss_phase_ratios.clear()


func _on_boss_spawned(info: Dictionary) -> void:
	_apply_campaign_boss_info(info, false)
	var is_qa_boss: bool = QA != null and QA.active and QA.scenario in ["battle-boss", "battle-nightmare", "battle-daily", "battle-boss-vfx"]
	show_boss_appear_splash(info, is_qa_boss)
	if _is_live_combat_for_announce():
		AudioBus.announce("boss_appear")


func _on_boss_hp_changed(hp: float, max_hp: float) -> void:
	_boss_max_hp = maxf(1.0, max_hp)
	_boss_hp = clampf(hp, 0.0, _boss_max_hp)
	if _boss_trail_hp < _boss_hp:
		_boss_trail_hp = _boss_hp
	if _boss_bar_wrap != null and _boss_hp > 0.0:
		_boss_bar_wrap.visible = true
	if _boss_bar_ctrl != null:
		_boss_bar_ctrl.queue_redraw()


func _on_boss_phase(kind: String, label: String) -> void:
	var msg: String = "⚠ %s" % (label if label != "" else "THỦ LĨNH CUỒNG NỘ!")
	show_herald_banner(msg, "red" if kind == "enrage" else "gold")
	if _is_live_combat_for_announce():
		if kind == "enrage":
			AudioBus.announce("boss_enrage")
		else:
			AudioBus.play_archetype_sfx("banner_horn", 0.02, -3.5)


func _on_boss_defeated() -> void:
	_boss_hp = 0.0
	if _boss_bar_wrap != null:
		_boss_bar_wrap.visible = false
	show_herald_banner("BOSS ĐÃ BỊ HẠ!", "gold")
	if _is_live_combat_for_announce():
		AudioBus.announce("boss_down")


func _open_qa_dps_and_banner() -> void:
	if _dps_drawer != null:
		_dps_drawer.visible = true
		_refresh_dps_drawer()
	show_herald_banner("⚔ PHÁ HỦY TRỤ ĐỊCH — +NĂNG LƯỢNG!", "gold")


func _is_reduce_flash() -> bool:
	return Session != null and bool(Session.get_settings().get("reduceFlash", false))


func _trigger_enemy_fan_flash() -> void:
	if _enemy_fan_ctrl == null:
		return
	if _enemy_fan_tw != null and _enemy_fan_tw.is_valid():
		_enemy_fan_tw.kill()
	_enemy_fan_flash = 1.0
	_enemy_fan_ctrl.pivot_offset = _enemy_fan_ctrl.size * 0.5
	_enemy_fan_ctrl.scale = Vector2(1.10, 1.10)
	_enemy_fan_ctrl.queue_redraw()
	_enemy_fan_tw = create_tween().set_parallel(true)
	_enemy_fan_tw.tween_property(_enemy_fan_ctrl, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_enemy_fan_tw.tween_method(func(v: float) -> void:
		_enemy_fan_flash = v
		if is_instance_valid(_enemy_fan_ctrl):
			_enemy_fan_ctrl.queue_redraw()
	, 1.0, 0.0, 0.30)


func _build_kill_banner(parent: Control) -> void:
	_kill_banner_wrap = CenterContainer.new()
	_kill_banner_wrap.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_kill_banner_wrap.offset_top = 100.0
	_kill_banner_wrap.offset_bottom = 162.0
	_kill_banner_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kill_banner_wrap.z_index = 28
	_kill_banner_wrap.visible = false
	parent.add_child(_kill_banner_wrap)

	_kill_banner_panel = Control.new()
	_kill_banner_panel.custom_minimum_size = Vector2(480.0, 58.0)
	_kill_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kill_banner_panel.draw.connect(_draw_kill_banner)
	_kill_banner_wrap.add_child(_kill_banner_panel)


func _register_player_kill(victim_hero_id: String = "") -> void:
	var now_s: float = float(Time.get_ticks_msec()) * 0.001
	var kept: Array[float] = []
	for ts: float in _kill_timestamps:
		if now_s - ts <= 4.0:
			kept.append(ts)
	kept.append(now_s)
	_kill_timestamps = kept
	var streak: int = _kill_timestamps.size()
	var is_qa: bool = QA != null and QA.active
	show_multikill_banner(streak, victim_hero_id, is_qa)
	if _is_live_combat_for_announce():
		if streak >= 5:
			AudioBus.announce("penta_kill")
		elif streak == 4:
			AudioBus.announce("quadra_kill")
		elif streak == 3:
			AudioBus.announce("triple_kill")
		elif streak == 2:
			AudioBus.announce("double_kill")
		elif not _first_blood_announced:
			_first_blood_announced = true
			AudioBus.announce("first_blood")
		else:
			AudioBus.play_archetype_sfx("kill_stinger", 0.04, -4.5)
	elif AudioBus != null:
		if streak >= 2:
			AudioBus.play_archetype_sfx("multikill_rise", 0.02, -3.5)
		else:
			AudioBus.play_archetype_sfx("kill_stinger", 0.04, -4.5)


## Displays the Liên Quân-style escalating kill/multikill ribbon banner below the top bar.
func show_multikill_banner(streak: int, victim_hero_id: String = "", qa_static: bool = false) -> void:
	if _kill_banner_wrap == null or _kill_banner_panel == null:
		return
	var st: int = maxi(1, streak)
	_kill_streak_count = st
	_kill_victim_id = victim_hero_id
	if st == 1:
		_kill_title_text = "⚔ HẠ GỤC!"
	elif st == 2:
		_kill_title_text = "⚔ HẠ GỤC LIÊN TIẾP!"
	elif st == 3:
		_kill_title_text = "🔥 TAM SÁT!"
	elif st == 4:
		_kill_title_text = "⚡ TỨ SÁT!"
	else:
		_kill_title_text = "👑 HUYỀN THOẠI!"

	var vh_name: String = ""
	if victim_hero_id != "" and GameData != null:
		vh_name = str(GameData.get_hero(victim_hero_id).get("name", "")).to_upper()
	if vh_name != "":
		_kill_sub_text = ("ĐÃ HẠ %s" % vh_name) if st == 1 else ("CHUỖI %d HẠ GỤC · %s" % [st, vh_name])
	else:
		_kill_sub_text = "LIÊN QUÂN CHIẾN TRƯỜNG" if st == 1 else ("CHUỖI TIÊU DIỆT ×%d" % st)

	if _kill_banner_tw != null and _kill_banner_tw.is_valid():
		_kill_banner_tw.kill()
	if _herald_wrap != null and _herald_wrap.visible:
		if _herald_tw != null and _herald_tw.is_valid():
			_herald_tw.kill()
		_herald_wrap.visible = false

	var boss_open: bool = (_boss_bar_wrap != null and _boss_bar_wrap.visible)
	var mods_open: bool = (_boss_mods_wrap != null and _boss_mods_wrap.visible)
	var top_y: float = 144.0 if (boss_open and mods_open) else (118.0 if boss_open else 100.0)
	_kill_banner_wrap.offset_top = top_y
	_kill_banner_wrap.offset_bottom = top_y + 62.0
	_kill_banner_wrap.visible = true
	_kill_banner_wrap.modulate.a = 1.0
	_kill_banner_panel.pivot_offset = Vector2(240.0, 29.0)
	_kill_banner_panel.offset_transform_enabled = true
	_kill_banner_panel.queue_redraw()

	if qa_static or (QA != null and QA.active):
		_kill_banner_panel.offset_transform_position = Vector2.ZERO
		_kill_banner_panel.offset_transform_scale = Vector2.ONE
		return

	_kill_banner_panel.offset_transform_position = Vector2(-48.0, -14.0)
	_kill_banner_panel.offset_transform_scale = Vector2(0.82, 0.82)
	_kill_banner_tw = create_tween()
	var enter_tw: Tween = _kill_banner_tw.parallel()
	enter_tw.tween_property(_kill_banner_panel, "offset_transform_position", Vector2.ZERO, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	enter_tw.tween_property(_kill_banner_panel, "offset_transform_scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_kill_banner_tw.tween_interval(1.65)
	_kill_banner_tw.tween_property(_kill_banner_wrap, "modulate:a", 0.0, 0.30)
	_kill_banner_tw.tween_callback(func() -> void: _kill_banner_wrap.visible = false)

	if st >= 3:
		UiFx.shake_control(_kill_banner_panel, 4.5, 0.22)


func _draw_kill_banner() -> void:
	if _kill_banner_panel == null:
		return
	var r: Rect2 = Rect2(Vector2(6.0, 4.0), _kill_banner_panel.size - Vector2(12.0, 8.0))
	var cut: float = r.size.y * 0.46
	var outer: PackedVector2Array = PackedVector2Array([
		Vector2(r.position.x + cut, r.position.y),
		Vector2(r.end.x - cut, r.position.y),
		Vector2(r.end.x, r.get_center().y),
		Vector2(r.end.x - cut, r.end.y),
		Vector2(r.position.x + cut, r.end.y),
		Vector2(r.position.x, r.get_center().y),
	])

	var st: int = maxi(1, _kill_streak_count)
	var glow_col: Color = Color(0.99, 0.80, 0.16, 0.34) if st >= 3 else Color(0.86, 0.15, 0.22, 0.28)
	if st >= 5:
		glow_col = Color(1.0, 0.88, 0.32, 0.45)
	var gc: Vector2 = r.get_center()
	var glow_pts: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in outer:
		glow_pts.append(gc + (p - gc) * Vector2(1.03, 1.24))
	_kill_banner_panel.draw_colored_polygon(glow_pts, glow_col)
	_kill_banner_panel.draw_colored_polygon(CcDraw.shift_poly(outer, Vector2(0.0, 4.0)), Color(0.0, 0.0, 0.0, 0.64))

	# Metallic Gold Bevel Rim
	var rim_top: Color = Color("#FEF9C3") if st >= 3 else Color("#FDE047")
	var rim_bot: Color = Color("#92400E")
	CcDraw.draw_grad_poly(_kill_banner_panel, outer, rim_top, rim_bot)

	# Crimson / Imperial Body
	var inner: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in outer:
		inner.append(gc + (p - gc) * Vector2((r.size.x - 8.0) / r.size.x, (r.size.y - 8.0) / r.size.y))
	var body_top: Color = Color("#EA580C") if st >= 5 else (Color("#DC2626") if st >= 2 else Color("#B91C1C"))
	var body_bot: Color = Color("#7C2D12") if st >= 5 else Color("#450A0A")
	CcDraw.draw_grad_poly(_kill_banner_panel, inner, body_top, body_bot)

	# Upper Gloss Strip
	var gloss: PackedVector2Array = PackedVector2Array([
		inner[0] + Vector2(4.0, 1.5),
		inner[1] + Vector2(-4.0, 1.5),
		Vector2(inner[2].x - cut * 0.42, gc.y - 1.0),
		Vector2(inner[5].x + cut * 0.42, gc.y - 1.0),
	])
	CcDraw.draw_grad_poly(_kill_banner_panel, gloss, Color(1.0, 1.0, 1.0, 0.24), Color(1.0, 1.0, 1.0, 0.0))
	_kill_banner_panel.draw_polyline(CcDraw.close_polyline(inner), Color("#FACC15"), 1.3, true)
	_kill_banner_panel.draw_polyline(CcDraw.close_polyline(outer), Color("#09070F"), 2.0, true)

	# Left Heraldic Upright War-Blade Shield Crest Emblem
	var crest_c: Vector2 = Vector2(r.position.x + cut + 14.0, gc.y)
	var crest_shield: PackedVector2Array = PackedVector2Array([
		crest_c + Vector2(0.0, -16.0),
		crest_c + Vector2(13.5, -10.0),
		crest_c + Vector2(11.5, 4.0),
		crest_c + Vector2(0.0, 15.5),
		crest_c + Vector2(-11.5, 4.0),
		crest_c + Vector2(-13.5, -10.0),
	])
	_kill_banner_panel.draw_colored_polygon(CcDraw.shift_poly(crest_shield, Vector2(0.0, 2.0)), Color(0.0, 0.0, 0.0, 0.65))
	CcDraw.draw_grad_poly(_kill_banner_panel, crest_shield, Color("#991B1B"), Color("#450A0A"))
	_kill_banner_panel.draw_polyline(CcDraw.close_polyline(crest_shield), Color("#FDE047"), 2.0, true)
	# Flanking golden flame/wing accents
	for dir_x: float in [-1.0, 1.0]:
		var wing_pts: PackedVector2Array = PackedVector2Array([
			crest_c + Vector2(dir_x * 4.0, -4.0),
			crest_c + Vector2(dir_x * 10.0, -8.5),
			crest_c + Vector2(dir_x * 7.5, 1.5),
		])
		_kill_banner_panel.draw_colored_polygon(wing_pts, Color("#F59E0B"))
	# Upright pointed sword blade + prominent gold crossguard + ruby pommel
	var blade_l: PackedVector2Array = PackedVector2Array([
		crest_c + Vector2(0.0, -13.0),
		crest_c + Vector2(-3.2, -5.0),
		crest_c + Vector2(-2.5, 4.5),
		crest_c + Vector2(0.0, 4.5),
	])
	var blade_r: PackedVector2Array = PackedVector2Array([
		crest_c + Vector2(0.0, -13.0),
		crest_c + Vector2(3.2, -5.0),
		crest_c + Vector2(2.5, 4.5),
		crest_c + Vector2(0.0, 4.5),
	])
	_kill_banner_panel.draw_colored_polygon(blade_l, Color("#FFFFFF"))
	_kill_banner_panel.draw_colored_polygon(blade_r, Color("#CBD5E1"))
	var blade_outline: PackedVector2Array = PackedVector2Array([
		crest_c + Vector2(0.0, -13.0),
		crest_c + Vector2(3.2, -5.0),
		crest_c + Vector2(2.5, 4.5),
		crest_c + Vector2(-2.5, 4.5),
		crest_c + Vector2(-3.2, -5.0),
	])
	_kill_banner_panel.draw_polyline(CcDraw.close_polyline(blade_outline), Color("#09070F"), 1.4, true)
	# Prominent curved gold crossguard + grip + pommel
	var guard_pts: PackedVector2Array = PackedVector2Array([
		crest_c + Vector2(-8.5, 3.0),
		crest_c + Vector2(-4.0, 4.5),
		crest_c + Vector2(4.0, 4.5),
		crest_c + Vector2(8.5, 3.0),
		crest_c + Vector2(7.0, 6.8),
		crest_c + Vector2(-7.0, 6.8),
	])
	_kill_banner_panel.draw_colored_polygon(guard_pts, Color("#FEF08A"))
	_kill_banner_panel.draw_polyline(CcDraw.close_polyline(guard_pts), Color("#09070F"), 1.3, true)
	_kill_banner_panel.draw_line(crest_c + Vector2(0.0, 6.5), crest_c + Vector2(0.0, 10.5), Color("#92400E"), 3.0, true)
	_kill_banner_panel.draw_circle(crest_c + Vector2(0.0, 11.2), 2.4, Color("#FDE047"))

	# Right Streak Diamond Pips (up to 5)
	var pip_cnt: int = clampi(st, 1, 5)
	var pip_start_x: float = r.end.x - cut - 14.0 - float(pip_cnt - 1) * 11.0
	for pi: int in range(pip_cnt):
		var pc: Vector2 = Vector2(pip_start_x + float(pi) * 11.0, gc.y)
		var dpts: PackedVector2Array = PackedVector2Array([
			pc + Vector2(0.0, -5.5), pc + Vector2(4.5, 0.0), pc + Vector2(0.0, 5.5), pc + Vector2(-4.5, 0.0)
		])
		_kill_banner_panel.draw_colored_polygon(dpts, Color("#FEF08A"))
		_kill_banner_panel.draw_polyline(CcDraw.close_polyline(dpts), Color("#09070F"), 1.4, true)

	var f: Font = ThemeFactory.font_bold()
	if f != null:
		var ty_main: float = gc.y - 1.0
		_kill_banner_panel.draw_string(f, Vector2(0.0, ty_main + 2.5), _kill_title_text, HORIZONTAL_ALIGNMENT_CENTER, _kill_banner_panel.size.x, 21, Color(0.0, 0.0, 0.0, 0.72))
		_kill_banner_panel.draw_string_outline(f, Vector2(0.0, ty_main), _kill_title_text, HORIZONTAL_ALIGNMENT_CENTER, _kill_banner_panel.size.x, 21, 5, Color("#09070F"))
		_kill_banner_panel.draw_string(f, Vector2(0.0, ty_main), _kill_title_text, HORIZONTAL_ALIGNMENT_CENTER, _kill_banner_panel.size.x, 21, Color("#FEF9C3") if st >= 3 else Color("#FFFFFF"))
		var ty_sub: float = gc.y + 15.5
		_kill_banner_panel.draw_string_outline(f, Vector2(0.0, ty_sub), _kill_sub_text, HORIZONTAL_ALIGNMENT_CENTER, _kill_banner_panel.size.x, 12, 3, Color("#09070F"))
		_kill_banner_panel.draw_string(f, Vector2(0.0, ty_sub), _kill_sub_text, HORIZONTAL_ALIGNMENT_CENTER, _kill_banner_panel.size.x, 12, Color("#FDE68A"))


func _open_qa_multikill() -> void:
	show_multikill_banner(3, "nyx", true)


func _build_ult_splash(parent: Control) -> void:
	_ult_splash_wrap = Control.new()
	_ult_splash_wrap.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_ult_splash_wrap.offset_left = 0.0
	_ult_splash_wrap.offset_top = 186.0
	_ult_splash_wrap.offset_right = 456.0
	_ult_splash_wrap.offset_bottom = 324.0
	_ult_splash_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ult_splash_wrap.z_index = 26
	_ult_splash_wrap.visible = false
	parent.add_child(_ult_splash_wrap)

	_ult_splash_panel = Control.new()
	_ult_splash_panel.position = Vector2.ZERO
	_ult_splash_panel.size = Vector2(440.0, 132.0)
	_ult_splash_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ult_splash_panel.draw.connect(_draw_ult_splash)
	_ult_splash_wrap.add_child(_ult_splash_panel)

	_ult_portrait_rect = TextureRect.new()
	_ult_portrait_rect.position = Vector2(18.0, 18.0)
	_ult_portrait_rect.size = Vector2(92.0, 96.0)
	_ult_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ult_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_ult_portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ult_splash_panel.add_child(_ult_portrait_rect)

	_ult_portrait_frame = Control.new()
	_ult_portrait_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ult_portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ult_portrait_frame.draw.connect(func() -> void:
		var ps: Vector2 = _ult_portrait_frame.size
		_ult_portrait_frame.draw_rect(Rect2(Vector2.ZERO, ps), Color("#09070F"), false, 3.0)
		_ult_portrait_frame.draw_rect(Rect2(Vector2(2.0, 2.0), ps - Vector2(4.0, 4.0)), _ult_accent_col.lightened(0.25), false, 2.2)
		_ult_portrait_frame.draw_colored_polygon(PackedVector2Array([
			Vector2(2.0, 2.0), Vector2(ps.x * 0.55, 2.0), Vector2(2.0, ps.y * 0.42)
		]), Color(1.0, 1.0, 1.0, 0.14))
	)
	_ult_portrait_rect.add_child(_ult_portrait_frame)


## Slides in the Liên Quân-style angled diagonal Hero Ultimate Cut-In Splash on the left.
func show_ult_splash(hero_id: String, skill_label: String = "", qa_static: bool = false) -> void:
	if _ult_splash_wrap == null or _ult_splash_panel == null:
		return
	var h_cfg: Dictionary = GameData.get_hero(hero_id) if GameData != null else {}
	var org_id: String = str(h_cfg.get("origin", ""))
	var org_cfg: Dictionary = GameData.traits_origins.get(org_id, {}) as Dictionary if GameData != null else {}
	_ult_hero_id = hero_id
	_ult_accent_col = Color(str(org_cfg.get("color", "#F59E0B")))
	var h_name: String = str(h_cfg.get("name", hero_id)).to_upper()
	var org_name: String = str(org_cfg.get("name", "")).to_upper()
	_ult_hero_sub = ("%s · %s" % [h_name, org_name]) if org_name != "" else h_name
	var raw_sk: String = skill_label if skill_label != "" else str(h_cfg.get("ability", "TUYỆT KỸ"))
	raw_sk = raw_sk.trim_suffix("!")
	_ult_skill_text = "★ %s!" % raw_sk.to_upper()

	if _ult_portrait_rect != null and Portraits != null:
		_ult_portrait_rect.texture = Portraits.get_portrait(hero_id)
		_ult_portrait_rect.queue_redraw()
	if _ult_portrait_frame != null:
		_ult_portrait_frame.queue_redraw()

	if _ult_tw != null and _ult_tw.is_valid():
		_ult_tw.kill()

	_ult_splash_wrap.visible = true
	_ult_splash_wrap.modulate.a = 1.0
	_ult_lines_alpha = 0.35 if _is_reduce_flash() else 0.90
	_ult_splash_panel.queue_redraw()

	if qa_static or (QA != null and QA.active):
		_ult_splash_panel.position = Vector2.ZERO
		return

	if AudioBus != null:
		AudioBus.play_archetype_sfx("ult_cast", 0.04, -3.5)

	_ult_splash_panel.position = Vector2(-460.0, 0.0)
	_ult_tw = create_tween()
	_ult_tw.tween_property(_ult_splash_panel, "position:x", 0.0, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_ult_tw.tween_property(_ult_splash_panel, "position:x", 12.0, 0.48).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var exit_tw: Tween = _ult_tw.parallel()
	exit_tw.tween_property(_ult_splash_wrap, "modulate:a", 0.0, 0.24)
	exit_tw.tween_property(_ult_splash_panel, "position:x", -120.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_ult_tw.tween_callback(func() -> void: _ult_splash_wrap.visible = false)


func _draw_ult_splash() -> void:
	if _ult_splash_panel == null:
		return
	var s: Vector2 = _ult_splash_panel.size
	# Subtle diagonal speed-lines behind the angled banner
	if _ult_lines_alpha > 0.01:
		var line_defs: Array[Array] = [
			[Vector2(-12.0, 18.0), Vector2(428.0, 2.0), 3.0, 0.65],
			[Vector2(-8.0, 44.0), Vector2(444.0, 26.0), 2.0, 0.45],
			[Vector2(-16.0, 86.0), Vector2(418.0, 68.0), 2.5, 0.50],
			[Vector2(-10.0, 118.0), Vector2(396.0, 102.0), 3.2, 0.68],
		]
		for ld: Array in line_defs:
			var c_l: Color = Color(1.0, 0.96, 0.80, _ult_lines_alpha * float(ld[3]))
			_ult_splash_panel.draw_line(ld[0] as Vector2, ld[1] as Vector2, c_l, float(ld[2]), true)

	# Angled diagonal parallelogram banner
	var poly: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, 8.0),
		Vector2(s.x - 16.0, 8.0),
		Vector2(s.x - 52.0, s.y - 8.0),
		Vector2(0.0, s.y - 8.0),
	])
	_ult_splash_panel.draw_colored_polygon(CcDraw.shift_poly(poly, Vector2(4.0, 6.0)), Color(0.0, 0.0, 0.0, 0.65))
	CcDraw.draw_grad_poly(_ult_splash_panel, poly, Color("#1E1633"), Color("#0B0816"))

	# Glowing Origin Accent Bar (left vertical + bottom diagonal strip)
	var left_bar: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, 8.0), Vector2(12.0, 8.0), Vector2(12.0, s.y - 8.0), Vector2(0.0, s.y - 8.0)
	])
	CcDraw.draw_grad_poly(_ult_splash_panel, left_bar, _ult_accent_col.lightened(0.30), _ult_accent_col.darkened(0.25))
	var bot_bar: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, s.y - 16.0), Vector2(s.x - 48.0, s.y - 16.0), Vector2(s.x - 52.0, s.y - 8.0), Vector2(0.0, s.y - 8.0)
	])
	CcDraw.draw_grad_poly(_ult_splash_panel, bot_bar, _ult_accent_col.lightened(0.20), _ult_accent_col)
	# Origin backdrop plate behind portrait
	var p_bg_r: Rect2 = Rect2(Vector2(18.0, 18.0), Vector2(92.0, 96.0))
	CcDraw.draw_grad_poly(_ult_splash_panel, CcDraw.chamfer_poly(p_bg_r, 2.0), _ult_accent_col.darkened(0.45), Color("#0F0A1C"))

	# Diagonal specular slash & crisp outer gold rim
	_ult_splash_panel.draw_line(Vector2(s.x - 16.0, 8.0), Vector2(s.x - 52.0, s.y - 8.0), Color("#FEF08A"), 3.2, true)
	_ult_splash_panel.draw_polyline(CcDraw.close_polyline(poly), Color("#FACC15"), 2.2, true)

	var f: Font = ThemeFactory.font_bold()
	if f != null:
		var tx: float = 124.0
		var tw: float = 264.0
		_ult_splash_panel.draw_string_outline(f, Vector2(tx, 42.0), _ult_hero_sub, HORIZONTAL_ALIGNMENT_LEFT, tw, 12, 4, Color("#09070F"))
		_ult_splash_panel.draw_string(f, Vector2(tx, 42.0), _ult_hero_sub, HORIZONTAL_ALIGNMENT_LEFT, tw, 12, _ult_accent_col.lightened(0.35))
		_ult_splash_panel.draw_string(f, Vector2(tx, 84.0), _ult_skill_text, HORIZONTAL_ALIGNMENT_LEFT, tw, 24, Color(0.0, 0.0, 0.0, 0.78))
		_ult_splash_panel.draw_string_outline(f, Vector2(tx, 81.0), _ult_skill_text, HORIZONTAL_ALIGNMENT_LEFT, tw, 24, 6, Color("#09070F"))
		_ult_splash_panel.draw_string(f, Vector2(tx, 81.0), _ult_skill_text, HORIZONTAL_ALIGNMENT_LEFT, tw, 24, Color("#FEF08A"))


func _on_hud_portrait_ready(p_hero_id: String, tex: Texture2D) -> void:
	if p_hero_id == _ult_hero_id and _ult_portrait_rect != null and is_instance_valid(_ult_portrait_rect):
		_ult_portrait_rect.texture = tex
	if p_hero_id == _boss_splash_hero_id and _boss_splash_portrait != null and is_instance_valid(_boss_splash_portrait):
		_boss_splash_portrait.texture = tex


func _open_qa_ult_splash() -> void:
	show_ult_splash("solan", "NHẬT TRẢM!", true)


func _on_spell_impacted(_spell_id: String, color: Color, _side: int) -> void:
	var juice_cfg: Dictionary = _juice_cfg()
	var max_a: float = clampf(float(juice_cfg.get("spellEdgeTintAlpha", 0.26)), 0.0, 0.75)
	_spell_edge_col = color
	_spell_edge_alpha = max_a * (0.38 if _is_reduce_flash() else 1.0)
	if _edge_vignette != null:
		_edge_vignette.queue_redraw()


func _draw_edge_vignette() -> void:
	if _edge_vignette == null or controller == null or controller.sim == null:
		return
	var sim: BattleSim = controller.sim
	var s: Vector2 = _edge_vignette.size
	if s.x <= 2.0 or s.y <= 2.0:
		return
	var reduce_fl: bool = _is_reduce_flash()
	var is_danger: bool = (sim.cores[0] / maxf(1.0, sim.max_core)) < _core_danger_hp_ratio()
	var overtime_at: float = float(sim.rules.get("overtimeAt", 180.0))
	var is_overtime: bool = sim.time >= overtime_at

	if is_overtime:
		var ot_int: float = clampf(float(_juice_cfg().get("overtimeEdgeIntensity", 1.25)), 0.0, 3.0)
		var ot_scale: float = ot_int / 1.25
		if ot_scale > 0.01:
			var ot_pulse: float = (0.24 if reduce_fl else (0.24 + 0.12 * sin(_vignette_t * 3.6))) * ot_scale
			var ot_mix: float = 0.5 if reduce_fl else (0.5 + 0.5 * sin(_vignette_t * 3.6))
			var ot_base: Color = Color("#F97316").lerp(Color("#EF4444"), 0.35 + 0.30 * ot_mix)
			var ot_col: Color = Color(ot_base.r, ot_base.g, ot_base.b, clampf(ot_pulse, 0.0, 0.62))
			_draw_edge_gradient_quads(_edge_vignette, s, 28.0 * clampf(ot_scale, 0.6, 1.5), ot_col)
			_edge_vignette.draw_rect(Rect2(Vector2(1.5, 1.5), s - Vector2(3.0, 3.0)), Color(0.98, 0.58, 0.14, clampf(ot_pulse * 1.4, 0.0, 0.78)), false, 3.0)

	if _spell_edge_alpha > 0.005:
		_draw_edge_gradient_quads(_edge_vignette, s, 40.0, Color(_spell_edge_col.r, _spell_edge_col.g, _spell_edge_col.b, _spell_edge_alpha))

	if is_danger or _core_hit_flash > 0.005:
		var d_alpha: float = _core_hit_flash
		if is_danger:
			if reduce_fl:
				d_alpha = maxf(d_alpha, 0.22)
			else:
				var beat_phase: float = fmod(_vignette_t * 1.35, 1.0)
				var lub: float = exp(-pow((beat_phase - 0.15) / 0.075, 2.0))
				var dub: float = 0.68 * exp(-pow((beat_phase - 0.35) / 0.085, 2.0))
				d_alpha = maxf(d_alpha, 0.14 + 0.34 * clampf(lub + dub, 0.0, 1.0))
		var d_col: Color = Color(0.86, 0.15, 0.15, clampf(d_alpha, 0.0, 0.56))
		_draw_edge_gradient_quads(_edge_vignette, s, 56.0, d_col)
		_edge_vignette.draw_rect(Rect2(Vector2(2.0, 2.0), s - Vector2(4.0, 4.0)), Color(0.94, 0.22, 0.22, clampf(d_alpha * 1.1, 0.0, 0.65)), false, 3.5)


static func _draw_edge_gradient_quads(ci: CanvasItem, s: Vector2, depth: float, edge_col: Color) -> void:
	var clear_col: Color = Color(edge_col.r, edge_col.g, edge_col.b, 0.0)
	var d: float = minf(depth, minf(s.x, s.y) * 0.35)
	# Top edge
	ci.draw_polygon(
		PackedVector2Array([Vector2(0.0, 0.0), Vector2(s.x, 0.0), Vector2(s.x - d, d), Vector2(d, d)]),
		PackedColorArray([edge_col, edge_col, clear_col, clear_col]),
	)
	# Bottom edge
	ci.draw_polygon(
		PackedVector2Array([Vector2(d, s.y - d), Vector2(s.x - d, s.y - d), Vector2(s.x, s.y), Vector2(0.0, s.y)]),
		PackedColorArray([clear_col, clear_col, edge_col, edge_col]),
	)
	# Left edge
	ci.draw_polygon(
		PackedVector2Array([Vector2(0.0, 0.0), Vector2(d, d), Vector2(d, s.y - d), Vector2(0.0, s.y)]),
		PackedColorArray([edge_col, clear_col, clear_col, edge_col]),
	)
	# Right edge
	ci.draw_polygon(
		PackedVector2Array([Vector2(s.x - d, d), Vector2(s.x, 0.0), Vector2(s.x, s.y), Vector2(s.x - d, s.y - d)]),
		PackedColorArray([clear_col, edge_col, edge_col, clear_col]),
	)


func _build_tutorial_coach(parent: Control) -> void:
	_tut_layer = Control.new()
	_tut_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tut_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tut_layer.visible = false
	parent.add_child(_tut_layer)

	# Animated Golden Trajectory Arc & Royal Pointing Gauntlet
	_tut_hand = Control.new()
	_tut_hand.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tut_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tut_hand.draw.connect(_draw_tutorial_gauntlet)
	_tut_layer.add_child(_tut_hand)

	# Compact Royal Gold & Violet Tactical Mentor Plaque (Top-Right under Enemy Bar)
	_tut_panel = PanelContainer.new()
	_tut_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_tut_panel.offset_left = -466.0
	_tut_panel.offset_right = -6.0
	_tut_panel.offset_top = 80.0
	_tut_panel.offset_bottom = 178.0
	_tut_panel.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#2D2246"), Color("#FACC15"), Color("#161026"), 3, 12, 12, 10))
	_tut_layer.add_child(_tut_panel)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_tut_panel.add_child(hb)

	_tut_icon_wrap = CenterContainer.new()
	_tut_icon_wrap.custom_minimum_size = Vector2(44.0, 44.0)
	hb.add_child(_tut_icon_wrap)

	var tvb: VBoxContainer = VBoxContainer.new()
	tvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tvb.add_theme_constant_override("separation", 3)
	hb.add_child(tvb)

	_tut_title_lbl = Label.new()
	_tut_title_lbl.text = "HUẤN LUYỆN TÂN THỦ · BƯỚC 1/4"
	_tut_title_lbl.add_theme_font_size_override("font_size", 13)
	_tut_title_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
	tvb.add_child(_tut_title_lbl)

	_tut_body_lbl = Label.new()
	_tut_body_lbl.text = "Kéo thẻ tướng Đỡ Đòn (🛡) hoặc Cận Chiến (⚔) thả vào vùng sáng xanh bên trái để mở giao tranh!"
	_tut_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tut_body_lbl.add_theme_font_size_override("font_size", 12)
	_tut_body_lbl.add_theme_color_override("font_color", Color("#F8FAFC"))
	tvb.add_child(_tut_body_lbl)

	var skip_b: CcBevelButton = CcBevelButton.new("BỎ QUA", "stone", 8.0)
	_tut_skip_btn = skip_b
	skip_b.custom_minimum_size = Vector2(maxf(84.0, roundf(84.0 * _touch_scale())), _min_touch_px(44.0))
	skip_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	skip_b.add_theme_font_size_override("font_size", 12)
	skip_b.pressed.connect(func() -> void: _finish_tutorial_coach(false))
	hb.add_child(skip_b)


func _start_tutorial_coach() -> void:
	if _tut_layer == null:
		return
	var is_qa_tut: bool = QA != null and QA.active and QA.scenario == "battle-tutorial"
	if not is_qa_tut and not _is_tutorial_enabled():
		return
	_tut_active = true
	_tut_step = 0
	_tut_spawns = 0
	_tut_anim_t = 0.42 if (QA != null and QA.active) else 0.0
	_tut_layer.visible = true
	_refresh_tutorial_step()


func _refresh_tutorial_step() -> void:
	if _tut_icon_wrap == null:
		return
	for ch: Node in _tut_icon_wrap.get_children():
		ch.queue_free()
	var steps_meta: Array[Array] = [
		["role", "guardian", "HUẤN LUYỆN TÂN THỦ · BƯỚC 1/4", "Kéo thẻ tướng Đỡ Đòn (🛡) hoặc Cận Chiến (⚔) thả vào vùng sáng xanh bên trái để chắn đạn Trụ!"],
		["role", "ranger", "HUẤN LUYỆN TÂN THỦ · BƯỚC 2/4", "Tuyệt vời! Giờ thả thêm tướng Đánh Xa (➤) hoặc Pháp Sư (✦) phía sau để bắn hạ Trụ địch!"],
		["stat", "star", "HUẤN LUYỆN TÂN THỦ · BƯỚC 3/4", "Mẹo Đấu Trường: Thả cùng 1 tướng lên cùng làn để Hợp Nhất 2★ → 3★ bùng nổ sức mạnh!"],
		["origin", "storm", "HUẤN LUYỆN TÂN THỦ · BƯỚC 4/4", "Khi Lõi Cộng Hưởng góc phải đạt 100%, nhấn chồng bài xanh để phóng Sóng Xung Kích toàn làn!"],
	]
	var cfg_steps_var: Variant = _tutorial_cfg().get("steps", [])
	var cfg_steps: Array = cfg_steps_var as Array if cfg_steps_var is Array else []
	var idx: int = clampi(_tut_step, 0, steps_meta.size() - 1)
	var m: Array = steps_meta[idx]
	var body_txt: String = str(m[3])
	if idx < cfg_steps.size() and not str(cfg_steps[idx]).is_empty():
		body_txt = str(cfg_steps[idx])
	_tut_icon_wrap.add_child(CcIcons.make_control(str(m[0]), str(m[1]), Vector2(38.0, 38.0), true))
	_tut_title_lbl.text = str(m[2])
	_tut_body_lbl.text = body_txt
	_tut_hand.queue_redraw()


func _advance_tutorial_on_event(kind: String, ev_side: int) -> void:
	if ev_side != 0:
		return
	if kind == "spawn":
		_tut_spawns += 1
		if _tut_step == 0 and _tut_spawns >= 1:
			_tut_step = 1
			_refresh_tutorial_step()
		elif _tut_step == 1 and _tut_spawns >= 2:
			_tut_step = 2
			_refresh_tutorial_step()
		elif _tut_step == 2 and _tut_spawns >= 4:
			_tut_step = 3
			_refresh_tutorial_step()
	elif kind == "merge" and _tut_step <= 2:
		_tut_step = 3
		_refresh_tutorial_step()
	elif kind == "pulse" and _tut_step >= 2:
		_finish_tutorial_coach(true)


func _finish_tutorial_coach(award_bonus: bool) -> void:
	_tut_active = false
	if _tut_layer != null:
		_tut_layer.visible = false
	if Session != null:
		Session.save_data["tutorialSeen"] = true
		if award_bonus:
			var rw_var: Variant = _tutorial_cfg().get("reward", {})
			var rw: Dictionary = rw_var as Dictionary if rw_var is Dictionary else {}
			var gold_r: int = maxi(0, int(rw.get("gold", 200)))
			var gems_r: int = maxi(0, int(rw.get("gems", 10)))
			var xp_r: int = maxi(0, int(rw.get("xp", 100)))
			Session.add_currency(gold_r, gems_r, xp_r)
			show_herald_banner("🎉 HOÀN TẤT HUẤN LUYỆN — +%d VÀNG!" % gold_r, "gold")
		else:
			Session.save_to_disk()


func _draw_tutorial_gauntlet() -> void:
	if not _tut_active or _tut_hand == null:
		return
	var sz: Vector2 = _tut_hand.size
	var from_pt: Vector2 = Vector2(sz.x * 0.48, sz.y - 96.0)
	var to_pt: Vector2 = Vector2(sz.x * 0.24, sz.y * 0.50)
	if _tut_step == 3:
		from_pt = Vector2(sz.x - 108.0, sz.y - 78.0)
		to_pt = Vector2(sz.x * 0.45, sz.y * 0.50)

	# Dotted golden trajectory guide arc
	var segs: int = 14
	for i: int in range(segs):
		if i % 2 == 1:
			continue
		var u0: float = float(i) / float(segs)
		var u1: float = float(i + 1) / float(segs)
		var ctrl_pt: Vector2 = (from_pt + to_pt) * 0.5 + Vector2(0.0, -64.0)
		var p0: Vector2 = from_pt.lerp(ctrl_pt, u0).lerp(ctrl_pt.lerp(to_pt, u0), u0)
		var p1: Vector2 = from_pt.lerp(ctrl_pt, u1).lerp(ctrl_pt.lerp(to_pt, u1), u1)
		_tut_hand.draw_line(p0, p1, Color(0.99, 0.88, 0.30, 0.78), 3.5, true)

	# Target drop-zone pulsing golden beacon ring
	var pulse_r: float = 22.0 + sin(_tut_anim_t * 5.0) * 5.0
	_tut_hand.draw_arc(to_pt, pulse_r, 0.0, TAU, 28, Color(0.22, 0.85, 1.0, 0.88), 3.2, true)
	_tut_hand.draw_circle(to_pt, 7.0, Color(0.99, 0.92, 0.45, 0.90))

	# Gliding 3D Golden Royal Gauntlet Pointer
	var cyc: float = fmod(_tut_anim_t * 0.68, 1.0)
	var u: float = smoothstep(0.0, 0.78, cyc)
	var mid_ctrl: Vector2 = (from_pt + to_pt) * 0.5 + Vector2(0.0, -64.0)
	var cur: Vector2 = from_pt.lerp(mid_ctrl, u).lerp(mid_ctrl.lerp(to_pt, u), u)

	var tip: Vector2 = cur
	var palm: Vector2 = tip + Vector2(18.0, 24.0)
	var gauntlet: PackedVector2Array = PackedVector2Array([
		tip,
		tip + Vector2(12.0, 6.0),
		palm + Vector2(14.0, -4.0),
		palm + Vector2(10.0, 16.0),
		palm + Vector2(-10.0, 18.0),
		tip + Vector2(-4.0, 16.0),
	])
	_tut_hand.draw_colored_polygon(CcDraw.shift_poly(gauntlet, Vector2(0.0, 4.0)), Color(0, 0, 0, 0.62))
	CcDraw.draw_grad_poly(_tut_hand, gauntlet, Color("#FEF08A"), Color("#D97706"))
	_tut_hand.draw_polyline(CcDraw.close_polyline(gauntlet), Color("#09070F"), 2.2, true)
	_tut_hand.draw_circle(palm + Vector2(1.0, 6.0), 4.5, Color("#38BDF8"))


func _refresh_synergies() -> void:
	for ch: Node in _synergy_box.get_children():
		ch.queue_free()
	if controller == null or controller.sim == null:
		return
	var active: Array[Dictionary] = SynergySystem.active_arena_tiers(controller.sim, 0)
	var new_tiers: Dictionary = {}
	for it_all: Dictionary in active:
		new_tiers[str(it_all["id"])] = int(it_all["tier"])
	var shown: int = 0
	var max_syn_pills: int = 2 if (_sandbox_toggle_btn != null and _sandbox_toggle_btn.visible and get_viewport_rect().size.x < 1220.0) else 3
	var is_live_pop: bool = _synergy_hud_seeded and (QA == null or not QA.active)
	for item: Dictionary in active:
		if shown >= max_syn_pills:
			break
		shown += 1
		var tid: String = str(item["id"])
		var cnt: int = int(item["count"])
		var tier: int = int(item["tier"])
		var prev_tier: int = int(_prev_synergy_tiers.get(tid, 0))
		var upgraded: bool = is_live_pop and tier > prev_tier
		var is_orig: bool = GameData.traits_origins.has(tid)
		var meta: Dictionary = (GameData.traits_origins.get(tid, {}) if is_orig else GameData.traits_roles.get(tid, {})) as Dictionary
		var t_name: String = str(meta.get("name", tid))

		var tier_bg: Color = Color("#2A1A14E8")
		var tier_border: Color = Color("#CD7F32") # Tier 1 Bronze
		var tier_txt_col: Color = Color("#FDBA74")
		if tier == 2:
			tier_bg = Color("#1E293BE8")
			tier_border = Color("#CBD5E1") # Tier 2 Silver
			tier_txt_col = Color("#F1F5F9")
		elif tier == 3:
			tier_bg = Color("#2D220CE8")
			tier_border = Color("#FACC15") # Tier 3 Gold
			tier_txt_col = Color("#FEF08A")
		elif tier >= 4:
			tier_bg = Color("#2A143CE8")
			tier_border = Color("#E879F9") # Tier 4 Prismatic
			tier_txt_col = Color("#F5D0FE")

		var pill_panel: PanelContainer = PanelContainer.new()
		pill_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill_panel.add_theme_stylebox_override("panel", ThemeFactory.pill(tier_bg, tier_border))
		_synergy_box.add_child(pill_panel)

		var pill_hb: HBoxContainer = HBoxContainer.new()
		pill_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill_hb.add_theme_constant_override("separation", 4)
		pill_panel.add_child(pill_hb)

		var syn_ic: Control = CcIcons.make_control("origin" if is_orig else "role", tid, Vector2(15.0, 15.0), false)
		pill_hb.add_child(syn_ic)

		var lbl: Label = Label.new()
		lbl.text = "%s %d (%s%d★)" % [t_name, cnt, "✦" if tier >= 4 else "", tier]
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", tier_txt_col)
		pill_hb.add_child(lbl)

		if upgraded:
			pill_panel.pivot_offset = Vector2(56.0, 12.0)
			pill_panel.scale = Vector2(1.38, 1.38)
			create_tween().tween_property(pill_panel, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			var spark_col: Color = tier_border
			var panel_cap: PanelContainer = pill_panel
			pill_panel.resized.connect(func() -> void:
				if is_instance_valid(panel_cap) and _ghost_layer != null and is_instance_valid(_ghost_layer):
					UiFx.spawn_shockwave_sparks(_ghost_layer, panel_cap.get_global_rect().get_center(), spark_col, 12)
			, CONNECT_ONE_SHOT)
			if tier >= 2:
				show_herald_banner("KÍCH HOẠT TỘC/HỆ: %s (%d★)" % [t_name.to_upper(), tier], "gold")

	_prev_synergy_tiers = new_tiers
	_synergy_hud_seeded = true


func show_toast(msg: String) -> void:
	if _toast_lbl == null:
		return
	_toast_lbl.text = msg
	_toast_lbl.modulate.a = 1.0
	if _toast_tw != null:
		_toast_tw.kill()
	_toast_tw = create_tween()
	_toast_tw.tween_interval(0.5)
	_toast_tw.tween_property(_toast_lbl, "modulate:a", 0.0, 0.9)


func _on_toggle_speed() -> void:
	if controller == null:
		return
	controller.speed = 2.0 if controller.speed < 1.5 else 1.0
	_speed_btn.text = "2×" if controller.speed > 1.5 else "1×"


func _build_replay_bar(parent: Control) -> void:
	var ts_rb: float = _touch_scale()
	var th_rb: float = _min_touch_px(44.0)
	var rb_h: float = maxf(54.0, th_rb + 10.0)
	var wrap: CenterContainer = CenterContainer.new()
	_replay_wrap = wrap
	wrap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	wrap.offset_bottom = -180.0
	wrap.offset_top = -180.0 - rb_h
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(wrap)

	_replay_bar = PanelContainer.new()
	_replay_bar.visible = false
	_replay_bar.custom_minimum_size = Vector2(minf(636.0, maxf(540.0, roundf(560.0 * ts_rb))), rb_h)
	_replay_bar.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#1F1835F2"), Color("#FACC15"), Color("#0E0A1B"), 2, 10, 10, 3))
	wrap.add_child(_replay_bar)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 6)
	_replay_bar.add_child(hb)

	_replay_play_btn = CcBevelButton.new("⏸", "blue", 8.0)
	_replay_play_btn.custom_minimum_size = Vector2(maxf(46.0, roundf(46.0 * ts_rb)), th_rb)
	_replay_play_btn.add_theme_font_size_override("font_size", 15)
	_replay_play_btn.pressed.connect(_on_replay_play_pause_pressed)
	hb.add_child(_replay_play_btn)

	var info_vb: VBoxContainer = VBoxContainer.new()
	info_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_vb.add_theme_constant_override("separation", 3)
	hb.add_child(info_vb)

	_replay_info_lbl = Label.new()
	_replay_info_lbl.text = "🎬 REPLAY · T0 (0s)"
	_replay_info_lbl.clip_text = true
	_replay_info_lbl.custom_minimum_size = Vector2(126.0, 16.0)
	_replay_info_lbl.add_theme_font_size_override("font_size", 12)
	_replay_info_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
	info_vb.add_child(_replay_info_lbl)

	_replay_track = Control.new()
	_replay_track.name = "ReplayTrack"
	_replay_track.custom_minimum_size = Vector2(120.0, 8.0)
	_replay_track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_replay_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_replay_track.draw.connect(_draw_replay_track)
	info_vb.add_child(_replay_track)

	_replay_spd_btns.clear()
	for sp_pair: Array in [[1.0, "1×"], [2.0, "2×"], [4.0, "4×"]]:
		var spd_val: float = float(sp_pair[0])
		var sb: CcBevelButton = CcBevelButton.new(str(sp_pair[1]), "amber" if is_equal_approx(spd_val, 1.0) else "stone", 8.0)
		sb.custom_minimum_size = Vector2(maxf(48.0, roundf(48.0 * ts_rb)), th_rb)
		sb.add_theme_font_size_override("font_size", 13)
		_replay_spd_btns.append(sb)
		sb.pressed.connect(func() -> void:
			if controller != null:
				controller.speed = spd_val
				_speed_btn.text = str(sp_pair[1])
			for b_other: CcBevelButton in _replay_spd_btns:
				b_other.configure("amber" if b_other == sb else "stone")
		)
		hb.add_child(sb)

	var exit_b: CcBevelButton = CcBevelButton.new("⏹ VỀ SẢNH", "crimson", 8.0)
	_replay_exit_btn = exit_b
	exit_b.custom_minimum_size = Vector2(maxf(104.0, roundf(104.0 * ts_rb)), th_rb)
	exit_b.add_theme_font_size_override("font_size", 12)
	exit_b.pressed.connect(func() -> void:
		_replay_paused = false
		var parent_scene: Node = get_parent().get_parent() if get_parent() != null else null
		if parent_scene != null and parent_scene.has_method("set_battle_paused"):
			parent_scene.call("set_battle_paused", false)
		if AudioBus != null and AudioBus.has_method("set_bgm_muffled"):
			AudioBus.call("set_bgm_muffled", false)
		if Session != null:
			Session.active_replay = {}
			Session.sandbox_mode = false
			Session.active_battle = null
		Router.go("lobby")
	)
	hb.add_child(exit_b)


func _on_replay_play_pause_pressed() -> void:
	_replay_paused = not _replay_paused
	var parent_scene: Node = get_parent().get_parent() if get_parent() != null else null
	if parent_scene != null and parent_scene.has_method("set_battle_paused"):
		parent_scene.call("set_battle_paused", _replay_paused)
	if AudioBus != null and AudioBus.has_method("set_bgm_muffled"):
		AudioBus.call("set_bgm_muffled", _replay_paused)
	if _replay_play_btn != null:
		_replay_play_btn.text = "▶" if _replay_paused else "⏸"
		_replay_play_btn.configure("green" if _replay_paused else "blue")


func _draw_replay_track() -> void:
	if _replay_track == null:
		return
	var s: Vector2 = _replay_track.size
	if s.x <= 8.0 or s.y <= 3.0:
		return
	var sim: BattleSim = controller.sim if controller != null else null
	var overtime_at: float = maxf(10.0, float(sim.rules.get("overtimeAt", 180.0)) if sim != null else 180.0)
	var ratio: float = clampf((sim.time if sim != null else 0.0) / overtime_at, 0.0, 1.0)
	var outer_r: Rect2 = Rect2(Vector2.ZERO, s)
	var outer_poly: PackedVector2Array = CcDraw.chamfer_poly(outer_r, 2.5)
	_replay_track.draw_colored_polygon(outer_poly, Color("#09070F"))
	var inner_r: Rect2 = Rect2(Vector2(1.5, 1.5), Vector2(maxf(4.0, s.x - 3.0), maxf(2.0, s.y - 3.0)))
	_replay_track.draw_rect(inner_r, Color("#1E1B33"))
	var fill_w: float = inner_r.size.x * ratio
	if fill_w > 1.0:
		var fr: Rect2 = Rect2(inner_r.position, Vector2(fill_w, inner_r.size.y))
		var fpts: PackedVector2Array = PackedVector2Array([
			fr.position, Vector2(fr.end.x, fr.position.y),
			fr.end, Vector2(fr.position.x, fr.end.y),
		])
		_replay_track.draw_polygon(fpts, PackedColorArray([Color("#38BDF8"), Color("#FACC15"), Color("#FACC15"), Color("#38BDF8")]))
	var cx: float = clampf(inner_r.position.x + fill_w, inner_r.position.x + 1.5, inner_r.end.x - 1.5)
	_replay_track.draw_circle(Vector2(cx, s.y * 0.5), 2.8, Color("#FEF9C3"))
	_replay_track.draw_polyline(CcDraw.close_polyline(outer_poly), Color("#64748B"), 1.0, true)


func _open_qa_sandbox() -> void:
	if _dps_drawer != null:
		_dps_drawer.visible = true
		_refresh_dps_drawer()
	if _sandbox_drawer != null:
		_sandbox_drawer.visible = true
	show_herald_banner("🎯 SANDBOX 3D · MANA VÔ HẠN", "gold")


func _build_sandbox_console(parent: Control) -> void:
	_sandbox_drawer = PanelContainer.new()
	_sandbox_drawer.set_meta("debug_ui", true)
	_sandbox_drawer.visible = false
	_sandbox_drawer.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_sandbox_drawer.offset_left = -420.0
	_sandbox_drawer.offset_right = -8.0
	_sandbox_drawer.offset_top = 66.0
	_sandbox_drawer.offset_bottom = 516.0
	_sandbox_drawer.add_theme_stylebox_override("panel", ThemeFactory.violet_modal_style())
	parent.add_child(_sandbox_drawer)

	var sb_pad: MarginContainer = MarginContainer.new()
	sb_pad.add_theme_constant_override("margin_left", 2)
	sb_pad.add_theme_constant_override("margin_right", 10)
	sb_pad.add_theme_constant_override("margin_top", 2)
	sb_pad.add_theme_constant_override("margin_bottom", 2)
	_sandbox_drawer.add_child(sb_pad)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	sb_pad.add_child(vb)

	var hdr_hb: HBoxContainer = HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 6)
	vb.add_child(hdr_hb)
	var rib: CcRibbonHeader = CcRibbonHeader.new("🎯 TẬP LUYỆN SANDBOX 3D", "gold")
	rib.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rib.custom_minimum_size = Vector2(210.0, 26.0)
	hdr_hb.add_child(rib)
	hdr_hb.add_child(ThemeFactory.make_close_button(func() -> void: _sandbox_drawer.visible = false, Vector2(26.0, 26.0)))

	# Star Selector (1*, 2*, 3*) + Side Selector (Ta / Địch)
	var row1: HBoxContainer = HBoxContainer.new()
	row1.alignment = BoxContainer.ALIGNMENT_CENTER
	row1.add_theme_constant_override("separation", 4)
	vb.add_child(row1)

	var star_btns: Array[CcBevelButton] = []
	for st_i: int in [1, 2, 3]:
		var sb: CcBevelButton = CcBevelButton.new("★".repeat(st_i), "amber" if st_i == _sandbox_star else "stone", 6.0)
		sb.custom_minimum_size = Vector2(54.0, 24.0)
		sb.add_theme_font_size_override("font_size", 11)
		star_btns.append(sb)
		var cap_st: int = st_i
		sb.pressed.connect(func() -> void:
			_sandbox_star = cap_st
			for b_s: CcBevelButton in star_btns:
				b_s.configure("amber" if b_s == sb else "stone")
		)
		row1.add_child(sb)

	var side_btn: CcBevelButton = CcBevelButton.new("PHE TA", "blue", 6.0)
	side_btn.custom_minimum_size = Vector2(78.0, 24.0)
	side_btn.add_theme_font_size_override("font_size", 11)
	side_btn.pressed.connect(func() -> void:
		_sandbox_side = 1 - _sandbox_side
		side_btn.text = "PHE TA" if _sandbox_side == 0 else "PHE ĐỊCH"
		side_btn.configure("blue" if _sandbox_side == 0 else "crimson")
	)
	row1.add_child(side_btn)

	_sandbox_ai_btn = CcBevelButton.new("AI: TẮT", "stone", 6.0)
	_sandbox_ai_btn.custom_minimum_size = Vector2(68.0, 24.0)
	_sandbox_ai_btn.add_theme_font_size_override("font_size", 11)
	_sandbox_ai_btn.pressed.connect(func() -> void:
		if controller != null:
			var on: bool = controller.sandbox_toggle_ai()
			_sandbox_ai_btn.text = "AI: BẬT" if on else "AI: TẮT"
			_sandbox_ai_btn.configure("green" if on else "stone")
	)
	row1.add_child(_sandbox_ai_btn)

	# Lane Selector (Trên / Giữa / Dưới)
	var row2: HBoxContainer = HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 4)
	vb.add_child(row2)
	var lane_names: Array[String] = ["Làn Trên", "Làn Giữa", "Làn Dưới"]
	var lane_btns: Array[CcBevelButton] = []
	for ln_i: int in range(3):
		var lb: CcBevelButton = CcBevelButton.new(lane_names[ln_i], "purple" if ln_i == _sandbox_lane else "stone", 6.0)
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lb.custom_minimum_size = Vector2(88.0, 22.0)
		lb.add_theme_font_size_override("font_size", 11)
		lane_btns.append(lb)
		var cap_ln: int = ln_i
		lb.pressed.connect(func() -> void:
			_sandbox_lane = cap_ln
			for b_l: CcBevelButton in lane_btns:
				b_l.configure("purple" if b_l == lb else "stone")
		)
		row2.add_child(lb)

	# X-Target Segmented Selector (Tự Động / Phe Ta / Giữa / Trụ Địch / Thành Địch)
	var row3: HBoxContainer = HBoxContainer.new()
	row3.alignment = BoxContainer.ALIGNMENT_CENTER
	row3.add_theme_constant_override("separation", 3)
	vb.add_child(row3)
	var target_defs: Array[Array] = [
		["auto", "Tự Động"],
		["ally", "Phe Ta"],
		["mid", "Giữa"],
		["tower", "Trụ"],
		["core", "Thành"],
	]
	var target_btns: Array[CcBevelButton] = []
	for t_pair: Array in target_defs:
		var t_id: String = str(t_pair[0])
		var t_lbl: String = str(t_pair[1])
		var tb: CcBevelButton = CcBevelButton.new(t_lbl, "amber" if t_id == _sandbox_target_mode else "stone", 5.0)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(54.0, 21.0)
		tb.add_theme_font_size_override("font_size", 10)
		target_btns.append(tb)
		var cap_tid: String = t_id
		tb.pressed.connect(func() -> void:
			_sandbox_target_mode = cap_tid
			for b_t: CcBevelButton in target_btns:
				b_t.configure("amber" if b_t == tb else "stone")
		)
		row3.add_child(tb)

	# Scrollable 20 Heroes + 8 Arena Spells Quick-Spawn Grid
	var scroll_sb: ScrollContainer = ScrollContainer.new()
	scroll_sb.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll_sb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll_sb)

	var scroll_vb: VBoxContainer = VBoxContainer.new()
	scroll_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_vb.add_theme_constant_override("separation", 3)
	scroll_sb.add_child(scroll_vb)

	var grid_sb: GridContainer = GridContainer.new()
	grid_sb.columns = 5
	grid_sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid_sb.add_theme_constant_override("h_separation", 4)
	grid_sb.add_theme_constant_override("v_separation", 2)
	scroll_vb.add_child(grid_sb)

	for h_dict: Dictionary in GameData.heroes_list:
		var hid: String = str(h_dict.get("id", ""))
		var hname: String = str(h_dict.get("name", hid))
		var hcost: int = int(h_dict.get("cost", 3))
		var bcol: Color = CardView.border_for_rarity(CardView.rarity_for_cost(hcost))
		var cell_b: Button = Button.new()
		cell_b.custom_minimum_size = Vector2(62.0, 38.0)
		cell_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell_b.add_theme_stylebox_override("normal", ThemeFactory._bevel_box(Color("#241D38"), bcol, Color("#120E1D"), 2, 6, 3, 2))
		cell_b.add_theme_stylebox_override("hover", ThemeFactory._bevel_box(Color("#352B52"), Color("#FEF08A"), Color("#191329"), 2, 6, 3, 2))
		var cvb: VBoxContainer = VBoxContainer.new()
		cvb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cvb.offset_left = 3.0
		cvb.offset_right = -3.0
		cvb.offset_top = 2.0
		cvb.offset_bottom = -2.0
		cvb.add_theme_constant_override("separation", 1)
		cvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell_b.add_child(cvb)
		var p_slot: ColorRect = ColorRect.new()
		p_slot.color = Color("#0F172A")
		p_slot.custom_minimum_size = Vector2(50.0, 22.0)
		p_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
		p_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cvb.add_child(p_slot)
		var tr: TextureRect = TextureRect.new()
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if Portraits != null:
			tr.texture = Portraits.get_portrait(hid)
			var tr_ref: WeakRef = weakref(tr)
			Portraits.portrait_ready.connect(func(pid: String, tex: Texture2D) -> void:
				var node: TextureRect = tr_ref.get_ref() as TextureRect
				if pid == hid and node != null and is_instance_valid(node):
					node.texture = tex
			)
		p_slot.add_child(tr)
		var clbl: Label = Label.new()
		clbl.text = hname
		clbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		clbl.clip_text = true
		clbl.add_theme_font_size_override("font_size", 9)
		clbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cvb.add_child(clbl)
		var cap_hid: String = hid
		cell_b.pressed.connect(func() -> void:
			if controller != null:
				controller.sandbox_spawn_hero(_sandbox_side, cap_hid, _sandbox_star, _sandbox_lane)
				if _dps_drawer != null and _dps_drawer.visible:
					_refresh_dps_drawer()
		)
		grid_sb.add_child(cell_b)

	var sp_hdr: Label = Label.new()
	sp_hdr.text = "⚡ PHÉP CHIẾN THUẬT (ARENA)"
	sp_hdr.add_theme_font_size_override("font_size", 10)
	sp_hdr.add_theme_color_override("font_color", Color("#FEF08A"))
	scroll_vb.add_child(sp_hdr)

	var spells_grid: GridContainer = GridContainer.new()
	spells_grid.columns = 2
	spells_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spells_grid.add_theme_constant_override("h_separation", 6)
	spells_grid.add_theme_constant_override("v_separation", 4)
	scroll_vb.add_child(spells_grid)

	var spells_map: Dictionary = (_gameplay_cfg().get("spells", {})) as Dictionary
	for sp_k: Variant in spells_map.keys():
		var sp_id: String = str(sp_k)
		var sp_d: Dictionary = GameData.arena_spell(sp_id) if GameData != null else {}
		if sp_d.is_empty():
			sp_d = spells_map[sp_k] as Dictionary
		if not bool(sp_d.get("enabled", true)):
			continue
		var sp_name: String = str(sp_d.get("name", sp_id))
		var sp_cost: int = int(sp_d.get("cost", 2))
		var sp_col: Color = Color(str(sp_d.get("color", "#38BDF8")))
		var sb_sp: Button = Button.new()
		sb_sp.text = "%s (%d⚡)" % [sp_name, sp_cost]
		sb_sp.custom_minimum_size = Vector2(120.0, 24.0)
		sb_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb_sp.clip_text = true
		sb_sp.add_theme_font_size_override("font_size", 11)
		sb_sp.add_theme_color_override("font_color", Color("#FFFFFF"))
		sb_sp.add_theme_stylebox_override("normal", ThemeFactory._bevel_box(sp_col.darkened(0.62), sp_col, sp_col.darkened(0.78), 2, 5, 6, 2))
		sb_sp.add_theme_stylebox_override("hover", ThemeFactory._bevel_box(sp_col.darkened(0.45), Color("#FEF08A"), sp_col.darkened(0.65), 2, 5, 6, 2))
		sb_sp.add_theme_stylebox_override("pressed", ThemeFactory._bevel_box(sp_col.darkened(0.72), sp_col.lightened(0.2), Color("#09070F"), 2, 5, 6, 2))
		var cap_sp: String = sp_id
		var cap_target: String = str(sp_d.get("target", "enemy"))
		sb_sp.pressed.connect(func() -> void:
			if controller != null:
				var sign_m: float = 1.0 if _sandbox_side == 0 else -1.0
				var tx: float = 5.5 * sign_m
				match _sandbox_target_mode:
					"ally":
						tx = -4.5 * sign_m
					"mid":
						tx = 0.0
					"tower":
						tx = 9.0 * sign_m
					"core":
						tx = 14.0 * sign_m
					_:
						tx = (-4.0 if cap_target == "ally" else 5.5) * sign_m
				controller.sandbox_cast_spell(_sandbox_side, cap_sp, _sandbox_lane, tx)
		)
		spells_grid.add_child(sb_sp)

	# Bottom Utility Action Row: Dummy 5000HP | Reset Towers | Clear Field | Exit to Lobby
	var util_hb: HBoxContainer = HBoxContainer.new()
	util_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	util_hb.add_theme_constant_override("separation", 4)
	vb.add_child(util_hb)

	var dum_b: CcBevelButton = CcBevelButton.new("🪵 CỌC ĐAM", "amber", 6.0)
	dum_b.custom_minimum_size = Vector2(82.0, 26.0)
	dum_b.add_theme_font_size_override("font_size", 10)
	dum_b.pressed.connect(func() -> void:
		if controller != null:
			controller.sandbox_spawn_dummy(_sandbox_lane)
	)
	util_hb.add_child(dum_b)

	var rst_b: CcBevelButton = CcBevelButton.new("🏰 HỒI TRỤ", "green", 6.0)
	rst_b.custom_minimum_size = Vector2(78.0, 26.0)
	rst_b.add_theme_font_size_override("font_size", 10)
	rst_b.pressed.connect(func() -> void:
		if controller != null:
			controller.sandbox_reset_structures(true)
	)
	util_hb.add_child(rst_b)

	var clr_b: CcBevelButton = CcBevelButton.new("🧹 XOÁ SÂN", "stone", 6.0)
	clr_b.custom_minimum_size = Vector2(78.0, 26.0)
	clr_b.add_theme_font_size_override("font_size", 10)
	clr_b.pressed.connect(func() -> void:
		if controller != null:
			controller.sandbox_clear_units()
			if _dps_drawer != null and _dps_drawer.visible:
				_refresh_dps_drawer()
	)
	util_hb.add_child(clr_b)

	var out_b: CcBevelButton = CcBevelButton.new("⏹ SẢNH", "crimson", 6.0)
	out_b.custom_minimum_size = Vector2(68.0, 26.0)
	out_b.add_theme_font_size_override("font_size", 10)
	out_b.pressed.connect(func() -> void:
		if Session != null:
			Session.sandbox_mode = false
			Session.active_battle = null
		Router.go("lobby")
	)
	util_hb.add_child(out_b)


func _on_pause_pressed() -> void:
	_set_paused(true)


func _set_paused(p: bool) -> void:
	if p:
		set_drag_cancel_state(false, false, false)
		if card_drag != null and card_drag.has_method("cancel_active_drag"):
			card_drag.call("cancel_active_drag")
		if _card_tooltip != null and _card_tooltip.visible:
			_card_tooltip.hide_tooltip()
	_pause_overlay.visible = p
	if AudioBus != null and AudioBus.has_method("set_bgm_muffled"):
		AudioBus.call("set_bgm_muffled", p)
	var parent_scene: Node = get_parent().get_parent() if get_parent() != null else null
	if parent_scene != null and parent_scene.has_method("set_battle_paused"):
		parent_scene.call("set_battle_paused", p)


func _on_restart_pressed() -> void:
	_set_paused(false)
	if Session != null:
		Session.active_battle = null
	Router.go("mulligan")


func _on_replay_new_seed() -> void:
	if Session != null:
		Session.active_battle = null
		Session.match_seed += 1
	Router.go("mulligan")


func _on_surrender_pressed() -> void:
	_set_paused(false)
	if controller != null:
		controller.surrender()


func _on_pulse_pressed() -> void:
	if controller == null:
		return
	var err: String = controller.command_pulse(Vector3(0.0, 0.0, LaneSpace.LANES[1]))
	if err != "":
		if AudioBus != null:
			AudioBus.play_sfx("res://assets/audio/sfx/ui_error.wav", 0.03, -4.0)
		show_toast(err)


func _on_match_ended(win_side: int) -> void:
	set_drag_cancel_state(false, false, false)
	if AudioBus != null and AudioBus.has_method("set_bgm_muffled"):
		AudioBus.call("set_bgm_muffled", false)
	if card_drag != null and card_drag.has_method("cancel_active_drag"):
		card_drag.call("cancel_active_drag")
	if _card_tooltip != null and _card_tooltip.visible:
		_card_tooltip.hide_tooltip()
	if _is_live_combat_for_announce():
		AudioBus.announce("victory" if win_side == 0 else "defeat")
	_end_overlay.visible = true
	_end_shield.set_outcome(win_side == 0, _match_rp_delta(win_side == 0))
	_end_shield.pivot_offset = Vector2(240.0, 160.0)
	_end_shield.scale = Vector2(1.35, 1.35)
	var tw: Tween = create_tween()
	tw.tween_property(_end_shield, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_end_btns.visible = true
	await get_tree().create_timer(2.4, true, false, true).timeout
	if not is_inside_tree():
		return
	if Router != null and ResourceLoader.exists(str(Router.SCENES.get("result", ""))):
		Router.go("result")


func _apply_safe_area() -> void:
	var pad_l: int = 62
	var pad_t: int = 8
	var pad_r: int = 62
	var pad_b: int = 8
	if OS.has_feature("mobile"):
		var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
		var win: Rect2 = Rect2(Rect2i(DisplayServer.window_get_position(), DisplayServer.window_get_size()))
		var inner: Rect2 = safe.intersection(win)
		if win.size.x > 0.0 and win.size.y > 0.0:
			var to_ui: Vector2 = get_viewport_rect().size / win.size
			pad_l = maxi(pad_l, int(maxf(0.0, inner.position.x - win.position.x) * to_ui.x) + 12)
			pad_t += int(maxf(0.0, inner.position.y - win.position.y) * to_ui.y)
			pad_r = maxi(pad_r, int(maxf(0.0, win.end.x - inner.end.x) * to_ui.x) + 12)
			pad_b += int(maxf(0.0, win.end.y - inner.end.y) * to_ui.y)
	_safe_margin.add_theme_constant_override("margin_left", pad_l)
	_safe_margin.add_theme_constant_override("margin_top", pad_t)
	_safe_margin.add_theme_constant_override("margin_right", pad_r)
	_safe_margin.add_theme_constant_override("margin_bottom", pad_b)


static func _gameplay_cfg() -> Dictionary:
	if GameData == null:
		return {}
	if GameData.has_method("gameplay"):
		var gp_m: Variant = GameData.call("gameplay")
		if gp_m is Dictionary:
			return gp_m as Dictionary
	var gp_v: Variant = GameData.content.get("gameplay", null)
	return (gp_v as Dictionary) if gp_v is Dictionary else {}


static func _rules_cfg() -> Dictionary:
	if GameData == null:
		return {}
	if GameData.has_method("rules"):
		var rl_m: Variant = GameData.call("rules")
		if rl_m is Dictionary:
			return rl_m as Dictionary
	var rl_v: Variant = GameData.content.get("rules", null)
	return (rl_v as Dictionary) if rl_v is Dictionary else {}


static func _copy_cfg() -> Dictionary:
	if GameData == null:
		return {}
	var raw_c: Variant = GameData.meta().get("copy", null)
	return (raw_c as Dictionary) if raw_c is Dictionary else {}


static func _resolve_player_name() -> String:
	var copy_cfg: Dictionary = _copy_cfg()
	var default_nm: String = str(copy_cfg.get("playerDefaultName", "Chiến Tướng")).strip_edges()
	if default_nm == "":
		default_nm = Session.get_default_player_name() if Session != null else "Chiến Tướng"
	if Session != null:
		var saved_nm: String = str(Session.save_data.get("playerName", "")).strip_edges()
		if saved_nm != "" and saved_nm != "Chiến Tướng":
			return saved_nm
	return default_nm


static func _configured_hand_size() -> int:
	var gp: Dictionary = _gameplay_cfg()
	var deck_var: Variant = gp.get("deck", {})
	var deck_d: Dictionary = (deck_var as Dictionary) if deck_var is Dictionary else {}
	return clampi(int(deck_d.get("handSize", 6)), 2, 10)


func _active_hand_size() -> int:
	if controller != null and controller.sim != null and not controller.sim.gameplay.is_empty():
		var deck_var: Variant = controller.sim.gameplay.get("deck", {})
		var deck_d: Dictionary = (deck_var as Dictionary) if deck_var is Dictionary else {}
		return clampi(int(deck_d.get("handSize", _configured_hand_size())), 2, 10)
	return _configured_hand_size()


static func _configured_max_mana_f() -> float:
	return maxf(1.0, float(_rules_cfg().get("maxMana", 10)))


func _active_max_mana_f() -> float:
	if controller != null and controller.sim != null and not controller.sim.rules.is_empty():
		return maxf(1.0, float(controller.sim.rules.get("maxMana", _rules_cfg().get("maxMana", 10))))
	return _configured_max_mana_f()


static func _comm_config() -> Dictionary:
	if GameData != null:
		var comm_d: Dictionary = GameData.communication()
		if not comm_d.is_empty():
			return comm_d
	return {
		"enabled": true,
		"cooldownSeconds": 2.0,
		"displaySeconds": 4.0,
		"maxPerMatch": 120,
		"reactions": [],
	}


static func _emote_texture_for_id(eid: String) -> String:
	for pair: Array in EMOTE_FILES:
		if str(pair[0]) == eid:
			return str(pair[1])
	return ""


func _try_send_comm(reaction_id: String) -> bool:
	var cfg: Dictionary = _comm_config()
	if not bool(cfg.get("enabled", true)):
		return false
	var max_per_match: int = int(cfg.get("maxPerMatch", 120))
	if max_per_match > 0 and _comm_sent_count >= max_per_match:
		show_toast("Đã đạt giới hạn biểu cảm trận này!")
		return false
	var cd_ms: int = int(round(maxf(0.0, float(cfg.get("cooldownSeconds", 2.0))) * 1000.0))
	var now_ms: int = Time.get_ticks_msec()
	if cd_ms > 0 and now_ms - _last_comm_sent_ms < cd_ms:
		show_toast("Đợi một chút trước khi gửi tiếp!")
		return false
	_comm_sent_count += 1
	_last_comm_sent_ms = now_ms
	if PvpClient != null and PvpClient.is_room_active():
		PvpClient.send_reaction(reaction_id)
	return true


static func _player_castle_level() -> int:
	if Session != null:
		return Session.get_castle_level()
	var meta_d: Dictionary = GameData.meta() if GameData != null else {}
	var lvl_cfg_var: Variant = meta_d.get("castleLevel", meta_d.get("playerLevel", {}))
	var lvl_cfg: Dictionary = lvl_cfg_var as Dictionary if lvl_cfg_var is Dictionary else {}
	var base_lv: int = int(lvl_cfg.get("baseLevel", lvl_cfg.get("base", 5)))
	var xp_per_lv: int = maxi(1, int(lvl_cfg.get("xpPerLevel", 3000)))
	var max_lv: int = maxi(1, int(lvl_cfg.get("maxLevel", 15)))
	return clampi(base_lv + int(2040 / xp_per_lv), 1, max_lv)


static func _default_ai_opponent_name() -> String:
	if GameData != null:
		return str(GameData.meta().get("aiOpponentName", "Azael · AI Cao Thủ"))
	return "Azael · AI Cao Thủ"


static func _combat_ui_cfg() -> Dictionary:
	if GameData == null:
		return {}
	if GameData.has_method("combat_ui"):
		return GameData.combat_ui()
	return GameData.presentation().get("combatUi", {}) as Dictionary


static func _juice_cfg() -> Dictionary:
	if GameData == null:
		return {}
	return GameData.presentation().get("juice", {}) as Dictionary


static func _ally_hp_color() -> Color:
	return CcSpellArt.parse_color_value(_combat_ui_cfg().get("allyHpColor", "#2563EB"), Color("#2563EB"))


static func _enemy_hp_color() -> Color:
	return CcSpellArt.parse_color_value(_combat_ui_cfg().get("enemyHpColor", "#DC2626"), Color("#DC2626"))


func _rebuild_tower_pip_styles() -> void:
	var ally_pip_c: Color = _ally_hp_color().lightened(0.18)
	var enemy_pip_c: Color = _enemy_hp_color().lightened(0.10)
	_pip_sb_ally_alive = ThemeFactory.pill(ally_pip_c, ally_pip_c.lightened(0.55))
	_pip_sb_enemy_alive = ThemeFactory.pill(enemy_pip_c, enemy_pip_c.lightened(0.55))
	_pip_sb_destroyed = ThemeFactory.pill(Color("#334155"), Color("#475569"))
	_last_tower_pip_mask = -1


func _apply_core_hp_bar_colors() -> void:
	var ally_c: Color = _ally_hp_color()
	var enemy_c: Color = _enemy_hp_color()
	if _p_core_bar != null:
		_p_core_bar.add_theme_stylebox_override("fill", ThemeFactory.pill(ally_c, ally_c.lightened(0.32)))
	if _e_core_bar != null:
		_e_core_bar.add_theme_stylebox_override("fill", ThemeFactory.pill(enemy_c, enemy_c.lightened(0.32)))
	_rebuild_tower_pip_styles()
	if controller == null or controller.sim == null:
		for pip: Panel in _p_pips:
			pip.add_theme_stylebox_override("panel", _pip_sb_ally_alive)
		for epip: Panel in _e_pips:
			epip.add_theme_stylebox_override("panel", _pip_sb_enemy_alive)


func _update_mana_bar_shader(cur_mana: float, max_mana_f: float) -> void:
	if _mana_bar_mat == null:
		return
	var ratio: float = clampf(cur_mana / maxf(1.0, max_mana_f), 0.0, 1.0)
	var cui: Dictionary = _combat_ui_cfg()
	var juice: Dictionary = _juice_cfg()
	var glow_val: float = clampf(float(cui.get("manaBarGlow", juice.get("manaBarGlow", 1.15))), 0.0, 3.0)
	var stop_flow: bool = _is_reduce_flash() or (QA != null and QA.active)
	var spd: float = 0.0 if stop_flow else (1.85 if _is_double_mana_phase else 1.0)
	_mana_bar_mat.set_shader_parameter("fill_ratio", ratio)
	_mana_bar_mat.set_shader_parameter("overdrive", 1.0 if _is_double_mana_phase else 0.0)
	_mana_bar_mat.set_shader_parameter("glow_intensity", glow_val)
	_mana_bar_mat.set_shader_parameter("flow_speed", spd)
	_mana_bar_mat.set_shader_parameter("notch_count", clampf(float(maxi(1, _mana_gems.size())), 1.0, 14.0))


static func _resolve_spell_cooldown(sim: BattleSim, spell_id: String, fallback_cd: float) -> float:
	if sim != null:
		var arena_d: Dictionary = sim.gameplay.get("arena", {}) as Dictionary
		var arena_spells: Dictionary = arena_d.get("spells", {}) as Dictionary
		var ov_v: Variant = arena_spells.get(spell_id, null)
		if ov_v is Dictionary and (ov_v as Dictionary).has("cooldown"):
			return float((ov_v as Dictionary).get("cooldown", fallback_cd))
	if GameData != null and GameData.has_method("arena_spell"):
		var gd_arena_d: Dictionary = (_gameplay_cfg().get("arena", {}) as Dictionary).get("spells", {}) as Dictionary
		var gd_ov: Variant = gd_arena_d.get(spell_id, null)
		if gd_ov is Dictionary and (gd_ov as Dictionary).has("cooldown"):
			return float((gd_ov as Dictionary).get("cooldown", fallback_cd))
	if sim != null:
		var base_spells: Dictionary = sim.gameplay.get("spells", {}) as Dictionary
		var sp_v: Variant = base_spells.get(spell_id, null)
		if sp_v is Dictionary and (sp_v as Dictionary).has("cooldown"):
			return float((sp_v as Dictionary).get("cooldown", fallback_cd))
	if GameData != null and GameData.has_method("arena_spell"):
		var gd_sp: Dictionary = GameData.arena_spell(spell_id)
		if gd_sp.has("cooldown"):
			return float(gd_sp.get("cooldown", fallback_cd))
	return fallback_cd


static func _core_danger_hp_ratio() -> float:
	if GameData == null:
		return 0.35
	var juice: Dictionary = _juice_cfg()
	if juice.has("coreDangerHpRatio"):
		return clampf(float(juice.get("coreDangerHpRatio", 0.35)), 0.05, 0.85)
	var cui: Dictionary = _combat_ui_cfg()
	if cui.has("coreDangerHpRatio"):
		return clampf(float(cui.get("coreDangerHpRatio", 0.35)), 0.05, 0.85)
	return 0.35


static func _touch_scale() -> float:
	return clampf(float(_combat_ui_cfg().get("mobileTouchScale", 1.0)), 0.85, 1.35)


static func _min_touch_px(base_px: float = 44.0) -> float:
	var ts: float = _touch_scale()
	return maxf(maxf(44.0, roundf(44.0 * ts)), maxf(base_px, roundf(base_px * ts)))


func _apply_touch_ergonomics() -> void:
	var ts: float = _touch_scale()
	var th: float = _min_touch_px(44.0)
	if _dps_btn != null:
		_dps_btn.custom_minimum_size = Vector2(maxf(72.0, roundf(72.0 * ts)), th)
	if _sandbox_toggle_btn != null:
		_sandbox_toggle_btn.custom_minimum_size = Vector2(maxf(104.0, roundf(104.0 * ts)), th)
	if _speed_btn != null:
		_speed_btn.custom_minimum_size = Vector2(maxf(60.0, roundf(60.0 * ts)), th)
	if _x2_countdown_wrap != null:
		_x2_countdown_wrap.offset_top = maxf(54.0, th + 8.0)
		_x2_countdown_wrap.offset_bottom = _x2_countdown_wrap.offset_top + 22.0
	if _dps_drawer != null:
		var dps_top: float = maxf(108.0, 64.0 + th)
		_dps_drawer.offset_left = 4.0
		_dps_drawer.offset_top = dps_top
		_dps_drawer.offset_right = 260.0
		_dps_drawer.offset_bottom = dps_top + 250.0
	if _dps_close_btn != null:
		_dps_close_btn.custom_minimum_size = Vector2(th, th)
	if _emote_drawer != null:
		_emote_drawer.position = Vector2(8.0, maxf(108.0, 64.0 + th))
	if _tut_skip_btn != null:
		_tut_skip_btn.custom_minimum_size = Vector2(maxf(84.0, roundf(84.0 * ts)), th)
	if _replay_bar != null:
		var rb_h: float = maxf(54.0, th + 10.0)
		_replay_bar.custom_minimum_size = Vector2(minf(636.0, maxf(540.0, roundf(560.0 * ts))), rb_h)
		if _replay_wrap != null:
			_replay_wrap.offset_bottom = -180.0
			_replay_wrap.offset_top = -180.0 - rb_h
	if _replay_play_btn != null:
		_replay_play_btn.custom_minimum_size = Vector2(maxf(46.0, roundf(46.0 * ts)), th)
	for sb: CcBevelButton in _replay_spd_btns:
		if sb != null:
			sb.custom_minimum_size = Vector2(maxf(48.0, roundf(48.0 * ts)), th)
	if _replay_exit_btn != null:
		_replay_exit_btn.custom_minimum_size = Vector2(maxf(104.0, roundf(104.0 * ts)), th)
	if _cam_btn != null:
		_cam_btn.custom_minimum_size = Vector2(maxf(54.0, roundf(54.0 * ts)), _min_touch_px(44.0))
		_cam_btn.queue_redraw()
	if _chat_btn != null:
		_chat_btn.custom_minimum_size = Vector2(maxf(56.0, roundf(56.0 * ts)), _min_touch_px(56.0))
		_chat_btn.queue_redraw()
	if _pause_btn != null:
		_pause_btn.custom_minimum_size = Vector2(maxf(54.0, roundf(54.0 * ts)), _min_touch_px(56.0))
		_pause_btn.queue_redraw()
	if _pulse_btn != null:
		_pulse_btn.custom_minimum_size = Vector2(maxf(74.0, roundf(74.0 * ts)), _min_touch_px(84.0))
		_pulse_btn.queue_redraw()
	for i: int in range(_pause_btns.size()):
		var p_btn: CcBevelButton = _pause_btns[i]
		if p_btn != null:
			p_btn.custom_minimum_size = Vector2(280.0, _min_touch_px(54.0 if i == 0 else 52.0))
	if _end_ok_btn != null:
		_end_ok_btn.custom_minimum_size = Vector2(220.0, _min_touch_px(74.0))


func get_hand_top_y() -> float:
	if _bottom_bar != null and is_instance_valid(_bottom_bar) and _bottom_bar.size.y > 1.0:
		return _bottom_bar.get_global_rect().position.y
	var vp_h: float = get_viewport_rect().size.y
	return (vp_h - 184.0) if vp_h > 1.0 else 536.0


func set_drag_cancel_state(is_dragging: bool, in_cancel_zone: bool, is_spell: bool = false) -> void:
	if _cancel_zone_banner == null or not is_instance_valid(_cancel_zone_banner):
		return
	var enabled: bool = bool(_combat_ui_cfg().get("cancelZoneEnabled", true))
	if not is_dragging or not enabled:
		_cancel_zone_banner.visible = false
		return
	_cancel_in_zone = in_cancel_zone
	_cancel_is_spell = is_spell
	if _cancel_zone_lbl != null:
		if in_cancel_zone:
			_cancel_zone_lbl.text = "✕ THẢ TAY ĐỂ HỦY CHIÊU"
			_cancel_zone_lbl.add_theme_font_size_override("font_size", 15)
			_cancel_zone_lbl.add_theme_color_override("font_color", Color("#FEF9C3"))
		else:
			_cancel_zone_lbl.text = "↩ KÉO VỀ KHAY BÀI ĐỂ HỦY"
			_cancel_zone_lbl.add_theme_font_size_override("font_size", 14)
			_cancel_zone_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
	_cancel_zone_banner.visible = true
	_cancel_zone_banner.queue_redraw()


func _draw_cancel_zone_banner() -> void:
	if _cancel_zone_banner == null:
		return
	var s: Vector2 = _cancel_zone_banner.size
	if s.x <= 8.0 or s.y <= 8.0:
		return
	var r: Rect2 = Rect2(Vector2(2.0, 2.0), s - Vector2(4.0, 4.0))
	var outer_pts: PackedVector2Array = CcDraw.chamfer_poly(r, 9.0)
	if _cancel_in_zone:
		var glow_pts: PackedVector2Array = CcDraw.chamfer_poly(r.grow(2.5), 10.5)
		_cancel_zone_banner.draw_colored_polygon(glow_pts, Color(0.96, 0.20, 0.24, 0.34))
		CcDraw.draw_beveled_octagon(
			_cancel_zone_banner,
			r,
			9.0,
			Color("#DC2626"),
			Color("#FCA5A5"),
			Color("#7F1D1D"),
			Color("#FACC15"),
			2.6,
		)
		CcDraw.draw_rivet(_cancel_zone_banner, Vector2(r.position.x + 14.0, r.get_center().y), 2.5, true)
		CcDraw.draw_rivet(_cancel_zone_banner, Vector2(r.end.x - 14.0, r.get_center().y), 2.5, true)
	else:
		_cancel_zone_banner.draw_colored_polygon(CcDraw.shift_poly(outer_pts, Vector2(0.0, 2.5)), Color(0.0, 0.0, 0.0, 0.54))
		CcDraw.draw_grad_poly(_cancel_zone_banner, outer_pts, Color("#D97706"), Color("#78350F"))
		var inner_r: Rect2 = r.grow(-2.4)
		var inner_pts: PackedVector2Array = CcDraw.chamfer_poly(inner_r, 7.2)
		CcDraw.draw_grad_poly(_cancel_zone_banner, inner_pts, Color(0.13, 0.11, 0.20, 0.94), Color(0.06, 0.05, 0.10, 0.96))
		_cancel_zone_banner.draw_polyline(CcDraw.close_polyline(inner_pts), Color(0.99, 0.88, 0.45, 0.34), 1.1, true)
		_cancel_zone_banner.draw_polyline(CcDraw.close_polyline(outer_pts), Color("#09070F"), 1.6, true)
		CcDraw.draw_rivet(_cancel_zone_banner, Vector2(r.position.x + 13.0, r.get_center().y), 2.1, true)
		CcDraw.draw_rivet(_cancel_zone_banner, Vector2(r.end.x - 13.0, r.get_center().y), 2.1, true)


func show_battle_card_preview(cid: String) -> void:
	if cid == "" or _card_tooltip == null or not is_instance_valid(_card_tooltip):
		return
	if controller != null and controller.sim != null and controller.sim.phase != "playing":
		return
	if (_pause_overlay != null and _pause_overlay.visible) or (_end_overlay != null and _end_overlay.visible):
		return
	set_drag_cancel_state(false, false, false)
	var live_deck: Array[String] = []
	var nav_ids: Array[String] = []
	if controller != null and controller.sim != null:
		if not controller.sim.hands.is_empty():
			for c_var: Variant in (controller.sim.hands[0] as Array):
				if c_var is Dictionary:
					var h_cid: String = str((c_var as Dictionary).get("id", ""))
					if h_cid != "" and not nav_ids.has(h_cid):
						nav_ids.append(h_cid)
		var meta_var: Variant = controller.get("_match_meta")
		var deck_arr: Array = []
		if meta_var is Dictionary and (meta_var as Dictionary).get("playerDeck", null) is Array:
			deck_arr = (meta_var as Dictionary)["playerDeck"] as Array
		elif Session != null:
			deck_arr = Session.get_deck()
		for d_var: Variant in deck_arr:
			var d_cid: String = str(d_var)
			if d_cid != "":
				live_deck.append(d_cid)
				if not nav_ids.has(d_cid):
					nav_ids.append(d_cid)
	if not nav_ids.has(cid):
		nav_ids.append(cid)
	_card_tooltip.allow_forge = false
	_card_tooltip.z_index = 96
	_card_tooltip.show_for(cid, live_deck, nav_ids)


func is_modal_blocking_drag() -> bool:
	return (
		(_card_tooltip != null and _card_tooltip.visible)
		or (_pause_overlay != null and _pause_overlay.visible)
		or (_end_overlay != null and _end_overlay.visible)
	)


static func _double_mana_start_sec() -> float:
	if GameData == null:
		return 120.0
	var gp: Dictionary = _gameplay_cfg()
	var arena_cfg: Dictionary = gp.get("arena", {}) as Dictionary
	var pacing: Dictionary = arena_cfg.get("pacing", {}) as Dictionary
	var phases_var: Variant = pacing.get("phases", [])
	var phases: Array = phases_var as Array if phases_var is Array else []
	for ph_v: Variant in phases:
		if ph_v is Dictionary:
			var ph: Dictionary = ph_v as Dictionary
			if str(ph.get("id", "")) == "double":
				return float(ph.get("fromSec", 120.0))
	var fallback_sec: float = 120.0
	var found_fast: bool = false
	for ph_v: Variant in phases:
		if ph_v is Dictionary:
			var ph: Dictionary = ph_v as Dictionary
			if float(ph.get("manaPerSecond", 0.0)) >= 1.8:
				fallback_sec = float(ph.get("fromSec", 120.0))
				found_fast = true
	return fallback_sec if found_fast else 120.0


static func _tutorial_cfg() -> Dictionary:
	if GameData == null:
		return {}
	var tut_var: Variant = GameData.meta().get("tutorial", {})
	return tut_var as Dictionary if tut_var is Dictionary else {}


static func _is_tutorial_enabled() -> bool:
	return bool(_tutorial_cfg().get("enabled", true))


static func _match_rp_delta(won: bool) -> String:
	var mr: Dictionary = (GameData.meta().get("matchRewards", {}) as Dictionary) if GameData != null else {}
	var win_r: Dictionary = mr.get("win", {}) as Dictionary
	var loss_r: Dictionary = mr.get("loss", {}) as Dictionary
	if won:
		return "+%d" % int(win_r.get("rankPoints", 28))
	return "-%d" % int(loss_r.get("rankPoints", 16))
