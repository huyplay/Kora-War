class_name PacingSystem
extends RefCounted
## Pure arena pacing phase lookup (no Time, no RNG).


static func current_phase(gameplay: Dictionary, time: float) -> Dictionary:
	var arena_cfg: Dictionary = gameplay.get("arena", {}) as Dictionary
	var pacing_cfg: Dictionary = arena_cfg.get("pacing", {}) as Dictionary
	var phases: Array = pacing_cfg.get("phases", []) as Array
	if phases.is_empty():
		return {}
	var best: Dictionary = {}
	var best_from: float = -INF
	for p_var: Variant in phases:
		var p: Dictionary = p_var as Dictionary
		var from_sec: float = float(p.get("fromSec", 0.0))
		if from_sec <= time and from_sec >= best_from:
			best_from = from_sec
			best = p
	return best

