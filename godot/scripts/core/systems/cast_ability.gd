class_name CastAbilitySystem
extends RefCounted
## Declarative hero ability targeting and execution.


static func _select_targets(query: Dictionary, ctx: Dictionary) -> Array:
	var caster: Dictionary = ctx["caster"] as Dictionary
	var near: Array = ctx["near"] as Array
	var allies: Array = ctx["allies"] as Array
	var enemies: Array = ctx["enemies"] as Array
	var target: Variant = ctx.get("target", null)

	var group: String = str(query.get("group", "nearEnemies"))
	var selected: Array = []
	if group == "self":
		selected = [caster]
	elif group == "nearEnemies":
		selected = near.duplicate()
	elif group == "allies":
		selected = allies.duplicate()
	else:
		var caster_lane: int = int(caster.get("lane", 0))
		for unit_var: Variant in enemies:
			var unit: Dictionary = unit_var as Dictionary
			if int(unit.get("lane", -1)) == caster_lane:
				selected.append(unit)

	var has_center: bool = true
	var center: float = float(caster.get("x", 0.0))
	if group == "areaEnemies":
		if target is Dictionary and not (target as Dictionary).is_empty():
			center = float((target as Dictionary).get("x", 0.0))
		else:
			has_center = false

	if query.has("radius") and query["radius"] != null:
		var rad: float = float(query["radius"])
		var filtered: Array = []
		if has_center:
			for unit_var: Variant in selected:
				var unit: Dictionary = unit_var as Dictionary
				if absf(float(unit.get("x", 0.0)) - center) < rad:
					filtered.append(unit)
		selected = filtered

	if bool(query.get("excludeSelf", false)):
		var caster_id: int = int(caster.get("id", 0))
		var filtered: Array = []
		for unit_var: Variant in selected:
			if int((unit_var as Dictionary).get("id", 0)) != caster_id:
				filtered.append(unit_var)
		selected = filtered

	if bool(query.get("woundedOnly", false)):
		var filtered: Array = []
		for unit_var: Variant in selected:
			var u: Dictionary = unit_var as Dictionary
			if float(u.get("hp", 0.0)) < float(u.get("maxHp", 0.0)):
				filtered.append(unit_var)
		selected = filtered

	var order: String = str(query.get("order", ""))
	if order == "health":
		selected = StableSort.sort_cmp(selected, func(a: Dictionary, b: Dictionary) -> float:
			return float(a.get("hp", 0.0)) - float(b.get("hp", 0.0))
		)
	elif order == "healthRatio":
		selected = StableSort.sort_cmp(selected, func(a: Dictionary, b: Dictionary) -> float:
			var ra: float = float(a.get("hp", 0.0)) / float(a.get("maxHp", 1.0))
			var rb: float = float(b.get("hp", 0.0)) / float(b.get("maxHp", 1.0))
			return ra - rb
		)

	if query.has("limit") and query["limit"] != null:
		var lim: int = int(query["limit"])
		if selected.size() > lim:
			selected = selected.slice(0, lim)
	return selected


static func cast_ability(
	battle: BattleState,
	caster: Dictionary,
	hero: Dictionary,
	enemies: Array,
) -> bool:
	if float(caster.get("hp", 0.0)) <= 0.0:
		return false
	var hero_id: String = str(hero.get("id", ""))
	if not battle.abilities.has(hero_id):
		return false
	var definition: Dictionary = battle.abilities[hero_id] as Dictionary
	var combat_cfg: Dictionary = battle.gameplay.get("combat", {})
	var board_cfg: Dictionary = battle.gameplay.get("board", LaneSpace.DEFAULT_SPACE)

	var engaged: Dictionary = {}
	var engage_cfg: Dictionary = definition.get("engage", {}) as Dictionary
	if battle.cycling and not engage_cfg.is_empty() and bool(engage_cfg.get("enabled", false)):
		var min_range: float = float(engage_cfg.get("minRange", 2.0))
		var e_rad: float = float(engage_cfg.get("radius", 6.0))
		var pref_role: String = str(engage_cfg.get("preferredRole", ""))
		var caster_lane: int = int(caster.get("lane", 0))
		var caster_x: float = float(caster.get("x", 0.0))
		var candidates: Array = []
		for unit_var: Variant in enemies:
			var unit: Dictionary = unit_var as Dictionary
			if (
				float(unit.get("hp", 0.0)) > 0.0
				and int(unit.get("lane", -1)) == caster_lane
				and float(unit.get("range", 0.0)) > min_range
				and absf(float(unit.get("x", 0.0)) - caster_x) <= e_rad
			):
				candidates.append(unit)
		if not candidates.is_empty():
			candidates = StableSort.sort_cmp(candidates, func(a: Dictionary, b: Dictionary) -> float:
				var a_role: String = str((battle.heroes.get(str(a.get("heroId", "")), {}) as Dictionary).get("role", ""))
				var b_role: String = str((battle.heroes.get(str(b.get("heroId", "")), {}) as Dictionary).get("role", ""))
				var pref_cmp: int = (0 if a_role == pref_role else 1) - (0 if b_role == pref_role else 1)
				if pref_cmp != 0:
					return float(pref_cmp)
				var hp_cmp: float = float(a.get("hp", 0.0)) - float(b.get("hp", 0.0))
				if hp_cmp != 0.0:
					return hp_cmp
				return float(int(a.get("id", 0)) - int(b.get("id", 0)))
			)
			engaged = candidates[0] as Dictionary

	var caster_lane: int = int(caster.get("lane", 0))
	var caster_x: float = float(caster.get("x", 0.0))
	var caster_range: float = float(caster.get("range", 1.5))
	var near: Array = []
	if not engaged.is_empty():
		near = [engaged]
	else:
		var near_bonus: float = float(combat_cfg.get("nearEnemyBonus", 2.5))
		for unit_var: Variant in enemies:
			var unit: Dictionary = unit_var as Dictionary
			if int(unit.get("lane", -1)) == caster_lane and absf(float(unit.get("x", 0.0)) - caster_x) < caster_range + near_bonus:
				near.append(unit)
		near = StableSort.sort_cmp(near, func(a: Dictionary, b: Dictionary) -> float:
			return absf(float(a.get("x", 0.0)) - caster_x) - absf(float(b.get("x", 0.0)) - caster_x)
		)

	var caster_side: int = int(caster.get("side", 0))
	var ally_radius: float = float(combat_cfg.get("allyRadius", 5.0))
	var allies: Array = []
	for unit: Dictionary in battle.units:
		if (
			int(unit.get("side", -1)) == caster_side
			and float(unit.get("hp", 0.0)) > 0.0
			and int(unit.get("lane", -1)) == caster_lane
			and absf(float(unit.get("x", 0.0)) - caster_x) < ally_radius
		):
			allies.append(unit)

	var target: Variant = near[0] if not near.is_empty() else null
	var trigger: String = str(definition.get("trigger", "enemy"))
	var caster_id: int = int(caster.get("id", 0))
	if trigger == "enemy" and target == null:
		return false
	if trigger == "enemyOrAlly" and target == null:
		var has_other_ally: bool = false
		for a_var: Variant in allies:
			if int((a_var as Dictionary).get("id", 0)) != caster_id:
				has_other_ally = true
				break
		if not has_other_ally:
			return false
	if trigger == "woundedAllies":
		var miss_hp: float = float(definition.get("missingHp", 0.0))
		var has_wounded: bool = false
		for a_var: Variant in allies:
			var a: Dictionary = a_var as Dictionary
			if float(a.get("hp", 0.0)) < float(a.get("maxHp", 0.0)) - miss_hp:
				has_wounded = true
				break
		if not has_wounded:
			return false

	var ctx: Dictionary = {
		"caster": caster,
		"near": near,
		"allies": allies,
		"enemies": enemies,
		"target": target,
	}

	if not engaged.is_empty():
		var min_x: float = float(board_cfg.get("minX", -14.0))
		var max_x: float = float(board_cfg.get("maxX", 14.0))
		var offset: float = float(engage_cfg.get("offset", 0.9))
		var sign_dir: float = 1.0 if caster_side == 0 else -1.0
		caster["x"] = clampf(float(engaged.get("x", 0.0)) + sign_dir * offset, min_x, max_x)

	var ability_mult: float = 1.0
	if battle.has_arena and caster.has("star"):
		var star_val: int = int(caster.get("star", 1))
		var stars_cfg: Dictionary = battle.arena.get("stars", {})
		var ab_mults: Array = stars_cfg.get("ability", [1.0])
		if star_val - 1 >= 0 and star_val - 1 < ab_mults.size():
			ability_mult = float(ab_mults[star_val - 1])

	for eff_var: Variant in (definition.get("effects", []) as Array):
		var eff: Dictionary = eff_var as Dictionary
		var kind: String = str(eff.get("kind", ""))
		var amt: float = float(eff.get("amount", 0.0))
		var targets_list: Array = _select_targets(eff.get("targets", {}) as Dictionary, ctx)
		for u_var: Variant in targets_list:
			var u: Dictionary = u_var as Dictionary
			if kind == "damage":
				DamageSystem.apply_damage(battle, u, amt * ability_mult, caster_side, caster)
			elif kind == "heal":
				DamageSystem.apply_healing(battle, u, amt * ability_mult)
			elif kind == "shield":
				var cur_sh: float = float(u.get("shield", 0.0))
				var new_sh: float = cur_sh + amt * ability_mult
				if eff.has("cap") and eff["cap"] != null:
					new_sh = minf(float(eff["cap"]), new_sh)
				u["shield"] = new_sh
			elif kind == "slow":
				var dur: float = float(eff.get("duration", 0.0))
				if battle.tactical:
					SlowEffects.apply_slow_effect(u, amt, battle.time + dur, battle.time)
				else:
					u["slowUntil"] = battle.time + dur
					u["slowFactor"] = amt
			elif kind == "stun":
				u["stunUntil"] = battle.time + float(eff.get("duration", 0.0))

	caster["skillAt"] = battle.time
	var side_stats: Dictionary = battle.stats[caster_side]
	side_stats["skills"] = int(side_stats.get("skills", 0)) + 1
	var ev: Dictionary = {
		"type": "skill",
		"side": caster_side,
		"lane": int(caster.get("lane", 0)),
		"x": float(caster.get("x", 0.0)),
		"heroId": hero_id,
		"label": str(hero.get("ability", "")),
	}
	if target is Dictionary:
		ev["toX"] = float((target as Dictionary).get("x", 0.0))
	battle.emit(ev)
	return true

