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

	# 1. Valid remote merge overrides allowed keys and preserves bundled-only keys (traits, decks)
	var valid_remote: Dictionary = {
		"rules": (base["rules"] as Dictionary).duplicate(true),
		"heroes": (base["heroes"] as Array).duplicate(true),
		"abilities": (base["abilities"] as Dictionary).duplicate(true),
		"gameplay": (base["gameplay"] as Dictionary).duplicate(true),
		"meta": (base["meta"] as Dictionary).duplicate(true),
		"economy": (base["economy"] as Dictionary).duplicate(true),
		"items": [],
		"traits": { "bogus": true },
	}
	((valid_remote["meta"] as Dictionary)["matchRewards"] as Dictionary)["win"]["gold"] = 777
	var merged: Dictionary = gd_script.call("merge_remote_content", base, valid_remote) as Dictionary
	t.assert_true(not merged.is_empty(), "content_sync: valid merge succeeds")
	t.assert_eq(int(((merged["meta"] as Dictionary)["matchRewards"] as Dictionary)["win"]["gold"]), 777, "content_sync: meta win gold overridden")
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

	# 3. Cache roundtrip + meta() fallback using isolated GameData instance
	var cache_path: String = "user://test_content_cache.json"
	var inst: Node = gd_script.new() as Node
	inst.call("reload")
	t.assert_true(bool(inst.call("save_cache", 42, valid_remote, cache_path)), "content_sync: save_cache writes json")
	t.assert_true(bool(inst.call("load_cache", cache_path)), "content_sync: load_cache applies valid cache")
	t.assert_eq(int(inst.get("content_revision")), 42, "content_sync: content_revision updated to 42")
	t.assert_eq(str(inst.get("content_source")), "cache", "content_sync: content_source == cache")
	t.assert_eq(int((((inst.call("meta") as Dictionary)["matchRewards"] as Dictionary)["win"] as Dictionary)["gold"]), 777, "content_sync: meta() reflects cached override")

	# Fallback when content.meta is missing
	var cur_copy: Dictionary = (inst.get("content") as Dictionary).duplicate(true)
	cur_copy.erase("meta")
	inst.set("content", cur_copy)
	var fallback_meta: Dictionary = inst.call("meta") as Dictionary
	t.assert_eq(int(((fallback_meta["matchRewards"] as Dictionary)["win"] as Dictionary)["gold"]), 150, "content_sync: meta() falls back to bundled meta")
	inst.free()

	if FileAccess.file_exists(cache_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(cache_path))

	# 4. Headless sync_remote is a strict deterministic no-op
	var synced: bool = await gd.call("sync_remote", "http://127.0.0.1:8787")
	t.assert_eq(synced, false, "content_sync: headless sync_remote returns false")
	t.assert_eq(str(gd.get("content_source")), "bundled", "content_sync: GameData source remains bundled")

	return true
