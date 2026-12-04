class_name UnitsSystem
extends RefCounted
## Unit movement, regeneration, skills, and combat targeting.


static func update_units(battle: BattleState) -> void:
	var ordered: Array[Dictionary] = battle.units.duplicate()
	if battle.tick % 2 == 0:
		ordered.reverse()

	var combat_cfg: Dictionary = battle.gameplay.get("combat", {})
	var board_cfg: Dictionary = battle.gameplay.get("board", LaneSpace.DEFAULT_SPACE)
	var res_cfg: Dictionary = battle.gameplay.get("resonance", {})
	var core_x: float = float(board_cfg.get("coreX", 14.0))
	var structure_reach: float = float(combat_cfg.get("structureReach", 0.45))
	var res_cap: float = float(res_cfg.get("cap", 100.0))
	var res_struct_gain: float = float(res_cfg.get("structureGain", 2.0))

	for u: Dictionary in ordered:
		if float(u.get("hp", 0.0)) <= 0.0:
			continue
		if battle.tactical:
			SlowEffects.refresh_slow_effects(u, battle.time)
		u["previousX"] = float(u.get("x", 0.0))

		var haste: float = float(u.get("hasteFactor", 1.0)) if float(u.get("hasteUntil", 0.0)) > battle.time else 1.0
		u["attackCd"] = float(u.get("attackCd", 0.0)) - battle.step_dt * haste
		u["skillCd"] = float(u.get("skillCd", 0.0)) - battle.step_dt

		var u_side: int = int(u.get("side", 0))
		var u_hero_id: String = str(u.get("heroId", ""))
		var regen: float = battle.buff(u_side, u_hero_id, "regeneration", 0.0)
		if regen != 0.0:
			var cur_hp: float = float(u.get("hp", 0.0))
			var max_hp: float = float(u.get("maxHp", 0.0))
			var heal_amt: float = minf(max_hp - cur_hp, regen * battle.step_dt)
			u["hp"] = cur_hp + heal_amt
			var ss: Dictionary = battle.stats[u_side]
			ss["healed"] = float(ss.get("healed", 0.0)) + heal_amt

		var stun_end: float = maxf(float(u.get("stunUntil", 0.0)), float(u.get("frozenUntil", 0.0)))
		if stun_end > battle.time:
			u["state"] = "stunned"
			continue

		var enemies: Array = []
		for e: Dictionary in battle.units:
			if int(e.get("side", -1)) != u_side and float(e.get("hp", 0.0)) > 0.0:
				enemies.append(e)

		var h: Dictionary = battle.heroes[u_hero_id] as Dictionary
		if float(u.get("skillCd", 0.0)) <= 0.0 and CastAbilitySystem.cast_ability(battle, u, h, enemies):
			u["skillCd"] = battle.buff(u_side, u_hero_id, "skillCooldown", float(h.get("skillCooldown", 8.0)))

		var dir: float = 1.0 if u_side == 0 else -1.0
		var u_lane: int = int(u.get("lane", 0))
		var u_x: float = float(u.get("x", 0.0))
		var u_range: float = float(u.get("range", 1.5))

		var in_range_enemies: Array = []
		for e_var: Variant in enemies:
			var e: Dictionary = e_var as Dictionary
			if float(e.get("hp", 0.0)) > 0.0 and int(e.get("lane", -1)) == u_lane and absf(float(e.get("x", 0.0)) - u_x) <= u_range:
				in_range_enemies.append(e)

		var target: Dictionary = {}
		if not in_range_enemies.is_empty():
			in_range_enemies = StableSort.sort_cmp(in_range_enemies, func(a: Dictionary, b: Dictionary) -> float:
				var da: float = absf(float(a.get("x", 0.0)) - u_x)
				var db: float = absf(float(b.get("x", 0.0)) - u_x)
				if da != db:
					return da - db
				return float(int(a.get("id", 0)) - int(b.get("id", 0)))
			)
			target = in_range_enemies[0] as Dictionary

		var tower: Dictionary = {}
		for t: Dictionary in battle.towers:
			if int(t.get("side", -1)) != u_side and int(t.get("lane", -1)) == u_lane and float(t.get("hp", 0.0)) > 0.0:
				tower = t
				break

		var structure_x: float = float(tower.get("x", 0.0)) if not tower.is_empty() else dir * core_x
		var in_struct_range: bool = absf(structure_x - u_x) <= u_range + structure_reach

		if not target.is_empty() or in_struct_range:
			u["state"] = "attack"
			if float(u.get("attackCd", 0.0)) <= 0.0:
				var atk_interval: float = float(h.get("interval", 1.0))
				u["attackCd"] = atk_interval / battle.buff(u_side, u_hero_id, "attackSpeed", 1.0)
				u["attackAt"] = battle.time
				var target_x: float = float(target.get("x", 0.0)) if not target.is_empty() else structure_x
				if u_range > 2.0:
					battle.emit({
						"type": "projectile",
						"side": u_side,
						"lane": u_lane,
						"x": float(u.get("x", 0.0)),
						"toX": target_x,
						"heroId": str(h.get("id", u_hero_id)),
					})
				if not target.is_empty():
					DamageSystem.apply_damage(battle, target, float(u.get("attack", 0.0)), u_side, u)
				elif not tower.is_empty():
					var w_factor: float = float(u.get("weakenFactor", 1.0)) if float(u.get("weakenUntil", 0.0)) > battle.time else 1.0
					var tower_hp: float = float(tower.get("hp", 0.0))
					var val: float = minf(tower_hp, float(u.get("attack", 0.0)) * w_factor)
					tower["hp"] = tower_hp - val
					var ss: Dictionary = battle.stats[u_side]
					ss["damage"] = float(ss.get("damage", 0.0)) + val
					battle.resonance[u_side] = minf(res_cap, battle.resonance[u_side] + res_struct_gain)
					if float(tower["hp"]) <= 0.0:
						ss["towers"] = int(ss.get("towers", 0)) + 1
						battle.emit({
							"type": "tower",
							"side": int(tower.get("side", 0)),
							"lane": int(tower.get("lane", 0)),
							"x": float(tower.get("x", 0.0)),
							"label": "TRỤ ĐÃ SỤP ĐỔ",
						})
				else:
					var victim: int = 1 - u_side
					var w_factor: float = float(u.get("weakenFactor", 1.0)) if float(u.get("weakenUntil", 0.0)) > battle.time else 1.0
					var core_hp: float = battle.cores[victim]
					var val: float = minf(core_hp, float(u.get("attack", 0.0)) * w_factor)
					battle.cores[victim] = core_hp - val
					var ss: Dictionary = battle.stats[u_side]
					ss["damage"] = float(ss.get("damage", 0.0)) + val
					battle.emit({
						"type": "core",
						"side": victim,
						"lane": u_lane,
						"x": structure_x,
						"value": int(round(val)),
					})
		else:
			u["state"] = "move"
			var slow_f: float = float(u.get("slowFactor", 1.0)) if float(u.get("slowUntil", 0.0)) > battle.time else 1.0
			var spd: float = float(u.get("speed", 2.0)) * haste * slow_f
			u["x"] = LaneSpace.advance_along_lane(u_x, dir, spd, battle.step_dt, board_cfg)

