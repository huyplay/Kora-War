class_name ManaSystem
extends RefCounted
## Mana regeneration and resonance passive gain.


static func update_mana(battle: BattleState) -> void:
	var max_mana: float = float(battle.rules.get("maxMana", 10.0))
	var mana_per_sec: float = float(battle.rules.get("manaPerSecond", 1.05))
	var res_cfg: Dictionary = battle.gameplay.get("resonance", {})
	var res_cap: float = float(res_cfg.get("cap", 100.0))
	var res_passive: float = float(res_cfg.get("passive", 0.75))

	for side: int in [0, 1]:
		var rate: float = battle.buff(side, "", "mana", 1.0)
		battle.mana[side] = minf(max_mana, battle.mana[side] + battle.step_dt * mana_per_sec * rate)
		battle.resonance[side] = minf(res_cap, battle.resonance[side] + battle.step_dt * res_passive)

