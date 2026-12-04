class_name PulseSystem
extends RefCounted
## Core resonance pulse active ability along one lane.


static func cast_pulse(battle: BattleState, side: int, lane: int) -> String:
	if side != 0 and side != 1:
		return "Phe không hợp lệ."
	if battle.phase != "playing":
		return "Trận đấu chưa sẵn sàng."
	if not LaneSpace.is_lane(lane):
		return "Chọn một đường."
	var r: Dictionary = battle.gameplay.get("resonance", {})
	if not bool(r.get("enabled", true)):
		return "Cộng hưởng đã bị tắt."
	if battle.resonance[side] < float(r.get("cap", 100.0)):
		return "Cộng hưởng chưa đầy. Gây sát thương để tích năng lượng."

	battle.resonance[side] = 0.0
	var ss: Dictionary = battle.stats[side]
	ss["skills"] = int(ss.get("skills", 0)) + 1

	var pulse_dmg: float = float(r.get("damage", 155.0))
	var pulse_stun: float = float(r.get("stun", 1.2))
	var pulse_heal: float = float(r.get("heal", 95.0))

	var affected: Array[Dictionary] = []
	for u: Dictionary in battle.units:
		if int(u.get("lane", -1)) == lane and float(u.get("hp", 0.0)) > 0.0:
			affected.append(u)
	for u: Dictionary in affected:
		if int(u.get("side", -1)) != side:
			DamageSystem.apply_damage(battle, u, pulse_dmg, side)
			u["stunUntil"] = battle.time + pulse_stun
		else:
			DamageSystem.apply_healing(battle, u, pulse_heal)

	battle.emit({
		"type": "pulse",
		"side": side,
		"lane": lane,
		"x": 0.0,
		"label": "CỘNG HƯỞNG LÕI",
	})
	return ""

