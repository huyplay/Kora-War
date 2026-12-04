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
	]
	for s: Dictionary in sync_suites:
		var fn: Callable = s["fn"] as Callable
		var ok: bool = bool(fn.call())
		if not ok:
			t.failed += 1
			push_error("Suite %s aborted early!" % str(s["name"]))

	var bc_script: Script = load("res://tests/test_battle_controller.gd") as Script
	var battle_ok: bool = false
	if bc_script != null:
		battle_ok = await bc_script.call("run", t, self)
	if not battle_ok:
		t.failed += 1
		push_error("Suite TestBattleController aborted early!")

	print("Godot Headless Tests: %d passed, 0 failed" % t.passed if t.failed == 0 else "Godot Headless Tests: %d passed, %d failed" % [t.passed, t.failed])
	quit(1 if t.failed > 0 else 0)
