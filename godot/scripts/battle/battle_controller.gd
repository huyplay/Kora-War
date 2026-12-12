class_name BattleController
extends Node
## Fixed-20Hz combat coordinator bridging pure BattleSim with 3D ArenaBuilder, UnitViews, VfxPool, CameraRig & AudioBus.

signal state_changed
signal hand_changed
signal match_ended(winner: int)
signal toast(msg: String)
signal event_dispatched(ev: Dictionary)
signal boss_spawned(info: Dictionary)
signal boss_hp_changed(hp: float, max_hp: float)
signal boss_phase(kind: String, label: String)
signal boss_defeated()
signal spell_impacted(spell_id: String, color: Color, side: int)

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
var _last_spell_sfx_msec: int = 0
var _ended_reported: bool = false
var _seen_merges: Dictionary = {}
var is_online_pvp: bool = false
var is_replay: bool = false
var is_sandbox: bool = false
var is_campaign: bool = false
var campaign_info: Dictionary = {}
var _boss_uid: int = -1
var _boss_phases_fired: Dictionary = {}
var _boss_dead_handled: bool = false
var _swift_foes_applied: Dictionary = {}
var _has_swift_foes: bool = false
var _tracked_spell_zones: Dictionary = {}
var _prev_ally_synergy_tiers: Dictionary = {}
var _synergy_seeded: bool = false
var _formation_rows: Dictionary = {}
var _formation_anchors: Dictionary = {}
var _prev_packed_pos: Dictionary = {}
var _cur_packed_pos: Dictionary = {}
var _last_formation_tick: int = -1
var _formation_dirty: bool = true
var _match_epoch: int = 0
var _core_shattered: Array[bool] = [false, false]
var _last_bgm_intensity: int = -1
var perf_profiling: bool = false
var last_formation_usec: int = 0
var last_sync_usec: int = 0

var _scratch_alive: Dictionary = {}
var _scratch_active_ids: Dictionary = {}
var _scratch_stale_keys: Array = []
var _scratch_lane_members: Array[Dictionary] = []
var _scratch_counts: Array[int] = []
var _scratch_z_offsets: Array[float] = []
var _scratch_forward: Array[float] = []
var _scratch_backward: Array[float] = []
var _scratch_packed_xs: Array[float] = []
var _scratch_packed_dict: Dictionary = { "x": 0.0, "z": 0.0, "scale": 1.0 }
var _empty_packed_dict: Dictionary = {}
var _scratch_live_zones: Dictionary = {}
var _scratch_stale_zones: Array = []
var _sort_by_id_cb: Callable = Callable()
var _sort_by_anchor_cb: Callable = Callable()

var sandbox_inf_mana: bool = true
var recorded_commands: Array[Dictionary] = []
var _replay_commands: Array = []
var _replay_cmd_idx: int = 0
var _match_meta: Dictionary = {}


func _ready() -> void:
	_sort_by_id_cb = Callable(self, "_cmp_member_by_id")
	_sort_by_anchor_cb = Callable(self, "_cmp_member_by_anchor")


func bind_scene(p_arena: ArenaBuilder, p_units: Node3D, p_vfx: VfxPool, p_cam: CameraRig) -> void:
	arena = p_arena
	units_root = p_units
	vfx = p_vfx
	camera_rig = p_cam
	if GameData != null and not GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.connect(_on_content_reloaded)


func _on_content_reloaded(_revision: int = -1) -> void:
	for uv_var: Variant in unit_views.values():
		var uv: UnitView = uv_var as UnitView
		if uv != null and is_instance_valid(uv):
			uv.refresh_from_config()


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
	_tracked_spell_zones.clear()
	_prev_ally_synergy_tiers.clear()
	_synergy_seeded = false
	_formation_rows.clear()
	_formation_anchors.clear()
	_prev_packed_pos.clear()
	_cur_packed_pos.clear()
	_last_formation_tick = -1
	_formation_dirty = true
	_match_epoch += 1
	_core_shattered[0] = false
	_core_shattered[1] = false
	_last_bgm_intensity = -1
	recorded_commands.clear()
	_replay_commands.clear()
	_replay_cmd_idx = 0
	_ended_reported = false
	is_replay = (Session != null and not Session.active_replay.is_empty() and (QA == null or not QA.active or QA.scenario == "battle-replay"))
	is_sandbox = (not is_replay and ((Session != null and Session.sandbox_mode) or (QA != null and QA.active and QA.scenario == "sandbox")))
	is_online_pvp = (not is_replay and not is_sandbox and PvpClient != null and PvpClient.is_room_active() and (QA == null or not QA.active))
	is_campaign = (not is_replay and not is_sandbox and not is_online_pvp and Session != null and Session.campaign_stage >= 0)
	campaign_info = {}
	_boss_uid = -1
	_boss_phases_fired.clear()
	_boss_dead_handled = false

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
		sim.set_meta("campaignStage", Session.campaign_stage if (is_campaign and Session != null) else -1)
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
	elif player_cards.is_empty() and enemy_cards.is_empty() and p_seed < 0 and Session != null and Session.active_battle != null and (Session.active_battle.phase == "ready" or Session.active_battle.phase == "playing") and is_campaign == (int(Session.active_battle.get_meta("campaignStage", -1)) >= 0):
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
		sim.set_meta("campaignStage", Session.campaign_stage if (is_campaign and Session != null) else -1)
	else:
		var p_deck: Array = player_cards if not player_cards.is_empty() else (Session.get_deck() if Session != null else GameData.default_arena_deck.duplicate())
		var e_deck: Array = enemy_cards
		if e_deck.is_empty():
			if is_campaign and Session != null:
				var c_stage: Dictionary = Session.get_active_campaign_stage()
				e_deck = (c_stage.get("enemyDeck", GameData.enemy_arena_deck) as Array).duplicate()
			else:
				e_deck = GameData.enemy_arena_deck.duplicate()
		var use_seed: int = p_seed if p_seed >= 0 else (Session.match_seed if Session != null else 20261013)
		var use_diff: String = difficulty if difficulty != "" else (Session.effective_difficulty() if Session != null else "normal")
		sim = BattleFactory.arena_battle(p_deck, GameData.content, use_seed, e_deck, use_diff)
		sim.mulligan(0, [])
		sim.mulligan(1, [])
		sim.start()
		sim.set_meta("campaignStage", Session.campaign_stage if (is_campaign and Session != null) else -1)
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

	if is_campaign and sim != null:
		_setup_campaign()

	if is_sandbox and sim != null:
		sim.ai_enabled = false
		sim.mana[0] = float(sim.rules.get("maxMana", 10.0))
		sim.cooldowns[0].clear()
		sim.resonance[0] = float((sim.gameplay.get("resonance", {}) as Dictionary).get("cap", 100.0))

	_run_formation_step(sim.step_dt, true)
	_sync_bgm_intensity()
	sync_views(1.0)
	state_changed.emit()
	hand_changed.emit()


func advance(delta: float) -> void:
	if sim == null:
		return
	if is_online_pvp:
		sync_views(1.0)
		if sim.phase == "ended" and not _ended_reported:
			_finish_match()
		_check_core_shatter()
		return
	if sim.phase != "playing":
		return
	if perf_profiling:
		last_formation_usec = 0
	var stepped: bool = false
	acc += delta * speed
	while acc + 1e-9 >= sim.step_dt and sim.phase == "playing":
		if is_sandbox and sandbox_inf_mana:
			sim.mana[0] = float(sim.rules.get("maxMana", 10.0))
			sim.cooldowns[0].clear()
			sim.resonance[0] = float((sim.gameplay.get("resonance", {}) as Dictionary).get("cap", 100.0))
		if is_replay:
			_apply_due_replay_commands()
		sim.step()
		stepped = true
		acc = maxf(0.0, acc - sim.step_dt)
		track_tick_telemetry()
		_consume_events()
		_sync_spell_zones()
		_check_synergy_tier_pulse()
		if is_campaign:
			_process_campaign_tick()
		if is_sandbox and sim.phase == "ended":
			_check_core_shatter()
			sandbox_reset_structures(false)
			toast.emit("🎯 Đã sập Thành mục tiêu! Đã tự hồi đầy Trụ & Thành để tập tiếp.")
		_run_formation_step(sim.step_dt, false)
	var alpha: float = clampf(acc / sim.step_dt, 0.0, 1.0)
	sync_views(alpha)
	if stepped:
		_sync_bgm_intensity()
		state_changed.emit()
	if sim.phase == "ended" and not _ended_reported:
		_finish_match()
	_check_core_shatter()


func _exit_tree() -> void:
	_hit_stop_id += 1
	_match_epoch += 1
	Engine.time_scale = 1.0
	unit_views.clear()
	_tracked_spell_zones.clear()
	_prev_ally_synergy_tiers.clear()
	_formation_rows.clear()
	_formation_anchors.clear()
	_prev_packed_pos.clear()
	_cur_packed_pos.clear()
	_scratch_alive.clear()
	_scratch_active_ids.clear()
	_scratch_stale_keys.clear()
	_scratch_lane_members.clear()
	_scratch_live_zones.clear()
	_scratch_stale_zones.clear()
	if vfx != null and is_instance_valid(vfx):
		vfx.clear_all_spell_zones()
	if GameData != null and GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.disconnect(_on_content_reloaded)
	if PvpClient != null and PvpClient.state_received.is_connected(_on_pvp_state_received):
		PvpClient.state_received.disconnect(_on_pvp_state_received)


func _run_formation_step(dt: float, snap_prev: bool = false) -> void:
	if perf_profiling:
		var tf0: int = Time.get_ticks_usec()
		_update_formation_layout(dt, snap_prev)
		last_formation_usec += Time.get_ticks_usec() - tf0
	else:
		_update_formation_layout(dt, snap_prev)


func sync_views(alpha: float) -> void:
	if sim == null:
		return
	var t_sync0: int = Time.get_ticks_usec() if perf_profiling else 0
	var t_a: float = clampf(alpha, 0.0, 1.0)
	if units_root != null:
		if _formation_dirty or _last_formation_tick != sim.tick:
			var should_snap: bool = (t_a >= 0.999) or (_last_formation_tick < 0) or (absi(sim.tick - _last_formation_tick) > 1)
			_run_formation_step(sim.step_dt, should_snap)
		var spells_d: Dictionary = sim.gameplay.get("spells", {}) as Dictionary
		var fire_cfg: Dictionary = spells_d.get("fire", {}) as Dictionary
		var fire_rad: float = float(fire_cfg.get("radius", 2.8))
		_scratch_active_ids.clear()
		for u: Dictionary in sim.units:
			var uid: int = int(u.get("id", 0))
			_scratch_active_ids[uid] = true
			var packed: Dictionary = _empty_packed_dict
			if _cur_packed_pos.has(uid):
				var cur_v: Vector3 = _cur_packed_pos[uid] as Vector3
				var prev_v: Vector3 = _prev_packed_pos.get(uid, cur_v) as Vector3
				_scratch_packed_dict["x"] = lerpf(prev_v.x, cur_v.x, t_a)
				_scratch_packed_dict["z"] = lerpf(prev_v.y, cur_v.y, t_a)
				_scratch_packed_dict["scale"] = lerpf(prev_v.z, cur_v.z, t_a)
				packed = _scratch_packed_dict
			if not unit_views.has(uid):
				var uv: UnitView = UnitView.new()
				uv.name = "Unit_%d" % uid
				units_root.add_child(uv)
				uv.bind(u, vfx)
				uv.sync(u, t_a, sim.lanes, sim.time, packed, sim.spell_zones, fire_rad)
				unit_views[uid] = uv
			else:
				(unit_views[uid] as UnitView).sync(u, t_a, sim.lanes, sim.time, packed, sim.spell_zones, fire_rad)

		_scratch_stale_keys.clear()
		for existing_id: Variant in unit_views:
			if not _scratch_active_ids.has(existing_id):
				_scratch_stale_keys.append(existing_id)
		for stale_id: Variant in _scratch_stale_keys:
			var dying_uv: UnitView = unit_views[stale_id] as UnitView
			unit_views.erase(stale_id)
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
			var use_key: String = tid
			if not arena.tower_views.has(use_key):
				use_key = "%d-%d" % [int(t.get("side", 0)), int(t.get("lane", 0))]
			if arena.tower_views.has(use_key):
				var tv: StructureView = arena.tower_views[use_key] as StructureView
				tv.update_hp(float(t.get("hp", 0.0)), float(t.get("maxHp", 400.0)))
		for side: int in range(2):
			if arena.core_views.has(side):
				var cv: StructureView = arena.core_views[side] as StructureView
				cv.update_hp(sim.cores[side], sim.max_core)

	_sync_spell_zones()
	if perf_profiling:
		last_sync_usec = Time.get_ticks_usec() - t_sync0


func _cmp_member_by_id(a: Dictionary, b: Dictionary) -> bool:
	return int(a.get("id", 0)) < int(b.get("id", 0))


func _cmp_member_by_anchor(a: Dictionary, b: Dictionary) -> bool:
	var ax: float = float(_formation_anchors.get(int(a.get("id", 0)), 0.0))
	var bx: float = float(_formation_anchors.get(int(b.get("id", 0)), 0.0))
	if not is_equal_approx(ax, bx):
		return ax < bx
	var aside: int = int(a.get("side", 0))
	var bside: int = int(b.get("side", 0))
	if aside != bside:
		return aside < bside
	var aid: int = int(a.get("id", 0))
	var bid: int = int(b.get("id", 0))
	return (aid > bid) if aside == 0 else (aid < bid)


func _update_formation_layout(dt: float, snap_prev: bool = false) -> void:
	var prev_swap: Dictionary = _prev_packed_pos
	_prev_packed_pos = _cur_packed_pos
	_cur_packed_pos = prev_swap
	_cur_packed_pos.clear()
	if snap_prev:
		_prev_packed_pos.clear()
	_formation_dirty = false
	if sim == null or GameData == null:
		return
	_last_formation_tick = sim.tick
	var pres: Dictionary = GameData.content.get("presentation", {}) as Dictionary
	var form: Dictionary = pres.get("formation", {}) as Dictionary
	if not bool(form.get("enabled", true)):
		return

	if not _sort_by_id_cb.is_valid():
		_sort_by_id_cb = Callable(self, "_cmp_member_by_id")
	if not _sort_by_anchor_cb.is_valid():
		_sort_by_anchor_cb = Callable(self, "_cmp_member_by_anchor")

	var lane_rows: int = maxi(2, int(form.get("laneRows", 3)))
	var radius: float = float(form.get("radius", 0.6))
	var spacing: float = float(form.get("spacing", 0.12))
	var smoothing: float = float(form.get("smoothing", 14.0))
	var board: Dictionary = sim.gameplay.get("board", LaneSpace.DEFAULT_SPACE) as Dictionary
	var half_w: float = float(board.get("halfWidth", 1.55))
	var min_x: float = float(board.get("minX", -14.0)) + 0.25
	var max_x: float = float(board.get("maxX", 14.0)) - 0.25
	var center_x: float = (min_x + max_x) * 0.5
	var blend: float = 1.0 - exp(-smoothing * maxf(0.0, dt))
	var z_span: float = maxf(0.1, half_w - 0.3)
	var inv_rows: float = 1.0 / float(lane_rows - 1)
	var base_gap: float = radius * 2.0 + spacing

	_scratch_alive.clear()
	for u_a: Dictionary in sim.units:
		if float(u_a.get("hp", 0.0)) > 0.0:
			_scratch_alive[int(u_a.get("id", -1))] = true
	_scratch_stale_keys.clear()
	for k: Variant in _formation_rows:
		if not _scratch_alive.has(k):
			_scratch_stale_keys.append(k)
	for stale_k: Variant in _scratch_stale_keys:
		_formation_rows.erase(stale_k)
		_formation_anchors.erase(stale_k)

	if _scratch_counts.size() != lane_rows:
		_scratch_counts.resize(lane_rows)

	for lane_idx: int in range(sim.lanes.size()):
		var lane_z: float = sim.lanes[lane_idx]
		_scratch_lane_members.clear()
		for u_m: Dictionary in sim.units:
			if int(u_m.get("lane", -1)) == lane_idx and float(u_m.get("hp", 0.0)) > 0.0:
				_scratch_lane_members.append(u_m)
		var m_cnt: int = _scratch_lane_members.size()
		if m_cnt == 0:
			continue
		if m_cnt > 1:
			_scratch_lane_members.sort_custom(_sort_by_id_cb)

		_scratch_counts.fill(0)
		for u_r: Dictionary in _scratch_lane_members:
			var uid: int = int(u_r.get("id", 0))
			if _formation_rows.has(uid):
				var r_idx: int = int(_formation_rows[uid])
				if r_idx >= 0 and r_idx < lane_rows:
					_scratch_counts[r_idx] += 1
				else:
					_formation_rows.erase(uid)

		for u_init: Dictionary in _scratch_lane_members:
			var uid: int = int(u_init.get("id", 0))
			if not _formation_rows.has(uid):
				var least: int = _scratch_counts[0]
				var best_r: int = 0
				for ri: int in range(1, lane_rows):
					if _scratch_counts[ri] < least:
						least = _scratch_counts[ri]
						best_r = ri
				_formation_rows[uid] = best_r
				_scratch_counts[best_r] += 1
			var ux: float = float(u_init.get("x", 0.0))
			if _formation_anchors.has(uid):
				var old_a: float = float(_formation_anchors[uid])
				_formation_anchors[uid] = old_a + (ux - old_a) * blend
			else:
				_formation_anchors[uid] = ux

		if m_cnt > 1:
			_scratch_lane_members.sort_custom(_sort_by_anchor_cb)

		if _scratch_z_offsets.size() != m_cnt:
			_scratch_z_offsets.resize(m_cnt)
		if _scratch_forward.size() != m_cnt:
			_scratch_forward.resize(m_cnt)
		if _scratch_backward.size() != m_cnt:
			_scratch_backward.resize(m_cnt)
		if _scratch_packed_xs.size() != m_cnt:
			_scratch_packed_xs.resize(m_cnt)

		for mi: int in range(m_cnt):
			var r_val: int = int(_formation_rows.get(int(_scratch_lane_members[mi].get("id", 0)), 0))
			_scratch_z_offsets[mi] = (float(r_val) * inv_rows - 0.5) * 2.0 * z_span

		var compression: float = 1.0
		var max_span_x: float = max_x - min_x
		for _attempt: int in range(24):
			var gap: float = base_gap * compression
			var gap_sq: float = gap * gap
			for mi: int in range(m_cnt):
				var anch: float = float(_formation_anchors.get(int(_scratch_lane_members[mi].get("id", 0)), 0.0))
				var dx_pos: float = center_x + (anch - center_x) * compression
				_scratch_forward[mi] = dx_pos
				_scratch_backward[mi] = dx_pos

			for i: int in range(m_cnt):
				var zi: float = _scratch_z_offsets[i]
				var fi: float = _scratch_forward[i]
				for j: int in range(i):
					var dz: float = zi - _scratch_z_offsets[j]
					var sq: float = gap_sq - dz * dz
					if sq > 0.0:
						fi = maxf(fi, _scratch_forward[j] + sqrt(sq))
				_scratch_forward[i] = fi
			for i: int in range(m_cnt - 1, -1, -1):
				var zi_b: float = _scratch_z_offsets[i]
				var bi: float = _scratch_backward[i]
				for j: int in range(i + 1, m_cnt):
					var dz_b: float = zi_b - _scratch_z_offsets[j]
					var sq_b: float = gap_sq - dz_b * dz_b
					if sq_b > 0.0:
						bi = minf(bi, _scratch_backward[j] - sqrt(sq_b))
				_scratch_backward[i] = bi

			var p_min: float = INF
			var p_max: float = -INF
			for mi: int in range(m_cnt):
				var px: float = (_scratch_forward[mi] + _scratch_backward[mi]) * 0.5
				_scratch_packed_xs[mi] = px
				p_min = minf(p_min, px)
				p_max = maxf(p_max, px)
			if p_max - p_min <= max_span_x:
				break
			compression *= 0.9

		var min_px: float = INF
		var max_px: float = -INF
		for mi: int in range(m_cnt):
			var px_f: float = _scratch_packed_xs[mi]
			min_px = minf(min_px, px_f)
			max_px = maxf(max_px, px_f)
		var shift: float = maxf(min_x - min_px, minf(max_x - max_px, 0.0))
		for mi: int in range(m_cnt):
			var uid: int = int(_scratch_lane_members[mi].get("id", 0))
			_cur_packed_pos[uid] = Vector3(_scratch_packed_xs[mi] + shift, lane_z + _scratch_z_offsets[mi], compression)


static func _spell_vfx_cfg(spell_id: String) -> Dictionary:
	if GameData == null:
		return {}
	var pres: Dictionary = GameData.presentation()
	var all_sv: Variant = pres.get("spellVfx", {})
	if all_sv is Dictionary:
		var entry: Variant = (all_sv as Dictionary).get(spell_id, {})
		if entry is Dictionary:
			return entry as Dictionary
	return {}


func _sync_spell_zones() -> void:
	if sim == null or vfx == null:
		return
	if sim.spell_zones.is_empty() and _tracked_spell_zones.is_empty():
		return
	_scratch_live_zones.clear()
	for z: Dictionary in sim.spell_zones:
		var zid: int = int(z.get("id", 0))
		_scratch_live_zones[zid] = z
		var sp_id: String = str(z.get("spellId", "wind"))
		var z_side: int = int(z.get("side", 0))
		var sp_cfg: Dictionary = (sim.gameplay.get("spells", {}) as Dictionary).get(sp_id, {}) as Dictionary
		var svfx: Dictionary = _spell_vfx_cfg(sp_id)
		var col: Color = Color(str(sp_cfg.get("color", "#38BDF8")))
		var z_lane: int = clampi(int(z.get("lane", 1)), 0, sim.lanes.size() - 1)
		var pos: Vector3 = Vector3(float(z.get("x", 0.0)), 0.0, sim.lanes[z_lane])
		if not _tracked_spell_zones.has(zid):
			_tracked_spell_zones[zid] = {
				"spellId": sp_id,
				"side": z_side,
				"starts": float(z.get("starts", 0.0)),
				"activated": false,
				"color": col,
				"pos": pos,
			}
			var warn_t: float = clampf(float(sp_cfg.get("warning", 0.4)), 0.18, 0.85)
			vfx.spell_telegraph(zid, pos, float(sp_cfg.get("radius", 2.5)), col, warn_t, sp_id, z_side)
			var sp_name: String = str(sp_cfg.get("name", sp_id.capitalize()))
			vfx.skill_callout(pos, sp_name, z_side, 3.15, true, sp_id, col)
			var use_arc: bool = bool(svfx.get("launchArc", sp_id != "fire"))
			if use_arc:
				var arc_apex: float = float(svfx.get("arcApex", 2.65))
				var castle_pos: Vector3 = Vector3(-13.5 if z_side == 0 else 13.5, 4.4, pos.z)
				vfx.spell_launch_arc(castle_pos, pos + Vector3(0.0, 0.25, 0.0), sp_id, warn_t, col, arc_apex)

	_scratch_stale_zones.clear()
	for zid_var: Variant in _tracked_spell_zones:
		var zid: int = int(zid_var)
		var rec: Dictionary = _tracked_spell_zones[zid_var] as Dictionary
		var sp_id: String = str(rec.get("spellId", "wind"))
		var z_side: int = int(rec.get("side", 0))
		if not bool(rec.get("activated", false)) and sim.time + 1e-8 >= float(rec.get("starts", 0.0)):
			rec["activated"] = true
			if vfx.spell_activate(zid, sp_id, z_side):
				var sp_col: Color = rec.get("color", Color("#38BDF8")) as Color
				var z_pos: Vector3 = rec.get("pos", Vector3.ZERO) as Vector3
				spell_impacted.emit(sp_id, sp_col, z_side)
				if camera_rig != null:
					var svfx_act: Dictionary = _spell_vfx_cfg(sp_id)
					var def_punch: float = 0.955 if (sp_id == "fire" or sp_id == "lightning") else 0.0
					var p_var: Variant = svfx_act.get("cameraPunch", def_punch)
					var dip_ratio: float = 1.0
					if p_var is bool:
						dip_ratio = 0.955 if (p_var as bool) else 1.0
					else:
						var p_f: float = float(p_var)
						if p_f >= 0.75 and p_f < 0.999:
							dip_ratio = p_f
						elif p_f > 0.001 and p_f < 0.35:
							dip_ratio = 1.0 - p_f
					if dip_ratio < 0.999:
						camera_rig.punch_in(z_pos, dip_ratio, 0.18)
				_apply_spell_impact_juice(sp_id)
				_play_spell_impact_sfx(sp_id)
		if not _scratch_live_zones.has(zid) and bool(rec.get("activated", false)):
			vfx.spell_clear(zid)
			_scratch_stale_zones.append(zid_var)

	for stale_z: Variant in _scratch_stale_zones:
		_tracked_spell_zones.erase(stale_z)

	for old_zid: Variant in vfx.active_spell_zone_ids():
		if not _scratch_live_zones.has(old_zid) and not _tracked_spell_zones.has(old_zid):
			vfx.spell_clear(int(old_zid))


func _check_synergy_tier_pulse() -> void:
	if sim == null or vfx == null or not sim.has_arena:
		return
	var active_list: Array[Dictionary] = SynergySystem.active_arena_tiers(sim, 0)
	var cur_tiers: Dictionary = {}
	for td: Dictionary in active_list:
		var tid: String = str(td.get("id", ""))
		if tid != "":
			cur_tiers[tid] = int(td.get("tier", 0))

	if not _synergy_seeded:
		_synergy_seeded = true
		_prev_ally_synergy_tiers = cur_tiers
		return

	for tid_var: Variant in cur_tiers.keys():
		var tid: String = str(tid_var)
		var tier_val: int = int(cur_tiers[tid])
		if tier_val > int(_prev_ally_synergy_tiers.get(tid, 0)):
			var positions: Array = []
			for u: Dictionary in sim.units:
				if int(u.get("side", -1)) != 0 or float(u.get("hp", 0.0)) <= 0.0:
					continue
				var hid: String = str(u.get("heroId", ""))
				var hd: Dictionary = sim.heroes.get(hid, {}) as Dictionary
				if str(hd.get("origin", "")) == tid or str(hd.get("role", "")) == tid:
					var ulane: int = clampi(int(u.get("lane", 1)), 0, sim.lanes.size() - 1)
					positions.append(Vector3(float(u.get("x", 0.0)), 0.0, sim.lanes[ulane]))
			if not positions.is_empty():
				var t_col: Color = Color("#FACC15")
				if GameData != null:
					var t_cfg: Dictionary = GameData.traits_origins.get(tid, GameData.traits_classes.get(tid, {})) as Dictionary
					if not t_cfg.is_empty():
						t_col = Color(str(t_cfg.get("color", "#FACC15")))
				vfx.synergy_tier_pulse(positions, t_col)

	_prev_ally_synergy_tiers = cur_tiers


func _apply_spell_impact_juice(spell_id: String) -> void:
	var shake_s: float = 1.0
	var red_flash: bool = false
	if Session != null:
		var s: Dictionary = Session.get_settings()
		shake_s = float(s.get("shakeStrength", 1.0))
		red_flash = bool(s.get("reduceFlash", false))
	var def_trauma: float = 0.0
	var def_hit_stop: float = 0.0
	match spell_id:
		"lightning":
			def_trauma = 0.48
			def_hit_stop = 0.06
		"fire":
			def_trauma = 0.44
			def_hit_stop = 0.05
		"ice":
			def_trauma = 0.26
			def_hit_stop = 0.03
		"wind", "weaken":
			def_trauma = 0.16
		"shield":
			def_trauma = 0.14
		"heal", "haste":
			def_trauma = 0.10
	var svfx: Dictionary = _spell_vfx_cfg(spell_id)
	var trauma_amt: float = float(svfx.get("trauma", def_trauma))
	var hit_stop_dur: float = float(svfx.get("hitStopSec", def_hit_stop))
	if camera_rig != null and trauma_amt > 0.0 and shake_s > 0.01:
		camera_rig.add_trauma(trauma_amt)
	if hit_stop_dur > 0.0 and shake_s > 0.05 and not red_flash:
		_trigger_hit_stop(hit_stop_dur)


func _play_spell_impact_sfx(spell_id: String) -> void:
	if AudioBus == null or OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		return
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_spell_sfx_msec < 90:
		return
	_last_spell_sfx_msec = now_ms
	var svfx: Dictionary = _spell_vfx_cfg(spell_id)
	var def_sfx_db: float = -2.5 if (spell_id == "fire" or spell_id == "lightning") else -3.5
	var def_duck_db: float = -5.0 if (spell_id == "fire" or spell_id == "lightning") else 0.0
	var sfx_db: float = float(svfx.get("sfxDb", def_sfx_db))
	var duck_db: float = float(svfx.get("duckDb", def_duck_db))
	match spell_id:
		"fire", "lightning":
			AudioBus.play_sfx(SFX_SKILL_SPELL, 0.05, sfx_db)
			AudioBus.play_archetype_sfx("core_hit", 0.05, sfx_db - 2.5)
		"ice", "wind", "weaken":
			AudioBus.play_sfx(SFX_SKILL_SPELL, 0.06, sfx_db)
			AudioBus.play_archetype_sfx("mage", 0.06, sfx_db - 1.5)
		"heal", "shield", "haste":
			AudioBus.play_sfx(SFX_SKILL_SPELL, 0.05, sfx_db)
			AudioBus.play_archetype_sfx("support", 0.05, sfx_db - 1.5)
		_:
			AudioBus.play_sfx(SFX_SKILL_SPELL, 0.06, sfx_db)
	if duck_db < -0.1:
		AudioBus.duck_bgm(duck_db, 0.25)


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
		_formation_dirty = true
		sync_views(clampf(acc / sim.step_dt, 0.0, 1.0))
		_sync_bgm_intensity()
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
	_run_formation_step(sim.step_dt, true)
	_sync_bgm_intensity()
	sync_views(1.0)
	hand_changed.emit()
	state_changed.emit()
	if sim.phase == "ended" and not _ended_reported:
		_finish_match()
	_check_core_shatter()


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
		var target_mode: String = str(sp_cfg.get("target", "enemy"))
		var effects_arr: Array = sp_cfg.get("effects", []) as Array
		var sp_dur: float = float(sp_cfg.get("duration", 0.0))
		var dot_mult: float = sp_dur if sp_dur > 0.0 else 1.0

		var raw_dmg: float = 0.0
		var has_dmg: bool = false
		var heal_eff: Dictionary = {}
		var shield_eff: Dictionary = {}
		var first_kind: String = ""
		for eff_var: Variant in effects_arr:
			var eff_d: Dictionary = eff_var as Dictionary
			var ekind: String = str(eff_d.get("kind", ""))
			if first_kind == "":
				first_kind = ekind
			if ekind == "damage":
				has_dmg = true
				raw_dmg += float(eff_d.get("amount", 0.0)) * dot_mult
			elif ekind == "heal":
				heal_eff = eff_d
			elif ekind == "shield":
				shield_eff = eff_d

		var targets: Array[Dictionary] = []
		var lethal_cnt: int = 0
		var struct_dmg_total: int = 0
		var heal_total: int = 0
		var shield_total: int = 0
		var lz: float = LaneSpace.LANES[clampi(lane, 0, 2)]

		for u_t: Dictionary in sim.units:
			if float(u_t.get("hp", 0.0)) <= 0.0:
				continue
			if int(u_t.get("lane", -1)) != lane:
				continue
			var u_side: int = int(u_t.get("side", 1))
			var side_ok: bool = (target_mode == "all") or ((u_side == 0) if target_mode == "ally" else (u_side != 0))
			if not side_ok:
				continue
			var ux: float = float(u_t.get("x", 0.0))
			if absf(ux - cx) <= rad:
				var is_ally: bool = (u_side == 0)
				var t_kind: String = first_kind
				var t_amt: int = 0
				var t_lethal: bool = false
				if has_dmg and not is_ally:
					t_kind = "damage"
					t_amt = int(round(raw_dmg))
					t_lethal = raw_dmg >= (float(u_t.get("hp", 0.0)) + float(u_t.get("shield", 0.0)))
					if t_lethal:
						lethal_cnt += 1
				elif not heal_eff.is_empty() and is_ally:
					t_kind = "heal"
					var max_hp: float = float(u_t.get("maxHp", 0.0))
					var cur_hp: float = float(u_t.get("hp", 0.0))
					var h_amt: float = float(heal_eff.get("amount", 0.0)) + float(heal_eff.get("percentMaxHp", 0.0)) * max_hp
					t_amt = int(round(minf(maxf(0.0, max_hp - cur_hp), h_amt)))
					heal_total += t_amt
				elif not shield_eff.is_empty() and is_ally:
					t_kind = "shield"
					var max_hp_s: float = float(u_t.get("maxHp", 0.0))
					var cur_sh: float = float(u_t.get("shield", 0.0))
					var cap_eff: float = INF
					if shield_eff.has("cap") and shield_eff["cap"] != null:
						cap_eff = minf(cap_eff, float(shield_eff["cap"]))
					if shield_eff.has("capPercentMaxHp") and shield_eff["capPercentMaxHp"] != null:
						cap_eff = minf(cap_eff, float(shield_eff["capPercentMaxHp"]) * max_hp_s)
					var s_amt: float = float(shield_eff.get("amount", 0.0)) + float(shield_eff.get("percentMaxHp", 0.0)) * max_hp_s
					var add_s: float = minf(maxf(0.0, cap_eff - cur_sh), s_amt) if not is_inf(cap_eff) else s_amt
					t_amt = int(round(maxf(0.0, add_s)))
					shield_total += t_amt
				targets.append({
					"pos": Vector3(ux, 0.0, lz),
					"friendly": is_ally,
					"kind": t_kind,
					"amount": t_amt,
					"lethal": t_lethal,
					"structure": "",
				})

		var arena_cfg: Dictionary = sim.gameplay.get("arena", {}) as Dictionary
		var struct_mult: float = 0.0
		if sim.has_arena and arena_cfg.has("spellStructureMultiplier") and arena_cfg["spellStructureMultiplier"] != null:
			struct_mult = float(arena_cfg["spellStructureMultiplier"])
		if has_dmg and struct_mult > 0.0:
			var s_dmg: int = int(round(raw_dmg * struct_mult + 1e-4))
			for tw_t: Dictionary in sim.towers:
				if (
					int(tw_t.get("side", 0)) == 1
					and int(tw_t.get("lane", -1)) == lane
					and float(tw_t.get("hp", 0.0)) > 0.0
				):
					var tx: float = float(tw_t.get("x", 9.0))
					if absf(tx - cx) <= rad:
						struct_dmg_total += s_dmg
						targets.append({
							"pos": Vector3(tx, 0.0, lz),
							"friendly": false,
							"kind": "damage",
							"amount": s_dmg,
							"lethal": false,
							"structure": "tower",
						})
			var core_x: float = float(board.get("coreX", 14.0))
			if sim.cores[1] > 0.0 and absf(core_x - cx) <= rad:
				struct_dmg_total += s_dmg
				targets.append({
					"pos": Vector3(core_x, 0.0, 0.0),
					"friendly": false,
					"kind": "damage",
					"amount": s_dmg,
					"lethal": false,
					"structure": "core",
				})

		if arena != null:
			arena.set_preview_spell_context(cid, 0)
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
			"summary": {
				"targets": targets.size(),
				"lethal": lethal_cnt,
				"structure_dmg": struct_dmg_total,
				"heal_total": heal_total,
				"shield_total": shield_total,
			},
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
	var vfx_cfg: Dictionary = GameData.content.get("vfx", {}) as Dictionary if GameData != null else {}
	var ally_col: Color = Color(str(vfx_cfg.get("ally", "#38BDF8")))
	var enemy_col: Color = Color(str(vfx_cfg.get("enemy", "#FB7185")))
	var team_col: Color = ally_col if ev_side == 0 else enemy_col

	match kind:
		"spawn":
			if vfx != null:
				if (QA != null and QA.active) or not is_inside_tree():
					vfx.spawn_ring(pos, team_col)
					vfx.deploy_dust(pos, team_col)
				else:
					var epoch_cap: int = _match_epoch
					var pos_cap: Vector3 = pos
					var col_cap: Color = team_col
					var tw_land: Tween = create_tween()
					tw_land.tween_interval(0.15)
					tw_land.tween_callback(func() -> void:
						if is_inside_tree() and _match_epoch == epoch_cap and vfx != null and is_instance_valid(vfx) and vfx.is_inside_tree():
							vfx.spawn_ring(pos_cap, col_cap)
							vfx.deploy_dust(pos_cap, col_cap)
					)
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
					var pal: Dictionary = VfxPool.hero_palette(hero_id)
					var p_col: Color = pal.get("primary", Color("#38BDF8")) as Color
					vfx.ranged_projectile(pos, to_pos, hero_id, p_col)
		"skill":
			if vfx != null and hero_id != "":
				var s_to: Vector3 = Vector3(float(ev.get("toX", ev.get("x", 0.0))), 0.0, lane_z)
				var sk_lbl: String = str(ev.get("label", ""))
				var is_boss_cast: bool = is_campaign and ev_side == 1 and hero_id == str(campaign_info.get("bossHero", ""))
				vfx.hero_skill_vfx(hero_id, pos, s_to, ev_side, sk_lbl, 4.35 if is_boss_cast else 3.25)
				if is_boss_cast:
					vfx.boss_signature_vfx(hero_id, pos, "skill", lane_z)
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
				vfx.merge_beam(pos, to_pos, hero_id)
			var target_id: int = int(ev.get("targetId", 0))
			var merge_key: String = "%d_%d" % [target_id, new_star]
			var first_for_target: bool = target_id <= 0 or not _seen_merges.has(merge_key)
			if target_id > 0:
				_seen_merges[merge_key] = true
			if first_for_target:
				var is_real_merge: bool = not bool(ev.get("synthetic", false))
				if vfx != null:
					vfx.star_up_vfx(to_pos, new_star, is_real_merge, hero_id)
				if AudioBus != null:
					AudioBus.play_sfx(SFX_MERGE, 0.04, -2.0)
					if new_star >= 3:
						AudioBus.play_archetype_sfx("star_up_3", 0.03, -2.5)
						AudioBus.play_archetype_sfx("banner_horn", 0.02, -3.5)
						AudioBus.duck_bgm(-6.0, 0.35)
					elif new_star == 2:
						AudioBus.play_archetype_sfx("merge_2_chime", 0.04, -3.5)
				if camera_rig != null:
					if new_star >= 3:
						camera_rig.add_trauma(0.35)
						camera_rig.punch_in(to_pos, 0.94, 0.24)
					else:
						camera_rig.add_trauma(0.22)
						camera_rig.punch_in(to_pos, 0.975, 0.14)
				if new_star >= 3:
					_trigger_hit_stop(0.05)
				if target_id > 0 and unit_views.has(target_id):
					var m_uv: UnitView = unit_views[target_id] as UnitView
					if m_uv != null and is_instance_valid(m_uv):
						m_uv.play_star_up_bounce(new_star)
		"death":
			if vfx != null:
				vfx.death_soul_burst(pos, ev_side, hero_id)
		"tower":
			if AudioBus != null:
				AudioBus.play_sfx(SFX_TOWER_BOOM, 0.05, -2.0)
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
				if vfx == null:
					AudioBus.play_archetype_sfx("pulse_wave", 0.03, -2.0)
		"finish":
			if AudioBus != null and ev_side == 0:
				AudioBus.play_sfx(SFX_VICTORY, 0.0, -2.0)


static func _core_danger_hp_ratio() -> float:
	if GameData == null:
		return 0.35
	var pres: Dictionary = GameData.presentation()
	var juice: Dictionary = pres.get("juice", {}) as Dictionary
	if juice.has("coreDangerHpRatio"):
		return clampf(float(juice.get("coreDangerHpRatio", 0.35)), 0.05, 0.85)
	var cui: Dictionary = GameData.combat_ui() if GameData.has_method("combat_ui") else (pres.get("combatUi", {}) as Dictionary)
	if cui.has("coreDangerHpRatio"):
		return clampf(float(cui.get("coreDangerHpRatio", 0.35)), 0.05, 0.85)
	return 0.35


func _sync_bgm_intensity() -> void:
	if sim == null or AudioBus == null or is_replay:
		return
	if (QA != null and QA.active) or OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		return
	var max_c: float = maxf(1.0, sim.max_core)
	var danger_ratio: float = _core_danger_hp_ratio()
	var core_in_danger: bool = (
		(sim.cores[0] / max_c) <= danger_ratio
		or (sim.cores[1] / max_c) <= danger_ratio
	)
	var overtime_at: float = float(sim.rules.get("overtimeAt", 180.0))
	var is_overtime: bool = sim.time >= overtime_at
	var phase_id: String = str(PacingSystem.current_phase(sim.gameplay, sim.time).get("id", "clash")) if sim.has_arena else "clash"
	var bgm_level: int = 3 if core_in_danger else (2 if is_overtime else (1 if phase_id == "double" else 0))
	if bgm_level != _last_bgm_intensity:
		_last_bgm_intensity = bgm_level
		AudioBus.set_bgm_intensity(bgm_level)


func _check_core_shatter() -> void:
	if sim == null:
		return
	var shattered_now: bool = false
	for side_i: int in range(2):
		if not _core_shattered[side_i] and sim.cores[side_i] <= 0.0:
			_core_shattered[side_i] = true
			shattered_now = true
	if shattered_now:
		if AudioBus != null:
			AudioBus.play_archetype_sfx("core_shatter", 0.02, -1.5)
			AudioBus.duck_bgm(-8.0, 0.50)
		if camera_rig != null:
			camera_rig.add_trauma(0.95)
		_trigger_hit_stop(0.09)


func _trigger_hit_stop(dur: float) -> void:
	if (QA != null and QA.active) or OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		return
	if not is_inside_tree():
		return
	var hs_scale: float = 1.0
	if GameData != null:
		var pres: Dictionary = GameData.content.get("presentation", {}) as Dictionary
		var juice: Dictionary = pres.get("juice", {}) as Dictionary
		hs_scale = float(juice.get("hitStopScale", 1.0))
	var eff_dur: float = dur * clampf(hs_scale, 0.0, 2.5)
	if eff_dur <= 0.005:
		return
	_hit_stop_id += 1
	var my_id: int = _hit_stop_id
	Engine.time_scale = 0.05
	await get_tree().create_timer(eff_dur, true, false, true).timeout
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
			if not is_online_pvp and not is_campaign and not _match_meta.is_empty():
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
			if is_campaign:
				Session.record_campaign_result(Session.campaign_stage, win_side == 0, sim.cores[0] / maxf(1.0, sim.max_core))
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
			"synthetic": true,
		})
	_consume_events()
	_formation_dirty = true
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
	var s: Dictionary = GameData.arena_spell(spell_id) if GameData != null else {}
	if s.is_empty():
		s = spells_cfg.get(spell_id, {}) as Dictionary
	if s.is_empty():
		return
	# Ensure sim.gameplay.spells carries the full Arena override so SpellsSystem.update_spells executes authentic Arena rules
	spells_cfg[spell_id] = s.duplicate(true)
	sim.gameplay["spells"] = spells_cfg

	var warn: float = float(s.get("warning", 0.0))
	var dur: float = float(s.get("duration", 0.0))
	var eff_lane: int = clampi(lane, 0, sim.lanes.size() - 1)
	sim.event_id += 1
	sim.spell_zones.append({
		"id": sim.event_id,
		"spellId": str(s.get("id", spell_id)),
		"side": side,
		"lane": eff_lane,
		"x": x,
		"starts": sim.time + warn,
		"ends": sim.time + warn + dur,
	})
	sim.emit({
		"type": "skill",
		"side": side,
		"lane": eff_lane,
		"x": x,
		"label": str(s.get("name", spell_id)),
	})
	_consume_events()
	_sync_spell_zones()
	sync_views(1.0)
	state_changed.emit()


func sandbox_reset_structures(announce: bool = true) -> void:
	if sim == null:
		return
	sim.phase = "playing"
	sim.winner = null
	_ended_reported = false
	_core_shattered[0] = false
	_core_shattered[1] = false
	sim.cores[0] = sim.max_core
	sim.cores[1] = sim.max_core
	var tower_hp: float = float(sim.rules.get("towerHp", 400.0))
	for t: Dictionary in sim.towers:
		t["hp"] = tower_hp
		t["maxHp"] = tower_hp
		t["cooldown"] = 0.0
	_sync_bgm_intensity()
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
	_tracked_spell_zones.clear()
	_prev_ally_synergy_tiers.clear()
	_synergy_seeded = false
	_formation_rows.clear()
	_formation_anchors.clear()
	_prev_packed_pos.clear()
	_cur_packed_pos.clear()
	_last_formation_tick = -1
	_formation_dirty = true
	_match_epoch += 1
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


static func _campaign_boss_cfg() -> Dictionary:
	if GameData == null:
		return {}
	var camp: Dictionary = GameData.meta().get("campaign", {}) as Dictionary
	return camp.get("boss", {}) as Dictionary


static func _daily_mod_value(mod_id: String, fallback: float, stage_mods: Array = []) -> float:
	for m_var: Variant in stage_mods:
		if m_var is Dictionary:
			var md: Dictionary = m_var as Dictionary
			if str(md.get("id", "")) == mod_id and md.has("value"):
				return float(md.get("value", fallback))
	if GameData != null:
		var camp: Dictionary = GameData.meta().get("campaign", {}) as Dictionary
		var daily: Dictionary = camp.get("daily", {}) as Dictionary
		var mods: Array = daily.get("modifiers", []) as Array
		for m_var2: Variant in mods:
			if m_var2 is Dictionary:
				var md2: Dictionary = m_var2 as Dictionary
				if str(md2.get("id", "")) == mod_id and md2.has("value"):
					return float(md2.get("value", fallback))
	return fallback


func _setup_campaign() -> void:
	if sim == null or Session == null:
		is_campaign = false
		return
	var stage: Dictionary = Session.get_active_campaign_stage()
	if stage.is_empty():
		is_campaign = false
		return

	_swift_foes_applied.clear()
	_has_swift_foes = false

	var modifiers: Array = stage.get("modifiers", []) as Array
	var has_mod: Dictionary = {}
	for mod_var: Variant in modifiers:
		var md: Dictionary = mod_var as Dictionary
		var mid: String = str(md.get("id", ""))
		if mid != "":
			has_mod[mid] = true

	var boss_cfg: Dictionary = _campaign_boss_cfg()
	var boss_spawn_x: float = float(boss_cfg.get("spawnX", 9.2))
	var twin_hp_ratio: float = float(boss_cfg.get("twinHpRatio", 0.5))

	var tower_mult: float = float(stage.get("towerHpMult", 1.0))
	if has_mod.has("iron_towers"):
		tower_mult *= _daily_mod_value("iron_towers", 1.35, modifiers)
	if absf(tower_mult - 1.0) > 0.001:
		for t: Dictionary in sim.towers:
			if int(t.get("side", 0)) == 1:
				var new_thp: float = float(t.get("maxHp", 400.0)) * tower_mult
				t["hp"] = new_thp
				t["maxHp"] = new_thp

	if has_mod.has("fragile_core"):
		sim.cores[0] = maxf(1.0, sim.cores[0] * _daily_mod_value("fragile_core", 0.85, modifiers))
	if has_mod.has("mana_surge"):
		var max_m: float = float(sim.rules.get("maxMana", 10.0))
		sim.mana[0] = max_m
		sim.mana[1] = max_m
	if has_mod.has("swift_foes"):
		_has_swift_foes = true

	var boss_hero: String = str(stage.get("bossHero", "solan"))
	var boss_star: int = clampi(int(stage.get("bossStar", 2)), 1, 3)
	var boss_hp_mult: float = float(stage.get("bossHpMult", 2.5))
	var boss_atk_mult: float = float(stage.get("bossAtkMult", 1.2))
	var uid: int = sandbox_spawn_hero(1, boss_hero, boss_star, 1, boss_spawn_x)
	var boss_max_hp: float = 100.0
	var berserk_mult: float = _daily_mod_value("berserk_boss", 1.3, modifiers) if has_mod.has("berserk_boss") else 1.0
	for u: Dictionary in sim.units:
		if int(u.get("id", -1)) == uid:
			boss_max_hp = float(u.get("maxHp", 100.0)) * boss_hp_mult
			u["hp"] = boss_max_hp
			u["maxHp"] = boss_max_hp
			u["baseMaxHp"] = float(u.get("baseMaxHp", boss_max_hp)) * boss_hp_mult
			var scaled_atk: float = float(u.get("attack", 15.0)) * boss_atk_mult * berserk_mult
			u["attack"] = scaled_atk
			u["baseAttack"] = float(u.get("baseAttack", scaled_atk)) * boss_atk_mult * berserk_mult
			u["boss"] = true
			break

	if has_mod.has("twin_boss"):
		var twin_star: int = maxi(1, boss_star - 1)
		var twin_uid: int = sandbox_spawn_hero(1, boss_hero, twin_star, 0, boss_spawn_x)
		for u_tw: Dictionary in sim.units:
			if int(u_tw.get("id", -1)) == twin_uid:
				var twin_hp: float = float(u_tw.get("maxHp", 100.0)) * boss_hp_mult * twin_hp_ratio
				u_tw["hp"] = twin_hp
				u_tw["maxHp"] = twin_hp
				u_tw["baseMaxHp"] = float(u_tw.get("baseMaxHp", twin_hp)) * boss_hp_mult * twin_hp_ratio
				var twin_atk: float = float(u_tw.get("attack", 15.0)) * boss_atk_mult
				u_tw["attack"] = twin_atk
				u_tw["baseAttack"] = float(u_tw.get("baseAttack", twin_atk)) * boss_atk_mult
				u_tw["boss"] = true
				break

	_boss_uid = uid
	_boss_phases_fired = {}
	_boss_dead_handled = false
	campaign_info = stage.duplicate(true)
	campaign_info["mode"] = str(stage.get("mode", "normal"))
	campaign_info["modifiers"] = modifiers.duplicate(true)
	campaign_info["uid"] = uid
	campaign_info["maxHp"] = boss_max_hp
	boss_spawned.emit(campaign_info)
	sync_views(1.0)

	var intro_pos: Vector3 = Vector3(boss_spawn_x, 0.0, sim.lanes[1])
	if vfx != null:
		vfx.boss_intro_vfx(boss_hero, intro_pos)
	if camera_rig != null and (QA == null or not QA.active):
		camera_rig.punch_in(intro_pos, 0.94, 0.25)


func _process_campaign_tick() -> void:
	if not is_campaign or sim == null or _boss_uid < 0:
		return
	if _has_swift_foes:
		var swift_mult: float = _daily_mod_value("swift_foes", 1.15, campaign_info.get("modifiers", []) as Array)
		for u_sf: Dictionary in sim.units:
			if int(u_sf.get("side", 0)) == 1:
				var sf_id: int = int(u_sf.get("id", -1))
				if sf_id >= 0 and not _swift_foes_applied.has(sf_id):
					_swift_foes_applied[sf_id] = true
					u_sf["speed"] = float(u_sf.get("speed", 2.0)) * swift_mult

	var boss_u: Dictionary = {}
	for u: Dictionary in sim.units:
		if int(u.get("id", -1)) == _boss_uid:
			boss_u = u
			break

	if not boss_u.is_empty() and float(boss_u.get("hp", 0.0)) > 0.0:
		var hp: float = float(boss_u.get("hp", 0.0))
		var max_hp: float = maxf(1.0, float(boss_u.get("maxHp", 1.0)))
		boss_hp_changed.emit(hp, max_hp)

		var boss_lane: int = clampi(int(boss_u.get("lane", 1)), 0, sim.lanes.size() - 1)
		var boss_x: float = float(boss_u.get("x", 0.0))
		var boss_pos: Vector3 = Vector3(boss_x, 0.0, sim.lanes[boss_lane])
		var phases: Array = campaign_info.get("phases", []) as Array
		for pi: int in range(phases.size()):
			if _boss_phases_fired.has(pi):
				continue
			var p: Dictionary = phases[pi] as Dictionary
			if hp / max_hp <= float(p.get("atHpRatio", 0.5)):
				_boss_phases_fired[pi] = true
				var p_kind: String = str(p.get("kind", ""))
				var p_label: String = str(p.get("label", ""))
				_trigger_boss_phase_effect(boss_u, boss_lane, boss_x, boss_pos, p_kind, p_label)
				boss_phase.emit(p_kind, p_label)
	elif not _boss_dead_handled:
		_boss_dead_handled = true
		var b_max: float = maxf(1.0, float(campaign_info.get("maxHp", 1.0)))
		boss_hp_changed.emit(0.0, b_max)
		boss_defeated.emit()
		var defeat_core_ratio: float = float(_campaign_boss_cfg().get("defeatCoreDamageRatio", 0.15))
		sim.cores[1] = maxf(0.0, sim.cores[1] - sim.max_core * defeat_core_ratio)
		var e_core_pos: Vector3 = Vector3(14.0, 0.0, 0.0)
		if vfx != null:
			vfx.star_up_vfx(e_core_pos, 3, false)
			vfx.big_burst(e_core_pos)
		if camera_rig != null:
			camera_rig.add_trauma(0.45)


func _trigger_boss_phase_effect(
	boss_u: Dictionary,
	boss_lane: int,
	boss_x: float,
	boss_pos: Vector3,
	p_kind: String,
	p_label: String,
) -> void:
	var boss_hero: String = str(campaign_info.get("bossHero", ""))
	if vfx != null:
		vfx.boss_signature_vfx(boss_hero, boss_pos, p_kind, sim.lanes[boss_lane])
	var boss_cfg: Dictionary = _campaign_boss_cfg()
	match p_kind:
		"enrage":
			var enrage_atk_mult: float = float(boss_cfg.get("enrageAttackMult", 1.5))
			var enrage_spd_mult: float = float(boss_cfg.get("enrageSpeedMult", 1.2))
			boss_u["attack"] = float(boss_u.get("attack", 15.0)) * enrage_atk_mult
			boss_u["baseAttack"] = float(boss_u.get("baseAttack", 15.0)) * enrage_atk_mult
			boss_u["speed"] = float(boss_u.get("speed", 2.0)) * enrage_spd_mult
			if vfx != null:
				vfx.spawn_pillar(boss_pos, Color("#EF4444"), 1.35, 1.45, 0.65)
				vfx.spawn_ring(boss_pos, Color("#FACC15"), 2.4, 0.55)
				vfx.big_burst(boss_pos)
				if p_label != "":
					vfx.skill_callout(boss_pos, p_label, 1, 4.35)
			if camera_rig != null:
				camera_rig.add_trauma(0.32)
		"summon":
			var summon_pool: Array[String] = []
			for cid_var: Variant in (campaign_info.get("enemyDeck", []) as Array):
				var cid: String = str(cid_var)
				if cid != "" and not DrawDeck.is_spell_id(cid):
					summon_pool.append(cid)
			if summon_pool.is_empty():
				summon_pool = ["solan", "lyra"]
			var lanes_to_spawn: Array[int] = [(boss_lane + 2) % 3, (boss_lane + 1) % 3]
			var spawn_x: float = clampf(boss_x, -12.0, 12.0)
			var summon_count: int = maxi(1, int(boss_cfg.get("summonCount", 2)))
			for si: int in range(summon_count):
				var s_cid: String = summon_pool[si % summon_pool.size()]
				var s_lane: int = lanes_to_spawn[si % lanes_to_spawn.size()]
				sandbox_spawn_hero(1, s_cid, 1, s_lane, spawn_x)
				if vfx != null:
					var s_pos: Vector3 = Vector3(spawn_x, 0.0, sim.lanes[s_lane])
					vfx.spawn_ring(s_pos, Color("#A855F7"), 1.6, 0.45)
					vfx.spawn_pillar(s_pos, Color("#FB7185"), 0.85, 1.0, 0.48)
			if vfx != null and p_label != "":
				vfx.skill_callout(boss_pos, p_label, 1, 4.1)
		"shockwave":
			var shock_radius: float = float(boss_cfg.get("shockwaveRadius", 4.0))
			var shock_hp_ratio: float = float(boss_cfg.get("shockwaveHpRatio", 0.18))
			for u_p: Dictionary in sim.units:
				if int(u_p.get("side", -1)) != 0 or int(u_p.get("lane", -1)) != boss_lane:
					continue
				var ux_p: float = float(u_p.get("x", 0.0))
				if absf(ux_p - boss_x) <= shock_radius:
					var max_hp_u: float = maxf(1.0, float(u_p.get("maxHp", 100.0)))
					var dmg: float = max_hp_u * shock_hp_ratio
					u_p["hp"] = maxf(1.0, float(u_p.get("hp", 1.0)) - dmg)
					if vfx != null:
						var up_pos: Vector3 = Vector3(ux_p, 0.0, sim.lanes[boss_lane])
						vfx.damage_number(up_pos, int(round(dmg)), "crit" if dmg >= 85.0 else "damage")
						vfx.hit_spark(up_pos, Color("#FCA5A5"))
					var p_uid: int = int(u_p.get("id", -1))
					if unit_views.has(p_uid):
						var uv_p: UnitView = unit_views[p_uid] as UnitView
						if uv_p != null and is_instance_valid(uv_p) and uv_p.model != null:
							uv_p.model.flash_rim(Color("#FFFFFF"), 0.14)
			if vfx != null:
				vfx.spawn_ring(boss_pos, Color("#F97316"), 3.6, 0.55)
				vfx.spawn_dome(boss_pos, Color("#EF4444"), 2.4, 0.45)
				if p_label != "":
					vfx.skill_callout(boss_pos, p_label, 1, 4.35)
			if camera_rig != null:
				camera_rig.add_trauma(0.42)

