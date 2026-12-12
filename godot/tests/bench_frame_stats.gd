extends SceneTree
## Standalone repeatable headless CPU frame-time benchmark for Kora War 3D Battle.
## Usage:
##   godot --headless --path godot --script res://tests/bench_frame_stats.gd -- --frames=240 --units=34


func _initialize() -> void:
	call_deferred("_run_benchmark")


func _run_benchmark() -> void:
	var target_frames: int = 240
	var target_units: int = 34
	var cli_args: PackedStringArray = OS.get_cmdline_user_args()
	if cli_args.is_empty():
		cli_args = OS.get_cmdline_args()
	for arg: String in cli_args:
		if arg.begins_with("--frames="):
			target_frames = maxi(20, int(arg.substr(9)))
		elif arg.begins_with("--units="):
			target_units = clampi(int(arg.substr(8)), 2, 80)

	var gd: Node = root.get_node_or_null("GameData")
	var sess: Node = root.get_node_or_null("Session")
	var router: Node = root.get_node_or_null("Router")
	var ab: Node = root.get_node_or_null("AudioBus")
	if gd == null or sess == null:
		push_error("bench_frame_stats: core autoloads missing")
		quit(1)
		return

	var prev_suppress: bool = false
	if router != null:
		prev_suppress = bool(router.get("suppress_navigation"))
		router.set("suppress_navigation", true)

	sess.set("active_battle", null)
	sess.set("active_replay", {})
	sess.set("sandbox_mode", false)
	if sess.has_method("end_campaign_run"):
		sess.call("end_campaign_run")

	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var vp: SubViewport = SubViewport.new()
	vp.name = "BenchSubViewport"
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)

	var packed: PackedScene = load("res://scenes/battle.tscn") as PackedScene
	if packed == null:
		push_error("bench_frame_stats: failed to load res://scenes/battle.tscn")
		vp.queue_free()
		quit(1)
		return

	var battle_scene: Node3D = packed.instantiate() as Node3D
	vp.add_child(battle_scene)
	battle_scene.call("set_battle_paused", true)
	await process_frame
	await process_frame

	var ctrl: Node = battle_scene.get("controller") as Node
	var hud: Control = battle_scene.get("hud") as Control
	var vfx: Node3D = battle_scene.get("vfx") as Node3D
	if ctrl == null or hud == null or vfx == null:
		push_error("bench_frame_stats: battle scene nodes missing")
		vp.queue_free()
		quit(1)
		return

	var p_deck: Array = (gd.get("default_arena_deck") as Array).duplicate()
	var e_deck: Array = (gd.get("enemy_arena_deck") as Array).duplicate()
	ctrl.call("start_match", p_deck, e_deck, 2026, "normal")
	var sim: BattleSim = ctrl.get("sim") as BattleSim
	if sim == null:
		push_error("bench_frame_stats: BattleSim missing after start_match")
		vp.queue_free()
		quit(1)
		return
	sim.ai_enabled = false

	var hero_pool: Array[String] = []
	var h_list: Array = gd.get("heroes_list") as Array
	for hv: Variant in h_list:
		if hv is Dictionary:
			var hid: String = str((hv as Dictionary).get("id", ""))
			if hid != "":
				hero_pool.append(hid)
	if hero_pool.is_empty():
		hero_pool = ["solan", "brann", "ezran", "lyra", "vesper", "kael", "nyx", "seren"]

	var star_cycle: Array[int] = [1, 2, 3, 1, 2]
	var spawn_seq: int = 0
	for ui: int in range(target_units):
		var side_i: int = ui % 2
		var lane_i: int = (ui / 2) % 3
		var star_i: int = star_cycle[ui % star_cycle.size()]
		var hid_i: String = hero_pool[ui % hero_pool.size()]
		var rank_in_side: int = ui / 2
		var lane_slot: int = rank_in_side / 3
		var x_mag: float = clampf(1.6 + float(lane_slot) * 1.45, 1.4, 11.2)
		var ux: float = -x_mag if side_i == 0 else x_mag
		ctrl.call("sandbox_spawn_hero", side_i, hid_i, star_i, lane_i, ux)
		spawn_seq += 1

	# Settle initial spawn animations & caches before measuring
	for _w: int in range(3):
		await process_frame

	ctrl.set("perf_profiling", true)
	hud.set("perf_profiling", true)

	var mem_before: int = int(OS.get_static_memory_usage())
	var total_samples: Array[float] = []
	var form_samples: Array[float] = []
	var sync_samples: Array[float] = []
	var hud_samples: Array[float] = []
	var dt_frame: float = 1.0 / 60.0
	var peak_nodes: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))

	for f: int in range(target_frames):
		# Keep cores alive so all benchmark frames execute active combat
		if sim.cores[0] < 650.0:
			sim.cores[0] = 1200.0
		if sim.cores[1] < 650.0:
			sim.cores[1] = 1200.0

		# Replenish units outside the frame-150 death burst to sustain target unit load
		if f != 150 and f != 151 and sim.units.size() < target_units:
			var deficit: int = target_units - sim.units.size()
			for _di: int in range(mini(deficit, 4)):
				var r_side: int = spawn_seq % 2
				var r_lane: int = (spawn_seq / 2) % 3
				var r_star: int = star_cycle[spawn_seq % star_cycle.size()]
				var r_hid: String = hero_pool[spawn_seq % hero_pool.size()]
				var r_x: float = -8.5 if r_side == 0 else 8.5
				ctrl.call("sandbox_spawn_hero", r_side, r_hid, r_star, r_lane, r_x)
				spawn_seq += 1

		hud.set("last_hud_usec", 0)
		ctrl.set("last_formation_usec", 0)
		ctrl.set("last_sync_usec", 0)

		var t0: int = Time.get_ticks_usec()

		# Scripted combat stress bursts
		if f == 30:
			ctrl.call("sandbox_cast_spell", 0, "fire", 0, 2.0)
			ctrl.call("sandbox_cast_spell", 0, "ice", 1, 2.5)
			ctrl.call("sandbox_cast_spell", 0, "lightning", 2, 2.0)
		elif f == 90:
			vfx.call("hero_skill_vfx", "solan", Vector3(-3.5, 0.0, LaneSpace.LANES[0]), Vector3(0.5, 0.0, LaneSpace.LANES[0]), 0, "Nhật Trảm")
			vfx.call("hero_skill_vfx", "ezran", Vector3(-4.5, 0.0, LaneSpace.LANES[1]), Vector3(2.8, 0.0, LaneSpace.LANES[1]), 0, "Tinh Tiễn")
			vfx.call("hero_skill_vfx", "vesper", Vector3(1.2, 0.0, LaneSpace.LANES[1]), Vector3(-2.4, 0.0, LaneSpace.LANES[1]), 1, "Hố Sao")
			vfx.call("hero_skill_vfx", "kael", Vector3(-3.8, 0.0, LaneSpace.LANES[2]), Vector3(-1.2, 0.0, LaneSpace.LANES[2]), 0, "Băng Giáp")
			sim.resonance[0] = 100.0
			ctrl.call("command_pulse", Vector3(0.0, 0.0, LaneSpace.LANES[1]))
		elif f == 150:
			for tw: Dictionary in sim.towers:
				if int(tw.get("side", 0)) == 1 and float(tw.get("hp", 0.0)) > 0.0:
					DamageSystem.apply_tower_damage(sim, tw, 99999.0, 0)
					break
			var killed: int = 0
			for u_kill: Dictionary in sim.units:
				if float(u_kill.get("hp", 0.0)) > 0.0:
					DamageSystem.apply_damage(sim, u_kill, 99999.0, 1 - int(u_kill.get("side", 0)))
					killed += 1
					if killed >= 6:
						break
			ctrl.call("_consume_events")

		ctrl.call("advance", dt_frame)
		await process_frame
		var t1: int = Time.get_ticks_usec()

		total_samples.append(float(t1 - t0) / 1000.0)
		form_samples.append(float(int(ctrl.get("last_formation_usec"))) / 1000.0)
		sync_samples.append(float(int(ctrl.get("last_sync_usec"))) / 1000.0)
		hud_samples.append(float(int(hud.get("last_hud_usec"))) / 1000.0)

		var cur_nodes: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		if cur_nodes > peak_nodes:
			peak_nodes = cur_nodes

	var mem_after: int = int(OS.get_static_memory_usage())
	var mem_delta_kb: float = float(mem_after - mem_before) / 1024.0

	var total_avg_ms: float = _avg(total_samples)
	var total_p95_ms: float = _percentile(total_samples, 0.95)
	var total_p99_ms: float = _percentile(total_samples, 0.99)
	var form_p95_ms: float = _percentile(form_samples, 0.95)
	var sync_p95_ms: float = _percentile(sync_samples, 0.95)
	var hud_p95_ms: float = _percentile(hud_samples, 0.95)

	ctrl.set("perf_profiling", false)
	hud.set("perf_profiling", false)
	vp.queue_free()
	sess.set("active_battle", null)
	sess.set("active_replay", {})
	sess.set("sandbox_mode", false)
	if router != null:
		router.set("suppress_navigation", prev_suppress)
	if ab != null and ab.has_method("shutdown_audio"):
		ab.call("shutdown_audio")

	for _c: int in range(4):
		await process_frame

	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var orphans: int = maxi(0, orphans_after - orphans_before)

	print(
		"FRAME_STATS units=%d frames=%d total_avg_ms=%.3f total_p95_ms=%.3f total_p99_ms=%.3f formation_p95_ms=%.3f sync_p95_ms=%.3f hud_p95_ms=%.3f nodes=%d orphans=%d mem_delta_kb=%.1f"
		% [target_units, target_frames, total_avg_ms, total_p95_ms, total_p99_ms, form_p95_ms, sync_p95_ms, hud_p95_ms, peak_nodes, orphans, mem_delta_kb]
	)

	var ok: bool = (orphans == 0 and total_p95_ms <= 16.6)
	if not ok:
		push_error("bench_frame_stats FAILED: orphans=%d total_p95_ms=%.3f (limit 16.6ms)" % [orphans, total_p95_ms])
	quit(0 if ok else 1)


static func _avg(samples: Array[float]) -> float:
	if samples.is_empty():
		return 0.0
	var s: float = 0.0
	for v: float in samples:
		s += v
	return s / float(samples.size())


static func _percentile(samples: Array[float], pct: float) -> float:
	if samples.is_empty():
		return 0.0
	var sorted: Array[float] = samples.duplicate()
	sorted.sort()
	var idx: int = clampi(int(floor(float(sorted.size() - 1) * pct)), 0, sorted.size() - 1)
	return sorted[idx]
