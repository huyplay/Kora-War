extends Node3D
## Root scene script for Kora War 3D Battle, wiring Environment, Arena, Controller, CameraRig, HUD & QA scenarios.

const HDRI_PATH := "res://assets/hdri/sky_1k.hdr"

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var sun: DirectionalLight3D = $Sun
@onready var camera_rig: CameraRig = $CameraRig
@onready var arena: ArenaBuilder = $Arena
@onready var units_root: Node3D = $Units
@onready var vfx: VfxPool = $Vfx
@onready var controller: BattleController = $Controller
@onready var hud: BattleHud = $HudLayer/Hud

var card_drag: CardDrag
var battle_paused: bool = false

var _perf_samples: PackedFloat64Array = PackedFloat64Array()
var _perf_last_usec: int = 0
var _perf_reported: bool = false
var _rim_light: DirectionalLight3D = null
var _last_scene_intensity_key: String = ""
var _atmo_tween: Tween = null


func _ready() -> void:
	_setup_environment()
	if GameData != null and not GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.connect(_on_content_reloaded)
	if AudioBus != null:
		AudioBus.play_bgm("battle")
	card_drag = CardDrag.new()
	card_drag.name = "CardDrag"
	add_child(card_drag)

	controller.bind_scene(arena, units_root, vfx, camera_rig)
	if QA != null and QA.active and (QA.scenario.begins_with("battle") or QA.scenario == "sandbox"):
		_setup_qa_scenario(QA.scenario)
	else:
		controller.start_match()

	hud.bind(controller, card_drag, camera_rig, arena)
	_sync_arena_match_intensity()
	if QA != null and QA.active and QA.scenario == "battle-spell":
		_trigger_qa_spell_preview()
	elif QA != null and QA.active and QA.scenario == "battle-spell-preview":
		_trigger_qa_spell_preview_v15()
	elif QA != null and QA.active and QA.scenario == "battle-heal-preview":
		_trigger_qa_heal_preview_v15()
	elif QA != null and QA.active and QA.scenario == "battle-drag":
		_trigger_qa_hero_drag_preview()
	elif QA != null and QA.active and QA.scenario == "battle-cancel":
		hud.set_drag_cancel_state(true, true, true)
	elif QA != null and QA.active and QA.scenario == "battle-vfx":
		_trigger_qa_vfx_showcase()
	elif QA != null and QA.active and QA.scenario == "battle-ult":
		_trigger_qa_ult_showcase()
	elif QA != null and QA.active and QA.scenario in ["battle-boss", "battle-nightmare", "battle-daily", "battle-boss-vfx"]:
		controller._process_campaign_tick()
	elif QA != null and QA.active and QA.scenario == "battle-perf":
		_perf_last_usec = Time.get_ticks_usec()


func _process(delta: float) -> void:
	if QA != null and QA.active and QA.scenario == "battle-perf" and not _perf_reported:
		_top_up_perf_units()
		_record_perf_frame()
	if not battle_paused:
		controller.advance(delta)
		_sync_arena_match_intensity()


func _sync_arena_match_intensity() -> void:
	if arena == null or controller == null or controller.sim == null:
		return
	var sim: BattleSim = controller.sim
	var overtime_at: float = float(sim.rules.get("overtimeAt", 180.0))
	var is_ot: bool = sim.time >= overtime_at
	var phase_dict: Dictionary = PacingSystem.current_phase(sim.gameplay, sim.time) if sim.has_arena else {}
	var phase_id: String = "overtime" if is_ot else str(phase_dict.get("id", "opening"))
	var key: String = "%s:%d" % [phase_id, 1 if is_ot else 0]
	if key != _last_scene_intensity_key:
		var was_empty: bool = (_last_scene_intensity_key == "")
		_last_scene_intensity_key = key
		arena.set_match_intensity(phase_id, is_ot, was_empty)
		_apply_phase_atmosphere(phase_id, is_ot, was_empty)


func _apply_phase_atmosphere(phase_id: String, is_ot: bool, instant: bool = false) -> void:
	var env_cfg: Dictionary = {}
	if GameData != null:
		var pres: Dictionary = GameData.presentation()
		var ev_var: Variant = pres.get("environment", {})
		if ev_var is Dictionary:
			env_cfg = ev_var as Dictionary

	var phase_shift: float = clampf(float(env_cfg.get("phaseAtmosphereShift", 1.0)), 0.0, 2.0)
	var c_shift: float = clampf(phase_shift, 0.0, 1.0)

	var base_fog_col: Color = Color(str(env_cfg.get("fogColor", "#1A1124")))
	var base_fog_dens: float = float(env_cfg.get("fogDensity", 0.0075))
	var base_amb_col: Color = Color(str(env_cfg.get("ambientColor", "#8B7EC8")))
	var base_glow_int: float = float(env_cfg.get("glowIntensity", 0.48))
	var base_sky_energy: float = float(env_cfg.get("skyEnergy", 0.95))
	var base_sun_col: Color = Color(str(env_cfg.get("sunColor", "#FFF2D6")))
	var base_sun_energy: float = float(env_cfg.get("sunEnergy", 1.38))
	var base_rim_col: Color = Color(str(env_cfg.get("rimColor", "#7DD3FC")))
	var base_rim_energy: float = float(env_cfg.get("rimEnergy", 0.48))

	var tgt_fog_col: Color = base_fog_col
	var tgt_fog_dens: float = base_fog_dens
	var tgt_amb_col: Color = base_amb_col
	var tgt_glow_int: float = base_glow_int
	var tgt_sky_energy: float = base_sky_energy
	var tgt_sun_col: Color = base_sun_col
	var tgt_sun_energy: float = base_sun_energy
	var tgt_rim_col: Color = base_rim_col
	var tgt_rim_energy: float = base_rim_energy

	var eff_phase: String = "overtime" if (is_ot or phase_id == "overtime") else phase_id
	if eff_phase == "overtime":
		tgt_fog_col = base_fog_col.lerp(Color("#3D1014"), 0.80 * c_shift)
		tgt_fog_dens = base_fog_dens * (1.0 + 0.55 * phase_shift)
		tgt_amb_col = base_amb_col.lerp(Color("#B45353"), 0.62 * c_shift)
		tgt_glow_int = base_glow_int * (1.0 + 0.48 * phase_shift)
		tgt_sky_energy = base_sky_energy * clampf(1.0 - 0.30 * phase_shift, 0.32, 1.5)
		tgt_sun_col = base_sun_col.lerp(Color("#FCA5A5"), 0.62 * c_shift)
		tgt_sun_energy = base_sun_energy * clampf(1.0 - 0.12 * phase_shift, 0.55, 2.0)
		tgt_rim_col = base_rim_col.lerp(Color("#F97316"), 0.72 * c_shift)
		tgt_rim_energy = base_rim_energy * (1.0 + 0.42 * phase_shift)
	elif eff_phase == "double":
		tgt_fog_col = base_fog_col.lerp(Color("#34181E"), 0.58 * c_shift)
		tgt_fog_dens = base_fog_dens * (1.0 + 0.32 * phase_shift)
		tgt_amb_col = base_amb_col.lerp(Color("#B88B6A"), 0.42 * c_shift)
		tgt_glow_int = base_glow_int * (1.0 + 0.28 * phase_shift)
		tgt_sky_energy = base_sky_energy * clampf(1.0 - 0.14 * phase_shift, 0.40, 1.5)
		tgt_sun_col = base_sun_col.lerp(Color("#FFD28A"), 0.48 * c_shift)
		tgt_sun_energy = base_sun_energy * (1.0 + 0.12 * phase_shift)
		tgt_rim_col = base_rim_col.lerp(Color("#FDE047"), 0.42 * c_shift)
		tgt_rim_energy = base_rim_energy * (1.0 + 0.20 * phase_shift)
	elif eff_phase == "clash":
		tgt_fog_col = base_fog_col.lerp(Color("#26142A"), 0.35 * c_shift)
		tgt_fog_dens = base_fog_dens * (1.0 + 0.16 * phase_shift)
		tgt_amb_col = base_amb_col.lerp(Color("#9D82C0"), 0.28 * c_shift)
		tgt_glow_int = base_glow_int * (1.0 + 0.12 * phase_shift)
		tgt_sky_energy = base_sky_energy * clampf(1.0 - 0.06 * phase_shift, 0.45, 1.5)
		tgt_sun_col = base_sun_col.lerp(Color("#FFE4B8"), 0.25 * c_shift)
		tgt_sun_energy = base_sun_energy * (1.0 + 0.05 * phase_shift)
		tgt_rim_col = base_rim_col.lerp(Color("#93C5FD"), 0.20 * c_shift)
		tgt_rim_energy = base_rim_energy * (1.0 + 0.08 * phase_shift)

	if _atmo_tween != null and _atmo_tween.is_valid():
		_atmo_tween.kill()
	_atmo_tween = null

	var should_snap: bool = instant or (QA != null and QA.active) or OS.has_feature("headless") or DisplayServer.get_name() == "headless" or not is_inside_tree()
	var env: Environment = world_env.environment if (world_env != null and world_env.environment != null) else null
	if should_snap:
		if env != null:
			env.fog_light_color = tgt_fog_col
			env.fog_density = tgt_fog_dens
			env.ambient_light_color = tgt_amb_col
			env.glow_intensity = tgt_glow_int
			env.background_energy_multiplier = tgt_sky_energy
		if sun != null:
			sun.light_color = tgt_sun_col
			sun.light_energy = tgt_sun_energy
		if _rim_light != null:
			_rim_light.light_color = tgt_rim_col
			_rim_light.light_energy = tgt_rim_energy
		return

	_atmo_tween = create_tween().set_parallel(true)
	if env != null:
		_atmo_tween.tween_property(env, "fog_light_color", tgt_fog_col, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_atmo_tween.tween_property(env, "fog_density", tgt_fog_dens, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_atmo_tween.tween_property(env, "ambient_light_color", tgt_amb_col, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_atmo_tween.tween_property(env, "glow_intensity", tgt_glow_int, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_atmo_tween.tween_property(env, "background_energy_multiplier", tgt_sky_energy, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if sun != null:
		_atmo_tween.tween_property(sun, "light_color", tgt_sun_col, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_atmo_tween.tween_property(sun, "light_energy", tgt_sun_energy, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if _rim_light != null:
		_atmo_tween.tween_property(_rim_light, "light_color", tgt_rim_col, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_atmo_tween.tween_property(_rim_light, "light_energy", tgt_rim_energy, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _top_up_perf_units() -> void:
	var sim: BattleSim = controller.sim
	if sim == null or sim.units.size() >= 34:
		return
	sim.mana[0] = 10.0
	sim.mana[1] = 10.0
	var lane0: int = sim.tick % 3
	for c_var: Variant in sim.hands[0]:
		var cid0: String = str((c_var as Dictionary).get("id", ""))
		if not DrawDeck.is_spell_id(cid0):
			sim.cooldowns[0].clear()
			sim.play(0, cid0, lane0, -10.5, int((c_var as Dictionary).get("uid", -1)))
			break
	for c_var1: Variant in sim.hands[1]:
		var cid1: String = str((c_var1 as Dictionary).get("id", ""))
		if not DrawDeck.is_spell_id(cid1):
			sim.cooldowns[1].clear()
			sim.play(1, cid1, (lane0 + 1) % 3, 10.5, int((c_var1 as Dictionary).get("uid", -1)))
			break


func set_battle_paused(paused: bool) -> void:
	battle_paused = paused


func _exit_tree() -> void:
	if _atmo_tween != null and _atmo_tween.is_valid():
		_atmo_tween.kill()
	_atmo_tween = null
	if GameData != null and GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.disconnect(_on_content_reloaded)
	HeroModel.clear_cached_shaders()


func _on_content_reloaded(_revision: int = -1) -> void:
	_setup_environment()
	if camera_rig != null:
		camera_rig.apply_config()
	if arena != null:
		arena.apply_config()
	_last_scene_intensity_key = ""
	_sync_arena_match_intensity()
	HeroModel.refresh_shared_materials()
	if hud != null and hud.has_method("refresh_from_config"):
		hud.call("refresh_from_config")


func _setup_environment() -> void:
	var env_cfg: Dictionary = {}
	var map_cfg: Dictionary = {}
	if GameData != null:
		var pres: Dictionary = GameData.content.get("presentation", {}) as Dictionary
		env_cfg = pres.get("environment", {}) as Dictionary
		map_cfg = GameData.content.get("map", {}) as Dictionary

	if world_env != null and world_env.environment != null:
		var env: Environment = world_env.environment
		if ResourceLoader.exists(HDRI_PATH):
			var hdr_tex: Texture2D = load(HDRI_PATH) as Texture2D
			if hdr_tex != null:
				var pano: PanoramaSkyMaterial = PanoramaSkyMaterial.new()
				pano.panorama = hdr_tex
				env.sky.sky_material = pano
			else:
				env.sky.sky_material = ProceduralSkyMaterial.new()
		else:
			env.sky.sky_material = ProceduralSkyMaterial.new()

		env.tonemap_mode = Environment.TONE_MAPPER_AGX
		env.tonemap_exposure = float(map_cfg.get("exposure", 1.25))
		env.background_energy_multiplier = float(env_cfg.get("skyEnergy", 0.95))
		env.ambient_light_color = Color(str(env_cfg.get("ambientColor", "#8B7EC8")))
		env.ambient_light_energy = float(env_cfg.get("ambientEnergy", 0.85))
		env.fog_enabled = bool(env_cfg.get("fogEnabled", true))
		env.fog_light_color = Color(str(env_cfg.get("fogColor", "#1A1124")))
		env.fog_density = float(env_cfg.get("fogDensity", 0.0075))
		env.fog_sky_affect = 0.22
		env.glow_enabled = bool(env_cfg.get("glowEnabled", true))
		env.glow_intensity = float(env_cfg.get("glowIntensity", 0.48))
		env.glow_bloom = float(env_cfg.get("glowBloom", 0.16))
		env.glow_hdr_threshold = float(env_cfg.get("glowHdrThreshold", 0.88))

	var sun_pitch: float = float(env_cfg.get("sunPitchDeg", 50.0))
	var sun_yaw: float = float(env_cfg.get("sunYawDeg", -30.0))
	if sun != null:
		sun.light_color = Color(str(env_cfg.get("sunColor", "#FFF2D6")))
		sun.light_energy = float(env_cfg.get("sunEnergy", 1.38))
		sun.rotation_degrees = Vector3(-absf(sun_pitch), sun_yaw, 0.0)
		if Session != null:
			var low_q: bool = str(Session.get_settings().get("quality", "high")) == "low"
			sun.shadow_enabled = not low_q

	if _rim_light == null:
		_rim_light = get_node_or_null("SkyRimLight") as DirectionalLight3D
	if _rim_light == null:
		_rim_light = DirectionalLight3D.new()
		_rim_light.name = "SkyRimLight"
		_rim_light.shadow_enabled = false
		add_child(_rim_light)
	_rim_light.light_color = Color(str(env_cfg.get("rimColor", "#7DD3FC")))
	_rim_light.light_energy = float(env_cfg.get("rimEnergy", 0.48))
	_rim_light.rotation_degrees = Vector3(-25.0, sun_yaw + 180.0, 0.0)


func _setup_qa_scenario(scen: String) -> void:
	if scen == "battle-replay" and Session != null:
		Session.active_battle = null
		Session.active_replay = {
			"seed": 2026,
			"playerDeck": GameData.default_arena_deck.duplicate(),
			"enemyDeck": GameData.enemy_arena_deck.duplicate(),
			"difficulty": "normal",
			"mulligan": [],
			"commands": [
				{ "tick": 30, "type": "play", "cid": "seren", "uid": 0, "lane": 1, "x": -9.8 },
				{ "tick": 95, "type": "play", "cid": "solan", "uid": 1, "lane": 1, "x": -10.5 },
				{ "tick": 170, "type": "play", "cid": "ezran", "uid": 2, "lane": 2, "x": -11.2 },
			],
		}
		controller.start_match()
		for _rt: int in range(560):
			if controller.sim.phase != "playing":
				break
			controller._apply_due_replay_commands()
			controller.sim.step()
			controller.track_tick_telemetry()
		controller.last_event_id = int((controller.sim.events.back() as Dictionary).get("id", 0)) if not controller.sim.events.is_empty() else 0
		controller.sync_views(1.0)
		return
	if Session != null:
		Session.active_battle = null
		Session.active_replay = {}
	if scen == "sandbox":
		if Session != null:
			Session.sandbox_mode = true
		controller.start_match()
		controller.sandbox_spawn_dummy(1)
		controller.sandbox_spawn_hero(0, "solan", 3, 1, -4.5)
		controller.sandbox_spawn_hero(0, "vesper", 2, 0, -5.2)
		controller.sandbox_spawn_hero(0, "seren", 3, 2, -3.8)
		for _st: int in range(135):
			controller.sim.mana[0] = 10.0
			controller.sim.step()
			controller.track_tick_telemetry()
			controller._consume_events()
		controller.sync_views(1.0)
		return
	if scen in ["battle-boss", "battle-nightmare", "battle-daily", "battle-boss-vfx"]:
		_setup_qa_campaign_showcase(scen)
		return
	if scen in ["battle-spells", "battle-spells-support", "battle-spells-tactical", "battle-x2", "battle-spell-preview", "battle-heal-preview"]:
		_setup_qa_v14_showcase(scen)
		return
	var p_deck: Array = GameData.default_arena_deck.duplicate()
	var e_deck: Array = GameData.enemy_arena_deck.duplicate()
	controller.start_match(p_deck, e_deck, 2026, "normal")
	var sim: BattleSim = controller.sim

	if scen == "battle-ult":
		for _ut: int in range(90):
			if sim.phase != "playing":
				break
			sim.step()
			controller.track_tick_telemetry()
		var solan_uid: int = controller.sandbox_spawn_hero(0, "solan", 3, 1, -1.8)
		controller.sandbox_spawn_hero(0, "ezran", 2, 2, -4.0)
		controller.sandbox_spawn_hero(0, "kael", 2, 0, -2.8)
		controller.sandbox_spawn_hero(1, "brann", 2, 1, 1.3)
		controller.sandbox_spawn_hero(1, "nyx", 2, 1, 2.5)
		controller.sandbox_spawn_hero(1, "vesper", 2, 0, 2.2)
		for u_ult: Dictionary in sim.units:
			if int(u_ult.get("id", -1)) == solan_uid:
				u_ult["skillCd"] = 2.5
			elif int(u_ult.get("side", 0)) == 1:
				u_ult["hp"] = float(u_ult.get("maxHp", 100.0)) * 0.68
		controller.last_event_id = int((sim.events.back() as Dictionary).get("id", 0)) if not sim.events.is_empty() else 0
		controller.sync_views(1.0)
		if camera_rig != null:
			camera_rig.reset_view()
		return

	if scen == "battle-perf":
		var tick_limit: int = 0
		while sim.units.size() < 32 and tick_limit < 800:
			sim.step()
			tick_limit += 1
			if sim.tick % 20 == 0:
				sim.mana[0] = 10.0
				sim.mana[1] = 10.0
				var lane0: int = (sim.tick / 20) % 3
				for c_var: Variant in sim.hands[0]:
					var cid0: String = str((c_var as Dictionary).get("id", ""))
					var uid0: int = int((c_var as Dictionary).get("uid", -1))
					if not DrawDeck.is_spell_id(cid0):
						sim.cooldowns[0].clear()
						sim.play(0, cid0, lane0, -10.5, uid0)
						break
				for c_var1: Variant in sim.hands[1]:
					var cid1: String = str((c_var1 as Dictionary).get("id", ""))
					var uid1: int = int((c_var1 as Dictionary).get("uid", -1))
					if not DrawDeck.is_spell_id(cid1):
						sim.cooldowns[1].clear()
						sim.play(1, cid1, (lane0 + 1) % 3, 10.5, uid1)
						break
		controller.sync_views(1.0)
		return

	# "battle" & "battle-spell": 700 ticks deterministic golden script
	for _t: int in range(700):
		if sim.phase != "playing":
			break
		sim.step()
		controller.track_tick_telemetry()
		if sim.tick % 35 == 0:
			var lane: int = (sim.tick / 35) % 3
			var played: bool = false
			for c_var: Variant in sim.hands[0]:
				var c: Dictionary = c_var as Dictionary
				var cid: String = str(c.get("id", ""))
				var cuid: int = int(c.get("uid", -1))
				if not DrawDeck.is_spell_id(cid) and sim.can_play(0, cid, lane, -10.5, cuid) == "":
					sim.play(0, cid, lane, -10.5, cuid)
					played = true
					break
			if not played:
				for c_var: Variant in sim.hands[0]:
					var c: Dictionary = c_var as Dictionary
					var cid: String = str(c.get("id", ""))
					var cuid: int = int(c.get("uid", -1))
					if DrawDeck.is_spell_id(cid) and sim.can_cast(0, cid, lane, 2.0, cuid) == "":
						sim.cast(0, cid, lane, 2.0, cuid)
						break
	controller.last_event_id = int((sim.events.back() as Dictionary).get("id", 0)) if not sim.events.is_empty() else 0
	controller.sync_views(1.0)


func _trigger_qa_spell_preview() -> void:
	if controller.sim == null:
		return
	var hand: Array = controller.sim.hands[0]
	var sp_idx: int = -1
	for i: int in range(hand.size()):
		var cid: String = str((hand[i] as Dictionary).get("id", ""))
		if DrawDeck.is_spell_id(cid):
			sp_idx = i
			break
	if sp_idx >= 0:
		controller.sim.mana[0] = 10.0
		card_drag.debug_preview(sp_idx, Vector3(3.0, 0.0, LaneSpace.LANES[1]))
	elif not hand.is_empty():
		controller.sim.mana[0] = 10.0
		card_drag.debug_preview(0, Vector3(-9.0, 0.0, 0.0))


func _trigger_qa_spell_preview_v15() -> void:
	if controller.sim == null:
		return
	var board: Dictionary = controller.sim.gameplay.get("board", LaneSpace.DEFAULT_SPACE) as Dictionary
	var tower_x: float = float(board.get("towerX", 9.0))
	var lt_uid: int = _ensure_qa_hand_spell("lightning", 9901)
	var target_world: Vector3 = Vector3(tower_x - 0.6, 0.0, LaneSpace.LANES[1])
	_apply_qa_spell_preview_at(lt_uid, target_world)


func _trigger_qa_heal_preview_v15() -> void:
	if controller.sim == null:
		return
	var heal_uid: int = _ensure_qa_hand_spell("heal", 9902)
	var target_world: Vector3 = Vector3(-2.2, 0.0, LaneSpace.LANES[1])
	_apply_qa_spell_preview_at(heal_uid, target_world)


func _ensure_qa_hand_spell(spell_id: String, fallback_uid: int) -> int:
	if controller.sim == null:
		return fallback_uid
	if controller.sim.spell_decks.size() > 0:
		var sp_deck: Array = controller.sim.spell_decks[0] as Array
		if not sp_deck.has(spell_id):
			sp_deck.append(spell_id)
	for c_var: Variant in controller.sim.hands[0]:
		var c: Dictionary = c_var as Dictionary
		if str(c.get("id", "")) == spell_id:
			return int(c.get("uid", fallback_uid))
	(controller.sim.hands[0] as Array).append({ "id": spell_id, "uid": fallback_uid })
	return fallback_uid


func _apply_qa_spell_preview_at(uid: int, target_world: Vector3) -> void:
	var res: Dictionary = controller.preview_card(uid, target_world)
	if arena != null:
		arena.show_spell_preview(
			target_world,
			float(res.get("radius", 2.5)),
			res.get("color", Color("#38BDF8")) as Color,
			bool(res.get("valid", false)),
			res.get("targets", []) as Array,
			str(res.get("spell_id", "")),
		)
	if hud != null and hud.has_method("qa_show_spell_preview_summary") and camera_rig != null and camera_rig.cam != null:
		hud.call("qa_show_spell_preview_summary", res, camera_rig.cam.unproject_position(target_world + Vector3(0.0, 3.1, 0.0)))


func _trigger_qa_hero_drag_preview() -> void:
	if controller.sim == null:
		return
	controller.sim.mana[0] = 10.0
	controller.sim.cooldowns[0].clear()
	var hand: Array = controller.sim.hands[0]
	var best_idx: int = -1
	var target_lane: int = 1
	var target_x: float = -8.6
	# Prefer a hero card in hand that matches an active allied unit on the board to showcase TFT Star-Merge Tether!
	for i: int in range(hand.size()):
		var cid: String = str((hand[i] as Dictionary).get("id", ""))
		if DrawDeck.is_spell_id(cid):
			continue
		if best_idx < 0:
			best_idx = i
		for u: Dictionary in controller.sim.units:
			if int(u.get("side", -1)) == 0 and str(u.get("heroId", "")) == cid and int(u.get("star", 1)) < 3:
				best_idx = i
				target_lane = clampi(int(u.get("lane", 1)), 0, 2)
				target_x = clampf(float(u.get("x", -8.0)) - 2.2, -12.8, -6.2)
				break
	if best_idx >= 0:
		card_drag.debug_preview(best_idx, Vector3(target_x, 0.0, LaneSpace.LANES[target_lane]))


func _trigger_qa_vfx_showcase() -> void:
	# Deterministically fire 10 frames before QA capture so portraits are ready and all 5 3D shaders are at peak mid-explosion
	var lead_frames: int = maxi(2, (QA.wait_frames if QA != null else 24) - 12)
	_fire_qa_vfx_after_frames(lead_frames)


func _fire_qa_vfx_after_frames(frames: int) -> void:
	for _i: int in range(frames):
		if not is_inside_tree():
			return
		await get_tree().process_frame
	if not is_inside_tree() or vfx == null:
		return
	vfx.hero_skill_vfx("solan", Vector3(-4.5, 0.0, LaneSpace.LANES[0]), Vector3(-1.5, 0.0, LaneSpace.LANES[0]), 0, "Nhật Trảm")
	vfx.hero_skill_vfx("ezran", Vector3(-5.5, 0.0, LaneSpace.LANES[1]), Vector3(3.2, 0.0, LaneSpace.LANES[1]), 0, "Tinh Tiễn")
	vfx.hero_skill_vfx("vesper", Vector3(0.5, 0.0, LaneSpace.LANES[1]), Vector3(3.2, 0.0, LaneSpace.LANES[1]), 0, "Hố Sao")
	vfx.hero_skill_vfx("kael", Vector3(-6.0, 0.0, LaneSpace.LANES[2]), Vector3(-4.0, 0.0, LaneSpace.LANES[2]), 0, "Băng Giáp")
	vfx.vanguard_flurry(Vector3(-3.0, 0.0, LaneSpace.LANES[0]), 1.0, "nyx", Color("#E879F9"), 1.65)
	if arena != null and arena.tower_views.has("0-0"):
		var tv0: StructureView = arena.tower_views["0-0"] as StructureView
		tv0.play_fire_pulse()
		vfx.tower_cannon_shot(tv0.turret_muzzle_world_pos(), Vector3(1.2, 0.0, LaneSpace.LANES[0]), 0)


func _setup_qa_campaign_showcase(scen: String) -> void:
	var tick_count: int = 120
	var target_ratio: float = 0.45
	if Session != null:
		Session.qa_seed_campaign_progress()
		if scen == "battle-nightmare":
			Session.start_campaign_stage(4, "nightmare")
			tick_count = 120
			target_ratio = 0.45
		elif scen == "battle-daily":
			var dc: Dictionary = Session.get_daily_challenge()
			Session.start_campaign_stage(int(dc.get("stage", 0)), "daily")
			tick_count = 90
			target_ratio = 0.48
		elif scen == "battle-boss-vfx":
			var camp_prog: Dictionary = Session.campaign_progress()
			camp_prog["unlocked"] = 10
			Session.start_campaign_stage(9, "normal")
			tick_count = 100
			target_ratio = 0.48
		else:
			Session.start_campaign_stage(4, "normal")

	controller.start_match()
	var sim_b: BattleSim = controller.sim
	for _bt: int in range(tick_count):
		if sim_b.phase != "playing":
			break
		sim_b.step()
		controller.track_tick_telemetry()
		controller._consume_events()
		controller._process_campaign_tick()

	var boss_x: float = 5.5
	var boss_max_hp: float = float(controller.campaign_info.get("maxHp", 1000.0))
	for u_b: Dictionary in sim_b.units:
		if bool(u_b.get("boss", false)):
			boss_x = float(u_b.get("x", 5.5))
			boss_max_hp = maxf(1.0, float(u_b.get("maxHp", boss_max_hp)))
			break
	controller.sandbox_spawn_hero(0, "solan", 2, 1, clampf(boss_x - 2.1, -12.0, 12.0))
	controller.sandbox_spawn_hero(0, "seren", 2, 1, clampf(boss_x - 3.3, -12.0, 12.0))
	controller.sandbox_spawn_hero(0, "ezran", 2, 1, clampf(boss_x - 5.0, -12.0, 12.0))
	for u_b2: Dictionary in sim_b.units:
		if bool(u_b2.get("boss", false)):
			u_b2["hp"] = boss_max_hp * target_ratio
			break
	controller._process_campaign_tick()
	controller.sync_views(1.0)


func _setup_qa_v14_showcase(scen: String) -> void:
	var p_deck: Array = GameData.default_arena_deck.duplicate()
	var e_deck: Array = GameData.enemy_arena_deck.duplicate()
	controller.start_match(p_deck, e_deck, 2026, "normal")
	var sim: BattleSim = controller.sim
	if sim == null:
		return

	if scen != "battle-x2":
		sim.ai_enabled = false

	if scen == "battle-spells":
		for _st: int in range(60):
			if sim.phase != "playing":
				break
			sim.step()
			controller.track_tick_telemetry()
			controller._consume_events()
			controller._sync_spell_zones()
		# Enemy targets across all 3 lanes including lane-1 tower vicinity (x=9.0)
		controller.sandbox_spawn_hero(1, "solan", 2, 0, 2.3)
		controller.sandbox_spawn_hero(1, "lyra", 2, 0, 3.2)
		controller.sandbox_spawn_hero(1, "brann", 2, 1, 8.2)
		controller.sandbox_spawn_hero(1, "kael", 2, 1, 8.9)
		controller.sandbox_spawn_hero(1, "kael", 2, 2, 1.9)
		controller.sandbox_spawn_hero(1, "seren", 2, 2, 2.8)
		# Ally frontliners
		controller.sandbox_spawn_hero(0, "solan", 2, 0, 0.0)
		controller.sandbox_spawn_hero(0, "bjorn", 2, 1, 5.4)
		controller.sandbox_spawn_hero(0, "ezran", 2, 2, -1.6)
		for u_sp0: Dictionary in sim.units:
			u_sp0["skillCd"] = 99.0
		# Cast Fire (lane 0), Lightning (lane 1 overlapping enemy tower at x=9.0), Ice (lane 2)
		controller.sandbox_cast_spell(0, "fire", 0, 2.2)
		controller.sandbox_cast_spell(0, "lightning", 1, 8.0)
		controller.sandbox_cast_spell(0, "ice", 2, 2.0)
		# Step 15 ticks (0.75s): past ice (0.40s), lightning (0.65s), and fire activation (0.70s)
		for _sp_t: int in range(15):
			if sim.phase != "playing":
				break
			sim.step()
			controller.track_tick_telemetry()
			controller._consume_events()
			controller._sync_spell_zones()
		battle_paused = true
		controller.sync_views(1.0)
	elif scen == "battle-spells-support":
		for _st2: int in range(40):
			if sim.phase != "playing":
				break
			sim.step()
			controller.track_tick_telemetry()
			controller._consume_events()
			controller._sync_spell_zones()
		# Lane 0: allied frontline cluster for Shield Bastion (x = -2.4)
		controller.sandbox_spawn_hero(0, "solan", 3, 0, -2.1)
		controller.sandbox_spawn_hero(0, "kael", 3, 0, -3.1)
		controller.sandbox_spawn_hero(1, "vesper", 2, 0, 2.4)
		# Lane 2: wounded allies for Heal Sanctuary (x = -2.0)
		var h1: int = controller.sandbox_spawn_hero(0, "brann", 3, 2, -1.6)
		var h2: int = controller.sandbox_spawn_hero(0, "seren", 3, 2, -2.8)
		var h3: int = controller.sandbox_spawn_hero(0, "mira", 2, 2, -2.2)
		controller.sandbox_spawn_hero(1, "nyx", 2, 2, 2.8)
		for u_s: Dictionary in sim.units:
			u_s["skillCd"] = 99.0
			var uid_s: int = int(u_s.get("id", -1))
			if uid_s == h1 or uid_s == h2 or uid_s == h3:
				u_s["hp"] = float(u_s.get("maxHp", 100.0)) * 0.48
		controller.sandbox_cast_spell(0, "shield", 0, -2.4)
		controller.sandbox_cast_spell(0, "heal", 2, -2.0)
		# Step 7 ticks (0.35s): past shield (0.25s) and heal (0.30s)
		for _sp_t2: int in range(7):
			if sim.phase != "playing":
				break
			sim.step()
			controller.track_tick_telemetry()
			controller._consume_events()
			controller._sync_spell_zones()
		battle_paused = true
		controller.sync_views(1.0)
	elif scen == "battle-spells-tactical":
		for _st_t: int in range(40):
			if sim.phase != "playing":
				break
			sim.step()
			controller.track_tick_telemetry()
			controller._consume_events()
			controller._sync_spell_zones()
		# Lane 0 (wind): emerald tornado; Lane 1 (haste): 3 speed-gate arches; Lane 2 (weaken): abyssal totem & chains
		controller.sandbox_spawn_hero(0, "solan", 2, 0, -1.8)
		controller.sandbox_spawn_hero(1, "nyx", 2, 0, 1.8)
		controller.sandbox_spawn_hero(1, "lyra", 2, 0, 2.8)
		controller.sandbox_spawn_hero(0, "ezran", 2, 1, -3.6)
		controller.sandbox_spawn_hero(0, "kira", 2, 1, -2.5)
		controller.sandbox_spawn_hero(1, "brann", 2, 1, 3.2)
		controller.sandbox_spawn_hero(0, "kael", 2, 2, -1.6)
		controller.sandbox_spawn_hero(1, "brann", 2, 2, 2.4)
		controller.sandbox_spawn_hero(1, "vesper", 2, 2, 3.4)
		for u_tac: Dictionary in sim.units:
			u_tac["skillCd"] = 99.0
		# Cast weaken first (0.40s warning), step 3 ticks (0.15s), then cast wind & haste (0.25s warning)
		# and step 6 ticks (0.30s) so all 3 spells activate right around peak impact!
		controller.sandbox_cast_spell(0, "weaken", 2, 2.4)
		for _sp_w: int in range(3):
			if sim.phase != "playing":
				break
			sim.step()
			controller.track_tick_telemetry()
			controller._consume_events()
			controller._sync_spell_zones()
		controller.sandbox_cast_spell(0, "wind", 0, 1.6)
		controller.sandbox_cast_spell(0, "haste", 1, -2.6)
		for _sp_t5: int in range(6):
			if sim.phase != "playing":
				break
			sim.step()
			controller.track_tick_telemetry()
			controller._consume_events()
			controller._sync_spell_zones()
		battle_paused = true
		controller.sync_views(1.0)
	elif scen == "battle-spell-preview":
		for _st3: int in range(40):
			if sim.phase != "playing":
				break
			sim.step()
			controller.track_tick_telemetry()
			controller._consume_events()
			controller._sync_spell_zones()
		var nyx_uid: int = controller.sandbox_spawn_hero(1, "nyx", 1, 1, 6.8)
		var brann_uid: int = controller.sandbox_spawn_hero(1, "brann", 2, 1, 8.0)
		controller.sandbox_spawn_hero(0, "solan", 2, 0, -2.0)
		for u_sp: Dictionary in sim.units:
			var uid_sp: int = int(u_sp.get("id", -1))
			if uid_sp == nyx_uid:
				u_sp["hp"] = 180.0
			elif uid_sp == brann_uid:
				u_sp["hp"] = 500.0
		_ensure_qa_hand_spell("lightning", 9901)
		sim.mana[0] = 10.0
		sim.cooldowns[0].clear()
		battle_paused = true
		controller.sync_views(1.0)
	elif scen == "battle-heal-preview":
		for _st4: int in range(40):
			if sim.phase != "playing":
				break
			sim.step()
			controller.track_tick_telemetry()
			controller._consume_events()
			controller._sync_spell_zones()
		var s_uid: int = controller.sandbox_spawn_hero(0, "solan", 3, 1, -2.2)
		var r_uid: int = controller.sandbox_spawn_hero(0, "seren", 3, 1, -3.7)
		var b_uid: int = controller.sandbox_spawn_hero(0, "brann", 3, 1, -0.7)
		controller.sandbox_spawn_hero(1, "nyx", 2, 1, 2.5)
		controller.sandbox_spawn_hero(1, "vesper", 2, 0, 3.2)
		for u_hp: Dictionary in sim.units:
			var uid_hp: int = int(u_hp.get("id", -1))
			if uid_hp == s_uid or uid_hp == r_uid or uid_hp == b_uid:
				u_hp["hp"] = float(u_hp.get("maxHp", 100.0)) * 0.55
		_ensure_qa_hand_spell("heal", 9902)
		sim.mana[0] = 10.0
		sim.cooldowns[0].clear()
		battle_paused = true
		controller.sync_views(1.0)
	elif scen == "battle-x2":
		# Deterministically advance to t >= 125.0s (2520 ticks) while keeping cores alive
		for _xt: int in range(2520):
			if sim.cores[0] < 950.0:
				sim.cores[0] = 1150.0
			if sim.cores[1] < 950.0:
				sim.cores[1] = 1050.0
			if sim.phase != "playing":
				break
			sim.step()
			controller.track_tick_telemetry()
		controller.last_event_id = int((sim.events.back() as Dictionary).get("id", 0)) if not sim.events.is_empty() else 0
		var ally_cnt: int = 0
		for u_x2: Dictionary in sim.units:
			if int(u_x2.get("side", 1)) == 0:
				ally_cnt += 1
		if ally_cnt < 2:
			controller.sandbox_spawn_hero(0, "solan", 2, 1, -8.5)
			controller.sandbox_spawn_hero(0, "ezran", 2, 0, -9.2)
		if sim.units.size() < 6:
			controller.sandbox_spawn_hero(1, "brann", 2, 1, 1.8)
			controller.sandbox_spawn_hero(1, "nyx", 2, 2, 2.2)
		controller.sync_views(1.0)


func _trigger_qa_ult_showcase() -> void:
	var lead_frames: int = maxi(2, (QA.wait_frames if QA != null else 45) - 8)
	_fire_qa_ult_after_frames(lead_frames)


func _fire_qa_ult_after_frames(frames: int) -> void:
	for _i: int in range(frames):
		if not is_inside_tree():
			return
		await get_tree().process_frame
	if not is_inside_tree() or vfx == null:
		return
	var solan_pos: Vector3 = Vector3(-1.8, 0.0, LaneSpace.LANES[1])
	for uv_var: Variant in controller.unit_views.values():
		var uv: UnitView = uv_var as UnitView
		if uv != null and is_instance_valid(uv) and uv.hero_id == "solan" and uv.star >= 3 and uv.side == 0:
			solan_pos = uv.position
			uv._play_ultimate_motion()
			if uv.hp_bar != null:
				uv.hp_bar.set_skill_ratio(0.98)
			if uv.model != null:
				uv.model.play_state("cast")
				uv.model.flash_rim(Color("#FACC15"), 0.24)
			break
	var imp_pos: Vector3 = solan_pos + Vector3(2.5, 0.0, 0.0)
	vfx.hero_skill_vfx("solan", solan_pos, imp_pos, 0, "Nhật Trảm")
	vfx.damage_number(imp_pos + Vector3(-0.35, 0.15, 0.72), 285, "crit")
	vfx.damage_number(imp_pos + Vector3(1.15, 0.10, -0.58), 192, "crit")
	if camera_rig != null:
		camera_rig.punch_in(solan_pos.lerp(imp_pos, 0.40), 0.94, 0.35)


func _record_perf_frame() -> void:
	var now: int = Time.get_ticks_usec()
	if _perf_last_usec > 0:
		_perf_samples.append(float(now - _perf_last_usec) / 1000.0)
	_perf_last_usec = now
	if _perf_samples.size() >= 180:
		_perf_reported = true
		var sorted: Array[float] = []
		var total_ms: float = 0.0
		for v: float in _perf_samples:
			sorted.append(v)
			total_ms += v
		sorted.sort()
		var avg_ms: float = total_ms / float(sorted.size())
		var fps_avg: float = 1000.0 / maxf(0.01, avg_ms)
		var p95: float = sorted[int(float(sorted.size()) * 0.95)]
		var draw_calls: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var prims: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		print("PERF units=%d fps_avg=%.1f frame_ms_p95=%.2f draw_calls=%d primitives=%d" % [
			controller.sim.units.size(), fps_avg, p95, draw_calls, prims
		])

