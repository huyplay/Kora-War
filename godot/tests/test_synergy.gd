class_name TestSynergy
extends RefCounted
## Verifies Arena v2 field synergy 2/4/6 activation and dynamic stat scaling.


static func run(t: TestContext) -> bool:
	var content: Dictionary = TestContext.load_content()
	var deck: Array = (content.get("decks", {}) as Dictionary).get("defaultArena", []) as Array
	var sim: BattleSim = BattleFactory.arena_battle(deck, content, 202)
	sim.ai_enabled = false
	sim.mulligan(0, [])
	sim.mulligan(1, [])
	sim.start()
	sim.cycling = false

	# Dawn allies: solan (dawn/vanguard) + seren (dawn/support) -> Dawn 2 = +40 shield
	sim.mana[0] = 50.0
	t.assert_eq(sim.play(0, "solan", 0, -10.0), "", "synergy: deploy solan")
	t.assert_near(float(sim.units[0]["shield"]), 0.0, 0.01, "synergy: 1 dawn gives 0 shield")
	sim.cooldowns[0].clear()
	t.assert_eq(sim.play(0, "seren", 1, -10.0), "", "synergy: deploy seren triggers Dawn 2")
	t.assert_true(sim.has_trait(0, "dawn"), "synergy: side 0 has dawn")
	t.assert_near(float(sim.units[1]["shield"]), 40.0, 0.01, "synergy: 2 dawn grants +40 shield")

	# Active tiers check
	var tiers: Array[Dictionary] = SynergySystem.active_arena_tiers(sim, 0)
	var found_dawn: bool = false
	for tr: Dictionary in tiers:
		if str(tr["id"]) == "dawn":
			found_dawn = true
			t.assert_eq(int(tr["count"]), 2, "synergy: dawn count=2")
			t.assert_eq(int(tr["tier"]), 1, "synergy: dawn tier=1")
	t.assert_true(found_dawn, "synergy: active_arena_tiers reports dawn")

	# Kill seren -> next step should clear dawn from field synergies
	sim.units[1]["hp"] = 0.0
	sim.step()
	t.assert_true(not sim.has_trait(0, "dawn"), "synergy: dawn drops when unit dies")
	return true

