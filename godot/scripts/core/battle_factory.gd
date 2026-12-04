class_name BattleFactory
extends RefCounted
## Convenience constructors for arena-v2 and cycle-v1 matching TS arenaBattle/cycleBattle.


static func _unique_heroes(cards: Array) -> Array[String]:
	var seen: Dictionary = {}
	var out: Array[String] = []
	for id_var: Variant in cards:
		var cid: String = str(id_var)
		if not DrawDeck.is_spell_id(cid) and not seen.has(cid):
			seen[cid] = true
			out.append(cid)
	return out


static func _filter_spells(cards: Array) -> Array[String]:
	var out: Array[String] = []
	for id_var: Variant in cards:
		var cid: String = str(id_var)
		if DrawDeck.is_spell_id(cid):
			out.append(cid)
	return out


static func arena_battle(
	cards: Array,
	content: Dictionary,
	seed_val: int,
	enemy_cards: Array = [],
	difficulty: String = "normal",
) -> BattleSim:
	var gp: Dictionary = content.get("gameplay", {})
	var eff_enemy: Array = enemy_cards
	if eff_enemy.is_empty():
		eff_enemy = (gp.get("deck", {}) as Dictionary).get("aiCards", [])
	return BattleSim.new(
		_unique_heroes(cards),
		difficulty,
		seed_val,
		_unique_heroes(eff_enemy),
		content,
		{},
		{
			"spells": [_filter_spells(cards), _filter_spells(eff_enemy)],
			"cardDecks": [cards.duplicate(), eff_enemy.duplicate()],
			"arena": true,
		},
	)


static func cycle_battle(
	cards: Array,
	content: Dictionary,
	seed_val: int,
	enemy_cards: Array = [],
	difficulty: String = "normal",
) -> BattleSim:
	var gp: Dictionary = content.get("gameplay", {})
	var eff_enemy: Array = enemy_cards
	if eff_enemy.is_empty():
		eff_enemy = (gp.get("deck", {}) as Dictionary).get("aiCards", [])
	return BattleSim.new(
		_unique_heroes(cards),
		difficulty,
		seed_val,
		_unique_heroes(eff_enemy),
		content,
		{},
		{
			"spells": [_filter_spells(cards), _filter_spells(eff_enemy)],
			"cardDecks": [cards.duplicate(), eff_enemy.duplicate()],
		},
	)

