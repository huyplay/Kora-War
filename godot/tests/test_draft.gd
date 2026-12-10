class_name TestDraft
extends RefCounted
## Verifies DraftState ban limits, snake draft turn order, timeout, and deck construction.


static func run(t: TestContext) -> bool:
	var content: Dictionary = TestContext.load_content()
	var rng: Prng = Prng.new(99)
	var d: DraftState = DraftState.new(content, func() -> float: return rng.next_float())
	t.assert_eq(d.phase, "ban", "draft: starts in ban phase")

	t.assert_true(d.submit_bans(0, ["solan", "solan"]) != "", "draft: reject duplicate bans")
	t.assert_true(d.submit_bans(0, ["solan", "seren", "lyra"]) != "", "draft: reject > 2 bans")
	t.assert_eq(d.submit_bans(0, ["solan", "nyx"]), "", "draft: player submit bans")
	t.assert_eq(d.phase, "ban", "draft: still ban until AI submits")
	t.assert_eq(d.submit_bans(1, ["kael", "raiko"]), "", "draft: both bans transition to pick")
	t.assert_eq(d.phase, "pick", "draft: entered pick phase")
	t.assert_eq(d.current_side(), 0, "draft: turn 0 belongs to side 0")

	t.assert_true(d.pick(0, "solan") != "", "draft: reject picking banned hero")
	t.assert_true(d.pick(1, "seren") != "", "draft: reject out-of-turn pick")

	while d.phase == "pick":
		d.timeout()
	t.assert_eq(d.phase, "done", "draft: timeout completes full draft")
	var deck0: Array[String] = d.deck(0, ["wind", "fire", "heal", "shield"])
	t.assert_eq(deck0.size(), 14, "draft: built 14-card arena deck")
	return true
