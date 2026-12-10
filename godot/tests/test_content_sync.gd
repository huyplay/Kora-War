class_name TestContentSync
extends RefCounted
## Verifies GameData remote content merging, validation, cache roundtrip, meta fallback, and headless guard.


static func run(t: TestContext, tree: SceneTree) -> bool:
	var gd: Node = tree.root.get_node_or_null("GameData")
	t.assert_true(gd != null, "content_sync: GameData autoload present")
	if gd == null:
		return false

	var gd_script: GDScript = load("res://scripts/autoload/game_data.gd") as GDScript
	var base: Dictionary = (gd.get("content") as Dictionary).duplicate(true)
	t.assert_true(not base.is_empty(), "content_sync: bundled content loaded")

	# 1. Valid remote merge overrides allowed keys (including communication, items, presentation, vfx, map) and preserves bundled-only keys (traits, decks)
	var valid_remote: Dictionary = {
		"rules": (base["rules"] as Dictionary).duplicate(true),
		"heroes": (base["heroes"] as Array).duplicate(true),
		"abilities": (base["abilities"] as Dictionary).duplicate(true),
		"gameplay": (base["gameplay"] as Dictionary).duplicate(true),
		"meta": (base["meta"] as Dictionary).duplicate(true),
		"economy": (base["economy"] as Dictionary).duplicate(true),
		"items": (base.get("items", []) as Array).duplicate(true),
		"communication": (base.get("communication", {}) as Dictionary).duplicate(true),
		"presentation": (base.get("presentation", {}) as Dictionary).duplicate(true),
		"vfx": (base.get("vfx", {}) as Dictionary).duplicate(true),
		"map": (base.get("map", {}) as Dictionary).duplicate(true),
		"audio": (base.get("audio", {}) as Dictionary).duplicate(true),
		"traits": { "bogus": true },
	}
	((valid_remote["meta"] as Dictionary)["matchRewards"] as Dictionary)["win"]["gold"] = 777
	(valid_remote["economy"] as Dictionary)["winGold"] = 999
	(valid_remote["communication"] as Dictionary)["cooldownSeconds"] = 3.5
	(valid_remote["audio"] as Dictionary)["x2TempoMult"] = 1.4
	((valid_remote["presentation"] as Dictionary)["camera"] as Dictionary)["fovDeg"] = 45.0
	var merged: Dictionary = gd_script.call("merge_remote_content", base, valid_remote) as Dictionary
	t.assert_true(not merged.is_empty(), "content_sync: valid merge succeeds")
	t.assert_eq(int(((merged["meta"] as Dictionary)["matchRewards"] as Dictionary)["win"]["gold"]), 777, "content_sync: meta win gold overridden")
	t.assert_eq(int((merged["economy"] as Dictionary)["winGold"]), 999, "content_sync: economy winGold overridden")
	t.assert_near(float((merged["communication"] as Dictionary)["cooldownSeconds"]), 3.5, 0.001, "content_sync: communication overridden")
	t.assert_near(float((merged["audio"] as Dictionary)["x2TempoMult"]), 1.4, 0.001, "content_sync: audio overridden")
	t.assert_near(float(((merged["presentation"] as Dictionary)["camera"] as Dictionary)["fovDeg"]), 45.0, 0.001, "content_sync: presentation camera overridden")
	t.assert_true((merged["traits"] as Dictionary).has("origins"), "content_sync: disallowed key 'traits' not overwritten")

	# 2. Invalid remote payloads return {} without mutating base
	var empty_heroes: Dictionary = valid_remote.duplicate(true)
	empty_heroes["heroes"] = []
	t.assert_true((gd_script.call("merge_remote_content", base, empty_heroes) as Dictionary).is_empty(), "content_sync: rejects empty heroes")

	var missing_deck: Dictionary = valid_remote.duplicate(true)
	(missing_deck["gameplay"] as Dictionary).erase("deck")
	t.assert_true((gd_script.call("merge_remote_content", base, missing_deck) as Dictionary).is_empty(), "content_sync: rejects missing gameplay.deck")

	var missing_spells: Dictionary = valid_remote.duplicate(true)
	(missing_spells["gameplay"] as Dictionary).erase("spells")
	t.assert_true((gd_script.call("merge_remote_content", base, missing_spells) as Dictionary).is_empty(), "content_sync: rejects missing gameplay.spells")

	var bad_meta: Dictionary = valid_remote.duplicate(true)
	bad_meta["meta"] = "not-a-dict"
	t.assert_true((gd_script.call("merge_remote_content", base, bad_meta) as Dictionary).is_empty(), "content_sync: rejects non-Dictionary meta")

	var bad_comm: Dictionary = valid_remote.duplicate(true)
	bad_comm["communication"] = "bad"
	t.assert_true((gd_script.call("merge_remote_content", base, bad_comm) as Dictionary).is_empty(), "content_sync: rejects non-Dictionary communication")

	var bad_items: Dictionary = valid_remote.duplicate(true)
	bad_items["items"] = {}
	t.assert_true((gd_script.call("merge_remote_content", base, bad_items) as Dictionary).is_empty(), "content_sync: rejects non-Array items")

	var bad_audio: Dictionary = valid_remote.duplicate(true)
	bad_audio["audio"] = "bad"
	t.assert_true((gd_script.call("merge_remote_content", base, bad_audio) as Dictionary).is_empty(), "content_sync: rejects non-Dictionary audio")

	# 3. Cache roundtrip + meta() fallback using isolated GameData instance
	var cache_path: String = "user://test_content_cache.json"
	var inst: Node = gd_script.new() as Node
	inst.call("reload")
	t.assert_true(bool(inst.call("save_cache", 42, valid_remote, cache_path)), "content_sync: save_cache writes json")
	t.assert_true(bool(inst.call("load_cache", cache_path)), "content_sync: load_cache applies valid cache")
	t.assert_eq(int(inst.get("content_revision")), 42, "content_sync: content_revision updated to 42")
	t.assert_eq(str(inst.get("content_source")), "cache", "content_sync: content_source == cache")
	t.assert_eq(int((((inst.call("meta") as Dictionary)["matchRewards"] as Dictionary)["win"] as Dictionary)["gold"]), 777, "content_sync: meta() reflects cached override")

	# Fallback when content.meta / communication / items / economy are missing
	t.assert_eq(int((inst.call("economy") as Dictionary).get("winGold", 0)), 999, "content_sync: economy() reads active content")
	t.assert_near(float((inst.call("communication") as Dictionary).get("cooldownSeconds", 0.0)), 3.5, 0.001, "content_sync: communication() reads active content")
	t.assert_true((inst.call("items") as Array).size() > 0, "content_sync: items() returns exported items")
	t.assert_near(float((inst.call("audio_cfg") as Dictionary).get("x2TempoMult", 0.0)), 1.4, 0.001, "content_sync: audio_cfg() reads active content")
	t.assert_near(float(((inst.call("presentation") as Dictionary).get("camera", {}) as Dictionary).get("fovDeg", 0.0)), 45.0, 0.001, "content_sync: presentation() reads active content")
	t.assert_true(not (inst.call("map_cfg") as Dictionary).is_empty(), "content_sync: map_cfg() reads active content")
	t.assert_true(not (inst.call("vfx_cfg") as Dictionary).is_empty(), "content_sync: vfx_cfg() reads active content")

	var cur_copy: Dictionary = (inst.get("content") as Dictionary).duplicate(true)
	cur_copy.erase("meta")
	cur_copy.erase("communication")
	cur_copy.erase("items")
	cur_copy.erase("economy")
	cur_copy.erase("presentation")
	cur_copy.erase("map")
	cur_copy.erase("vfx")
	cur_copy.erase("audio")
	inst.set("content", cur_copy)
	var fallback_meta: Dictionary = inst.call("meta") as Dictionary
	t.assert_eq(int(((fallback_meta["matchRewards"] as Dictionary)["win"] as Dictionary)["gold"]), 150, "content_sync: meta() falls back to bundled meta")
	t.assert_near(float((inst.call("communication") as Dictionary).get("cooldownSeconds", 0.0)), 2.0, 0.001, "content_sync: communication() falls back to bundled")
	t.assert_eq(int((inst.call("economy") as Dictionary).get("winGold", 0)), 80, "content_sync: economy() falls back to bundled")
	t.assert_true((inst.call("items") as Array).size() > 0, "content_sync: items() falls back to bundled")
	t.assert_near(float((inst.call("audio_cfg") as Dictionary).get("x2TempoMult", 0.0)), 1.25, 0.001, "content_sync: audio_cfg() falls back to bundled")
	t.assert_near(float(((inst.call("presentation") as Dictionary).get("camera", {}) as Dictionary).get("fovDeg", 0.0)), 40.0, 0.001, "content_sync: presentation() falls back to bundled")
	t.assert_true(not (inst.call("map_cfg") as Dictionary).is_empty(), "content_sync: map_cfg() falls back to bundled")
	t.assert_true(not (inst.call("vfx_cfg") as Dictionary).is_empty(), "content_sync: vfx_cfg() falls back to bundled")
	inst.free()

	if FileAccess.file_exists(cache_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(cache_path))

	# 4. Headless sync_remote is a strict deterministic no-op
	var synced: bool = await gd.call("sync_remote", "http://127.0.0.1:8787")
	t.assert_eq(synced, false, "content_sync: headless sync_remote returns false")
	t.assert_eq(str(gd.get("content_source")), "bundled", "content_sync: GameData source remains bundled")

	return true
