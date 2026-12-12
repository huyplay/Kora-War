class_name TestContentRuntime
extends RefCounted
## Verifies live GameData.content["presentation"] & ["audio"] overrides propagate to CameraRig, ArenaBuilder, VfxPool, AudioBus, BattleScene, and Lobby.


static func run(t: TestContext, tree: SceneTree) -> bool:
	var gd: Node = tree.root.get_node_or_null("GameData")
	var ab: Node = tree.root.get_node_or_null("AudioBus")
	var sess: Node = tree.root.get_node_or_null("Session")
	t.assert_true(gd != null and ab != null, "content_runtime: GameData and AudioBus autoloads present")
	if gd == null or ab == null:
		return false

	var content_backup: Dictionary = (gd.get("content") as Dictionary).duplicate(true)
	var content_mut: Dictionary = content_backup.duplicate(true)
	var pres_mut: Dictionary = (content_mut.get("presentation", {}) as Dictionary).duplicate(true)
	var cam_mut: Dictionary = (pres_mut.get("camera", {}) as Dictionary).duplicate(true)
	cam_mut["fovDeg"] = 46.0
	cam_mut["baseDistance"] = 26.0
	pres_mut["camera"] = cam_mut

	var env_mut: Dictionary = (pres_mut.get("environment", {}) as Dictionary).duplicate(true)
	env_mut["cliffBasaltColor"] = "#223344"
	env_mut["rimEnergy"] = 0.72
	env_mut["sanctumRimEnergy"] = 0.84
	pres_mut["environment"] = env_mut

	var juice_mut: Dictionary = (pres_mut.get("juice", {}) as Dictionary).duplicate(true)
	juice_mut["critThreshold"] = 120
	pres_mut["juice"] = juice_mut
	content_mut["presentation"] = pres_mut

	var audio_mut: Dictionary = (content_mut.get("audio", {}) as Dictionary).duplicate(true)
	audio_mut["maxVoices"] = 16
	audio_mut["duckDipDb"] = -9.0
	content_mut["audio"] = audio_mut

	gd.set("content", content_mut)
	gd.emit_signal("content_reloaded", 99)

	# 1. AudioBus live config sync
	t.assert_eq(int(ab.get("_max_voices")), 16, "content_runtime: AudioBus._max_voices updated to 16")
	t.assert_true((ab.get("_sfx_pool") as Array).size() >= 16, "content_runtime: AudioBus._sfx_pool expanded to >= 16")
	var audio_cfg_live: Dictionary = ab.call("_audio_cfg") as Dictionary
	t.assert_near(float(audio_cfg_live.get("duckDipDb", 0.0)), -9.0, 0.001, "content_runtime: AudioBus reads duckDipDb = -9.0")

	# 2. Direct CameraRig, ArenaBuilder, VfxPool inside SubViewport
	var vp: SubViewport = SubViewport.new()
	vp.size = Vector2i(1280, 720)
	tree.root.add_child(vp)

	var rig: CameraRig = CameraRig.new()
	vp.add_child(rig)
	var arena: ArenaBuilder = ArenaBuilder.new()
	vp.add_child(arena)
	var vfx: VfxPool = VfxPool.new()
	vp.add_child(vfx)
	await tree.process_frame

	t.assert_near(rig.fov_deg, 46.0, 0.001, "content_runtime: CameraRig fov_deg == 46.0")
	t.assert_near(rig.base_distance, 26.0, 0.001, "content_runtime: CameraRig base_distance == 26.0")
	t.assert_near(rig.cam.fov, 46.0, 0.001, "content_runtime: Camera3D.fov == 46.0")

	var board_cfg: Dictionary = ((content_mut.get("rules", {}) as Dictionary).get("board", {}) as Dictionary)
	arena.build(board_cfg, vfx)
	t.assert_true(arena.get_child_count() > 0, "content_runtime: ArenaBuilder built geometry")
	t.assert_eq(str((ArenaBuilder._env_cfg()).get("cliffBasaltColor", "")), "#223344", "content_runtime: ArenaBuilder sees cliffBasaltColor #223344")
	t.assert_eq(int((vfx.call("_juice_cfg") as Dictionary).get("critThreshold", 0)), 120, "content_runtime: VfxPool reads critThreshold == 120")
	var pool_arr: Array = vfx.get("_num_pool") as Array
	var lbl_non_crit: Label3D = pool_arr[pool_arr.size() - 1] as Label3D
	vfx.damage_number(Vector3.ZERO, 95, "damage")
	t.assert_eq(lbl_non_crit.text, "95", "content_runtime: 95 < critThreshold(120) is non-crit")
	var lbl_crit: Label3D = pool_arr[pool_arr.size() - 1] as Label3D
	vfx.damage_number(Vector3.ZERO, 135, "damage")
	t.assert_eq(lbl_crit.text, "135!", "content_runtime: 135 >= critThreshold(120) triggers crit")

	vp.queue_free()
	await tree.process_frame

	# 3. BattleScene + _on_content_reloaded(101)
	if sess != null:
		sess.set("active_battle", null)
	var vp_battle: SubViewport = SubViewport.new()
	vp_battle.size = Vector2i(1280, 720)
	tree.root.add_child(vp_battle)
	var battle: Node3D = (load("res://scenes/battle.tscn") as PackedScene).instantiate() as Node3D
	vp_battle.add_child(battle)
	await tree.process_frame

	var b_rig: CameraRig = battle.get("camera_rig") as CameraRig
	t.assert_true(b_rig != null, "content_runtime: BattleScene has camera_rig")
	if b_rig != null:
		t.assert_near(b_rig.fov_deg, 46.0, 0.001, "content_runtime: BattleScene initial fov_deg == 46.0")
		var c2: Dictionary = content_mut.duplicate(true)
		((c2["presentation"] as Dictionary)["camera"] as Dictionary)["fovDeg"] = 43.0
		((c2["presentation"] as Dictionary)["environment"] as Dictionary)["rimEnergy"] = 0.77
		gd.set("content", c2)
		gd.emit_signal("content_reloaded", 101)
		t.assert_near(b_rig.fov_deg, 43.0, 0.001, "content_runtime: BattleScene live content_reloaded updates fov_deg to 43.0")
		var b_rim: DirectionalLight3D = battle.get("_rim_light") as DirectionalLight3D
		t.assert_true(b_rim != null, "content_runtime: BattleScene has _rim_light")
		if b_rim != null:
			t.assert_near(b_rim.light_energy, 0.77, 0.001, "content_runtime: BattleScene live content_reloaded updates rim_light")

	vp_battle.queue_free()
	await tree.process_frame

	# 4. Lobby 3D Heater Shield monument & live _on_content_reloaded(102)
	var vp_lobby: SubViewport = SubViewport.new()
	vp_lobby.size = Vector2i(1280, 720)
	tree.root.add_child(vp_lobby)
	var lobby: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate() as Node3D
	vp_lobby.add_child(lobby)
	await tree.process_frame

	t.assert_true(lobby.get("_crest_rune_ring") != null, "content_runtime: Lobby sculpted crest rune ring created")
	var l_rim: DirectionalLight3D = lobby.get("_rim_light") as DirectionalLight3D
	t.assert_true(l_rim != null, "content_runtime: Lobby has _rim_light")
	if l_rim != null:
		t.assert_near(l_rim.light_energy, 0.84, 0.001, "content_runtime: Lobby reads sanctumRimEnergy == 0.84")
		var c3: Dictionary = (gd.get("content") as Dictionary).duplicate(true)
		((c3["presentation"] as Dictionary)["environment"] as Dictionary)["sanctumRimEnergy"] = 0.91
		gd.set("content", c3)
		gd.emit_signal("content_reloaded", 102)
		t.assert_near(l_rim.light_energy, 0.91, 0.001, "content_runtime: Lobby live content_reloaded updates sanctumRimEnergy")

	vp_lobby.queue_free()
	await tree.process_frame

	# 5. v21 GameData.merge_remote_content() + hot-reload (models, meta.arenaDecks, meta.traits, presentation.spellVfx & combatUi) + Session clan donate & store buy
	var gd_script: GDScript = load("res://scripts/autoload/game_data.gd") as GDScript
	var sess_backup: Dictionary = (sess.get("save_data") as Dictionary).duplicate(true) if sess != null else {}

	var v21_remote: Dictionary = {
		"rules": (content_backup.get("rules", {}) as Dictionary).duplicate(true),
		"heroes": (content_backup.get("heroes", []) as Array).duplicate(true),
		"abilities": (content_backup.get("abilities", {}) as Dictionary).duplicate(true),
		"gameplay": (content_backup.get("gameplay", {}) as Dictionary).duplicate(true),
		"meta": (content_backup.get("meta", {}) as Dictionary).duplicate(true),
		"presentation": (content_backup.get("presentation", {}) as Dictionary).duplicate(true),
		"models": {
			"solan": {
				"assetId": "custom_solan_glb",
				"animationAssetId": "custom_solan_anim",
				"height": 2.75,
				"yaw": 15.0,
				"clips": {
					"idle": "HeroIdleV21",
					"attack": "HeroSlashV21",
				},
			},
		},
	}

	var v21_meta: Dictionary = v21_remote["meta"] as Dictionary
	var storm_deck: Array[String] = [
		"raiko", "raiko", "raiko",
		"orin", "orin",
		"zephyr", "zephyr",
		"lumi",
		"lyra", "lyra",
		"lightning", "haste", "wind", "shield",
	]
	var void_deck: Array[String] = [
		"vesper", "vesper",
		"nyx", "nyx", "nyx",
		"zhar", "zhar",
		"vael", "vael",
		"isolde",
		"weaken", "ice", "fire", "wind",
	]
	v21_meta["arenaDecks"] = {
		"defaultPlayerDeck": storm_deck,
		"defaultEnemyDeck": void_deck,
	}
	var v21_traits: Dictionary = (v21_meta.get("traits", {}) as Dictionary).duplicate(true)
	var v21_origins: Dictionary = (v21_traits.get("origins", {}) as Dictionary).duplicate(true)
	var v21_dawn: Dictionary = (v21_origins.get("dawn", {}) as Dictionary).duplicate(true)
	v21_dawn["name"] = "Thánh Quang V21"
	v21_dawn["title"] = "Bình Minh Tối Thượng"
	v21_dawn["summary"] = "Nhận lá chắn ánh sáng đầu trận"
	v21_dawn["color"] = "#FFD700"
	v21_dawn["colorHex"] = "#FFD700"
	v21_origins["dawn"] = v21_dawn
	v21_traits["origins"] = v21_origins
	v21_meta["traits"] = v21_traits

	var v21_pres: Dictionary = v21_remote["presentation"] as Dictionary
	var v21_sv_map: Dictionary = (v21_pres.get("spellVfx", {}) as Dictionary).duplicate(true)
	var v21_fire_sv: Dictionary = (v21_sv_map.get("fire", {}) as Dictionary).duplicate(true)
	v21_fire_sv["launchArc"] = true
	v21_fire_sv["arcApex"] = 4.2
	v21_fire_sv["trauma"] = 0.65
	v21_fire_sv["hitStopSec"] = 0.09
	v21_sv_map["fire"] = v21_fire_sv
	v21_pres["spellVfx"] = v21_sv_map

	var v21_cui: Dictionary = (v21_pres.get("combatUi", {}) as Dictionary).duplicate(true)
	v21_cui["allyHpColor"] = "#10B981"
	v21_cui["hpTickStep"] = 500
	v21_cui["showSkillBars"] = false
	v21_cui["heroCalloutMax"] = 6
	v21_pres["combatUi"] = v21_cui

	var bad_models_remote: Dictionary = v21_remote.duplicate(true)
	bad_models_remote["models"] = "invalid-models"
	t.assert_true((gd_script.call("merge_remote_content", content_backup, bad_models_remote) as Dictionary).is_empty(), "content_runtime: rejects non-Dictionary models")

	var v21_merged: Dictionary = gd_script.call("merge_remote_content", content_backup, v21_remote) as Dictionary
	t.assert_true(not v21_merged.is_empty(), "content_runtime: merge_remote_content accepts v21 keys")
	gd.call("_apply_content", v21_merged)
	gd.emit_signal("content_reloaded", 205)

	# 5a. models -> get_model_binding override
	var solan_binding: Dictionary = gd.call("get_model_binding", "solan") as Dictionary
	t.assert_eq(str(solan_binding.get("assetId", "")), "custom_solan_glb", "content_runtime: get_model_binding overrides assetId")
	t.assert_eq(str(solan_binding.get("animationAssetId", "")), "custom_solan_anim", "content_runtime: get_model_binding overrides animationAssetId")
	t.assert_near(float(solan_binding.get("height", 0.0)), 2.75, 0.001, "content_runtime: get_model_binding overrides height")
	t.assert_near(float(solan_binding.get("yaw", 0.0)), 15.0, 0.001, "content_runtime: get_model_binding overrides yaw")
	t.assert_eq(str((solan_binding.get("clips", {}) as Dictionary).get("attack", "")), "HeroSlashV21", "content_runtime: get_model_binding merges clip overrides")

	# 5b. meta.arenaDecks -> default_arena_deck & enemy_arena_deck live update
	var live_p_deck: Array = gd.get("default_arena_deck") as Array
	var live_e_deck: Array = gd.get("enemy_arena_deck") as Array
	t.assert_eq(live_p_deck.size(), 14, "content_runtime: default_arena_deck has 14 cards")
	t.assert_eq(str(live_p_deck[0]), "raiko", "content_runtime: meta.arenaDecks updates default_arena_deck")
	t.assert_eq(str(live_e_deck[0]), "vesper", "content_runtime: meta.arenaDecks updates enemy_arena_deck")

	# 5c. meta.traits -> origins_by_id live update
	var origins_live: Dictionary = gd.get("origins_by_id") as Dictionary
	var dawn_live: Dictionary = origins_live.get("dawn", {}) as Dictionary
	t.assert_eq(str(dawn_live.get("name", "")), "Thánh Quang V21", "content_runtime: meta.traits updates origins_by_id.dawn.name")
	t.assert_eq(str(dawn_live.get("title", "")), "Bình Minh Tối Thượng", "content_runtime: meta.traits updates origins_by_id.dawn.title")
	t.assert_eq(str(dawn_live.get("colorHex", "")), "#FFD700", "content_runtime: meta.traits updates origins_by_id.dawn.colorHex")

	# 5d. presentation.spellVfx & presentation.combatUi
	var fire_sv_live: Dictionary = gd.call("spell_vfx", "fire") as Dictionary
	t.assert_eq(bool(fire_sv_live.get("launchArc", false)), true, "content_runtime: spell_vfx(fire) reads launchArc == true")
	t.assert_near(float(fire_sv_live.get("arcApex", 0.0)), 4.2, 0.001, "content_runtime: spell_vfx(fire) reads arcApex == 4.2")
	t.assert_near(float(fire_sv_live.get("trauma", 0.0)), 0.65, 0.001, "content_runtime: spell_vfx(fire) reads trauma == 0.65")
	t.assert_near(float(fire_sv_live.get("hitStopSec", 0.0)), 0.09, 0.001, "content_runtime: spell_vfx(fire) reads hitStopSec == 0.09")

	var cui_live: Dictionary = gd.call("combat_ui") as Dictionary
	t.assert_eq(str(cui_live.get("allyHpColor", "")), "#10B981", "content_runtime: combat_ui() reads allyHpColor")
	t.assert_eq(int(cui_live.get("hpTickStep", 0)), 500, "content_runtime: combat_ui() reads hpTickStep == 500")
	t.assert_eq(bool(cui_live.get("showSkillBars", true)), false, "content_runtime: combat_ui() reads showSkillBars == false")
	t.assert_eq(int(cui_live.get("heroCalloutMax", 0)), 6, "content_runtime: combat_ui() reads heroCalloutMax == 6")

	# 5e. Session.buy_store_item() & Session.donate_clan_card()
	if sess != null:
		var isolated_save: Dictionary = sess.call("default_save") as Dictionary
		isolated_save["gold"] = 1000
		isolated_save["xp"] = 500
		isolated_save["cardCopies"] = {}
		isolated_save["clan"] = { "messages": [], "lastRequestUnix": 0, "lastDonateUnix": 0 }
		sess.set("save_data", isolated_save)

		var buy_ok: Dictionary = sess.call("buy_store_item", {
			"heroId": "vesper",
			"price": 180,
			"copies": 3,
			"xpGain": 45,
		}) as Dictionary
		t.assert_true(not buy_ok.is_empty(), "content_runtime: Session.buy_store_item succeeds with enough gold")
		t.assert_eq(str(buy_ok.get("heroId", "")), "vesper", "content_runtime: buy_store_item returns heroId")
		t.assert_eq(int((sess.get("save_data") as Dictionary).get("gold", 0)), 820, "content_runtime: buy_store_item deducts 180 gold")
		t.assert_eq(int(sess.call("get_card_copies", "vesper")), 3, "content_runtime: buy_store_item grants +3 vesper copies")

		var buy_fail: Dictionary = sess.call("buy_store_item", {
			"heroId": "vesper",
			"price": 99999,
			"copies": 1,
		}) as Dictionary
		t.assert_true(buy_fail.is_empty(), "content_runtime: buy_store_item rejects unaffordable purchase")

		var clan_cfg: Dictionary = sess.call("get_clan_config") as Dictionary
		var donate_gold_rwd: int = int(clan_cfg.get("donateGoldReward", 25))
		var donate_card_res: Dictionary = sess.call("donate_clan_card") as Dictionary
		t.assert_eq(str(donate_card_res.get("kind", "")), "card", "content_runtime: donate_clan_card donates spare hero copy")
		t.assert_eq(str(donate_card_res.get("heroId", "")), "vesper", "content_runtime: donate_clan_card picks non-deck spare copy vesper")
		t.assert_eq(int(sess.call("get_card_copies", "vesper")), 2, "content_runtime: donate_clan_card decrements vesper copies to 2")
		t.assert_eq(int((sess.get("save_data") as Dictionary).get("gold", 0)), 820 + donate_gold_rwd, "content_runtime: donate_clan_card awards gold")

		(sess.get("save_data") as Dictionary)["cardCopies"] = {}
		var donate_goodwill: Dictionary = sess.call("donate_clan_card") as Dictionary
		t.assert_eq(str(donate_goodwill.get("kind", "")), "goodwill", "content_runtime: donate_clan_card falls back to goodwill when no spare copies")
		var donate_cd_block: Dictionary = sess.call("donate_clan_card") as Dictionary
		t.assert_true(donate_cd_block.is_empty(), "content_runtime: goodwill donate enforces cooldown")

	# 6. v22 presentation v5 keys bundled in content.json + merge_remote_content() & hot-reload
	var bnd_pres_v5: Dictionary = content_backup.get("presentation", {}) as Dictionary
	var bnd_env_v5: Dictionary = bnd_pres_v5.get("environment", {}) as Dictionary
	var bnd_juice_v5: Dictionary = bnd_pres_v5.get("juice", {}) as Dictionary
	for env_k: String in ["lavaBounceEnergy", "spawnPortalGlow", "vistaRuinsEnabled", "sanctumWindowGlow", "sanctumGodRayIntensity", "sanctumCarpetColor"]:
		t.assert_true(bnd_env_v5.has(env_k), "content_runtime: bundled presentation.environment has v5 key %s" % env_k)
	for juice_k: String in ["towerRuneGlow", "towerBannersEnabled", "unitAuraIntensity", "weaponVfxScale"]:
		t.assert_true(bnd_juice_v5.has(juice_k), "content_runtime: bundled presentation.juice has v5 key %s" % juice_k)

	var v22_remote: Dictionary = v21_remote.duplicate(true)
	var v22_pres: Dictionary = (v22_remote.get("presentation", {}) as Dictionary).duplicate(true)
	var v22_env: Dictionary = (v22_pres.get("environment", {}) as Dictionary).duplicate(true)
	v22_env["lavaBounceEnergy"] = 2.45
	v22_env["spawnPortalGlow"] = 2.85
	v22_env["vistaRuinsEnabled"] = false
	v22_env["sanctumWindowGlow"] = 2.2
	v22_env["sanctumGodRayIntensity"] = 1.75
	v22_env["sanctumCarpetColor"] = "#1E3A8A"
	v22_pres["environment"] = v22_env

	var v22_juice: Dictionary = (v22_pres.get("juice", {}) as Dictionary).duplicate(true)
	v22_juice["towerRuneGlow"] = 3.4
	v22_juice["towerBannersEnabled"] = false
	v22_juice["unitAuraIntensity"] = 2.15
	v22_juice["weaponVfxScale"] = 1.35
	v22_pres["juice"] = v22_juice
	v22_remote["presentation"] = v22_pres

	var v22_merged: Dictionary = gd_script.call("merge_remote_content", content_backup, v22_remote) as Dictionary
	t.assert_true(not v22_merged.is_empty(), "content_runtime: merge_remote_content accepts presentation v5 keys")
	gd.call("_apply_content", v22_merged)
	gd.emit_signal("content_reloaded", 222)

	var live_pres_v5: Dictionary = gd.call("presentation") as Dictionary
	var live_env_v5: Dictionary = live_pres_v5.get("environment", {}) as Dictionary
	var live_juice_v5: Dictionary = live_pres_v5.get("juice", {}) as Dictionary
	t.assert_near(float(live_env_v5.get("lavaBounceEnergy", 0.0)), 2.45, 0.001, "content_runtime: presentation v5 merges lavaBounceEnergy")
	t.assert_near(float(live_env_v5.get("spawnPortalGlow", 0.0)), 2.85, 0.001, "content_runtime: presentation v5 merges spawnPortalGlow")
	t.assert_eq(bool(live_env_v5.get("vistaRuinsEnabled", true)), false, "content_runtime: presentation v5 merges vistaRuinsEnabled")
	t.assert_near(float(live_env_v5.get("sanctumWindowGlow", 0.0)), 2.2, 0.001, "content_runtime: presentation v5 merges sanctumWindowGlow")
	t.assert_near(float(live_env_v5.get("sanctumGodRayIntensity", 0.0)), 1.75, 0.001, "content_runtime: presentation v5 merges sanctumGodRayIntensity")
	t.assert_eq(str(live_env_v5.get("sanctumCarpetColor", "")), "#1E3A8A", "content_runtime: presentation v5 merges sanctumCarpetColor")
	t.assert_near(float((ArenaBuilder._env_cfg()).get("lavaBounceEnergy", 0.0)), 2.45, 0.001, "content_runtime: ArenaBuilder._env_cfg() sees reloaded lavaBounceEnergy")
	t.assert_near(float(live_juice_v5.get("towerRuneGlow", 0.0)), 3.4, 0.001, "content_runtime: presentation v5 merges towerRuneGlow")
	t.assert_eq(bool(live_juice_v5.get("towerBannersEnabled", true)), false, "content_runtime: presentation v5 merges towerBannersEnabled")
	t.assert_near(float(live_juice_v5.get("unitAuraIntensity", 0.0)), 2.15, 0.001, "content_runtime: presentation v5 merges unitAuraIntensity")
	t.assert_near(float(live_juice_v5.get("weaponVfxScale", 0.0)), 1.35, 0.001, "content_runtime: presentation v5 merges weaponVfxScale")

	# 7. v23 presentation v6 keys bundled in content.json + deep-merge of partial presentation & combat_ui()
	var bnd_cui_v6: Dictionary = bnd_pres_v5.get("combatUi", {}) as Dictionary
	for env_v6_k: String in ["bastionPortalGlow", "bastionTurretsEnabled", "sanctumVaultArchesEnabled", "chest3dCeremonyEnabled"]:
		t.assert_true(bnd_env_v5.has(env_v6_k), "content_runtime: bundled presentation.environment has v6 key %s" % env_v6_k)
	for juice_v6_k: String in ["coreAstrolabeSpeed", "groundScorchIntensity", "portraitOriginTintStrength", "portraitBackdropVignette"]:
		t.assert_true(bnd_juice_v5.has(juice_v6_k), "content_runtime: bundled presentation.juice has v6 key %s" % juice_v6_k)
	for cui_v6_k: String in ["manaBarGlow", "sidePillarDetail"]:
		t.assert_true(bnd_cui_v6.has(cui_v6_k), "content_runtime: bundled presentation.combatUi has v6 key %s" % cui_v6_k)

	var partial_pres_remote: Dictionary = {
		"presentation": {
			"environment": {
				"sunEnergy": 1.95,
			},
			"juice": {
				"hitStopScale": 1.45,
			},
			"combatUi": {
				"allyHpColor": "#14B8A6",
			},
			"spellVfx": {
				"fire": {
					"scale": 1.75,
				},
			},
		},
	}
	var partial_merged: Dictionary = gd_script.call("merge_remote_content", content_backup, partial_pres_remote) as Dictionary
	t.assert_true(not partial_merged.is_empty(), "content_runtime: merge_remote_content accepts partial presentation payload")
	gd.call("_apply_content", partial_merged)
	gd.emit_signal("content_reloaded", 230)

	var dp_pres: Dictionary = gd.call("presentation") as Dictionary
	var dp_env: Dictionary = dp_pres.get("environment", {}) as Dictionary
	var dp_juice: Dictionary = dp_pres.get("juice", {}) as Dictionary
	var dp_cam: Dictionary = dp_pres.get("camera", {}) as Dictionary
	var dp_camp: Dictionary = dp_pres.get("campaign", {}) as Dictionary
	var dp_cui: Dictionary = gd.call("combat_ui") as Dictionary
	var dp_fire_sv: Dictionary = gd.call("spell_vfx", "fire") as Dictionary
	var dp_bolt_sv: Dictionary = gd.call("spell_vfx", "lightning") as Dictionary

	t.assert_near(float(dp_env.get("sunEnergy", 0.0)), 1.95, 0.001, "content_runtime: partial presentation overrides environment.sunEnergy")
	t.assert_near(float(dp_env.get("bastionPortalGlow", 0.0)), 1.45, 0.001, "content_runtime: partial presentation preserves v6 bastionPortalGlow")
	t.assert_eq(bool(dp_env.get("bastionTurretsEnabled", false)), true, "content_runtime: partial presentation preserves v6 bastionTurretsEnabled")
	t.assert_eq(bool(dp_env.get("sanctumVaultArchesEnabled", false)), true, "content_runtime: partial presentation preserves v6 sanctumVaultArchesEnabled")
	t.assert_eq(bool(dp_env.get("chest3dCeremonyEnabled", false)), true, "content_runtime: partial presentation preserves v6 chest3dCeremonyEnabled")
	t.assert_near(float(dp_juice.get("hitStopScale", 0.0)), 1.45, 0.001, "content_runtime: partial presentation overrides juice.hitStopScale")
	t.assert_near(float(dp_juice.get("coreAstrolabeSpeed", 0.0)), 1.25, 0.001, "content_runtime: partial presentation preserves v6 coreAstrolabeSpeed")
	t.assert_near(float(dp_juice.get("groundScorchIntensity", 0.0)), 1.0, 0.001, "content_runtime: partial presentation preserves v6 groundScorchIntensity")
	t.assert_near(float(dp_juice.get("portraitOriginTintStrength", 0.0)), 0.85, 0.001, "content_runtime: partial presentation preserves v6 portraitOriginTintStrength")
	t.assert_near(float(dp_juice.get("portraitBackdropVignette", 0.0)), 0.48, 0.001, "content_runtime: partial presentation preserves v6 portraitBackdropVignette")
	t.assert_near(float(dp_cam.get("baseDistance", 0.0)), 24.0, 0.001, "content_runtime: partial presentation preserves omitted camera sub-dict")
	t.assert_eq(str(dp_camp.get("chapter1Tint", "")), "#133429", "content_runtime: partial presentation preserves omitted campaign sub-dict")
	t.assert_eq(str(dp_cui.get("allyHpColor", "")), "#14B8A6", "content_runtime: combat_ui() reflects partial allyHpColor override")
	t.assert_near(float(dp_cui.get("manaBarGlow", 0.0)), 1.15, 0.001, "content_runtime: combat_ui() preserves v6 manaBarGlow")
	t.assert_near(float(dp_cui.get("sidePillarDetail", 0.0)), 1.0, 0.001, "content_runtime: combat_ui() preserves v6 sidePillarDetail")
	t.assert_near(float(dp_fire_sv.get("scale", 0.0)), 1.75, 0.001, "content_runtime: spell_vfx(fire) reflects partial scale override")
	t.assert_eq(bool(dp_fire_sv.get("launchArc", true)), false, "content_runtime: spell_vfx(fire) preserves sibling launchArc == false")
	t.assert_near(float(dp_bolt_sv.get("trauma", 0.0)), 0.48, 0.001, "content_runtime: spell_vfx(lightning) preserved when omitted from partial remote")

	var v23_override_remote: Dictionary = {
		"presentation": {
			"environment": {
				"bastionPortalGlow": 2.35,
				"bastionTurretsEnabled": false,
				"sanctumVaultArchesEnabled": false,
				"chest3dCeremonyEnabled": false,
			},
			"juice": {
				"coreAstrolabeSpeed": 2.4,
				"groundScorchIntensity": 1.85,
				"portraitOriginTintStrength": 1.4,
				"portraitBackdropVignette": 0.62,
			},
			"combatUi": {
				"manaBarGlow": 2.1,
				"sidePillarDetail": 1.25,
			},
		},
	}
	var v23_merged: Dictionary = gd_script.call("merge_remote_content", content_backup, v23_override_remote) as Dictionary
	gd.call("_apply_content", v23_merged)
	gd.emit_signal("content_reloaded", 231)
	var live_pres_v6: Dictionary = gd.call("presentation") as Dictionary
	var live_env_v6: Dictionary = live_pres_v6.get("environment", {}) as Dictionary
	var live_juice_v6: Dictionary = live_pres_v6.get("juice", {}) as Dictionary
	var live_cui_v6: Dictionary = gd.call("combat_ui") as Dictionary
	t.assert_near(float(live_env_v6.get("bastionPortalGlow", 0.0)), 2.35, 0.001, "content_runtime: presentation v6 merges bastionPortalGlow")
	t.assert_eq(bool(live_env_v6.get("bastionTurretsEnabled", true)), false, "content_runtime: presentation v6 merges bastionTurretsEnabled")
	t.assert_eq(bool(live_env_v6.get("sanctumVaultArchesEnabled", true)), false, "content_runtime: presentation v6 merges sanctumVaultArchesEnabled")
	t.assert_eq(bool(live_env_v6.get("chest3dCeremonyEnabled", true)), false, "content_runtime: presentation v6 merges chest3dCeremonyEnabled")
	t.assert_near(float(live_juice_v6.get("coreAstrolabeSpeed", 0.0)), 2.4, 0.001, "content_runtime: presentation v6 merges coreAstrolabeSpeed")
	t.assert_near(float(live_juice_v6.get("groundScorchIntensity", 0.0)), 1.85, 0.001, "content_runtime: presentation v6 merges groundScorchIntensity")
	t.assert_near(float(live_juice_v6.get("portraitOriginTintStrength", 0.0)), 1.4, 0.001, "content_runtime: presentation v6 merges portraitOriginTintStrength")
	t.assert_near(float(live_juice_v6.get("portraitBackdropVignette", 0.0)), 0.62, 0.001, "content_runtime: presentation v6 merges portraitBackdropVignette")
	t.assert_near(float(live_cui_v6.get("manaBarGlow", 0.0)), 2.1, 0.001, "content_runtime: combat_ui() merges manaBarGlow")
	t.assert_near(float(live_cui_v6.get("sidePillarDetail", 0.0)), 1.25, 0.001, "content_runtime: combat_ui() merges sidePillarDetail")

	# 8. v24 presentation v7 keys bundled in content.json + partial deep-merge & hot-reload
	for juice_v7_k: String in ["cardFlipSpeed", "cardFlipPerspective", "cardFlipFoilIntensity"]:
		t.assert_true(bnd_juice_v5.has(juice_v7_k), "content_runtime: bundled presentation.juice has v7 key %s" % juice_v7_k)
	for cui_v7_k: String in ["deckGridColumns", "mobileTouchScale"]:
		t.assert_true(bnd_cui_v6.has(cui_v7_k), "content_runtime: bundled presentation.combatUi has v7 key %s" % cui_v7_k)
	t.assert_near(float(bnd_juice_v5.get("cardFlipSpeed", 0.0)), 1.0, 0.001, "content_runtime: bundled juice.cardFlipSpeed == 1.0")
	t.assert_near(float(bnd_juice_v5.get("cardFlipPerspective", 0.0)), 0.38, 0.001, "content_runtime: bundled juice.cardFlipPerspective == 0.38")
	t.assert_near(float(bnd_juice_v5.get("cardFlipFoilIntensity", 0.0)), 0.78, 0.001, "content_runtime: bundled juice.cardFlipFoilIntensity == 0.78")
	t.assert_eq(int(bnd_cui_v6.get("deckGridColumns", -1)), 0, "content_runtime: bundled combatUi.deckGridColumns == 0")
	t.assert_near(float(bnd_cui_v6.get("mobileTouchScale", 0.0)), 1.0, 0.001, "content_runtime: bundled combatUi.mobileTouchScale == 1.0")

	t.assert_near(float(dp_juice.get("cardFlipSpeed", 0.0)), 1.0, 0.001, "content_runtime: partial presentation preserves v7 cardFlipSpeed")
	t.assert_near(float(dp_juice.get("cardFlipPerspective", 0.0)), 0.38, 0.001, "content_runtime: partial presentation preserves v7 cardFlipPerspective")
	t.assert_near(float(dp_juice.get("cardFlipFoilIntensity", 0.0)), 0.78, 0.001, "content_runtime: partial presentation preserves v7 cardFlipFoilIntensity")
	t.assert_eq(int(dp_cui.get("deckGridColumns", -1)), 0, "content_runtime: combat_ui() preserves v7 deckGridColumns")
	t.assert_near(float(dp_cui.get("mobileTouchScale", 0.0)), 1.0, 0.001, "content_runtime: combat_ui() preserves v7 mobileTouchScale")

	var v24_override_remote: Dictionary = {
		"presentation": {
			"juice": {
				"cardFlipSpeed": 1.65,
				"cardFlipPerspective": 0.54,
				"cardFlipFoilIntensity": 1.4,
			},
			"combatUi": {
				"deckGridColumns": 5,
				"mobileTouchScale": 1.2,
			},
		},
	}
	var v24_merged: Dictionary = gd_script.call("merge_remote_content", content_backup, v24_override_remote) as Dictionary
	t.assert_true(not v24_merged.is_empty(), "content_runtime: merge_remote_content accepts presentation v7 keys")
	gd.call("_apply_content", v24_merged)
	gd.emit_signal("content_reloaded", 240)
	var live_pres_v7: Dictionary = gd.call("presentation") as Dictionary
	var live_juice_v7: Dictionary = live_pres_v7.get("juice", {}) as Dictionary
	var live_cui_v7: Dictionary = gd.call("combat_ui") as Dictionary
	t.assert_near(float(live_juice_v7.get("cardFlipSpeed", 0.0)), 1.65, 0.001, "content_runtime: presentation v7 merges cardFlipSpeed")
	t.assert_near(float(live_juice_v7.get("cardFlipPerspective", 0.0)), 0.54, 0.001, "content_runtime: presentation v7 merges cardFlipPerspective")
	t.assert_near(float(live_juice_v7.get("cardFlipFoilIntensity", 0.0)), 1.4, 0.001, "content_runtime: presentation v7 merges cardFlipFoilIntensity")
	t.assert_eq(int(live_cui_v7.get("deckGridColumns", -1)), 5, "content_runtime: combat_ui() merges deckGridColumns")
	t.assert_near(float(live_cui_v7.get("mobileTouchScale", 0.0)), 1.2, 0.001, "content_runtime: combat_ui() merges mobileTouchScale")

	# 9. v25 presentation v8 keys bundled in content.json, GameData.default_presentation(), partial deep-merge & hot-reload
	var def_pres_v8: Dictionary = gd_script.call("default_presentation") as Dictionary
	var def_env_v8: Dictionary = def_pres_v8.get("environment", {}) as Dictionary
	var def_juice_v8: Dictionary = def_pres_v8.get("juice", {}) as Dictionary
	var def_camp_v8: Dictionary = def_pres_v8.get("campaign", {}) as Dictionary
	var def_cui_v8: Dictionary = def_pres_v8.get("combatUi", {}) as Dictionary
	var bnd_camp_v8: Dictionary = bnd_pres_v5.get("campaign", {}) as Dictionary

	for src_pair: Array in [["default_presentation", def_env_v8, def_juice_v8, def_camp_v8, def_cui_v8], ["bundled content.json", bnd_env_v5, bnd_juice_v5, bnd_camp_v8, bnd_cui_v6]]:
		var src_lbl: String = str(src_pair[0])
		var s_env: Dictionary = src_pair[1] as Dictionary
		var s_juice: Dictionary = src_pair[2] as Dictionary
		var s_camp: Dictionary = src_pair[3] as Dictionary
		var s_cui: Dictionary = src_pair[4] as Dictionary
		t.assert_near(float(s_env.get("draftTableGlow", -1.0)), 1.15, 0.001, "content_runtime: %s env.draftTableGlow == 1.15" % src_lbl)
		t.assert_near(float(s_env.get("draftTableSpeed", -1.0)), 1.0, 0.001, "content_runtime: %s env.draftTableSpeed == 1.0" % src_lbl)
		t.assert_near(float(s_env.get("resultPodiumGlow", -1.0)), 1.25, 0.001, "content_runtime: %s env.resultPodiumGlow == 1.25" % src_lbl)
		t.assert_near(float(s_juice.get("cardFlipEdgeThickness", -1.0)), 0.032, 0.0005, "content_runtime: %s juice.cardFlipEdgeThickness == 0.032" % src_lbl)
		t.assert_near(float(s_juice.get("cardFlipLiftPx", -1.0)), 10.0, 0.001, "content_runtime: %s juice.cardFlipLiftPx == 10.0" % src_lbl)
		t.assert_near(float(s_juice.get("cardTiltStrength", -1.0)), 0.2, 0.001, "content_runtime: %s juice.cardTiltStrength == 0.2" % src_lbl)
		t.assert_near(float(s_juice.get("mergeAscensionIntensity", -1.0)), 1.25, 0.001, "content_runtime: %s juice.mergeAscensionIntensity == 1.25" % src_lbl)
		t.assert_near(float(s_juice.get("overtimeEdgeIntensity", -1.0)), 1.25, 0.001, "content_runtime: %s juice.overtimeEdgeIntensity == 1.25" % src_lbl)
		t.assert_near(float(s_camp.get("riverGlow", -1.0)), 1.15, 0.001, "content_runtime: %s campaign.riverGlow == 1.15" % src_lbl)
		t.assert_near(float(s_camp.get("portalVortexSpeed", -1.0)), 1.15, 0.001, "content_runtime: %s campaign.portalVortexSpeed == 1.15" % src_lbl)
		t.assert_eq(bool(s_cui.get("cancelZoneEnabled", false)), true, "content_runtime: %s combatUi.cancelZoneEnabled == true" % src_lbl)
		t.assert_near(float(s_cui.get("longPressPreviewSec", -1.0)), 0.42, 0.001, "content_runtime: %s combatUi.longPressPreviewSec == 0.42" % src_lbl)
		t.assert_near(float(s_cui.get("ultCutinCooldownSec", -1.0)), 4.5, 0.001, "content_runtime: %s combatUi.ultCutinCooldownSec == 4.5" % src_lbl)

	# Partial remote sync preserves all 13 v8 defaults, even if base had a legacy v7 presentation dict
	var legacy_v7_base: Dictionary = content_backup.duplicate(true)
	var legacy_pres: Dictionary = (legacy_v7_base.get("presentation", {}) as Dictionary).duplicate(true)
	(legacy_pres["environment"] as Dictionary).erase("draftTableGlow")
	(legacy_pres["environment"] as Dictionary).erase("draftTableSpeed")
	(legacy_pres["environment"] as Dictionary).erase("resultPodiumGlow")
	(legacy_pres["juice"] as Dictionary).erase("cardFlipEdgeThickness")
	(legacy_pres["juice"] as Dictionary).erase("cardFlipLiftPx")
	(legacy_pres["juice"] as Dictionary).erase("cardTiltStrength")
	(legacy_pres["juice"] as Dictionary).erase("mergeAscensionIntensity")
	(legacy_pres["juice"] as Dictionary).erase("overtimeEdgeIntensity")
	(legacy_pres["campaign"] as Dictionary).erase("riverGlow")
	(legacy_pres["campaign"] as Dictionary).erase("portalVortexSpeed")
	(legacy_pres["combatUi"] as Dictionary).erase("cancelZoneEnabled")
	(legacy_pres["combatUi"] as Dictionary).erase("longPressPreviewSec")
	(legacy_pres["combatUi"] as Dictionary).erase("ultCutinCooldownSec")
	legacy_v7_base["presentation"] = legacy_pres
	var backfilled_v8: Dictionary = gd_script.call("merge_remote_content", legacy_v7_base, partial_pres_remote) as Dictionary
	var bf_pres: Dictionary = backfilled_v8.get("presentation", {}) as Dictionary
	t.assert_near(float((bf_pres.get("environment", {}) as Dictionary).get("draftTableGlow", 0.0)), 1.15, 0.001, "content_runtime: _merge_presentation backfills v8 draftTableGlow from default_presentation()")
	t.assert_near(float((bf_pres.get("juice", {}) as Dictionary).get("cardFlipEdgeThickness", 0.0)), 0.032, 0.0005, "content_runtime: _merge_presentation backfills v8 cardFlipEdgeThickness from default_presentation()")
	t.assert_near(float((bf_pres.get("campaign", {}) as Dictionary).get("riverGlow", 0.0)), 1.15, 0.001, "content_runtime: _merge_presentation backfills v8 riverGlow from default_presentation()")
	t.assert_near(float((bf_pres.get("combatUi", {}) as Dictionary).get("longPressPreviewSec", 0.0)), 0.42, 0.001, "content_runtime: _merge_presentation backfills v8 longPressPreviewSec from default_presentation()")

	# Live hot-reload propagation of all 13 v8 fields via merge_remote_content
	var v25_override_remote: Dictionary = {
		"presentation": {
			"environment": {
				"draftTableGlow": 2.1,
				"draftTableSpeed": 1.8,
				"resultPodiumGlow": 2.75,
			},
			"juice": {
				"cardFlipEdgeThickness": 0.064,
				"cardFlipLiftPx": 18.5,
				"cardTiltStrength": 0.36,
				"mergeAscensionIntensity": 2.2,
				"overtimeEdgeIntensity": 2.4,
			},
			"campaign": {
				"riverGlow": 2.05,
				"portalVortexSpeed": 2.6,
			},
			"combatUi": {
				"cancelZoneEnabled": false,
				"longPressPreviewSec": 0.65,
				"ultCutinCooldownSec": 7.5,
			},
		},
	}
	var v25_merged: Dictionary = gd_script.call("merge_remote_content", content_backup, v25_override_remote) as Dictionary
	t.assert_true(not v25_merged.is_empty(), "content_runtime: merge_remote_content accepts all 13 presentation v8 keys")
	gd.call("_apply_content", v25_merged)
	gd.emit_signal("content_reloaded", 250)
	var live_pres_v8: Dictionary = gd.call("presentation") as Dictionary
	var live_env_v8: Dictionary = live_pres_v8.get("environment", {}) as Dictionary
	var live_juice_v8: Dictionary = live_pres_v8.get("juice", {}) as Dictionary
	var live_camp_v8: Dictionary = live_pres_v8.get("campaign", {}) as Dictionary
	var live_cui_v8: Dictionary = gd.call("combat_ui") as Dictionary
	t.assert_near(float(live_env_v8.get("draftTableGlow", 0.0)), 2.1, 0.001, "content_runtime: presentation v8 merges draftTableGlow")
	t.assert_near(float(live_env_v8.get("draftTableSpeed", 0.0)), 1.8, 0.001, "content_runtime: presentation v8 merges draftTableSpeed")
	t.assert_near(float(live_env_v8.get("resultPodiumGlow", 0.0)), 2.75, 0.001, "content_runtime: presentation v8 merges resultPodiumGlow")
	t.assert_near(float(live_juice_v8.get("cardFlipEdgeThickness", 0.0)), 0.064, 0.0005, "content_runtime: presentation v8 merges cardFlipEdgeThickness")
	t.assert_near(float(live_juice_v8.get("cardFlipLiftPx", 0.0)), 18.5, 0.001, "content_runtime: presentation v8 merges cardFlipLiftPx")
	t.assert_near(float(live_juice_v8.get("cardTiltStrength", 0.0)), 0.36, 0.001, "content_runtime: presentation v8 merges cardTiltStrength")
	t.assert_near(float(live_juice_v8.get("mergeAscensionIntensity", 0.0)), 2.2, 0.001, "content_runtime: presentation v8 merges mergeAscensionIntensity")
	t.assert_near(float(live_juice_v8.get("overtimeEdgeIntensity", 0.0)), 2.4, 0.001, "content_runtime: presentation v8 merges overtimeEdgeIntensity")
	t.assert_near(float(live_camp_v8.get("riverGlow", 0.0)), 2.05, 0.001, "content_runtime: presentation v8 merges riverGlow")
	t.assert_near(float(live_camp_v8.get("portalVortexSpeed", 0.0)), 2.6, 0.001, "content_runtime: presentation v8 merges portalVortexSpeed")
	t.assert_eq(bool(live_cui_v8.get("cancelZoneEnabled", true)), false, "content_runtime: combat_ui() merges cancelZoneEnabled")
	t.assert_near(float(live_cui_v8.get("longPressPreviewSec", 0.0)), 0.65, 0.001, "content_runtime: combat_ui() merges longPressPreviewSec")
	t.assert_near(float(live_cui_v8.get("ultCutinCooldownSec", 0.0)), 7.5, 0.001, "content_runtime: combat_ui() merges ultCutinCooldownSec")

	# 10. v26 presentation v9 keys & audio.adaptiveBgmIntensity: defaults, bundled content.json, legacy v8 backfill & hot-reload
	var bnd_audio_v9: Dictionary = content_backup.get("audio", {}) as Dictionary
	t.assert_near(float(bnd_audio_v9.get("adaptiveBgmIntensity", -1.0)), 1.0, 0.001, "content_runtime: bundled audio.adaptiveBgmIntensity == 1.0")

	for src_pair_v9: Array in [["default_presentation", def_env_v8, def_juice_v8, def_cui_v8], ["bundled content.json", bnd_env_v5, bnd_juice_v5, bnd_cui_v6]]:
		var src_lbl_v9: String = str(src_pair_v9[0])
		var s_env_v9: Dictionary = src_pair_v9[1] as Dictionary
		var s_juice_v9: Dictionary = src_pair_v9[2] as Dictionary
		var s_cui_v9: Dictionary = src_pair_v9[3] as Dictionary
		t.assert_near(float(s_env_v9.get("abyssMistIntensity", -1.0)), 1.0, 0.001, "content_runtime: %s env.abyssMistIntensity == 1.0" % src_lbl_v9)
		t.assert_eq(int(s_env_v9.get("abyssEmberCount", -1)), 18, "content_runtime: %s env.abyssEmberCount == 18" % src_lbl_v9)
		t.assert_near(float(s_env_v9.get("phaseAtmosphereShift", -1.0)), 1.0, 0.001, "content_runtime: %s env.phaseAtmosphereShift == 1.0" % src_lbl_v9)
		t.assert_near(float(s_juice_v9.get("unitDissolveDuration", -1.0)), 0.65, 0.001, "content_runtime: %s juice.unitDissolveDuration == 0.65" % src_lbl_v9)
		t.assert_near(float(s_juice_v9.get("unitDissolveEdgeGlow", -1.0)), 2.2, 0.001, "content_runtime: %s juice.unitDissolveEdgeGlow == 2.2" % src_lbl_v9)
		t.assert_near(float(s_juice_v9.get("collapseVfxScale", -1.0)), 1.0, 0.001, "content_runtime: %s juice.collapseVfxScale == 1.0" % src_lbl_v9)
		t.assert_near(float(s_juice_v9.get("vsIntroSlamScale", -1.0)), 1.0, 0.001, "content_runtime: %s juice.vsIntroSlamScale == 1.0" % src_lbl_v9)
		t.assert_near(float(s_cui_v9.get("sceneTransitionSec", -1.0)), 0.18, 0.001, "content_runtime: %s combatUi.sceneTransitionSec == 0.18" % src_lbl_v9)

	# Legacy v8 base missing all 8 v9 keys gets cleanly backfilled by _merge_presentation
	var legacy_v8_base: Dictionary = content_backup.duplicate(true)
	var legacy_pres_v8: Dictionary = (legacy_v8_base.get("presentation", {}) as Dictionary).duplicate(true)
	(legacy_pres_v8["environment"] as Dictionary).erase("abyssMistIntensity")
	(legacy_pres_v8["environment"] as Dictionary).erase("abyssEmberCount")
	(legacy_pres_v8["environment"] as Dictionary).erase("phaseAtmosphereShift")
	(legacy_pres_v8["juice"] as Dictionary).erase("unitDissolveDuration")
	(legacy_pres_v8["juice"] as Dictionary).erase("unitDissolveEdgeGlow")
	(legacy_pres_v8["juice"] as Dictionary).erase("collapseVfxScale")
	(legacy_pres_v8["juice"] as Dictionary).erase("vsIntroSlamScale")
	(legacy_pres_v8["combatUi"] as Dictionary).erase("sceneTransitionSec")
	legacy_v8_base["presentation"] = legacy_pres_v8
	var backfilled_v9: Dictionary = gd_script.call("merge_remote_content", legacy_v8_base, partial_pres_remote) as Dictionary
	var bf_pres_v9: Dictionary = backfilled_v9.get("presentation", {}) as Dictionary
	var bf_env_v9: Dictionary = bf_pres_v9.get("environment", {}) as Dictionary
	var bf_juice_v9: Dictionary = bf_pres_v9.get("juice", {}) as Dictionary
	var bf_cui_v9: Dictionary = bf_pres_v9.get("combatUi", {}) as Dictionary
	t.assert_near(float(bf_env_v9.get("abyssMistIntensity", -1.0)), 1.0, 0.001, "content_runtime: _merge_presentation backfills v9 abyssMistIntensity")
	t.assert_eq(int(bf_env_v9.get("abyssEmberCount", -1)), 18, "content_runtime: _merge_presentation backfills v9 abyssEmberCount")
	t.assert_near(float(bf_env_v9.get("phaseAtmosphereShift", -1.0)), 1.0, 0.001, "content_runtime: _merge_presentation backfills v9 phaseAtmosphereShift")
	t.assert_near(float(bf_juice_v9.get("unitDissolveDuration", -1.0)), 0.65, 0.001, "content_runtime: _merge_presentation backfills v9 unitDissolveDuration")
	t.assert_near(float(bf_juice_v9.get("unitDissolveEdgeGlow", -1.0)), 2.2, 0.001, "content_runtime: _merge_presentation backfills v9 unitDissolveEdgeGlow")
	t.assert_near(float(bf_juice_v9.get("collapseVfxScale", -1.0)), 1.0, 0.001, "content_runtime: _merge_presentation backfills v9 collapseVfxScale")
	t.assert_near(float(bf_juice_v9.get("vsIntroSlamScale", -1.0)), 1.0, 0.001, "content_runtime: _merge_presentation backfills v9 vsIntroSlamScale")
	t.assert_near(float(bf_cui_v9.get("sceneTransitionSec", -1.0)), 0.18, 0.001, "content_runtime: _merge_presentation backfills v9 sceneTransitionSec")

	# Live hot-reload propagation of all 8 v9 fields + audio.adaptiveBgmIntensity via merge_remote_content
	var v26_override_remote: Dictionary = {
		"presentation": {
			"environment": {
				"abyssMistIntensity": 1.75,
				"abyssEmberCount": 32,
				"phaseAtmosphereShift": 1.45,
			},
			"juice": {
				"unitDissolveDuration": 0.95,
				"unitDissolveEdgeGlow": 3.1,
				"collapseVfxScale": 1.55,
				"vsIntroSlamScale": 1.4,
			},
			"combatUi": {
				"sceneTransitionSec": 0.28,
			},
		},
		"audio": {
			"adaptiveBgmIntensity": 1.65,
		},
	}
	var v26_merged: Dictionary = gd_script.call("merge_remote_content", content_backup, v26_override_remote) as Dictionary
	t.assert_true(not v26_merged.is_empty(), "content_runtime: merge_remote_content accepts all 8 presentation v9 keys + adaptiveBgmIntensity")
	gd.call("_apply_content", v26_merged)
	gd.emit_signal("content_reloaded", 260)
	var live_pres_v9: Dictionary = gd.call("presentation") as Dictionary
	var live_env_v9: Dictionary = live_pres_v9.get("environment", {}) as Dictionary
	var live_juice_v9: Dictionary = live_pres_v9.get("juice", {}) as Dictionary
	var live_cui_v9: Dictionary = gd.call("combat_ui") as Dictionary
	var live_audio_v9: Dictionary = gd.call("audio_cfg") as Dictionary
	t.assert_near(float(live_env_v9.get("abyssMistIntensity", 0.0)), 1.75, 0.001, "content_runtime: presentation v9 merges abyssMistIntensity")
	t.assert_eq(int(live_env_v9.get("abyssEmberCount", 0)), 32, "content_runtime: presentation v9 merges abyssEmberCount")
	t.assert_near(float(live_env_v9.get("phaseAtmosphereShift", 0.0)), 1.45, 0.001, "content_runtime: presentation v9 merges phaseAtmosphereShift")
	t.assert_near(float((ArenaBuilder._env_cfg()).get("abyssMistIntensity", 0.0)), 1.75, 0.001, "content_runtime: ArenaBuilder._env_cfg() sees reloaded abyssMistIntensity")
	t.assert_near(float(live_juice_v9.get("unitDissolveDuration", 0.0)), 0.95, 0.001, "content_runtime: presentation v9 merges unitDissolveDuration")
	t.assert_near(float(live_juice_v9.get("unitDissolveEdgeGlow", 0.0)), 3.1, 0.001, "content_runtime: presentation v9 merges unitDissolveEdgeGlow")
	t.assert_near(float(live_juice_v9.get("collapseVfxScale", 0.0)), 1.55, 0.001, "content_runtime: presentation v9 merges collapseVfxScale")
	t.assert_near(float(live_juice_v9.get("vsIntroSlamScale", 0.0)), 1.4, 0.001, "content_runtime: presentation v9 merges vsIntroSlamScale")
	t.assert_near(float(live_cui_v9.get("sceneTransitionSec", 0.0)), 0.28, 0.001, "content_runtime: combat_ui() merges sceneTransitionSec")
	t.assert_near(float(live_audio_v9.get("adaptiveBgmIntensity", 0.0)), 1.65, 0.001, "content_runtime: audio_cfg() merges adaptiveBgmIntensity")
	t.assert_near(float(live_audio_v9.get("bgmVolume", 0.0)), 0.7, 0.001, "content_runtime: partial audio override preserves sibling bgmVolume")

	# Restore clean GameData.content & Session unconditionally
	gd.call("_apply_content", content_backup)
	gd.emit_signal("content_reloaded", -1)
	if sess != null:
		sess.set("save_data", sess_backup)
		sess.call("save_to_disk")
		sess.set("active_battle", null)
	return true
