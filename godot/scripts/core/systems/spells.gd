class_name SpellsSystem
extends RefCounted
## Spell validation, casting, and lingering AoE zone updates.


static func validate_spell(
	battle: BattleState,
	side: int,
	spell_id: String,
	lane: int,
	x: float,
	uid: int = -1,
) -> String:
	if side != 0 and side != 1:
		return "Phe không hợp lệ."
	if battle.phase != "playing" or not battle.tactical:
		return "Trận đấu chưa sẵn sàng."
	var board: Dictionary = battle.gameplay.get("board", LaneSpace.DEFAULT_SPACE)
	var min_x: float = float(board.get("minX", -14.0))
	var max_x: float = float(board.get("maxX", 14.0))
	if not LaneSpace.is_lane(lane) or is_nan(x) or is_inf(x) or x < min_x or x > max_x:
		return "Vị trí phép không hợp lệ."
	if not DrawDeck.is_spell_id(spell_id) or not (battle.spell_decks[side] as Array).has(spell_id):
		return "Phép không nằm trong bộ bài."
	if not battle.held(side, spell_id, uid):
		return "Thẻ không còn trên tay."
	var spells_cfg: Dictionary = battle.gameplay.get("spells", {})
	var s: Dictionary = spells_cfg.get(spell_id, {}) as Dictionary
	if not bool(s.get("enabled", false)):
		return "Phép đã bị tắt."
	if battle.mana[side] + 1e-8 < float(s.get("cost", 0.0)):
		return "Chưa đủ mana."
	var cd_map: Dictionary = battle.cooldowns[side]
	if float(cd_map.get(spell_id, 0.0)) > battle.time:
		return "Phép đang hồi."
	return ""


static func cast_spell(
	battle: BattleState,
	side: int,
	spell_id: String,
	lane: int,
	x: float,
	uid: int = -1,
) -> String:
	var err: String = validate_spell(battle, side, spell_id, lane, x, uid)
	if err != "":
		return err
	var spells_cfg: Dictionary = battle.gameplay.get("spells", {})
	var s: Dictionary = spells_cfg[spell_id] as Dictionary
	var cost: float = float(s.get("cost", 0.0))
	battle.mana[side] -= cost
	var side_stats: Dictionary = battle.stats[side]
	side_stats["spent"] = int(side_stats.get("spent", 0)) + int(cost)
	side_stats["skills"] = int(side_stats.get("skills", 0)) + 1
	var cd_map: Dictionary = battle.cooldowns[side]
	cd_map[spell_id] = battle.time + float(s.get("cooldown", 8.0))

	var warn: float = float(s.get("warning", 0.0))
	var dur: float = float(s.get("duration", 0.0))
	battle.spell_zones.append({
		"id": battle.event_id,
		"spellId": str(s.get("id", spell_id)),
		"side": side,
		"lane": lane,
		"x": x,
		"starts": battle.time + warn,
		"ends": battle.time + warn + dur,
	})
	battle.emit({
		"type": "skill",
		"side": side,
		"lane": lane,
		"x": x,
		"label": str(s.get("name", spell_id)),
	})
	battle.consume_card(side, spell_id, uid)
	return ""


static func update_spells(battle: BattleState) -> void:
	var spells_cfg: Dictionary = battle.gameplay.get("spells", {})
	for zone: Dictionary in battle.spell_zones:
		if battle.time + 1e-8 < float(zone.get("starts", 0.0)):
			continue
		var sp_id: String = str(zone.get("spellId", ""))
		var s: Dictionary = spells_cfg.get(sp_id, {}) as Dictionary
		var target_mode: String = str(s.get("target", "enemy"))
		var z_side: int = int(zone.get("side", 0))
		var z_lane: int = int(zone.get("lane", 0))
		var z_x: float = float(zone.get("x", 0.0))
		var z_rad: float = float(s.get("radius", 2.5))
		var z_dur: float = float(s.get("duration", 0.0))
		var eff_scale: float = battle.step_dt if z_dur != 0.0 else 1.0

		var targets: Array[Dictionary] = []
		for u: Dictionary in battle.units:
			if float(u.get("hp", 0.0)) <= 0.0:
				continue
			if int(u.get("lane", -1)) != z_lane:
				continue
			var u_side: int = int(u.get("side", -1))
			var side_ok: bool = (target_mode == "all") or ((u_side == z_side) if target_mode == "ally" else (u_side != z_side))
			if not side_ok:
				continue
			if absf(float(u.get("x", 0.0)) - z_x) <= z_rad:
				targets.append(u)

		var effects_arr: Array = s.get("effects", []) as Array
		for u: Dictionary in targets:
			for eff_var: Variant in effects_arr:
				SpellEffectSystem.apply_spell_effect(battle, u, eff_var as Dictionary, z_side, eff_scale)

		var struct_mult: float = 0.0
		if battle.has_arena and battle.arena.has("spellStructureMultiplier") and battle.arena["spellStructureMultiplier"] != null:
			struct_mult = float(battle.arena["spellStructureMultiplier"])
		if struct_mult > 0.0:
			var dmg_effects: Array[Dictionary] = []
			for eff_var: Variant in effects_arr:
				var eff_d: Dictionary = eff_var as Dictionary
				if str(eff_d.get("kind", "")) == "damage":
					dmg_effects.append(eff_d)
			if not dmg_effects.is_empty():
				var enemy_side: int = 1 - z_side
				var board_cfg: Dictionary = battle.gameplay.get("board", LaneSpace.DEFAULT_SPACE)
				var core_x: float = float(board_cfg.get("coreX", 14.0))
				var enemy_core_x: float = (1.0 if z_side == 0 else -1.0) * core_x
				for tower: Dictionary in battle.towers:
					if (
						int(tower.get("side", -1)) == enemy_side
						and int(tower.get("lane", -1)) == z_lane
						and float(tower.get("hp", 0.0)) > 0.0
						and absf(float(tower.get("x", 0.0)) - z_x) <= z_rad
					):
						for eff_d: Dictionary in dmg_effects:
							var dmg_amt: float = float(eff_d.get("amount", 0.0)) * eff_scale * struct_mult
							DamageSystem.apply_tower_damage(battle, tower, dmg_amt, z_side)
				if battle.cores[enemy_side] > 0.0 and absf(enemy_core_x - z_x) <= z_rad:
					for eff_d: Dictionary in dmg_effects:
						var dmg_amt: float = float(eff_d.get("amount", 0.0)) * eff_scale * struct_mult
						DamageSystem.apply_core_damage(battle, enemy_side, z_lane, enemy_core_x, dmg_amt, z_side)

	var kept: Array[Dictionary] = []
	for z: Dictionary in battle.spell_zones:
		var starts_t: float = float(z.get("starts", 0.0))
		var ends_t: float = float(z.get("ends", 0.0))
		if battle.time + battle.step_dt + 1e-8 < ends_t or battle.time + 1e-8 < starts_t:
			kept.append(z)
	battle.spell_zones = kept

