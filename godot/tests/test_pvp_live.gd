class_name TestPvpLive
extends RefCounted
## End-to-end headless 2-client Godot <-> Node PvP server integration test:
## Room Create -> Room Join -> Dual Mulligan -> Authoritative Hero Deploy & Coordinate Mirroring -> Live Reaction Sync -> Leave.


static func run(t: TestContext, tree: SceneTree) -> bool:
	var gd: Node = tree.root.get_node_or_null("GameData")
	t.assert_true(gd != null, "pvp_live: GameData autoload present")
	if gd == null:
		return false

	var deck_a: Array = (gd.get("default_arena_deck") as Array).duplicate()
	var deck_b: Array = (gd.get("enemy_arena_deck") as Array).duplicate()

	var client_a: PvpClientNode = PvpClientNode.new()
	client_a.name = "TestPvpA"
	client_a.persist_to_session = false
	tree.root.add_child(client_a)

	var client_b: PvpClientNode = PvpClientNode.new()
	client_b.name = "TestPvpB"
	client_b.persist_to_session = false
	tree.root.add_child(client_b)

	var healthy: bool = await client_a.check_health()
	if not healthy:
		print("  PVP_LIVE skipped (server offline at %s)" % client_a.base_url)
		client_a.queue_free()
		client_b.queue_free()
		return true

	var created: Dictionary = await client_a.create_room(deck_a)
	t.assert_true(not created.has("error"), "pvp_live: create_room succeeds")
	var code: String = str(created.get("code", ""))
	t.assert_true(code.length() >= 8 and bool(created.get("waiting", false)), "pvp_live: room code issued & waiting")

	var joined: Dictionary = await client_b.join_room(code, deck_b)
	t.assert_true(not joined.has("error"), "pvp_live: join_room succeeds")
	t.assert_true(not bool(joined.get("waiting", true)), "pvp_live: room starts on 2nd player join")

	var err_m0: String = await client_a.send_mulligan([])
	var err_m1: String = await client_b.send_mulligan([])
	t.assert_eq(err_m0, "", "pvp_live: client_a mulligan ok")
	t.assert_eq(err_m1, "", "pvp_live: client_b mulligan ok")

	await client_a.poll_once()
	await client_b.poll_once()
	t.assert_eq(str(client_a.latest_state.get("phase", "")), "playing", "pvp_live: battle phase is playing")

	await tree.create_timer(1.15).timeout
	await client_a.poll_once()

	var hand_a: Array = (client_a.latest_state.get("hands", [[]]) as Array)[0] as Array
	var play_cid: String = ""
	var play_uid: int = -1
	for c_var: Variant in hand_a:
		var cd: Dictionary = c_var as Dictionary
		var cid: String = str(cd.get("id", ""))
		if not DrawDeck.is_spell_id(cid):
			var h_cost: int = int((gd.call("get_hero", cid) as Dictionary).get("cost", 3))
			var cur_m: float = float((client_a.latest_state.get("mana", [4.0, 4.0]) as Array)[0])
			if float(h_cost) <= cur_m + 0.01:
				play_cid = cid
				play_uid = int(cd.get("uid", -1))
				break
	t.assert_true(play_cid != "", "pvp_live: found affordable opening hero")

	var p_err: String = await client_a.send_play(play_cid, play_uid, 1, -10.0)
	t.assert_eq(p_err, "", "pvp_live: authoritative hero deploy accepted")

	var got_reaction: Array = [false, -1, ""]
	client_b.reaction_received.connect(func(s: int, rid: String) -> void:
		got_reaction[0] = true
		got_reaction[1] = s
		got_reaction[2] = rid
	)
	var r_err: String = await client_a.send_reaction("fire")
	t.assert_eq(r_err, "", "pvp_live: send_reaction 'fire' accepted")

	await client_b.poll_once()
	var units_b: Array = client_b.latest_state.get("units", []) as Array
	var found_mirrored: bool = false
	for u_var: Variant in units_b:
		var ud: Dictionary = u_var as Dictionary
		if str(ud.get("heroId", "")) == play_cid and int(ud.get("side", 0)) == 1 and float(ud.get("x", -1.0)) > 5.0:
			found_mirrored = true
			break
	t.assert_true(found_mirrored, "pvp_live: client_b sees mirrored opponent hero at +x")
	t.assert_true(bool(got_reaction[0]) and int(got_reaction[1]) == 1 and str(got_reaction[2]) == "fire", "pvp_live: client_b receives opponent 'fire' reaction")

	await client_a.leave_room()
	await client_b.leave_room()
	print("  PVP_LIVE custom room=%s hero=%s mirrored=OK reaction=fire" % [code, play_cid])

	# 2. Live 2-Player Online Ban/Pick Snake Draft -> Auto Battle Start
	var d_created: Dictionary = await client_a.create_room(deck_a, "draft")
	t.assert_true(not d_created.has("error"), "pvp_draft: create_room(draft) succeeds")
	var d_code: String = str(d_created.get("code", ""))
	var d_joined: Dictionary = await client_b.join_room(d_code, deck_b, "draft")
	t.assert_true(not d_joined.has("error"), "pvp_draft: join_room(draft) succeeds")
	t.assert_true(d_joined.get("draft", null) is Dictionary, "pvp_draft: server issued draft view")

	t.assert_eq(await client_a.send_draft_bans(["solan", "vesper"]), "", "pvp_draft: client_a locks 2 bans")
	t.assert_eq(await client_b.send_draft_bans(["kael", "nyx"]), "", "pvp_draft: client_b locks 2 bans")
	await client_a.poll_once()
	await client_b.poll_once()

	var heroes_all: Array = gd.get("heroes_list") as Array
	for _turn_i: int in range(12):
		await client_a.poll_once()
		await client_b.poll_once()
		if not client_a.packet.has("draft") and client_a.packet.get("state", null) is Dictionary:
			break
		var dv_a: Dictionary = client_a.packet.get("draft", {}) as Dictionary
		if str(dv_a.get("phase", "")) != "pick":
			break
		var a_turn: bool = (int(dv_a.get("currentSide", -1)) == 0)
		var active_c: PvpClientNode = client_a if a_turn else client_b
		var dv_cur: Dictionary = active_c.packet.get("draft", {}) as Dictionary
		var used: Dictionary = {}
		for arr_v: Variant in [
			(dv_cur.get("bans", [[], []]) as Array)[0],
			(dv_cur.get("bans", [[], []]) as Array)[1],
			(dv_cur.get("picks", [[], []]) as Array)[0],
			(dv_cur.get("picks", [[], []]) as Array)[1],
		]:
			for uid_s: Variant in (arr_v as Array):
				used[str(uid_s)] = true
		var pick_hid: String = ""
		for h_entry: Variant in heroes_all:
			var hid_c: String = str((h_entry as Dictionary).get("id", ""))
			if not used.has(hid_c):
				pick_hid = hid_c
				break
		t.assert_eq(await active_c.send_draft_pick(pick_hid), "", "pvp_draft: snake pick %s accepted" % pick_hid)

	await client_a.poll_once()
	await client_b.poll_once()
	t.assert_true(not client_a.latest_state.is_empty(), "pvp_draft: server transitioned completed draft into live battle")
	print("  PVP_LIVE draft room=%s -> battle phase=%s" % [d_code, str(client_a.latest_state.get("phase", ""))])

	await client_a.leave_room()
	await client_b.leave_room()
	client_a.queue_free()
	client_b.queue_free()
	return true
