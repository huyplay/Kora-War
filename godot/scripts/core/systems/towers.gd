class_name TowersSystem
extends RefCounted
## Lane tower targeting and attack ticks.


static func update_towers(battle: BattleState) -> void:
	var t_range: float = float(battle.rules.get("towerRange", 4.0))
	var t_cd: float = float(battle.rules.get("towerCooldown", 1.35))
	var t_dmg: float = float(battle.rules.get("towerDamage", 27.0))

	for t: Dictionary in battle.towers:
		if float(t.get("hp", 0.0)) <= 0.0:
			continue
		t["cooldown"] = float(t.get("cooldown", 0.0)) - battle.step_dt
		var t_side: int = int(t.get("side", 0))
		var t_lane: int = int(t.get("lane", 0))
		var t_x: float = float(t.get("x", 0.0))

		var candidates: Array = []
		for u: Dictionary in battle.units:
			if (
				float(u.get("hp", 0.0)) > 0.0
				and int(u.get("side", -1)) != t_side
				and int(u.get("lane", -1)) == t_lane
				and absf(float(u.get("x", 0.0)) - t_x) < t_range
			):
				candidates.append(u)
		if not candidates.is_empty() and float(t["cooldown"]) <= 0.0:
			candidates = StableSort.sort_cmp(candidates, func(a: Dictionary, b: Dictionary) -> float:
				return absf(float(a.get("x", 0.0)) - t_x) - absf(float(b.get("x", 0.0)) - t_x)
			)
			var target: Dictionary = candidates[0] as Dictionary
			t["cooldown"] = t_cd
			DamageSystem.apply_damage(battle, target, t_dmg, t_side)
			battle.emit({
				"type": "projectile",
				"side": t_side,
				"lane": t_lane,
				"x": t_x,
				"toX": float(target.get("x", 0.0)),
			})

