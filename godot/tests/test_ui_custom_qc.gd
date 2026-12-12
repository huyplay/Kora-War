class_name TestUiCustomQc
extends RefCounted
## Custom v26 Full-Game UI QC Suite:
## 1) 27-shader compile check under res://assets/shaders/ (including abyss_mist.gdshader & unit_dissolve.gdshader).
## 1b) AudioBus Master Limiter, SFX Compressor, BGM LowPassFilter muffle toggle, & Router door clip_contents checks.
## 2) Multi-aspect mobile layout & >=44px touch-target ergonomics sweep across ALL 8 scenes & key overlays
##    at 1280x720, 1560x720, and 1152x720 (plus Battle OmniLight3D <= 7 pre/post stress bursts, BattleHud
##    _phase_track/_cam_btn/_chat_btn/Replay bar, and CameraRig.step_zoom() checks).
## 3) Mobile touch, swipe, tooltip & 3D flip gesture simulations across DeckBuilder, Chest, Mulligan,
##    BattleHud, Lobby Store/Quests/Drawers, Draft, Campaign, and Result.
## 4) Clean teardown verification (0 leaked SubViewports, 0 leaked root nodes, 0 playing audio streams).


static func run(t: TestContext, tree: SceneTree) -> bool:
	var router: Node = tree.root.get_node_or_null("Router")
	var sess: Node = tree.root.get_node_or_null("Session")
	var gd: Node = tree.root.get_node_or_null("GameData")
	var ab: Node = tree.root.get_node_or_null("AudioBus")
	t.assert_true(router != null and sess != null and gd != null, "ui_qc: core autoloads present")
	if router == null or sess == null or gd == null:
		return false

	var prev_suppress: bool = bool(router.get("suppress_navigation"))
	var sess_backup: Dictionary = (sess.get("save_data") as Dictionary).duplicate(true)
	var prev_last_result: Dictionary = (sess.get("last_result") as Dictionary).duplicate(true)
	var root_children_before: int = tree.root.get_child_count()
	router.set("suppress_navigation", true)

	# =========================================================================
	# 1. 27-Shader Compile Check
	# =========================================================================
	var shader_paths: Array[String] = _find_shaders("res://assets/shaders")
	shader_paths.sort()
	t.assert_eq(shader_paths.size(), 27, "ui_qc: all 27 .gdshader files found under res://assets/shaders/")
	t.assert_true(
		shader_paths.has("res://assets/shaders/ui/card_flip.gdshader"),
		"ui_qc: card_flip.gdshader exists under res://assets/shaders/ui/",
	)
	t.assert_true(
		shader_paths.has("res://assets/shaders/ui/arcane_war_table.gdshader"),
		"ui_qc: arcane_war_table.gdshader exists under res://assets/shaders/ui/",
	)
	t.assert_true(
		shader_paths.has("res://assets/shaders/env/abyss_mist.gdshader"),
		"ui_qc: abyss_mist.gdshader exists under res://assets/shaders/env/",
	)
	t.assert_true(
		shader_paths.has("res://assets/shaders/vfx/unit_dissolve.gdshader"),
		"ui_qc: unit_dissolve.gdshader exists under res://assets/shaders/vfx/",
	)
	var compiled_ok: int = 0
	for sh_path: String in shader_paths:
		var sh: Shader = load(sh_path) as Shader
		var ok_sh: bool = false
		if sh != null and sh.code.strip_edges().length() > 16:
			var _uniforms: Array = sh.get_shader_uniform_list()
			var smat: ShaderMaterial = ShaderMaterial.new()
			smat.shader = sh
			ok_sh = (smat.shader == sh)
		if ok_sh:
			compiled_ok += 1
		else:
			push_error("ui_qc: shader failed to load/compile: %s" % sh_path)
	t.assert_eq(compiled_ok, 27, "ui_qc: all 27 shaders compile and bind cleanly")

	# =========================================================================
	# 1b. AudioBus DSP Effects / Muffle Toggle & Router Door Clipping
	# =========================================================================
	var master_bus: int = AudioServer.get_bus_index(&"Master")
	var sfx_bus: int = AudioServer.get_bus_index(&"SFX")
	var bgm_bus: int = AudioServer.get_bus_index(&"BGM")
	t.assert_true(
		master_bus >= 0 and sfx_bus >= 0 and bgm_bus >= 0,
		"ui_qc: AudioServer Master, SFX, and BGM buses exist",
	)

	var has_master_limiter: bool = false
	if master_bus >= 0:
		for ei_m: int in range(AudioServer.get_bus_effect_count(master_bus)):
			if AudioServer.get_bus_effect(master_bus, ei_m) is AudioEffectLimiter and AudioServer.is_bus_effect_enabled(master_bus, ei_m):
				has_master_limiter = true
				break
	t.assert_true(has_master_limiter, "ui_qc: AudioBus Master bus has enabled AudioEffectLimiter")

	var has_sfx_compressor: bool = false
	if sfx_bus >= 0:
		for ei_s: int in range(AudioServer.get_bus_effect_count(sfx_bus)):
			if AudioServer.get_bus_effect(sfx_bus, ei_s) is AudioEffectCompressor and AudioServer.is_bus_effect_enabled(sfx_bus, ei_s):
				has_sfx_compressor = true
				break
	t.assert_true(has_sfx_compressor, "ui_qc: AudioBus SFX bus has enabled AudioEffectCompressor")

	var bgm_lpf_idx: int = -1
	if bgm_bus >= 0:
		for ei_b: int in range(AudioServer.get_bus_effect_count(bgm_bus)):
			if AudioServer.get_bus_effect(bgm_bus, ei_b) is AudioEffectLowPassFilter:
				bgm_lpf_idx = ei_b
				break
	t.assert_true(bgm_lpf_idx >= 0, "ui_qc: AudioBus BGM bus has AudioEffectLowPassFilter")
	t.assert_true(
		ab != null and ab.has_method("set_bgm_muffled"),
		"ui_qc: AudioBus exposes set_bgm_muffled()",
	)
	if ab != null and ab.has_method("set_bgm_muffled") and bgm_bus >= 0 and bgm_lpf_idx >= 0:
		ab.call("set_bgm_muffled", true)
		t.assert_true(
			AudioServer.is_bus_effect_enabled(bgm_bus, bgm_lpf_idx),
			"ui_qc: AudioBus.set_bgm_muffled(true) enables BGM LowPassFilter",
		)
		ab.call("set_bgm_muffled", false)
		t.assert_true(
			not AudioServer.is_bus_effect_enabled(bgm_bus, bgm_lpf_idx),
			"ui_qc: AudioBus.set_bgm_muffled(false) bypasses BGM LowPassFilter",
		)

	var r_left_door: Control = router.get("_left_door") as Control
	var r_right_door: Control = router.get("_right_door") as Control
	t.assert_true(
		r_left_door != null and r_left_door.clip_contents and r_right_door != null and r_right_door.clip_contents,
		"ui_qc: Router sliding doors have clip_contents == true",
	)

	# =========================================================================
	# 2. Multi-Aspect Mobile Layout & >=44px Touch-Target Ergonomics Sweep
	# =========================================================================
	var cui: Dictionary = (gd.call("combat_ui") as Dictionary) if gd.has_method("combat_ui") else {}
	var touch_scale: float = clampf(float(cui.get("mobileTouchScale", 1.0)), 0.85, 1.35)
	var min_touch_h: float = 44.0 * touch_scale - 0.5
	var min_cta_h: float = 48.0 - 0.5
	var min_result_cta_h: float = 52.0 - 0.5

	var aspect_resolutions: Array[Vector2i] = [
		Vector2i(1280, 720), # 16:9 baseline
		Vector2i(1560, 720), # 19.5:9 widescreen mobile
		Vector2i(1152, 720), # 16:10 tablet
	]

	for res: Vector2i in aspect_resolutions:
		var res_tag: String = "%dx%d" % [res.x, res.y]
		var vp_bounds: Rect2 = Rect2(Vector2.ZERO, Vector2(float(res.x), float(res.y))).grow(2.0)

		# 2.1 DeckBuilder (+ Strategy Drawer open)
		var vp_deck: SubViewport = _make_test_viewport(tree, res)
		var deck_scene: Control = (load("res://scenes/deck_builder.tscn") as PackedScene).instantiate() as Control
		vp_deck.add_child(deck_scene)
		await _settle_frames(tree, 3)

		_assert_scene_buttons_layout(t, deck_scene, vp_bounds, true, min_touch_h, "deck_builder@%s" % res_tag)
		var save_btn: Button = deck_scene.get("_save_btn") as Button
		t.assert_true(
			save_btn != null and save_btn.get_global_rect().size.y >= min_cta_h,
			"ui_qc: deck_builder@%s primary save CTA >= 48px" % res_tag,
		)
		if deck_scene.has_method("_set_strategy_drawer_open"):
			deck_scene.call("_set_strategy_drawer_open", true)
			await tree.create_timer(0.18).timeout
			await _settle_frames(tree, 2)
			var strat_dr: Control = deck_scene.get("_strategy_drawer") as Control
			if strat_dr != null:
				strat_dr.scale = Vector2.ONE
				t.assert_true(
					vp_bounds.encloses(strat_dr.get_global_rect()),
					"ui_qc: deck_strategy_drawer@%s root panel enclosed in viewport" % res_tag,
				)
				_assert_scene_buttons_layout(t, strat_dr, vp_bounds, true, min_touch_h, "deck_strategy_drawer@%s" % res_tag)
		await _free_viewport(tree, vp_deck)

		# 2.2 Draft (ban phase + pick phase after lock_bans())
		var vp_draft: SubViewport = _make_test_viewport(tree, res)
		var draft_scene: Control = (load("res://scenes/draft.tscn") as PackedScene).instantiate() as Control
		vp_draft.add_child(draft_scene)
		await _settle_frames(tree, 3)

		_assert_scene_buttons_layout(t, draft_scene, vp_bounds, true, min_touch_h, "draft_ban@%s" % res_tag)
		if draft_scene.has_method("lock_bans"):
			draft_scene.call("lock_bans")
			await _settle_frames(tree, 3)
			_assert_scene_buttons_layout(t, draft_scene, vp_bounds, true, min_touch_h, "draft_pick@%s" % res_tag)
		await _free_viewport(tree, vp_draft)

		# 2.3 Mulligan
		sess.set("active_battle", null)
		var vp_mul: SubViewport = _make_test_viewport(tree, res)
		var mul_scene: Node3D = (load("res://scenes/mulligan.tscn") as PackedScene).instantiate() as Node3D
		vp_mul.add_child(mul_scene)
		await _settle_frames(tree, 3)

		_assert_scene_buttons_layout(t, mul_scene, vp_bounds, true, min_touch_h, "mulligan@%s" % res_tag)
		var confirm_btn: Button = mul_scene.get("_confirm_btn") as Button
		t.assert_true(
			confirm_btn != null and confirm_btn.get_global_rect().size.y >= min_cta_h,
			"ui_qc: mulligan@%s primary confirm CTA >= 48px" % res_tag,
		)
		await _free_viewport(tree, vp_mul)
		sess.set("active_battle", null)

		# 2.4 Battle (enforce_min_touch_h = true + _phase_track/_cam_btn/_chat_btn + CameraRig.step_zoom + OmniLight3D <= 7 pre/post bursts)
		sess.set("active_battle", null)
		sess.set("active_replay", {})
		var vp_battle: SubViewport = _make_test_viewport(tree, res)
		var battle_scene: Node3D = (load("res://scenes/battle.tscn") as PackedScene).instantiate() as Node3D
		vp_battle.add_child(battle_scene)
		battle_scene.call("set_battle_paused", true)
		await _settle_frames(tree, 3)

		_assert_scene_buttons_layout(t, battle_scene, vp_bounds, true, min_touch_h, "battle@%s" % res_tag)
		var bhud_b: Control = battle_scene.get("hud") as Control
		var brig_b: CameraRig = battle_scene.get("camera_rig") as CameraRig
		var bctrl_b: BattleController = battle_scene.get("controller") as BattleController
		t.assert_true(bhud_b != null and brig_b != null and bctrl_b != null, "ui_qc: battle@%s hud, camera_rig, controller present" % res_tag)
		if bhud_b != null:
			var p_track: Control = bhud_b.get("_phase_track") as Control
			var x2_wrap: Control = bhud_b.get("_x2_countdown_wrap") as Control
			var boss_wrap: Control = bhud_b.get("_boss_bar_wrap") as Control
			t.assert_true(
				p_track != null and p_track.visible and vp_bounds.encloses(p_track.get_global_rect()),
				"ui_qc: battle@%s BattleHud _phase_track present and enclosed" % res_tag,
			)
			if p_track != null and x2_wrap != null:
				t.assert_true(
					not p_track.get_global_rect().intersects(x2_wrap.get_global_rect()),
					"ui_qc: battle@%s _phase_track clears _x2_countdown_wrap" % res_tag,
				)
			if p_track != null and boss_wrap != null:
				t.assert_true(
					not p_track.get_global_rect().intersects(boss_wrap.get_global_rect()),
					"ui_qc: battle@%s _phase_track clears _boss_bar_wrap" % res_tag,
				)
			var cam_btn: Button = bhud_b.get("_cam_btn") as Button
			var chat_btn: Button = bhud_b.get("_chat_btn") as Button
			t.assert_true(
				cam_btn != null and cam_btn.visible and maxf(cam_btn.get_global_rect().size.y, cam_btn.custom_minimum_size.y) >= min_touch_h,
				"ui_qc: battle@%s BattleHud _cam_btn >= 44px" % res_tag,
			)
			t.assert_true(
				chat_btn != null and chat_btn.visible and maxf(chat_btn.get_global_rect().size.y, chat_btn.custom_minimum_size.y) >= min_touch_h,
				"ui_qc: battle@%s BattleHud _chat_btn >= 44px" % res_tag,
			)
			var hand_cards_b: Array = bhud_b.get("_hand_cards") as Array
			if cam_btn != null:
				var cam_r: Rect2 = cam_btn.get_global_rect().grow(-1.0)
				var cam_overlaps_hand: bool = false
				for hc_v: Variant in hand_cards_b:
					var hc: Control = hc_v as Control
					if hc != null and hc.visible and cam_r.intersects(hc.get_global_rect().grow(-1.0)):
						cam_overlaps_hand = true
				t.assert_true(
					not cam_overlaps_hand,
					"ui_qc: battle@%s _cam_btn zero overlap with hand cards" % res_tag,
				)

		if brig_b != null:
			t.assert_true(not brig_b.is_view_modified(), "ui_qc: battle@%s CameraRig starts unmodified" % res_tag)
			brig_b.step_zoom()
			t.assert_true(brig_b.is_view_modified(), "ui_qc: battle@%s CameraRig.step_zoom() #1 (0.86) marks modified" % res_tag)
			brig_b.step_zoom()
			t.assert_true(brig_b.is_view_modified(), "ui_qc: battle@%s CameraRig.step_zoom() #2 (1.14) stays modified" % res_tag)
			brig_b.step_zoom()
			t.assert_true(not brig_b.is_view_modified(), "ui_qc: battle@%s CameraRig.step_zoom() #3 (1.0) resets unmodified" % res_tag)
			brig_b.set("_target_pan_x", 1.4)
			t.assert_true(brig_b.is_view_modified(), "ui_qc: battle@%s CameraRig pan > 0.35 marks modified" % res_tag)
			brig_b.step_zoom()
			t.assert_true(not brig_b.is_view_modified(), "ui_qc: battle@%s CameraRig.step_zoom() recenters panned view" % res_tag)

		var omni_cnt: int = _count_visible_omni_lights(battle_scene)
		t.assert_true(
			omni_cnt <= 7,
			"ui_qc: battle@%s active visible OmniLight3D count %d <= 7" % [res_tag, omni_cnt],
		)

		# Trigger Fire/Ice/Lightning spells, Core Resonance, Tower collapse & unit deaths, then verify OmniLight3D <= 7!
		if bctrl_b != null and bctrl_b.sim != null:
			bctrl_b.sim.ai_enabled = false
			bctrl_b.sandbox_spawn_hero(0, "solan", 2, 0, -2.0)
			bctrl_b.sandbox_spawn_hero(1, "brann", 2, 0, 2.2)
			bctrl_b.sandbox_spawn_hero(1, "nyx", 2, 1, 2.5)
			bctrl_b.sandbox_spawn_hero(1, "vesper", 2, 2, 2.1)
			bctrl_b.sandbox_cast_spell(0, "fire", 0, 2.0)
			bctrl_b.sandbox_cast_spell(0, "ice", 1, 2.4)
			bctrl_b.sandbox_cast_spell(0, "lightning", 2, 2.0)
			bctrl_b.advance(0.75)
			bctrl_b.sim.resonance[0] = 100.0
			bctrl_b.command_pulse(Vector3(0.0, 0.0, LaneSpace.LANES[1]))
			for tw_qc: Dictionary in bctrl_b.sim.towers:
				if int(tw_qc.get("side", 0)) == 1 and float(tw_qc.get("hp", 0.0)) > 0.0:
					DamageSystem.apply_tower_damage(bctrl_b.sim, tw_qc, 99999.0, 0)
					break
			var killed_qc: int = 0
			for u_qc: Dictionary in bctrl_b.sim.units:
				if float(u_qc.get("hp", 0.0)) > 0.0:
					DamageSystem.apply_damage(bctrl_b.sim, u_qc, 99999.0, 1 - int(u_qc.get("side", 0)))
					killed_qc += 1
					if killed_qc >= 3:
						break
			bctrl_b.advance(0.05)
			await _settle_frames(tree, 2)
			var omni_burst: int = _count_visible_omni_lights(battle_scene)
			t.assert_true(
				omni_burst <= 7,
				"ui_qc: battle@%s post-burst active OmniLight3D count %d <= 7" % [res_tag, omni_burst],
			)
		await _free_viewport(tree, vp_battle)
		sess.set("active_battle", null)

		# 2.4b Battle Replay Bar layout check (<= 640px width, >= 44px play/pause, speed_btn hidden, 0 overlap)
		sess.set("active_replay", {
			"seed": 2026,
			"playerDeck": (gd.get("default_arena_deck") as Array).duplicate(),
			"enemyDeck": (gd.get("enemy_arena_deck") as Array).duplicate(),
			"difficulty": "normal",
			"mulligan": [],
			"commands": [],
		})
		var vp_rep: SubViewport = _make_test_viewport(tree, res)
		var rep_scene: Node3D = (load("res://scenes/battle.tscn") as PackedScene).instantiate() as Node3D
		vp_rep.add_child(rep_scene)
		rep_scene.call("set_battle_paused", true)
		await _settle_frames(tree, 3)

		var rep_hud: Control = rep_scene.get("hud") as Control
		if rep_hud != null:
			var r_bar: Control = rep_hud.get("_replay_bar") as Control
			var r_play: Button = rep_hud.get("_replay_play_btn") as Button
			var r_track: Control = rep_hud.get("_replay_track") as Control
			var r_spd: Button = rep_hud.get("_speed_btn") as Button
			t.assert_true(
				r_bar != null and r_bar.visible and r_bar.get_global_rect().size.x <= 640.5,
				"ui_qc: battle_replay@%s _replay_bar visible and width <= 640px" % res_tag,
			)
			t.assert_true(
				r_play != null and r_play.visible and maxf(r_play.get_global_rect().size.y, r_play.custom_minimum_size.y) >= min_touch_h,
				"ui_qc: battle_replay@%s _replay_play_btn >= 44px" % res_tag,
			)
			t.assert_true(r_track != null and r_track.visible, "ui_qc: battle_replay@%s _replay_track visible" % res_tag)
			t.assert_true(r_spd != null and not r_spd.visible, "ui_qc: battle_replay@%s top _speed_btn hidden during replay" % res_tag)
		_assert_scene_buttons_layout(t, rep_scene, vp_bounds, true, min_touch_h, "battle_replay@%s" % res_tag)
		await _free_viewport(tree, vp_rep)
		sess.set("active_replay", {})
		sess.set("active_battle", null)

		# 2.5 Campaign (Chapter 1 + set_chapter(1, false) + _open_daily_modal())
		if sess.has_method("qa_seed_campaign_progress"):
			sess.call("qa_seed_campaign_progress")
		var vp_camp: SubViewport = _make_test_viewport(tree, res)
		var camp_scene: Control = (load("res://scenes/campaign.tscn") as PackedScene).instantiate() as Control
		vp_camp.add_child(camp_scene)
		await _settle_frames(tree, 3)

		_assert_scene_buttons_layout(t, camp_scene, vp_bounds, true, min_touch_h, "campaign_ch1@%s" % res_tag)
		if camp_scene.has_method("set_chapter"):
			camp_scene.call("set_chapter", 1, false)
			await _settle_frames(tree, 2)
			_assert_scene_buttons_layout(t, camp_scene, vp_bounds, true, min_touch_h, "campaign_ch2@%s" % res_tag)
		if camp_scene.has_method("_open_daily_modal"):
			camp_scene.call("_open_daily_modal")
			await _settle_frames(tree, 3)
			var daily_panel: Control = camp_scene.get("_daily_panel") as Control
			var daily_overlay: Control = camp_scene.get("_daily_overlay") as Control
			if daily_panel != null:
				t.assert_true(
					vp_bounds.encloses(daily_panel.get_global_rect()),
					"ui_qc: campaign_daily@%s modal panel enclosed in viewport" % res_tag,
				)
			if daily_overlay != null:
				_assert_scene_buttons_layout(t, daily_overlay, vp_bounds, true, min_touch_h, "campaign_daily@%s" % res_tag)
		await _free_viewport(tree, vp_camp)

		# 2.6 Result (Victory + Campaign/Daily seeded result, all CTAs >= 52px)
		sess.set("last_result", {})
		var vp_res_vic: SubViewport = _make_test_viewport(tree, res)
		var res_vic_scene: Node3D = (load("res://scenes/result.tscn") as PackedScene).instantiate() as Node3D
		vp_res_vic.add_child(res_vic_scene)
		await _settle_frames(tree, 3)

		_assert_scene_buttons_layout(t, res_vic_scene, vp_bounds, true, min_touch_h, "result_victory@%s" % res_tag)
		_assert_all_ctas_min_height(t, res_vic_scene, min_result_cta_h, "result_victory@%s" % res_tag)
		await _free_viewport(tree, vp_res_vic)

		sess.set("last_result", _make_seeded_campaign_result())
		var vp_res_camp: SubViewport = _make_test_viewport(tree, res)
		var res_camp_scene: Node3D = (load("res://scenes/result.tscn") as PackedScene).instantiate() as Node3D
		vp_res_camp.add_child(res_camp_scene)
		await _settle_frames(tree, 3)

		_assert_scene_buttons_layout(t, res_camp_scene, vp_bounds, true, min_touch_h, "result_campaign@%s" % res_tag)
		_assert_all_ctas_min_height(t, res_camp_scene, min_result_cta_h, "result_campaign@%s" % res_tag)
		await _free_viewport(tree, vp_res_camp)
		sess.set("last_result", {})

		# 2.7 SettingsPopup (root modal panel enclosed inside vp_bounds, >180px vertical margin, all buttons/CheckButtons >= 44px)
		var vp_set: SubViewport = _make_test_viewport(tree, res)
		var set_scene: Control = (load("res://scenes/settings_popup.tscn") as PackedScene).instantiate() as Control
		vp_set.add_child(set_scene)
		await _settle_frames(tree, 3)

		var set_panel: Control = set_scene.get("modal_panel") as Control
		if set_panel == null:
			set_panel = _find_first_panel_container(set_scene)
		t.assert_true(
			set_panel != null and vp_bounds.encloses(set_panel.get_global_rect()),
			"ui_qc: settings_popup@%s root modal panel enclosed in viewport" % res_tag,
		)
		if set_panel != null:
			var vert_margin: float = float(res.y) - set_panel.get_global_rect().size.y
			t.assert_true(
				vert_margin > 180.0,
				"ui_qc: settings_popup@%s vertical margin %.1fpx > 180px" % [res_tag, vert_margin],
			)
		_assert_scene_buttons_layout(t, set_scene, vp_bounds, true, min_touch_h, "settings_popup@%s" % res_tag)
		await _free_viewport(tree, vp_set)

		# 2.8 Lobby Main Hub + Chest Ceremony + All Modals & Side Drawers
		var vp_lobby: SubViewport = _make_test_viewport(tree, res)
		var lobby_scene: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate() as Node3D
		vp_lobby.add_child(lobby_scene)
		await _settle_frames(tree, 3)

		_assert_scene_buttons_layout(t, lobby_scene, vp_bounds, true, min_touch_h, "lobby_hub@%s" % res_tag)
		for cta_key: String in ["btn_quick", "_campaign_btn", "btn_draft", "btn_deck", "_ready_chest_btn"]:
			var l_cta: Button = lobby_scene.get(cta_key) as Button
			t.assert_true(
				l_cta != null and l_cta.get_global_rect().size.y >= min_cta_h,
				"ui_qc: lobby_hub@%s primary CTA %s >= 48px" % [res_tag, cta_key],
			)

		# Chest ceremony
		lobby_scene.call("_open_chest_reward", -1)
		await _settle_frames(tree, 3)
		_assert_scene_buttons_layout(t, lobby_scene, vp_bounds, true, min_touch_h, "lobby_chest@%s" % res_tag)
		var modal_layer: Control = lobby_scene.get("_modal_layer") as Control
		var chest_btns: Array[Button] = []
		var chest_all: Array[Button] = []
		if modal_layer != null:
			_collect_visible_buttons(modal_layer, lobby_scene, false, chest_btns, chest_all)
		var found_claim_cta: bool = false
		var found_flip_cta: bool = false
		for cb: Button in chest_btns:
			if cb.text.find("NHẬN THƯỞNG") >= 0 and cb.get_global_rect().size.y >= min_cta_h:
				found_claim_cta = true
			if cb.text.find("LẬT THẺ") >= 0 and cb.get_global_rect().size.y >= min_cta_h:
				found_flip_cta = true
		t.assert_true(found_claim_cta and found_flip_cta, "ui_qc: lobby_chest@%s flip & claim CTAs >= 48px" % res_tag)

		# Store modal with 20 store items
		var gd_content: Dictionary = gd.get("content") as Dictionary
		var had_items_key: bool = gd_content.has("items")
		var prev_items: Variant = (gd_content.get("items", []) as Array).duplicate(true) if gd_content.get("items", null) is Array else gd_content.get("items", null)
		gd_content["items"] = _make_twenty_store_items(gd)

		lobby_scene.call("_open_store_modal")
		await _settle_frames(tree, 3)
		var store_panel: Control = lobby_scene.get("_active_modal_panel") as Control
		t.assert_true(
			store_panel != null and vp_bounds.encloses(store_panel.get_global_rect()) and store_panel.get_global_rect().size.y <= 568.5,
			"ui_qc: lobby_store@%s root modal panel enclosed in viewport (<=568px) with 20 store items" % res_tag,
		)
		_assert_scene_buttons_layout(t, modal_layer, vp_bounds, true, min_touch_h, "lobby_store@%s" % res_tag)

		if had_items_key:
			gd_content["items"] = prev_items
		else:
			gd_content.erase("items")

		# Remaining Lobby modals & side drawers
		var lobby_overlays: Array[Array] = [
			["_open_quests_modal", "lobby_quests"],
			["_open_pvp_modal", "lobby_pvp"],
			["_open_ranking_modal", "lobby_ranking"],
			["_open_codex_modal", "lobby_codex"],
			["_open_clan_drawer", "lobby_clan"],
			["_open_event_drawer", "lobby_event"],
		]
		for ov_pair: Array in lobby_overlays:
			var m_name: String = str(ov_pair[0])
			var tag_prefix: String = str(ov_pair[1])
			lobby_scene.call(m_name)
			await _settle_frames(tree, 3)
			var ov_panel: Control = lobby_scene.get("_active_modal_panel") as Control
			t.assert_true(
				ov_panel != null and vp_bounds.encloses(ov_panel.get_global_rect()),
				"ui_qc: %s@%s root panel enclosed in viewport" % [tag_prefix, res_tag],
			)
			_assert_scene_buttons_layout(t, modal_layer, vp_bounds, true, min_touch_h, "%s@%s" % [tag_prefix, res_tag])

		await _free_viewport(tree, vp_lobby)

	# =========================================================================
	# 3. Mobile Touch, Swipe, Tooltip & 3D Flip Gesture Simulation
	# =========================================================================

	# 3a. Scroll-vs-Tap & Long-Press Disambiguation inside ScrollContainer
	var vp_scroll: SubViewport = _make_test_viewport(tree, Vector2i(1280, 720))
	var scroll_box: ScrollContainer = ScrollContainer.new()
	scroll_box.position = Vector2(80.0, 60.0)
	scroll_box.size = Vector2(320.0, 220.0)
	scroll_box.custom_minimum_size = Vector2(320.0, 220.0)
	vp_scroll.add_child(scroll_box)

	var scroll_vb: VBoxContainer = VBoxContainer.new()
	scroll_vb.custom_minimum_size = Vector2(280.0, 960.0)
	scroll_vb.add_theme_constant_override("separation", 16)
	scroll_box.add_child(scroll_vb)

	var scroll_cards: Array[CardView] = []
	for idx_sc: int in range(5):
		var sc_cv: CardView = CardView.new()
		scroll_vb.add_child(sc_cv)
		sc_cv.setup("solan", 100 + idx_sc, false, Vector2(102.0, 136.0))
		sc_cv.set_interactive(true)
		scroll_cards.append(sc_cv)
	await _settle_frames(tree, 3)

	var target_cv: CardView = scroll_cards[0]
	var tap_hits: Array[int] = [0]
	var long_hits: Array[int] = [0]
	target_cv.tapped.connect(func(_c: CardView) -> void: tap_hits[0] += 1)
	target_cv.long_pressed.connect(func(_c: CardView) -> void: long_hits[0] += 1)

	var local_pt: Vector2 = Vector2(46.0, 58.0)
	var down_ev: InputEventMouseButton = InputEventMouseButton.new()
	down_ev.button_index = MOUSE_BUTTON_LEFT
	down_ev.pressed = true
	down_ev.position = local_pt
	down_ev.global_position = target_cv.get_global_rect().position + local_pt
	target_cv._gui_input(down_ev)

	# Scroll the parent ScrollContainer so card global position shifts significantly
	var before_global_y: float = target_cv.get_global_rect().position.y
	scroll_box.scroll_vertical = 110
	await _settle_frames(tree, 2)
	var after_global_y: float = target_cv.get_global_rect().position.y
	t.assert_true(
		absf(after_global_y - before_global_y) > 24.0,
		"ui_qc: ScrollContainer vertical scroll shifts CardView global position",
	)
	# Advance past long-press threshold (0.35s) and release at same local_pt
	target_cv._process(0.20)
	target_cv._process(0.22)
	var up_ev: InputEventMouseButton = InputEventMouseButton.new()
	up_ev.button_index = MOUSE_BUTTON_LEFT
	up_ev.pressed = false
	up_ev.position = local_pt
	up_ev.global_position = target_cv.get_global_rect().position + local_pt
	target_cv._gui_input(up_ev)

	t.assert_eq(tap_hits[0], 0, "ui_qc: CardView cancels tap when parent ScrollContainer scrolls")
	t.assert_eq(long_hits[0], 0, "ui_qc: CardView cancels long_press when parent ScrollContainer scrolls")

	# Confirm stationary tap without scrolling still fires tapped cleanly
	var clean_down: InputEventMouseButton = InputEventMouseButton.new()
	clean_down.button_index = MOUSE_BUTTON_LEFT
	clean_down.pressed = true
	clean_down.position = local_pt
	clean_down.global_position = target_cv.get_global_rect().position + local_pt
	target_cv._gui_input(clean_down)
	await _settle_frames(tree, 1)
	var clean_up: InputEventMouseButton = InputEventMouseButton.new()
	clean_up.button_index = MOUSE_BUTTON_LEFT
	clean_up.pressed = false
	clean_up.position = local_pt
	clean_up.global_position = target_cv.get_global_rect().position + local_pt
	target_cv._gui_input(clean_up)
	t.assert_eq(tap_hits[0], 1, "ui_qc: CardView stationary tap fires cleanly when not scrolling")
	await _free_viewport(tree, vp_scroll)

	# 3b. DeckBuilder 1-tap swap_card at 14/14, slot switching 0 -> 1 -> 2, and active-only synergy bar
	var clean_save: Dictionary = sess.call("default_save") as Dictionary
	sess.set("save_data", clean_save)
	sess.call("switch_deck_slot", 0)

	var vp_db: SubViewport = _make_test_viewport(tree, Vector2i(1280, 720))
	var db_ui: Control = (load("res://scenes/deck_builder.tscn") as PackedScene).instantiate() as Control
	vp_db.add_child(db_ui)
	await _settle_frames(tree, 3)

	var init_cards: Array = db_ui.get("_cards") as Array
	t.assert_eq(init_cards.size(), 14, "ui_qc: DeckBuilder starts at 14/14")
	t.assert_true(bool(db_ui.call("is_valid")), "ui_qc: DeckBuilder initial 14/14 deck is valid")

	var syn_flow: Control = db_ui.get("_synergy_flow") as Control
	t.assert_true(syn_flow != null, "ui_qc: DeckBuilder has _synergy_flow")
	var syn_labels: Array[String] = _collect_label_texts(syn_flow)
	var has_fraction_pill: bool = false
	for sl_txt: String in syn_labels:
		if sl_txt.find("/") >= 0:
			has_fraction_pill = true
	t.assert_true(
		not has_fraction_pill,
		"ui_qc: DeckBuilder active-only synergy bar renders zero '1/2' inactive fraction pills",
	)

	var existing_hero: String = ""
	for c_var: Variant in init_cards:
		var cid_s: String = str(c_var)
		if not DrawDeck.is_spell_id(cid_s):
			existing_hero = cid_s
			break
	var candidate_hero: String = ""
	var heroes_list: Array = gd.get("heroes_list") as Array
	for h_var: Variant in heroes_list:
		var hd: Dictionary = h_var as Dictionary
		var hid_cand: String = str(hd.get("id", ""))
		if hid_cand != "" and not init_cards.has(hid_cand):
			candidate_hero = hid_cand
			break

	t.assert_true(
		existing_hero != "" and candidate_hero != "" and db_ui.has_method("swap_card"),
		"ui_qc: DeckBuilder exposes swap_card and swap candidates exist",
	)
	if existing_hero != "" and candidate_hero != "" and db_ui.has_method("swap_card"):
		var pre_existing_cnt: int = _count_in_array(init_cards, existing_hero)
		var swap_err: String = _invoke_deck_swap(db_ui, existing_hero, candidate_hero)
		var post_cards: Array = db_ui.get("_cards") as Array
		t.assert_eq(swap_err, "", "ui_qc: DeckBuilder 1-tap swap_card at 14/14 succeeds without error")
		t.assert_eq(post_cards.size(), 14, "ui_qc: DeckBuilder swap_card keeps deck at 14/14")
		t.assert_eq(
			_count_in_array(post_cards, candidate_hero),
			1,
			"ui_qc: DeckBuilder swap_card inserts new hero into 14/14 deck",
		)
		t.assert_eq(
			_count_in_array(post_cards, existing_hero),
			pre_existing_cnt - 1,
			"ui_qc: DeckBuilder swap_card removes 1 copy of replaced hero",
		)
		t.assert_true(bool(db_ui.call("is_valid")), "ui_qc: DeckBuilder remains valid after swap_card")

	var slot0_snapshot: Array = (db_ui.get("_cards") as Array).duplicate()
	for target_slot: int in [1, 2, 0]:
		db_ui.call("_on_slot_tab_pressed", target_slot)
		await _settle_frames(tree, 1)
		var slot_cards: Array = db_ui.get("_cards") as Array
		t.assert_eq(slot_cards.size(), 14, "ui_qc: DeckBuilder slot %d has 14 cards" % target_slot)
		t.assert_true(bool(db_ui.call("is_valid")), "ui_qc: DeckBuilder slot %d deck is valid" % target_slot)
	t.assert_eq(
		_count_in_array(db_ui.get("_cards") as Array, candidate_hero),
		_count_in_array(slot0_snapshot, candidate_hero),
		"ui_qc: DeckBuilder slot switching 0 -> 1 -> 2 -> 0 preserves modified slot 0 deck",
	)
	await _free_viewport(tree, vp_db)

	# 3c. UiFx.play_card_flip_3d & CardView.set_flip_3d mid-flip (0.5) and rest invariants
	var vp_flip: SubViewport = _make_test_viewport(tree, Vector2i(1280, 720))
	var flip_stage: Control = Control.new()
	flip_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vp_flip.add_child(flip_stage)

	var fx_layer: Control = Control.new()
	fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flip_stage.add_child(fx_layer)

	var flip_cv: CardView = CardView.new()
	flip_cv.position = Vector2(480.0, 220.0)
	flip_stage.add_child(flip_cv)
	flip_cv.setup("vesper", 77, false, Vector2(144.0, 192.0))
	await _settle_frames(tree, 2)

	flip_cv.set_flip_3d(0.5, -0.05, 0.12, 1.0, 0.0, false)
	t.assert_true(is_equal_approx(flip_cv.get_flip_progress(), 0.5), "ui_qc: set_flip_3d(0.5) sets progress to 0.5")
	t.assert_true(flip_cv.is_flip_quad_visible(), "ui_qc: set_flip_3d(0.5) activates 3D flip quad")
	t.assert_true(flip_cv.scale.is_equal_approx(Vector2.ONE), "ui_qc: set_flip_3d preserves CardView.scale == ONE")

	flip_cv.reset_flip_3d()
	t.assert_true(is_equal_approx(flip_cv.get_flip_progress(), 1.0), "ui_qc: reset_flip_3d restores progress == 1.0")
	t.assert_true(not flip_cv.is_flip_quad_visible(), "ui_qc: reset_flip_3d hides 3D flip quad")
	t.assert_true(flip_cv.scale.is_equal_approx(Vector2.ONE), "ui_qc: reset_flip_3d preserves CardView.scale == ONE")

	var observed_mid_prog: Array[float] = [-1.0]
	var observed_mid_vis: Array[bool] = [false]
	var flip_done: Array[bool] = [false]
	var flip_tw: Tween = UiFx.play_card_flip_3d(flip_cv, {
		"duration": 0.09,
		"axis": 1.0,
		"dir": -1.0,
		"fx_layer": fx_layer,
		"rarity": "legendary",
		"on_midpoint": func() -> void:
			observed_mid_prog[0] = flip_cv.get_flip_progress()
			observed_mid_vis[0] = flip_cv.is_flip_quad_visible(),
		"on_done": func() -> void:
			flip_done[0] = true,
	})
	t.assert_true(flip_tw != null, "ui_qc: UiFx.play_card_flip_3d returns active Tween")
	var guard_frames: int = 0
	while not flip_done[0] and guard_frames < 120:
		await tree.process_frame
		guard_frames += 1

	t.assert_true(flip_done[0], "ui_qc: UiFx.play_card_flip_3d completes tween cleanly")
	t.assert_near(observed_mid_prog[0], 0.5, 0.05, "ui_qc: UiFx.play_card_flip_3d fires on_midpoint at 0.5")
	t.assert_true(observed_mid_vis[0], "ui_qc: flip quad visible during 0.5 midpoint")
	t.assert_true(
		is_equal_approx(flip_cv.get_flip_progress(), 1.0),
		"ui_qc: UiFx.play_card_flip_3d settles to exact progress 1.0",
	)
	t.assert_true(
		not flip_cv.is_flip_quad_visible(),
		"ui_qc: UiFx.play_card_flip_3d hides flip quad at rest",
	)
	t.assert_true(
		flip_cv.scale.is_equal_approx(Vector2.ONE),
		"ui_qc: UiFx.play_card_flip_3d preserves CardView.scale == Vector2.ONE at rest",
	)
	await _free_viewport(tree, vp_flip)

	# 3d. Chest Ceremony Horizontal Swipe-Scrub, Store Daily Deal Tap, Quests Tab Swipe, & Drawer Outward Swipe
	var vp_gest: SubViewport = _make_test_viewport(tree, Vector2i(1280, 720))
	var lobby_gest: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate() as Node3D
	vp_gest.add_child(lobby_gest)
	await _settle_frames(tree, 2)
	lobby_gest.call("_open_chest_reward", -1)
	await _settle_frames(tree, 2)

	var chest_modal: Control = lobby_gest.get("_modal_layer") as Control
	var chest_lbls: Array[String] = _collect_label_texts(chest_modal)
	var found_chest_hint: bool = false
	for cl_txt: String in chest_lbls:
		if cl_txt.find("Chạm hoặc vuốt ngang để lật thẻ") >= 0:
			found_chest_hint = true
	t.assert_true(found_chest_hint, "ui_qc: Chest ceremony displays horizontal swipe hint")

	var chest_dim: Control = chest_modal.get_child(0) as Control
	var chest_cv: CardView = _find_first_card_view(chest_modal)
	t.assert_true(chest_dim != null and chest_cv != null, "ui_qc: Chest ceremony dim & revealed CardView present")
	if chest_dim != null and chest_cv != null:
		var scrub_down: InputEventMouseButton = InputEventMouseButton.new()
		scrub_down.button_index = MOUSE_BUTTON_LEFT
		scrub_down.pressed = true
		scrub_down.position = Vector2(520.0, 260.0)
		chest_dim.gui_input.emit(scrub_down)

		var scrub_move: InputEventMouseMotion = InputEventMouseMotion.new()
		scrub_move.position = Vector2(595.0, 262.0) # dx = +75px -> progress = 75 / 150 = 0.50
		chest_dim.gui_input.emit(scrub_move)
		t.assert_near(chest_cv.get_flip_progress(), 0.50, 0.03, "ui_qc: Chest horizontal drag live-scrubs CardView 3D flip")
		t.assert_true(chest_cv.is_flip_quad_visible(), "ui_qc: Chest horizontal scrub activates 3D flip quad")

		var scrub_up: InputEventMouseButton = InputEventMouseButton.new()
		scrub_up.button_index = MOUSE_BUTTON_LEFT
		scrub_up.pressed = false
		scrub_up.position = Vector2(610.0, 262.0) # dx = +90px >= 48px -> advances step!
		chest_dim.gui_input.emit(scrub_up)
		await _settle_frames(tree, 2)

		var post_chest_btns: Array[Button] = []
		var post_chest_all: Array[Button] = []
		_collect_visible_buttons(chest_modal, lobby_gest, false, post_chest_btns, post_chest_all)
		var advanced_to_step1: bool = false
		for pcb: Button in post_chest_btns:
			if pcb.text.find("(1)") >= 0:
				advanced_to_step1 = true
		t.assert_true(advanced_to_step1, "ui_qc: Chest horizontal swipe release >= 48px advances to next card")

	# Store Daily Deal CardView tap -> _card_tooltip.visible == true
	lobby_gest.call("_open_store_modal")
	await _settle_frames(tree, 2)
	var store_deal_cvs: Array = lobby_gest.get("_store_deal_cards") as Array
	var lobby_tip: CardTooltip = lobby_gest.get("_card_tooltip") as CardTooltip
	t.assert_true(
		store_deal_cvs.size() >= 1 and lobby_tip != null,
		"ui_qc: Store modal builds interactive Daily Deal CardViews",
	)
	if store_deal_cvs.size() >= 1 and lobby_tip != null:
		var deal_cv0: CardView = store_deal_cvs[0] as CardView
		deal_cv0.tapped.emit(deal_cv0)
		await _settle_frames(tree, 1)
		t.assert_true(lobby_tip.visible, "ui_qc: Store Daily Deal CardView tap opens _card_tooltip")
		lobby_tip.hide_modal()

	# Store QA "store-flip-mid" scenario -> middle Daily Deal CardView frozen at 0.62 mid-flip
	var qa_node: Node = tree.root.get_node_or_null("QA")
	if qa_node != null:
		var prev_qa_act: bool = bool(qa_node.get("active"))
		var prev_qa_scn: String = str(qa_node.get("scenario"))
		qa_node.set("active", true)
		qa_node.set("scenario", "store-flip-mid")
		lobby_gest.call("_open_store_modal")
		await _settle_frames(tree, 2)
		var qa_deal_cvs: Array = lobby_gest.get("_store_deal_cards") as Array
		if qa_deal_cvs.size() >= 2:
			var mid_deal_cv: CardView = qa_deal_cvs[1] as CardView
			t.assert_near(mid_deal_cv.get_flip_progress(), 0.62, 0.02, "ui_qc: store-flip-mid sets middle Daily Deal CardView to 0.62")
			t.assert_true(mid_deal_cv.is_flip_quad_visible(), "ui_qc: store-flip-mid activates 3D flip quad on middle Daily Deal")
		qa_node.set("active", prev_qa_act)
		qa_node.set("scenario", prev_qa_scn)

	# Quests horizontal swipe -> switches daily to achieve
	lobby_gest.call("_open_quests_modal")
	await _settle_frames(tree, 2)
	t.assert_eq(str(lobby_gest.get("_quests_active_tab")), "daily", "ui_qc: Quests modal starts on daily tab")
	var quests_panel: Control = lobby_gest.get("_active_modal_panel") as Control
	t.assert_true(quests_panel != null, "ui_qc: Quests modal exposes active panel")
	if quests_panel != null:
		_emit_horizontal_mouse_swipe(quests_panel, Vector2(460.0, 220.0), Vector2(340.0, 222.0))
		await _settle_frames(tree, 1)
		t.assert_eq(
			str(lobby_gest.get("_quests_active_tab")),
			"achieve",
			"ui_qc: Quests horizontal swipe switches daily -> achieve",
		)

	# Clan drawer outward left swipe -> dismisses drawer
	lobby_gest.call("_open_clan_drawer")
	await _settle_frames(tree, 2)
	var clan_panel: Control = lobby_gest.get("_active_modal_panel") as Control
	t.assert_true(clan_panel != null and chest_modal.get_child_count() > 0, "ui_qc: Clan drawer opens cleanly")
	if clan_panel != null:
		_emit_horizontal_mouse_swipe(clan_panel, Vector2(300.0, 260.0), Vector2(180.0, 260.0))
		await _settle_frames(tree, 2)
		t.assert_eq(chest_modal.get_child_count(), 0, "ui_qc: Clan outward left swipe dismisses drawer")

	# Event drawer outward right swipe -> dismisses drawer
	lobby_gest.call("_open_event_drawer")
	await _settle_frames(tree, 2)
	var event_panel: Control = lobby_gest.get("_active_modal_panel") as Control
	t.assert_true(event_panel != null and chest_modal.get_child_count() > 0, "ui_qc: Event drawer opens cleanly")
	if event_panel != null:
		_emit_horizontal_mouse_swipe(event_panel, Vector2(220.0, 260.0), Vector2(340.0, 260.0))
		await _settle_frames(tree, 2)
		t.assert_eq(chest_modal.get_child_count(), 0, "ui_qc: Event outward right swipe dismisses drawer")

	await _free_viewport(tree, vp_gest)

	# 3e. Mulligan Vertical Swipe
	sess.set("active_battle", null)
	var vp_mul_gest: SubViewport = _make_test_viewport(tree, Vector2i(1280, 720))
	var mul_gest: Node3D = (load("res://scenes/mulligan.tscn") as PackedScene).instantiate() as Node3D
	vp_mul_gest.add_child(mul_gest)
	await _settle_frames(tree, 2)

	var mul_hint: Label = mul_gest.get("_hint_lbl") as Label
	t.assert_true(
		mul_hint != null and mul_hint.text.find("Chạm hoặc vuốt lên/xuống thẻ để đổi bài") >= 0,
		"ui_qc: Mulligan displays vertical swipe-to-swap hint",
	)
	var mul_cvs: Array = mul_gest.get("_card_views") as Array
	t.assert_eq(mul_cvs.size(), 6, "ui_qc: Mulligan builds 6 CardViews")
	if mul_cvs.size() == 6:
		var m_cv0: CardView = mul_cvs[0] as CardView
		t.assert_true(
			m_cv0.swipe_axes_mask.is_equal_approx(Vector2(0.0, 1.0)),
			"ui_qc: Mulligan CardViews enable vertical swipe_axes_mask (0, 1)",
		)
		m_cv0.swiped.emit(m_cv0, Vector2(0.0, -1.0), 420.0)
		var sel_uids: Array = mul_gest.get("selected_uids") as Array
		t.assert_true(sel_uids.has(m_cv0.card_uid), "ui_qc: Mulligan vertical swipe toggles card swap")
	await _free_viewport(tree, vp_mul_gest)
	sess.set("active_battle", null)

	# 3f. Draft lock_bans() + tap banned/picked card -> _tooltip.visible == true
	var vp_draft_inter: SubViewport = _make_test_viewport(tree, Vector2i(1280, 720))
	var draft_inter: Control = (load("res://scenes/draft.tscn") as PackedScene).instantiate() as Control
	vp_draft_inter.add_child(draft_inter)
	await _settle_frames(tree, 2)

	var draft_views_v: Variant = draft_inter.get("_hero_views")
	var draft_tip: Control = draft_inter.get("_tooltip") as Control
	if draft_views_v is Dictionary and draft_inter.has_method("lock_bans"):
		var draft_views: Dictionary = draft_views_v as Dictionary
		var first_hid: String = ""
		for k_h: Variant in draft_views.keys():
			first_hid = str(k_h)
			break
		if first_hid != "":
			var ban_cv: CardView = draft_views[first_hid] as CardView
			if ban_cv != null:
				ban_cv.tapped.emit(ban_cv)
				draft_inter.call("lock_bans")
				await _settle_frames(tree, 2)
				var dst: DraftState = draft_inter.get("draft") as DraftState
				t.assert_true(dst != null and dst.phase == "pick", "ui_qc: Draft lock_bans advances to pick phase")
				if draft_tip != null:
					ban_cv.tapped.emit(ban_cv)
					await _settle_frames(tree, 1)
					t.assert_true(draft_tip.visible, "ui_qc: Draft tap on locked banned card opens _tooltip")
	await _free_viewport(tree, vp_draft_inter)

	# 3g. Campaign set_chapter(1, false) / horizontal swipe -> _active_chapter == 1 + enemy mini CardView tap -> _tooltip.visible == true
	if sess.has_method("qa_seed_campaign_progress"):
		sess.call("qa_seed_campaign_progress")
	var vp_camp_inter: SubViewport = _make_test_viewport(tree, Vector2i(1280, 720))
	var camp_inter: Control = (load("res://scenes/campaign.tscn") as PackedScene).instantiate() as Control
	vp_camp_inter.add_child(camp_inter)
	await _settle_frames(tree, 3)

	if camp_inter.has_method("set_chapter"):
		camp_inter.call("set_chapter", 1, false)
		t.assert_eq(int(camp_inter.get("_active_chapter")), 1, "ui_qc: Campaign set_chapter(1, false) switches to Chapter 2")
		camp_inter.call("set_chapter", 0, false)
		var map_stage: Control = camp_inter.get("_map_stage") as Control
		if map_stage != null:
			_emit_horizontal_mouse_swipe(map_stage, Vector2(420.0, 200.0), Vector2(260.0, 202.0))
			await _settle_frames(tree, 1)
			t.assert_eq(int(camp_inter.get("_active_chapter")), 1, "ui_qc: Campaign horizontal map swipe switches to Chapter 2")

	var det_deck_flow: Control = camp_inter.get("_det_deck_flow") as Control
	var camp_tip: Control = camp_inter.get("_tooltip") as Control
	var enemy_mini_cv: CardView = _find_first_card_view(det_deck_flow)
	if enemy_mini_cv != null and camp_tip != null:
		enemy_mini_cv.tapped.emit(enemy_mini_cv)
		await _settle_frames(tree, 1)
		t.assert_true(camp_tip.visible, "ui_qc: Campaign enemy mini CardView tap opens _tooltip")
	await _free_viewport(tree, vp_camp_inter)

	# 3h. Result _mvp_card tap -> _tooltip.visible == true
	sess.set("last_result", {})
	var vp_res_inter: SubViewport = _make_test_viewport(tree, Vector2i(1280, 720))
	var res_inter: Node3D = (load("res://scenes/result.tscn") as PackedScene).instantiate() as Node3D
	vp_res_inter.add_child(res_inter)
	await _settle_frames(tree, 3)

	var mvp_cv_v: Variant = res_inter.get("_mvp_card")
	var res_tip_v: Variant = res_inter.get("_tooltip")
	if mvp_cv_v is CardView and res_tip_v is Control:
		var mvp_cv: CardView = mvp_cv_v as CardView
		var res_tip: Control = res_tip_v as Control
		mvp_cv.tapped.emit(mvp_cv)
		await _settle_frames(tree, 1)
		t.assert_true(res_tip.visible, "ui_qc: Result _mvp_card tap opens _tooltip")
	await _free_viewport(tree, vp_res_inter)

	# 3i. Battle CardDrag 3D Tilt + BattleHud set_drag_cancel_state & show_battle_card_preview("solan")
	var vp_bat_drag: SubViewport = _make_test_viewport(tree, Vector2i(1280, 720))
	var bat_drag_scene: Node3D = (load("res://scenes/battle.tscn") as PackedScene).instantiate() as Node3D
	vp_bat_drag.add_child(bat_drag_scene)
	await _settle_frames(tree, 3)

	var cdrag: CardDrag = bat_drag_scene.get("card_drag") as CardDrag
	t.assert_true(cdrag != null and cdrag.hand_cards.size() > 0, "ui_qc: Battle CardDrag bound to hand cards")
	if cdrag != null and cdrag.hand_cards.size() > 0:
		var h_cv0: CardView = cdrag.hand_cards[0]
		var start_hand_pt: Vector2 = h_cv0.get_global_rect().get_center()
		cdrag.call("_try_begin_drag", 0, start_hand_pt)
		cdrag.call("_update_drag", start_hand_pt + Vector2(36.0, -6.0))
		var drag_ghost: CardView = cdrag.get("_ghost") as CardView
		t.assert_true(
			drag_ghost != null and drag_ghost.is_flip_quad_visible(),
			"ui_qc: CardDrag applies velocity-damped 3D tilt while dragging in hand zone",
		)
		cdrag.call("_update_drag", Vector2(start_hand_pt.x, 260.0))
		t.assert_true(
			drag_ghost != null and not drag_ghost.is_flip_quad_visible(),
			"ui_qc: CardDrag resets 3D tilt when dragged over battlefield",
		)
		cdrag.call("_clear_ghost")
		cdrag.set("_dragging_card", null)
		cdrag.set("_finger_index", -1)

	var bhud: Control = bat_drag_scene.get("hud") as Control
	if bhud != null and bhud.has_method("set_drag_cancel_state"):
		bhud.call("set_drag_cancel_state", true, true, true)
		var cancel_banner: Control = bhud.get("_cancel_zone_banner") as Control
		t.assert_true(
			cancel_banner != null and cancel_banner.visible,
			"ui_qc: BattleHud set_drag_cancel_state(true, true, true) shows _cancel_zone_banner",
		)
		bhud.call("set_drag_cancel_state", false, false, false)
	if bhud != null and bhud.has_method("show_battle_card_preview"):
		bhud.call("show_battle_card_preview", "solan")
		await _settle_frames(tree, 1)
		var bat_tip: Control = bhud.get("_card_tooltip") as Control
		t.assert_true(
			bat_tip != null and bat_tip.visible and not bool(bat_tip.get("allow_forge")),
			"ui_qc: BattleHud show_battle_card_preview opens read-only _card_tooltip (allow_forge == false)",
		)
		if bat_tip != null and bat_tip.has_method("hide_tooltip"):
			bat_tip.call("hide_tooltip")

	# Event-driven 20 Hz state_changed & BattleHud pause BGM muffle + coreDangerHpRatio check
	var bat_ctrl_i: BattleController = bat_drag_scene.get("controller") as BattleController
	if bat_ctrl_i != null:
		bat_drag_scene.call("set_battle_paused", true)
		bat_ctrl_i.acc = 0.0
		var sc_hits: Array[int] = [0]
		var sc_fn: Callable = func() -> void: sc_hits[0] += 1
		bat_ctrl_i.state_changed.connect(sc_fn)
		bat_ctrl_i.advance(0.016)
		t.assert_eq(sc_hits[0], 0, "ui_qc: BattleController does not emit state_changed when no 20Hz sim tick ran")
		bat_ctrl_i.advance(0.05)
		t.assert_eq(sc_hits[0], 1, "ui_qc: BattleController emits state_changed once when 20Hz sim tick advances")
		bat_ctrl_i.state_changed.disconnect(sc_fn)
	if bhud != null and bgm_bus >= 0 and bgm_lpf_idx >= 0:
		t.assert_near(float(BattleHud._core_danger_hp_ratio()), 0.35, 0.001, "ui_qc: BattleHud reads juice.coreDangerHpRatio == 0.35")
		bhud.call("_set_paused", true)
		t.assert_true(AudioServer.is_bus_effect_enabled(bgm_bus, bgm_lpf_idx), "ui_qc: BattleHud pause muffles BGM LPF")
		bhud.call("_set_paused", false)
		t.assert_true(not AudioServer.is_bus_effect_enabled(bgm_bus, bgm_lpf_idx), "ui_qc: BattleHud resume unmuffles BGM LPF")
	await _free_viewport(tree, vp_bat_drag)

	# =========================================================================
	# 4. Clean Teardown & Zero Leak Verification
	# =========================================================================
	sess.set("active_battle", null)
	sess.set("last_result", prev_last_result)
	sess.set("save_data", sess_backup)
	sess.call("save_to_disk")
	router.set("suppress_navigation", prev_suppress)
	if ab != null and ab.has_method("shutdown_audio"):
		ab.call("shutdown_audio")
	await _settle_frames(tree, 2)

	var leaked_subviewports: int = 0
	for ch_root: Node in tree.root.get_children():
		if ch_root is SubViewport:
			leaked_subviewports += 1
	t.assert_eq(leaked_subviewports, 0, "ui_qc: zero leaked SubViewports under SceneTree.root")
	t.assert_eq(tree.root.get_child_count(), root_children_before, "ui_qc: zero leaked root nodes")

	if ab != null:
		var bgm_p: AudioStreamPlayer = ab.get("_bgm_player") as AudioStreamPlayer
		var bgm_alt: AudioStreamPlayer = ab.get("_bgm_player_alt") as AudioStreamPlayer
		var active_streams: int = 0
		if bgm_p != null and bgm_p.playing:
			active_streams += 1
		if bgm_alt != null and bgm_alt.playing:
			active_streams += 1
		var sfx_pool: Array = ab.get("_sfx_pool") as Array
		for p_var: Variant in sfx_pool:
			var sp: AudioStreamPlayer = p_var as AudioStreamPlayer
			if sp != null and sp.playing:
				active_streams += 1
		t.assert_eq(active_streams, 0, "ui_qc: zero leaked active audio streams after teardown")

	return true


static func _find_shaders(dir_path: String) -> Array[String]:
	var found: Array[String] = []
	for file_name: String in DirAccess.get_files_at(dir_path):
		if file_name.get_extension() == "gdshader":
			found.append(dir_path.path_join(file_name))
	for sub_dir: String in DirAccess.get_directories_at(dir_path):
		if not sub_dir.begins_with("."):
			found.append_array(_find_shaders(dir_path.path_join(sub_dir)))
	return found


static func _make_test_viewport(tree: SceneTree, res: Vector2i) -> SubViewport:
	var vp: SubViewport = SubViewport.new()
	vp.name = "QcSubViewport_%dx%d" % [res.x, res.y]
	vp.size = res
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(vp)
	return vp


static func _settle_frames(tree: SceneTree, count: int) -> void:
	for _i: int in range(count):
		await tree.process_frame


static func _free_viewport(tree: SceneTree, vp: SubViewport) -> void:
	if vp != null and is_instance_valid(vp):
		vp.queue_free()
	await tree.process_frame
	await tree.process_frame


static func _has_debug_ui_meta(node: Node, stop_at: Node) -> bool:
	var cur: Node = node
	while cur != null:
		if cur.has_meta("debug_ui") and bool(cur.get_meta("debug_ui", false)):
			return true
		if cur == stop_at:
			break
		cur = cur.get_parent()
	return false


static func _is_effectively_visible(ctrl: Control, stop_at: Node) -> bool:
	if ctrl == null or not is_instance_valid(ctrl) or not ctrl.is_visible_in_tree():
		return false
	var cur: Node = ctrl
	while cur != null:
		if cur is CanvasItem:
			var ci: CanvasItem = cur as CanvasItem
			if not ci.visible or ci.modulate.a <= 0.01:
				return false
		if cur == stop_at:
			break
		cur = cur.get_parent()
	return true


static func _collect_visible_buttons(
	node: Node,
	scene_root: Node,
	inside_scroll: bool,
	out_outside_scroll: Array[Button],
	out_all: Array[Button],
) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node is SubViewport and node != scene_root.get_parent():
		return
	if node.has_meta("debug_ui") and bool(node.get_meta("debug_ui", false)):
		return
	if node is Control:
		var ctrl_n: Control = node as Control
		if ctrl_n.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED or ctrl_n.mouse_behavior_recursive == Control.MOUSE_BEHAVIOR_DISABLED:
			return
	var next_scroll: bool = inside_scroll or (node is ScrollContainer)
	if node is Button:
		var btn: Button = node as Button
		if _is_effectively_visible(btn, scene_root) and btn.mouse_filter != Control.MOUSE_FILTER_IGNORE and not _has_debug_ui_meta(btn, scene_root):
			out_all.append(btn)
			if not next_scroll:
				out_outside_scroll.append(btn)
	for ch: Node in node.get_children():
		_collect_visible_buttons(ch, scene_root, next_scroll, out_outside_scroll, out_all)


static func _assert_scene_buttons_layout(
	t: TestContext,
	scene_root: Node,
	vp_bounds: Rect2,
	enforce_min_touch_h: bool,
	min_touch_h: float,
	label_tag: String,
) -> void:
	var outside_btns: Array[Button] = []
	var all_btns: Array[Button] = []
	_collect_visible_buttons(scene_root, scene_root, false, outside_btns, all_btns)
	t.assert_true(not all_btns.is_empty(), "ui_qc: %s has visible interactive buttons" % label_tag)

	var all_enclosed: bool = true
	for btn: Button in outside_btns:
		var gr: Rect2 = btn.get_global_rect()
		if not vp_bounds.encloses(gr):
			all_enclosed = false
			push_error("ui_qc: %s button '%s' (%s) clipped outside viewport %s" % [label_tag, btn.text, str(gr), str(vp_bounds)])

	var all_ergonomic: bool = true
	if enforce_min_touch_h:
		for btn_all: Button in all_btns:
			var eff_h: float = maxf(btn_all.get_global_rect().size.y, btn_all.custom_minimum_size.y)
			if eff_h < min_touch_h:
				all_ergonomic = false
				push_error(
					"ui_qc: %s button '%s' height %.1f (min_sz %.1f) < min %.1f"
					% [label_tag, btn_all.text, btn_all.get_global_rect().size.y, btn_all.custom_minimum_size.y, min_touch_h],
				)

	t.assert_true(all_enclosed, "ui_qc: %s all buttons outside ScrollContainer enclosed in viewport" % label_tag)
	if enforce_min_touch_h:
		t.assert_true(all_ergonomic, "ui_qc: %s all interactive buttons/tabs/chips meet >= 44px touch target" % label_tag)

	var overlap_found: bool = false
	for i: int in range(outside_btns.size()):
		var ba: Button = outside_btns[i]
		var ra: Rect2 = ba.get_global_rect().grow(-1.0)
		if ra.size.x <= 0.0 or ra.size.y <= 0.0:
			continue
		for j: int in range(i + 1, outside_btns.size()):
			var bb: Button = outside_btns[j]
			if ba.is_ancestor_of(bb) or bb.is_ancestor_of(ba):
				continue
			var rb: Rect2 = bb.get_global_rect().grow(-1.0)
			if rb.size.x <= 0.0 or rb.size.y <= 0.0:
				continue
			if ra.intersects(rb):
				overlap_found = true
				push_error(
					"ui_qc: %s unintended hit-box overlap between '%s' (%s) and '%s' (%s)"
					% [label_tag, ba.text, str(ba.get_global_rect()), bb.text, str(bb.get_global_rect())],
				)
	t.assert_true(not overlap_found, "ui_qc: %s zero unintended button hit-box overlap" % label_tag)


static func _assert_all_ctas_min_height(t: TestContext, scene_root: Node, min_h: float, label_tag: String) -> void:
	var outside_btns: Array[Button] = []
	var all_btns: Array[Button] = []
	_collect_visible_buttons(scene_root, scene_root, false, outside_btns, all_btns)
	var all_ok: bool = not outside_btns.is_empty()
	for btn: Button in outside_btns:
		var eff_h: float = maxf(btn.get_global_rect().size.y, btn.custom_minimum_size.y)
		if eff_h < min_h:
			all_ok = false
			push_error("ui_qc: %s CTA '%s' height %.1f < %.1f" % [label_tag, btn.text, eff_h, min_h])
	t.assert_true(all_ok, "ui_qc: %s all primary CTAs >= 52px" % label_tag)


static func _count_visible_omni_lights(node: Node) -> int:
	if node == null or not is_instance_valid(node):
		return 0
	if node is Node3D and not (node as Node3D).visible:
		return 0
	var cnt: int = 1 if (node is OmniLight3D and (node as OmniLight3D).is_visible_in_tree()) else 0
	for ch: Node in node.get_children():
		cnt += _count_visible_omni_lights(ch)
	return cnt


static func _find_first_panel_container(node: Node) -> PanelContainer:
	if node == null or not is_instance_valid(node):
		return null
	if node is PanelContainer:
		return node as PanelContainer
	for ch: Node in node.get_children():
		var found: PanelContainer = _find_first_panel_container(ch)
		if found != null:
			return found
	return null


static func _emit_horizontal_mouse_swipe(ctrl: Control, from_local: Vector2, to_local: Vector2) -> void:
	var down_ev: InputEventMouseButton = InputEventMouseButton.new()
	down_ev.button_index = MOUSE_BUTTON_LEFT
	down_ev.pressed = true
	down_ev.position = from_local
	down_ev.global_position = ctrl.get_global_rect().position + from_local
	ctrl.gui_input.emit(down_ev)

	var move_ev: InputEventMouseMotion = InputEventMouseMotion.new()
	move_ev.position = to_local
	move_ev.global_position = ctrl.get_global_rect().position + to_local
	move_ev.relative = to_local - from_local
	move_ev.velocity = (to_local - from_local) * 12.0
	ctrl.gui_input.emit(move_ev)

	var up_ev: InputEventMouseButton = InputEventMouseButton.new()
	up_ev.button_index = MOUSE_BUTTON_LEFT
	up_ev.pressed = false
	up_ev.position = to_local
	up_ev.global_position = ctrl.get_global_rect().position + to_local
	ctrl.gui_input.emit(up_ev)


static func _make_twenty_store_items(gd: Node) -> Array:
	var heroes: Array = gd.get("heroes_list") as Array
	var out: Array = []
	for i: int in range(20):
		var hid: String = "solan"
		if not heroes.is_empty():
			var hd: Dictionary = heroes[i % heroes.size()] as Dictionary
			hid = str(hd.get("id", "solan"))
		out.append({
			"id": "pack_%d" % i,
			"heroId": hid,
			"name": "Gói Tinh Anh #%d" % (i + 1),
			"price": 120 + i * 20,
			"copies": 2 + (i % 3),
			"xpGain": 40 + (i % 4) * 15,
		})
	return out


static func _make_seeded_campaign_result() -> Dictionary:
	return {
		"winner": 0,
		"highestStar": 3,
		"mvpHero": "solan",
		"mvpDamage": 3420.0,
		"stats": [
			{ "damage": 6240.0, "deployed": 18, "kills": 14, "towers": 2, "healed": 840.0, "spent": 54, "skills": 11 },
			{ "damage": 3910.0, "deployed": 15, "kills": 8, "towers": 0, "healed": 420.0, "spent": 48, "skills": 7 },
		],
		"tiers": [
			{ "id": "dawn", "count": 4, "tier": 2, "required": 4 },
			{ "id": "vanguard", "count": 2, "tier": 1, "required": 2 },
		],
		"heroBreakdown": [
			{ "heroId": "solan", "damage": 3420, "star": 3, "skills": 5 },
			{ "heroId": "ezran", "damage": 1780, "star": 2, "skills": 3 },
			{ "heroId": "seren", "damage": 1040, "star": 2, "skills": 3 },
		],
		"campaign": {
			"stage": 4,
			"mode": "normal",
			"modifiers": [],
			"won": true,
			"stars": 3,
			"bestStars": 3,
			"firstClear": true,
			"rewards": { "gold": 450, "gems": 50, "xp": 320 },
			"nextUnlocked": 6,
		},
	}


static func _collect_label_texts(root_node: Node) -> Array[String]:
	var out: Array[String] = []
	if root_node == null or not is_instance_valid(root_node):
		return out
	if root_node is Label:
		var lbl: Label = root_node as Label
		if lbl.visible:
			out.append(lbl.text)
	for ch: Node in root_node.get_children():
		out.append_array(_collect_label_texts(ch))
	return out


static func _find_first_card_view(root_node: Node) -> CardView:
	if root_node == null or not is_instance_valid(root_node):
		return null
	if root_node is SubViewport:
		return null
	if root_node is CardView:
		return root_node as CardView
	for ch: Node in root_node.get_children():
		var found: CardView = _find_first_card_view(ch)
		if found != null:
			return found
	return null


static func _count_in_array(arr: Array, target_id: String) -> int:
	var cnt: int = 0
	for item_v: Variant in arr:
		if str(item_v) == target_id:
			cnt += 1
	return cnt


static func _invoke_deck_swap(db_ui: Control, old_cid: String, new_cid: String) -> String:
	for m_var: Variant in db_ui.get_method_list():
		var m_dict: Dictionary = m_var as Dictionary
		if str(m_dict.get("name", "")) != "swap_card":
			continue
		var args_arr: Array = m_dict.get("args", []) as Array
		if args_arr.size() >= 2:
			var first_arg: Dictionary = args_arr[0] as Dictionary
			var first_type: int = int(first_arg.get("type", TYPE_STRING))
			var first_name: String = str(first_arg.get("name", "")).to_lower()
			if first_type == TYPE_INT:
				var cards_arr: Array = db_ui.get("_cards") as Array
				var slot_i: int = cards_arr.find(old_cid)
				var res_i: Variant = db_ui.call("swap_card", maxi(0, slot_i), new_cid)
				return "" if (res_i is bool and bool(res_i)) else str(res_i)
			if first_name.find("new") >= 0 or first_name.find("in") >= 0 or first_name.find("add") >= 0:
				var res_new_first: Variant = db_ui.call("swap_card", new_cid, old_cid)
				return "" if (res_new_first is bool and bool(res_new_first)) else str(res_new_first)
			var res_old_first: Variant = db_ui.call("swap_card", old_cid, new_cid)
			return "" if (res_old_first is bool and bool(res_old_first)) else str(res_old_first)
		elif args_arr.size() == 1:
			if db_ui.get("_pending_swap_id") != null:
				db_ui.set("_pending_swap_id", new_cid)
				var res_one: Variant = db_ui.call("swap_card", old_cid)
				return "" if (res_one is bool and bool(res_one)) else str(res_one)
			var res_single: Variant = db_ui.call("swap_card", new_cid)
			return "" if (res_single is bool and bool(res_single)) else str(res_single)
	var fallback_res: Variant = db_ui.call("swap_card", old_cid, new_cid)
	return "" if (fallback_res is bool and bool(fallback_res)) else str(fallback_res)
