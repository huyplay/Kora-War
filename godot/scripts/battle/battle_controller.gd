class_name BattleController
extends Node
## Fixed-20Hz combat coordinator bridging pure BattleSim with 3D ArenaBuilder, UnitViews, VfxPool, CameraRig & AudioBus.

signal state_changed
signal hand_changed
signal match_ended(winner: int)
signal toast(msg: String)
signal event_dispatched(ev: Dictionary)

const SFX_DEPLOY := "res://assets/audio/sfx/deploy.wav"
const SFX_HIT := "res://assets/audio/sfx/hit.wav"
const SFX_MERGE := "res://assets/audio/sfx/merge.wav"
const SFX_TOWER_BOOM := "res://assets/audio/sfx/tower_boom.wav"
const SFX_VICTORY := "res://assets/audio/sfx/victory.wav"
const SFX_SKILL_HERO := "res://assets/audio/sfx/magical_2.ogg"
const SFX_SKILL_SPELL := "res://assets/audio/sfx/magical_3.ogg"

var sim: BattleSim = null
var arena: ArenaBuilder = null
var units_root: Node3D = null
var vfx: VfxPool = null
var camera_rig: CameraRig = null

var speed: float = 1.0
var acc: float = 0.0
var last_event_id: int = 0
var unit_views: Dictionary = {}

var highest_star: int = 1
var deploy_counts: Dictionary = {}
var max_star_by_hero: Dictionary = {}
var hero_damage: Dictionary = {}
var hero_skills: Dictionary = {}
var _telemetry_event_id: int = 0
var _prev_enemy_tower_hp: Dictionary = {}

var _hit_stop_id: int = 0
var _last_hit_sfx_msec: int = 0
var _ended_reported: bool = false
var _seen_merges: Dictionary = {}
var is_online_pvp: bool = false
var is_replay: bool = false
var is_sandbox: bool = false
var sandbox_inf_mana: bool = true
var recorded_commands: Array[Dictionary] = []
var _replay_commands: Array = []
var _replay_cmd_idx: int = 0
var _match_meta: Dictionary = {}


func bind_scene(p_arena: ArenaBuilder, p_units: Node3D, p_vfx: VfxPool, p_cam: CameraRig) -> void:
	arena = p_arena
	units_root = p_units
	vfx = p_vfx
	camera_rig = p_cam


func start_match(
	player_cards: Array = [],
	enemy_cards: Array = [],
	p_seed: int = -1,
	difficulty: String = "",
) -> void:
	_clear_unit_views()
	if vfx != null:
		vfx.clear_all_spell_zones()
	acc = 0.0
	last_event_id = 0
	_telemetry_event_id = 0
	highest_star = 1
	deploy_counts.clear()
	max_star_by_hero.clear()
	_seen_merges.clear()
	hero_damage.clear()
	hero_skills.clear()
	_prev_enemy_tower_hp.clear()
	_seen_merges.clear()
	recorded_commands.clear()
	_replay_commands.clear()
	_replay_cmd_idx = 0
	_ended_reported = false
	is_replay = (Session != null and not Session.active_replay.is_empty() and (QA == null or not QA.active or QA.scenario == "battle-replay"))
	is_sandbox = (not is_replay and ((Session != null and Session.sandbox_mode) or (QA != null and QA.active and QA.scenario == "sandbox")))
	is_online_pvp = (not is_replay and not is_sandbox and PvpClient != null and PvpClient.is_room_active() and (QA == null or not QA.active))

	if is_replay:
		var rep: Dictionary = Session.active_replay
		var rp_deck: Array = rep.get("playerDeck", GameData.default_arena_deck.duplicate()) as Array
		var re_deck: Array = rep.get("enemyDeck", GameData.enemy_arena_deck.duplicate()) as Array
		var r_seed: int = int(rep.get("seed", 2026))
		var r_diff: String = str(rep.get("difficulty", "normal"))
		var r_mull: Array = rep.get("mulligan", []) as Array
		_replay_commands = (rep.get("commands", []) as Array).duplicate(true)
		sim = BattleFactory.arena_battle(rp_deck, GameData.content, r_seed, re_deck, r_diff)
		sim.mulligan(0, r_mull)
		sim.mulligan(1, [])
		sim.start()
	elif is_online_pvp:
		var p_deck_on: Array = Session.get_deck() if Session != null else GameData.default_arena_deck.duplicate()
		var e_deck_on: Array = GameData.enemy_arena_deck.duplicate()
		sim = BattleFactory.arena_battle(p_deck_on, GameData.content, 1, e_deck_on, "normal")
		sim.ai_enabled = false
		sim.phase = "playing"
		if not PvpClient.state_received.is_connected(_on_pvp_state_received):
			PvpClient.state_received.connect(_on_pvp_state_received)
		if not PvpClient.latest_state.is_empty():
			apply_online_state(PvpClient.latest_state)
	elif Session != null and Session.active_battle != null and (Session.active_battle.phase == "ready" or Session.active_battle.phase == "playing"):
		sim = Session.active_battle
		_match_meta = Session.last_match_meta.duplicate(true) if not Session.last_match_meta.is_empty() else {
			"seed": sim.seed_val,
			"playerDeck": Session.get_deck(),
			"enemyDeck": GameData.enemy_arena_deck.duplicate(),
			"difficulty": sim.difficulty,
			"mulligan": [],
		}
		if sim.phase == "ready":
			if not sim.mulligan_done[0]:
				sim.mulligan(0, [])
			if not sim.mulligan_done[1]:
				sim.mulligan(1, [])
			sim.start()
	else:
		var p_deck: Array = player_cards if not player_cards.is_empty() else (Session.get_deck() if Session != null else GameData.default_arena_deck.duplicate())
		var e_deck: Array = enemy_cards if not enemy_cards.is_empty() else GameData.enemy_arena_deck.duplicate()
		var use_seed: int = p_seed if p_seed >= 0 else (Session.match_seed if Session != null else 20261013)
		var use_diff: String = difficulty if difficulty != "" else (Session.match_difficulty if Session != null else "normal")
		sim = BattleFactory.arena_battle(p_deck, GameData.content, use_seed, e_deck, use_diff)
		sim.mulligan(0, [])
		sim.mulligan(1, [])
		sim.start()
		_match_meta = {
			"seed": use_seed,
			"playerDeck": p_deck.duplicate(),
			"enemyDeck": e_deck.duplicate(),
			"difficulty": use_diff,
			"mulligan": [],
		}
		if Session != null:
			Session.active_battle = sim

	if arena != null:
		var board: Dictionary = sim.gameplay.get("board", LaneSpace.DEFAULT_SPACE) as Dictionary
		arena.build(board, vfx)

	if is_sandbox and sim != null:
		sim.ai_enabled = false
		sim.mana[0] = float(sim.rules.get("maxMana", 10.0))
		sim.cooldowns[0].clear()
		sim.resonance[0] = float((sim.gameplay.get("resonance", {}) as Dictionary).get("cap", 100.0))

	sync_views(1.0)
	state_changed.emit()
	hand_changed.emit()


func advance(delta: float) -> void:
	if sim == null:
		return
	if is_online_pvp:
		sync_views(1.0)
		state_changed.emit()
		if sim.phase == "ended" and not _ended_reported:
			_finish_match()
		return
	if sim.phase != "playing":
		return
	acc += delta * speed
	while acc + 1e-9 >= sim.step_dt and sim.phase == "playing":
		if is_sandbox and sandbox_inf_mana:
			sim.mana[0] = float(sim.rules.get("maxMana", 10.0))
			sim.cooldowns[0].clear()
			sim.resonance[0] = float((sim.gameplay.get("resonance", {}) as Dictionary).get("cap", 100.0))
		if is_replay:
			_apply_due_replay_commands()
		sim.step()
		acc = maxf(0.0, acc - sim.step_dt)
		track_tick_telemetry()
		_consume_events()
		if is_sandbox and sim.phase == "ended":
			sandbox_reset_structures(false)
			toast.emit("🎯 Đã sập Thành mục tiêu! Đã tự hồi đầy Trụ & Thành để tập tiếp.")
	var alpha: float = clampf(acc / sim.step_dt, 0.0, 1.0)
	sync_views(alpha)
	state_changed.emit()
	if sim.phase == "ended" and not _ended_reported:
		_finish_match()


func _exit_tree() -> void:
	_hit_stop_id += 1
	Engine.time_scale = 1.0
	if PvpClient != null and PvpClient.state_received.is_connected(_on_pvp_state_received):
		PvpClient.state_received.disconnect(_on_pvp_state_received)


func sync_views(alpha: float) -> void:
	if sim == null:
		return
	if units_root != null:
		var active_ids: Dictionary = {}
		for u: Dictionary in sim.units:
			var uid: int = int(u.get("id", 0))
			active_ids[uid] = true
			if not unit_views.has(uid):
				var uv: UnitView = UnitView.new()
				uv.name = "Unit_%d" % uid
				units_root.add_child(uv)
				uv.bind(u, vfx)
				unit_views[uid] = uv
			else:
				(unit_views[uid] as UnitView).sync(u, alpha, sim.lanes)

		for existing_id: Variant in unit_views.keys():
			if not active_ids.has(existing_id):
				var dying_uv: UnitView = unit_views[existing_id] as UnitView
				unit_views.erase(existing_id)
				if dying_uv != null and is_instance_valid(dying_uv):
					dying_uv.die()

	if camera_rig != null and not sim.units.is_empty():
		var sum_x: float = 0.0
		var w_sum: float = 0.0
		for u_cam: Dictionary in sim.units:
			var w_u: float = 2.2 if str(u_cam.get("state", "")) == "attack" else 0.7
			sum_x += float(u_cam.get("x", 0.0)) * w_u
			w_sum += w_u
		camera_rig.set_combat_focus_x(sum_x / maxf(0.01, w_sum), w_sum > 0.5)
	elif camera_rig != null:
		camera_rig.set_combat_focus_x(0.0, false)

	if arena != null:
		for t: Dictionary in sim.towers:
			var tid: String = str(t.get("id", ""))
			var fallback_key: String = "%d-%d" % [int(t.get("side", 0)), int(t.get("lane", 0))]
			var use_key: String = tid if arena.tower_views.has(tid) else fallback_key
			if arena.tower_views.has(use_key):
				var tv: StructureView = arena.tower_views[use_key] as StructureView
				tv.update_hp(float(t.get("hp", 0.0)), float(t.get("maxHp", 400.0)))
		for side: int in [0, 1]:
			if arena.core_views.has(side):
				var cv: StructureView = arena.core_views[side] as StructureView
				cv.update_hp(sim.cores[side], sim.max_core)

	if vfx != null:
		var live_zones: Dictionary = {}
		for z: Dictionary in sim.spell_zones:
			var zid: int = int(z.get("id", 0))
			live_zones[zid] = z
			var sp_id: String = str(z.get("spellId", "wind"))
			var sp_cfg: Dictionary = (sim.gameplay.get("spells", {}) as Dictionary).get(sp_id, {}) as Dictionary
			var col: Color = Color(str(sp_cfg.get("color", "#38BDF8")))
			var z_lane: int = clampi(int(z.get("lane", 1)), 0, sim.lanes.size() - 1)
			var pos: Vector3 = Vector3(float(z.get("x", 0.0)), 0.0, sim.lanes[z_lane])
			vfx.spell_telegraph(zid, pos, float(sp_cfg.get("radius", 2.5)), col, float(sp_cfg.get("warning", 0.4)))
			if sim.time + 1e-8 >= float(z.get("starts", 0.0)):
				vfx.spell_activate(zid, sp_id)
		for old_zid: Variant in vfx.active_spell_zone_ids():
			if not live_zones.has(old_zid):
				vfx.spell_clear(int(old_zid))


func command_play_card(uid: int, world: Vector3) -> String:
	if is_replay:
		return "Đang ở chế độ xem lại Replay."
	if sim == null or sim.phase != "playing":
		return "Trận đấu chưa sẵn sàng."
	var card: Dictionary = _find_hand_card(0, uid)
	if card.is_empty():
		return "Thẻ không còn trên tay."
	var cid: String = str(card.get("id", ""))
	var board: Dictionary = sim.gameplay.get("board", LaneSpace.DEFAULT_SPACE) as Dictionary
	var err: String = ""
	if DrawDeck.is_spell_id(cid):
		var lane: int = LaneSpace.nearest_lane(world.z)
		var min_x: float = float(board.get("minX", -14.0))
		var max_x: float = float(board.get("maxX", 14.0))
		var cx: float = clampf(world.x, min_x, max_x)
		if is_online_pvp:
			var c_err: String = sim.can_cast(0, cid, lane, cx, uid)
			if c_err != "":
				return c_err
			_send_online_play(cid, uid, lane, cx)
			return ""
		err = sim.cast(0, cid, lane, cx, uid)
		if err == "" and not is_replay and not is_online_pvp:
			recorded_commands.append({ "tick": sim.tick, "type": "spell", "cid": cid, "uid": uid, "lane": lane, "x": cx })
	else:
		var pick_res: Dictionary = LaneSpace.pick_deployment(world.x, world.z, 0, board)
		if not bool(pick_res.get("valid", false)):
			return "Triển khai trong vùng sáng bên mình."
		var p_lane: int = int(pick_res["lane"])
		if is_online_pvp:
			var p_err: String = sim.can_play(0, cid, p_lane, world.x, uid)
			if p_err != "":
				return p_err
			deploy_counts[cid] = int(deploy_counts.get(cid, 0)) + 1
			if not max_star_by_hero.has(cid):
				max_star_by_hero[cid] = 1
			_send_online_play(cid, uid, p_lane, world.x)
			return ""
		err = sim.play(0, cid, p_lane, world.x, uid)
		if err == "":
			deploy_counts[cid] = int(deploy_counts.get(cid, 0)) + 1
			if not max_star_by_hero.has(cid):
				max_star_by_hero[cid] = 1
			if not is_replay and not is_online_pvp:
				recorded_commands.append({ "tick": sim.tick, "type": "play", "cid": cid, "uid": uid, "lane": p_lane, "x": world.x })

	if err == "":
		track_tick_telemetry()
		_consume_events()
		sync_views(clampf(acc / sim.step_dt, 0.0, 1.0))
		hand_changed.emit()
		state_changed.emit()
	return err


func command_pulse(world: Vector3) -> String:
	if is_replay:
		return "Đang ở chế độ xem lại Replay."
	if sim == null or sim.phase != "playing":
		return "Trận đấu chưa sẵn sàng."
	var lane: int = LaneSpace.nearest_lane(world.z)
	if is_online_pvp:
		_send_online_pulse(lane)
		return ""
	var err: String = sim.pulse(0, lane)
	if err == "":
		if not is_replay and not is_online_pvp:
			recorded_commands.append({ "tick": sim.tick, "type": "pulse", "lane": lane })
		_consume_events()
		state_changed.emit()
	return err


func _apply_due_replay_commands() -> void:
	if sim == null:
		return
	while _replay_cmd_idx < _replay_commands.size():
		var cmd: Dictionary = _replay_commands[_replay_cmd_idx] as Dictionary
		if int(cmd.get("tick", 999999)) > sim.tick:
			break
		_replay_cmd_idx += 1
		var ctype: String = str(cmd.get("type", ""))
		var cid: String = str(cmd.get("cid", ""))
		var cuid: int = int(cmd.get("uid", -1))
		var clane: int = int(cmd.get("lane", 1))
		var cx: float = float(cmd.get("x", -10.0))
		if ctype == "play":
			if sim.play(0, cid, clane, cx, cuid) == "":
				deploy_counts[cid] = int(deploy_counts.get(cid, 0)) + 1
				if not max_star_by_hero.has(cid):
					max_star_by_hero[cid] = 1
		elif ctype == "spell":
			sim.cast(0, cid, clane, cx, cuid)
		elif ctype == "pulse":
			sim.pulse(0, clane)


func _send_online_play(cid: String, uid: int, lane: int, x: float) -> void:
	if PvpClient == null:
		return
	var err: String = await PvpClient.send_play(cid, uid, lane, x)
	if err != "" and is_inside_tree():
		toast.emit(err)


func _send_online_pulse(lane: int) -> void:
	if PvpClient == null:
		return
	var err: String = await PvpClient.send_pulse(lane)
	if err != "" and is_inside_tree():
		toast.emit(err)


func _on_pvp_state_received(st: Dictionary, _pkt: Dictionary) -> void:
	apply_online_state(st)


func apply_online_state(st: Dictionary) -> void:
	if sim == null or st.is_empty():
		return
	sim.tick = int(st.get("tick", sim.tick))
	sim.time = float(st.get("time", sim.time))
	sim.phase = str(st.get("phase", sim.phase))
	sim.winner = st.get("winner", null)

	var m_arr: Variant = st.get("mana", null)
	if m_arr is Array and (m_arr as Array).size() >= 2:
		sim.mana[0] = float((m_arr as Array)[0])
		sim.mana[1] = float((m_arr as Array)[1])
	var c_arr: Variant = st.get("cores", null)
	if c_arr is Array and (c_arr as Array).size() >= 2:
		sim.cores[0] = float((c_arr as Array)[0])
		sim.cores[1] = float((c_arr as Array)[1])
	var r_arr: Variant = st.get("resonance", null)
	if r_arr is Array and (r_arr as Array).size() >= 2:
		sim.resonance[0] = float((r_arr as Array)[0])
		sim.resonance[1] = float((r_arr as Array)[1])

	if st.get("stats", null) is Array and (st["stats"] as Array).size() >= 2:
		sim.stats.clear()
		sim.stats.append(((st["stats"] as Array)[0] as Dictionary).duplicate(true))
		sim.stats.append(((st["stats"] as Array)[1] as Dictionary).duplicate(true))
	if st.get("cooldowns", null) is Array and (st["cooldowns"] as Array).size() >= 2:
		sim.cooldowns.clear()
		sim.cooldowns.append(((st["cooldowns"] as Array)[0] as Dictionary).duplicate(true))
		sim.cooldowns.append(((st["cooldowns"] as Array)[1] as Dictionary).duplicate(true))
	if st.get("synergies", null) is Array and (st["synergies"] as Array).size() >= 2:
		sim.synergies.clear()
		sim.synergies.append(((st["synergies"] as Array)[0] as Dictionary).duplicate(true))
		sim.synergies.append(((st["synergies"] as Array)[1] as Dictionary).duplicate(true))

	if st.get("units", null) is Array:
		sim.units.clear()
		for u_var: Variant in (st["units"] as Array):
			sim.units.append((u_var as Dictionary).duplicate(true))
	if st.get("towers", null) is Array:
		sim.towers.clear()
		for t_var: Variant in (st["towers"] as Array):
			sim.towers.append((t_var as Dictionary).duplicate(true))
	if st.get("spellZones", null) is Array:
		sim.spell_zones.clear()
		for z_var: Variant in (st["spellZones"] as Array):
			sim.spell_zones.append((z_var as Dictionary).duplicate(true))
	if st.get("events", null) is Array:
		sim.events.clear()
		for ev_var: Variant in (st["events"] as Array):
			sim.events.append((ev_var as Dictionary).duplicate(true))

	if st.get("hands", null) is Array and (st["hands"] as Array).size() >= 1:
		(sim.hands[0] as Array).clear()
		for h_var: Variant in ((st["hands"] as Array)[0] as Array):
			(sim.hands[0] as Array).append((h_var as Dictionary).duplicate(true))
		var opp_cnt: int = int(st.get("opponentHandCount", 6))
		(sim.hands[1] as Array).clear()
		for oi: int in range(opp_cnt):
			(sim.hands[1] as Array).append({ "id": "solan", "uid": oi })

	track_tick_telemetry()
	_consume_events()
	sync_views(1.0)
	hand_changed.emit()
	state_changed.emit()
	if sim.phase == "ended" and not _ended_reported:
		_finish_match()


func preview_card(uid: int, world: Vector3) -> Dictionary:
	if sim == null:
		return { "valid": false, "lane": 1, "x": 0.0, "error": "Chưa có trận.", "radius": 0.0, "is_spell": false }
	var card: Dictionary = _find_hand_card(0, uid)
	if card.is_empty():
		return { "valid": false, "lane": 1, "x": 0.0, "error": "Không tìm thấy thẻ.", "radius": 0.0, "is_spell": false }
	var cid: String = str(card.get("id", ""))
	var board: Dictionary = sim.gameplay.get("board", LaneSpace.DEFAULT_SPACE) as Dictionary
	if DrawDeck.is_spell_id(cid):
		var lane: int = LaneSpace.nearest_lane(world.z)
		var min_x: float = float(board.get("minX", -14.0))
		var max_x: float = float(board.get("maxX", 14.0))
		var cx: float = clampf(world.x, min_x, max_x)
		var err: String = sim.can_cast(0, cid, lane, cx, uid)
		var sp_cfg: Dictionary = (sim.gameplay.get("spells", {}) as Dictionary).get(cid, {}) as Dictionary
		var rad: float = float(sp_cfg.get("radius", 2.5))
		var friendly_spell: bool = (cid == "heal" or cid == "shield")
		var targets: Array[Dictionary] = []
		var lz: float = LaneSpace.LANES[clampi(lane, 0, 2)]
		for u_t: Dictionary in sim.units:
			if int(u_t.get("lane", -1)) != lane:
				continue
			var ux: float = float(u_t.get("x", 0.0))
			if absf(ux - cx) <= rad + 0.35:
				var is_ally: bool = int(u_t.get("side", 1)) == 0
				if (friendly_spell and is_ally) or (not friendly_spell and not is_ally):
					targets.append({ "pos": Vector3(ux, 0.0, lz), "friendly": is_ally })
		if not friendly_spell:
			for tw_t: Dictionary in sim.towers:
				if int(tw_t.get("side", 0)) == 1 and int(tw_t.get("lane", -1)) == lane and float(tw_t.get("hp", 0.0)) > 0.0:
					var tx: float = float(tw_t.get("x", 9.0))
					if absf(tx - cx) <= rad + 0.65:
						targets.append({ "pos": Vector3(tx, 0.0, lz), "friendly": false })
		return {
			"valid": err == "",
			"lane": lane,
			"x": cx,
			"error": err,
			"radius": rad,
			"color": Color(str(sp_cfg.get("color", "#38BDF8"))),
			"is_spell": true,
			"spell_id": cid,
			"targets": targets,
		}
	var pick_res: Dictionary = LaneSpace.pick_deployment(world.x, world.z, 0, board)
	var p_lane: int = int(pick_res["lane"])
	var h_err: String = "Triển khai trong vùng sáng bên mình." if not bool(pick_res["valid"]) else sim.can_play(0, cid, p_lane, world.x, uid)
	var h_cfg: Dictionary = GameData.get_hero(cid) if GameData != null else {}
	var atk_range: float = float(h_cfg.get("range", 1.5))
	var has_merge: bool = false
	var merge_pos: Vector3 = Vector3.ZERO
	var merge_star: int = 2
	var best_m_dist: float = 999.0
	for u_m: Dictionary in sim.units:
		if int(u_m.get("side", -1)) == 0 and int(u_m.get("lane", -1)) == p_lane and str(u_m.get("heroId", "")) == cid:
			var u_star: int = int(u_m.get("star", 1))
			if u_star < 3:
				var ux_m: float = float(u_m.get("x", 0.0))
				var dm: float = absf(ux_m - world.x)
				if dm < best_m_dist:
					best_m_dist = dm
					has_merge = true
					merge_star = u_star + 1
					merge_pos = Vector3(ux_m, 0.0, LaneSpace.LANES[clampi(p_lane, 0, 2)])
	return {
		"valid": h_err == "",
		"lane": p_lane,
		"x": world.x,
		"error": h_err,
		"radius": 0.0,
		"is_spell": false,
		"hero_id": cid,
		"range": atk_range,
		"has_merge": has_merge,
		"merge_pos": merge_pos,
		"merge_star": merge_star,
	}


func surrender() -> void:
	if sim == null or _ended_reported:
		return
	if is_online_pvp and PvpClient != null:
		PvpClient.leave_room()
	sim.winner = 1
	sim.phase = "ended"
	_finish_match()


func _find_hand_card(side: int, uid: int) -> Dictionary:
	if sim == null or side >= sim.hands.size():
		return {}
	for c_var: Variant in sim.hands[side]:
		var c: Dictionary = c_var as Dictionary
		if int(c.get("uid", -1)) == uid:
			return c
	return {}


func _consume_events() -> void:
	if sim == null:
		return
	for ev: Dictionary in sim.events:
		var ev_id: int = int(ev.get("id", 0))
		if ev_id <= last_event_id:
			continue
		last_event_id = ev_id
		_dispatch_event(ev)
		event_dispatched.emit(ev)


func _dispatch_event(ev: Dictionary) -> void:
	var kind: String = str(ev.get("type", ""))
	var ev_side: int = int(ev.get("side", 0))
	var ev_lane: int = clampi(int(ev.get("lane", 1)), 0, sim.lanes.size() - 1)
	var lane_z: float = sim.lanes[ev_lane]
	var pos: Vector3 = Vector3(float(ev.get("x", 0.0)), 0.0, lane_z)
	var hero_id: String = str(ev.get("heroId", ""))
	var team_col: Color = Color("#38BDF8") if ev_side == 0 else Color("#FB7185")

	match kind:
		"spawn":
			if vfx != null:
				vfx.spawn_ring(pos, team_col)
				vfx.deploy_dust(pos, team_col)
			if AudioBus != null:
				AudioBus.play_sfx(SFX_DEPLOY)
				AudioBus.play_archetype_sfx("deploy_drop", 0.06, -5.0)
		"hit":
			if vfx != null:
				vfx.damage_number(pos, int(ev.get("value", 0)), "damage")
				vfx.hit_spark(pos, Color("#FDE68A"))
			var now_ms: int = Time.get_ticks_msec()
			if AudioBus != null and now_ms - _last_hit_sfx_msec >= 100:
				_last_hit_sfx_msec = now_ms
				AudioBus.play_sfx(SFX_HIT, 0.1, -8.0)
		"heal":
			if vfx != null:
				vfx.damage_number(pos, int(ev.get("value", 0)), "heal")
		"projectile":
			if vfx != null:
				var to_pos: Vector3 = Vector3(float(ev.get("toX", ev.get("x", 0.0))), 0.0, lane_z)
				if hero_id == "":
					# Tower Arcane Bastion Cannon Shot fired from crown of the 3D Tower!
					var muzzle: Vector3 = pos + Vector3(0.0, 3.65, 0.0)
					if arena != null:
						var tkey: String = "%d-%d" % [ev_side, ev_lane]
						if arena.tower_views.has(tkey):
							var firing_tv: StructureView = arena.tower_views[tkey] as StructureView
							firing_tv.play_fire_pulse()
							muzzle = firing_tv.turret_muzzle_world_pos()
					vfx.tower_cannon_shot(muzzle, to_pos, ev_side)
					if AudioBus != null:
						AudioBus.play_archetype_sfx("tower_shot", 0.06, -6.5)
				else:
					var p_col: Color = VfxPool.origin_color_for_hero(hero_id, Color("#38BDF8"))
					vfx.ranged_projectile(pos, to_pos, hero_id, p_col)
		"skill":
			if vfx != null and hero_id != "":
				var s_to: Vector3 = Vector3(float(ev.get("toX", ev.get("x", 0.0))), 0.0, lane_z)
				var sk_lbl: String = str(ev.get("label", ""))
				vfx.hero_skill_vfx(hero_id, pos, s_to, ev_side, sk_lbl)
			if camera_rig != null and hero_id != "":
				camera_rig.add_trauma(0.14)
				camera_rig.punch_in(pos, 0.955, 0.24)
			if AudioBus != null:
				AudioBus.play_sfx(SFX_SKILL_HERO if hero_id != "" else SFX_SKILL_SPELL, 0.06, -5.0)
				if hero_id != "":
					AudioBus.play_archetype_sfx("ult_cast", 0.04, -4.5)
					AudioBus.duck_bgm(-4.5, 0.22)
		"merge":
			var new_star: int = int(ev.get("value", 2))
			if ev_side == 0:
				highest_star = maxi(highest_star, new_star)
				if hero_id != "":
					max_star_by_hero[hero_id] = maxi(int(max_star_by_hero.get(hero_id, 1)), new_star)
			var to_pos: Vector3 = Vector3(float(ev.get("toX", ev.get("x", 0.0))), 0.0, lane_z)
			if vfx != null:
				vfx.merge_beam(pos, to_pos)
			var target_id: int = int(ev.get("targetId", 0))
			var merge_key: String = "%d_%d" % [target_id, new_star]
			var first_for_target: bool = target_id <= 0 or not _seen_merges.has(merge_key)
			if target_id > 0:
				_seen_merges[merge_key] = true
			if first_for_target:
				if vfx != null:
					vfx.star_up_vfx(to_pos, new_star)
				if AudioBus != null:
					AudioBus.play_sfx(SFX_MERGE, 0.04, -2.0)
					if new_star >= 3:
						AudioBus.play_archetype_sfx("star_up_3", 0.03, -2.5)
						AudioBus.play_archetype_sfx("banner_horn", 0.02, -3.5)
						AudioBus.duck_bgm(-6.0, 0.35)
				if camera_rig != null:
					if new_star >= 3:
						camera_rig.add_trauma(0.35)
						camera_rig.punch_in(to_pos, 0.94, 0.24)
					else:
						camera_rig.add_trauma(0.22)
				if new_star >= 3:
					_trigger_hit_stop(0.05)
				if target_id > 0 and unit_views.has(target_id):
					var m_uv: UnitView = unit_views[target_id] as UnitView
					if m_uv != null and is_instance_valid(m_uv):
						m_uv.play_star_up_bounce(new_star)
		"death":
			if vfx != null:
				vfx.death_soul_burst(pos, ev_side)
		"tower":
			if vfx != null:
				vfx.big_burst(pos)
			if AudioBus != null:
				AudioBus.play_sfx(SFX_TOWER_BOOM, 0.05, -2.0)
				AudioBus.play_archetype_sfx("banner_horn", 0.03, -4.5)
				AudioBus.duck_bgm(-7.0, 0.42)
			if camera_rig != null:
				camera_rig.add_trauma(0.8)
			_trigger_hit_stop(0.08)
		"core":
			if vfx != null:
				vfx.damage_number(pos + Vector3(0.0, 1.4, 0.0), int(ev.get("value", 0)), "core")
				var c_col: Color = Color("#38BDF8") if ev_side == 0 else Color("#EF4444")
				vfx.spawn_dome(pos, c_col, 1.95, 0.36)
				vfx.spawn_ring(pos, Color("#FACC15"), 2.2, 0.38)
			if camera_rig != null:
				camera_rig.add_trauma(0.22)
			if AudioBus != null:
				AudioBus.play_archetype_sfx("core_hit", 0.04, -5.5)
		"pulse":
			if vfx != null:
				vfx.pulse_wave(lane_z, ev_side)
			if camera_rig != null:
				camera_rig.add_trauma(0.4)
			if AudioBus != null:
				AudioBus.play_sfx(SFX_SKILL_SPELL, 0.05, -2.0)
		"finish":
			if AudioBus != null and ev_side == 0:
				AudioBus.play_sfx(SFX_VICTORY, 0.0, -2.0)


func _trigger_hit_stop(dur: float) -> void:
	if (QA != null and QA.active) or OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		return
	if not is_inside_tree():
		return
	_hit_stop_id += 1
	var my_id: int = _hit_stop_id
	Engine.time_scale = 0.05
	await get_tree().create_timer(dur, true, false, true).timeout
	if is_inside_tree() and my_id == _hit_stop_id:
		Engine.time_scale = 1.0


func track_tick_telemetry() -> void:
	if sim == null:
		return
	for t_tw: Dictionary in sim.towers:
		if int(t_tw.get("side", 0)) == 1:
			var t_lane: int = int(t_tw.get("lane", 0))
			var cur_thp: float = maxf(0.0, float(t_tw.get("hp", 0.0)))
			if _prev_enemy_tower_hp.has(t_lane):
				var drop: float = float(_prev_enemy_tower_hp[t_lane]) - cur_thp
				if drop > 0.1:
					_credit_lane_attacker(t_lane, float(t_tw.get("x", 9.0)), drop)
			_prev_enemy_tower_hp[t_lane] = cur_thp

	for ev: Dictionary in sim.events:
		var eid: int = int(ev.get("id", 0))
		if eid <= _telemetry_event_id:
			continue
		_telemetry_event_id = eid
		var tp: String = str(ev.get("type", ""))
		var eside: int = int(ev.get("side", -1))
		var elane: int = int(ev.get("lane", 0))
		var hid: String = str(ev.get("heroId", ""))
		if tp == "spawn" and eside == 0 and hid != "":
			deploy_counts[hid] = maxi(int(deploy_counts.get(hid, 0)), 1)
			if not max_star_by_hero.has(hid):
				max_star_by_hero[hid] = 1
			if not hero_damage.has(hid):
				hero_damage[hid] = 0.0
		elif tp == "merge" and eside == 0:
			var nstar: int = int(ev.get("value", 2))
			highest_star = maxi(highest_star, nstar)
			if hid != "":
				max_star_by_hero[hid] = maxi(int(max_star_by_hero.get(hid, 1)), nstar)
		elif tp == "skill" and eside == 0 and hid != "":
			hero_skills[hid] = int(hero_skills.get(hid, 0)) + 1
		elif tp == "hit" and eside == 0:
			_credit_lane_attacker(elane, float(ev.get("x", 0.0)), float(ev.get("value", 0)))
		elif tp == "core" and eside == 1:
			_credit_lane_attacker(elane, float(ev.get("x", 14.0)), float(ev.get("value", 0)))


func _credit_lane_attacker(lane: int, target_x: float, val: float) -> void:
	if val <= 0.0 or sim == null:
		return
	var best_hid: String = ""
	var best_score: float = -9999.0
	for u: Dictionary in sim.units:
		if int(u.get("side", -1)) != 0 or int(u.get("lane", -1)) != lane:
			continue
		var hid: String = str(u.get("heroId", ""))
		if hid == "":
			continue
		var dt_atk: float = absf(sim.time - float(u.get("lastAttackAt", -99.0)))
		var dt_sk: float = absf(sim.time - float(u.get("lastSkillAt", -99.0)))
		var recent_bonus: float = 50.0 if (dt_atk <= 0.11 or dt_sk <= 0.11) else 0.0
		var dist_pen: float = absf(target_x - float(u.get("x", 0.0)))
		var sc: float = recent_bonus - dist_pen
		if sc > best_score:
			best_score = sc
			best_hid = hid
	if best_hid != "":
		hero_damage[best_hid] = float(hero_damage.get(best_hid, 0.0)) + val


func get_hero_breakdown() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var seen: Dictionary = {}
	for k: Variant in hero_damage.keys():
		seen[str(k)] = true
	for k2: Variant in deploy_counts.keys():
		seen[str(k2)] = true
	for hid_var: Variant in seen.keys():
		var hid: String = str(hid_var)
		if hid == "" or DrawDeck.is_spell_id(hid):
			continue
		var dmg_i: int = int(round(float(hero_damage.get(hid, 0.0))))
		var st_i: int = int(max_star_by_hero.get(hid, 1))
		var sk_i: int = int(hero_skills.get(hid, 0))
		var dp_i: int = int(deploy_counts.get(hid, 1))
		rows.append({
			"heroId": hid,
			"damage": dmg_i,
			"star": st_i,
			"skills": sk_i,
			"deployed": dp_i,
		})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da: int = int(a.get("damage", 0))
		var db: int = int(b.get("damage", 0))
		if da != db:
			return da > db
		return int(a.get("star", 1)) > int(b.get("star", 1))
	)
	return rows


func _finish_match() -> void:
	_ended_reported = true
	_hit_stop_id += 1
	Engine.time_scale = 1.0
	var win_side: int = int(sim.winner) if sim.winner != null else 1
	if camera_rig != null:
		camera_rig.play_victory_focus(Vector3(14.0 if win_side == 0 else -14.0, 0.8, 0.0))
	var breakdown: Array[Dictionary] = get_hero_breakdown()
	var mvp_hero: String = _pick_mvp_hero()
	var mvp_dmg: float = float((sim.stats[0] as Dictionary).get("damage", 0.0))
	if not breakdown.is_empty():
		mvp_hero = str(breakdown[0].get("heroId", mvp_hero))
		if int(breakdown[0].get("damage", 0)) > 0:
			mvp_dmg = float(breakdown[0].get("damage", 0))
	var tiers: Array[Dictionary] = SynergySystem.active_arena_tiers(sim, 0)
	if Session != null:
		if is_replay:
			Session.active_replay = {}
		else:
			if not is_online_pvp and not _match_meta.is_empty():
				var rep_entry: Dictionary = _match_meta.duplicate(true)
				rep_entry["commands"] = recorded_commands.duplicate(true)
				rep_entry["winner"] = win_side
				rep_entry["mvpHero"] = mvp_hero
				rep_entry["mvpDamage"] = int(round(mvp_dmg))
				rep_entry["highestStar"] = highest_star
				rep_entry["towers"] = int((sim.stats[0] as Dictionary).get("towers", 0))
				rep_entry["kills"] = int((sim.stats[0] as Dictionary).get("kills", 0))
				rep_entry["durationSec"] = int(round(sim.time))
				Session.add_replay_history(rep_entry)
			Session.record_match_result(win_side, sim.stats, highest_star, mvp_hero, mvp_dmg, tiers, breakdown)
	match_ended.emit(win_side)


func _pick_mvp_hero() -> String:
	var best_id: String = ""
	var best_star: int = 0
	var best_cnt: int = -1
	for hid_var: Variant in sim.decks[0]:
		var hid: String = str(hid_var)
		var st: int = int(max_star_by_hero.get(hid, 1))
		var cnt: int = int(deploy_counts.get(hid, 0))
		if cnt > 0 and (st > best_star or (st == best_star and cnt > best_cnt)):
			best_star = st
			best_cnt = cnt
			best_id = hid
	if best_id == "" and not (sim.decks[0] as Array).is_empty():
		best_id = str(sim.decks[0][0])
	return best_id


func _clear_unit_views() -> void:
	for k: Variant in unit_views.keys():
		var uv: UnitView = unit_views[k] as UnitView
		if uv != null and is_instance_valid(uv):
			uv.queue_free()
	unit_views.clear()


func sandbox_spawn_hero(side: int, hero_id: String, star_lv: int = 1, lane: int = 1, custom_x: float = INF) -> int:
	if sim == null or not sim.heroes.has(hero_id):
		return -1
	var eff_side: int = clampi(side, 0, 1)
	var eff_lane: int = clampi(lane, 0, sim.lanes.size() - 1)
	var eff_star: int = clampi(star_lv, 1, 3)
	var board: Dictionary = sim.gameplay.get("board", LaneSpace.DEFAULT_SPACE) as Dictionary
	var spawn_x: float = float(board.get("spawnX", 12.0)) * 0.72
	var eff_x: float = custom_x if not is_inf(custom_x) else ((-1.0 if eff_side == 0 else 1.0) * spawn_x)

	var base: Dictionary = sim.heroes[hero_id] as Dictionary
	var combat_cfg: Dictionary = sim.gameplay.get("combat", {}) as Dictionary
	var lvl: int = Session.get_card_level(hero_id) if (eff_side == 0 and Session != null) else 1
	var lv_mult: float = 1.0 + float(lvl - 1) * float(combat_cfg.get("levelGrowth", 0.05))
	var stars_cfg: Dictionary = sim.arena.get("stars", {}) as Dictionary
	var hp_mults: Array = stars_cfg.get("health", [1.0, 1.8, 3.24]) as Array
	var atk_mults: Array = stars_cfg.get("attack", [1.0, 1.75, 3.0]) as Array
	var hp_m: float = float(hp_mults[eff_star - 1]) if (eff_star - 1) < hp_mults.size() else pow(1.8, float(eff_star - 1))
	var atk_m: float = float(atk_mults[eff_star - 1]) if (eff_star - 1) < atk_mults.size() else pow(1.75, float(eff_star - 1))

	var scaled_hp: float = float(base.get("hp", 100.0)) * lv_mult * hp_m
	var scaled_atk: float = float(base.get("attack", 15.0)) * lv_mult * atk_m
	var new_id: int = sim.next_id
	sim.next_id += 1

	var u: Dictionary = {
		"id": new_id,
		"heroId": hero_id,
		"side": eff_side,
		"lane": eff_lane,
		"x": eff_x,
		"previousX": eff_x,
		"hp": scaled_hp,
		"maxHp": scaled_hp,
		"shield": 0.0,
		"attack": scaled_atk,
		"range": float(base.get("range", 1.5)),
		"speed": float(base.get("speed", 2.0)),
		"attackCd": 0.25,
		"skillCd": 0.75,
		"slowUntil": 0.0,
		"slowFactor": 1.0,
		"stunUntil": 0.0,
		"born": sim.time,
		"attackAt": -10.0,
		"skillAt": -10.0,
		"state": "move",
		"star": eff_star,
		"baseMaxHp": scaled_hp,
		"baseAttack": scaled_atk,
	}
	sim.units.append(u)
	if sim.has_arena:
		SynergySystem.update_field_synergies(sim)
		u["shield"] = sim.buff(eff_side, hero_id, "shield", 0.0)

	if eff_side == 0:
		deploy_counts[hero_id] = int(deploy_counts.get(hero_id, 0)) + 1
		max_star_by_hero[hero_id] = maxi(int(max_star_by_hero.get(hero_id, 1)), eff_star)
		highest_star = maxi(highest_star, eff_star)
		if Session != null and (QA == null or not QA.active):
			Session.bump_quest_stat("sandboxTested", 1)

	sim.emit({ "type": "spawn", "side": eff_side, "lane": eff_lane, "x": eff_x, "heroId": hero_id })
	if eff_star >= 2:
		sim.emit({
			"type": "merge",
			"side": eff_side,
			"lane": eff_lane,
			"x": eff_x,
			"toX": eff_x,
			"heroId": hero_id,
			"value": eff_star,
			"targetId": new_id,
		})
	_consume_events()
	sync_views(1.0)
	state_changed.emit()
	return new_id


func sandbox_spawn_dummy(lane: int = 1) -> int:
	var uid: int = sandbox_spawn_hero(1, "brann", 3, lane, 2.8)
	if uid < 0 or sim == null:
		return -1
	for u: Dictionary in sim.units:
		if int(u.get("id", -1)) == uid:
			u["hp"] = 5000.0
			u["maxHp"] = 5000.0
			u["baseMaxHp"] = 5000.0
			u["speed"] = 0.0
			u["attack"] = 0.0
			u["baseAttack"] = 0.0
			u["skillCd"] = 9999.0
			break
	sync_views(1.0)
	state_changed.emit()
	toast.emit("🪵 Đã đặt Cọc Thử Đam (5000 Máu) tại làn %d!" % (lane + 1))
	return uid


func sandbox_cast_spell(side: int, spell_id: String, lane: int = 1, x: float = 4.5) -> void:
	if sim == null:
		return
	var spells_cfg: Dictionary = sim.gameplay.get("spells", {}) as Dictionary
	if not spells_cfg.has(spell_id):
		return
	var s: Dictionary = spells_cfg[spell_id] as Dictionary
	var warn: float = float(s.get("warning", 0.3))
	var dur: float = float(s.get("duration", 1.5))
	sim.event_id += 1
	sim.spell_zones.append({
		"id": sim.event_id,
		"spellId": str(s.get("id", spell_id)),
		"side": side,
		"lane": clampi(lane, 0, sim.lanes.size() - 1),
		"x": x,
		"starts": sim.time + warn,
		"ends": sim.time + warn + dur,
	})
	sim.emit({
		"type": "skill",
		"side": side,
		"lane": clampi(lane, 0, sim.lanes.size() - 1),
		"x": x,
		"label": str(s.get("name", spell_id)),
	})
	_consume_events()
	sync_views(1.0)
	state_changed.emit()


func sandbox_reset_structures(announce: bool = true) -> void:
	if sim == null:
		return
	sim.phase = "playing"
	sim.winner = null
	_ended_reported = false
	sim.cores[0] = sim.max_core
	sim.cores[1] = sim.max_core
	var tower_hp: float = float(sim.rules.get("towerHp", 400.0))
	for t: Dictionary in sim.towers:
		t["hp"] = tower_hp
		t["maxHp"] = tower_hp
		t["cooldown"] = 0.0
	sync_views(1.0)
	state_changed.emit()
	if announce:
		toast.emit("🏰 Đã hồi đầy 100% máu toàn bộ Trụ & Thành!")


func sandbox_clear_units() -> void:
	if sim == null:
		return
	sim.units.clear()
	sim.spell_zones.clear()
	hero_damage.clear()
	hero_skills.clear()
	deploy_counts.clear()
	max_star_by_hero.clear()
	_seen_merges.clear()
	_clear_unit_views()
	if vfx != null:
		vfx.clear_all_spell_zones()
	if sim.has_arena:
		SynergySystem.update_field_synergies(sim)
	sync_views(1.0)
	state_changed.emit()
	toast.emit("🧹 Đã dọn sạch chiến trường & đặt lại bảng DPS!")


func sandbox_toggle_ai() -> bool:
	if sim == null:
		return false
	sim.ai_enabled = not sim.ai_enabled
	toast.emit("🤖 AI Đối Thủ: %s" % ("ĐANG BẬT" if sim.ai_enabled else "ĐÃ TẮT"))
	return sim.ai_enabled

