class_name TestStars
extends RefCounted
## Verifies Arena v2 auto-merge (3x 1* -> 2*, 3x 2* -> 3*) and stat scaling.


static func run(t: TestContext) -> bool:
	var content: Dictionary = TestContext.load_content()
	var deck: Array = (content.get("decks", {}) as Dictionary).get("defaultArena", []) as Array
	var sim: BattleSim = BattleFactory.arena_battle(deck, content, 101)
	sim.ai_enabled = false
	sim.mulligan(0, [])
	sim.mulligan(1, [])
	sim.start()

	# Force cycling=false for controlled merge unit test without waiting on draws
	sim.cycling = false
	sim.mana[0] = 100.0
	t.assert_eq(sim.play(0, "solan", 0, -10.0), "", "stars: deploy first solan 1*")
	sim.cooldowns[0].clear()
	t.assert_eq(sim.play(0, "solan", 1, -10.0), "", "stars: deploy second solan 1*")
	t.assert_eq(sim.units.size(), 2, "stars: 2 units before merge")

	sim.cooldowns[0].clear()
	t.assert_eq(sim.play(0, "solan", 2, -10.0), "", "stars: 3rd solan triggers merge to 2*")
	t.assert_eq(sim.units.size(), 1, "stars: merged into 1 surviving 2* unit")
	t.assert_eq(int(sim.units[0].get("star", 1)), 2, "stars: surviving unit is 2*")

	var merge_events: int = 0
	for ev: Dictionary in sim.events:
		if str(ev.get("type", "")) == "merge":
			merge_events += 1
	t.assert_eq(merge_events, 2, "stars: emitted 2 merge events for consumed 1* units")

	var base_hp: float = float((sim.heroes["solan"] as Dictionary).get("hp", 100.0))
	t.assert_near(float(sim.units[0]["baseMaxHp"]), base_hp * 1.8, 0.01, "stars: 2* HP = 1.8x")

	# Now merge 2 more 2* units to hit 3*!
	for _k: int in range(6):
		sim.mana[0] = 100.0
		sim.cooldowns[0].clear()
		sim.play(0, "solan", 1, -10.0)
	t.assert_eq(sim.units.size(), 1, "stars: 9 copies merge into single 3* unit")
	t.assert_eq(int(sim.units[0].get("star", 1)), 3, "stars: reached 3*")
	t.assert_near(float(sim.units[0]["baseMaxHp"]), base_hp * 3.24, 0.05, "stars: 3* HP = 3.24x")
	return true

