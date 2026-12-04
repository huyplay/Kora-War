class_name SlowEffects
extends RefCounted
## Slow stacking tracker matching TypeScript src/core/systems/slow-effects.ts.


static func refresh_slow_effects(unit: Dictionary, sim_time: float) -> void:
	if not unit.has("slowEffects"):
		return
	var current_list: Array = unit.get("slowEffects", [])
	var kept: Array = []
	var best_found: bool = false
	var best_factor: float = 1.0
	var best_until: float = 0.0
	for effect_var: Variant in current_list:
		var eff: Dictionary = effect_var as Dictionary
		var until_val: float = float(eff.get("until", 0.0))
		if until_val > sim_time + 1e-8:
			kept.append(eff)
			var factor_val: float = float(eff.get("factor", 1.0))
			if not best_found or factor_val < best_factor:
				best_found = true
				best_factor = factor_val
				best_until = until_val
	unit["slowEffects"] = kept
	unit["slowFactor"] = best_factor if best_found else 1.0
	unit["slowUntil"] = best_until if best_found else 0.0


static func apply_slow_effect(unit: Dictionary, factor: float, until: float, sim_time: float) -> void:
	if not unit.has("slowEffects"):
		var init_list: Array = []
		var prev_until: float = float(unit.get("slowUntil", 0.0))
		var prev_factor: float = float(unit.get("slowFactor", 1.0))
		if prev_until > sim_time and prev_factor < 1.0:
			init_list.append({ "factor": prev_factor, "until": prev_until })
		unit["slowEffects"] = init_list
	refresh_slow_effects(unit, sim_time)
	if until > sim_time:
		var list: Array = unit["slowEffects"] as Array
		var matched: bool = false
		for eff_var: Variant in list:
			var eff: Dictionary = eff_var as Dictionary
			if float(eff.get("factor", 1.0)) == factor:
				eff["until"] = maxf(float(eff.get("until", 0.0)), until)
				matched = true
				break
		if not matched:
			list.append({ "factor": factor, "until": until })
	refresh_slow_effects(unit, sim_time)

