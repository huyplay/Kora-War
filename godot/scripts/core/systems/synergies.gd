class_name SynergySystem
extends RefCounted
## Deck trait counting and Arena v2 field synergy rescaling.


static func deck_traits(deck: Array, heroes_map: Dictionary) -> Dictionary:
	var counts: Dictionary = {}
	for hero_id_var: Variant in deck:
		var hid: String = str(hero_id_var)
		if not heroes_map.has(hid):
			continue
		var h: Dictionary = heroes_map[hid] as Dictionary
		var org: String = str(h.get("origin", ""))
		var role: String = str(h.get("role", ""))
		if org != "":
			counts[org] = int(counts.get(org, 0)) + 1
		if role != "":
			counts[role] = int(counts.get(role, 0)) + 1
	return counts


static func update_field_synergies(battle: BattleState) -> void:
	if not battle.has_arena:
		return
	for side: int in [0, 1]:
		var counts: Dictionary = {}
		for u: Dictionary in battle.units:
			if int(u.get("side", -1)) != side or float(u.get("hp", 0.0)) <= 0.0:
				continue
			var hid: String = str(u.get("heroId", ""))
			if not battle.heroes.has(hid):
				continue
			var h: Dictionary = battle.heroes[hid] as Dictionary
			var org: String = str(h.get("origin", ""))
			var role: String = str(h.get("role", ""))
			counts[org] = int(counts.get(org, 0)) + 1
			counts[role] = int(counts.get(role, 0)) + 1
		battle.synergies[side] = counts

	for u: Dictionary in battle.units:
		if float(u.get("hp", 0.0)) <= 0.0:
			continue
		var hid: String = str(u.get("heroId", ""))
		var hero: Dictionary = battle.heroes.get(hid, {}) as Dictionary
		var base_hp: float = float(u.get("baseMaxHp", hero.get("hp", 100.0)))
		var base_atk: float = float(u.get("baseAttack", hero.get("attack", 10.0)))
		var u_side: int = int(u.get("side", 0))
		var new_max_hp: float = battle.buff(u_side, hid, "health", base_hp)
		var old_max_hp: float = float(u.get("maxHp", base_hp))
		if absf(new_max_hp - old_max_hp) > 1e-6:
			var cur_hp: float = float(u.get("hp", base_hp))
			u["hp"] = minf(new_max_hp, maxf(1.0, cur_hp * (new_max_hp / old_max_hp)))
			u["maxHp"] = new_max_hp
		u["attack"] = battle.buff(u_side, hid, "attack", base_atk)


static func active_arena_tiers(battle: BattleState, side: int) -> Array[Dictionary]:
	if not battle.has_arena:
		return []
	var counts: Dictionary = battle.synergies[side]
	var tiers_map: Dictionary = battle.arena.get("tiers", {})
	var out: Array[Dictionary] = []
	for key: Variant in tiers_map.keys():
		var tid: String = str(key)
		var tiers: Array = tiers_map[key] as Array
		var count: int = int(counts.get(tid, 0))
		var tier_idx: int = 0
		var req: int = int((tiers[0] as Dictionary).get("required", 0)) if not tiers.is_empty() else 0
		for i: int in range(tiers.size()):
			var t_dict: Dictionary = tiers[i] as Dictionary
			var t_req: int = int(t_dict.get("required", 0))
			if count >= t_req:
				tier_idx = i + 1
				req = t_req
		if tier_idx > 0:
			out.append({
				"id": tid,
				"count": count,
				"tier": tier_idx,
				"required": req,
			})
	return out

