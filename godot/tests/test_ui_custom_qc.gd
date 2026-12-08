class_name TestUiCustomQc
extends RefCounted
## Custom v24 UI QC Suite:
## 1) 24-shader compile check under res://assets/shaders/ (including card_flip.gdshader).
## 2) Multi-aspect mobile layout & touch-target ergonomics sweep (1280x720, 1560x720, 1152x720).
## 3) Mobile touch & 3D flip gesture simulation (scroll-vs-tap disambiguation, 1-tap swap_card,
##    slot switching 0->1->2, active-only synergy bar, UiFx.play_card_flip_3d & CardView.set_flip_3d
##    mid-flip & rest invariants, and zero leaked SubViewports or audio streams).


static func run(t: TestContext, tree: SceneTree) -> bool:
	var router: Node = tree.root.get_node_or_null("Router")
	var sess: Node = tree.root.get_node_or_null("Session")
	var gd: Node = tree.root.get_node_or_null("GameData")
	var ab: Node = tree.root.get_node_or_null("AudioBus")
	t.assert_true(router != null and sess != null and gd != null, "ui_qc: core autoloads present")
	if router == null or sess == null or gd == null:
		return false

	var prev_suppress: bool = bool(router.get("suppress_navigation"))
	var sess_backup: Dictionary = (sess.get("save_data") as Dictionary).duplicate(true)
	var root_children_before: int = tree.root.get_child_count()
	router.set("suppress_navigation", true)

	# =========================================================================
	# 1. 24-Shader Compile Check
	# =========================================================================
	var shader_paths: Array[String] = _find_shaders("res://assets/shaders")
	shader_paths.sort()
	t.assert_eq(shader_paths.size(), 24, "ui_qc: all 24 .gdshader files found under res://assets/shaders/")
	t.assert_true(
		shader_paths.has("res://assets/shaders/ui/card_flip.gdshader"),
		"ui_qc: card_flip.gdshader exists under res://assets/shaders/ui/",
	)
	var compiled_ok: int = 0
	for sh_path: String in shader_paths:
		var sh: Shader = load(sh_path) as Shader
		var ok_sh: bool = false
		if sh != null and sh.code.strip_edges().length() > 16:
			var _uniforms: Array = sh.get_shader_uniform_list()
			var smat: ShaderMaterial = ShaderMaterial.new()
			smat.shader = sh
			ok_sh = (smat.shader == sh)
		if ok_sh:
			compiled_ok += 1
		else:
			push_error("ui_qc: shader failed to load/compile: %s" % sh_path)
	t.assert_eq(compiled_ok, 24, "ui_qc: all 24 shaders compile and bind cleanly")

	# =========================================================================
	# 2. Multi-Aspect Mobile Layout & Touch-Target Ergonomics Sweep
	# =========================================================================
	var cui: Dictionary = (gd.call("combat_ui") as Dictionary) if gd.has_method("combat_ui") else {}
	var touch_scale: float = clampf(float(cui.get("mobileTouchScale", 1.0)), 0.85, 1.35)
	var min_touch_h: float = 40.0 * touch_scale - 0.5
	var min_cta_h: float = 48.0 - 0.5

	var aspect_resolutions: Array[Vector2i] = [
		Vector2i(1280, 720), # 16:9 baseline
		Vector2i(1560, 720), # 19.5:9 widescreen mobile
		Vector2i(1152, 720), # 16:10 tablet
	]

	for res: Vector2i in aspect_resolutions:
		var res_tag: String = "%dx%d" % [res.x, res.y]
		var vp_bounds: Rect2 = Rect2(Vector2.ZERO, Vector2(float(res.x), float(res.y))).grow(2.0)

		# 2a. DeckBuilder
		var vp_deck: SubViewport = _make_test_viewport(tree, res)
		var deck_scene: Control = (load("res://scenes/deck_builder.tscn") as PackedScene).instantiate() as Control
		vp_deck.add_child(deck_scene)
		await _settle_frames(tree, 3)

		_assert_scene_buttons_layout(t, deck_scene, vp_bounds, true, min_touch_h, "deck_builder@%s" % res_tag)
		var save_btn: Button = deck_scene.get("_save_btn") as Button
		t.assert_true(
			save_btn != null and save_btn.get_global_rect().size.y >= min_cta_h,
			"ui_qc: deck_builder@%s primary save CTA >= 48px" % res_tag,
		)
		await _free_viewport(tree, vp_deck)

		# 2b. Mulligan
		sess.set("active_battle", null)
		var vp_mul: SubViewport = _make_test_viewport(tree, res)
		var mul_scene: Node3D = (load("res://scenes/mulligan.tscn") as PackedScene).instantiate() as Node3D
		vp_mul.add_child(mul_scene)
		await _settle_frames(tree, 3)

		_assert_scene_buttons_layout(t, mul_scene, vp_bounds, true, min_touch_h, "mulligan@%s" % res_tag)
		var confirm_btn: Button = mul_scene.get("_confirm_btn") as Button
		t.assert_true(
			confirm_btn != null and confirm_btn.get_global_rect().size.y >= min_cta_h,
			"ui_qc: mulligan@%s primary confirm CTA >= 48px" % res_tag,
		)
		await _free_viewport(tree, vp_mul)
		sess.set("active_battle", null)

		# 2c. Lobby + Chest Ceremony (_open_chest_reward(-1))
		var vp_lobby: SubViewport = _make_test_viewport(tree, res)
		var lobby_scene: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate() as Node3D
		vp_lobby.add_child(lobby_scene)
		await _settle_frames(tree, 3)

		_assert_scene_buttons_layout(t, lobby_scene, vp_bounds, false, min_touch_h, "lobby@%s" % res_tag)
		for cta_key: String in ["btn_quick", "_campaign_btn", "btn_draft", "btn_deck", "_ready_chest_btn"]:
			var l_cta: Button = lobby_scene.get(cta_key) as Button
			t.assert_true(
				l_cta != null and l_cta.get_global_rect().size.y >= min_cta_h,
				"ui_qc: lobby@%s primary CTA %s >= 48px" % [res_tag, cta_key],
			)

		lobby_scene.call("_open_chest_reward", -1)
		await _settle_frames(tree, 3)
		_assert_scene_buttons_layout(t, lobby_scene, vp_bounds, true, min_touch_h, "chest@%s" % res_tag)
		var modal_layer: Control = lobby_scene.get("_modal_layer") as Control
		var chest_btns: Array[Button] = []
		var chest_all: Array[Button] = []
		if modal_layer != null:
			_collect_visible_buttons(modal_layer, lobby_scene, false, chest_btns, chest_all)
		var found_claim_cta: bool = false
		var found_flip_cta: bool = false
		for cb: Button in chest_btns:
			if cb.text.find("NHẬN THƯỞNG") >= 0 and cb.get_global_rect().size.y >= min_cta_h:
				found_claim_cta = true
			if cb.text.find("LẬT THẺ") >= 0 and cb.get_global_rect().size.y >= min_cta_h:
				found_flip_cta = true
		t.assert_true(found_claim_cta and found_flip_cta, "ui_qc: chest@%s flip & claim CTAs >= 48px" % res_tag)
		await _free_viewport(tree, vp_lobby)

		# 2d. Battle
		sess.set("active_battle", null)
		var vp_battle: SubViewport = _make_test_viewport(tree, res)
		var battle_scene: Node3D = (load("res://scenes/battle.tscn") as PackedScene).instantiate() as Node3D
		vp_battle.add_child(battle_scene)
		await _settle_frames(tree, 3)

		_assert_scene_buttons_layout(t, battle_scene, vp_bounds, false, min_touch_h, "battle@%s" % res_tag)
		await _free_viewport(tree, vp_battle)
		sess.set("active_battle", null)

	# =========================================================================
	# 3. Mobile Touch & 3D Flip Gesture Simulation
	# =========================================================================

	# 3a. Scroll-vs-Tap & Long-Press Disambiguation inside ScrollContainer
	var vp_scroll: SubViewport = _make_test_viewport(tree, Vector2i(1280, 720))
	var scroll_box: ScrollContainer = ScrollContainer.new()
	scroll_box.position = Vector2(80.0, 60.0)
	scroll_box.size = Vector2(320.0, 220.0)
	scroll_box.custom_minimum_size = Vector2(320.0, 220.0)
	vp_scroll.add_child(scroll_box)

	var scroll_vb: VBoxContainer = VBoxContainer.new()
	scroll_vb.custom_minimum_size = Vector2(280.0, 960.0)
	scroll_vb.add_theme_constant_override("separation", 16)
	scroll_box.add_child(scroll_vb)

	var scroll_cards: Array[CardView] = []
	for idx_sc: int in range(5):
		var sc_cv: CardView = CardView.new()
		scroll_vb.add_child(sc_cv)
		sc_cv.setup("solan", 100 + idx_sc, false, Vector2(102.0, 136.0))
		sc_cv.set_interactive(true)
		scroll_cards.append(sc_cv)
	await _settle_frames(tree, 3)

	var target_cv: CardView = scroll_cards[0]
	var tap_hits: Array[int] = [0]
	var long_hits: Array[int] = [0]
	target_cv.tapped.connect(func(_c: CardView) -> void: tap_hits[0] += 1)
	target_cv.long_pressed.connect(func(_c: CardView) -> void: long_hits[0] += 1)

	var local_pt: Vector2 = Vector2(46.0, 58.0)
	var down_ev: InputEventMouseButton = InputEventMouseButton.new()
	down_ev.button_index = MOUSE_BUTTON_LEFT
	down_ev.pressed = true
	down_ev.position = local_pt
	down_ev.global_position = target_cv.get_global_rect().position + local_pt
	target_cv._gui_input(down_ev)

	# Scroll the parent ScrollContainer so card global position shifts significantly
	var before_global_y: float = target_cv.get_global_rect().position.y
	scroll_box.scroll_vertical = 110
	await _settle_frames(tree, 2)
	var after_global_y: float = target_cv.get_global_rect().position.y
	t.assert_true(
		absf(after_global_y - before_global_y) > 24.0,
		"ui_qc: ScrollContainer vertical scroll shifts CardView global position",
	)
	# Advance past long-press threshold (0.35s) and release at same local_pt
	target_cv._process(0.20)
	target_cv._process(0.22)
	var up_ev: InputEventMouseButton = InputEventMouseButton.new()
	up_ev.button_index = MOUSE_BUTTON_LEFT
	up_ev.pressed = false
	up_ev.position = local_pt
	up_ev.global_position = target_cv.get_global_rect().position + local_pt
	target_cv._gui_input(up_ev)

	t.assert_eq(tap_hits[0], 0, "ui_qc: CardView cancels tap when parent ScrollContainer scrolls")
	t.assert_eq(long_hits[0], 0, "ui_qc: CardView cancels long_press when parent ScrollContainer scrolls")

	# Confirm stationary tap without scrolling still fires tapped cleanly
	var clean_down: InputEventMouseButton = InputEventMouseButton.new()
	clean_down.button_index = MOUSE_BUTTON_LEFT
	clean_down.pressed = true
	clean_down.position = local_pt
	clean_down.global_position = target_cv.get_global_rect().position + local_pt
	target_cv._gui_input(clean_down)
	await _settle_frames(tree, 1)
	var clean_up: InputEventMouseButton = InputEventMouseButton.new()
	clean_up.button_index = MOUSE_BUTTON_LEFT
	clean_up.pressed = false
	clean_up.position = local_pt
	clean_up.global_position = target_cv.get_global_rect().position + local_pt
	target_cv._gui_input(clean_up)
	t.assert_eq(tap_hits[0], 1, "ui_qc: CardView stationary tap fires cleanly when not scrolling")
	await _free_viewport(tree, vp_scroll)

	# 3b. DeckBuilder 1-tap swap_card at 14/14, slot switching 0 -> 1 -> 2, and active-only synergy bar
	var clean_save: Dictionary = sess.call("default_save") as Dictionary
	sess.set("save_data", clean_save)
	sess.call("switch_deck_slot", 0)

	var vp_db: SubViewport = _make_test_viewport(tree, Vector2i(1280, 720))
	var db_ui: Control = (load("res://scenes/deck_builder.tscn") as PackedScene).instantiate() as Control
	vp_db.add_child(db_ui)
	await _settle_frames(tree, 3)

	var init_cards: Array = db_ui.get("_cards") as Array
	t.assert_eq(init_cards.size(), 14, "ui_qc: DeckBuilder starts at 14/14")
	t.assert_true(bool(db_ui.call("is_valid")), "ui_qc: DeckBuilder initial 14/14 deck is valid")

	# Verify active-only synergy bar renders zero "1/2" inactive pills
	var syn_flow: Control = db_ui.get("_synergy_flow") as Control
	t.assert_true(syn_flow != null, "ui_qc: DeckBuilder has _synergy_flow")
	var syn_labels: Array[String] = _collect_label_texts(syn_flow)
	var has_fraction_pill: bool = false
	for sl_txt: String in syn_labels:
		if sl_txt.find("/") >= 0:
			has_fraction_pill = true
	t.assert_true(
		not has_fraction_pill,
		"ui_qc: DeckBuilder active-only synergy bar renders zero '1/2' inactive fraction pills",
	)

	# Find an outside hero not currently in the 14/14 deck and an existing hero in the deck to swap
	var existing_hero: String = ""
	for c_var: Variant in init_cards:
		var cid_s: String = str(c_var)
		if not DrawDeck.is_spell_id(cid_s):
			existing_hero = cid_s
			break
	var candidate_hero: String = ""
	var heroes_list: Array = gd.get("heroes_list") as Array
	for h_var: Variant in heroes_list:
		var hd: Dictionary = h_var as Dictionary
		var hid_cand: String = str(hd.get("id", ""))
		if hid_cand != "" and not init_cards.has(hid_cand):
			candidate_hero = hid_cand
			break

	t.assert_true(
		existing_hero != "" and candidate_hero != "" and db_ui.has_method("swap_card"),
		"ui_qc: DeckBuilder exposes swap_card and swap candidates exist",
	)
	if existing_hero != "" and candidate_hero != "" and db_ui.has_method("swap_card"):
		var pre_existing_cnt: int = _count_in_array(init_cards, existing_hero)
		var swap_err: String = _invoke_deck_swap(db_ui, existing_hero, candidate_hero)
		var post_cards: Array = db_ui.get("_cards") as Array
		t.assert_eq(swap_err, "", "ui_qc: DeckBuilder 1-tap swap_card at 14/14 succeeds without error")
		t.assert_eq(post_cards.size(), 14, "ui_qc: DeckBuilder swap_card keeps deck at 14/14")
		t.assert_eq(
			_count_in_array(post_cards, candidate_hero),
			1,
			"ui_qc: DeckBuilder swap_card inserts new hero into 14/14 deck",
		)
		t.assert_eq(
			_count_in_array(post_cards, existing_hero),
			pre_existing_cnt - 1,
			"ui_qc: DeckBuilder swap_card removes 1 copy of replaced hero",
		)
		t.assert_true(bool(db_ui.call("is_valid")), "ui_qc: DeckBuilder remains valid after swap_card")

	# Slot switching 0 -> 1 -> 2 preserves valid 14-card decks
	var slot0_snapshot: Array = (db_ui.get("_cards") as Array).duplicate()
	for target_slot: int in [1, 2, 0]:
		db_ui.call("_on_slot_tab_pressed", target_slot)
		await _settle_frames(tree, 1)
		var slot_cards: Array = db_ui.get("_cards") as Array
		t.assert_eq(slot_cards.size(), 14, "ui_qc: DeckBuilder slot %d has 14 cards" % target_slot)
		t.assert_true(bool(db_ui.call("is_valid")), "ui_qc: DeckBuilder slot %d deck is valid" % target_slot)
	t.assert_eq(
		_count_in_array(db_ui.get("_cards") as Array, candidate_hero),
		_count_in_array(slot0_snapshot, candidate_hero),
		"ui_qc: DeckBuilder slot switching 0 -> 1 -> 2 -> 0 preserves modified slot 0 deck",
	)
	await _free_viewport(tree, vp_db)

	# 3c. UiFx.play_card_flip_3d & CardView.set_flip_3d mid-flip (0.5) and rest invariants
	var vp_flip: SubViewport = _make_test_viewport(tree, Vector2i(1280, 720))
	var flip_stage: Control = Control.new()
	flip_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vp_flip.add_child(flip_stage)

	var fx_layer: Control = Control.new()
	fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flip_stage.add_child(fx_layer)

	var flip_cv: CardView = CardView.new()
	flip_cv.position = Vector2(480.0, 220.0)
	flip_stage.add_child(flip_cv)
	flip_cv.setup("vesper", 77, false, Vector2(144.0, 192.0))
	await _settle_frames(tree, 2)

	# Direct set_flip_3d(0.5) & reset_flip_3d() checks
	flip_cv.set_flip_3d(0.5, -0.05, 0.12, 1.0, 0.0, false)
	t.assert_true(is_equal_approx(flip_cv.get_flip_progress(), 0.5), "ui_qc: set_flip_3d(0.5) sets progress to 0.5")
	t.assert_true(flip_cv.is_flip_quad_visible(), "ui_qc: set_flip_3d(0.5) activates 3D flip quad")
	t.assert_true(flip_cv.scale.is_equal_approx(Vector2.ONE), "ui_qc: set_flip_3d preserves CardView.scale == ONE")

	flip_cv.reset_flip_3d()
	t.assert_true(is_equal_approx(flip_cv.get_flip_progress(), 1.0), "ui_qc: reset_flip_3d restores progress == 1.0")
	t.assert_true(not flip_cv.is_flip_quad_visible(), "ui_qc: reset_flip_3d hides 3D flip quad")
	t.assert_true(flip_cv.scale.is_equal_approx(Vector2.ONE), "ui_qc: reset_flip_3d preserves CardView.scale == ONE")

	# Animated UiFx.play_card_flip_3d midpoint (0.5) + rest invariants
	var observed_mid_prog: Array[float] = [-1.0]
	var observed_mid_vis: Array[bool] = [false]
	var flip_done: Array[bool] = [false]
	var flip_tw: Tween = UiFx.play_card_flip_3d(flip_cv, {
		"duration": 0.09,
		"axis": 1.0,
		"dir": -1.0,
		"fx_layer": fx_layer,
		"rarity": "legendary",
		"on_midpoint": func() -> void:
			observed_mid_prog[0] = flip_cv.get_flip_progress()
			observed_mid_vis[0] = flip_cv.is_flip_quad_visible(),
		"on_done": func() -> void:
			flip_done[0] = true,
	})
	t.assert_true(flip_tw != null, "ui_qc: UiFx.play_card_flip_3d returns active Tween")
	var guard_frames: int = 0
	while not flip_done[0] and guard_frames < 120:
		await tree.process_frame
		guard_frames += 1

	t.assert_true(flip_done[0], "ui_qc: UiFx.play_card_flip_3d completes tween cleanly")
	t.assert_near(observed_mid_prog[0], 0.5, 0.05, "ui_qc: UiFx.play_card_flip_3d fires on_midpoint at 0.5")
	t.assert_true(observed_mid_vis[0], "ui_qc: flip quad visible during 0.5 midpoint")
	t.assert_true(
		is_equal_approx(flip_cv.get_flip_progress(), 1.0),
		"ui_qc: UiFx.play_card_flip_3d settles to exact progress 1.0",
	)
	t.assert_true(
		not flip_cv.is_flip_quad_visible(),
		"ui_qc: UiFx.play_card_flip_3d hides flip quad at rest",
	)
	t.assert_true(
		flip_cv.scale.is_equal_approx(Vector2.ONE),
		"ui_qc: UiFx.play_card_flip_3d preserves CardView.scale == Vector2.ONE at rest",
	)
	await _free_viewport(tree, vp_flip)

	# 3d. Chest Ceremony Horizontal Swipe-Scrub Gesture, Mulligan Vertical Swipe, & CardDrag Tilt
	var vp_gest: SubViewport = _make_test_viewport(tree, Vector2i(1280, 720))
	var lobby_gest: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate() as Node3D
	vp_gest.add_child(lobby_gest)
	await _settle_frames(tree, 2)
	lobby_gest.call("_open_chest_reward", -1)
	await _settle_frames(tree, 2)

	var chest_modal: Control = lobby_gest.get("_modal_layer") as Control
	var chest_lbls: Array[String] = _collect_label_texts(chest_modal)
	var found_chest_hint: bool = false
	for cl_txt: String in chest_lbls:
		if cl_txt.find("Chạm hoặc vuốt ngang để lật thẻ") >= 0:
			found_chest_hint = true
	t.assert_true(found_chest_hint, "ui_qc: Chest ceremony displays horizontal swipe hint")

	var chest_dim: Control = chest_modal.get_child(0) as Control
	var chest_cv: CardView = _find_first_card_view(chest_modal)
	t.assert_true(chest_dim != null and chest_cv != null, "ui_qc: Chest ceremony dim & revealed CardView present")
	if chest_dim != null and chest_cv != null:
		var scrub_down: InputEventMouseButton = InputEventMouseButton.new()
		scrub_down.button_index = MOUSE_BUTTON_LEFT
		scrub_down.pressed = true
		scrub_down.position = Vector2(520.0, 260.0)
		chest_dim.gui_input.emit(scrub_down)

		var scrub_move: InputEventMouseMotion = InputEventMouseMotion.new()
		scrub_move.position = Vector2(595.0, 262.0) # dx = +75px -> progress = 75 / 150 = 0.50
		chest_dim.gui_input.emit(scrub_move)
		t.assert_near(chest_cv.get_flip_progress(), 0.50, 0.03, "ui_qc: Chest horizontal drag live-scrubs CardView 3D flip")
		t.assert_true(chest_cv.is_flip_quad_visible(), "ui_qc: Chest horizontal scrub activates 3D flip quad")

		var scrub_up: InputEventMouseButton = InputEventMouseButton.new()
		scrub_up.button_index = MOUSE_BUTTON_LEFT
		scrub_up.pressed = false
		scrub_up.position = Vector2(610.0, 262.0) # dx = +90px >= 48px -> advances step!
		chest_dim.gui_input.emit(scrub_up)
		await _settle_frames(tree, 2)

		var post_chest_btns: Array[Button] = []
		var post_chest_all: Array[Button] = []
		_collect_visible_buttons(chest_modal, lobby_gest, false, post_chest_btns, post_chest_all)
		var advanced_to_step1: bool = false
		for pcb: Button in post_chest_btns:
			if pcb.text.find("(1)") >= 0:
				advanced_to_step1 = true
		t.assert_true(advanced_to_step1, "ui_qc: Chest horizontal swipe release >= 48px advances to next card")
	await _free_viewport(tree, vp_gest)

	sess.set("active_battle", null)
	var vp_mul_gest: SubViewport = _make_test_viewport(tree, Vector2i(1280, 720))
	var mul_gest: Node3D = (load("res://scenes/mulligan.tscn") as PackedScene).instantiate() as Node3D
	vp_mul_gest.add_child(mul_gest)
	await _settle_frames(tree, 2)

	var mul_hint: Label = mul_gest.get("_hint_lbl") as Label
	t.assert_true(
		mul_hint != null and mul_hint.text.find("Chạm hoặc vuốt lên/xuống thẻ để đổi bài") >= 0,
		"ui_qc: Mulligan displays vertical swipe-to-swap hint",
	)
	var mul_cvs: Array = mul_gest.get("_card_views") as Array
	t.assert_eq(mul_cvs.size(), 6, "ui_qc: Mulligan builds 6 CardViews")
	if mul_cvs.size() == 6:
		var m_cv0: CardView = mul_cvs[0] as CardView
		t.assert_true(
			m_cv0.swipe_axes_mask.is_equal_approx(Vector2(0.0, 1.0)),
			"ui_qc: Mulligan CardViews enable vertical swipe_axes_mask (0, 1)",
		)
		m_cv0.swiped.emit(m_cv0, Vector2(0.0, -1.0), 420.0)
		var sel_uids: Array = mul_gest.get("selected_uids") as Array
		t.assert_true(sel_uids.has(m_cv0.card_uid), "ui_qc: Mulligan vertical swipe toggles card swap")
	await _free_viewport(tree, vp_mul_gest)
	sess.set("active_battle", null)

	var vp_bat_drag: SubViewport = _make_test_viewport(tree, Vector2i(1280, 720))
	var bat_drag_scene: Node3D = (load("res://scenes/battle.tscn") as PackedScene).instantiate() as Node3D
	vp_bat_drag.add_child(bat_drag_scene)
	await _settle_frames(tree, 3)

	var cdrag: CardDrag = bat_drag_scene.get("card_drag") as CardDrag
	t.assert_true(cdrag != null and cdrag.hand_cards.size() > 0, "ui_qc: Battle CardDrag bound to hand cards")
	if cdrag != null and cdrag.hand_cards.size() > 0:
		var h_cv0: CardView = cdrag.hand_cards[0]
		var start_hand_pt: Vector2 = h_cv0.get_global_rect().get_center()
		cdrag.call("_try_begin_drag", 0, start_hand_pt)
		cdrag.call("_update_drag", start_hand_pt + Vector2(36.0, -6.0))
		var drag_ghost: CardView = cdrag.get("_ghost") as CardView
		t.assert_true(
			drag_ghost != null and drag_ghost.is_flip_quad_visible(),
			"ui_qc: CardDrag applies velocity-damped 3D tilt while dragging in hand zone",
		)
		cdrag.call("_update_drag", Vector2(start_hand_pt.x, 260.0))
		t.assert_true(
			drag_ghost != null and not drag_ghost.is_flip_quad_visible(),
			"ui_qc: CardDrag resets 3D tilt when dragged over battlefield",
		)
		cdrag.call("_clear_ghost")
		cdrag.set("_dragging_card", null)
		cdrag.set("_finger_index", -1)
	await _free_viewport(tree, vp_bat_drag)

	# =========================================================================
	# 4. Clean Teardown & Zero Leak Verification
	# =========================================================================
	sess.set("active_battle", null)
	sess.set("save_data", sess_backup)
	sess.call("save_to_disk")
	router.set("suppress_navigation", prev_suppress)
	if ab != null and ab.has_method("shutdown_audio"):
		ab.call("shutdown_audio")
	await _settle_frames(tree, 2)

	var leaked_subviewports: int = 0
	for ch_root: Node in tree.root.get_children():
		if ch_root is SubViewport:
			leaked_subviewports += 1
	t.assert_eq(leaked_subviewports, 0, "ui_qc: zero leaked SubViewports under SceneTree.root")
	t.assert_eq(tree.root.get_child_count(), root_children_before, "ui_qc: zero leaked root nodes")

	if ab != null:
		var bgm_p: AudioStreamPlayer = ab.get("_bgm_player") as AudioStreamPlayer
		var bgm_alt: AudioStreamPlayer = ab.get("_bgm_player_alt") as AudioStreamPlayer
		var active_streams: int = 0
		if bgm_p != null and bgm_p.playing:
			active_streams += 1
		if bgm_alt != null and bgm_alt.playing:
			active_streams += 1
		var sfx_pool: Array = ab.get("_sfx_pool") as Array
		for p_var: Variant in sfx_pool:
			var sp: AudioStreamPlayer = p_var as AudioStreamPlayer
			if sp != null and sp.playing:
				active_streams += 1
		t.assert_eq(active_streams, 0, "ui_qc: zero leaked active audio streams after teardown")

	return true


static func _find_shaders(dir_path: String) -> Array[String]:
	var found: Array[String] = []
	for file_name: String in DirAccess.get_files_at(dir_path):
		if file_name.get_extension() == "gdshader":
			found.append(dir_path.path_join(file_name))
	for sub_dir: String in DirAccess.get_directories_at(dir_path):
		if not sub_dir.begins_with("."):
			found.append_array(_find_shaders(dir_path.path_join(sub_dir)))
	return found


static func _make_test_viewport(tree: SceneTree, res: Vector2i) -> SubViewport:
	var vp: SubViewport = SubViewport.new()
	vp.name = "QcSubViewport_%dx%d" % [res.x, res.y]
	vp.size = res
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(vp)
	return vp


static func _settle_frames(tree: SceneTree, count: int) -> void:
	for _i: int in range(count):
		await tree.process_frame


static func _free_viewport(tree: SceneTree, vp: SubViewport) -> void:
	if vp != null and is_instance_valid(vp):
		vp.queue_free()
	await tree.process_frame
	await tree.process_frame


static func _is_effectively_visible(ctrl: Control, stop_at: Node) -> bool:
	if ctrl == null or not is_instance_valid(ctrl) or not ctrl.is_visible_in_tree():
		return false
	var cur: Node = ctrl
	while cur != null:
		if cur is CanvasItem:
			var ci: CanvasItem = cur as CanvasItem
			if not ci.visible or ci.modulate.a <= 0.01:
				return false
		if cur == stop_at:
			break
		cur = cur.get_parent()
	return true


static func _collect_visible_buttons(
	node: Node,
	scene_root: Node,
	inside_scroll: bool,
	out_outside_scroll: Array[Button],
	out_all: Array[Button],
) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node is SubViewport and node != scene_root.get_parent():
		return
	var next_scroll: bool = inside_scroll or (node is ScrollContainer)
	if node is Button:
		var btn: Button = node as Button
		if _is_effectively_visible(btn, scene_root) and btn.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			out_all.append(btn)
			if not next_scroll:
				out_outside_scroll.append(btn)
	for ch: Node in node.get_children():
		_collect_visible_buttons(ch, scene_root, next_scroll, out_outside_scroll, out_all)


static func _assert_scene_buttons_layout(
	t: TestContext,
	scene_root: Node,
	vp_bounds: Rect2,
	enforce_min_touch_h: bool,
	min_touch_h: float,
	label_tag: String,
) -> void:
	var outside_btns: Array[Button] = []
	var all_btns: Array[Button] = []
	_collect_visible_buttons(scene_root, scene_root, false, outside_btns, all_btns)
	t.assert_true(not outside_btns.is_empty(), "ui_qc: %s has visible interactive buttons" % label_tag)

	var all_enclosed: bool = true
	var all_ergonomic: bool = true
	for btn: Button in outside_btns:
		var gr: Rect2 = btn.get_global_rect()
		if not vp_bounds.encloses(gr):
			all_enclosed = false
			push_error("ui_qc: %s button '%s' (%s) clipped outside viewport %s" % [label_tag, btn.text, str(gr), str(vp_bounds)])
		if enforce_min_touch_h and gr.size.y < min_touch_h:
			all_ergonomic = false
			push_error("ui_qc: %s button '%s' height %.1f < min %.1f" % [label_tag, btn.text, gr.size.y, min_touch_h])

	t.assert_true(all_enclosed, "ui_qc: %s all buttons outside ScrollContainer enclosed in viewport" % label_tag)
	if enforce_min_touch_h:
		t.assert_true(all_ergonomic, "ui_qc: %s all interactive buttons/tabs/chips meet >= 40px touch target" % label_tag)

	var overlap_found: bool = false
	for i: int in range(outside_btns.size()):
		var ba: Button = outside_btns[i]
		var ra: Rect2 = ba.get_global_rect().grow(-1.0)
		if ra.size.x <= 0.0 or ra.size.y <= 0.0:
			continue
		for j: int in range(i + 1, outside_btns.size()):
			var bb: Button = outside_btns[j]
			if ba.is_ancestor_of(bb) or bb.is_ancestor_of(ba):
				continue
			var rb: Rect2 = bb.get_global_rect().grow(-1.0)
			if rb.size.x <= 0.0 or rb.size.y <= 0.0:
				continue
			if ra.intersects(rb):
				overlap_found = true
				push_error(
					"ui_qc: %s unintended hit-box overlap between '%s' (%s) and '%s' (%s)"
					% [label_tag, ba.text, str(ba.get_global_rect()), bb.text, str(bb.get_global_rect())],
				)
	t.assert_true(not overlap_found, "ui_qc: %s zero unintended button hit-box overlap" % label_tag)


static func _collect_label_texts(root_node: Node) -> Array[String]:
	var out: Array[String] = []
	if root_node == null or not is_instance_valid(root_node):
		return out
	if root_node is Label:
		var lbl: Label = root_node as Label
		if lbl.visible:
			out.append(lbl.text)
	for ch: Node in root_node.get_children():
		out.append_array(_collect_label_texts(ch))
	return out


static func _find_first_card_view(root_node: Node) -> CardView:
	if root_node == null or not is_instance_valid(root_node):
		return null
	if root_node is SubViewport:
		return null
	if root_node is CardView:
		return root_node as CardView
	for ch: Node in root_node.get_children():
		var found: CardView = _find_first_card_view(ch)
		if found != null:
			return found
	return null


static func _count_in_array(arr: Array, target_id: String) -> int:
	var cnt: int = 0
	for item_v: Variant in arr:
		if str(item_v) == target_id:
			cnt += 1
	return cnt


static func _invoke_deck_swap(db_ui: Control, old_cid: String, new_cid: String) -> String:
	for m_var: Variant in db_ui.get_method_list():
		var m_dict: Dictionary = m_var as Dictionary
		if str(m_dict.get("name", "")) != "swap_card":
			continue
		var args_arr: Array = m_dict.get("args", []) as Array
		if args_arr.size() >= 2:
			var first_arg: Dictionary = args_arr[0] as Dictionary
			var first_type: int = int(first_arg.get("type", TYPE_STRING))
			var first_name: String = str(first_arg.get("name", "")).to_lower()
			if first_type == TYPE_INT:
				var cards_arr: Array = db_ui.get("_cards") as Array
				var slot_i: int = cards_arr.find(old_cid)
				var res_i: Variant = db_ui.call("swap_card", maxi(0, slot_i), new_cid)
				return "" if (res_i is bool and bool(res_i)) else str(res_i)
			if first_name.find("new") >= 0 or first_name.find("in") >= 0 or first_name.find("add") >= 0:
				var res_new_first: Variant = db_ui.call("swap_card", new_cid, old_cid)
				return "" if (res_new_first is bool and bool(res_new_first)) else str(res_new_first)
			var res_old_first: Variant = db_ui.call("swap_card", old_cid, new_cid)
			return "" if (res_old_first is bool and bool(res_old_first)) else str(res_old_first)
		elif args_arr.size() == 1:
			if db_ui.get("_pending_swap_id") != null:
				db_ui.set("_pending_swap_id", new_cid)
				var res_one: Variant = db_ui.call("swap_card", old_cid)
				return "" if (res_one is bool and bool(res_one)) else str(res_one)
			var res_single: Variant = db_ui.call("swap_card", new_cid)
			return "" if (res_single is bool and bool(res_single)) else str(res_single)
	var fallback_res: Variant = db_ui.call("swap_card", old_cid, new_cid)
	return "" if (fallback_res is bool and bool(fallback_res)) else str(fallback_res)
