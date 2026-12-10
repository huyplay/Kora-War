class_name SimulationPipeline
extends RefCounted
## Fixed simulation tick pipeline matching TypeScript src/core/modules/pipeline.ts.


static func update_simulation(battle: BattleState) -> void:
	ManaSystem.update_mana(battle)

	if battle.ai_enabled and battle.time >= battle.ai_at:
		AiHeuristic.run_ai(battle, 1)
		var ai_cfg: Dictionary = battle.gameplay.get("ai", {})
		var interval_key: String = "%sInterval" % battle.difficulty
		var interval: float = float(ai_cfg.get(interval_key, 1.5))
		var jitter: float = float(ai_cfg.get("jitter", 0.5))
		battle.ai_at = battle.time + interval + battle.random() * jitter

	SynergySystem.update_field_synergies(battle)
	UnitsSystem.update_units(battle)
	if battle.tactical:
		SpellsSystem.update_spells(battle)
	TowersSystem.update_towers(battle)

	var alive: Array[Dictionary] = []
	for u: Dictionary in battle.units:
		if float(u.get("hp", 0.0)) > 0.0:
			alive.append(u)
	battle.units = alive

	VictorySystem.update_victory(battle)

