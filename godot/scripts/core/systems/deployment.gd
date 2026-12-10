class_name DeploymentSystem
extends RefCounted
## Unit validation, star merging (1* -> 2* -> 3*), and unit spawning.


static func validate_deployment(
	battle: BattleState,
	side: int,
	hero_id: String,
	lane: int,
	x: float = INF,
	uid: int = -1,
) -> String:
	var board: Dictionary = battle.gameplay.get("board", LaneSpace.DEFAULT_SPACE)
	var eff_x: float = x
	if is_inf(eff_x):
		var spawn_x: float = float(board.get("spawnX", 12.0))
		eff_x = (-1.0 if side == 0 else 1.0) * spawn_x
	if side != 0 and side != 1:
		return "Phe không hợp lệ."
	if battle.phase != "playing":
		return "Trận đấu chưa sẵn sàng."
	if not LaneSpace.is_lane(lane) or is_nan(eff_x) or is_inf(eff_x):
		return "Vị trí không hợp lệ."
	if not LaneSpace.can_deploy_at(side, eff_x, board):
		return "Triển khai trong vùng sáng bên mình."
	if not battle.heroes.has(hero_id) or not (battle.decks[side] as Array).has(hero_id):
		return "Tướng không nằm trong đội hình."
	var h: Dictionary = battle.heroes[hero_id] as Dictionary
	if not battle.held(side, hero_id, uid):
		return "Thẻ không còn trên tay."
	if battle.mana[side] + 1e-8 < float(h.get("cost", 0)):
		return "Cần %s mana để gọi %s." % [str(h.get("cost", 0)), str(h.get("name", hero_id))]
	var cd_map: Dictionary = battle.cooldowns[side]
	if float(cd_map.get(hero_id, 0.0)) > battle.time:
		return "Thẻ đang hồi. Hãy chọn tướng khác."
	if battle.units.size() >= battle.max_units:
		return "Chiến trường đang đầy quân."
	return ""


static func deploy_unit(
	battle: BattleState,
	side: int,
	hero_id: String,
	lane: int,
	x: float = INF,
	uid: int = -1,
) -> String:
	var board: Dictionary = battle.gameplay.get("board", LaneSpace.DEFAULT_SPACE)
	var eff_x: float = x
	if is_inf(eff_x):
		var spawn_x: float = float(board.get("spawnX", 12.0))
		eff_x = (-1.0 if side == 0 else 1.0) * spawn_x

	var err: String = validate_deployment(battle, side, hero_id, lane, eff_x, uid)
	if err != "":
		return err

	var base: Dictionary = battle.heroes[hero_id] as Dictionary
	var combat_cfg: Dictionary = battle.gameplay.get("combat", {})
	var level_growth: float = float(combat_cfg.get("levelGrowth", 0.05))
	var lvl: int = int(battle.levels.get(hero_id, 1)) if side == 0 else 1
	var mult: float = 1.0 + float(lvl - 1) * level_growth if side == 0 else 1.0

	var base_hp: float = float(base.get("hp", 100.0)) * mult
	var base_atk: float = float(base.get("attack", 10.0)) * mult
	var cost: float = float(base.get("cost", 0.0))

	battle.mana[side] -= cost
	var cd_map: Dictionary = battle.cooldowns[side]
	var card_cd: float = float(battle.rules.get("cardCooldown", 1.8))
	if battle.has_arena:
		var phase: Dictionary = PacingSystem.current_phase(battle.gameplay, battle.time)
		if not phase.is_empty():
			card_cd = float(phase.get("cardCooldown", card_cd))
	cd_map[hero_id] = battle.time + card_cd

	var new_id: int = battle.next_id
	battle.next_id += 1

	var star: int = 1
	var has_star: bool = false
	var scaled_base_hp: float = base_hp
	var scaled_base_atk: float = base_atk

	if battle.has_arena:
		has_star = true
		var stars_cfg: Dictionary = battle.arena.get("stars", {})
		if bool(stars_cfg.get("enabled", false)):
			var need: int = int(stars_cfg.get("mergeCount", 3)) - 1
			var max_star: int = int(stars_cfg.get("maxStar", 3))
			while star < max_star:
				var matches: Array = []
				for u: Dictionary in battle.units:
					if (
						float(u.get("hp", 0.0)) > 0.0
						and int(u.get("side", -1)) == side
						and str(u.get("heroId", "")) == hero_id
						and int(u.get("star", 1)) == star
					):
						matches.append(u)
				matches = StableSort.sort_cmp(matches, func(a: Dictionary, b: Dictionary) -> float:
					return float(int(a.get("id", 0)) - int(b.get("id", 0)))
				)
				if matches.size() < need:
					break
				var consumed: Array = matches.slice(0, need)
				var consumed_ids: Dictionary = {}
				for old_var: Variant in consumed:
					var old_u: Dictionary = old_var as Dictionary
					consumed_ids[int(old_u.get("id", 0))] = true
				var surviving: Array[Dictionary] = []
				for u: Dictionary in battle.units:
					if not consumed_ids.has(int(u.get("id", 0))):
						surviving.append(u)
				battle.units = surviving
				star += 1
				for old_var: Variant in consumed:
					var old_u: Dictionary = old_var as Dictionary
					battle.emit({
						"type": "merge",
						"side": side,
						"lane": int(old_u.get("lane", 0)),
						"x": float(old_u.get("x", 0.0)),
						"toX": eff_x,
						"heroId": hero_id,
						"value": star,
						"targetId": new_id,
					})
		var hp_mults: Array = stars_cfg.get("health", [1.0])
		var atk_mults: Array = stars_cfg.get("attack", [1.0])
		var hp_m: float = float(hp_mults[star - 1]) if (star - 1) < hp_mults.size() else 1.0
		var atk_m: float = float(atk_mults[star - 1]) if (star - 1) < atk_mults.size() else 1.0
		scaled_base_hp = base_hp * hp_m
		scaled_base_atk = base_atk * atk_m

	var max_hp: float = battle.buff(side, hero_id, "health", scaled_base_hp)
	var u: Dictionary = {
		"id": new_id,
		"heroId": hero_id,
		"side": side,
		"lane": lane,
		"x": eff_x,
		"previousX": eff_x,
		"hp": max_hp,
		"maxHp": max_hp,
		"shield": battle.buff(side, hero_id, "shield", 0.0),
		"attack": battle.buff(side, hero_id, "attack", scaled_base_atk),
		"range": float(base.get("range", 1.5)),
		"speed": float(base.get("speed", 2.0)),
		"attackCd": float(combat_cfg.get("initialAttackDelay", 0.5)),
		"skillCd": minf(float(combat_cfg.get("initialSkillDelay", 4.0)), float(base.get("skillCooldown", 8.0))),
		"slowUntil": 0.0,
		"slowFactor": 1.0,
		"stunUntil": 0.0,
		"born": battle.time,
		"attackAt": -10.0,
		"skillAt": -10.0,
		"state": "move",
	}
	if has_star:
		u["star"] = star
		u["baseMaxHp"] = scaled_base_hp
		u["baseAttack"] = scaled_base_atk

	battle.units.append(u)
	if battle.has_arena:
		SynergySystem.update_field_synergies(battle)
		u["shield"] = battle.buff(side, hero_id, "shield", 0.0)

	var side_stats: Dictionary = battle.stats[side]
	side_stats["deployed"] = int(side_stats.get("deployed", 0)) + 1
	side_stats["spent"] = int(side_stats.get("spent", 0)) + int(cost)
	battle.emit({
		"type": "spawn",
		"side": side,
		"lane": lane,
		"x": eff_x,
		"heroId": hero_id,
	})
	battle.consume_card(side, hero_id, uid)
	return ""

