extends Node3D
## UI-baseline Opening-Hand Mulligan over dimmed 3D Castle Arena with Side Pillars,
## Gold Ribbon Header, Castle Crush Rarity Cards, and Octagonal Emerald CTA.

const HDRI_PATH := "res://assets/hdri/sky_1k.hdr"

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var cam: Camera3D = $Camera3D
@onready var arena: ArenaBuilder = $Arena
@onready var root_ui: Control = $UILayer/RootUI

var selected_uids: Array[int] = []
var _sim: BattleSim
var _time_left: float = 15.0
var _confirmed: bool = false
var _max_swap: int = 2

var _card_views: Array[CardView] = []
var _timer_lbl: Label
var _confirm_btn: CcBevelButton
var _toast_lbl: Label
var _toast_tw: Tween


func _ready() -> void:
	_setup_env()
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


func _process(delta: float) -> void:
	if _confirmed or (QA != null and QA.active):
		return
	_time_left -= delta
	if _timer_lbl != null:
		_timer_lbl.text = "Tự động xuất trận sau %ds" % maxi(0, int(ceil(_time_left)))
	if _time_left <= 0.0:
		confirm()


func _setup_env() -> void:
	if world_env != null and world_env.environment != null:
		var env: Environment = world_env.environment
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
	var diff: String = Session.match_difficulty if Session != null else "normal"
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
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color("#0D0A18BF")
	root_ui.add_child(dim)

	root_ui.add_child(CcSidePillars.new(0, 1, 58.0))

	var cc: CenterContainer = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ui.add_child(cc)

	var modal: PanelContainer = PanelContainer.new()
	modal.custom_minimum_size = Vector2(920.0, 460.0)
	modal.add_theme_stylebox_override("panel", ThemeFactory.violet_modal_style())
	cc.add_child(modal)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	modal.add_child(vb)

	var rib: CcRibbonHeader = CcRibbonHeader.new("CHỌN BÀI KHỞI ĐẦU TRẬN ĐẤU", "gold")
	rib.custom_minimum_size = Vector2(520.0, 44.0)
	rib.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(rib)

	var sub: Label = Label.new()
	sub.text = "Chạm vào thẻ để đổi tối đa %d lá trước khi giao tranh" % _max_swap
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", Color("#BAE6FD"))
	sub.add_theme_font_size_override("font_size", 18)
	vb.add_child(sub)

	_timer_lbl = Label.new()
	_timer_lbl.text = "Tự động xuất trận sau 15s"
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_lbl.add_theme_font_size_override("font_size", 16)
	_timer_lbl.add_theme_color_override("font_color", Color("#FDE047"))
	vb.add_child(_timer_lbl)

	var hand_row: HBoxContainer = HBoxContainer.new()
	hand_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hand_row.add_theme_constant_override("separation", 12)
	vb.add_child(hand_row)

	var hand: Array = _sim.hands[0] if _sim != null else []
	for c_var: Variant in hand:
		var c: Dictionary = c_var as Dictionary
		var cv: CardView = CardView.new()
		hand_row.add_child(cv)
		cv.setup(str(c["id"]), int(c["uid"]), false, Vector2(124.0, 166.0))
		cv.set_interactive(true)
		cv.tapped.connect(func(card: CardView) -> void: toggle_swap(card.card_uid))
		_card_views.append(cv)

	_confirm_btn = CcBevelButton.new("XUẤT TRẬN NGAY!", "green", 18.0)
	_confirm_btn.custom_minimum_size = Vector2(320.0, 76.0)
	_confirm_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_confirm_btn.add_theme_font_size_override("font_size", 26)
	_confirm_btn.pressed.connect(confirm)
	vb.add_child(_confirm_btn)

	_toast_lbl = Label.new()
	_toast_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_lbl.offset_top = 34.0
	_toast_lbl.offset_left = -260.0
	_toast_lbl.offset_right = 260.0
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.modulate.a = 0.0
	_toast_lbl.add_theme_color_override("font_color", Color("#FCA5A5"))
	root_ui.add_child(_toast_lbl)


func toggle_swap(uid: int) -> bool:
	if selected_uids.has(uid):
		selected_uids.erase(uid)
		_refresh_cards()
		return true
	if selected_uids.size() >= _max_swap:
		_show_toast("Chỉ được đổi tối đa %d thẻ." % _max_swap)
		return false
	selected_uids.append(uid)
	_refresh_cards()
	return true


func _refresh_cards() -> void:
	for cv: CardView in _card_views:
		cv.set_marker("swap" if selected_uids.has(cv.card_uid) else "")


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
	Router.go("battle")
	return ""


func _submit_pvp_mulligan() -> void:
	var err: String = await PvpClient.send_mulligan(selected_uids)
	if not is_inside_tree():
		return
	if err != "":
		_confirmed = false
		_confirm_btn.text = "XUẤT TRẬN NGAY!"
		_show_toast(err)
		return
	if AudioBus != null:
		AudioBus.play_sfx("res://assets/audio/sfx/ui_confirm.wav", 0.04, -3.0)
	Router.go("battle")


func _show_toast(msg: String) -> void:
	_toast_lbl.text = msg
	_toast_lbl.modulate.a = 1.0
	if _toast_tw != null:
		_toast_tw.kill()
	_toast_tw = create_tween()
	_toast_tw.tween_interval(0.7)
	_toast_tw.tween_property(_toast_lbl, "modulate:a", 0.0, 0.7)
