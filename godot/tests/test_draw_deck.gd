class_name TestDrawDeck
extends RefCounted
## Tests card conservation across hand+pile+discard, opening rules, and mulligan constraints.


static func run(t: TestContext) -> bool:
	var content: Dictionary = TestContext.load_content()
	var gp: Dictionary = content.get("gameplay", {}) as Dictionary
	var heroes: Dictionary = {}
	for h_var: Variant in (content.get("heroes", []) as Array):
		var h: Dictionary = h_var as Dictionary
		heroes[str(h["id"])] = h
	var starter: Array = (content.get("decks", {}) as Dictionary).get("defaultArena", []) as Array

	t.assert_eq(DrawDeck.deck_error(starter, gp, heroes, true), "", "draw_deck: defaultArena valid")

	var rng: Prng = Prng.new(12345)
	var dd: DrawDeck = DrawDeck.new(starter, func() -> float: return rng.next_float(), gp, heroes, true)
	t.assert_eq(dd.hand.size(), 6, "draw_deck: opening hand size is 6")
	t.assert_eq(dd.pile.size() + dd.hand.size() + dd.discard.size(), 14, "draw_deck: conservation 14 cards")

	var hero_cnt: int = 0
	var spell_cnt: int = 0
	for c: Dictionary in dd.hand:
		if DrawDeck.is_spell_id(str(c["id"])):
			spell_cnt += 1
		else:
			hero_cnt += 1
	t.assert_true(hero_cnt >= 4, "draw_deck: opening minHeroes >= 4")
	t.assert_true(spell_cnt >= 1, "draw_deck: opening minSpells >= 1")

	# Mulligan limits
	var uid1: int = int(dd.hand[0]["uid"])
	var uid2: int = int(dd.hand[1]["uid"])
	var uid3: int = int(dd.hand[2]["uid"])
	t.assert_true(dd.mulligan([uid1, uid2, uid3]) != "", "draw_deck: reject > 2 mulligan")
	t.assert_eq(dd.mulligan([uid1]), "", "draw_deck: accept 1 card mulligan")
	t.assert_true(dd.mulligan([uid2]) != "", "draw_deck: reject double mulligan")

	# Play 200 cards and verify total card conservation (hand + pile + discard == 14)
	for _i: int in range(200):
		var c: Dictionary = dd.hand[int(rng.next_float() * float(dd.hand.size()))]
		t.assert_true(dd.use(str(c["id"]), int(c["uid"])), "draw_deck: use held card")
		t.assert_eq(dd.hand.size() + dd.pile.size() + dd.discard.size(), 14, "draw_deck: 14 cards conserved")
	t.assert_true(dd.cycle > 10, "draw_deck: recycled multiple times")
	return true

