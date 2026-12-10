class_name VictorySystem
extends RefCounted
## Overtime decay and deterministic victory resolution.


static func update_victory(battle: BattleState) -> void:
	var overtime_at: float = float(battle.rules.get("overtimeAt", 180.0))
	if battle.time >= overtime_at:
		var base_dmg: float = float(battle.rules.get("overtimeBaseDamage", 8.0))
		var accel: float = float(battle.rules.get("overtimeAcceleration", 0.65))
		var decay: float = (base_dmg + (battle.time - overtime_at) * accel) * battle.step_dt
		battle.cores[0] = maxf(0.0, battle.cores[0] - decay)
		battle.cores[1] = maxf(0.0, battle.cores[1] - decay)

	var match_cfg: Dictionary = battle.gameplay.get("match", {})
	var max_sec: float = float(match_cfg.get("maximumSeconds", 900.0))
	var timed_out: bool = battle.cycling and battle.time >= max_sec
	var any_dead: bool = battle.cores[0] <= 0.0 or battle.cores[1] <= 0.0

	if any_dead or timed_out:
		var dmg0: float = float((battle.stats[0] as Dictionary).get("damage", 0.0))
		var dmg1: float = float((battle.stats[1] as Dictionary).get("damage", 0.0))
		var tie_break: String = str(match_cfg.get("tieBreak", "damage-seeded"))

		if timed_out and not any_dead and battle.cores[0] != battle.cores[1]:
			battle.winner = 0 if battle.cores[0] > battle.cores[1] else 1
		elif battle.cores[0] <= 0.0 and battle.cores[1] <= 0.0:
			if dmg0 == dmg1:
				if tie_break == "damage-player0":
					battle.winner = 0
				else:
					battle.winner = 0 if battle.random() < 0.5 else 1
			else:
				battle.winner = 0 if dmg0 > dmg1 else 1
		elif timed_out:
			if dmg0 == dmg1:
				if tie_break == "damage-player0":
					battle.winner = 0
				else:
					battle.winner = 0 if battle.random() < 0.5 else 1
			else:
				battle.winner = 0 if dmg0 > dmg1 else 1
		else:
			battle.winner = 0 if battle.cores[1] <= 0.0 else 1

		battle.phase = "ended"
		battle.emit({
			"type": "finish",
			"side": int(battle.winner),
			"lane": 1,
			"x": 0.0,
		})

