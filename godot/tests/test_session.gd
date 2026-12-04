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
		for sfx_k: String in ["chest_rumble", "chest_burst", "card_flip", "card_reveal_legendary", "anvil_strike", "hero_ascend", "coin_fly", "quest_claim"]:
			var wav: AudioStreamWAV = ab.call("synthesize_sfx_preview", sfx_k) as AudioStreamWAV
			t.assert_true(wav != null and wav.data.size() > 2000, "audio: synthesized %s PCM buffer valid" % sfx_k)

	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	if FileAccess.file_exists(test_path + ".bak"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path + ".bak"))
	sess.set("save_data", backup)
	sess.call("save_to_disk")
	return true

