extends SceneTree
## Headless GDScript test runner (exits 0 only if all assertions pass and all suites finish).


func _initialize() -> void:
	var t: TestContext = TestContext.new()
	var sync_suites: Array[Dictionary] = [
		{ "name": "TestParity", "fn": func() -> bool: return TestParity.run(t) },
		{ "name": "TestDrawDeck", "fn": func() -> bool: return TestDrawDeck.run(t) },
		{ "name": "TestStars", "fn": func() -> bool: return TestStars.run(t) },
		{ "name": "TestSynergy", "fn": func() -> bool: return TestSynergy.run(t) },
		{ "name": "TestDraft", "fn": func() -> bool: return TestDraft.run(t) },
		{ "name": "TestPacing", "fn": func() -> bool: return TestPacing.run(t) },
	]
	for s: Dictionary in sync_suites:
		var fn: Callable = s["fn"] as Callable
		var ok: bool = bool(fn.call())
		if not ok:
			t.failed += 1
			push_error("Suite %s aborted early!" % str(s["name"]))

	for async_path: String in [
		"res://tests/test_battle_controller.gd",
		"res://tests/test_session.gd",
		"res://tests/test_meta_flow.gd",
		"res://tests/test_pvp_live.gd",
		"res://tests/test_content_sync.gd",
		"res://tests/test_content_runtime.gd",
		"res://tests/test_ui_custom_qc.gd",
	]:
		var sc: Script = load(async_path) as Script
		var ok: bool = false
		if sc != null:
			ok = await sc.call("run", t, self)
		if not ok:
			t.failed += 1
			push_error("Suite %s aborted early!" % async_path)

	var ab: Node = root.get_node_or_null("AudioBus")
	if ab != null and ab.has_method("shutdown_audio"):
		ab.call("shutdown_audio")
	print("Godot Headless Tests: %d passed, %d failed" % [t.passed, t.failed])
	quit(1 if t.failed > 0 else 0)
