class_name TestParity
extends RefCounted
## Verifies exact deterministic parity between GDScript BattleSim/DraftState and TypeScript golden fixtures.


static func run(t: TestContext) -> bool:
	var content: Dictionary = TestContext.load_content()
	t.assert_true(not content.is_empty(), "parity: content loaded")

	var raw_golden: String = FileAccess.get_file_as_string("res://tests/fixtures/golden.json")
	var parsed: Variant = JSON.parse_string(raw_golden)
	t.assert_true(parsed is Dictionary, "parity: golden.json parsed")
	var golden: Dictionary = parsed as Dictionary

	var battles: Array = golden.get("battles", []) as Array
	for b_var: Variant in battles:
		var spec: Dictionary = b_var as Dictionary
		var mode: String = str(spec.get("mode", "arena-v2"))
		var seed_val: int = int(spec.get("seed", 1))
		var ticks: int = int(spec.get("ticks", 0))
		var p_cards: Array = spec.get("playerCards", []) as Array
		var e_cards: Array = spec.get("enemyCards", []) as Array
		var diff: String = str(spec.get("difficulty", "normal"))
		var mull_uids: Array = spec.get("mulliganPlayerUids", []) as Array
		var actions: Array = spec.get("actions", []) as Array
		var expected: Dictionary = spec.get("expected", {}) as Dictionary
		var exp_snap: Dictionary = expected.get("snapshot", {}) as Dictionary

		var sim: BattleSim = (
			BattleFactory.arena_battle(p_cards, content, seed_val, e_cards, diff)
			if mode == "arena-v2"
			else BattleFactory.cycle_battle(p_cards, content, seed_val, e_cards, diff)
		)
		sim.mulligan(0, mull_uids)
		sim.mulligan(1, [])
		sim.start()

		var actions_by_tick: Dictionary = {}
		for act_var: Variant in actions:
			var act: Dictionary = act_var as Dictionary
			var tk: int = int(act.get("tick", 0))
			if not actions_by_tick.has(tk):
				actions_by_tick[tk] = []
			(actions_by_tick[tk] as Array).append(act)

		for _step_i: int in range(ticks):
			if sim.phase != "playing":
				break
			sim.step()
			if actions_by_tick.has(sim.tick):
				for act_var: Variant in (actions_by_tick[sim.tick] as Array):
					var act: Dictionary = act_var as Dictionary
					var kind: String = str(act.get("kind", ""))
					var side: int = int(act.get("side", 0))
					var lane: int = int(act.get("lane", 1))
					var ax: float = float(act.get("x", 0.0))
					var cid: String = str(act.get("cardId", ""))
					var uid: int = int(act.get("uid", -1))
					if kind == "play":
						t.assert_eq(sim.play(side, cid, lane, ax, uid), "", "%s seed %d tick %d play %s" % [mode, seed_val, sim.tick, cid])
					elif kind == "cast":
						t.assert_eq(sim.cast(side, cid, lane, ax, uid), "", "%s seed %d tick %d cast %s" % [mode, seed_val, sim.tick, cid])
					elif kind == "pulse":
						t.assert_eq(sim.pulse(side, lane), "", "%s seed %d tick %d pulse" % [mode, seed_val, sim.tick])

		var snap: Dictionary = sim.snapshot()
		var prefix: String = "%s seed=%d" % [mode, seed_val]
		t.assert_eq(int(snap["tick"]), int(exp_snap["tick"]), prefix + " tick")
		t.assert_eq(str(snap["phase"]), str(exp_snap["phase"]), prefix + " phase")
		t.assert_eq(int(snap["rng"]), int(exp_snap["rng"]), prefix + " rng")
		t.assert_eq(snap["winner"], exp_snap["winner"], prefix + " winner")

		var exp_cores: Array = exp_snap["cores"] as Array
		var act_cores: Array = snap["cores"] as Array
		t.assert_near(float(act_cores[0]), float(exp_cores[0]), 0.001, prefix + " core0")
		t.assert_near(float(act_cores[1]), float(exp_cores[1]), 0.001, prefix + " core1")

		var exp_mana: Array = exp_snap["mana"] as Array
		var act_mana: Array = snap["mana"] as Array
		t.assert_near(float(act_mana[0]), float(exp_mana[0]), 0.001, prefix + " mana0")
		t.assert_near(float(act_mana[1]), float(exp_mana[1]), 0.001, prefix + " mana1")

		var exp_towers: Array = exp_snap["towers"] as Array
		var act_towers: Array = snap["towers"] as Array
		t.assert_eq(act_towers.size(), exp_towers.size(), prefix + " towers count")
		for ti: int in range(mini(act_towers.size(), exp_towers.size())):
			var at: Dictionary = act_towers[ti] as Dictionary
			var et: Dictionary = exp_towers[ti] as Dictionary
			t.assert_near(float(at["hp"]), float(et["hp"]), 0.01, "%s tower %d hp" % [prefix, ti])

		var exp_stats: Array = exp_snap["stats"] as Array
		var act_stats: Array = snap["stats"] as Array
		for si: int in [0, 1]:
			var ast: Dictionary = act_stats[si] as Dictionary
			var est: Dictionary = exp_stats[si] as Dictionary
			t.assert_eq(int(ast["deployed"]), int(est["deployed"]), "%s stats[%d] deployed" % [prefix, si])
			t.assert_eq(int(ast["kills"]), int(est["kills"]), "%s stats[%d] kills" % [prefix, si])
			t.assert_near(float(ast["damage"]), float(est["damage"]), 0.05, "%s stats[%d] damage" % [prefix, si])

		var exp_units: Array = exp_snap["units"] as Array
		var act_units: Array = snap["units"] as Array
		t.assert_eq(act_units.size(), exp_units.size(), prefix + " alive units")

		var merge_count: int = 0
		for ev: Dictionary in sim.events:
			if str(ev.get("type", "")) == "merge":
				merge_count += 1
		# When event queue wraps at 200, compare tail slice events
		var exp_tail: Array = expected.get("eventsTail", []) as Array
		var tail_len: int = exp_tail.size()
		var last_ev_id: int = int((sim.events.back() as Dictionary).get("id", 0)) if not sim.events.is_empty() else 0
		print("  PARITY %s: tick=%d rng=%d cores=%.2f,%.2f tailLastId=%d" % [
			prefix, int(snap["tick"]), int(snap["rng"]), float(act_cores[0]), float(act_cores[1]), last_ev_id
		])
		if sim.events.size() >= tail_len:
			var act_tail: Array = sim.events.slice(sim.events.size() - tail_len, sim.events.size())
			for ei: int in range(tail_len):
				var ae: Dictionary = act_tail[ei] as Dictionary
				var ee: Dictionary = exp_tail[ei] as Dictionary
				t.assert_eq(str(ae.get("type", "")), str(ee.get("type", "")), "%s tail[%d] type" % [prefix, ei])
				t.assert_eq(int(ae.get("id", 0)), int(ee.get("id", 0)), "%s tail[%d] id" % [prefix, ei])

	# Draft seed 77 parity check
	var d_spec: Dictionary = golden.get("draft", {}) as Dictionary
	var d_rng: Prng = Prng.new(int(d_spec.get("seed", 77)))
	var dr: DraftState = DraftState.new(content, func() -> float: return d_rng.next_float())
	var pb: Array[String] = DraftState.ai_draft_bans(content, 2, func() -> float: return d_rng.next_float())
	var eb: Array[String] = DraftState.ai_draft_bans(content, 2, func() -> float: return d_rng.next_float())
	t.assert_eq(pb, d_spec["pBans"], "draft seed=77 player bans")
	t.assert_eq(eb, d_spec["eBans"], "draft seed=77 enemy bans")
	dr.submit_bans(0, pb)
	dr.submit_bans(1, eb)
	while dr.phase == "pick":
		var side: int = dr.current_side()
		var choice: String = DraftState.ai_draft_choice(dr, side, content, func() -> float: return d_rng.next_float())
		dr.pick(side, choice)
	var exp_picks: Array = d_spec["picks"] as Array
	t.assert_eq(dr.picks[0], exp_picks[0], "draft seed=77 picks0")
	t.assert_eq(dr.picks[1], exp_picks[1], "draft seed=77 picks1")
	t.assert_eq(dr.deck(0, ["wind", "fire", "heal", "shield"]), d_spec["deck0"], "draft seed=77 deck0")
	t.assert_eq(dr.deck(1), d_spec["deck1"], "draft seed=77 deck1")
	return true
