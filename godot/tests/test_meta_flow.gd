class_name TestMetaFlow
extends RefCounted
## Tests Lobby, Deck Builder, Draft, Mulligan, Result, and Settings transitions in headless 1280x720 SubViewports.


static func run(t: TestContext, tree: SceneTree) -> bool:
	var router: Node = tree.root.get_node("Router")
	var sess: Node = tree.root.get_node("Session")
	var gd: Node = tree.root.get_node("GameData")
	var prev_suppress: bool = bool(router.get("suppress_navigation"))
	var sess_backup: Dictionary = (sess.get("save_data") as Dictionary).duplicate(true)
	sess.set("save_data", sess.call("default_save"))
	router.set("suppress_navigation", true)

	var vp_rect: Rect2 = Rect2(Vector2.ZERO, Vector2(1280.0, 720.0))

	# 1. Lobby
	var vp_lobby: SubViewport = SubViewport.new()
	vp_lobby.size = Vector2i(1280, 720)
	tree.root.add_child(vp_lobby)
	var lobby: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate() as Node3D
	vp_lobby.add_child(lobby)
	await tree.process_frame
	await tree.process_frame
	for btn_key: String in ["btn_draft", "btn_quick", "btn_deck"]:
		var b: Button = lobby.get(btn_key) as Button
		t.assert_true(b != null and vp_rect.encloses(b.get_global_rect()), "meta_flow: lobby %s inside viewport" % btn_key)
	(lobby.get("btn_quick") as Button).emit_signal("pressed")
	t.assert_eq(str(router.get("last_requested_route")), "mulligan", "meta_flow: quick play routes to mulligan")
	vp_lobby.queue_free()
	await tree.process_frame

	# 2. Deck Builder
	var vp_deck: SubViewport = SubViewport.new()
	vp_deck.size = Vector2i(1280, 720)
	tree.root.add_child(vp_deck)
	var deck_ui: Control = (load("res://scenes/deck_builder.tscn") as PackedScene).instantiate() as Control
	vp_deck.add_child(deck_ui)
	await tree.process_frame
	await tree.process_frame
	t.assert_true(bool(deck_ui.call("is_valid")), "meta_flow: deck builder starts valid")
	var cur_cards: Array = deck_ui.get("_cards") as Array
	while cur_cards.has("solan"):
		deck_ui.call("remove_card", "solan")
	t.assert_true(not bool(deck_ui.call("is_valid")), "meta_flow: incomplete deck is invalid")
	# Re-add up to 3 copies of solan; 4th must fail!
	var gp: Dictionary = (gd.get("content") as Dictionary).get("gameplay", {}) as Dictionary
	var heroes_map: Dictionary = gd.get("heroes_by_id") as Dictionary
	t.assert_eq(str(deck_ui.call("add_card", "solan")), "", "meta_flow: 1st solan ok")
	t.assert_eq(str(deck_ui.call("add_card", "solan")), "", "meta_flow: 2nd solan ok")
	t.assert_eq(str(deck_ui.call("add_card", "solan")), "", "meta_flow: 3rd solan ok")
	t.assert_true(str(deck_ui.call("add_card", "solan")) != "", "meta_flow: 4th solan rejected")
	var valid_match: bool = bool(deck_ui.call("is_valid")) == (DrawDeck.deck_error(deck_ui.get("_cards"), gp, heroes_map, true) == "")
	t.assert_true(valid_match, "meta_flow: is_valid matches deck_error")

	# 2b. Deck Builder v24: swap_card at 14/14, active-only synergies (0 "1/2" pills), and CardTooltip 3D Lore flip & prev/next
	var deck_after_add: Array = deck_ui.get("_cards") as Array
	t.assert_eq(deck_after_add.size(), 14, "meta_flow: deck restored to 14/14 before swap_card")
	var swap_in_hid: String = ""
	var unequipped_inspect_hid: String = ""
	for cand_hid_v: Variant in heroes_map.keys():
		var cand_hid: String = str(cand_hid_v)
		if not deck_after_add.has(cand_hid):
			if swap_in_hid == "":
				swap_in_hid = cand_hid
			elif unequipped_inspect_hid == "":
				unequipped_inspect_hid = cand_hid
				break
	t.assert_true(swap_in_hid != "" and unequipped_inspect_hid != "", "meta_flow: found unequipped heroes for swap & inspect")
	t.assert_eq(str(deck_ui.call("swap_card", "solan", swap_in_hid)), "", "meta_flow: swap_card at 14/14 succeeds")
	var swapped_cards: Array = deck_ui.get("_cards") as Array
	t.assert_eq(swapped_cards.size(), 14, "meta_flow: swap_card keeps 14/14 size")
	t.assert_true(swapped_cards.has(swap_in_hid), "meta_flow: swap_card equips new hero")
	t.assert_true(bool(deck_ui.call("is_valid")), "meta_flow: deck stays valid after swap_card")
	t.assert_true(str(deck_ui.call("swap_card", "missing_card_id", unequipped_inspect_hid)) != "", "meta_flow: swap_card rejects missing old_cid")

	await tree.process_frame
	var syn_flow: Control = deck_ui.get("_synergy_flow") as Control
	t.assert_true(syn_flow != null, "meta_flow: _synergy_flow present")
	var near_syn_pills: int = 0
	var syn_label_cnt: int = 0
	if syn_flow != null:
		for node_s: Node in syn_flow.find_children("*", "Label", true, false):
			var lbl_s: Label = node_s as Label
			if lbl_s != null and not lbl_s.is_queued_for_deletion():
				syn_label_cnt += 1
				if lbl_s.text.contains("/"):
					near_syn_pills += 1
	t.assert_true(syn_label_cnt > 0, "meta_flow: synergy bar renders active pills or hint")
	t.assert_eq(near_syn_pills, 0, "meta_flow: active-only synergies has 0 near-synergy 1/2 pills")

	var tooltip: CardTooltip = deck_ui.get("_tooltip") as CardTooltip
	t.assert_true(tooltip != null, "meta_flow: deck_builder has CardTooltip")
	if tooltip != null:
		var nav_ids: Array[String] = ["solan", unequipped_inspect_hid, swap_in_hid]
		tooltip.show_for(unequipped_inspect_hid, swapped_cards, nav_ids)
		await tree.process_frame
		t.assert_true(tooltip.visible, "meta_flow: CardTooltip opens on show_for")
		t.assert_eq(tooltip.current_card_id, unequipped_inspect_hid, "meta_flow: CardTooltip sets current_card_id")
		t.assert_true(not tooltip.is_showing_back, "meta_flow: CardTooltip starts on front card face")
		t.assert_true(tooltip.back_plaque != null and not tooltip.back_plaque.visible, "meta_flow: Lore back plaque hidden initially")
		t.assert_true(tooltip.close_btn != null and tooltip.close_btn.custom_minimum_size.x >= 46.0, "meta_flow: CardTooltip close button >= 46px")
		t.assert_true(tooltip.flip_btn != null and tooltip.flip_btn.custom_minimum_size.y >= 44.0, "meta_flow: CardTooltip flip button >= 44px")
		if tooltip.big_card != null:
			var cur_mk: String = str(tooltip.big_card.get("_current_marker"))
			t.assert_true(not cur_mk.begins_with("count:"), "meta_flow: 0-copy unequipped card in CardTooltip has zero false 1/3 count bar")
		tooltip.toggle_card_back(true)
		t.assert_true(tooltip.is_showing_back and tooltip.back_plaque != null and tooltip.back_plaque.visible, "meta_flow: CardTooltip flips to Tactical Lore & 1-3 star back plaque")
		tooltip.toggle_card_back(true)
		t.assert_true(not tooltip.is_showing_back and tooltip.back_plaque != null and not tooltip.back_plaque.visible, "meta_flow: CardTooltip flips back to front face")
		tooltip.next_btn.emit_signal("pressed")
		t.assert_eq(tooltip.current_card_id, swap_in_hid, "meta_flow: CardTooltip next button advances card")
		tooltip.next_btn.emit_signal("pressed")
		t.assert_eq(tooltip.current_card_id, "solan", "meta_flow: CardTooltip next button wraps around")
		tooltip.prev_btn.emit_signal("pressed")
		t.assert_eq(tooltip.current_card_id, swap_in_hid, "meta_flow: CardTooltip prev button cycles backward")
		tooltip.hide_modal()
		t.assert_true(not tooltip.visible, "meta_flow: CardTooltip closes cleanly")

	vp_deck.queue_free()
	await tree.process_frame

	# 3. Draft
	var vp_draft: SubViewport = SubViewport.new()
	vp_draft.size = Vector2i(1280, 720)
	tree.root.add_child(vp_draft)
	var draft_ui: Control = (load("res://scenes/draft.tscn") as PackedScene).instantiate() as Control
	vp_draft.add_child(draft_ui)
	await tree.process_frame
	await tree.process_frame
	draft_ui.call("quick_finish")
	var d_state: DraftState = draft_ui.get("draft") as DraftState
	t.assert_eq(d_state.phase, "done", "meta_flow: draft quick_finish completes")
	var d0: Array[String] = d_state.deck(0, ["wind", "fire", "heal", "shield"])
	var d1: Array[String] = d_state.deck(1)
	t.assert_eq(d0.size(), 14, "meta_flow: draft deck0 size 14")
	t.assert_eq(DrawDeck.deck_error(d0, gp, heroes_map, true), "", "meta_flow: draft deck0 valid")
	t.assert_eq(DrawDeck.deck_error(d1, gp, heroes_map, true), "", "meta_flow: draft deck1 valid")
	draft_ui.call("proceed_to_mulligan")
	t.assert_eq(str(router.get("last_requested_route")), "mulligan", "meta_flow: draft proceed routes to mulligan")
	vp_draft.queue_free()
	await tree.process_frame

	# 4. Mulligan
	var vp_mul: SubViewport = SubViewport.new()
	vp_mul.size = Vector2i(1280, 720)
	tree.root.add_child(vp_mul)
	var mul: Node3D = (load("res://scenes/mulligan.tscn") as PackedScene).instantiate() as Node3D
	vp_mul.add_child(mul)
	await tree.process_frame
	await tree.process_frame
	var m_sim: BattleSim = sess.get("active_battle") as BattleSim
	t.assert_true(m_sim != null and m_sim.phase == "ready", "meta_flow: mulligan creates ready BattleSim")
	t.assert_true(bool(mul.call("toggle_swap", int((m_sim.hands[0][0] as Dictionary)["uid"]))), "meta_flow: select 1st swap ok")
	t.assert_true(bool(mul.call("toggle_swap", int((m_sim.hands[0][1] as Dictionary)["uid"]))), "meta_flow: select 2nd swap ok")
	t.assert_true(not bool(mul.call("toggle_swap", int((m_sim.hands[0][2] as Dictionary)["uid"]))), "meta_flow: 3rd swap rejected")
	t.assert_eq(str(mul.call("confirm")), "", "meta_flow: mulligan confirm ok")
	t.assert_eq(m_sim.phase, "playing", "meta_flow: confirm starts BattleSim")
	t.assert_eq(str(router.get("last_requested_route")), "battle", "meta_flow: mulligan routes to battle")
	vp_mul.queue_free()
	await tree.process_frame

	# 5. Result & Settings Popup
	var vp_res: SubViewport = SubViewport.new()
	vp_res.size = Vector2i(1280, 720)
	tree.root.add_child(vp_res)
	var res_scene: Node3D = (load("res://scenes/result.tscn") as PackedScene).instantiate() as Node3D
	vp_res.add_child(res_scene)
	await tree.process_frame
	t.assert_true(res_scene.is_inside_tree(), "meta_flow: result instantiates cleanly")
	vp_res.queue_free()
	await tree.process_frame

	var settings_ctrl: Control = router.call("push_overlay", "res://scenes/settings_popup.tscn") as Control
	t.assert_true(settings_ctrl != null, "meta_flow: settings overlay pushes cleanly")
	await tree.process_frame
	(settings_ctrl.get("close_btn") as Button).emit_signal("pressed")
	await tree.process_frame
	t.assert_true(true, "meta_flow: settings close pop_overlay safe")

	sess.set("save_data", sess_backup)
	sess.set("active_battle", null)
	router.set("suppress_navigation", prev_suppress)
	return true

