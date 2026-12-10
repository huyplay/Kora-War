class_name AiHeuristic
extends RefCounted
## Deterministic AI decision logic matching TypeScript src/core/ai/heuristic.ts.


static func run_ai(battle: BattleState, side: int = 1) -> void:
	var dir: float = 1.0 if side == 0 else -1.0
	var ai: Dictionary = battle.gameplay.get("ai", {})
	var threat_dist: float = float(ai.get("threatDistance", 18.0))
	var threat_w: float = float(ai.get("threatWeight", 1.8))
	var friend_w: float = float(ai.get("friendlyWeight", 0.5))
	var destroyed_bonus: float = float(ai.get("destroyedTowerBonus", 0.7))
	var lane_rand: float = float(ai.get("laneRandom", 1.4))
	var heal_missing: float = float(ai.get("healMissingHp", 60.0))

	var scored_lanes: Array = []
	for lane_idx: int in range(battle.lanes.size()):
		var threat: float = 0.0
		var friends: int = 0
		for u: Dictionary in battle.units:
			if int(u.get("lane", -1)) == lane_idx and float(u.get("hp", 0.0)) > 0.0:
				var u_side: int = int(u.get("side", -1))
				if u_side != side:
					var u_x: float = float(u.get("x", 0.0))
					var ratio: float = float(u.get("hp", 0.0)) / float(u.get("maxHp", 1.0))
					threat += ratio * (1.0 + (-u_x if dir == 1.0 else u_x) / threat_dist)
				else:
					friends += 1
		var tower_dead_bonus: float = 0.0
		for t: Dictionary in battle.towers:
			if int(t.get("side", -1)) != side and int(t.get("lane", -1)) == lane_idx:
				if float(t.get("hp", 0.0)) <= 0.0:
					tower_dead_bonus = destroyed_bonus
				break
		var score: float = threat * threat_w - float(friends) * friend_w + tower_dead_bonus + battle.random() * lane_rand
		scored_lanes.append({ "lane": lane_idx, "score": score })

	scored_lanes = StableSort.sort_cmp(scored_lanes, func(a: Dictionary, b: Dictionary) -> float:
		return float(b.get("score", 0.0)) - float(a.get("score", 0.0))
	)
	var lane: int = int((scored_lanes[0] as Dictionary).get("lane", 1))

	if battle.cycling:
		var spells_cfg: Dictionary = battle.gameplay.get("spells", {})
		var s_deck: Array = battle.spell_decks[side]
		for card_var: Variant in battle.hands[side]:
			var card: Dictionary = card_var as Dictionary
			var cid: String = str(card.get("id", ""))
			if not s_deck.has(cid):
				continue
			var spell: Dictionary = spells_cfg.get(cid, {}) as Dictionary
			var target_mode: String = str(spell.get("target", "enemy"))
			var targets: Array[Dictionary] = []
			for unit: Dictionary in battle.units:
				if float(unit.get("hp", 0.0)) <= 0.0 or int(unit.get("lane", -1)) != lane:
					continue
				var u_side: int = int(unit.get("side", -1))
				var side_ok: bool = (target_mode == "all") or ((u_side == side) if target_mode == "ally" else (u_side != side))
				if side_ok:
					targets.append(unit)
			var is_heal_spell: bool = false
			for eff_var: Variant in (spell.get("effects", []) as Array):
				if str((eff_var as Dictionary).get("kind", "")) == "heal":
					is_heal_spell = true
					break
			var chosen_target: Dictionary = {}
			if is_heal_spell:
				for unit: Dictionary in targets:
					if float(unit.get("maxHp", 0.0)) - float(unit.get("hp", 0.0)) >= heal_missing:
						chosen_target = unit
						break
			elif not targets.is_empty():
				chosen_target = targets[0]
			if not chosen_target.is_empty():
				var cuid: int = int(card.get("uid", -1))
				var tx: float = float(chosen_target.get("x", 0.0))
				if SpellsSystem.validate_spell(battle, side, cid, lane, tx, cuid) == "":
					SpellsSystem.cast_spell(battle, side, cid, lane, tx, cuid)
					break

		if bool(ai.get("cycleEmptySpells", true)) and not (battle.hands[side] as Array).is_empty():
			var all_spells: bool = true
			for card_var: Variant in battle.hands[side]:
				if not DrawDeck.is_spell_id(str((card_var as Dictionary).get("id", ""))):
					all_spells = false
					break
			if all_spells:
				var castable: Array = []
				for card_var: Variant in battle.hands[side]:
					var card: Dictionary = card_var as Dictionary
					var cid: String = str(card.get("id", ""))
					var cuid: int = int(card.get("uid", -1))
					if SpellsSystem.validate_spell(battle, side, cid, lane, 0.0, cuid) == "":
						castable.append(card)
				if not castable.is_empty():
					castable = StableSort.sort_cmp(castable, func(a: Dictionary, b: Dictionary) -> float:
						var ca: float = float((spells_cfg.get(str(a.get("id", "")), {}) as Dictionary).get("cost", 0.0))
						var cb: float = float((spells_cfg.get(str(b.get("id", "")), {}) as Dictionary).get("cost", 0.0))
						return ca - cb
					)
					var cyc: Dictionary = castable[0] as Dictionary
					SpellsSystem.cast_spell(battle, side, str(cyc.get("id", "")), lane, 0.0, int(cyc.get("uid", -1)))

	if battle.tactical and not battle.cycling:
		var cluster_rad: float = float(ai.get("spellClusterRadius", 2.5))
		var cluster_size: int = int(ai.get("spellClusterSize", 2))
		var t_unit: Dictionary = {}
		for u: Dictionary in battle.units:
			if int(u.get("side", -1)) != side and float(u.get("hp", 0.0)) > 0.0 and int(u.get("lane", -1)) == lane:
				t_unit = u
				break
		if not t_unit.is_empty():
			var tx: float = float(t_unit.get("x", 0.0))
			var near_cnt: int = 0
			for u: Dictionary in battle.units:
				if int(u.get("side", -1)) != side and float(u.get("hp", 0.0)) > 0.0 and int(u.get("lane", -1)) == lane and absf(float(u.get("x", 0.0)) - tx) < cluster_rad:
					near_cnt += 1
			if near_cnt >= cluster_size:
				for sp_var: Variant in battle.spell_decks[side]:
					var sp_id: String = str(sp_var)
					if SpellsSystem.validate_spell(battle, side, sp_id, lane, tx) == "":
						SpellsSystem.cast_spell(battle, side, sp_id, lane, tx)
						break

	var res_cfg: Dictionary = battle.gameplay.get("resonance", {})
	var pulse_enemies_req: int = int(ai.get("pulseEnemies", 2))
	if battle.resonance[side] >= float(res_cfg.get("cap", 100.0)):
		var enemy_in_lane: int = 0
		for u: Dictionary in battle.units:
			if int(u.get("side", -1)) != side and int(u.get("lane", -1)) == lane:
				enemy_in_lane += 1
		if enemy_in_lane >= pulse_enemies_req:
			PulseSystem.cast_pulse(battle, side, lane)

	var melee_range: float = float(ai.get("meleeRange", 2.0))
	var has_front: bool = false
	for u: Dictionary in battle.units:
		if int(u.get("side", -1)) == side and int(u.get("lane", -1)) == lane:
			var h: Dictionary = battle.heroes.get(str(u.get("heroId", "")), {}) as Dictionary
			if float(h.get("range", 0.0)) < melee_range:
				has_front = true
				break

	var card_rand: float = float(ai.get("cardRandom", 1.0))
	var form_bonus: float = float(ai.get("formationBonus", 1.0))
	var form_hp: float = float(ai.get("formationHp", 300.0))
	var stars_cfg: Dictionary = battle.arena.get("stars", {}) if battle.has_arena else {}
	var stars_enabled: bool = battle.has_arena and bool(stars_cfg.get("enabled", false))
	var merge_need: int = int(stars_cfg.get("mergeCount", 3)) - 1
	var arena_ai: Dictionary = battle.arena.get("ai", {}) if battle.has_arena else {}
	var merge_bonus_val: float = float(arena_ai.get("mergeBonus", 2.5))

	var affordable: Array = []
	for hid_var: Variant in battle.decks[side]:
		var hid: String = str(hid_var)
		if DeploymentSystem.validate_deployment(battle, side, hid, lane) != "":
			continue
		var merge_bonus: float = 0.0
		if stars_enabled:
			var star1_count: int = 0
			for u: Dictionary in battle.units:
				if float(u.get("hp", 0.0)) > 0.0 and int(u.get("side", -1)) == side and str(u.get("heroId", "")) == hid and int(u.get("star", 1)) == 1:
					star1_count += 1
			if star1_count >= merge_need:
				merge_bonus = merge_bonus_val

		var h: Dictionary = battle.heroes[hid] as Dictionary
		var f_bonus: float = 0.0
		if has_front:
			if float(h.get("range", 0.0)) > melee_range:
				f_bonus = form_bonus
		elif float(h.get("hp", 0.0)) > form_hp:
			f_bonus = form_bonus
		var score: float = battle.random() * card_rand + merge_bonus + f_bonus
		affordable.append({ "id": hid, "score": score })

	if not affordable.is_empty():
		affordable = StableSort.sort_cmp(affordable, func(a: Dictionary, b: Dictionary) -> float:
			return float(b.get("score", 0.0)) - float(a.get("score", 0.0))
		)
		DeploymentSystem.deploy_unit(battle, side, str((affordable[0] as Dictionary).get("id", "")), lane)

