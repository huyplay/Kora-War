class_name TestBattleController
extends RefCounted
## Verifies battle scene initialization, fixed-step progression, card commands, events, and HUD layout.


static func run(t: TestContext, tree: SceneTree) -> bool:
	var packed: PackedScene = load("res://scenes/battle.tscn") as PackedScene
	t.assert_true(packed != null, "battle_ctrl: battle.tscn loads")
	if packed == null:
		return false

	if Session != null:
		Session.active_battle = null

	var vp: SubViewport = SubViewport.new()
	vp.size = Vector2i(1280, 720)
	tree.root.add_child(vp)

	var scene_root: Node3D = packed.instantiate() as Node3D
	vp.add_child(scene_root)
	scene_root.call("set_battle_paused", true)
	await tree.process_frame
	await tree.process_frame

	var ctrl: BattleController = scene_root.get_node("Controller") as BattleController
	var arena: ArenaBuilder = scene_root.get_node("Arena") as ArenaBuilder
	var hud: BattleHud = scene_root.get_node("HudLayer/Hud") as BattleHud

	t.assert_eq(ctrl.sim.phase, "playing", "battle_ctrl: phase is playing")
	t.assert_eq(arena.tower_views.size(), 6, "battle_ctrl: 6 tower views created")
	t.assert_eq(arena.core_views.size(), 2, "battle_ctrl: 2 core views created")

	ctrl.advance(1.0)
	t.assert_eq(ctrl.sim.tick, 20, "battle_ctrl: advance(1.0) gives 20 ticks")

	# Pick first two hero cards in hand
	var hero_uid: int = -1
	var hero_uid_2: int = -1
	for c_var: Variant in ctrl.sim.hands[0]:
		var c: Dictionary = c_var as Dictionary
		if not DrawDeck.is_spell_id(str(c["id"])):
			if hero_uid < 0:
				hero_uid = int(c["uid"])
			elif hero_uid_2 < 0:
				hero_uid_2 = int(c["uid"])
	ctrl.sim.mana[0] = 10.0
	t.assert_eq(ctrl.command_play_card(hero_uid, Vector3(-10.0, 0.0, 0.0)), "", "battle_ctrl: legal hero deploy succeeds")
	ctrl.advance(0.05)
	t.assert_eq(ctrl.unit_views.size(), ctrl.sim.units.size(), "battle_ctrl: unit_views matches sim.units")

	if hero_uid_2 >= 0:
		ctrl.sim.mana[0] = 10.0
		t.assert_true(ctrl.command_play_card(hero_uid_2, Vector3(5.0, 0.0, 0.0)) != "", "battle_ctrl: enemy-side hero deploy fails")

	var before_ticks: int = ctrl.sim.tick
	ctrl.speed = 2.0
	ctrl.advance(1.0)
	t.assert_eq(ctrl.sim.tick - before_ticks, 40, "battle_ctrl: speed 2.0 adds 40 ticks in 1s")

	if not ctrl.sim.events.is_empty():
		var last_id: int = int((ctrl.sim.events.back() as Dictionary).get("id", 0))
		t.assert_eq(ctrl.last_event_id, last_id, "battle_ctrl: last_event_id matches tail event")

	var screen_rect: Rect2 = Rect2(Vector2.ZERO, Vector2(1280.0, 720.0))
	for i: int in range(hud._hand_cards.size()):
		var cv: CardView = hud._hand_cards[i]
		if cv.visible:
			var gr: Rect2 = cv.get_global_rect()
			t.assert_true(screen_rect.encloses(gr), "battle_ctrl: hand CardView %d enclosed in 1280x720 (%s)" % [i, str(gr)])

	# Bit-exact Deterministic 3D Replay verification
	if Session != null:
		Session.active_battle = null
		Session.active_replay = {}
	ctrl.speed = 1.0
	ctrl.start_match(GameData.default_arena_deck.duplicate(), GameData.enemy_arena_deck.duplicate(), 2026, "normal")
	ctrl.advance(4.0) # 80 natural ticks -> plenty of mana
	var rep_uid: int = -1
	for c_rep: Variant in ctrl.sim.hands[0]:
		var crd: Dictionary = c_rep as Dictionary
		var r_cid: String = str(crd.get("id", ""))
		if not DrawDeck.is_spell_id(r_cid) and float(GameData.get_hero(r_cid).get("cost", 3)) <= ctrl.sim.mana[0]:
			rep_uid = int(crd.get("uid", -1))
			break
	t.assert_true(rep_uid >= 0, "replay: found naturally affordable hero at tick 80")
	t.assert_eq(ctrl.command_play_card(rep_uid, Vector3(-10.2, 0.0, 0.0)), "", "replay: live command recorded")
	t.assert_eq(ctrl.recorded_commands.size(), 1, "replay: recorded_commands has 1 entry")
	ctrl.advance(3.0) # total 140 ticks
	var orig_rng: int = ctrl.sim.rng.state
	var orig_c1: float = ctrl.sim.cores[1]
	var orig_ucnt: int = ctrl.sim.units.size()
	var saved_cmds: Array = ctrl.recorded_commands.duplicate(true)

	if Session != null:
		Session.active_battle = null
		Session.active_replay = {
			"seed": 2026,
			"playerDeck": GameData.default_arena_deck.duplicate(),
			"enemyDeck": GameData.enemy_arena_deck.duplicate(),
			"difficulty": "normal",
			"mulligan": [],
			"commands": saved_cmds,
		}
	ctrl.start_match()
	t.assert_true(ctrl.is_replay, "replay: controller enters is_replay mode")
	t.assert_true(ctrl.command_play_card(0, Vector3(-10.0, 0.0, 0.0)) != "", "replay: blocks manual card play during replay")
	ctrl.advance(7.0) # replay all 140 ticks
	t.assert_eq(ctrl.sim.tick, 140, "replay: reaches exact tick 140")
	t.assert_eq(ctrl.sim.rng.state, orig_rng, "replay: bit-identical PRNG state after replay")
	t.assert_near(ctrl.sim.cores[1], orig_c1, 0.0001, "replay: bit-identical enemy core HP")
	t.assert_eq(ctrl.sim.units.size(), orig_ucnt, "replay: identical live unit count")
	if Session != null:
		Session.active_replay = {}
		Session.active_battle = null
		Session.sandbox_mode = true

	ctrl.start_match()
	t.assert_true(ctrl.is_sandbox, "sandbox: controller enters is_sandbox mode")
	t.assert_true(not ctrl.sim.ai_enabled, "sandbox: enemy AI starts disabled")
	var s3_id: int = ctrl.sandbox_spawn_hero(0, "solan", 3, 1, -4.0)
	var dum_id: int = ctrl.sandbox_spawn_dummy(1)
	t.assert_true(s3_id > 0 and dum_id > 0, "sandbox: spawns 3-star hero and 5000HP dummy")
	ctrl.advance(1.5)
	t.assert_near(ctrl.sim.mana[0], 10.0, 0.01, "sandbox: infinite mana stays at cap 10")
	t.assert_true(ctrl.get_hero_breakdown().size() >= 1, "sandbox: DPS breakdown tracks 3-star hero against dummy")
	ctrl.sim.cores[1] = 200.0
	ctrl.sandbox_reset_structures(false)
	t.assert_near(ctrl.sim.cores[1], ctrl.sim.max_core, 0.01, "sandbox: reset_structures restores core HP")
	ctrl.sandbox_clear_units()
	t.assert_eq(ctrl.sim.units.size(), 0, "sandbox: clear_units empties battlefield")
	if Session != null:
		Session.sandbox_mode = false
		Session.active_battle = null

	# Campaign Boss vs Non-Campaign verification
	if Session != null:
		Session.active_replay = {}
		Session.active_battle = null
		Session.sandbox_mode = false
		Session.start_campaign_stage(0)
	var boss_events: Array[Dictionary] = []
	ctrl.boss_spawned.connect(func(info: Dictionary) -> void:
		boss_events.append(info)
	)
	ctrl.start_match()
	t.assert_true(ctrl.is_campaign, "campaign: is_campaign is true for stage 0")
	t.assert_eq(boss_events.size(), 1, "campaign: boss_spawned emitted once")
	var boss_unit: Dictionary = {}
	for u_c: Dictionary in ctrl.sim.units:
		if bool(u_c.get("boss", false)):
			boss_unit = u_c
			break
	t.assert_true(not boss_unit.is_empty(), "campaign: spawns boss unit with boss == true")
	var st0: Dictionary = Session.get_campaign_stage(0) if Session != null else {}
	var base_boss_hp: float = float(GameData.get_hero(str(st0.get("bossHero", "lyra"))).get("hp", 100.0))
	t.assert_true(float(boss_unit.get("maxHp", 0.0)) > base_boss_hp, "campaign: boss maxHp exceeds base hero hp")

	if Session != null:
		Session.end_campaign_run()
		Session.active_battle = null

	# Wave 2 v13: Nightmare scaling & Daily Modifiers (iron_towers, fragile_core)
	var normal_boss_hp: float = float(boss_unit.get("maxHp", 0.0))
	if Session != null:
		var prog: Dictionary = Session.campaign_progress()
		var orig_camp_prog: Dictionary = prog.duplicate(true)
		var cleared_arr: Array = prog["cleared"] as Array
		cleared_arr[0] = true
		Session.active_battle = null
		t.assert_true(Session.start_campaign_stage(0, "nightmare"), "nightmare: starts cleared stage 0")
		ctrl.start_match()
		t.assert_eq(str(ctrl.campaign_info.get("mode", "")), "nightmare", "nightmare: campaign_info mode is nightmare")
		var nm_boss_hp: float = float(ctrl.campaign_info.get("maxHp", 0.0))
		t.assert_true(nm_boss_hp > normal_boss_hp, "nightmare: boss maxHp (%.1f) > normal boss maxHp (%.1f)" % [nm_boss_hp, normal_boss_hp])

		# Scan dayKeys for iron_towers and fragile_core
		var iron_day: int = -1
		var fragile_day: int = -1
		for dk: int in range(20400, 20500):
			Session.daily_day_override = dk
			var dc: Dictionary = Session.get_daily_challenge()
			for md_var: Variant in (dc.get("modifiers", []) as Array):
				var mid: String = str((md_var as Dictionary).get("id", ""))
				if mid == "iron_towers" and iron_day < 0:
					iron_day = dk
				elif mid == "fragile_core" and fragile_day < 0:
					fragile_day = dk
			if iron_day >= 0 and fragile_day >= 0:
				break
		t.assert_true(iron_day >= 0 and fragile_day >= 0, "daily: located test days with iron_towers and fragile_core")

		if iron_day >= 0:
			Session.daily_day_override = iron_day
			var dc_iron: Dictionary = Session.get_daily_challenge()
			var st_iron_idx: int = int(dc_iron.get("stage", 0))
			var base_thp_mult: float = float(Session.get_campaign_stage(st_iron_idx).get("towerHpMult", 1.0))
			Session.active_battle = null
			t.assert_true(Session.start_campaign_stage(st_iron_idx, "daily"), "daily iron_towers: stage starts")
			ctrl.start_match()
			var expected_thp: float = float(ctrl.sim.rules.get("towerHp", 400.0)) * base_thp_mult * 1.35
			var s1_thp: float = 0.0
			for tw_i: Dictionary in ctrl.sim.towers:
				if int(tw_i.get("side", 0)) == 1:
					s1_thp = float(tw_i.get("maxHp", 0.0))
					break
			t.assert_near(s1_thp, expected_thp, 0.5, "daily iron_towers: side-1 tower maxHp scaled 1.35x")

		if fragile_day >= 0:
			Session.daily_day_override = fragile_day
			var dc_frag: Dictionary = Session.get_daily_challenge()
			var st_frag_idx: int = int(dc_frag.get("stage", 0))
			Session.active_battle = null
			t.assert_true(Session.start_campaign_stage(st_frag_idx, "daily"), "daily fragile_core: stage starts")
			ctrl.start_match()
			t.assert_true(ctrl.sim.cores[0] < ctrl.sim.max_core, "daily fragile_core: player core starts reduced")
			t.assert_near(ctrl.sim.cores[0], ctrl.sim.max_core * 0.85, 0.5, "daily fragile_core: player core is 0.85x max_core")

		Session.daily_day_override = -1
		Session.end_campaign_run()
		Session.active_battle = null
		Session.save_data["campaign"] = orig_camp_prog

	ctrl.start_match(GameData.default_arena_deck.duplicate(), GameData.enemy_arena_deck.duplicate(), 2026, "normal")
	t.assert_true(not ctrl.is_campaign, "non-campaign: is_campaign is false")
	var found_boss_non_camp: bool = false
	for u_nc: Dictionary in ctrl.sim.units:
		if bool(u_nc.get("boss", false)):
			found_boss_non_camp = true
			break
	t.assert_true(not found_boss_non_camp, "non-campaign: zero boss units present")

	if Session != null:
		Session.active_battle = null
	vp.queue_free()
	await tree.process_frame
	return true
