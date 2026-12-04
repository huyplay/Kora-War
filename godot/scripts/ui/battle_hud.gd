class_name BattleHud
extends Control
## Responsive Vietnamese mobile HUD for 3D Arena Battle.

const ICON_SETTINGS := "res://assets/ui/icons/settings.svg"
const ICON_MANA := "res://assets/ui/icons/mana.svg"

var controller: BattleController
var card_drag: CardDrag
var camera_rig: CameraRig

var _safe_margin: MarginContainer
var _ghost_layer: Control
var _top_bar: HBoxContainer
var _bottom_bar: HBoxContainer
var _hand_box: HBoxContainer
var _synergy_box: VBoxContainer

var _p_core_bar: ProgressBar
var _p_core_lbl: Label
var _e_core_bar: ProgressBar
var _e_core_lbl: Label
var _p_pips: Array[Panel] = []
var _e_pips: Array[Panel] = []
var _timer_lbl: Label
var _speed_btn: Button
var _pause_btn: Button

var _next_card: CardView
var _mana_num_lbl: Label
var _mana_segs: Array[ProgressBar] = []
var _hand_cards: Array[CardView] = []
var _pulse_btn: Button
var _pulse_bar: ProgressBar

var _toast_lbl: Label
var _toast_tw: Tween
var _pause_overlay: ColorRect
var _end_overlay: ColorRect
var _end_banner_lbl: Label
var _end_btns: HBoxContainer

var _last_whole_mana: int = 0
var _last_syn_ms: int = -1000
var _hand_signature: String = ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = ThemeFactory.build()
	_build_ui()
	_apply_safe_area()
	var vp: Viewport = get_viewport()
	if vp != null and not vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.connect(_apply_safe_area)


func bind(p_ctrl: BattleController, p_drag: CardDrag, p_cam: CameraRig, p_arena: ArenaBuilder) -> void:
	controller = p_ctrl
	card_drag = p_drag
	camera_rig = p_cam

	if card_drag != null:
		card_drag.bind(controller, camera_rig, p_arena, _bottom_bar, _ghost_layer, show_toast, _pulse_btn)
		card_drag.register_hand_cards(_hand_cards)

	if not controller.state_changed.is_connected(_on_state_changed):
		controller.state_changed.connect(_on_state_changed)
	if not controller.hand_changed.is_connected(_refresh_hand):
		controller.hand_changed.connect(_refresh_hand)
	if not controller.match_ended.is_connected(_on_match_ended):
		controller.match_ended.connect(_on_match_ended)
	if not controller.toast.is_connected(show_toast):
		controller.toast.connect(show_toast)

	_refresh_hand()
	_on_state_changed()


func _build_ui() -> void:
	_safe_margin = MarginContainer.new()
	_safe_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_margin)

	var root_ctrl: Control = Control.new()
	root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_margin.add_child(root_ctrl)

	_build_top_bar(root_ctrl)
	_build_synergy_column(root_ctrl)
	_build_bottom_bar(root_ctrl)
	_build_toast(root_ctrl)

	_ghost_layer = Control.new()
	_ghost_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ghost_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ghost_layer)

	_build_pause_overlay()
	_build_end_overlay()


func _build_top_bar(parent: Control) -> void:
	_top_bar = HBoxContainer.new()
	_top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top_bar.offset_bottom = 78.0
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_theme_constant_override("separation", 12)
	parent.add_child(_top_bar)

	# Left Player panel
	var p_panel: PanelContainer = PanelContainer.new()
	p_panel.custom_minimum_size = Vector2(280.0, 70.0)
	_top_bar.add_child(p_panel)
	var p_vbox: VBoxContainer = VBoxContainer.new()
	p_vbox.add_theme_constant_override("separation", 4)
	p_panel.add_child(p_vbox)

	var p_head: HBoxContainer = HBoxContainer.new()
	p_head.add_theme_constant_override("separation", 8)
	p_vbox.add_child(p_head)
	var p_tag: Label = Label.new()
	p_tag.text = "TA"
	p_tag.add_theme_color_override("font_color", Color("#38BDF8"))
	if ThemeFactory.font_bold() != null:
		p_tag.add_theme_font_override("font", ThemeFactory.font_bold())
	p_head.add_child(p_tag)

	_p_core_bar = ProgressBar.new()
	_p_core_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_p_core_bar.custom_minimum_size = Vector2(150.0, 22.0)
	_p_core_bar.show_percentage = false
	_p_core_bar.add_theme_stylebox_override("fill", ThemeFactory.pill(Color("#0284C7"), Color("#38BDF8")))
	p_head.add_child(_p_core_bar)

	_p_core_lbl = Label.new()
	_p_core_lbl.text = "1500"
	_p_core_lbl.add_theme_font_size_override("font_size", 15)
	p_head.add_child(_p_core_lbl)

	var p_pip_row: HBoxContainer = HBoxContainer.new()
	p_pip_row.add_theme_constant_override("separation", 6)
	p_vbox.add_child(p_pip_row)
	var p_tower_lbl: Label = Label.new()
	p_tower_lbl.text = "Trụ:"
	p_tower_lbl.add_theme_font_size_override("font_size", 13)
	p_pip_row.add_child(p_tower_lbl)
	for i: int in range(3):
		var pip: Panel = Panel.new()
		pip.custom_minimum_size = Vector2(36.0, 10.0)
		pip.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#38BDF8"), Color("#E0F2FE")))
		p_pip_row.add_child(pip)
		_p_pips.append(pip)

	var sp_l: Control = Control.new()
	sp_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(sp_l)

	# Center Timer + Controls
	var center_box: VBoxContainer = VBoxContainer.new()
	center_box.alignment = BoxContainer.ALIGNMENT_CENTER
	center_box.add_theme_constant_override("separation", 4)
	_top_bar.add_child(center_box)

	var timer_panel: PanelContainer = PanelContainer.new()
	timer_panel.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#0F172AE0"), Color("#D4AF37")))
	center_box.add_child(timer_panel)
	_timer_lbl = Label.new()
	_timer_lbl.text = "03:00"
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if ThemeFactory.font_bold() != null:
		_timer_lbl.add_theme_font_override("font", ThemeFactory.font_bold())
	timer_panel.add_child(_timer_lbl)

	var ctrl_row: HBoxContainer = HBoxContainer.new()
	ctrl_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ctrl_row.add_theme_constant_override("separation", 8)
	center_box.add_child(ctrl_row)

	_speed_btn = Button.new()
	_speed_btn.text = "1×"
	_speed_btn.custom_minimum_size = Vector2(88.0, 36.0)
	_speed_btn.pressed.connect(_on_toggle_speed)
	ctrl_row.add_child(_speed_btn)

	_pause_btn = Button.new()
	_pause_btn.text = "TẠM DỪNG"
	_pause_btn.custom_minimum_size = Vector2(124.0, 36.0)
	if ResourceLoader.exists(ICON_SETTINGS):
		_pause_btn.icon = load(ICON_SETTINGS) as Texture2D
		_pause_btn.expand_icon = true
	_pause_btn.pressed.connect(_on_pause_pressed)
	ctrl_row.add_child(_pause_btn)

	var sp_r: Control = Control.new()
	sp_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(sp_r)

	# Right Enemy panel
	var e_panel: PanelContainer = PanelContainer.new()
	e_panel.custom_minimum_size = Vector2(280.0, 70.0)
	_top_bar.add_child(e_panel)
	var e_vbox: VBoxContainer = VBoxContainer.new()
	e_vbox.add_theme_constant_override("separation", 4)
	e_panel.add_child(e_vbox)

	var e_head: HBoxContainer = HBoxContainer.new()
	e_head.add_theme_constant_override("separation", 8)
	e_vbox.add_child(e_head)
	_e_core_lbl = Label.new()
	_e_core_lbl.text = "1500"
	_e_core_lbl.add_theme_font_size_override("font_size", 15)
	e_head.add_child(_e_core_lbl)

	_e_core_bar = ProgressBar.new()
	_e_core_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_e_core_bar.custom_minimum_size = Vector2(150.0, 22.0)
	_e_core_bar.show_percentage = false
	_e_core_bar.add_theme_stylebox_override("fill", ThemeFactory.pill(Color("#E11D48"), Color("#FB7185")))
	e_head.add_child(_e_core_bar)

	var e_tag: Label = Label.new()
	e_tag.text = "ĐỊCH"
	e_tag.add_theme_color_override("font_color", Color("#FB7185"))
	if ThemeFactory.font_bold() != null:
		e_tag.add_theme_font_override("font", ThemeFactory.font_bold())
	e_head.add_child(e_tag)

	var e_pip_row: HBoxContainer = HBoxContainer.new()
	e_pip_row.alignment = BoxContainer.ALIGNMENT_END
	e_pip_row.add_theme_constant_override("separation", 6)
	e_vbox.add_child(e_pip_row)
	for i: int in range(3):
		var epip: Panel = Panel.new()
		epip.custom_minimum_size = Vector2(36.0, 10.0)
		epip.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#FB7185"), Color("#FFE4E6")))
		e_pip_row.add_child(epip)
		_e_pips.append(epip)
	var e_tower_lbl: Label = Label.new()
	e_tower_lbl.text = ":Trụ"
	e_tower_lbl.add_theme_font_size_override("font_size", 13)
	e_pip_row.add_child(e_tower_lbl)


func _build_synergy_column(parent: Control) -> void:
	_synergy_box = VBoxContainer.new()
	_synergy_box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_synergy_box.offset_top = 92.0
	_synergy_box.offset_right = 220.0
	_synergy_box.offset_bottom = 500.0
	_synergy_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_synergy_box.add_theme_constant_override("separation", 6)
	parent.add_child(_synergy_box)


func _build_bottom_bar(parent: Control) -> void:
	_bottom_bar = HBoxContainer.new()
	_bottom_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom_bar.offset_top = -164.0
	_bottom_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_bottom_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_bar.add_theme_constant_override("separation", 10)
	parent.add_child(_bottom_bar)

	# Left column: Next Card + Mana Segments
	var left_panel: PanelContainer = PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(182.0, 152.0)
	_bottom_bar.add_child(left_panel)

	var left_vbox: VBoxContainer = VBoxContainer.new()
	left_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	left_vbox.add_theme_constant_override("separation", 8)
	left_panel.add_child(left_vbox)

	var top_info: HBoxContainer = HBoxContainer.new()
	top_info.alignment = BoxContainer.ALIGNMENT_CENTER
	top_info.add_theme_constant_override("separation", 8)
	left_vbox.add_child(top_info)

	var next_col: VBoxContainer = VBoxContainer.new()
	next_col.alignment = BoxContainer.ALIGNMENT_CENTER
	next_col.add_theme_constant_override("separation", 2)
	top_info.add_child(next_col)
	var next_lbl: Label = Label.new()
	next_lbl.text = "TIẾP"
	next_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	next_lbl.add_theme_font_size_override("font_size", 12)
	next_col.add_child(next_lbl)
	_next_card = CardView.new()
	next_col.add_child(_next_card)

	var mana_col: VBoxContainer = VBoxContainer.new()
	mana_col.alignment = BoxContainer.ALIGNMENT_CENTER
	top_info.add_child(mana_col)
	var mana_title: Label = Label.new()
	mana_title.text = "NĂNG LƯỢNG"
	mana_title.add_theme_font_size_override("font_size", 11)
	mana_title.add_theme_color_override("font_color", Color("#7DD3FC"))
	mana_col.add_child(mana_title)
	_mana_num_lbl = Label.new()
	_mana_num_lbl.text = "4"
	_mana_num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mana_num_lbl.add_theme_font_size_override("font_size", 34)
	_mana_num_lbl.add_theme_color_override("font_color", Color("#38BDF8"))
	if ThemeFactory.font_bold() != null:
		_mana_num_lbl.add_theme_font_override("font", ThemeFactory.font_bold())
	mana_col.add_child(_mana_num_lbl)

	var seg_row: HBoxContainer = HBoxContainer.new()
	seg_row.alignment = BoxContainer.ALIGNMENT_CENTER
	seg_row.add_theme_constant_override("separation", 2)
	left_vbox.add_child(seg_row)
	for i: int in range(10):
		var seg: ProgressBar = ProgressBar.new()
		seg.custom_minimum_size = Vector2(14.0, 14.0)
		seg.max_value = 1.0
		seg.value = 0.0
		seg.show_percentage = false
		seg_row.add_child(seg)
		_mana_segs.append(seg)

	# Hand 6 CardViews
	_hand_box = HBoxContainer.new()
	_hand_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hand_box.add_theme_constant_override("separation", 8)
	_bottom_bar.add_child(_hand_box)
	for i: int in range(6):
		var cv: CardView = CardView.new()
		cv.visible = false
		_hand_box.add_child(cv)
		_hand_cards.append(cv)

	# Far-right Resonance Pulse Button
	var pulse_wrap: VBoxContainer = VBoxContainer.new()
	pulse_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	pulse_wrap.add_theme_constant_override("separation", 4)
	_bottom_bar.add_child(pulse_wrap)

	_pulse_btn = Button.new()
	_pulse_btn.text = "CỘNG\nHƯỞNG"
	_pulse_btn.custom_minimum_size = Vector2(96.0, 96.0)
	_pulse_btn.add_theme_font_size_override("font_size", 14)
	_pulse_btn.pressed.connect(_on_pulse_pressed)
	pulse_wrap.add_child(_pulse_btn)

	_pulse_bar = ProgressBar.new()
	_pulse_bar.custom_minimum_size = Vector2(96.0, 14.0)
	_pulse_bar.max_value = 100.0
	_pulse_bar.show_percentage = false
	pulse_wrap.add_child(_pulse_bar)


func _build_toast(parent: Control) -> void:
	_toast_lbl = Label.new()
	_toast_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_lbl.offset_top = 90.0
	_toast_lbl.offset_left = -260.0
	_toast_lbl.offset_right = 260.0
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.modulate.a = 0.0
	_toast_lbl.add_theme_color_override("font_color", Color("#FACC15"))
	_toast_lbl.add_theme_font_size_override("font_size", 22)
	parent.add_child(_toast_lbl)


func _build_pause_overlay() -> void:
	_pause_overlay = ColorRect.new()
	_pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.color = Color(0.02, 0.04, 0.08, 0.72)
	_pause_overlay.visible = false
	add_child(_pause_overlay)

	var cc: CenterContainer = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(cc)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(400.0, 280.0)
	cc.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 16)
	panel.add_child(vb)

	var title: Label = Label.new()
	title.text = "TẠM DỪNG TRẬN ĐẤU"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	vb.add_child(title)

	var resume_btn: Button = Button.new()
	resume_btn.text = "TIẾP TỤC"
	resume_btn.custom_minimum_size = Vector2(260.0, 56.0)
	resume_btn.pressed.connect(func() -> void: _set_paused(false))
	vb.add_child(resume_btn)

	var settings_btn: Button = Button.new()
	settings_btn.text = "CÀI ĐẶT"
	settings_btn.custom_minimum_size = Vector2(260.0, 56.0)
	settings_btn.pressed.connect(func() -> void:
		if Router != null:
			Router.push_overlay(str(Router.SCENES["settings"]))
	)
	vb.add_child(settings_btn)

	var restart_btn: Button = Button.new()
	restart_btn.text = "CHƠI LẠI"
	restart_btn.custom_minimum_size = Vector2(260.0, 56.0)
	restart_btn.pressed.connect(_on_restart_pressed)
	vb.add_child(restart_btn)

	var surrender_btn: Button = Button.new()
	surrender_btn.text = "ĐẦU HÀNG"
	surrender_btn.custom_minimum_size = Vector2(260.0, 56.0)
	surrender_btn.pressed.connect(_on_surrender_pressed)
	vb.add_child(surrender_btn)


func _build_end_overlay() -> void:
	_end_overlay = ColorRect.new()
	_end_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end_overlay.color = Color(0.02, 0.04, 0.08, 0.68)
	_end_overlay.visible = false
	add_child(_end_overlay)

	var cc: CenterContainer = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end_overlay.add_child(cc)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 24)
	cc.add_child(vb)

	_end_banner_lbl = Label.new()
	_end_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_banner_lbl.add_theme_font_size_override("font_size", 56)
	if ThemeFactory.font_bold() != null:
		_end_banner_lbl.add_theme_font_override("font", ThemeFactory.font_bold())
	vb.add_child(_end_banner_lbl)

	_end_btns = HBoxContainer.new()
	_end_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	_end_btns.add_theme_constant_override("separation", 18)
	_end_btns.visible = false
	vb.add_child(_end_btns)

	var replay_btn: Button = Button.new()
	replay_btn.text = "ĐẤU LẠI"
	replay_btn.custom_minimum_size = Vector2(180.0, 60.0)
	replay_btn.pressed.connect(_on_replay_new_seed)
	_end_btns.add_child(replay_btn)

	var lobby_btn: Button = Button.new()
	lobby_btn.text = "VỀ SẢNH"
	lobby_btn.custom_minimum_size = Vector2(180.0, 60.0)
	lobby_btn.pressed.connect(func() -> void:
		if Router != null and ResourceLoader.exists(str(Router.SCENES.get("lobby", ""))):
			Router.go("lobby")
		else:
			_on_replay_new_seed()
	)
	_end_btns.add_child(lobby_btn)


func _on_state_changed() -> void:
	if controller == null or controller.sim == null:
		return
	var sim: BattleSim = controller.sim

	# Core HP & Tower pips
	_p_core_bar.max_value = sim.max_core
	_p_core_bar.value = sim.cores[0]
	_p_core_lbl.text = str(int(ceil(sim.cores[0])))
	_e_core_bar.max_value = sim.max_core
	_e_core_bar.value = sim.cores[1]
	_e_core_lbl.text = str(int(ceil(sim.cores[1])))

	for t: Dictionary in sim.towers:
		var t_side: int = int(t.get("side", 0))
		var t_lane: int = int(t.get("lane", 0))
		var alive: bool = float(t.get("hp", 0.0)) > 0.0
		var pips: Array[Panel] = _p_pips if t_side == 0 else _e_pips
		if t_lane >= 0 and t_lane < pips.size():
			var act_col: Color = Color("#38BDF8") if t_side == 0 else Color("#FB7185")
			pips[t_lane].add_theme_stylebox_override(
				"panel",
				ThemeFactory.pill(act_col if alive else Color("#334155"), Color("#E2E8F0") if alive else Color("#475569")),
			)

	# Timer
	var overtime_at: float = float(sim.rules.get("overtimeAt", 180.0))
	if sim.time < overtime_at:
		var rem: int = maxi(0, int(ceil(overtime_at - sim.time)))
		_timer_lbl.text = "%02d:%02d" % [rem / 60, rem % 60]
		_timer_lbl.add_theme_color_override("font_color", Color("#F8FAFC"))
	else:
		var ot: int = int(sim.time - overtime_at)
		_timer_lbl.text = "ĐỘT TỬ +%ds" % ot
		_timer_lbl.add_theme_color_override("font_color", Color("#FB7185"))

	# Mana
	var cur_mana: float = sim.mana[0]
	var whole: int = int(floor(cur_mana))
	if whole > _last_whole_mana:
		_last_whole_mana = whole
		_mana_num_lbl.scale = Vector2(1.25, 1.25)
		var tw: Tween = create_tween()
		tw.tween_property(_mana_num_lbl, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)
	elif whole < _last_whole_mana:
		_last_whole_mana = whole
	_mana_num_lbl.text = str(whole)

	for i: int in range(_mana_segs.size()):
		var fill_amt: float = clampf(cur_mana - float(i), 0.0, 1.0)
		_mana_segs[i].value = fill_amt

	# Hand affordability & cooldown
	var cd_map: Dictionary = sim.cooldowns[0]
	var total_cd_ref: float = float(sim.rules.get("cardCooldown", 1.8))
	for cv: CardView in _hand_cards:
		if not cv.visible:
			continue
		cv.set_affordable(cur_mana + 1e-8 >= float(cv.cost))
		var cd_end: float = float(cd_map.get(cv.card_id, 0.0))
		if cd_end > sim.time:
			var sp_cd: float = float((sim.gameplay.get("spells", {}) as Dictionary).get(cv.card_id, {}).get("cooldown", total_cd_ref)) if cv.is_spell else total_cd_ref
			cv.set_cooldown(clampf((cd_end - sim.time) / maxf(0.1, sp_cd), 0.0, 1.0))
		else:
			cv.set_cooldown(0.0)

	# Resonance Pulse
	var r_cap: float = float((sim.gameplay.get("resonance", {}) as Dictionary).get("cap", 100.0))
	var r_val: float = sim.resonance[0]
	_pulse_bar.max_value = r_cap
	_pulse_bar.value = r_val
	var ready_pulse: bool = r_val >= r_cap
	_pulse_btn.modulate = Color("#FACC15") if ready_pulse else Color(0.8, 0.85, 0.92, 0.9)

	# Refresh hand automatically if simulation consumed/redrew cards
	_check_hand_sync()

	# Synergy badges throttled to <= 4 Hz
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_syn_ms >= 250:
		_last_syn_ms = now_ms
		_refresh_synergies()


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
	var sig: String = ""
	for i: int in range(_hand_cards.size()):
		if i < hand.size():
			var c: Dictionary = hand[i] as Dictionary
			var cid: String = str(c.get("id", ""))
			var cuid: int = int(c.get("uid", -1))
			_hand_cards[i].visible = true
			_hand_cards[i].setup(cid, cuid, false)
			sig += "%s:%s," % [cid, str(cuid)]
		else:
			_hand_cards[i].visible = false
	_hand_signature = sig

	if not controller.sim.draw_decks.is_empty():
		var dd: DrawDeck = controller.sim.draw_decks[0]
		if not dd.pile.is_empty():
			_next_card.visible = true
			_next_card.setup(dd.pile[0], -1, true)
		else:
			_next_card.visible = false


func _refresh_synergies() -> void:
	for ch: Node in _synergy_box.get_children():
		ch.queue_free()
	if controller == null or controller.sim == null:
		return
	var active: Array[Dictionary] = SynergySystem.active_arena_tiers(controller.sim, 0)
	var tiers_map: Dictionary = controller.sim.arena.get("tiers", {}) as Dictionary
	for item: Dictionary in active:
		var tid: String = str(item["id"])
		var cnt: int = int(item["count"])
		var req: int = int(item["required"])
		var tier: int = int(item["tier"])
		var is_orig: bool = GameData.traits_origins.has(tid)
		var meta: Dictionary = (GameData.traits_origins.get(tid, {}) if is_orig else GameData.traits_roles.get(tid, {})) as Dictionary
		var t_name: String = str(meta.get("name", tid))
		var t_col: Color = Color(str(meta.get("color", "#CBD5E1")))
		var t_list: Array = tiers_map.get(tid, []) as Array
		var next_req: int = req
		if tier < t_list.size():
			next_req = int((t_list[tier] as Dictionary).get("required", req))

		var pill_panel: PanelContainer = PanelContainer.new()
		pill_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill_panel.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#0F172AE6"), t_col))
		_synergy_box.add_child(pill_panel)

		var lbl: Label = Label.new()
		lbl.text = "%s %d/%d (%d★)" % [t_name, cnt, next_req, tier]
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", t_col)
		pill_panel.add_child(lbl)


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


func _on_pause_pressed() -> void:
	_set_paused(true)


func _set_paused(p: bool) -> void:
	_pause_overlay.visible = p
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
		show_toast(err)


func _on_match_ended(win_side: int) -> void:
	_end_overlay.visible = true
	_end_banner_lbl.text = "CHIẾN THẮNG!" if win_side == 0 else "THẤT BẠI"
	_end_banner_lbl.add_theme_color_override("font_color", Color("#FACC15") if win_side == 0 else Color("#FB7185"))
	_end_banner_lbl.scale = Vector2(0.3, 0.3)
	var tw: Tween = create_tween()
	tw.tween_property(_end_banner_lbl, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(2.5, true, false, true).timeout
	if not is_inside_tree():
		return
	if Router != null and ResourceLoader.exists(str(Router.SCENES.get("result", ""))):
		Router.go("result")
	else:
		_end_btns.visible = true


func _apply_safe_area() -> void:
	var pad_l: int = 16
	var pad_t: int = 12
	var pad_r: int = 16
	var pad_b: int = 12
	if OS.has_feature("mobile"):
		var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
		var win: Rect2 = Rect2(Rect2i(DisplayServer.window_get_position(), DisplayServer.window_get_size()))
		var inner: Rect2 = safe.intersection(win)
		if win.size.x > 0.0 and win.size.y > 0.0:
			var to_ui: Vector2 = get_viewport_rect().size / win.size
			pad_l += int(maxf(0.0, inner.position.x - win.position.x) * to_ui.x)
			pad_t += int(maxf(0.0, inner.position.y - win.position.y) * to_ui.y)
			pad_r += int(maxf(0.0, win.end.x - inner.end.x) * to_ui.x)
			pad_b += int(maxf(0.0, win.end.y - inner.end.y) * to_ui.y)
	_safe_margin.add_theme_constant_override("margin_left", pad_l)
	_safe_margin.add_theme_constant_override("margin_top", pad_t)
	_safe_margin.add_theme_constant_override("margin_right", pad_r)
	_safe_margin.add_theme_constant_override("margin_bottom", pad_b)

