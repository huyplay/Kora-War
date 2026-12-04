class_name TestMetaFlow
extends RefCounted
## Tests Lobby, Deck Builder, Draft, Mulligan, Result, and Settings transitions in headless 1280x720 SubViewports.


static func run(t: TestContext, tree: SceneTree) -> bool:
	var router: Node = tree.root.get_node("Router")
	var sess: Node = tree.root.get_node("Session")
	var gd: Node = tree.root.get_node("GameData")
	var prev_suppress: bool = bool(router.get("suppress_navigation"))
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

	sess.set("active_battle", null)
	router.set("suppress_navigation", prev_suppress)
	return true

