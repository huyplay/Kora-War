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

	# Restore clean GameData.content unconditionally
	gd.set("content", content_backup)
	gd.emit_signal("content_reloaded", -1)
	if sess != null:
		sess.set("active_battle", null)
	return true
