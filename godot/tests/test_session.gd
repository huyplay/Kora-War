class_name TestSession
extends RefCounted
## Tests user:// save round-trip, version migration, invalid deck fallback, and match result stats.


static func run(t: TestContext, tree: SceneTree) -> bool:
	var sess: Node = tree.root.get_node("Session")
	var gd: Node = tree.root.get_node("GameData")
	var backup: Dictionary = (sess.get("save_data") as Dictionary).duplicate(true)
	var test_path: String = "user://test_session.json"

	sess.call("load_save", test_path)
	var d: Dictionary = sess.get("save_data") as Dictionary
	d["playerName"] = "TesterVN"
	t.assert_true(bool(sess.call("save_to_disk", test_path)), "session: save_to_disk writes json")

	sess.call("load_save", test_path)
	t.assert_eq(str((sess.get("save_data") as Dictionary).get("playerName", "")), "TesterVN", "session: round-trip preserves playerName")

	# Migration test
	var f: FileAccess = FileAccess.open(test_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({
		"wins": 3,
		"deck": ["bogus"],
		"settings": { "sfxVolume": 0.2, "unknownKey": 5 },
	}))
	f.close()

	sess.call("load_save", test_path)
	var migrated: Dictionary = sess.get("save_data") as Dictionary
	t.assert_eq(int(migrated.get("version", 0)), 1, "session: migrated version == 1")
	t.assert_eq(int(migrated.get("wins", 0)), 3, "session: preserves wins == 3")
	var gp: Dictionary = (gd.get("content") as Dictionary).get("gameplay", {}) as Dictionary
	var heroes_map: Dictionary = gd.get("heroes_by_id") as Dictionary
	t.assert_eq(DrawDeck.deck_error(migrated.get("deck", []), gp, heroes_map, true), "", "session: invalid deck fell back to valid default")
	var ms: Dictionary = migrated.get("settings", {}) as Dictionary
	t.assert_near(float(ms.get("sfxVolume", 0.0)), 0.2, 0.001, "session: migrated sfxVolume == 0.2")
	t.assert_true(not ms.has("unknownKey"), "session: strips unknownKey")
	t.assert_true(ms.has("masterVolume") and ms.has("quality"), "session: default setting keys present")

	var prev_wins: int = int(migrated.get("wins", 0))
	var prev_star: int = int(migrated.get("highestStar", 1))
	sess.call("record_match_result", 0, [{ "damage": 1200.0 }, { "damage": 800.0 }], 3, "solan", 1200.0, [])
	var after: Dictionary = sess.get("save_data") as Dictionary
	t.assert_eq(int(after.get("wins", 0)), prev_wins + 1, "session: record_match_result increments wins")
	t.assert_eq(int(after.get("highestStar", 1)), maxi(prev_star, 3), "session: record_match_result updates highestStar")

	# Atomic .bak crash-recovery test + forge economy test
	sess.call("save_to_disk", test_path)
	t.assert_true(bool(sess.call("forge_card", "solan", 500, 100)), "session: forge_card spends gold and upgrades card")
	t.assert_eq(int(sess.call("get_card_level", "solan")), 2, "session: solan forged to level 2")
	sess.call("save_to_disk", test_path)
	var bad_f: FileAccess = FileAccess.open(test_path, FileAccess.WRITE)
	bad_f.store_string("{corrupted_json_crash")
	bad_f.close()
	sess.call("load_save", test_path)
	t.assert_eq(int((sess.get("save_data") as Dictionary).get("wins", 0)), prev_wins + 1, "session: recovers from .bak when main save is corrupted")

	# Daily Quests & Achievements loop + Procedural SFX synthesis verification
	var q_cat: Array = sess.call("get_quests_catalog") as Array
	t.assert_eq(q_cat.size(), 10, "quests: catalog contains 5 daily + 5 achievements")
	var pre_claimable: int = int(sess.call("claimable_quest_count"))
	t.assert_true(pre_claimable >= 2, "quests: completed quests ready to claim")
	var pre_gold: int = int((sess.get("save_data") as Dictionary).get("gold", 0))
	var claim_res: Dictionary = sess.call("claim_quest", "ac_merge3_1") as Dictionary
	t.assert_true(not claim_res.is_empty(), "quests: claim ac_merge3_1 succeeds after 3-star match")
	t.assert_eq(int((sess.get("save_data") as Dictionary).get("gold", 0)), pre_gold + 1000, "quests: claiming ac_merge3_1 awards +1000 gold")
	t.assert_true((sess.call("claim_quest", "ac_merge3_1") as Dictionary).is_empty(), "quests: duplicate claim rejected idempotently")

	var ab: Node = tree.root.get_node_or_null("AudioBus")
	if ab != null:
		for sfx_k: String in [
			"chest_rumble", "chest_burst", "card_flip", "card_reveal_legendary",
			"anvil_strike", "hero_ascend", "coin_fly", "quest_claim",
			"ult_cast", "kill_stinger", "multikill_rise", "star_up_3",
			"vs_slam", "gate_close", "rank_up", "deploy_drop",
		]:
			var wav: AudioStreamWAV = ab.call("synthesize_sfx_preview", sfx_k) as AudioStreamWAV
			t.assert_true(wav != null and wav.data.size() > 2000, "audio: synthesized %s PCM buffer valid" % sfx_k)
		var wav_tick: AudioStreamWAV = ab.call("synthesize_sfx_preview", "count_tick") as AudioStreamWAV
		t.assert_true(wav_tick != null and wav_tick.data.size() > 500, "audio: synthesized count_tick PCM buffer valid")
		var bgm0: AudioStreamWAV = ab.call("build_bgm_preview", 0) as AudioStreamWAV
		var bgm1: AudioStreamWAV = ab.call("build_bgm_preview", 1) as AudioStreamWAV
		var bgm2: AudioStreamWAV = ab.call("build_bgm_preview", 2) as AudioStreamWAV
		t.assert_true(bgm0 != null and bgm0.data.size() > 10000, "audio: BGM preview intensity 0 PCM buffer valid")
		t.assert_true(bgm1 != null and bgm1.data.size() > 10000, "audio: BGM preview intensity 1 PCM buffer valid")
		t.assert_true(bgm2 != null and bgm2.data.size() > 10000, "audio: BGM preview intensity 2 PCM buffer valid")
		t.assert_true(bgm1 != null and bgm0 != null and bgm1.data != bgm0.data, "audio: BGM intensity 1 differs from intensity 0")
		t.assert_true(bgm2 != null and bgm0 != null and bgm2.data != bgm0.data, "audio: BGM intensity 2 differs from intensity 0")
		t.assert_true(bgm1 != null and bgm2 != null and bgm1.data != bgm2.data, "audio: BGM intensity 1 differs from intensity 2")

	# 3-Deck Slot Migration, Isolation & Meta Presets Validation
	var presets: Array = sess.call("get_meta_presets") as Array
	t.assert_eq(presets.size(), 3, "session: get_meta_presets returns 3 curated meta decks")
	for p_item: Variant in presets:
		var p_dict: Dictionary = p_item as Dictionary
		var p_cards: Array = p_dict.get("cards", []) as Array
		t.assert_eq(DrawDeck.deck_error(p_cards, gp, heroes_map, true), "", "meta preset '%s' passes DrawDeck.deck_error" % str(p_dict.get("name", "")))

	var legacy_deck: Array = (presets[2]["cards"] as Array).duplicate()
	var lf: FileAccess = FileAccess.open(test_path, FileAccess.WRITE)
	lf.store_string(JSON.stringify({
		"wins": 2,
		"deck": legacy_deck,
	}))
	lf.close()
	sess.call("load_save", test_path)
	var mig_slots_save: Dictionary = sess.get("save_data") as Dictionary
	var mig_slots: Array = mig_slots_save.get("deckSlots", []) as Array
	t.assert_eq(mig_slots.size(), 3, "session: legacy save without deckSlots migrates to 3 slots")
	for ms_idx: int in range(3):
		t.assert_eq(DrawDeck.deck_error(mig_slots[ms_idx], gp, heroes_map, true), "", "session: migrated slot %d is valid" % ms_idx)
	t.assert_eq(JSON.stringify(mig_slots[0]), JSON.stringify(legacy_deck), "session: slot 0 preserves legacy single-deck save")
	t.assert_eq(JSON.stringify(sess.call("get_deck")), JSON.stringify(legacy_deck), "session: get_deck reflects active slot 0")

	var slot1_deck: Array = (presets[1]["cards"] as Array).duplicate()
	sess.call("switch_deck_slot", 1)
	sess.call("set_deck", slot1_deck)
	t.assert_eq(JSON.stringify(sess.call("get_deck")), JSON.stringify(slot1_deck), "session: slot 1 stores updated deck")
	sess.call("switch_deck_slot", 0)
	t.assert_eq(JSON.stringify(sess.call("get_deck")), JSON.stringify(legacy_deck), "session: switching back to slot 0 preserves slot 0 deck independently")

	# Campaign "Chiến Dịch Elyndra" Data Contract & Progress Tests
	t.assert_eq(int(sess.get("campaign_stage")), -1, "campaign: campaign_stage defaults to -1")
	var c_stages: Array = sess.call("get_campaign_stages") as Array
	t.assert_eq(c_stages.size(), 10, "campaign: 10 stages exist")
	for cs_i: int in range(c_stages.size()):
		var cs: Dictionary = c_stages[cs_i] as Dictionary
		t.assert_eq(str(cs.get("id", "")), "c%d" % (cs_i + 1), "campaign: stage id c%d matches" % (cs_i + 1))
		var is_major: bool = (cs_i == 4 or cs_i == 9)
		t.assert_eq(bool(cs.get("isMajorBoss", false)), is_major, "campaign: stage %d isMajorBoss" % (cs_i + 1))
		t.assert_eq(int(cs.get("bossStar", 0)), 3 if is_major else 2, "campaign: stage %d bossStar" % (cs_i + 1))
		t.assert_eq((cs.get("phases", []) as Array).size(), 3 if is_major else 1, "campaign: stage %d phases count" % (cs_i + 1))
		var edeck: Array = cs.get("enemyDeck", []) as Array
		t.assert_eq(edeck.size(), 14, "campaign: stage %d enemyDeck has 14 cards" % (cs_i + 1))
		t.assert_eq(DrawDeck.deck_error(edeck, gp, heroes_map, true), "", "campaign: stage %d enemyDeck passes DrawDeck arena validation" % (cs_i + 1))

	# Migration of legacy save without "campaign" key
	var c_mig_f: FileAccess = FileAccess.open(test_path, FileAccess.WRITE)
	c_mig_f.store_string(JSON.stringify({ "wins": 1 }))
	c_mig_f.close()
	sess.call("load_save", test_path)
	var c_prog: Dictionary = sess.call("campaign_progress") as Dictionary
	t.assert_eq(int(c_prog.get("unlocked", 0)), 1, "campaign: migrated unlocked == 1")
	t.assert_eq((c_prog.get("stars", []) as Array).size(), 10, "campaign: migrated stars length == 10")
	t.assert_eq((c_prog.get("cleared", []) as Array).size(), 10, "campaign: migrated cleared length == 10")
	t.assert_eq(bool((sess.call("get_settings") as Dictionary).get("voiceAnnouncer", false)), true, "settings: voiceAnnouncer defaults to true")

	# Locked stage refusal + start / effective_difficulty / end_campaign_run
	t.assert_true(not bool(sess.call("start_campaign_stage", 5)), "campaign: locked stage 5 refuses to start when unlocked == 1")
	t.assert_true(bool(sess.call("start_campaign_stage", 0)), "campaign: unlocked stage 0 starts cleanly")
	t.assert_eq(int(sess.get("campaign_stage")), 0, "campaign: campaign_stage == 0 after start")
	t.assert_eq(str(sess.call("effective_difficulty")), "story", "campaign: stage 0 effective_difficulty == story")
	sess.call("end_campaign_run")
	t.assert_eq(int(sess.get("campaign_stage")), -1, "campaign: end_campaign_run resets campaign_stage to -1")

	# Stars calculation, best stars preserved, unlocking & first-clear vs repeat rewards
	var c_loss: Dictionary = sess.call("record_campaign_result", 0, false, 0.0) as Dictionary
	t.assert_eq(int(c_loss.get("stars", -1)), 0, "campaign: loss yields 0 stars")
	t.assert_eq(int((c_loss.get("rewards", {}) as Dictionary).get("gold", -1)), 0, "campaign: loss yields 0 gold")
	t.assert_eq(int((sess.call("campaign_progress") as Dictionary).get("unlocked", 0)), 1, "campaign: loss keeps unlocked == 1")

	var gold_before_c1: int = int((sess.get("save_data") as Dictionary).get("gold", 0))
	var c_win1: Dictionary = sess.call("record_campaign_result", 0, true, 0.3) as Dictionary
	t.assert_eq(int(c_win1.get("stars", 0)), 1, "campaign: core_ratio 0.3 yields 1 star")
	t.assert_true(bool(c_win1.get("firstClear", false)), "campaign: first win sets firstClear")
	t.assert_eq(int((c_win1.get("rewards", {}) as Dictionary).get("gold", 0)), 250, "campaign: first clear awards full 250 gold")
	t.assert_eq(int((sess.get("save_data") as Dictionary).get("gold", 0)), gold_before_c1 + 250, "campaign: first clear adds gold to save_data")
	t.assert_eq(int(c_win1.get("nextUnlocked", 0)), 2, "campaign: win on stage 0 unlocks stage 1 (unlocked == 2)")

	var c_win2: Dictionary = sess.call("record_campaign_result", 0, true, 0.65) as Dictionary
	t.assert_eq(int(c_win2.get("stars", 0)), 2, "campaign: core_ratio 0.65 yields 2 stars")
	t.assert_true(not bool(c_win2.get("firstClear", true)), "campaign: repeat win sets firstClear == false")
	t.assert_eq(int((c_win2.get("rewards", {}) as Dictionary).get("gold", 0)), 75, "campaign: repeat clear awards 30% gold (75)")

	var c_win3: Dictionary = sess.call("record_campaign_result", 0, true, 0.95) as Dictionary
	t.assert_eq(int(c_win3.get("stars", 0)), 3, "campaign: core_ratio 0.95 yields 3 stars")
	var c_win_low: Dictionary = sess.call("record_campaign_result", 0, true, 0.2) as Dictionary
	t.assert_eq(int(c_win_low.get("bestStars", 0)), 3, "campaign: bestStars preserves 3 after lower-star clear")

	# v13 Nightmare Mode & Daily Challenge Tests
	# Migration of v12 save lacking nightmareStars, nightmareCleared, dailyClaimedDay
	var v12_f: FileAccess = FileAccess.open(test_path, FileAccess.WRITE)
	v12_f.store_string(JSON.stringify({
		"wins": 2,
		"campaign": {
			"unlocked": 3,
			"stars": [3, 2, 0, 0, 0, 0, 0, 0, 0, 0],
			"cleared": [true, true, false, false, false, false, false, false, false, false],
		},
	}))
	v12_f.close()
	sess.call("load_save", test_path)
	var mig_v12_prog: Dictionary = sess.call("campaign_progress") as Dictionary
	t.assert_eq((mig_v12_prog.get("nightmareStars", []) as Array).size(), 10, "v13 mig: nightmareStars length == 10")
	t.assert_eq((mig_v12_prog.get("nightmareCleared", []) as Array).size(), 10, "v13 mig: nightmareCleared length == 10")
	t.assert_eq(int(mig_v12_prog.get("dailyClaimedDay", 0)), -1, "v13 mig: dailyClaimedDay defaults to -1")

	# Nightmare locked until stage cleared
	t.assert_true(not bool(sess.call("start_campaign_stage", 2, "nightmare")), "nightmare: uncleared stage 2 refuses nightmare start")
	t.assert_true(bool(sess.call("start_campaign_stage", 0, "nightmare")), "nightmare: cleared stage 0 starts nightmare")
	t.assert_eq(str(sess.get("campaign_mode")), "nightmare", "nightmare: campaign_mode == nightmare")
	t.assert_eq(str(sess.call("effective_difficulty")), "hard", "nightmare: effective_difficulty == hard")
	var base0: Dictionary = sess.call("get_campaign_stage", 0) as Dictionary
	var nm0: Dictionary = sess.call("get_active_campaign_stage") as Dictionary
	t.assert_near(float(nm0.get("bossHpMult", 0.0)), float(base0.get("bossHpMult", 0.0)) * 1.6, 0.001, "nightmare: bossHpMult * 1.6")
	t.assert_near(float(nm0.get("bossAtkMult", 0.0)), float(base0.get("bossAtkMult", 0.0)) * 1.35, 0.001, "nightmare: bossAtkMult * 1.35")
	t.assert_near(float(nm0.get("towerHpMult", 0.0)), float(base0.get("towerHpMult", 0.0)) * 1.25, 0.001, "nightmare: towerHpMult * 1.25")
	t.assert_eq(int(nm0.get("bossStar", 0)), 3, "nightmare: bossStar == 3")
	t.assert_true(bool(nm0.get("isNightmare", false)), "nightmare: isNightmare == true")
	var nm_phases: Array = nm0.get("phases", []) as Array
	t.assert_eq(nm_phases.size(), (base0.get("phases", []) as Array).size() + 1, "nightmare: appends Ác Mộng Bùng Phát phase")
	t.assert_eq(str((nm_phases[nm_phases.size() - 1] as Dictionary).get("label", "")), "Ác Mộng Bùng Phát", "nightmare: last phase label matches")

	# Nightmare separate stars & rewards without mutating normal stars/unlocked
	var pre_norm_stars0: int = int(((sess.call("campaign_progress") as Dictionary)["stars"] as Array)[0])
	var pre_unlocked_nm: int = int((sess.call("campaign_progress") as Dictionary).get("unlocked", 1))
	var nm_win1: Dictionary = sess.call("record_campaign_result", 0, true, 0.6) as Dictionary
	t.assert_eq(str(nm_win1.get("mode", "")), "nightmare", "nightmare: result mode == nightmare")
	t.assert_true(bool(nm_win1.get("firstClear", false)), "nightmare: firstClear true on first nightmare clear")
	t.assert_eq(int((nm_win1.get("rewards", {}) as Dictionary).get("gems", 0)), 23, "nightmare: firstClear gems = round(15 * 1.5) == 23")
	var nm_win2: Dictionary = sess.call("record_campaign_result", 0, true, 0.95) as Dictionary
	t.assert_true(not bool(nm_win2.get("firstClear", true)), "nightmare: repeat win sets firstClear == false")
	t.assert_eq(int((nm_win2.get("rewards", {}) as Dictionary).get("gold", 0)), 75, "nightmare: repeat win awards 30% gold (75)")
	var post_prog_nm: Dictionary = sess.call("campaign_progress") as Dictionary
	t.assert_eq(int((post_prog_nm["stars"] as Array)[0]), pre_norm_stars0, "nightmare: normal stars unchanged")
	t.assert_eq(int(post_prog_nm.get("unlocked", 0)), pre_unlocked_nm, "nightmare: unlocked unchanged")
	t.assert_eq(int((post_prog_nm["nightmareStars"] as Array)[0]), 3, "nightmare: nightmareStars updated to 3")

	# end_campaign_run resets both campaign_stage and campaign_mode
	sess.call("end_campaign_run")
	t.assert_eq(int(sess.get("campaign_stage")), -1, "campaign: end_campaign_run resets campaign_stage to -1")
	t.assert_eq(str(sess.get("campaign_mode")), "normal", "campaign: end_campaign_run resets campaign_mode to normal")

	# Daily Challenge determinism & once-per-day reward
	var valid_mod_ids: Array[String] = ["iron_towers", "berserk_boss", "swift_foes", "mana_surge", "fragile_core", "twin_boss"]
	for dk: int in [20420, 20425, 20426, 20431]:
		var dc_a: Dictionary = sess.call("get_daily_challenge", dk) as Dictionary
		var dc_b: Dictionary = sess.call("get_daily_challenge", dk) as Dictionary
		t.assert_eq(JSON.stringify(dc_a), JSON.stringify(dc_b), "daily: deterministic for dayKey %d" % dk)
		t.assert_true(int(dc_a.get("stage", -1)) >= 0 and int(dc_a.get("stage", 99)) < int(post_prog_nm.get("unlocked", 1)), "daily: stage < unlocked")
		var d_mods: Array = dc_a.get("modifiers", []) as Array
		t.assert_eq(d_mods.size(), 2, "daily: 2 modifiers")
		var m1_id: String = str((d_mods[0] as Dictionary).get("id", ""))
		var m2_id: String = str((d_mods[1] as Dictionary).get("id", ""))
		t.assert_true(m1_id != m2_id and valid_mod_ids.has(m1_id) and valid_mod_ids.has(m2_id), "daily: 2 distinct valid modifier IDs")

	sess.set("daily_day_override", 20426)
	var dc_today: Dictionary = sess.call("get_daily_challenge") as Dictionary
	var dc_stage: int = int(dc_today.get("stage", 0))
	t.assert_true(bool(sess.call("daily_available")), "daily: available before claim")
	t.assert_true(bool(sess.call("start_campaign_stage", dc_stage, "daily")), "daily: starts for today's stage")
	var pre_d_gold: int = int((sess.get("save_data") as Dictionary).get("gold", 0))
	var d_res1: Dictionary = sess.call("record_campaign_result", dc_stage, true, 0.8) as Dictionary
	t.assert_true(bool(d_res1.get("firstClear", false)), "daily: first win claims reward")
	t.assert_eq(int((d_res1.get("rewards", {}) as Dictionary).get("gold", 0)), 300, "daily: awards 300 gold")
	t.assert_eq(int((sess.get("save_data") as Dictionary).get("gold", 0)), pre_d_gold + 300, "daily: adds 300 gold")
	t.assert_true(not bool(sess.call("daily_available")), "daily: no longer available after claim")
	var d_res2: Dictionary = sess.call("record_campaign_result", dc_stage, true, 1.0) as Dictionary
	t.assert_true(not bool(d_res2.get("firstClear", true)), "daily: repeat win does not re-claim")
	t.assert_eq(int((d_res2.get("rewards", {}) as Dictionary).get("gold", -1)), 0, "daily: repeat win awards 0 gold")
	sess.call("end_campaign_run")
	sess.set("daily_day_override", -1)

	# v16 Config-Driven Meta Tests (dynamic overrides in GameData.content["meta"], restored cleanly)
	var gd_content: Dictionary = gd.get("content") as Dictionary
	var meta_backup: Dictionary = (gd_content.get("meta", {}) as Dictionary).duplicate(true)
	var meta_mut: Dictionary = meta_backup.duplicate(true)
	(meta_mut["matchRewards"]["win"] as Dictionary)["gold"] = 333
	(meta_mut["chests"] as Dictionary)["readyOpenGems"] = 19
	(meta_mut["chests"] as Dictionary)["victoryCrowns"] = 12
	(meta_mut["chests"] as Dictionary)["cardBonusCopies"] = [4, 5, 2]
	(meta_mut["forge"] as Dictionary)["costPerMana"] = 450
	(meta_mut["campaign"] as Dictionary)["repeatRewardRatio"] = 0.5
	meta_mut["castleLevel"] = { "baseLevel": 10, "xpPerLevel": 1000, "maxLevel": 20 }
	meta_mut["rankTiers"] = [
		{ "id": "bronze", "name": "Khởi Đầu", "minPoints": 0, "color": "#B45309" },
		{ "id": "legend", "name": "Huyền Thoại", "minPoints": 900, "color": "#F43F5E" },
	]
	(meta_mut["events"] as Dictionary)["title"] = "SỰ KIỆN TÙY CHỈNH"
	var mut_quests: Array = meta_mut["quests"] as Array
	if not mut_quests.is_empty():
		(mut_quests[5] as Dictionary)["category"] = "achievement"
	gd_content["meta"] = meta_mut

	var g_pre_mr: int = int((sess.get("save_data") as Dictionary).get("gold", 0))
	sess.call("record_match_result", 0, [{ "damage": 900.0 }], 2, "solan", 900.0, [])
	t.assert_eq(int((sess.get("save_data") as Dictionary).get("gold", 0)), g_pre_mr + 333, "meta: matchRewards.win.gold dynamically awards 333 gold")
	t.assert_eq(int((sess.call("get_chests_config") as Dictionary).get("readyOpenGems", 0)), 19, "meta: chests.readyOpenGems reflects 19")
	t.assert_eq(int((sess.call("get_chests_config") as Dictionary).get("victoryCrowns", 0)), 12, "meta: chests.victoryCrowns reflects 12")
	var dyn_copies: Array = (sess.call("get_chests_config") as Dictionary).get("cardBonusCopies", []) as Array
	t.assert_eq(int(dyn_copies[0]), 4, "meta: chests.cardBonusCopies reflects [4, 5, 2]")
	t.assert_eq(int((sess.call("get_forge_config") as Dictionary).get("costPerMana", 0)), 450, "meta: forge.costPerMana reflects 450")
	t.assert_eq(int(sess.call("get_castle_level", 2500)), 12, "meta: get_castle_level computes 10 + 2500/1000 == 12")
	t.assert_eq(int(sess.call("get_castle_level", 99999)), 20, "meta: get_castle_level clamps to maxLevel 20")
	var dyn_tier: Dictionary = sess.call("get_rank_tier_for_points", 950) as Dictionary
	t.assert_eq(str(dyn_tier.get("name", "")), "Huyền Thoại", "meta: get_rank_tier_for_points resolves dynamic tier")
	var dyn_ev: Dictionary = sess.call("get_events_config") as Dictionary
	t.assert_eq(str(dyn_ev.get("title", "")), "SỰ KIỆN TÙY CHỈNH", "meta: get_events_config reflects dynamic title")
	var dyn_q: Array = sess.call("get_quests_catalog") as Array
	t.assert_eq(str((dyn_q[5] as Dictionary).get("category", "")), "achieve", "meta: quests normalizes 'achievement' -> 'achieve'")
	sess.call("start_campaign_stage", 0, "normal")
	var rep_rwd_res: Dictionary = sess.call("record_campaign_result", 0, true, 0.9) as Dictionary
	t.assert_eq(int((rep_rwd_res.get("rewards", {}) as Dictionary).get("gold", 0)), 125, "meta: campaign.repeatRewardRatio 0.5 awards 125 gold on repeat clear")
	sess.call("end_campaign_run")

	gd_content["meta"] = meta_backup

	# v18 Persistent Meta Loops Tests: Shards, Victory Crowns, Vault, Clan, Events, News
	sess.set("save_data", sess.call("default_save"))
	# 1. cardCopies
	t.assert_eq(int(sess.call("get_card_copies", "solan")), 0, "v18: initial solan cardCopies is 0")
	sess.call("add_card_copies", { "solan": 2, "lyra": 3 })
	t.assert_eq(int(sess.call("get_card_copies", "solan")), 2, "v18: add_card_copies credits solan")
	t.assert_eq(int(sess.call("get_card_copies", "lyra")), 3, "v18: add_card_copies credits lyra")

	# 2. victoryCrowns gating & overflow preservation
	var vc0: Dictionary = sess.call("get_victory_crown_progress") as Dictionary
	t.assert_eq(int(vc0.get("crowns", 0)), 1, "v18: initial victoryCrowns == 1")
	t.assert_true(not bool(vc0.get("ready", true)), "v18: victory chest gated when 1 < 8")
	t.assert_true(not bool(sess.call("consume_victory_chest")), "v18: consume_victory_chest fails when not ready")
	(sess.get("save_data") as Dictionary)["victoryCrowns"] = 10
	var vc1: Dictionary = sess.call("get_victory_crown_progress") as Dictionary
	t.assert_true(bool(vc1.get("ready", false)), "v18: victory chest ready when 10 >= 8")
	t.assert_true(bool(sess.call("consume_victory_chest")), "v18: consume_victory_chest succeeds")
	t.assert_eq(int((sess.get("save_data") as Dictionary).get("victoryCrowns", 0)), 2, "v18: consume_victory_chest preserves overflow (10 - 8 == 2)")

	# 3. Aether Vault banking & crack_vault()
	var vs0: Dictionary = sess.call("get_vault_state") as Dictionary
	t.assert_eq(int(vs0.get("fillPercent", 0)), 40, "v18: default vault starts at 40% fill")
	t.assert_true(bool(vs0.get("crackable", false)), "v18: default vault >= 25% is crackable")
	var pre_v_gold: int = int((sess.get("save_data") as Dictionary).get("gold", 0))
	var pre_v_gems: int = int((sess.get("save_data") as Dictionary).get("gems", 0))
	var crack_res: Dictionary = sess.call("crack_vault") as Dictionary
	t.assert_eq(int(crack_res.get("gold", 0)), 480, "v18: crack_vault returns banked 480 gold")
	t.assert_eq(int(crack_res.get("newTier", 0)), 2, "v18: crack_vault advances vault tier to 2")
	t.assert_eq(int((sess.get("save_data") as Dictionary).get("gold", 0)), pre_v_gold + 480, "v18: crack_vault grants gold")
	t.assert_eq(int((sess.get("save_data") as Dictionary).get("gems", 0)), pre_v_gems - 120, "v18: crack_vault deducts 120 gems")
	var vs1: Dictionary = sess.call("get_vault_state") as Dictionary
	t.assert_true(not bool(vs1.get("crackable", true)), "v18: empty vault is not crackable")
	sess.call("record_match_result", 0, [{ "damage": 800.0 }], 2, "solan", 800.0, [])
	var vs2: Dictionary = sess.call("get_vault_state") as Dictionary
	t.assert_eq(int(vs2.get("gold", 0)), 180, "v18: win banks 180 gold into vault")

	# 4. Clan chat & request cooldown
	var pre_clan_solan: int = int(sess.call("get_card_copies", "solan"))
	var cl_req1: Dictionary = sess.call("request_clan_card", "solan") as Dictionary
	t.assert_eq(int(cl_req1.get("copies", 0)), 2, "v18: request_clan_card grants 2 copies")
	t.assert_eq(int(sess.call("get_card_copies", "solan")), pre_clan_solan + 2, "v18: solan copies increased by +2")
	var cl_req2: Dictionary = sess.call("request_clan_card", "solan") as Dictionary
	t.assert_true(cl_req2.is_empty(), "v18: request_clan_card blocked by cooldown")
	t.assert_true(bool(sess.call("post_clan_chat", "Hello clan!")), "v18: post_clan_chat succeeds")
	t.assert_true(not bool(sess.call("post_clan_chat", "   ")), "v18: blank clan chat rejected")
	var cl_st: Dictionary = sess.call("get_clan_state") as Dictionary
	t.assert_eq(str(((cl_st.get("messages", []) as Array)[0] as Dictionary).get("text", "")), "Hello clan!", "v18: posted clan message appears first")

	# 5. Event Milestones & Season Reset
	var ev_cnt_before: int = int(sess.call("claimable_event_count"))
	t.assert_true(ev_cnt_before >= 1, "v18: at least 1 event milestone claimable")
	var ev_cl: Dictionary = sess.call("claim_event_milestone", "ev_m1") as Dictionary
	t.assert_eq(int(ev_cl.get("gold", 0)), 150, "v18: claim_event_milestone ev_m1 grants 150 gold")
	t.assert_true((sess.call("claim_event_milestone", "ev_m1") as Dictionary).is_empty(), "v18: duplicate milestone claim blocked")
	var meta_s2: Dictionary = meta_backup.duplicate(true)
	(meta_s2["events"] as Dictionary)["seasonId"] = "elyndra-w2"
	gd_content["meta"] = meta_s2
	var ev_s2: Dictionary = sess.call("get_event_progress") as Dictionary
	t.assert_eq(str(ev_s2.get("seasonId", "")), "elyndra-w2", "v18: season change syncs new seasonId")
	t.assert_eq(int(ev_s2.get("wins", -1)), 0, "v18: season change resets event wins to 0")
	gd_content["meta"] = meta_backup
	t.assert_true((sess.call("get_news_items") as Array).size() >= 3, "v18: get_news_items returns >= 3 items")

	# v20 MetaConfig v4 helpers: tierRewards, leaderboardBots, aiOpponentName, tutorial
	var ch_cfg20: Dictionary = sess.call("get_chests_config") as Dictionary
	t.assert_true(ch_cfg20.get("tierRewards", null) is Dictionary, "v20: get_chests_config includes tierRewards")
	var tr_magic: Dictionary = sess.call("get_chest_reward_for_tier", "magic") as Dictionary
	t.assert_eq(int(tr_magic.get("gold", 0)), 420, "v20: magic chest tierReward gold == 420")
	var tr_silver: Dictionary = sess.call("get_chest_reward_for_tier", "silver") as Dictionary
	t.assert_eq(int(tr_silver.get("gold", 0)), 120, "v20: silver chest tierReward gold == 120")
	t.assert_eq(str(sess.call("get_ai_opponent_name")), "Azael · AI Cao Thủ", "v20: get_ai_opponent_name reads meta.aiOpponentName")
	var lb_bots: Array = sess.call("get_leaderboard_bots") as Array
	t.assert_eq(lb_bots.size(), 5, "v20: get_leaderboard_bots returns 5 bots")
	var tut_cfg: Dictionary = sess.call("get_tutorial_config") as Dictionary
	t.assert_true(bool(tut_cfg.get("enabled", false)), "v20: get_tutorial_config enabled == true")
	t.assert_eq((tut_cfg.get("steps", []) as Array).size(), 4, "v20: get_tutorial_config returns 4 steps")

	var meta_v20: Dictionary = meta_backup.duplicate(true)
	meta_v20["aiOpponentName"] = "Boss Test AI"
	((meta_v20["chests"] as Dictionary)["tierRewards"] as Dictionary)["gold"] = { "gold": 555, "gems": 33, "xp": 199 }
	meta_v20["leaderboardBots"] = [{ "name": "BotAlpha", "clan": "TestClan", "points": 2100, "color": "#FACC15" }]
	(meta_v20["tutorial"] as Dictionary)["steps"] = ["Bước 1", "Bước 2"]
	gd_content["meta"] = meta_v20
	t.assert_eq(str(sess.call("get_ai_opponent_name")), "Boss Test AI", "v20: dynamic aiOpponentName override")
	t.assert_eq(int((sess.call("get_chest_reward_for_tier", "gold") as Dictionary).get("gold", 0)), 555, "v20: dynamic tierRewards.gold override")
	t.assert_eq(str(((sess.call("get_leaderboard_bots") as Array)[0] as Dictionary).get("name", "")), "BotAlpha", "v20: dynamic leaderboardBots override")
	t.assert_eq(((sess.call("get_tutorial_config") as Dictionary).get("steps", []) as Array).size(), 2, "v20: dynamic tutorial steps override")
	gd_content["meta"] = meta_backup

	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	if FileAccess.file_exists(test_path + ".bak"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path + ".bak"))
	sess.set("save_data", backup)
	sess.call("save_to_disk")
	return true

