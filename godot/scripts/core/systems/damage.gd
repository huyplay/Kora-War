class_name DamageSystem
extends RefCounted
## Damage, shield absorption, healing, and slow-on-hit application.


static func apply_damage(
	battle: BattleState,
	target: Dictionary,
	amount: float,
	side: int,
	source: Dictionary = {},
) -> void:
	if float(target.get("hp", 0.0)) <= 0.0:
		return
	var dmg: float = amount
	if not source.is_empty():
		var w_until: float = float(source.get("weakenUntil", 0.0))
		if w_until > battle.time:
			dmg *= float(source.get("weakenFactor", 1.0))

	var shield_val: float = float(target.get("shield", 0.0))
	var absorb: float = minf(shield_val, dmg)
	target["shield"] = shield_val - absorb
	var target_hp: float = float(target.get("hp", 0.0))
	var actual: float = minf(target_hp, maxf(0.0, dmg - absorb))
	target["hp"] = target_hp - actual

	var side_stats: Dictionary = battle.stats[side]
	side_stats["damage"] = float(side_stats.get("damage", 0.0)) + actual

	var r: Dictionary = battle.gameplay.get("resonance", {})
	var r_cap: float = float(r.get("cap", 100.0))
	var r_dmg_gain: float = float(r.get("damageGain", 0.035))
	battle.resonance[side] = minf(r_cap, battle.resonance[side] + actual * r_dmg_gain)

	if not source.is_empty():
		var src_hero_id: String = str(source.get("heroId", ""))
		for eff: Dictionary in battle.active_buffs(side, src_hero_id):
			if str(eff.get("kind", "")) == "slowOnHit":
				var slow_amt: float = float(eff.get("amount", 1.0))
				var slow_dur: float = float(eff.get("duration", 0.0))
				if battle.tactical:
					SlowEffects.apply_slow_effect(target, slow_amt, battle.time + slow_dur, battle.time)
				else:
					target["slowUntil"] = maxf(float(target.get("slowUntil", 0.0)), battle.time + slow_dur)
					target["slowFactor"] = slow_amt

	battle.emit({
		"type": "hit",
		"side": side,
		"lane": int(target.get("lane", 0)),
		"x": float(target.get("x", 0.0)),
		"targetId": int(target.get("id", 0)),
		"value": int(round(dmg)),
	})

	if float(target.get("hp", 0.0)) <= 0.0:
		side_stats["kills"] = int(side_stats.get("kills", 0)) + 1
		var r_kill_gain: float = float(r.get("killGain", 5.0))
		battle.resonance[side] = minf(r_cap, battle.resonance[side] + r_kill_gain)
		battle.emit({
			"type": "death",
			"side": int(target.get("side", 0)),
			"lane": int(target.get("lane", 0)),
			"x": float(target.get("x", 0.0)),
			"heroId": str(target.get("heroId", "")),
		})


static func apply_healing(battle: BattleState, unit: Dictionary, amount: float) -> void:
	var hp_val: float = float(unit.get("hp", 0.0))
	if hp_val <= 0.0:
		return
	var max_hp_val: float = float(unit.get("maxHp", 0.0))
	var value: float = minf(amount, max_hp_val - hp_val)
	unit["hp"] = hp_val + value
	var u_side: int = int(unit.get("side", 0))
	var side_stats: Dictionary = battle.stats[u_side]
	side_stats["healed"] = float(side_stats.get("healed", 0.0)) + value
	if value > 1.0:
		battle.emit({
			"type": "heal",
			"side": u_side,
			"lane": int(unit.get("lane", 0)),
			"x": float(unit.get("x", 0.0)),
			"value": int(round(value)),
		})


static func apply_tower_damage(
	battle: BattleState,
	tower: Dictionary,
	amount: float,
	side: int,
) -> void:
	var tower_hp: float = float(tower.get("hp", 0.0))
	if tower_hp <= 0.0 or amount <= 0.0:
		return
	var val: float = minf(tower_hp, amount)
	tower["hp"] = tower_hp - val
	var ss: Dictionary = battle.stats[side]
	ss["damage"] = float(ss.get("damage", 0.0)) + val
	var res_cfg: Dictionary = battle.gameplay.get("resonance", {})
	var res_cap: float = float(res_cfg.get("cap", 100.0))
	var res_struct_gain: float = float(res_cfg.get("structureGain", 2.0))
	battle.resonance[side] = minf(res_cap, battle.resonance[side] + res_struct_gain)
	if float(tower["hp"]) <= 0.0:
		ss["towers"] = int(ss.get("towers", 0)) + 1
		battle.emit({
			"type": "tower",
			"side": int(tower.get("side", 0)),
			"lane": int(tower.get("lane", 0)),
			"x": float(tower.get("x", 0.0)),
			"label": "TRỤ ĐÃ SỤP ĐỔ",
		})


static func apply_core_damage(
	battle: BattleState,
	victim: int,
	lane: int,
	x: float,
	amount: float,
	side: int,
) -> void:
	if amount <= 0.0:
		return
	var core_hp: float = battle.cores[victim]
	var val: float = minf(core_hp, amount)
	battle.cores[victim] = core_hp - val
	var ss: Dictionary = battle.stats[side]
	ss["damage"] = float(ss.get("damage", 0.0)) + val
	battle.emit({
		"type": "core",
		"side": victim,
		"lane": lane,
		"x": x,
		"value": int(round(val)),
	})


