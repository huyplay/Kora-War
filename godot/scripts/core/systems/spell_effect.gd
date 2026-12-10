class_name SpellEffectSystem
extends RefCounted
## Declarative spell effect interpreter matching TypeScript src/core/systems/spell-effect.ts.


static func apply_spell_effect(
	battle: BattleState,
	unit: Dictionary,
	effect: Dictionary,
	side: int,
	scale: float = 1.0,
) -> void:
	var duration: float = float(effect.get("duration", 0.0))
	var until: float = battle.time + duration
	var ignore_active: bool = str(effect.get("stacking", "")) == "ignore-active"
	var kind: String = str(effect.get("kind", ""))
	var amount: float = float(effect.get("amount", 0.0))
	var board_cfg: Dictionary = battle.gameplay.get("board", LaneSpace.DEFAULT_SPACE)

	if kind == "damage":
		DamageSystem.apply_damage(battle, unit, amount * scale, side)
	elif kind == "heal":
		var pct_hp: float = float(effect.get("percentMaxHp", 0.0))
		var max_hp: float = float(unit.get("maxHp", 0.0))
		DamageSystem.apply_healing(battle, unit, (amount + pct_hp * max_hp) * scale)
	elif kind == "shield":
		var cur_sh: float = float(unit.get("shield", 0.0))
		var pct_hp: float = float(effect.get("percentMaxHp", 0.0))
		var max_hp: float = float(unit.get("maxHp", 0.0))
		var new_sh: float = cur_sh + (amount + pct_hp * max_hp) * scale
		var has_cap: bool = effect.has("cap") and effect["cap"] != null
		var has_cap_pct: bool = effect.has("capPercentMaxHp") and effect["capPercentMaxHp"] != null
		if has_cap or has_cap_pct:
			var cap_val: float = INF
			if has_cap:
				cap_val = minf(cap_val, float(effect["cap"]))
			if has_cap_pct:
				cap_val = minf(cap_val, float(effect["capPercentMaxHp"]) * max_hp)
			new_sh = minf(cap_val, new_sh)
		unit["shield"] = new_sh
	elif kind == "push":
		var dir: float = 1.0 if side == 0 else -1.0
		var min_x: float = float(board_cfg.get("minX", -14.0))
		var max_x: float = float(board_cfg.get("maxX", 14.0))
		unit["x"] = clampf(float(unit.get("x", 0.0)) + dir * amount * scale, min_x, max_x)
	elif kind == "slow":
		if not ignore_active or float(unit.get("slowUntil", 0.0)) <= battle.time:
			SlowEffects.apply_slow_effect(unit, amount, until, battle.time)
	elif kind == "stun":
		if not ignore_active or float(unit.get("stunUntil", 0.0)) <= battle.time:
			unit["stunUntil"] = until
	elif kind == "freeze":
		var cur_frozen: float = float(unit.get("frozenUntil", 0.0))
		if not ignore_active or cur_frozen <= battle.time:
			var next_frozen: float = maxf(cur_frozen, until)
			unit["frozenUntil"] = next_frozen
			unit["stunUntil"] = maxf(float(unit.get("stunUntil", 0.0)), next_frozen)
	elif kind == "weaken":
		if not ignore_active or float(unit.get("weakenUntil", 0.0)) <= battle.time:
			unit["weakenUntil"] = until
			unit["weakenFactor"] = amount
	elif kind == "haste":
		if not ignore_active or float(unit.get("hasteUntil", 0.0)) <= battle.time:
			unit["hasteUntil"] = until
			unit["hasteFactor"] = amount

