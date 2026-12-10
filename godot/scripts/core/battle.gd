class_name BattleSim
extends BattleState
## Deterministic 20 Hz Battle simulation API mirroring TypeScript Battle.


func _init(
	p_deck: Array,
	p_difficulty: String,
	p_seed: int,
	p_enemy_deck: Array,
	p_content: Dictionary,
	p_levels: Dictionary = {},
	p_options: Dictionary = {},
) -> void:
	content = p_content.duplicate(true)
	rules = (content.get("rules", {}) as Dictionary).duplicate(true)
	var tick_rate: float = float(rules.get("tickRate", 20))
	step_dt = 1.0 / tick_rate

	lanes.clear()
	for lz: Variant in (content.get("lanes", [-4.8, 0.0, 4.8]) as Array):
		lanes.append(float(lz))

	heroes.clear()
	for h_var: Variant in (content.get("heroes", []) as Array):
		var h: Dictionary = h_var as Dictionary
		heroes[str(h.get("id", ""))] = h
	abilities = (content.get("abilities", {}) as Dictionary).duplicate(true)

	var has_opts: bool = not p_options.is_empty()
	tactical = has_opts
	cycling = has_opts and p_options.has("cardDecks")
	var base_gp: Dictionary = content.get("gameplay", {}) if cycling else content.get("legacyGameplay", content.get("gameplay", {}))
	gameplay = base_gp.duplicate(true)

	if has_opts and bool(p_options.get("arena", false)):
		arena = (gameplay.get("arena", {}) as Dictionary).duplicate(true)
		has_arena = not arena.is_empty()
		if has_arena and arena.has("spells"):
			var sp_overrides: Dictionary = arena.get("spells", {}) as Dictionary
			var gp_spells: Dictionary = gameplay.get("spells", {}) as Dictionary
			for sp_id: Variant in sp_overrides.keys():
				var sid: String = str(sp_id)
				if gp_spells.has(sid) and sp_overrides[sp_id] is Dictionary:
					var merged: Dictionary = (gp_spells[sid] as Dictionary).duplicate(true)
					var ov: Dictionary = (sp_overrides[sp_id] as Dictionary).duplicate(true)
					for k: Variant in ov.keys():
						merged[k] = ov[k]
					gp_spells[sid] = merged
	else:
		arena = {}
		has_arena = false

	var ai_cfg: Dictionary = gameplay.get("ai", {})
	ai_at = float(ai_cfg.get("firstDecision", 2.5))

	if has_opts:
		var sp_decks: Array = p_options.get("spells", [[], []])
		spell_decks.assign([_dedupe_strings(sp_decks[0] as Array), _dedupe_strings(sp_decks[1] as Array)])
		rules["startingMana"] = gameplay.get("startingMana", 4) if cycling else 4
	else:
		spell_decks.assign([[], []])

	levels = {} if has_opts else p_levels.duplicate()
	var start_mana: float = float(rules.get("startingMana", 4.0))
	mana.assign([start_mana, start_mana])
	max_core = float(rules.get("coreHp", 1500.0))
	cores.assign([max_core, max_core])
	max_units = int(rules.get("maxUnits", 100))
	stats.assign([BattleState.fresh_stats(), BattleState.fresh_stats()])
	resonance.assign([0.0, 0.0])

	decks.assign([p_deck.duplicate(), p_enemy_deck.duplicate()])
	if has_arena:
		synergies.assign([{}, {}])
	else:
		synergies.assign([
			SynergySystem.deck_traits(decks[0], heroes),
			SynergySystem.deck_traits(decks[1], heroes),
		])
	difficulty = p_difficulty
	seed_val = p_seed & 0xFFFFFFFF
	rng = Prng.new(seed_val if seed_val != 0 else 1)

	if cycling:
		var card_decks: Array = p_options.get("cardDecks", [[], []])
		draw_decks.clear()
		hands = [[], []]
		for side: int in [0, 1]:
			var dd: DrawDeck = DrawDeck.new(
				card_decks[side] as Array,
				rng.next_float,
				gameplay,
				heroes,
				has_arena,
			)
			draw_decks.append(dd)
			hands[side] = dd.hand
		refresh_draw_info()

	var board_cfg: Dictionary = gameplay.get("board", LaneSpace.DEFAULT_SPACE)
	var tower_x: float = float(board_cfg.get("towerX", 9.0))
	var tower_hp: float = float(rules.get("towerHp", 400.0))
	towers.clear()
	for side: int in [0, 1]:
		var x_sign: float = -1.0 if side == 0 else 1.0
		for lane_idx: int in range(lanes.size()):
			towers.append({
				"id": "%d-%d" % [side, lane_idx],
				"side": side,
				"lane": lane_idx,
				"x": x_sign * tower_x,
				"hp": tower_hp,
				"maxHp": tower_hp,
				"cooldown": 0.0,
			})


static func _dedupe_strings(arr: Array) -> Array[String]:
	var seen: Dictionary = {}
	var out: Array[String] = []
	for v: Variant in arr:
		var s: String = str(v)
		if not seen.has(s):
			seen[s] = true
			out.append(s)
	return out


func start() -> void:
	if cycling and (not mulligan_done[0] or not mulligan_done[1]):
		return
	if phase == "ready":
		phase = "playing"


func mulligan(side: int, card_uids: Array) -> String:
	if not cycling or phase != "ready" or (side != 0 and side != 1):
		return "Không thể đổi bài lúc này."
	var err: String = draw_decks[side].mulligan(card_uids)
	if err == "":
		mulligan_done[side] = true
		refresh_draw_info()
	return err


func can_play(side: int, hero_id: String, lane: int, x: float = INF, uid: int = -1) -> String:
	return DeploymentSystem.validate_deployment(self, side, hero_id, lane, x, uid)


func play(side: int, hero_id: String, lane: int, x: float = INF, uid: int = -1) -> String:
	return DeploymentSystem.deploy_unit(self, side, hero_id, lane, x, uid)


func pulse(side: int, lane: int) -> String:
	return PulseSystem.cast_pulse(self, side, lane)


func can_cast(side: int, spell_id: String, lane: int, x: float, uid: int = -1) -> String:
	return SpellsSystem.validate_spell(self, side, spell_id, lane, x, uid)


func cast(side: int, spell_id: String, lane: int, x: float, uid: int = -1) -> String:
	return SpellsSystem.cast_spell(self, side, spell_id, lane, x, uid)


func ai(side: int = 1) -> void:
	AiHeuristic.run_ai(self, side)


func step() -> void:
	if phase != "playing":
		return
	tick += 1
	time = float(tick) * step_dt
	SimulationPipeline.update_simulation(self)


func snapshot() -> Dictionary:
	var unit_snaps: Array = []
	for u: Dictionary in units:
		var uc: Dictionary = u.duplicate(true)
		uc["x"] = snappedf(float(u.get("x", 0.0)), 0.00001)
		uc["hp"] = snappedf(float(u.get("hp", 0.0)), 0.00001)
		unit_snaps.append(uc)
	var out: Dictionary = {
		"tick": tick,
		"phase": phase,
		"mana": [snappedf(mana[0], 0.0001), snappedf(mana[1], 0.0001)],
		"cores": [snappedf(cores[0], 0.0001), snappedf(cores[1], 0.0001)],
		"rng": rng.state,
		"winner": winner,
		"units": unit_snaps,
		"towers": towers.duplicate(true),
		"stats": stats.duplicate(true),
	}
	if tactical:
		out["ruleset"] = "arena-v2" if has_arena else ("cycle-v1" if cycling else "tactical-v1")
		out["spellDecks"] = spell_decks.duplicate(true)
		out["spellZones"] = spell_zones.duplicate(true)
		out["cooldowns"] = cooldowns.duplicate(true)
		out["resonance"] = resonance.duplicate()
	if cycling:
		out["hands"] = hands.duplicate(true)
		out["piles"] = [draw_decks[0].pile.duplicate(), draw_decks[1].pile.duplicate()]
		out["discards"] = [draw_decks[0].discard.duplicate(), draw_decks[1].discard.duplicate()]
		out["cardDrawInfo"] = card_draw_info.duplicate(true)
		out["mulliganDone"] = mulligan_done.duplicate()
	return out
