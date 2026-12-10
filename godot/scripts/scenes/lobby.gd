extends Node3D
## 100% UI-baseline (Castle Crush) 3-Column Mobile Fantasy Lobby + 3D Hero Crest Pedestal,
## Stone Chest Rack, Store/Chest/Clan/News Overlays, and Golden Trapezoid Dock.

const STONE_DIFF := "res://assets/textures/arena/arena-stone-diffuse.webp"
const STONE_NORM := "res://assets/textures/arena/arena-stone-normal.webp"
const STONE_ROUGH := "res://assets/textures/arena/arena-stone-roughness.webp"
const WALL_DIFF := "res://assets/textures/arena/arena-wall-diffuse.webp"
const BANNER_BLUE := "res://assets/textures/arena/arena-banner-blue.webp"
const BANNER_RED := "res://assets/textures/arena/arena-banner-red.webp"
const HDRI_PATH := "res://assets/hdri/sky_1k.hdr"
const GOD_RAY_SHADER_PATH := "res://assets/shaders/env/god_ray.gdshader"
const STAINED_GLASS_SHADER_PATH := "res://assets/shaders/env/stained_glass.gdshader"
const CRYSTAL_CORE_SHADER_PATH := "res://assets/shaders/vfx/crystal_core.gdshader"
const CHEST_SLOT_TIERS: Array[String] = ["silver", "gold", "magic"]
const CHEST_RESET_SECS: Array[int] = [7200, 10800, 14400]

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var sun: DirectionalLight3D = $Sun
@onready var cam: Camera3D = $Camera3D
@onready var stage: Node3D = $Stage
@onready var root_ui: Control = $UILayer/RootUI

var btn_draft: Button
var btn_quick: Button
var btn_deck: Button
var btn_settings: Button

var _header: CcHeaderBar
var _rank_lbl: Label
var _vic_chest_btn: CcBevelButton
var _ready_chest_btn: CcBevelButton
var _quests_btn: CcBevelButton
var _campaign_btn: CcBevelButton
var _dock_event_btn: CcBevelButton
var _clan_tab: CcBevelButton = null
var _event_tab: CcBevelButton
var _lobby_hub_container: Control = null
var _cols_hb: HBoxContainer = null
var _chest_rack: PanelContainer = null
var _right_vb: VBoxContainer = null
var _rank_btn: Button = null
var _pvp_btn: CcBevelButton = null
var _sandbox_btn: CcBevelButton = null
var _dock_wrap: Control = null
var _dock_btns: Array[CcBevelButton] = []
var _active_modal_panel: PanelContainer = null
var _quests_active_tab: String = "daily"
var _store_deal_cards: Array[CardView] = []
var _store_pack_cards: Array[CardView] = []
var _store_plaque: CcBevelButton
var _store_deals_rib: CcRibbonHeader = null
var _open_chest_visual: Control = null
var _chest_halo_visuals: Array[Control] = []
var _crest_rune_ring: Node3D = null
var _monument_3d: Node3D = null
var _chest_rig_3d: Node3D = null
var _chest_3d_ceremony_active: bool = false
var _chest_3d_slot_idx: int = -1
var _modal_layer: Control
var _fx_overlay: Control
var _card_tooltip: CardTooltip = null
var _showcase_models: Array[HeroModel] = []
var _showcase_ids: Array[String] = []
var _showcase_base_yaws: Array[float] = []
var _torch_lights: Array[OmniLight3D] = []
var _rim_light: DirectionalLight3D = null
var _torch_base_energy: float = 2.2
var _last_quality: String = ""
var _time_acc: float = 0.0
var _pedestal_yaw: float = 0.0
var _pedestal_target_yaw: float = 0.0
var _stage_dragging: bool = false
var _stage_drag_last: Vector2 = Vector2.ZERO
var _stage_drag_dist: float = 0.0
var _idle_pose_timer: float = 0.0
var _chest_slot_btns: Array[CcBevelButton] = []
var _chest_tick_acc: float = 0.0
var _timed_chest_modal_lbl: Label = null
var _timed_chest_modal_slot: int = -1
var _timed_chest_speedup_btn: CcBevelButton = null


func _ready() -> void:
	if QA != null and QA.active and Session != null:
		Session.qa_seed_campaign_progress()
	_setup_env()
	_build_3d_stage()
	_build_ui()
	_refresh_data()
	if AudioBus != null:
		AudioBus.play_bgm("lobby")
	if Session != null:
		_last_quality = str(Session.get_settings().get("quality", "high"))
		if not Session.deck_changed.is_connected(_refresh_data):
			Session.deck_changed.connect(_refresh_data)
		if not Session.settings_changed.is_connected(_on_settings_changed):
			Session.settings_changed.connect(_on_settings_changed)
		if not Session.stats_changed.is_connected(_refresh_data):
			Session.stats_changed.connect(_refresh_data)
	if GameData != null and not GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.connect(_on_content_reloaded)

	if QA != null and QA.active:
		if QA.scenario == "settings":
			call_deferred("_open_settings")
		elif QA.scenario == "chest" or QA.scenario == "chest-summary" or QA.scenario == "chest-flip-mid":
			call_deferred("_open_chest_reward", -1)
		elif QA.scenario == "store" or QA.scenario == "store-flip-mid":
			call_deferred("_open_store_modal")
		elif QA.scenario == "clan":
			call_deferred("_open_clan_drawer")
		elif QA.scenario == "event":
			call_deferred("_open_event_drawer")
		elif QA.scenario == "codex":
			call_deferred("_open_codex_modal")
		elif QA.scenario == "ranking":
			call_deferred("_open_ranking_modal")
		elif QA.scenario == "pvp":
			call_deferred("_open_pvp_modal")
		elif QA.scenario == "history":
			call_deferred("_open_news_modal")
		elif QA.scenario == "quests":
			call_deferred("_open_quests_modal")


func _process(delta: float) -> void:
	_time_acc += delta
	if cam != null:
		var sway_x: float = sin(_time_acc * TAU / 10.0) * 0.28
		if _chest_rig_3d != null and is_instance_valid(_chest_rig_3d) and _chest_rig_3d.visible:
			sway_x *= 0.22
		cam.look_at_from_position(Vector3(sway_x, 2.95, 7.8), Vector3(0.0, 1.15, 0.0), Vector3.UP)
	_pedestal_yaw = lerpf(_pedestal_yaw, _pedestal_target_yaw, minf(1.0, delta * 14.0))
	for m_i: int in range(_showcase_models.size()):
		var hm: HeroModel = _showcase_models[m_i]
		if is_instance_valid(hm) and hm.has_node("FacingPivot"):
			var base_y: float = _showcase_base_yaws[m_i] if m_i < _showcase_base_yaws.size() else 0.0
			(hm.get_node("FacingPivot") as Node3D).rotation.y = base_y + _pedestal_yaw
	for i: int in range(_torch_lights.size()):
		var tl: OmniLight3D = _torch_lights[i]
		if is_instance_valid(tl):
			tl.light_energy = _torch_base_energy + sin(_time_acc * 9.5 + float(i) * 2.1) * 0.28 + sin(_time_acc * 17.0) * 0.10
	if _crest_rune_ring != null and is_instance_valid(_crest_rune_ring):
		_crest_rune_ring.rotation.z += delta * 0.55
	if btn_quick != null and not btn_quick.button_pressed:
		var pulse: float = 1.0 + sin(_time_acc * 3.4) * 0.022
		btn_quick.scale = Vector2(pulse, pulse)
	if _open_chest_visual != null and is_instance_valid(_open_chest_visual):
		_open_chest_visual.queue_redraw()
	for h_ctrl: Control in _chest_halo_visuals:
		if h_ctrl != null and is_instance_valid(h_ctrl):
			h_ctrl.queue_redraw()

	if QA == null or not QA.active:
		if not _showcase_models.is_empty():
			_idle_pose_timer += delta
			if _idle_pose_timer >= 6.0:
				_idle_pose_timer = 0.0
				_trigger_showcase_idle_pose(randi() % _showcase_models.size())
		_chest_tick_acc += delta
		if _chest_tick_acc >= 1.0:
			_chest_tick_acc -= 1.0
			_tick_chest_timers()


func _exit_tree() -> void:
	if Session != null:
		if Session.deck_changed.is_connected(_refresh_data):
			Session.deck_changed.disconnect(_refresh_data)
		if Session.settings_changed.is_connected(_on_settings_changed):
			Session.settings_changed.disconnect(_on_settings_changed)
		if Session.stats_changed.is_connected(_refresh_data):
			Session.stats_changed.disconnect(_refresh_data)
	if GameData != null and GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.disconnect(_on_content_reloaded)
	var vp: Viewport = get_viewport()
	if vp != null and vp.size_changed.is_connected(_apply_hub_responsive_layout):
		vp.size_changed.disconnect(_apply_hub_responsive_layout)
	HeroModel.clear_cached_shaders()
	if Session != null and (QA == null or not QA.active):
		Session.save_to_disk()


static func _gameplay_cfg() -> Dictionary:
	if GameData == null:
		return {}
	if GameData.has_method("gameplay"):
		var gp_m: Variant = GameData.call("gameplay")
		if gp_m is Dictionary:
			return gp_m as Dictionary
	var gp_v: Variant = GameData.content.get("gameplay", null)
	return (gp_v as Dictionary) if gp_v is Dictionary else {}


func _pres_env_cfg() -> Dictionary:
	if GameData == null:
		return {}
	return GameData.presentation().get("environment", {}) as Dictionary


func _is_low_quality() -> bool:
	return Session != null and str(Session.get_settings().get("quality", "high")) == "low"


func _on_settings_changed() -> void:
	_setup_env()
	var cur_q: String = str(Session.get_settings().get("quality", "high")) if Session != null else "high"
	if cur_q != _last_quality:
		_last_quality = cur_q
		_build_3d_stage()
	_refresh_data()


func _setup_env() -> void:
	var env_cfg: Dictionary = _pres_env_cfg()
	var low_q: bool = _is_low_quality()
	if world_env != null and world_env.environment != null:
		var env: Environment = world_env.environment
		if env.sky == null:
			env.sky = Sky.new()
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
		# Moody dark gothic castle midnight backdrop with HDRI IBL metallic reflections
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(str(env_cfg.get("sanctumBgColor", "#120E1D")))
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
		env.ambient_light_color = Color(str(env_cfg.get("ambientColor", "#8B7EC8")))
		env.ambient_light_energy = float(env_cfg.get("ambientEnergy", 0.85))
		env.tonemap_mode = Environment.TONE_MAPPER_AGX
		env.glow_enabled = bool(env_cfg.get("glowEnabled", true)) and not low_q
		env.glow_intensity = float(env_cfg.get("glowIntensity", 0.42))
		env.glow_bloom = float(env_cfg.get("glowBloom", 0.16))
		env.glow_hdr_threshold = float(env_cfg.get("glowHdrThreshold", 0.88))
	if sun != null:
		sun.light_color = Color(str(env_cfg.get("sunColor", "#FFE8C2")))
		sun.light_energy = float(env_cfg.get("sunEnergy", 1.45))
		sun.shadow_enabled = not low_q
	if _rim_light == null:
		_rim_light = get_node_or_null("SanctumRimLight") as DirectionalLight3D
	if _rim_light == null:
		_rim_light = DirectionalLight3D.new()
		_rim_light.name = "SanctumRimLight"
		_rim_light.shadow_enabled = false
		add_child(_rim_light)
	_rim_light.light_color = Color(str(env_cfg.get("rimColor", "#60A5FA")))
	_rim_light.light_energy = float(env_cfg.get("sanctumRimEnergy", 0.68))
	_rim_light.rotation_degrees = Vector3(-28.0, 155.0, 0.0)
	if cam != null:
		cam.look_at_from_position(Vector3(0.0, 2.95, 7.8), Vector3(0.0, 1.15, 0.0), Vector3.UP)


func _build_3d_stage() -> void:
	for ch: Node in stage.get_children():
		ch.queue_free()
	_torch_lights.clear()
	_crest_rune_ring = null
	_monument_3d = null
	_chest_rig_3d = null
	_showcase_models.clear()
	_showcase_ids.clear()
	_showcase_base_yaws.clear()

	# Dark volcanic stone floor
	var floor_mi: MeshInstance3D = MeshInstance3D.new()
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(28.0, 20.0)
	floor_mi.mesh = pm
	var fmat: StandardMaterial3D = StandardMaterial3D.new()
	if ResourceLoader.exists(STONE_DIFF):
		fmat.albedo_texture = load(STONE_DIFF) as Texture2D
	if ResourceLoader.exists(STONE_ROUGH):
		fmat.roughness_texture = load(STONE_ROUGH) as Texture2D
	if ResourceLoader.exists(STONE_NORM):
		fmat.normal_enabled = true
		fmat.normal_texture = load(STONE_NORM) as Texture2D
	fmat.albedo_color = Color("#3D354B")
	fmat.uv1_scale = Vector3(6.0, 4.0, 1.0)
	floor_mi.material_override = fmat
	stage.add_child(floor_mi)

	var env_cfg: Dictionary = _pres_env_cfg()
	var low_q: bool = _is_low_quality()
	var window_glow: float = float(env_cfg.get("sanctumWindowGlow", 1.35))
	var god_ray_intensity: float = float(env_cfg.get("sanctumGodRayIntensity", 1.0))
	var carpet_col: Color = Color(str(env_cfg.get("sanctumCarpetColor", "#6D1D3A")))

	# Gothic PBR Stone Pillars, Masonry Back Wall, Dado Plinth, Bronze Collars & Heraldic Banners
	var pillar_tint: Color = Color(str(env_cfg.get("sanctumPillarTint", "#6E5D88")))
	var pillar_mat: StandardMaterial3D = StandardMaterial3D.new()
	if ResourceLoader.exists(WALL_DIFF):
		pillar_mat.albedo_texture = load(WALL_DIFF) as Texture2D
	if ResourceLoader.exists(STONE_NORM):
		pillar_mat.normal_enabled = true
		pillar_mat.normal_texture = load(STONE_NORM) as Texture2D
	if ResourceLoader.exists(STONE_ROUGH):
		pillar_mat.roughness_texture = load(STONE_ROUGH) as Texture2D
	pillar_mat.albedo_color = pillar_tint
	pillar_mat.roughness = 0.84
	pillar_mat.uv1_scale = Vector3(2.0, 3.0, 1.0)

	var back_wall_mat: StandardMaterial3D = StandardMaterial3D.new()
	if ResourceLoader.exists(WALL_DIFF):
		back_wall_mat.albedo_texture = load(WALL_DIFF) as Texture2D
	if ResourceLoader.exists(STONE_NORM):
		back_wall_mat.normal_enabled = true
		back_wall_mat.normal_texture = load(STONE_NORM) as Texture2D
	if ResourceLoader.exists(STONE_ROUGH):
		back_wall_mat.roughness_texture = load(STONE_ROUGH) as Texture2D
	back_wall_mat.albedo_color = pillar_tint.darkened(0.42)
	back_wall_mat.roughness = 0.90
	back_wall_mat.uv1_scale = Vector3(8.0, 2.6, 1.0)

	var bronze_mat: StandardMaterial3D = StandardMaterial3D.new()
	bronze_mat.albedo_color = Color("#B47B38")
	bronze_mat.metallic = 0.78
	bronze_mat.roughness = 0.32

	var sil_mat: StandardMaterial3D = StandardMaterial3D.new()
	sil_mat.albedo_color = Color("#241C38")
	sil_mat.roughness = 0.88

	var banner_mat: StandardMaterial3D = StandardMaterial3D.new()
	if ResourceLoader.exists(BANNER_BLUE):
		banner_mat.albedo_texture = load(BANNER_BLUE) as Texture2D
	else:
		banner_mat.albedo_color = Color("#2563EB")
	banner_mat.roughness = 0.78
	banner_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var spandrel_mat: StandardMaterial3D = StandardMaterial3D.new()
	if ResourceLoader.exists(WALL_DIFF):
		spandrel_mat.albedo_texture = load(WALL_DIFF) as Texture2D
	if ResourceLoader.exists(STONE_NORM):
		spandrel_mat.normal_enabled = true
		spandrel_mat.normal_texture = load(STONE_NORM) as Texture2D
	if ResourceLoader.exists(STONE_ROUGH):
		spandrel_mat.roughness_texture = load(STONE_ROUGH) as Texture2D
	spandrel_mat.albedo_color = pillar_tint.darkened(0.36)
	spandrel_mat.roughness = 0.88
	spandrel_mat.uv1_scale = Vector3(8.0, 1.4, 1.0)

	# Gothic Masonry Back Wall + Recessed Upper Spandrel Frieze + Stone Dado Plinth & Bronze Molding Rail
	var back_wall: MeshInstance3D = MeshInstance3D.new()
	var bwm: BoxMesh = BoxMesh.new()
	bwm.size = Vector3(26.0, 7.2, 0.45)
	back_wall.mesh = bwm
	back_wall.position = Vector3(0.0, 3.2, -6.85)
	back_wall.material_override = back_wall_mat
	stage.add_child(back_wall)

	var spandrel_wall: MeshInstance3D = MeshInstance3D.new()
	var spwm: BoxMesh = BoxMesh.new()
	spwm.size = Vector3(24.0, 3.00, 0.28)
	spandrel_wall.mesh = spwm
	spandrel_wall.position = Vector3(0.0, 4.70, -6.12)
	spandrel_wall.material_override = spandrel_mat
	stage.add_child(spandrel_wall)

	var spandrel_rail: MeshInstance3D = MeshInstance3D.new()
	var sprm: BoxMesh = BoxMesh.new()
	sprm.size = Vector3(24.0, 0.08, 0.22)
	spandrel_rail.mesh = sprm
	spandrel_rail.position = Vector3(0.0, 3.22, -5.98)
	spandrel_rail.material_override = bronze_mat
	stage.add_child(spandrel_rail)

	var dado_plinth: MeshInstance3D = MeshInstance3D.new()
	var dpm: BoxMesh = BoxMesh.new()
	dpm.size = Vector3(26.0, 0.94, 0.16)
	dado_plinth.mesh = dpm
	dado_plinth.position = Vector3(0.0, 0.47, -6.59)
	dado_plinth.material_override = pillar_mat
	stage.add_child(dado_plinth)

	var dado_rail: MeshInstance3D = MeshInstance3D.new()
	var drm: BoxMesh = BoxMesh.new()
	drm.size = Vector3(26.0, 0.10, 0.22)
	dado_rail.mesh = drm
	dado_rail.position = Vector3(0.0, 0.98, -6.56)
	dado_rail.material_override = bronze_mat
	stage.add_child(dado_rail)

	# 5 Perspective-Projected Gothic Arched Stained-Glass Windows on z = -6.56 (0% column/banner/pillar occlusion, finials <= 2.79m)
	var glass_shader: Shader = load(STAINED_GLASS_SHADER_PATH) as Shader if ResourceLoader.exists(STAINED_GLASS_SHADER_PATH) else null
	var win_specs: Array[Dictionary] = [
		{ "pos": Vector3(0.0, 1.83, -6.56), "w": 1.76, "h": 1.64, "pri": Color("#2563EB"), "acc": Color("#F59E0B") },
		{ "pos": Vector3(-4.10, 1.83, -6.56), "w": 1.20, "h": 1.64, "pri": Color("#3B82F6"), "acc": Color("#FBBF24") },
		{ "pos": Vector3(4.10, 1.83, -6.56), "w": 1.20, "h": 1.64, "pri": Color("#3B82F6"), "acc": Color("#FBBF24") },
		{ "pos": Vector3(-7.74, 1.82, -6.56), "w": 1.08, "h": 1.62, "pri": Color("#4F46E5"), "acc": Color("#F59E0B") },
		{ "pos": Vector3(7.74, 1.82, -6.56), "w": 1.08, "h": 1.62, "pri": Color("#4F46E5"), "acc": Color("#F59E0B") },
	]
	for ws: Dictionary in win_specs:
		_build_gothic_stained_window(
			stage,
			ws["pos"] as Vector3,
			float(ws["w"]),
			float(ws["h"]),
			glass_shader,
			ws["pri"] as Color,
			ws["acc"] as Color,
			window_glow,
			pillar_mat,
			bronze_mat,
		)

	# Slimmer Fluted Gothic Columns (r_inner = 0.62 at ±2.22, r_outer = 0.72 at ±5.55) + On-Screen Capitals (y_cap = 2.80m -> y_spring = 2.94m)
	var y_cap_lobby: float = 2.80
	var y_spring_lobby: float = 2.94
	for tx: float in [-5.55, -2.22, 2.22, 5.55]:
		var r: float = 0.62 if absf(tx) < 3.0 else 0.72
		_build_gothic_fluted_column(stage, tx, -5.8, r, y_cap_lobby, pillar_mat, bronze_mat)

		# Narrow royal heraldic banners tucked closely against the shaft so silhouette stays narrower than column
		var banner_z: float = -5.8 + r * 1.12 + 0.025
		var banner_w: float = r * 1.14
		var banner_h: float = 1.52 if absf(tx) < 3.0 else 1.56
		var rod_y: float = y_cap_lobby - 0.28
		var rod: MeshInstance3D = MeshInstance3D.new()
		var rdm: CylinderMesh = CylinderMesh.new()
		rdm.top_radius = 0.036
		rdm.bottom_radius = 0.036
		rdm.height = banner_w + 0.08
		rod.mesh = rdm
		rod.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		rod.position = Vector3(tx, rod_y, banner_z)
		rod.material_override = bronze_mat
		stage.add_child(rod)

		var banner: MeshInstance3D = MeshInstance3D.new()
		var qm: QuadMesh = QuadMesh.new()
		qm.size = Vector2(banner_w, banner_h)
		banner.mesh = qm
		banner.position = Vector3(tx, rod_y - banner_h * 0.5, banner_z)
		banner.material_override = banner_mat
		stage.add_child(banner)

	for outer_tx: float in [-9.15, 9.15]:
		_build_gothic_fluted_column(stage, outer_tx, -5.8, 0.62, y_cap_lobby, pillar_mat, bronze_mat)

	# On-Screen Continuous Pointed Gothic Rib-Vault Arches below CcHeaderBar (y_spring = 2.94m -> y_screen ≈ 92..152px)
	var vault_arches_on: bool = bool(env_cfg.get("sanctumVaultArchesEnabled", true))
	if vault_arches_on:
		var lobby_bays: Array[Array] = [
			[-9.15, -5.55, 0.28],
			[-5.55, -2.22, 0.31],
			[-2.22, 2.22, 0.34],
			[2.22, 5.55, 0.31],
			[5.55, 9.15, 0.28],
		]
		for bay_spec: Array in lobby_bays:
			_build_gothic_rib_vault_arch(
				stage,
				float(bay_spec[0]),
				float(bay_spec[1]),
				y_spring_lobby,
				float(bay_spec[2]),
				-5.8,
				-6.56,
				pillar_mat,
				bronze_mat,
			)

	# 3 Volumetric God-Ray Light Shafts originating from window centers [-4.10, 0.0, 4.10] toward center pedestal without touching banners
	if not low_q and god_ray_intensity > 0.01 and ResourceLoader.exists(GOD_RAY_SHADER_PATH):
		var ray_shader: Shader = load(GOD_RAY_SHADER_PATH) as Shader
		if ray_shader != null:
			var ray_endpoints: Array[Array] = [
				[Vector3(-4.06, 2.30, -5.85), Vector3(-2.88, 0.28, -1.55)],
				[Vector3(0.0, 2.34, -5.85), Vector3(0.0, 0.32, -1.45)],
				[Vector3(4.06, 2.30, -5.85), Vector3(2.88, 0.28, -1.55)],
			]
			for r_idx: int in range(ray_endpoints.size()):
				var p_top: Vector3 = ray_endpoints[r_idx][0] as Vector3
				var p_bot: Vector3 = ray_endpoints[r_idx][1] as Vector3
				var ray_cyl: CylinderMesh = CylinderMesh.new()
				ray_cyl.top_radius = 0.26
				ray_cyl.bottom_radius = 0.60
				ray_cyl.height = p_top.distance_to(p_bot)
				ray_cyl.radial_segments = 24
				ray_cyl.rings = 4
				ray_cyl.cap_top = false
				ray_cyl.cap_bottom = false
				var r_mat: ShaderMaterial = ShaderMaterial.new()
				r_mat.shader = ray_shader
				r_mat.set_shader_parameter("ray_intensity", god_ray_intensity)
				r_mat.set_shader_parameter("phase_offset", float(r_idx) * 1.35)
				var ray_mi: MeshInstance3D = MeshInstance3D.new()
				ray_mi.mesh = ray_cyl
				ray_mi.material_override = r_mat
				ray_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var axis_y: Vector3 = (p_top - p_bot).normalized()
				var axis_x: Vector3 = axis_y.cross(Vector3.FORWARD).normalized()
				if axis_x.length_squared() < 0.01:
					axis_x = Vector3.RIGHT
				var axis_z: Vector3 = axis_x.cross(axis_y).normalized()
				ray_mi.transform = Transform3D(Basis(axis_x, axis_y, axis_z), (p_top + p_bot) * 0.5)
				stage.add_child(ray_mi)

	# Inlaid Royal Carpet Runner & Polished Obsidian + 8-Ray Beveled Gold Sunburst Astrolabe Mosaic
	_build_sanctum_floor_inlay(stage, Vector3(0.0, 0.0, 0.2), 2.35, 3.62, -0.65, 11.70, 2.16, carpet_col)

	# Sculpted 3D Crossed-Greatswords & 3-Layer Beveled Sapphire-Obsidian Royal Relief Shield Monument
	var monument: Node3D = Node3D.new()
	monument.name = "RoyalCrestMonument"
	monument.position = Vector3(0.0, 1.92, -1.85)
	monument.rotation_degrees = Vector3(4.5, 0.0, 0.0)
	monument.scale = Vector3(0.76, 0.76, 0.76)
	monument.visible = not _chest_3d_ceremony_active
	stage.add_child(monument)
	_monument_3d = monument

	var crest_rim_col: Color = Color(str(env_cfg.get("sanctumCrestRimColor", "#F59E0B")))
	var crest_gem_col: Color = Color(str(env_cfg.get("sanctumCrestGemColor", "#38BDF8")))

	var steel_mat: StandardMaterial3D = StandardMaterial3D.new()
	steel_mat.albedo_color = Color("#E2E8F0")
	steel_mat.metallic = 0.94
	steel_mat.roughness = 0.16

	var fuller_mat: StandardMaterial3D = StandardMaterial3D.new()
	fuller_mat.albedo_color = Color("#64748B")
	fuller_mat.metallic = 0.90
	fuller_mat.roughness = 0.30

	var gold_mat: StandardMaterial3D = StandardMaterial3D.new()
	gold_mat.albedo_color = crest_rim_col
	gold_mat.metallic = 0.85
	gold_mat.roughness = 0.22
	gold_mat.emission_enabled = true
	gold_mat.emission = crest_rim_col.darkened(0.32)
	gold_mat.emission_energy_multiplier = 0.28

	# Two crossed 3D Greatswords with ±18° diamond-ridge bevel halves, fuller grooves & tapered pointed tips
	for sw_sign: float in [-1.0, 1.0]:
		var sw_piv: Node3D = Node3D.new()
		sw_piv.rotation_degrees = Vector3(0.0, 0.0, sw_sign * 48.0)
		sw_piv.position = Vector3(0.0, 0.05, -0.14)
		monument.add_child(sw_piv)

		for bevel_s: float in [-1.0, 1.0]:
			var blade_half: MeshInstance3D = MeshInstance3D.new()
			var bh_mesh: BoxMesh = BoxMesh.new()
			bh_mesh.size = Vector3(0.132, 2.68, 0.068)
			blade_half.mesh = bh_mesh
			blade_half.position = Vector3(bevel_s * 0.060, -0.08, 0.0)
			blade_half.rotation_degrees = Vector3(0.0, bevel_s * 18.0, 0.0)
			blade_half.material_override = steel_mat
			sw_piv.add_child(blade_half)

			var tip_half: MeshInstance3D = MeshInstance3D.new()
			var th_mesh: PrismMesh = PrismMesh.new()
			th_mesh.size = Vector3(0.132, 0.68, 0.068)
			tip_half.mesh = th_mesh
			tip_half.position = Vector3(bevel_s * 0.032, -1.76, 0.0)
			tip_half.rotation_degrees = Vector3(0.0, bevel_s * 18.0, 180.0)
			tip_half.material_override = steel_mat
			sw_piv.add_child(tip_half)

		var fuller: MeshInstance3D = MeshInstance3D.new()
		var fl_mesh: BoxMesh = BoxMesh.new()
		fl_mesh.size = Vector3(0.054, 2.28, 0.098)
		fuller.mesh = fl_mesh
		fuller.position = Vector3(0.0, 0.04, 0.012)
		fuller.material_override = fuller_mat
		sw_piv.add_child(fuller)

		var guard: MeshInstance3D = MeshInstance3D.new()
		var g_mesh: BoxMesh = BoxMesh.new()
		g_mesh.size = Vector3(0.92, 0.16, 0.14)
		guard.mesh = g_mesh
		guard.position = Vector3(0.0, 1.26, 0.02)
		guard.material_override = gold_mat
		sw_piv.add_child(guard)

		var hilt: MeshInstance3D = MeshInstance3D.new()
		var h_mesh: CylinderMesh = CylinderMesh.new()
		h_mesh.top_radius = 0.07
		h_mesh.bottom_radius = 0.07
		h_mesh.height = 0.56
		hilt.mesh = h_mesh
		hilt.position = Vector3(0.0, 1.58, 0.02)
		hilt.material_override = sil_mat
		sw_piv.add_child(hilt)

		var pommel: MeshInstance3D = MeshInstance3D.new()
		var p_mesh: SphereMesh = SphereMesh.new()
		p_mesh.radius = 0.14
		p_mesh.height = 0.28
		pommel.mesh = p_mesh
		pommel.position = Vector3(0.0, 1.90, 0.02)
		pommel.material_override = gold_mat
		sw_piv.add_child(pommel)

	# 3-Layer Stepped Bevel Sapphire-Obsidian Royal Relief Shield
	_build_heater_shield(monument, gold_mat, bronze_mat, crest_gem_col)

	if _chest_3d_ceremony_active:
		_spawn_chest_ceremony_rig(_chest_3d_slot_idx, true)

	# Flanking Flaming Castle Braziers with animated shader flames + embers
	var torch_col: Color = Color(str(env_cfg.get("torchFlameColor", "#FB923C")))
	_torch_base_energy = float(env_cfg.get("torchLightEnergy", 2.2))
	var ember_cnt: int = clampi(int(env_cfg.get("torchEmberCount", 5)), 0, 12)
	for bx: float in [-3.15, 3.15]:
		var stand: MeshInstance3D = MeshInstance3D.new()
		var scm: CylinderMesh = CylinderMesh.new()
		scm.top_radius = 0.46
		scm.bottom_radius = 0.32
		scm.height = 1.45
		stand.mesh = scm
		stand.position = Vector3(bx, 0.72, -1.5)
		stand.material_override = pillar_mat
		stage.add_child(stand)

		var brazier_rim: MeshInstance3D = MeshInstance3D.new()
		var brm: CylinderMesh = CylinderMesh.new()
		brm.top_radius = 0.50
		brm.bottom_radius = 0.46
		brm.height = 0.12
		brazier_rim.mesh = brm
		brazier_rim.position = Vector3(bx, 1.44, -1.5)
		brazier_rim.material_override = bronze_mat
		stage.add_child(brazier_rim)

		var flame_node: Node3D = ArenaBuilder.make_torch_flame_node(torch_col, 1.05, not low_q, ember_cnt)
		flame_node.position = Vector3(bx, 1.42, -1.5)
		stage.add_child(flame_node)

		var t_light: OmniLight3D = OmniLight3D.new()
		t_light.position = Vector3(bx, 2.2, -1.1)
		t_light.light_color = torch_col
		t_light.light_energy = _torch_base_energy
		t_light.omni_range = 6.2
		stage.add_child(t_light)
		_torch_lights.append(t_light)

	# Floating castle embers rising gently around pedestal
	var embers: CPUParticles3D = CPUParticles3D.new()
	embers.position = Vector3(0.0, 0.4, 0.2)
	embers.amount = 26
	embers.lifetime = 3.2
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(3.2, 0.3, 2.0)
	embers.direction = Vector3(0.0, 1.0, 0.0)
	embers.spread = 22.0
	embers.initial_velocity_min = 0.55
	embers.initial_velocity_max = 1.15
	embers.gravity = Vector3(0.0, 0.15, 0.0)
	embers.color = Color("#FDBA74")
	var e_sph: SphereMesh = SphereMesh.new()
	e_sph.radius = 0.035
	e_sph.height = 0.07
	var e_mat: StandardMaterial3D = StandardMaterial3D.new()
	e_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	e_mat.vertex_color_use_as_albedo = true
	e_sph.material = e_mat
	embers.mesh = e_sph
	stage.add_child(embers)
	embers.emitting = true

	# Central Stone & Molten Lava League Crest Pedestal (inspired by Master I crest in UI-baseline!)
	var base_ped: MeshInstance3D = MeshInstance3D.new()
	var base_cm: CylinderMesh = CylinderMesh.new()
	base_cm.top_radius = 2.05
	base_cm.bottom_radius = 2.35
	base_cm.height = 0.58
	base_ped.mesh = base_cm
	base_ped.position = Vector3(0.0, 0.29, 0.2)
	var pmat: StandardMaterial3D = StandardMaterial3D.new()
	pmat.albedo_color = Color("#3F3A4A")
	pmat.roughness = 0.55
	base_ped.material_override = pmat
	stage.add_child(base_ped)

	var lava_rim: MeshInstance3D = MeshInstance3D.new()
	var ltm: TorusMesh = TorusMesh.new()
	ltm.inner_radius = 1.72
	ltm.outer_radius = 1.98
	lava_rim.mesh = ltm
	lava_rim.scale = Vector3(1.0, 0.32, 1.0)
	lava_rim.position = Vector3(0.0, 0.59, 0.2)
	var lmat: StandardMaterial3D = StandardMaterial3D.new()
	lmat.albedo_color = Color("#F97316")
	lmat.emission_enabled = true
	lmat.emission = Color("#FB923C")
	lmat.emission_energy_multiplier = 2.2
	lava_rim.material_override = lmat
	stage.add_child(lava_rim)

	var lava_light: OmniLight3D = OmniLight3D.new()
	lava_light.position = Vector3(0.0, 1.2, 1.4)
	lava_light.light_color = Color("#FDBA74")
	lava_light.light_energy = 2.4
	lava_light.omni_range = 6.5
	stage.add_child(lava_light)

	# Non-shadow key specular glint light (keeps total Lobby OmniLights = 5 <= 8)
	var glint_light: OmniLight3D = OmniLight3D.new()
	glint_light.position = Vector3(-1.35, 3.35, 1.10)
	glint_light.shadow_enabled = false
	glint_light.light_color = Color("#FFF4D2")
	glint_light.light_energy = 1.50
	glint_light.omni_range = 5.4
	stage.add_child(glint_light)

	# 3 Deck Showcase Heroes standing in V-formation on the League Pedestal
	var hero_slots: Array[Vector3] = [
		Vector3(0.0, 0.58, 0.65),
		Vector3(-0.96, 0.58, 0.04),
		Vector3(0.96, 0.58, 0.04),
	]
	var unique_heroes: Array[String] = _unique_deck_heroes()
	for i: int in range(mini(hero_slots.size(), unique_heroes.size())):
		var hm: HeroModel = HeroModel.new()
		hm.position = hero_slots[i]
		stage.add_child(hm)
		hm.setup(unique_heroes[i], 0, 2 if i == 0 else 1)
		if hm._ring_mesh != null:
			hm._ring_mesh.scale *= 0.76
		var yaw: float = 0.0 if i == 0 else (0.28 if i == 1 else -0.28)
		if hm.has_node("FacingPivot"):
			(hm.get_node("FacingPivot") as Node3D).rotation.y = yaw
		hm.play_state("idle")
		if _chest_3d_ceremony_active or (_open_chest_visual != null and is_instance_valid(_open_chest_visual)):
			hm.visible = false
		_showcase_models.append(hm)
		_showcase_ids.append(unique_heroes[i])
		_showcase_base_yaws.append(yaw)


static func _make_bipyramid_mesh(rx: float, ry: float, rz: float, sides: int = 8) -> ArrayMesh:
	var n_sides: int = maxi(4, sides)
	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()

	var top_v: Vector3 = Vector3(0.0, ry, 0.0)
	var bot_v: Vector3 = Vector3(0.0, -ry, 0.0)
	var ring: Array[Vector3] = []
	for i: int in range(n_sides):
		var ang: float = float(i) * TAU / float(n_sides)
		ring.append(Vector3(cos(ang) * rx, 0.0, sin(ang) * rz))

	for i: int in range(n_sides):
		var p0: Vector3 = ring[i]
		var p1: Vector3 = ring[(i + 1) % n_sides]
		var u0: float = float(i) / float(n_sides)
		var u1: float = float(i + 1) / float(n_sides)
		var u_mid: float = (u0 + u1) * 0.5

		# Upper facet
		var mid_up: Vector3 = (top_v + p0 + p1) / 3.0
		var n_up: Vector3 = (p1 - top_v).cross(p0 - top_v).normalized()
		if n_up.dot(mid_up) < 0.0:
			verts.append_array(PackedVector3Array([top_v, p1, p0]))
			uvs.append_array(PackedVector2Array([Vector2(u_mid, 0.0), Vector2(u1, 0.5), Vector2(u0, 0.5)]))
			n_up = -n_up
		else:
			verts.append_array(PackedVector3Array([top_v, p0, p1]))
			uvs.append_array(PackedVector2Array([Vector2(u_mid, 0.0), Vector2(u0, 0.5), Vector2(u1, 0.5)]))
		norms.append_array(PackedVector3Array([n_up, n_up, n_up]))

		# Lower facet
		var mid_dn: Vector3 = (bot_v + p0 + p1) / 3.0
		var n_dn: Vector3 = (p0 - bot_v).cross(p1 - bot_v).normalized()
		if n_dn.dot(mid_dn) < 0.0:
			verts.append_array(PackedVector3Array([bot_v, p0, p1]))
			uvs.append_array(PackedVector2Array([Vector2(u_mid, 1.0), Vector2(u0, 0.5), Vector2(u1, 0.5)]))
			n_dn = -n_dn
		else:
			verts.append_array(PackedVector3Array([bot_v, p1, p0]))
			uvs.append_array(PackedVector2Array([Vector2(u_mid, 1.0), Vector2(u1, 0.5), Vector2(u0, 0.5)]))
		norms.append_array(PackedVector3Array([n_dn, n_dn, n_dn]))

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _make_crystal_gem_material(gem_col: Color, glow_mult: float = 0.95) -> Material:
	if ResourceLoader.exists(CRYSTAL_CORE_SHADER_PATH):
		var sh: Shader = load(CRYSTAL_CORE_SHADER_PATH) as Shader
		if sh != null:
			var smat: ShaderMaterial = ShaderMaterial.new()
			smat.shader = sh
			smat.set_shader_parameter("core_color", gem_col)
			smat.set_shader_parameter("fresnel_power", 2.25)
			smat.set_shader_parameter("pulse_speed", 2.4)
			smat.set_shader_parameter("glow_energy", glow_mult)
			return smat
	var gmat: StandardMaterial3D = StandardMaterial3D.new()
	gmat.albedo_color = gem_col
	gmat.metallic = 0.35
	gmat.roughness = 0.14
	gmat.emission_enabled = true
	gmat.emission = gem_col.darkened(0.18)
	gmat.emission_energy_multiplier = glow_mult * 0.78
	return gmat


func _build_heater_shield(
	monument: Node3D,
	gold_mat: StandardMaterial3D,
	bronze_mat: StandardMaterial3D,
	crest_gem_col: Color,
) -> void:
	var obsidian_mat: StandardMaterial3D = StandardMaterial3D.new()
	obsidian_mat.albedo_color = Color("#110D1C")
	obsidian_mat.metallic = 0.48
	obsidian_mat.roughness = 0.24

	var sapphire_mat: StandardMaterial3D = StandardMaterial3D.new()
	sapphire_mat.albedo_color = Color("#0E2963")
	sapphire_mat.metallic = 0.44
	sapphire_mat.roughness = 0.20
	sapphire_mat.emission_enabled = true
	sapphire_mat.emission = Color("#0B2255")
	sapphire_mat.emission_energy_multiplier = 0.22

	# 3-Layer Stepped Bevel Heater Hull (±8° dihedral crease on upper plates + pointed lower prism)
	for plate_s: float in [-1.0, 1.0]:
		# Layer 1: Obsidian backing plate
		var obs_top_half: MeshInstance3D = MeshInstance3D.new()
		var obs_tm: BoxMesh = BoxMesh.new()
		obs_tm.size = Vector3(1.56, 1.40, 0.22)
		obs_top_half.mesh = obs_tm
		obs_top_half.position = Vector3(plate_s * 0.76, 0.52, -0.10)
		obs_top_half.rotation_degrees = Vector3(0.0, plate_s * 8.0, 0.0)
		obs_top_half.material_override = obsidian_mat
		monument.add_child(obs_top_half)

		# Layer 2: Forged gold bevel rim
		var shield_rim_half: MeshInstance3D = MeshInstance3D.new()
		var srt_m: BoxMesh = BoxMesh.new()
		srt_m.size = Vector3(1.44, 1.30, 0.26)
		shield_rim_half.mesh = srt_m
		shield_rim_half.position = Vector3(plate_s * 0.70, 0.52, -0.02)
		shield_rim_half.rotation_degrees = Vector3(0.0, plate_s * 8.0, 0.0)
		shield_rim_half.material_override = gold_mat
		monument.add_child(shield_rim_half)

		# Layer 3: Deep royal sapphire-enamel relief face (#0E2963)
		var sap_top_half: MeshInstance3D = MeshInstance3D.new()
		var sap_tm: BoxMesh = BoxMesh.new()
		sap_tm.size = Vector3(1.24, 1.12, 0.26)
		sap_top_half.mesh = sap_tm
		sap_top_half.position = Vector3(plate_s * 0.60, 0.50, 0.06)
		sap_top_half.rotation_degrees = Vector3(0.0, plate_s * 8.0, 0.0)
		sap_top_half.material_override = sapphire_mat
		monument.add_child(sap_top_half)

		# Stepped top gold cornice bar
		var top_bar_half: MeshInstance3D = MeshInstance3D.new()
		var tbm: BoxMesh = BoxMesh.new()
		tbm.size = Vector3(1.54, 0.20, 0.36)
		top_bar_half.mesh = tbm
		top_bar_half.position = Vector3(plate_s * 0.74, 1.22, 0.03)
		top_bar_half.rotation_degrees = Vector3(0.0, plate_s * 8.0, 0.0)
		top_bar_half.material_override = gold_mat
		monument.add_child(top_bar_half)

		# Inner gold filigree border track (top + side + diagonal lower V-track)
		var fil_top: MeshInstance3D = MeshInstance3D.new()
		var ft_m: BoxMesh = BoxMesh.new()
		ft_m.size = Vector3(0.98, 0.055, 0.06)
		fil_top.mesh = ft_m
		fil_top.position = Vector3(plate_s * 0.54, 0.98, 0.17)
		fil_top.rotation_degrees = Vector3(0.0, plate_s * 8.0, 0.0)
		fil_top.material_override = gold_mat
		monument.add_child(fil_top)

		var fil_side: MeshInstance3D = MeshInstance3D.new()
		var fs_m: BoxMesh = BoxMesh.new()
		fs_m.size = Vector3(0.058, 1.02, 0.06)
		fil_side.mesh = fs_m
		fil_side.position = Vector3(plate_s * 1.04, 0.49, 0.13)
		fil_side.rotation_degrees = Vector3(0.0, plate_s * 8.0, 0.0)
		fil_side.material_override = gold_mat
		monument.add_child(fil_side)

		var fil_diag: MeshInstance3D = MeshInstance3D.new()
		var fd_m: BoxMesh = BoxMesh.new()
		fd_m.size = Vector3(0.058, 1.44, 0.06)
		fil_diag.mesh = fd_m
		fil_diag.position = Vector3(plate_s * 0.52, -0.58, 0.17)
		fil_diag.rotation_degrees = Vector3(0.0, plate_s * 6.0, plate_s * 42.5)
		fil_diag.material_override = gold_mat
		monument.add_child(fil_diag)

		# Upper eagle-wing gold relief sweeps (3 tiered feather blades per wing)
		for wing_i: int in range(3):
			var wf: float = float(wing_i)
			var feather: MeshInstance3D = MeshInstance3D.new()
			var fm: BoxMesh = BoxMesh.new()
			fm.size = Vector3(0.58 - wf * 0.09, 0.082 - wf * 0.010, 0.065)
			feather.mesh = fm
			feather.position = Vector3(
				plate_s * (0.58 + wf * 0.11),
				0.74 - wf * 0.12,
				0.18,
			)
			feather.rotation_degrees = Vector3(0.0, plate_s * 8.0, plate_s * (22.0 - wf * 7.0))
			feather.material_override = gold_mat
			monument.add_child(feather)

	# Lower pointed triangular shield layers (Obsidian -> Gold Bevel -> Sapphire Relief)
	var obs_bot: MeshInstance3D = MeshInstance3D.new()
	var ob_m: PrismMesh = PrismMesh.new()
	ob_m.size = Vector3(3.06, 1.54, 0.22)
	obs_bot.mesh = ob_m
	obs_bot.rotation_degrees = Vector3(0.0, 0.0, 180.0)
	obs_bot.position = Vector3(0.0, -0.92, -0.10)
	obs_bot.material_override = obsidian_mat
	monument.add_child(obs_bot)

	var shield_rim_bot: MeshInstance3D = MeshInstance3D.new()
	var srb_m: PrismMesh = PrismMesh.new()
	srb_m.size = Vector3(2.82, 1.42, 0.26)
	shield_rim_bot.mesh = srb_m
	shield_rim_bot.rotation_degrees = Vector3(0.0, 0.0, 180.0)
	shield_rim_bot.position = Vector3(0.0, -0.84, -0.02)
	shield_rim_bot.material_override = gold_mat
	monument.add_child(shield_rim_bot)

	var crest_bot: MeshInstance3D = MeshInstance3D.new()
	var cb_m: PrismMesh = PrismMesh.new()
	cb_m.size = Vector3(2.42, 1.24, 0.26)
	crest_bot.mesh = cb_m
	crest_bot.rotation_degrees = Vector3(0.0, 0.0, 180.0)
	crest_bot.position = Vector3(0.0, -0.68, 0.06)
	crest_bot.material_override = sapphire_mat
	monument.add_child(crest_bot)

	# Central gold spine ridge + 2 relief gold chevrons on the lower sapphire field
	var spine_ridge: MeshInstance3D = MeshInstance3D.new()
	var sp_m: BoxMesh = BoxMesh.new()
	sp_m.size = Vector3(0.10, 2.22, 0.09)
	spine_ridge.mesh = sp_m
	spine_ridge.position = Vector3(0.0, 0.04, 0.19)
	spine_ridge.material_override = gold_mat
	monument.add_child(spine_ridge)

	var chevron_specs: Array[Array] = [
		[-0.36, 0.64, 0.082],
		[-0.64, 0.46, 0.072],
	]
	for ch_spec: Array in chevron_specs:
		var ch_y: float = float(ch_spec[0])
		var ch_len: float = float(ch_spec[1])
		var ch_th: float = float(ch_spec[2])
		for side_s: float in [-1.0, 1.0]:
			var chev_arm: MeshInstance3D = MeshInstance3D.new()
			var cam_b: BoxMesh = BoxMesh.new()
			cam_b.size = Vector3(ch_len, ch_th, 0.075)
			chev_arm.mesh = cam_b
			chev_arm.position = Vector3(side_s * (ch_len * 0.42), ch_y, 0.21)
			chev_arm.rotation_degrees = Vector3(0.0, side_s * 7.0, side_s * 26.0)
			chev_arm.material_override = gold_mat
			monument.add_child(chev_arm)

	# 6 Forged rivets along the outer gold bevel rim
	for rv_pos: Vector3 in [
		Vector3(-1.18, 0.98, 0.14),
		Vector3(1.18, 0.98, 0.14),
		Vector3(-1.12, 0.02, 0.14),
		Vector3(1.12, 0.02, 0.14),
		Vector3(-0.62, -0.78, 0.14),
		Vector3(0.62, -0.78, 0.14),
	]:
		var rivet: MeshInstance3D = MeshInstance3D.new()
		var rvm: SphereMesh = SphereMesh.new()
		rvm.radius = 0.075
		rvm.height = 0.14
		rivet.mesh = rvm
		rivet.position = rv_pos
		rivet.material_override = bronze_mat
		monument.add_child(rivet)

	var crown_peak: MeshInstance3D = MeshInstance3D.new()
	var cpk_m: PrismMesh = PrismMesh.new()
	cpk_m.size = Vector3(0.80, 0.36, 0.36)
	crown_peak.mesh = cpk_m
	crown_peak.position = Vector3(0.0, 1.48, 0.08)
	crown_peak.material_override = gold_mat
	monument.add_child(crown_peak)

	# Octagonal Gold Bezel + 8-Sided Bipyramid crystal_core.gdshader Gem
	var gem_center: Vector3 = Vector3(0.0, 0.20, 0.22)
	var bezel_outer: MeshInstance3D = MeshInstance3D.new()
	var bzm: CylinderMesh = CylinderMesh.new()
	bzm.radial_segments = 8
	bzm.top_radius = 0.34
	bzm.bottom_radius = 0.42
	bzm.height = 0.11
	bezel_outer.mesh = bzm
	bezel_outer.rotation_degrees = Vector3(90.0, 0.0, 22.5)
	bezel_outer.position = gem_center
	bezel_outer.material_override = gold_mat
	monument.add_child(bezel_outer)

	var bezel_seat: MeshInstance3D = MeshInstance3D.new()
	var bsm: CylinderMesh = CylinderMesh.new()
	bsm.radial_segments = 8
	bsm.top_radius = 0.28
	bsm.bottom_radius = 0.28
	bsm.height = 0.12
	bezel_seat.mesh = bsm
	bezel_seat.rotation_degrees = Vector3(90.0, 0.0, 22.5)
	bezel_seat.position = gem_center + Vector3(0.0, 0.0, 0.01)
	bezel_seat.material_override = obsidian_mat
	monument.add_child(bezel_seat)

	for prong_i: int in range(4):
		var pa: float = float(prong_i) * PI * 0.5 + PI * 0.25
		var prong: MeshInstance3D = MeshInstance3D.new()
		var prm: BoxMesh = BoxMesh.new()
		prm.size = Vector3(0.065, 0.065, 0.14)
		prong.mesh = prm
		prong.position = gem_center + Vector3(cos(pa) * 0.29, sin(pa) * 0.29, 0.06)
		prong.rotation.z = pa
		prong.material_override = gold_mat
		monument.add_child(prong)

	var crest_gem: MeshInstance3D = MeshInstance3D.new()
	crest_gem.mesh = _make_bipyramid_mesh(0.26, 0.38, 0.16, 8)
	crest_gem.position = gem_center + Vector3(0.0, 0.0, 0.08)
	crest_gem.material_override = _make_crystal_gem_material(crest_gem_col, 2.15)
	monument.add_child(crest_gem)

	var rune_piv: Node3D = Node3D.new()
	rune_piv.position = gem_center + Vector3(0.0, 0.0, 0.06)
	monument.add_child(rune_piv)
	_crest_rune_ring = rune_piv

	var rune_ring: MeshInstance3D = MeshInstance3D.new()
	var rrm: TorusMesh = TorusMesh.new()
	rrm.inner_radius = 0.46
	rrm.outer_radius = 0.53
	rune_ring.mesh = rrm
	rune_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	rune_ring.scale = Vector3(1.0, 0.45, 1.0)
	rune_ring.material_override = gold_mat
	rune_piv.add_child(rune_ring)

	for p_ang: int in range(4):
		var a_rad: float = float(p_ang) * PI * 0.5
		var pip: MeshInstance3D = MeshInstance3D.new()
		var pip_m: BoxMesh = BoxMesh.new()
		pip_m.size = Vector3(0.09, 0.09, 0.09)
		pip.mesh = pip_m
		pip.rotation_degrees = Vector3(0.0, 0.0, 45.0)
		pip.position = Vector3(cos(a_rad) * 0.50, sin(a_rad) * 0.50, 0.02)
		pip.material_override = gold_mat
		rune_piv.add_child(pip)

	var crest_light: OmniLight3D = OmniLight3D.new()
	crest_light.position = Vector3(0.0, 0.20, 0.68)
	crest_light.light_color = crest_gem_col
	crest_light.light_energy = 1.15
	crest_light.omni_range = 3.8
	monument.add_child(crest_light)


static func _build_gothic_fluted_column(
	parent: Node3D,
	cx: float,
	cz: float,
	r: float,
	y_cap: float,
	stone_mat: StandardMaterial3D,
	bronze_mat: StandardMaterial3D,
) -> Node3D:
	var col_root: Node3D = Node3D.new()
	col_root.position = Vector3(cx, 0.0, cz)
	parent.add_child(col_root)

	# 1. Stepped octagonal fluted stone base
	var base_low: MeshInstance3D = MeshInstance3D.new()
	var bl_m: CylinderMesh = CylinderMesh.new()
	bl_m.radial_segments = 8
	bl_m.top_radius = r * 1.28
	bl_m.bottom_radius = r * 1.38
	bl_m.height = 0.34
	base_low.mesh = bl_m
	base_low.position = Vector3(0.0, 0.17, 0.0)
	base_low.material_override = stone_mat
	col_root.add_child(base_low)

	var base_hi: MeshInstance3D = MeshInstance3D.new()
	var bh_m: CylinderMesh = CylinderMesh.new()
	bh_m.radial_segments = 8
	bh_m.top_radius = r * 1.14
	bh_m.bottom_radius = r * 1.26
	bh_m.height = 0.24
	base_hi.mesh = bh_m
	base_hi.position = Vector3(0.0, 0.46, 0.0)
	base_hi.material_override = stone_mat
	col_root.add_child(base_hi)

	# 2. Bronze torus scotia ring
	var scotia: MeshInstance3D = MeshInstance3D.new()
	var sc_m: TorusMesh = TorusMesh.new()
	sc_m.inner_radius = r * 0.92
	sc_m.outer_radius = r * 1.16
	scotia.mesh = sc_m
	scotia.scale = Vector3(1.0, 0.42, 1.0)
	scotia.position = Vector3(0.0, 0.60, 0.0)
	scotia.material_override = bronze_mat
	col_root.add_child(scotia)

	# 3. Main stone shaft + 8 vertical attached shaft colonnette ribs
	var shaft_bot_y: float = 0.60
	var shaft_top_y: float = y_cap - 0.18
	var shaft_h: float = maxf(1.2, shaft_top_y - shaft_bot_y)
	var shaft_mid_y: float = (shaft_bot_y + shaft_top_y) * 0.5

	var shaft: MeshInstance3D = MeshInstance3D.new()
	var sh_m: CylinderMesh = CylinderMesh.new()
	sh_m.radial_segments = 16
	sh_m.top_radius = r * 0.92
	sh_m.bottom_radius = r * 1.02
	sh_m.height = shaft_h
	shaft.mesh = sh_m
	shaft.position = Vector3(0.0, shaft_mid_y, 0.0)
	shaft.material_override = stone_mat
	col_root.add_child(shaft)

	var rib_m: CylinderMesh = CylinderMesh.new()
	rib_m.radial_segments = 8
	rib_m.top_radius = r * 0.13
	rib_m.bottom_radius = r * 0.145
	rib_m.height = shaft_h - 0.04
	for k: int in range(8):
		var ang: float = float(k) * TAU / 8.0
		var rib_mi: MeshInstance3D = MeshInstance3D.new()
		rib_mi.mesh = rib_m
		rib_mi.position = Vector3(cos(ang) * r * 0.95, shaft_mid_y, sin(ang) * r * 0.95)
		rib_mi.material_override = stone_mat
		col_root.add_child(rib_mi)

	# Mid-shaft bronze annulet collar binding the 8 colonnettes
	var mid_collar: MeshInstance3D = MeshInstance3D.new()
	var mc_m: TorusMesh = TorusMesh.new()
	mc_m.inner_radius = r * 0.92
	mc_m.outer_radius = r * 1.12
	mid_collar.mesh = mc_m
	mid_collar.scale = Vector3(1.0, 0.36, 1.0)
	mid_collar.position = Vector3(0.0, shaft_mid_y, 0.0)
	mid_collar.material_override = bronze_mat
	col_root.add_child(mid_collar)

	# 4. On-screen stepped Gothic impost capital centered at y_cap (abacus half-width <= r * 1.16, top = y_cap + 0.14 = y_spring)
	var necking: MeshInstance3D = MeshInstance3D.new()
	var nk_m: TorusMesh = TorusMesh.new()
	nk_m.inner_radius = r * 0.86
	nk_m.outer_radius = r * 1.08
	necking.mesh = nk_m
	necking.scale = Vector3(1.0, 0.38, 1.0)
	necking.position = Vector3(0.0, y_cap - 0.18, 0.0)
	necking.material_override = bronze_mat
	col_root.add_child(necking)

	var cap_bell: MeshInstance3D = MeshInstance3D.new()
	var cb_m: CylinderMesh = CylinderMesh.new()
	cb_m.radial_segments = 8
	cb_m.top_radius = r * 1.10
	cb_m.bottom_radius = r * 0.92
	cb_m.height = 0.20
	cap_bell.mesh = cb_m
	cap_bell.position = Vector3(0.0, y_cap - 0.07, 0.0)
	cap_bell.material_override = stone_mat
	col_root.add_child(cap_bell)

	var cap_frieze: MeshInstance3D = MeshInstance3D.new()
	var cf_m: BoxMesh = BoxMesh.new()
	cf_m.size = Vector3(r * 2.18, 0.055, r * 2.18)
	cap_frieze.mesh = cf_m
	cap_frieze.position = Vector3(0.0, y_cap + 0.02, 0.0)
	cap_frieze.material_override = bronze_mat
	col_root.add_child(cap_frieze)

	var abacus: MeshInstance3D = MeshInstance3D.new()
	var ab_m: BoxMesh = BoxMesh.new()
	ab_m.size = Vector3(r * 2.30, 0.11, r * 2.30)
	abacus.mesh = ab_m
	abacus.position = Vector3(0.0, y_cap + 0.085, 0.0)
	abacus.material_override = stone_mat
	col_root.add_child(abacus)

	# Upper vaulting respond shaft above capital
	var upper_pier: MeshInstance3D = MeshInstance3D.new()
	var up_m: CylinderMesh = CylinderMesh.new()
	up_m.radial_segments = 12
	up_m.top_radius = r * 0.62
	up_m.bottom_radius = r * 0.66
	up_m.height = 2.4
	upper_pier.mesh = up_m
	upper_pier.position = Vector3(0.0, y_cap + 1.34, 0.0)
	upper_pier.material_override = stone_mat
	col_root.add_child(upper_pier)

	return col_root


static func _build_gothic_rib_vault_arch(
	parent: Node3D,
	x_left: float,
	x_right: float,
	y_spring: float,
	arch_rise: float,
	z_arch: float,
	_z_wall: float,
	stone_mat: StandardMaterial3D,
	bronze_mat: StandardMaterial3D,
) -> Node3D:
	var arch_root: Node3D = Node3D.new()
	parent.add_child(arch_root)

	var x_mid: float = (x_left + x_right) * 0.5
	var half_span: float = absf(x_right - x_left) * 0.5
	var segs: int = 10
	var theta_max: float = PI * 0.38
	var cos_max: float = cos(theta_max)
	var sin_max: float = sin(theta_max)

	var miter_pin_mesh: CylinderMesh = CylinderMesh.new()
	miter_pin_mesh.radial_segments = 12
	miter_pin_mesh.top_radius = 0.108
	miter_pin_mesh.bottom_radius = 0.108
	miter_pin_mesh.height = 0.42

	for side_s: float in [-1.0, 1.0]:
		for s_i: int in range(segs):
			var u0: float = float(s_i) / float(segs)
			var u1: float = float(s_i + 1) / float(segs)
			var th0: float = u0 * theta_max
			var th1: float = u1 * theta_max
			var nx0: float = (cos(th0) - cos_max) / maxf(0.001, 1.0 - cos_max)
			var ny0: float = sin(th0) / maxf(0.001, sin_max)
			var nx1: float = (cos(th1) - cos_max) / maxf(0.001, 1.0 - cos_max)
			var ny1: float = sin(th1) / maxf(0.001, sin_max)

			var p0: Vector2 = Vector2(x_mid + side_s * half_span * nx0, y_spring + arch_rise * ny0)
			var p1: Vector2 = Vector2(x_mid + side_s * half_span * nx1, y_spring + arch_rise * ny1)
			var mid: Vector2 = (p0 + p1) * 0.5
			var seg_len: float = p0.distance_to(p1)
			var ang_z: float = atan2(p1.y - p0.y, p1.x - p0.x)
			var tangent: Vector2 = (p1 - p0).normalized()
			var inward_n: Vector2 = Vector2(tangent.y, -tangent.x)
			if inward_n.y > 0.0:
				inward_n = -inward_n
			var outward_n: Vector2 = -inward_n

			var vous_pos: Vector2 = mid + outward_n * 0.075
			var voussoir: MeshInstance3D = MeshInstance3D.new()
			var vm: BoxMesh = BoxMesh.new()
			vm.size = Vector3(seg_len * 1.26, 0.215, 0.42)
			voussoir.mesh = vm
			voussoir.position = Vector3(vous_pos.x, vous_pos.y, z_arch)
			voussoir.rotation.z = ang_z
			voussoir.material_override = stone_mat
			arch_root.add_child(voussoir)

			if s_i < segs - 1:
				var joint_pos: Vector2 = p1 + outward_n * 0.075
				var miter_pin: MeshInstance3D = MeshInstance3D.new()
				miter_pin.mesh = miter_pin_mesh
				miter_pin.rotation_degrees = Vector3(90.0, 0.0, 0.0)
				miter_pin.position = Vector3(joint_pos.x, joint_pos.y, z_arch)
				miter_pin.material_override = stone_mat
				arch_root.add_child(miter_pin)

			# Continuous overlapping bronze soffit molding along the inner underside of the pointed arch
			var soffit_pos: Vector2 = mid - inward_n * 0.045
			soffit_pos.y = maxf(y_spring + 0.01, soffit_pos.y)
			var soffit: MeshInstance3D = MeshInstance3D.new()
			var sm: BoxMesh = BoxMesh.new()
			sm.size = Vector3(seg_len * 1.24, 0.068, 0.46)
			soffit.mesh = sm
			soffit.position = Vector3(soffit_pos.x, soffit_pos.y, z_arch)
			soffit.rotation.z = ang_z
			soffit.material_override = bronze_mat
			arch_root.add_child(soffit)

	# Carved stone keystone + gilded bronze boss rosette at pointed apex
	var apex_y: float = y_spring + arch_rise + 0.05
	var keystone: MeshInstance3D = MeshInstance3D.new()
	var km: BoxMesh = BoxMesh.new()
	km.size = Vector3(0.28, 0.28, 0.50)
	keystone.mesh = km
	keystone.position = Vector3(x_mid, apex_y, z_arch)
	keystone.material_override = stone_mat
	arch_root.add_child(keystone)

	var boss_ring: MeshInstance3D = MeshInstance3D.new()
	var brm: CylinderMesh = CylinderMesh.new()
	brm.radial_segments = 8
	brm.top_radius = 0.13
	brm.bottom_radius = 0.155
	brm.height = 0.54
	boss_ring.mesh = brm
	boss_ring.rotation_degrees = Vector3(90.0, 0.0, 22.5)
	boss_ring.position = Vector3(x_mid, apex_y, z_arch)
	boss_ring.material_override = bronze_mat
	arch_root.add_child(boss_ring)

	var boss_gem: MeshInstance3D = MeshInstance3D.new()
	var bgm: SphereMesh = SphereMesh.new()
	bgm.radius = 0.078
	bgm.height = 0.156
	boss_gem.mesh = bgm
	boss_gem.position = Vector3(x_mid, apex_y, z_arch + 0.27)
	boss_gem.material_override = bronze_mat
	arch_root.add_child(boss_gem)

	return arch_root


static func _make_gothic_arch_pane_mesh(w: float, h: float) -> ArrayMesh:
	var half_w: float = w * 0.5
	var half_h: float = h * 0.5
	var arch_h: float = h * 0.34
	var y_spring: float = half_h - arch_h
	var arch_steps: int = 12

	var ring_pts: Array[Vector2] = []
	ring_pts.append(Vector2(-half_w, -half_h))
	for i: int in range(arch_steps + 1):
		var u: float = float(i) / float(arch_steps)
		ring_pts.append(Vector2(-half_w * cos(u * PI * 0.5), y_spring + u * arch_h))
	for i: int in range(arch_steps - 1, -1, -1):
		var u: float = float(i) / float(arch_steps)
		ring_pts.append(Vector2(half_w * cos(u * PI * 0.5), y_spring + u * arch_h))
	ring_pts.append(Vector2(half_w, -half_h))

	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var indices: PackedInt32Array = PackedInt32Array()

	verts.append(Vector3(0.0, 0.0, 0.0))
	norms.append(Vector3(0.0, 0.0, 1.0))
	uvs.append(Vector2(0.5, 0.5))

	for p: Vector2 in ring_pts:
		verts.append(Vector3(p.x, p.y, 0.0))
		norms.append(Vector3(0.0, 0.0, 1.0))
		uvs.append(Vector2((p.x / maxf(w, 0.001)) + 0.5, 0.5 - (p.y / maxf(h, 0.001))))

	var cnt: int = ring_pts.size()
	for i: int in range(cnt):
		var i_cur: int = 1 + i
		var i_nxt: int = 1 + ((i + 1) % cnt)
		indices.append(0)
		indices.append(i_cur)
		indices.append(i_nxt)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _build_gothic_stained_window(
	parent: Node3D,
	pos: Vector3,
	w: float,
	h: float,
	glass_shader: Shader,
	primary_col: Color,
	accent_col: Color,
	glow_energy: float,
	stone_mat: StandardMaterial3D,
	bronze_mat: StandardMaterial3D,
) -> Node3D:
	var root_w: Node3D = Node3D.new()
	root_w.position = pos
	parent.add_child(root_w)

	var half_w: float = w * 0.5
	var half_h: float = h * 0.5
	var arch_h: float = h * 0.34
	var y_spring: float = half_h - arch_h
	var rose_center_uv_y: float = 0.33
	var rose_r_m: float = w * 0.25
	var y_rose: float = (0.5 - rose_center_uv_y) * h

	# Stained-glass pointed Gothic pane
	var pane_mi: MeshInstance3D = MeshInstance3D.new()
	pane_mi.mesh = _make_gothic_arch_pane_mesh(w, h)
	pane_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if glass_shader != null:
		var smat: ShaderMaterial = ShaderMaterial.new()
		smat.shader = glass_shader
		smat.set_shader_parameter("glass_primary", primary_col)
		smat.set_shader_parameter("glass_accent", accent_col)
		smat.set_shader_parameter("glow_energy", glow_energy)
		smat.set_shader_parameter("aspect_ratio", w / maxf(h, 0.001))
		smat.set_shader_parameter("rose_center_y", rose_center_uv_y)
		smat.set_shader_parameter("rose_radius", rose_r_m / maxf(h, 0.001))
		pane_mi.material_override = smat
	root_w.add_child(pane_mi)

	# Stone sill corbel & bronze sill rail
	var stone_sill: MeshInstance3D = MeshInstance3D.new()
	var ssm: BoxMesh = BoxMesh.new()
	ssm.size = Vector3(w + 0.24, 0.12, 0.18)
	stone_sill.mesh = ssm
	stone_sill.position = Vector3(0.0, -half_h - 0.06, 0.03)
	stone_sill.material_override = stone_mat
	root_w.add_child(stone_sill)

	var bronze_sill: MeshInstance3D = MeshInstance3D.new()
	var bsm: BoxMesh = BoxMesh.new()
	bsm.size = Vector3(w + 0.14, 0.07, 0.12)
	bronze_sill.mesh = bsm
	bronze_sill.position = Vector3(0.0, -half_h + 0.01, 0.03)
	bronze_sill.material_override = bronze_mat
	root_w.add_child(bronze_sill)

	# Bronze vertical jambs
	var jamb_h: float = y_spring + half_h
	for side_s: float in [-1.0, 1.0]:
		var jamb: MeshInstance3D = MeshInstance3D.new()
		var jm: BoxMesh = BoxMesh.new()
		jm.size = Vector3(0.085, jamb_h, 0.12)
		jamb.mesh = jm
		jamb.position = Vector3(side_s * half_w, -half_h + jamb_h * 0.5, 0.03)
		jamb.material_override = bronze_mat
		root_w.add_child(jamb)

	# Pointed Gothic arch bronze molding cap + finial peak
	var cap_segs: int = 6
	for side_s: float in [-1.0, 1.0]:
		for seg_i: int in range(cap_segs):
			var u0: float = float(seg_i) / float(cap_segs)
			var u1: float = float(seg_i + 1) / float(cap_segs)
			var p0: Vector2 = Vector2(side_s * half_w * cos(u0 * PI * 0.5), y_spring + u0 * arch_h)
			var p1: Vector2 = Vector2(side_s * half_w * cos(u1 * PI * 0.5), y_spring + u1 * arch_h)
			var mid: Vector2 = (p0 + p1) * 0.5
			var seg_mi: MeshInstance3D = MeshInstance3D.new()
			var seg_bm: BoxMesh = BoxMesh.new()
			seg_bm.size = Vector3(p0.distance_to(p1) + 0.04, 0.085, 0.13)
			seg_mi.mesh = seg_bm
			seg_mi.position = Vector3(mid.x, mid.y, 0.03)
			seg_mi.rotation.z = atan2(p1.y - p0.y, p1.x - p0.x)
			seg_mi.material_override = bronze_mat
			root_w.add_child(seg_mi)

	var finial: MeshInstance3D = MeshInstance3D.new()
	var fnm: PrismMesh = PrismMesh.new()
	fnm.size = Vector3(0.16, 0.16, 0.14)
	finial.mesh = fnm
	finial.position = Vector3(0.0, half_h + 0.06, 0.035)
	finial.material_override = bronze_mat
	root_w.add_child(finial)

	# Horizontal bronze transom & central bronze mullion
	var y_transom: float = y_rose - rose_r_m - 0.02
	var transom: MeshInstance3D = MeshInstance3D.new()
	var trm: BoxMesh = BoxMesh.new()
	trm.size = Vector3(w - 0.04, 0.055, 0.09)
	transom.mesh = trm
	transom.position = Vector3(0.0, y_transom, 0.025)
	transom.material_override = bronze_mat
	root_w.add_child(transom)

	var mullion_h: float = maxf(0.2, y_transom + half_h)
	var mullion: MeshInstance3D = MeshInstance3D.new()
	var mlm: BoxMesh = BoxMesh.new()
	mlm.size = Vector3(0.065, mullion_h, 0.095)
	mullion.mesh = mlm
	mullion.position = Vector3(0.0, -half_h + mullion_h * 0.5, 0.028)
	mullion.material_override = bronze_mat
	root_w.add_child(mullion)

	if w > 1.6:
		for sub_s: float in [-1.0, 1.0]:
			var sub_mul: MeshInstance3D = MeshInstance3D.new()
			var sml: BoxMesh = BoxMesh.new()
			sml.size = Vector3(0.042, mullion_h, 0.075)
			sub_mul.mesh = sml
			sub_mul.position = Vector3(sub_s * w * 0.25, -half_h + mullion_h * 0.5, 0.024)
			sub_mul.material_override = bronze_mat
			root_w.add_child(sub_mul)

	# Bronze rose-window ring & center hub boss
	var rose_ring: MeshInstance3D = MeshInstance3D.new()
	var rtm: TorusMesh = TorusMesh.new()
	rtm.inner_radius = maxf(0.05, rose_r_m - 0.032)
	rtm.outer_radius = rose_r_m + 0.032
	rose_ring.mesh = rtm
	rose_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	rose_ring.scale = Vector3(1.0, 0.55, 1.0)
	rose_ring.position = Vector3(0.0, y_rose, 0.032)
	rose_ring.material_override = bronze_mat
	root_w.add_child(rose_ring)

	var rose_hub: MeshInstance3D = MeshInstance3D.new()
	var rhm: SphereMesh = SphereMesh.new()
	rhm.radius = 0.048
	rhm.height = 0.096
	rose_hub.mesh = rhm
	rose_hub.position = Vector3(0.0, y_rose, 0.035)
	rose_hub.material_override = bronze_mat
	root_w.add_child(rose_hub)

	return root_w


static func _build_sanctum_floor_inlay(
	parent: Node3D,
	ped_center: Vector3,
	ped_bot_r: float,
	astrolabe_r: float,
	carpet_z: float,
	carpet_len: float,
	carpet_w: float,
	carpet_col: Color,
) -> Node3D:
	var inlay_root: Node3D = Node3D.new()
	parent.add_child(inlay_root)

	var obsidian_mat: StandardMaterial3D = StandardMaterial3D.new()
	obsidian_mat.albedo_color = Color("#151122")
	obsidian_mat.metallic = 0.36
	obsidian_mat.roughness = 0.17

	var gold_inlay_mat: StandardMaterial3D = StandardMaterial3D.new()
	gold_inlay_mat.albedo_color = Color("#D4AF37")
	gold_inlay_mat.metallic = 0.86
	gold_inlay_mat.roughness = 0.24

	var arcane_ring_mat: StandardMaterial3D = StandardMaterial3D.new()
	arcane_ring_mat.albedo_color = Color("#FACC15")
	arcane_ring_mat.metallic = 0.45
	arcane_ring_mat.roughness = 0.25
	arcane_ring_mat.emission_enabled = true
	arcane_ring_mat.emission = Color("#F59E0B")
	arcane_ring_mat.emission_energy_multiplier = 1.20

	var velvet_mat: StandardMaterial3D = StandardMaterial3D.new()
	velvet_mat.albedo_color = carpet_col
	velvet_mat.metallic = 0.04
	velvet_mat.roughness = 0.92

	# Outer beveled gold curb + Polished Obsidian Astrolabe disc
	var curb_mi: MeshInstance3D = MeshInstance3D.new()
	var curb_cm: CylinderMesh = CylinderMesh.new()
	curb_cm.radial_segments = 48
	curb_cm.top_radius = astrolabe_r + 0.02
	curb_cm.bottom_radius = astrolabe_r + 0.07
	curb_cm.height = 0.022
	curb_mi.mesh = curb_cm
	curb_mi.position = Vector3(ped_center.x, 0.011, ped_center.z)
	curb_mi.material_override = gold_inlay_mat
	inlay_root.add_child(curb_mi)

	var obs_mi: MeshInstance3D = MeshInstance3D.new()
	var obs_cm: CylinderMesh = CylinderMesh.new()
	obs_cm.radial_segments = 48
	obs_cm.top_radius = astrolabe_r - 0.03
	obs_cm.bottom_radius = astrolabe_r - 0.01
	obs_cm.height = 0.028
	obs_mi.mesh = obs_cm
	obs_mi.position = Vector3(ped_center.x, 0.014, ped_center.z)
	obs_mi.material_override = obsidian_mat
	inlay_root.add_child(obs_mi)

	# Outer beveled gold ring + Glowing arcane ring + Inner pedestal gold collar
	var outer_ring: MeshInstance3D = MeshInstance3D.new()
	var orm: TorusMesh = TorusMesh.new()
	orm.inner_radius = astrolabe_r - 0.18
	orm.outer_radius = astrolabe_r - 0.08
	outer_ring.mesh = orm
	outer_ring.scale = Vector3(1.0, 0.22, 1.0)
	outer_ring.position = Vector3(ped_center.x, 0.032, ped_center.z)
	outer_ring.material_override = gold_inlay_mat
	inlay_root.add_child(outer_ring)

	var arc_r: float = lerpf(ped_bot_r, astrolabe_r, 0.52)
	var arcane_ring: MeshInstance3D = MeshInstance3D.new()
	var arm: TorusMesh = TorusMesh.new()
	arm.inner_radius = arc_r - 0.045
	arm.outer_radius = arc_r + 0.045
	arcane_ring.mesh = arm
	arcane_ring.scale = Vector3(1.0, 0.22, 1.0)
	arcane_ring.position = Vector3(ped_center.x, 0.033, ped_center.z)
	arcane_ring.material_override = arcane_ring_mat
	inlay_root.add_child(arcane_ring)

	var ped_collar: MeshInstance3D = MeshInstance3D.new()
	var pcm: TorusMesh = TorusMesh.new()
	pcm.inner_radius = ped_bot_r - 0.02
	pcm.outer_radius = ped_bot_r + 0.11
	ped_collar.mesh = pcm
	ped_collar.scale = Vector3(1.0, 0.26, 1.0)
	ped_collar.position = Vector3(ped_center.x, 0.045, ped_center.z)
	ped_collar.material_override = gold_inlay_mat
	inlay_root.add_child(ped_collar)

	# 8 Beveled Gold Sunburst Spokes + Arcane Diamond Nodes
	var spoke_len: float = maxf(0.35, (astrolabe_r - 0.12) - (ped_bot_r + 0.02))
	var spoke_mid_r: float = (ped_bot_r + 0.02) + spoke_len * 0.5
	for sp_i: int in range(8):
		var ang: float = float(sp_i) * PI * 0.25
		var spoke: MeshInstance3D = MeshInstance3D.new()
		var sbm: BoxMesh = BoxMesh.new()
		sbm.size = Vector3(0.11 if sp_i % 2 == 0 else 0.072, 0.020, spoke_len)
		spoke.mesh = sbm
		spoke.position = Vector3(ped_center.x + sin(ang) * spoke_mid_r, 0.031, ped_center.z + cos(ang) * spoke_mid_r)
		spoke.rotation.y = ang
		spoke.material_override = gold_inlay_mat
		inlay_root.add_child(spoke)

		var node_local_x: float = sin(ang) * arc_r
		if absf(node_local_x) >= carpet_w * 0.56:
			var node_mi: MeshInstance3D = MeshInstance3D.new()
			var nbm: BoxMesh = BoxMesh.new()
			nbm.size = Vector3(0.14, 0.024, 0.14)
			node_mi.mesh = nbm
			node_mi.position = Vector3(ped_center.x + node_local_x, 0.035, ped_center.z + cos(ang) * arc_r)
			node_mi.rotation.y = ang + PI * 0.25
			node_mi.material_override = gold_inlay_mat
			inlay_root.add_child(node_mi)

	# Crimson/Royal Velvet Carpet Runner with Gold Brocade Border & Gold Thread Pinstripes
	var border_w: float = 0.13
	var body_w: float = maxf(0.6, carpet_w - border_w * 2.0)
	var carpet_body: MeshInstance3D = MeshInstance3D.new()
	var cbm: BoxMesh = BoxMesh.new()
	cbm.size = Vector3(body_w, 0.016, carpet_len)
	carpet_body.mesh = cbm
	carpet_body.position = Vector3(ped_center.x, 0.052, carpet_z)
	carpet_body.material_override = velvet_mat
	inlay_root.add_child(carpet_body)

	for side_s: float in [-1.0, 1.0]:
		var brocade: MeshInstance3D = MeshInstance3D.new()
		var bbm: BoxMesh = BoxMesh.new()
		bbm.size = Vector3(border_w, 0.016, carpet_len)
		brocade.mesh = bbm
		brocade.position = Vector3(ped_center.x + side_s * (carpet_w * 0.5 - border_w * 0.5), 0.054, carpet_z)
		brocade.material_override = gold_inlay_mat
		inlay_root.add_child(brocade)

		var pinstripe: MeshInstance3D = MeshInstance3D.new()
		var psm: BoxMesh = BoxMesh.new()
		psm.size = Vector3(0.032, 0.018, carpet_len)
		pinstripe.mesh = psm
		pinstripe.position = Vector3(ped_center.x + side_s * (body_w * 0.5 - 0.13), 0.056, carpet_z)
		pinstripe.material_override = gold_inlay_mat
		inlay_root.add_child(pinstripe)

	var front_fringe: MeshInstance3D = MeshInstance3D.new()
	var ffm: BoxMesh = BoxMesh.new()
	ffm.size = Vector3(carpet_w, 0.018, 0.10)
	front_fringe.mesh = ffm
	front_fringe.position = Vector3(ped_center.x, 0.056, carpet_z + carpet_len * 0.5)
	front_fringe.material_override = gold_inlay_mat
	inlay_root.add_child(front_fringe)

	return inlay_root


func _unique_deck_heroes() -> Array[String]:
	var deck: Array[String] = Session.get_deck() if Session != null else GameData.default_arena_deck
	var out: Array[String] = []
	for cid: String in deck:
		if not DrawDeck.is_spell_id(cid) and not out.has(cid):
			out.append(cid)
	return out


func _build_ui() -> void:
	root_ui.theme = ThemeFactory.build()
	root_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var touch_scale: float = _mobile_touch_scale()
	var chip_h: float = maxf(44.0, roundf(44.0 * touch_scale))

	# 1. Flanking Castle Stone Pillars & Royal Blue Banners
	var pillars: CcSidePillars = CcSidePillars.new(0, 0, 58.0)
	root_ui.add_child(pillars)

	# 2. Top Bronze-and-Gold Header Beam
	_header = CcHeaderBar.new(false, "Chiến Tướng")
	_header.left_pressed.connect(_open_settings)
	_header.gems_pressed.connect(_open_store_modal)
	_header.gold_pressed.connect(_open_store_modal)
	root_ui.add_child(_header)
	btn_settings = _header.left_btn

	# Main safe area between side pillars and below header
	var body: MarginContainer = MarginContainer.new()
	_lobby_hub_container = body
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override("margin_left", 94)
	body.add_theme_constant_override("margin_right", 94)
	body.add_theme_constant_override("margin_top", 72)
	body.add_theme_constant_override("margin_bottom", 12)
	root_ui.add_child(body)

	var main_vb: VBoxContainer = VBoxContainer.new()
	main_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vb.add_theme_constant_override("separation", 6)
	body.add_child(main_vb)

	# 3-Column Hub Row (Left Chest Rack | Center Crest & BATTLE | Right Feature Plaques)
	var cols_hb: HBoxContainer = HBoxContainer.new()
	_cols_hb = cols_hb
	cols_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cols_hb.add_theme_constant_override("separation", 12)
	main_vb.add_child(cols_hb)

	# LEFT COLUMN: Beveled Stone 4-Slot Chest Rack with Iron Corner Rivets
	var chest_rack: PanelContainer = PanelContainer.new()
	_chest_rack = chest_rack
	chest_rack.custom_minimum_size = Vector2(226.0, 0.0)
	chest_rack.add_theme_stylebox_override("panel", ThemeFactory.stone_rack_style())
	cols_hb.add_child(chest_rack)

	var chest_vb: VBoxContainer = VBoxContainer.new()
	chest_vb.add_theme_constant_override("separation", 8)
	chest_rack.add_child(chest_vb)

	var rack_rivets: Control = Control.new()
	rack_rivets.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rack_rivets.draw.connect(func() -> void:
		var rs: Vector2 = rack_rivets.size
		for rp: Vector2 in [Vector2(-3.0, -3.0), Vector2(rs.x + 3.0, -3.0), Vector2(-3.0, rs.y + 3.0), Vector2(rs.x + 3.0, rs.y + 3.0)]:
			CcDraw.draw_rivet(rack_rivets, rp, 4.0, false)
	)
	chest_rack.add_child(rack_rivets)

	_chest_slot_btns.clear()
	for slot_idx: int in range(3):
		var tier_k: String = CHEST_SLOT_TIERS[slot_idx]
		var locked_btn: CcBevelButton = CcBevelButton.new("1:54:12\nThành 9", "stone", 10.0)
		locked_btn.draw_chest_tier = tier_k
		locked_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		locked_btn.custom_minimum_size = Vector2(200.0, 88.0)
		locked_btn.add_theme_font_size_override("font_size", 15)
		var cap_slot: int = slot_idx
		locked_btn.pressed.connect(func() -> void: _on_chest_slot_pressed(cap_slot))
		chest_vb.add_child(locked_btn)
		_chest_slot_btns.append(locked_btn)

	var ready_gems_init: int = int(Session.get_chests_config().get("readyOpenGems", 24)) if Session != null else 24
	_ready_chest_btn = CcBevelButton.new("MỞ NGAY\n%d NGỌC · T9" % ready_gems_init, "green", 10.0)
	_ready_chest_btn.draw_chest_tier = "ready"
	_ready_chest_btn.set_sparkle(true)
	_ready_chest_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ready_chest_btn.custom_minimum_size = Vector2(200.0, 98.0)
	_ready_chest_btn.add_theme_font_size_override("font_size", 15)
	_ready_chest_btn.pressed.connect(_on_ready_chest_pressed)
	chest_vb.add_child(_ready_chest_btn)

	# CENTER COLUMN: Showcase Window + League Rank Plaque + Giant Octagonal Purple BATTLE Button
	var center_vb: VBoxContainer = VBoxContainer.new()
	center_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_vb.alignment = BoxContainer.ALIGNMENT_END
	center_vb.add_theme_constant_override("separation", 10)
	cols_hb.add_child(center_vb)

	var stage_window: Control = Control.new()
	stage_window.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_window.mouse_filter = Control.MOUSE_FILTER_STOP
	stage_window.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	stage_window.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb: InputEventMouseButton = ev as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					_stage_dragging = true
					_stage_drag_last = mb.position
					_stage_drag_dist = 0.0
				elif _stage_dragging:
					_stage_dragging = false
					if _stage_drag_dist < 12.0:
						var rel_x: float = mb.position.x / maxf(1.0, stage_window.size.x)
						var hero_idx: int = 1 if rel_x < 0.34 else (2 if rel_x > 0.66 else 0)
						_on_showcase_hero_tapped(hero_idx)
		elif ev is InputEventMouseMotion and _stage_dragging:
			var mm: InputEventMouseMotion = ev as InputEventMouseMotion
			var dx: float = mm.position.x - _stage_drag_last.x
			_stage_drag_dist += mm.position.distance_to(_stage_drag_last)
			_stage_drag_last = mm.position
			_pedestal_target_yaw += dx * 0.012
	)
	center_vb.add_child(stage_window)

	# Stone League Rank Banner (tappable -> Ranking) + PvP 1v1 + Quests (with live badge!) + 3D Sandbox Training
	var mid_row: HFlowContainer = HFlowContainer.new()
	mid_row.alignment = FlowContainer.ALIGNMENT_CENTER
	mid_row.add_theme_constant_override("h_separation", 6)
	mid_row.add_theme_constant_override("v_separation", 6)
	center_vb.add_child(mid_row)

	var rank_plaque: Button = Button.new()
	_rank_btn = rank_plaque
	rank_plaque.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rank_plaque.custom_minimum_size = Vector2(156.0, chip_h)
	rank_plaque.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	rank_plaque.add_theme_stylebox_override("normal", ThemeFactory.card_style(Color("#94A3B8"), Color("#292536E8")))
	rank_plaque.add_theme_stylebox_override("hover", ThemeFactory.card_style(Color("#FACC15"), Color("#36304AE8")))
	rank_plaque.add_theme_stylebox_override("pressed", ThemeFactory.card_style(Color("#D4AF37"), Color("#1E1A2BE8")))
	rank_plaque.add_theme_stylebox_override("focus", ThemeFactory.card_style(Color("#38BDF8"), Color("#36304AE8")))
	rank_plaque.pressed.connect(func() -> void:
		if AudioBus != null:
			AudioBus.play_sfx("res://assets/audio/sfx/ui_click.wav", 0.05, -5.0)
		_open_ranking_modal()
	)
	mid_row.add_child(rank_plaque)

	_rank_lbl = Label.new()
	_rank_lbl.text = "Cao Thủ I · Thường"
	_rank_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rank_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rank_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rank_lbl.clip_text = true
	_rank_lbl.add_theme_font_size_override("font_size", 13)
	_rank_lbl.add_theme_color_override("font_color", Color("#F8FAFC"))
	rank_plaque.add_child(_rank_lbl)

	var pvp_btn: CcBevelButton = CcBevelButton.new("🌐 PvP 1v1", "blue", 9.0)
	_pvp_btn = pvp_btn
	pvp_btn.custom_minimum_size = Vector2(98.0, chip_h)
	pvp_btn.add_theme_font_size_override("font_size", 13)
	pvp_btn.pressed.connect(_open_pvp_modal)
	mid_row.add_child(pvp_btn)

	_quests_btn = CcBevelButton.new("NHIỆM VỤ", "amber", 9.0)
	_quests_btn.draw_emblem_kind = "dock_scroll"
	_quests_btn.emblem_align = "left"
	_quests_btn.custom_minimum_size = Vector2(158.0, chip_h)
	_quests_btn.add_theme_font_size_override("font_size", 13)
	_quests_btn.pressed.connect(_open_quests_modal)
	mid_row.add_child(_quests_btn)

	var sandbox_btn: CcBevelButton = CcBevelButton.new("🎯 TẬP LUYỆN", "green", 9.0)
	_sandbox_btn = sandbox_btn
	sandbox_btn.custom_minimum_size = Vector2(114.0, chip_h)
	sandbox_btn.add_theme_font_size_override("font_size", 13)
	sandbox_btn.pressed.connect(_on_sandbox_pressed)
	mid_row.add_child(sandbox_btn)

	# Primary Action Row: Royal Purple "CHIẾN ĐẤU" + Crimson-Gold "CHIẾN DỊCH"
	var battle_row: HBoxContainer = HBoxContainer.new()
	battle_row.alignment = BoxContainer.ALIGNMENT_CENTER
	battle_row.add_theme_constant_override("separation", 12)
	center_vb.add_child(battle_row)

	var battle_btn: CcBevelButton = CcBevelButton.new("CHIẾN ĐẤU", "purple", 22.0)
	battle_btn.rim_width = 4.2
	battle_btn.set_sparkle(true)
	battle_btn.custom_minimum_size = Vector2(246.0, 88.0)
	battle_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	battle_btn.add_theme_font_size_override("font_size", 28)
	battle_btn.pressed.connect(_on_quick_pressed)
	battle_row.add_child(battle_btn)
	btn_quick = battle_btn

	_campaign_btn = CcBevelButton.new("⚔ CHIẾN DỊCH\nẢi 1", "crimson", 16.0)
	_campaign_btn.rim_width = 3.6
	_campaign_btn.set_sheen(true)
	_campaign_btn.custom_minimum_size = Vector2(182.0, 82.0)
	_campaign_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_campaign_btn.add_theme_font_size_override("font_size", 17)
	_campaign_btn.pressed.connect(_on_campaign_pressed)
	battle_row.add_child(_campaign_btn)

	# RIGHT COLUMN: 4 Stacked Illustrated Beveled Plaques matching UI-baseline Lobby 100%!
	var right_vb: VBoxContainer = VBoxContainer.new()
	_right_vb = right_vb
	right_vb.custom_minimum_size = Vector2(232.0, 0.0)
	right_vb.add_theme_constant_override("separation", 10)
	cols_hb.add_child(right_vb)

	var v_crowns_init: int = maxi(1, int(Session.get_chests_config().get("victoryCrowns", 8))) if Session != null else 8
	_vic_chest_btn = CcBevelButton.new("RƯƠNG THẮNG\nMở tại: V 0/%d" % v_crowns_init, "stone", 12.0)
	_vic_chest_btn.draw_chest_tier = "wood"
	_vic_chest_btn.emblem_align = "right"
	_vic_chest_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_vic_chest_btn.custom_minimum_size = Vector2(226.0, 86.0)
	_vic_chest_btn.add_theme_font_size_override("font_size", 15)
	_vic_chest_btn.pressed.connect(_on_victory_chest_pressed)
	right_vb.add_child(_vic_chest_btn)

	var draft_plaque: CcBevelButton = CcBevelButton.new("ĐẤU DRAFT\nMỞ CẤM CHỌN", "amber", 12.0)
	draft_plaque.draw_emblem_kind = "twin_chests"
	draft_plaque.emblem_align = "right"
	draft_plaque.size_flags_vertical = Control.SIZE_EXPAND_FILL
	draft_plaque.custom_minimum_size = Vector2(226.0, 90.0)
	draft_plaque.add_theme_font_size_override("font_size", 16)
	draft_plaque.pressed.connect(_on_draft_pressed)
	right_vb.add_child(draft_plaque)
	btn_draft = draft_plaque

	var store_plaque: CcBevelButton = CcBevelButton.new("CỬA HÀNG", "magenta", 16.0)
	store_plaque.draw_emblem_kind = "treasure_pile"
	store_plaque.emblem_align = "top"
	store_plaque.set_badge("", Color("#DC2626"))
	store_plaque.size_flags_vertical = Control.SIZE_EXPAND_FILL
	store_plaque.custom_minimum_size = Vector2(226.0, 94.0)
	store_plaque.add_theme_font_size_override("font_size", 17)
	store_plaque.pressed.connect(_open_store_modal)
	right_vb.add_child(store_plaque)
	_store_plaque = store_plaque

	var deck_plaque: CcBevelButton = CcBevelButton.new("BỘ BÀI & LÒ RÈN", "magenta", 16.0)
	deck_plaque.draw_emblem_kind = "deck_anvil"
	deck_plaque.emblem_align = "top"
	var hero_cnt_badge: String = str(GameData.heroes_by_id.size()) if GameData != null else "20"
	deck_plaque.set_badge(hero_cnt_badge, Color("#16A34A"))
	deck_plaque.size_flags_vertical = Control.SIZE_EXPAND_FILL
	deck_plaque.custom_minimum_size = Vector2(226.0, 96.0)
	deck_plaque.add_theme_font_size_override("font_size", 16)
	deck_plaque.pressed.connect(_on_deck_pressed)
	right_vb.add_child(deck_plaque)
	btn_deck = deck_plaque

	# Side Drawer Pull Tabs (`>` Clan left at x = 58..90, `<` Event right at x = w-90..w-58 — 32x88 ergonomic pull tabs!)
	var tab_sb: StyleBoxFlat = StyleBoxFlat.new()
	tab_sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	tab_sb.draw_center = false
	tab_sb.set_border_width_all(0)
	tab_sb.content_margin_left = 2.0
	tab_sb.content_margin_right = 2.0
	tab_sb.content_margin_top = 4.0
	tab_sb.content_margin_bottom = 4.0

	var pull_tab_h: float = maxf(88.0, roundf(88.0 * touch_scale))
	var clan_tab: CcBevelButton = CcBevelButton.new("", "blue", 6.0)
	clan_tab.custom_minimum_size = Vector2(32.0, pull_tab_h)
	clan_tab.pressed.connect(_open_clan_drawer)
	root_ui.add_child(clan_tab)
	var clan_glyph: Control = Control.new()
	clan_glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clan_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clan_glyph.draw.connect(func() -> void:
		var f_tab: Font = ThemeFactory.font_bold()
		if f_tab != null:
			var by: float = clan_glyph.size.y * 0.5 + 6.5 + (2.0 if clan_tab.button_pressed else 0.0)
			clan_glyph.draw_string(f_tab, Vector2(0.0, by + 2.0), ">", HORIZONTAL_ALIGNMENT_CENTER, clan_glyph.size.x, 18, Color(0.0, 0.0, 0.0, 0.68))
			clan_glyph.draw_string_outline(f_tab, Vector2(0.0, by), ">", HORIZONTAL_ALIGNMENT_CENTER, clan_glyph.size.x, 18, 5, Color("#09070F"))
			clan_glyph.draw_string(f_tab, Vector2(0.0, by), ">", HORIZONTAL_ALIGNMENT_CENTER, clan_glyph.size.x, 18, Color("#FEF9C3") if clan_tab.is_hovered() else Color("#FFFFFF"))
	)
	clan_tab.add_child(clan_glyph)
	for st_k: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		clan_tab.add_theme_stylebox_override(st_k, tab_sb)
	clan_tab.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	clan_tab.offset_left = 58.0
	clan_tab.offset_right = 90.0
	clan_tab.offset_top = -pull_tab_h * 0.5
	clan_tab.offset_bottom = pull_tab_h * 0.5
	clan_tab.size = Vector2(32.0, pull_tab_h)
	_clan_tab = clan_tab

	var event_tab: CcBevelButton = CcBevelButton.new("", "purple", 6.0)
	event_tab.set_badge("!", Color("#DC2626"))
	event_tab.custom_minimum_size = Vector2(32.0, pull_tab_h)
	event_tab.pressed.connect(_open_event_drawer)
	root_ui.add_child(event_tab)
	var event_glyph: Control = Control.new()
	event_glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	event_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	event_glyph.draw.connect(func() -> void:
		var f_tab: Font = ThemeFactory.font_bold()
		if f_tab != null:
			var y_off: float = 10.5 if event_tab.badge_text != "" else 6.5
			var by: float = event_glyph.size.y * 0.5 + y_off + (2.0 if event_tab.button_pressed else 0.0)
			event_glyph.draw_string(f_tab, Vector2(0.0, by + 2.0), "<", HORIZONTAL_ALIGNMENT_CENTER, event_glyph.size.x, 18, Color(0.0, 0.0, 0.0, 0.68))
			event_glyph.draw_string_outline(f_tab, Vector2(0.0, by), "<", HORIZONTAL_ALIGNMENT_CENTER, event_glyph.size.x, 18, 5, Color("#09070F"))
			event_glyph.draw_string(f_tab, Vector2(0.0, by), "<", HORIZONTAL_ALIGNMENT_CENTER, event_glyph.size.x, 18, Color("#FEF9C3") if event_tab.is_hovered() else Color("#FFFFFF"))
	)
	event_tab.add_child(event_glyph)
	for st_k: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		event_tab.add_theme_stylebox_override(st_k, tab_sb)
	event_tab.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	event_tab.offset_left = -90.0
	event_tab.offset_right = -58.0
	event_tab.offset_top = -pull_tab_h * 0.5
	event_tab.offset_bottom = pull_tab_h * 0.5
	event_tab.size = Vector2(32.0, pull_tab_h)
	_event_tab = event_tab

	# BOTTOM DOCK: Raised Bronze-and-Gold Trapezoid Pedestal + 6 Illustrated 3D Emblem Buttons!
	var dock_center: HBoxContainer = HBoxContainer.new()
	dock_center.alignment = BoxContainer.ALIGNMENT_CENTER
	dock_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vb.add_child(dock_center)

	var dock_btn_h: float = maxf(62.0, roundf(62.0 * touch_scale))
	var dock_wrap: Control = Control.new()
	_dock_wrap = dock_wrap
	dock_wrap.custom_minimum_size = Vector2(548.0, dock_btn_h + 12.0)
	dock_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock_wrap.draw.connect(func() -> void:
		var ds: Vector2 = dock_wrap.size
		var trap: PackedVector2Array = PackedVector2Array([
			Vector2(20.0, 0.0),
			Vector2(ds.x - 20.0, 0.0),
			Vector2(ds.x + 12.0, ds.y + 4.0),
			Vector2(-12.0, ds.y + 4.0),
		])
		dock_wrap.draw_colored_polygon(CcDraw.shift_poly(trap, Vector2(0, 3)), Color(0, 0, 0, 0.68))
		CcDraw.draw_grad_poly(dock_wrap, trap, Color("#9A7449"), Color("#3A2718"))
		dock_wrap.draw_line(Vector2(22.0, 2.0), Vector2(ds.x - 22.0, 2.0), Color(1, 1, 1, 0.32), 2.0)
		dock_wrap.draw_polyline(CcDraw.close_polyline(trap), Color("#FACC15"), 2.6, true)
		CcDraw.draw_rivet(dock_wrap, Vector2(28.0, 9.0), 3.6, true)
		CcDraw.draw_rivet(dock_wrap, Vector2(ds.x - 28.0, 9.0), 3.6, true)
		# Royal purple magic base glow line (exact UI-baseline bottom border!)
		dock_wrap.draw_line(Vector2(-140.0, ds.y + 5.0), Vector2(ds.x + 140.0, ds.y + 5.0), Color("#7C3AED"), 3.8)
	)
	dock_center.add_child(dock_wrap)

	var dock_hb: HBoxContainer = HBoxContainer.new()
	dock_hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dock_hb.offset_top = 4.0
	dock_hb.offset_bottom = -4.0
	dock_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	dock_hb.add_theme_constant_override("separation", 8)
	dock_wrap.add_child(dock_hb)

	_dock_btns.clear()
	var dock_items: Array[Array] = [
		["dock_mail", "THƯ", Callable(self, "_open_news_modal")],
		["dock_target", "NHIỆM VỤ", Callable(self, "_open_quests_modal")],
		["dock_clan", "BANG", Callable(self, "_open_clan_drawer")],
		["dock_scroll", "TỘC HỆ", Callable(self, "_open_codex_modal")],
		["dock_shop", "SHOP", Callable(self, "_open_store_modal")],
		["dock_trophy", "XẾP HẠNG", Callable(self, "_open_ranking_modal")],
	]
	for item: Array in dock_items:
		var db: CcBevelButton = CcBevelButton.new(str(item[1]), "ivory", 9.0)
		db.draw_emblem_kind = str(item[0])
		db.emblem_align = "center"
		db.custom_minimum_size = Vector2(78.0, dock_btn_h)
		db.add_theme_font_size_override("font_size", 11)
		db.pressed.connect(item[2] as Callable)
		dock_hb.add_child(db)
		_dock_btns.append(db)
		if str(item[0]) == "dock_target":
			_dock_event_btn = db

	_modal_layer = Control.new()
	_modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ui.add_child(_modal_layer)

	_card_tooltip = CardTooltip.new()
	_card_tooltip.header_ref = _header
	root_ui.add_child(_card_tooltip)

	_fx_overlay = Control.new()
	_fx_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_overlay.z_index = 99
	root_ui.add_child(_fx_overlay)

	if not root_ui.resized.is_connected(_apply_hub_responsive_layout):
		root_ui.resized.connect(_apply_hub_responsive_layout)
	var vp: Viewport = get_viewport()
	if vp != null and not vp.size_changed.is_connected(_apply_hub_responsive_layout):
		vp.size_changed.connect(_apply_hub_responsive_layout)
	_apply_hub_responsive_layout()


func _apply_hub_responsive_layout() -> void:
	if root_ui == null:
		return
	var vp_sz: Vector2 = root_ui.size if root_ui.size.x > 200.0 else (root_ui.get_viewport_rect().size if root_ui.is_inside_tree() else Vector2(1280.0, 720.0))
	var compact: bool = vp_sz.x < 1220.0
	var touch_scale: float = _mobile_touch_scale()
	var chip_h: float = maxf(44.0, roundf(44.0 * touch_scale))
	var pull_tab_h: float = maxf(88.0, roundf(88.0 * touch_scale))
	var dock_btn_h: float = maxf(62.0, roundf(62.0 * touch_scale))

	var safe_l: float = 0.0
	var safe_r: float = 0.0
	var safe_t: float = 0.0
	var safe_b: float = 0.0
	if OS.has_feature("mobile"):
		var safe_r2: Rect2 = Rect2(DisplayServer.get_display_safe_area())
		var win_sz: Vector2i = DisplayServer.window_get_size()
		if win_sz.x > 1 and win_sz.y > 1 and safe_r2.size.x > 1.0:
			var win_r2: Rect2 = Rect2(Vector2(DisplayServer.window_get_position()), Vector2(win_sz))
			var inner: Rect2 = safe_r2.intersection(win_r2)
			if inner.size.x > 1.0 and inner.size.y > 1.0:
				var sx: float = vp_sz.x / float(win_sz.x)
				var sy: float = vp_sz.y / float(win_sz.y)
				safe_l = clampf((inner.position.x - win_r2.position.x) * sx, 0.0, 96.0)
				safe_r = clampf((win_r2.end.x - inner.end.x) * sx, 0.0, 96.0)
				safe_t = clampf((inner.position.y - win_r2.position.y) * sy, 0.0, 64.0)
				safe_b = clampf((win_r2.end.y - inner.end.y) * sy, 0.0, 48.0)

	var pad_l: float = maxf(58.0, safe_l + 16.0)
	var pad_r: float = maxf(58.0, safe_r + 16.0)
	var hub_margin_l: int = int(roundf(pad_l + (36.0 if not compact else 36.0)))
	var hub_margin_r: int = int(roundf(pad_r + (36.0 if not compact else 36.0)))
	var hub_margin_t: int = maxi(72, int(roundf(safe_t + 62.0)))
	var hub_margin_b: int = maxi(10, int(roundf(safe_b + 8.0)))

	if _lobby_hub_container != null:
		_lobby_hub_container.add_theme_constant_override("margin_left", hub_margin_l)
		_lobby_hub_container.add_theme_constant_override("margin_right", hub_margin_r)
		_lobby_hub_container.add_theme_constant_override("margin_top", hub_margin_t)
		_lobby_hub_container.add_theme_constant_override("margin_bottom", hub_margin_b)

	if _clan_tab != null:
		_clan_tab.custom_minimum_size = Vector2(32.0, pull_tab_h)
		_clan_tab.offset_left = pad_l
		_clan_tab.offset_right = pad_l + 32.0
		_clan_tab.offset_top = -pull_tab_h * 0.5
		_clan_tab.offset_bottom = pull_tab_h * 0.5
		_clan_tab.size = Vector2(32.0, pull_tab_h)
	if _event_tab != null:
		_event_tab.custom_minimum_size = Vector2(32.0, pull_tab_h)
		_event_tab.offset_left = -(pad_r + 32.0)
		_event_tab.offset_right = -pad_r
		_event_tab.offset_top = -pull_tab_h * 0.5
		_event_tab.offset_bottom = pull_tab_h * 0.5
		_event_tab.size = Vector2(32.0, pull_tab_h)

	if _cols_hb != null:
		_cols_hb.add_theme_constant_override("separation", 8 if compact else 12)
	if _chest_rack != null:
		_chest_rack.custom_minimum_size.x = 200.0 if compact else 226.0
	for sb: CcBevelButton in _chest_slot_btns:
		if sb != null:
			sb.custom_minimum_size.x = 180.0 if compact else 200.0
	if _ready_chest_btn != null:
		_ready_chest_btn.custom_minimum_size.x = 180.0 if compact else 200.0
	if _right_vb != null:
		_right_vb.custom_minimum_size.x = 204.0 if compact else 232.0
	var right_w: float = 200.0 if compact else 226.0
	for rb: Button in [_vic_chest_btn, btn_draft, _store_plaque, btn_deck]:
		if rb != null:
			rb.custom_minimum_size.x = right_w

	if _rank_btn != null:
		_rank_btn.custom_minimum_size = Vector2(144.0 if compact else 156.0, chip_h)
	if _pvp_btn != null:
		_pvp_btn.custom_minimum_size = Vector2(96.0 if compact else 100.0, chip_h)
	if _quests_btn != null:
		_quests_btn.custom_minimum_size = Vector2(138.0 if compact else 148.0, chip_h)
	if _sandbox_btn != null:
		_sandbox_btn.custom_minimum_size = Vector2(110.0 if compact else 116.0, chip_h)
	if _dock_wrap != null:
		_dock_wrap.custom_minimum_size = Vector2(532.0 if compact else 548.0, dock_btn_h + 12.0)
	for db: CcBevelButton in _dock_btns:
		if db != null:
			db.custom_minimum_size = Vector2(76.0 if compact else 78.0, dock_btn_h)


func _refresh_data() -> void:
	if _header != null:
		_header.refresh_from_session()
	if Session == null:
		return
	var data: Dictionary = Session.save_data
	var diff_val: String = str((data.get("settings", {}) as Dictionary).get("difficulty", "normal"))
	var diff_vi: String = "Dễ" if diff_val == "story" else ("Khó" if diff_val == "hard" else "Thường")
	var rank_tier: Dictionary = Session.get_rank_tier_for_points()
	var rank_name: String = str(rank_tier.get("name", "Cao Thủ"))
	if _rank_lbl != null:
		_rank_lbl.text = "%s · AI %s" % [rank_name, diff_vi]
	var vprog: Dictionary = Session.get_victory_crown_progress()
	var v_crowns_cur: int = int(vprog.get("crowns", 1))
	var v_crowns_tgt: int = int(vprog.get("target", 8))
	var v_ready: bool = bool(vprog.get("ready", false))
	if _vic_chest_btn != null:
		if v_ready:
			_vic_chest_btn.text = "RƯƠNG THẮNG\nSẴN SÀNG MỞ!"
			_vic_chest_btn.draw_chest_tier = "ready"
			_vic_chest_btn.configure("green")
			_vic_chest_btn.set_sparkle(true)
			_vic_chest_btn.set_badge("!", Color("#DC2626"))
		else:
			_vic_chest_btn.text = "RƯƠNG THẮNG\nMở tại: V %d/%d" % [v_crowns_cur, v_crowns_tgt]
			_vic_chest_btn.draw_chest_tier = "wood"
			_vic_chest_btn.configure("stone")
			_vic_chest_btn.set_sparkle(false)
			_vic_chest_btn.set_badge("", Color("#DC2626"))
	var q_claimable: int = Session.claimable_quest_count()
	var badge_str: String = str(q_claimable) if q_claimable > 0 else ""
	if _quests_btn != null:
		_quests_btn.set_badge(badge_str, Color("#16A34A"))
		_quests_btn.set_sparkle(q_claimable > 0)
	if _dock_event_btn != null:
		_dock_event_btn.set_badge(badge_str, Color("#DC2626"))
	if _event_tab != null:
		var ev_cnt: int = Session.claimable_event_count()
		_event_tab.set_badge(str(ev_cnt) if ev_cnt > 0 else "", Color("#DC2626"))
		_event_tab.set_sparkle(ev_cnt > 0)
	if _store_plaque != null:
		var v_alert_st: Dictionary = Session.get_vault_state()
		var store_alert: bool = bool(v_alert_st.get("canCrack", v_alert_st.get("crackable", false)))
		_store_plaque.set_badge("!" if store_alert else "", Color("#DC2626"))
	if _campaign_btn != null:
		var c_prog: Dictionary = Session.campaign_progress()
		var unlocked_st: int = clampi(int(c_prog.get("unlocked", 1)), 1, 10)
		_campaign_btn.text = "⚔ CHIẾN DỊCH\nẢi %d" % unlocked_st
		_campaign_btn.set_badge("!" if Session.daily_available() else "", Color("#F59E0B"))
		_campaign_btn.queue_redraw()
	var castle_lv: int = Session.get_castle_level()
	if _ready_chest_btn != null:
		var r_gems: int = int(Session.get_chests_config().get("readyOpenGems", 24))
		_ready_chest_btn.text = "MỞ NGAY\n%d NGỌC · T%d" % [r_gems, castle_lv]
		_ready_chest_btn.configure("green")
		_ready_chest_btn.set_sparkle(true)
		_ready_chest_btn.queue_redraw()
	if btn_deck is CcBevelButton and GameData != null:
		(btn_deck as CcBevelButton).set_badge(str(GameData.heroes_by_id.size()), Color("#16A34A"))
	_refresh_chest_slots()


func _on_content_reloaded(_rev: int = -1) -> void:
	_clear_modals()
	_setup_env()
	_build_3d_stage()
	_refresh_data()


func _set_hub_background_interactive(enabled: bool) -> void:
	var focus_mode_rec: Control.FocusBehaviorRecursive = Control.FOCUS_BEHAVIOR_INHERITED if enabled else Control.FOCUS_BEHAVIOR_DISABLED
	var mouse_mode_rec: Control.MouseBehaviorRecursive = Control.MOUSE_BEHAVIOR_INHERITED if enabled else Control.MOUSE_BEHAVIOR_DISABLED
	if _lobby_hub_container != null:
		if enabled:
			_lobby_hub_container.visible = true
		_lobby_hub_container.focus_behavior_recursive = focus_mode_rec
		_lobby_hub_container.mouse_behavior_recursive = mouse_mode_rec
	if _clan_tab != null:
		_clan_tab.visible = enabled
		_clan_tab.focus_behavior_recursive = focus_mode_rec
	if _event_tab != null:
		_event_tab.visible = enabled
		_event_tab.focus_behavior_recursive = focus_mode_rec
	if _header != null:
		_header.focus_behavior_recursive = focus_mode_rec
		_header.mouse_behavior_recursive = mouse_mode_rec


static func _is_backdrop_dismiss_input(ev: InputEvent) -> bool:
	if ev is InputEventMouseButton:
		var mb: InputEventMouseButton = ev as InputEventMouseButton
		return mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	if ev is InputEventScreenTouch:
		return (ev as InputEventScreenTouch).pressed
	return false


static func _bind_horizontal_swipe(targets: Array[Control], on_swipe_dx: Callable) -> void:
	if not on_swipe_dx.is_valid():
		return
	var state: Dictionary = {
		"down": false,
		"start": Vector2.ZERO,
		"last": Vector2.ZERO,
	}
	for ctrl: Control in targets:
		if ctrl == null or not is_instance_valid(ctrl):
			continue
		if ctrl.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
		var cap_ctrl: Control = ctrl
		cap_ctrl.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton:
				var mb: InputEventMouseButton = ev as InputEventMouseButton
				if mb.button_index != MOUSE_BUTTON_LEFT:
					return
				var gpos: Vector2 = cap_ctrl.get_global_transform_with_canvas() * mb.position
				if mb.pressed:
					state["down"] = true
					state["start"] = gpos
					state["last"] = gpos
				elif bool(state["down"]):
					state["down"] = false
					var d: Vector2 = gpos - (state["start"] as Vector2)
					if absf(d.x) >= 48.0 and absf(d.x) > absf(d.y) * 1.15:
						on_swipe_dx.call(d.x)
			elif ev is InputEventMouseMotion and bool(state["down"]):
				var mm: InputEventMouseMotion = ev as InputEventMouseMotion
				state["last"] = cap_ctrl.get_global_transform_with_canvas() * mm.position
			elif ev is InputEventScreenTouch:
				var st: InputEventScreenTouch = ev as InputEventScreenTouch
				if st.index != 0:
					return
				var gpos_t: Vector2 = cap_ctrl.get_global_transform_with_canvas() * st.position
				if st.pressed:
					state["down"] = true
					state["start"] = gpos_t
					state["last"] = gpos_t
				elif bool(state["down"]):
					state["down"] = false
					var end_p: Vector2 = gpos_t
					if end_p.is_equal_approx(state["start"] as Vector2):
						end_p = state["last"] as Vector2
					var dt_v: Vector2 = end_p - (state["start"] as Vector2)
					if absf(dt_v.x) >= 48.0 and absf(dt_v.x) > absf(dt_v.y) * 1.15:
						on_swipe_dx.call(dt_v.x)
			elif ev is InputEventScreenDrag and bool(state["down"]):
				var sd: InputEventScreenDrag = ev as InputEventScreenDrag
				if sd.index == 0:
					state["last"] = cap_ctrl.get_global_transform_with_canvas() * sd.position
		)


func _clear_modals() -> void:
	_timed_chest_modal_lbl = null
	_timed_chest_modal_slot = -1
	_timed_chest_speedup_btn = null
	_store_deals_rib = null
	_active_modal_panel = null
	_store_deal_cards.clear()
	_store_pack_cards.clear()
	_open_chest_visual = null
	_chest_halo_visuals.clear()
	_chest_3d_ceremony_active = false
	_chest_3d_slot_idx = -1
	if _chest_rig_3d != null and is_instance_valid(_chest_rig_3d):
		_chest_rig_3d.visible = false
		_chest_rig_3d.queue_free()
	_chest_rig_3d = null
	if _monument_3d != null and is_instance_valid(_monument_3d):
		_monument_3d.visible = true
	for hm: HeroModel in _showcase_models:
		if is_instance_valid(hm):
			hm.visible = true
	_set_hub_background_interactive(true)
	if _modal_layer != null:
		for ch: Node in _modal_layer.get_children():
			ch.queue_free()


func _make_modal_shell(title_txt: String, box_size: Vector2 = Vector2(760.0, 480.0)) -> VBoxContainer:
	_clear_modals()
	_set_hub_background_interactive(false)
	var touch_scale: float = _mobile_touch_scale()
	var close_sz: float = maxf(46.0, roundf(46.0 * touch_scale))
	var is_instant_qa: bool = (QA != null and QA.active) or DisplayServer.get_name() == "headless"

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.07, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if _is_backdrop_dismiss_input(ev):
			_clear_modals()
	)
	_modal_layer.add_child(dim)

	var cc: CenterContainer = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_layer.add_child(cc)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = box_size
	panel.add_theme_stylebox_override("panel", ThemeFactory.violet_modal_style())
	cc.add_child(panel)
	_active_modal_panel = panel

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var top_hb: HBoxContainer = HBoxContainer.new()
	vb.add_child(top_hb)
	var rib: CcRibbonHeader = CcRibbonHeader.new(title_txt, "gold")
	rib.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(rib)
	var xb: CcBevelButton = ThemeFactory.make_close_button(_clear_modals, Vector2(close_sz, close_sz))
	top_hb.add_child(xb)

	panel.pivot_offset = box_size * 0.5
	if not is_instant_qa:
		panel.scale = Vector2(0.86, 0.86)
		panel.create_tween().tween_property(panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		panel.scale = Vector2.ONE
	if xb.is_inside_tree():
		xb.call_deferred("grab_focus")
	return vb


func _draw_chest_sanctum_vignette(vig: Control) -> void:
	var s: Vector2 = vig.size
	if s.x <= 2.0 or s.y <= 2.0:
		return
	var c: Vector2 = Vector2(s.x * 0.5, s.y * 0.48)
	var rx_max: float = s.x * 0.74
	var ry_max: float = s.y * 0.74
	var rings: int = 10
	var segs: int = 36
	var center_alpha: float = 0.10 if _chest_3d_ceremony_active else 0.30
	var col_center: Color = Color(0.05, 0.03, 0.11, center_alpha)
	var col_edge: Color = Color(0.03, 0.02, 0.08, 0.86)
	for r_i: int in range(rings):
		var t0: float = float(r_i) / float(rings)
		var t1: float = float(r_i + 1) / float(rings)
		var u0: float = smoothstep(0.0, 1.0, t0)
		var u1: float = smoothstep(0.0, 1.0, t1)
		var c0: Color = col_center.lerp(col_edge, u0)
		var c1: Color = col_center.lerp(col_edge, u1)
		for s_i: int in range(segs):
			var a0: float = float(s_i) * TAU / float(segs)
			var a1: float = float(s_i + 1) * TAU / float(segs)
			var dir0: Vector2 = Vector2(cos(a0) * rx_max, sin(a0) * ry_max)
			var dir1: Vector2 = Vector2(cos(a1) * rx_max, sin(a1) * ry_max)
			if r_i == 0:
				vig.draw_polygon(
					PackedVector2Array([c, c + dir0 * t1, c + dir1 * t1]),
					PackedColorArray([c0, c1, c1]),
				)
			else:
				vig.draw_polygon(
					PackedVector2Array([c + dir0 * t0, c + dir0 * t1, c + dir1 * t1, c + dir1 * t0]),
					PackedColorArray([c0, c1, c1, c0]),
				)


func _draw_rarity_god_rays(ctrl: Control, halo_col: Color, radius: float, phase_off: float = 0.0) -> void:
	var c: Vector2 = ctrl.size * 0.5
	ctrl.draw_circle(c, radius * 1.10, Color(halo_col.r, halo_col.g, halo_col.b, 0.16))
	ctrl.draw_circle(c, radius * 0.84, Color(halo_col.r, halo_col.g, halo_col.b, 0.30))

	var rot: float = _time_acc * 0.65 + phase_off
	var core_col: Color = halo_col.lightened(0.35)
	for beam_i: int in range(12):
		var is_primary: bool = (beam_i % 2 == 0)
		var ang: float = rot + float(beam_i) * (TAU / 12.0)
		var half_w: float = 0.084 if is_primary else 0.056
		var r_in: float = radius * 0.16
		var r_out: float = radius * (1.30 if is_primary else 1.08)
		var in_col: Color = Color(core_col.r, core_col.g, core_col.b, 0.44 if is_primary else 0.28)
		var out_col: Color = Color(halo_col.r, halo_col.g, halo_col.b, 0.0)
		var p_in_l: Vector2 = c + Vector2(cos(ang - half_w * 0.45), sin(ang - half_w * 0.45)) * r_in
		var p_in_r: Vector2 = c + Vector2(cos(ang + half_w * 0.45), sin(ang + half_w * 0.45)) * r_in
		var p_out_r: Vector2 = c + Vector2(cos(ang + half_w), sin(ang + half_w)) * r_out
		var p_out_l: Vector2 = c + Vector2(cos(ang - half_w), sin(ang - half_w)) * r_out
		ctrl.draw_polygon(
			PackedVector2Array([p_in_l, p_in_r, p_out_r, p_out_l]),
			PackedColorArray([in_col, in_col, out_col, out_col]),
		)

	var spark_base: Color = halo_col.lightened(0.55)
	for sp_i: int in range(8):
		var sp_ang: float = -rot * 0.78 + float(sp_i) * (TAU / 8.0) + 0.24
		var twk: float = 0.58 + 0.42 * sin(_time_acc * 4.4 + float(sp_i) * 1.65 + phase_off)
		var orbit_r: float = radius * (0.96 + 0.14 * float(sp_i % 2))
		var sc: Vector2 = c + Vector2(cos(sp_ang), sin(sp_ang)) * orbit_r
		var dy: float = 7.2 * twk
		var dx: float = 4.0 * twk
		var diamond: PackedVector2Array = PackedVector2Array([
			sc + Vector2(0.0, -dy),
			sc + Vector2(dx, 0.0),
			sc + Vector2(0.0, dy),
			sc + Vector2(-dx, 0.0),
		])
		ctrl.draw_colored_polygon(diamond, Color(spark_base.r, spark_base.g, spark_base.b, 0.86 * twk))
		ctrl.draw_circle(sc, 1.6 * twk, Color(1.0, 1.0, 1.0, 0.92 * twk))


func _spawn_chest_ceremony_rig(reset_slot_idx: int, instant_open: bool) -> Node3D:
	if _chest_rig_3d != null and is_instance_valid(_chest_rig_3d):
		_chest_rig_3d.queue_free()
		_chest_rig_3d = null

	var hull_col: Color = Color("#23103A")
	var trim_col: Color = Color("#FACC15")
	var trim_metal: float = 0.90
	var trim_rough: float = 0.20
	var trim_emit: float = 0.28
	var gem_col: Color = Color("#E879F9")
	var aura_col: Color = Color("#F0ABFC")
	var liner_col: Color = Color("#581C87")

	if reset_slot_idx == -2:
		# Victory: rich mahogany & burnished bronze
		hull_col = Color("#4A2012")
		trim_col = Color("#C28240")
		trim_metal = 0.84
		trim_rough = 0.26
		trim_emit = 0.16
		gem_col = Color("#F59E0B")
		aura_col = Color("#FDE68A")
		liner_col = Color("#7C2D12")
	elif reset_slot_idx == 0:
		# Silver: dark slate, forged iron/silver & sapphire
		hull_col = Color("#263142")
		trim_col = Color("#CBD5E1")
		trim_metal = 0.92
		trim_rough = 0.20
		trim_emit = 0.14
		gem_col = Color("#38BDF8")
		aura_col = Color("#93C5FD")
		liner_col = Color("#1E3A5F")
	elif reset_slot_idx == 1:
		# Gold: crimson-ebony & mirror-gold
		hull_col = Color("#3A0E1B")
		trim_col = Color("#F59E0B")
		trim_metal = 0.94
		trim_rough = 0.16
		trim_emit = 0.26
		gem_col = Color("#EF4444")
		aura_col = Color("#FDE047")
		liner_col = Color("#7F1D1D")
	else:
		# Magic (2 / -1): amethyst-obsidian, royal-gold & magenta
		hull_col = Color("#23103A")
		trim_col = Color("#FACC15")
		trim_metal = 0.92
		trim_rough = 0.18
		trim_emit = 0.30
		gem_col = Color("#E879F9")
		aura_col = Color("#F5D0FE")
		liner_col = Color("#581C87")

	var hull_mat: StandardMaterial3D = StandardMaterial3D.new()
	hull_mat.albedo_color = hull_col
	hull_mat.metallic = 0.24
	hull_mat.roughness = 0.42

	var trim_mat: StandardMaterial3D = StandardMaterial3D.new()
	trim_mat.albedo_color = trim_col
	trim_mat.metallic = trim_metal
	trim_mat.roughness = trim_rough
	trim_mat.emission_enabled = true
	trim_mat.emission = trim_col.darkened(0.28)
	trim_mat.emission_energy_multiplier = trim_emit

	var liner_mat: StandardMaterial3D = StandardMaterial3D.new()
	liner_mat.albedo_color = liner_col.darkened(0.22)
	liner_mat.metallic = 0.15
	liner_mat.roughness = 0.68
	liner_mat.emission_enabled = true
	liner_mat.emission = aura_col.darkened(0.45)
	liner_mat.emission_energy_multiplier = 0.16

	var ingot_mat: StandardMaterial3D = StandardMaterial3D.new()
	ingot_mat.albedo_color = Color("#FACC15")
	ingot_mat.metallic = 0.92
	ingot_mat.roughness = 0.18
	ingot_mat.emission_enabled = true
	ingot_mat.emission = Color("#B45309")
	ingot_mat.emission_energy_multiplier = 0.20

	var crevice_mat: StandardMaterial3D = StandardMaterial3D.new()
	crevice_mat.albedo_color = Color("#2A1605")
	crevice_mat.metallic = 0.52
	crevice_mat.roughness = 0.66

	var gold_bed_mat: StandardMaterial3D = StandardMaterial3D.new()
	gold_bed_mat.albedo_color = Color("#92400E")
	gold_bed_mat.metallic = 0.82
	gold_bed_mat.roughness = 0.32

	var dais_stone_mat: StandardMaterial3D = StandardMaterial3D.new()
	dais_stone_mat.albedo_color = Color("#352E44")
	dais_stone_mat.roughness = 0.58

	var dais_gold_mat: StandardMaterial3D = StandardMaterial3D.new()
	dais_gold_mat.albedo_color = Color("#D4AF37")
	dais_gold_mat.metallic = 0.88
	dais_gold_mat.roughness = 0.24

	var rig: Node3D = Node3D.new()
	rig.name = "RoyalTreasureChest3D"
	rig.position = Vector3(0.0, 0.20, 2.65)
	rig.rotation_degrees = Vector3(6.0, 0.0, 0.0)
	rig.scale = Vector3.ONE * 0.78
	stage.add_child(rig)
	_chest_rig_3d = rig

	var z_mid: float = -0.09
	var depth_d: float = 0.56 # spans [-0.37, +0.19], matching rear hinge at z = -0.37
	var z_front: float = z_mid + depth_d * 0.5

	# 0. Stepped 3D Volcanic-Stone & Forged-Gold Chest Dais Plinth (level on Sanctum carpet y = 0.055..0.20m)
	var dais_root: Node3D = Node3D.new()
	dais_root.name = "ChestDaisPlinth"
	dais_root.rotation_degrees = Vector3(-6.0, 0.0, 0.0)
	rig.add_child(dais_root)

	var dais_lower: MeshInstance3D = MeshInstance3D.new()
	var dl_m: BoxMesh = BoxMesh.new()
	dl_m.size = Vector3(1.42, 0.10, depth_d + 0.34)
	dais_lower.mesh = dl_m
	dais_lower.position = Vector3(0.0, -0.135, z_mid)
	dais_lower.material_override = dais_stone_mat
	dais_root.add_child(dais_lower)

	var dais_collar: MeshInstance3D = MeshInstance3D.new()
	var dc_m: BoxMesh = BoxMesh.new()
	dc_m.size = Vector3(1.30, 0.055, depth_d + 0.22)
	dais_collar.mesh = dc_m
	dais_collar.position = Vector3(0.0, -0.058, z_mid)
	dais_collar.material_override = dais_gold_mat
	dais_root.add_child(dais_collar)

	var dais_pad: MeshInstance3D = MeshInstance3D.new()
	var dp_m: BoxMesh = BoxMesh.new()
	dp_m.size = Vector3(1.18, 0.036, depth_d + 0.12)
	dais_pad.mesh = dp_m
	dais_pad.position = Vector3(0.0, -0.015, z_mid)
	dais_pad.material_override = dais_stone_mat
	dais_root.add_child(dais_pad)

	# 1. ChestBase (beveled hull, 4 corner metal straps, plinth molding, front heraldic lock escutcheon + faceted gem, 8 rivets)
	var chest_base: Node3D = Node3D.new()
	chest_base.name = "ChestBase"
	rig.add_child(chest_base)

	var plinth_foot: MeshInstance3D = MeshInstance3D.new()
	var pf_m: BoxMesh = BoxMesh.new()
	pf_m.size = Vector3(1.12, 0.07, depth_d + 0.08)
	plinth_foot.mesh = pf_m
	plinth_foot.position = Vector3(0.0, 0.035, z_mid)
	plinth_foot.material_override = trim_mat
	chest_base.add_child(plinth_foot)

	var plinth_step: MeshInstance3D = MeshInstance3D.new()
	var ps_m: BoxMesh = BoxMesh.new()
	ps_m.size = Vector3(1.06, 0.05, depth_d + 0.03)
	plinth_step.mesh = ps_m
	plinth_step.position = Vector3(0.0, 0.085, z_mid)
	plinth_step.material_override = hull_mat
	chest_base.add_child(plinth_step)

	var hull_core: MeshInstance3D = MeshInstance3D.new()
	var hc_m: BoxMesh = BoxMesh.new()
	hc_m.size = Vector3(1.00, 0.40, depth_d)
	hull_core.mesh = hc_m
	hull_core.position = Vector3(0.0, 0.29, z_mid)
	hull_core.material_override = hull_mat
	chest_base.add_child(hull_core)

	var upper_lip: MeshInstance3D = MeshInstance3D.new()
	var ul_m: BoxMesh = BoxMesh.new()
	ul_m.size = Vector3(1.08, 0.055, depth_d + 0.05)
	upper_lip.mesh = ul_m
	upper_lip.position = Vector3(0.0, 0.50, z_mid)
	upper_lip.material_override = trim_mat
	chest_base.add_child(upper_lip)

	var mid_band: MeshInstance3D = MeshInstance3D.new()
	var mb_m: BoxMesh = BoxMesh.new()
	mb_m.size = Vector3(1.05, 0.05, depth_d + 0.03)
	mid_band.mesh = mb_m
	mid_band.position = Vector3(0.0, 0.28, z_mid)
	mid_band.material_override = trim_mat
	chest_base.add_child(mid_band)

	# 4 corner metal straps
	for sx_s: float in [-1.0, 1.0]:
		for sz_s: float in [-1.0, 1.0]:
			var strap: MeshInstance3D = MeshInstance3D.new()
			var st_m: BoxMesh = BoxMesh.new()
			st_m.size = Vector3(0.09, 0.46, 0.09)
			strap.mesh = st_m
			strap.position = Vector3(sx_s * 0.50, 0.28, z_mid + sz_s * (depth_d * 0.5))
			strap.material_override = trim_mat
			chest_base.add_child(strap)

	# Front heraldic lock escutcheon + faceted gem
	var lock_plate: MeshInstance3D = MeshInstance3D.new()
	var lp_m: BoxMesh = BoxMesh.new()
	lp_m.size = Vector3(0.22, 0.18, 0.05)
	lock_plate.mesh = lp_m
	lock_plate.position = Vector3(0.0, 0.36, z_front + 0.025)
	lock_plate.material_override = trim_mat
	chest_base.add_child(lock_plate)

	var lock_tip: MeshInstance3D = MeshInstance3D.new()
	var lt_m: PrismMesh = PrismMesh.new()
	lt_m.size = Vector3(0.22, 0.10, 0.05)
	lock_tip.mesh = lt_m
	lock_tip.rotation_degrees = Vector3(0.0, 0.0, 180.0)
	lock_tip.position = Vector3(0.0, 0.22, z_front + 0.025)
	lock_tip.material_override = trim_mat
	chest_base.add_child(lock_tip)

	var lock_gem: MeshInstance3D = MeshInstance3D.new()
	lock_gem.mesh = _make_bipyramid_mesh(0.058, 0.078, 0.042, 8)
	lock_gem.position = Vector3(0.0, 0.34, z_front + 0.058)
	lock_gem.material_override = _make_crystal_gem_material(gem_col, 0.95)
	chest_base.add_child(lock_gem)

	# 8 metallic rivets across front straps
	var rivet_mesh: SphereMesh = SphereMesh.new()
	rivet_mesh.radius = 0.024
	rivet_mesh.height = 0.048
	for rx_s: float in [-1.0, 1.0]:
		for ry_v: float in [0.14, 0.24, 0.36, 0.45]:
			var rv_mi: MeshInstance3D = MeshInstance3D.new()
			rv_mi.mesh = rivet_mesh
			rv_mi.position = Vector3(rx_s * 0.50, ry_v, z_front + 0.048)
			rv_mi.material_override = trim_mat
			chest_base.add_child(rv_mi)

	# 2. TreasurePile inside upper cavity (velvet liner + burnished gold mound + 5 raised/pitched gold ingots + 4 vivid jewel gems)
	var treasure_pile: Node3D = Node3D.new()
	treasure_pile.name = "TreasurePile"
	treasure_pile.position = Vector3(0.0, 0.47, z_mid)
	rig.add_child(treasure_pile)

	var cavity_liner: MeshInstance3D = MeshInstance3D.new()
	var cl_m: BoxMesh = BoxMesh.new()
	cl_m.size = Vector3(0.92, 0.05, depth_d - 0.08)
	cavity_liner.mesh = cl_m
	cavity_liner.material_override = liner_mat
	treasure_pile.add_child(cavity_liner)

	var gold_bed: MeshInstance3D = MeshInstance3D.new()
	var gb_m: BoxMesh = BoxMesh.new()
	gb_m.size = Vector3(0.84, 0.058, depth_d - 0.12)
	gold_bed.mesh = gb_m
	gold_bed.position = Vector3(0.0, 0.048, -0.01)
	gold_bed.material_override = gold_bed_mat
	treasure_pile.add_child(gold_bed)

	var ingot_specs: Array[Array] = [
		[Vector3(-0.26, 0.098, 0.03), Vector3(18.0, 16.0, -5.0)],
		[Vector3(0.0, 0.128, 0.04), Vector3(21.0, -5.0, 3.0)],
		[Vector3(0.26, 0.098, 0.03), Vector3(17.0, -18.0, 6.0)],
		[Vector3(-0.14, 0.118, -0.09), Vector3(16.0, 22.0, 4.0)],
		[Vector3(0.14, 0.120, -0.08), Vector3(19.0, -20.0, -4.0)],
	]
	for ing_spec: Array in ingot_specs:
		var ing_root: Node3D = Node3D.new()
		ing_root.position = ing_spec[0] as Vector3
		ing_root.rotation_degrees = ing_spec[1] as Vector3
		treasure_pile.add_child(ing_root)

		var bar_crevice: MeshInstance3D = MeshInstance3D.new()
		var bc_m: BoxMesh = BoxMesh.new()
		bc_m.size = Vector3(0.228, 0.022, 0.126)
		bar_crevice.mesh = bc_m
		bar_crevice.position = Vector3(0.0, -0.020, 0.0)
		bar_crevice.material_override = crevice_mat
		ing_root.add_child(bar_crevice)

		var bar_base: MeshInstance3D = MeshInstance3D.new()
		var bb_m: BoxMesh = BoxMesh.new()
		bb_m.size = Vector3(0.212, 0.048, 0.110)
		bar_base.mesh = bb_m
		bar_base.material_override = ingot_mat
		ing_root.add_child(bar_base)

		var bar_bevel: MeshInstance3D = MeshInstance3D.new()
		var bv_m: BoxMesh = BoxMesh.new()
		bv_m.size = Vector3(0.172, 0.026, 0.078)
		bar_bevel.mesh = bv_m
		bar_bevel.position = Vector3(0.0, 0.034, 0.0)
		bar_bevel.material_override = ingot_mat
		ing_root.add_child(bar_bevel)

	# 4 faceted bipyramid gems with saturated jewel tones (glow_energy = 0.95 — zero AGX whiteout): Ruby, Sapphire, Emerald, Amethyst
	var gem_specs: Array[Array] = [
		[Vector3(-0.32, 0.118, 0.14), Color("#DC2626"), Vector3(16.0, 20.0, -12.0)],
		[Vector3(-0.11, 0.132, 0.16), Color("#0284C7"), Vector3(20.0, -15.0, 10.0)],
		[Vector3(0.11, 0.130, 0.15), Color("#16A34A"), Vector3(15.0, 25.0, 14.0)],
		[Vector3(0.32, 0.118, 0.14), Color("#9333EA"), Vector3(18.0, -24.0, -10.0)],
	]
	var treasure_gem_mesh: ArrayMesh = _make_bipyramid_mesh(0.064, 0.088, 0.064, 8)
	for gm_spec: Array in gem_specs:
		var gm_mi: MeshInstance3D = MeshInstance3D.new()
		gm_mi.mesh = treasure_gem_mesh
		gm_mi.position = gm_spec[0] as Vector3
		gm_mi.rotation_degrees = gm_spec[2] as Vector3
		gm_mi.material_override = _make_crystal_gem_material(gm_spec[1] as Color, 0.95)
		treasure_pile.add_child(gm_mi)

	# 3. LidHingePivot at (0.0, 0.52, -0.37) with vaulted 3D barrel lid + 3 curved arch ribs + front clasp jewel
	var lid_pivot: Node3D = Node3D.new()
	lid_pivot.name = "LidHingePivot"
	lid_pivot.position = Vector3(0.0, 0.52, -0.37)
	rig.add_child(lid_pivot)

	var lid_mid_z: float = depth_d * 0.5
	var lid_half_z: float = depth_d * 0.5
	var arch_vault_h: float = 0.15

	# Hollow lid perimeter frame bars so open lid underside looks authentically recessed
	for fz_off: float in [0.035, depth_d - 0.035]:
		var fbar: MeshInstance3D = MeshInstance3D.new()
		var fb_m: BoxMesh = BoxMesh.new()
		fb_m.size = Vector3(1.08, 0.055, 0.07)
		fbar.mesh = fb_m
		fbar.position = Vector3(0.0, 0.028, fz_off)
		fbar.material_override = trim_mat
		lid_pivot.add_child(fbar)

	for fx_s: float in [-1.0, 1.0]:
		var sbar: MeshInstance3D = MeshInstance3D.new()
		var sb_m: BoxMesh = BoxMesh.new()
		sb_m.size = Vector3(0.07, 0.055, depth_d)
		sbar.mesh = sb_m
		sbar.position = Vector3(fx_s * 0.505, 0.028, lid_mid_z)
		sbar.material_override = trim_mat
		lid_pivot.add_child(sbar)

		# Side barrel tympanum end-wall
		var end_cap: MeshInstance3D = MeshInstance3D.new()
		var ec_m: CylinderMesh = CylinderMesh.new()
		ec_m.radial_segments = 14
		ec_m.top_radius = lid_half_z - 0.02
		ec_m.bottom_radius = lid_half_z - 0.02
		ec_m.height = 0.045
		end_cap.mesh = ec_m
		end_cap.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		end_cap.scale = Vector3(arch_vault_h / maxf(0.1, lid_half_z), 1.0, 1.0)
		end_cap.position = Vector3(fx_s * 0.49, 0.05, lid_mid_z)
		end_cap.material_override = hull_mat
		lid_pivot.add_child(end_cap)

	# Vaulted barrel staves + 3 curved metallic arch ribs
	var stave_cnt: int = 7
	for st_i: int in range(stave_cnt):
		var a0: float = lerpf(-PI * 0.44, PI * 0.44, float(st_i) / float(stave_cnt))
		var a1: float = lerpf(-PI * 0.44, PI * 0.44, float(st_i + 1) / float(stave_cnt))
		var p0: Vector2 = Vector2(lid_mid_z + sin(a0) * lid_half_z, 0.04 + cos(a0) * arch_vault_h)
		var p1: Vector2 = Vector2(lid_mid_z + sin(a1) * lid_half_z, 0.04 + cos(a1) * arch_vault_h)
		var p_mid: Vector2 = (p0 + p1) * 0.5
		var st_len: float = p0.distance_to(p1)
		var pitch_x: float = -atan2(p1.y - p0.y, p1.x - p0.x)

		var stave: MeshInstance3D = MeshInstance3D.new()
		var sv_m: BoxMesh = BoxMesh.new()
		sv_m.size = Vector3(1.00, 0.042, st_len + 0.025)
		stave.mesh = sv_m
		stave.position = Vector3(0.0, p_mid.y, p_mid.x)
		stave.rotation.x = pitch_x
		stave.material_override = hull_mat
		lid_pivot.add_child(stave)

		for rib_x: float in [-0.49, 0.0, 0.49]:
			var arch_rib: MeshInstance3D = MeshInstance3D.new()
			var ar_m: BoxMesh = BoxMesh.new()
			ar_m.size = Vector3(0.085, 0.062, st_len + 0.03)
			arch_rib.mesh = ar_m
			arch_rib.position = Vector3(rib_x, p_mid.y + 0.012, p_mid.x)
			arch_rib.rotation.x = pitch_x
			arch_rib.material_override = trim_mat
			lid_pivot.add_child(arch_rib)

	# Front clasp jewel on the vaulted lid front lip
	var clasp_hasp: MeshInstance3D = MeshInstance3D.new()
	var ch_m: BoxMesh = BoxMesh.new()
	ch_m.size = Vector3(0.16, 0.12, 0.05)
	clasp_hasp.mesh = ch_m
	clasp_hasp.position = Vector3(0.0, 0.01, depth_d + 0.02)
	clasp_hasp.material_override = trim_mat
	lid_pivot.add_child(clasp_hasp)

	var clasp_jewel: MeshInstance3D = MeshInstance3D.new()
	clasp_jewel.mesh = _make_bipyramid_mesh(0.045, 0.062, 0.036, 8)
	clasp_jewel.position = Vector3(0.0, 0.01, depth_d + 0.052)
	clasp_jewel.material_override = _make_crystal_gem_material(gem_col, 0.95)
	lid_pivot.add_child(clasp_jewel)

	# 4. Softened LightAuraShaft (ray_intensity = 0.38, max alpha <= 0.14, shifted slightly back) + low-energy OmniLight3D
	if ResourceLoader.exists(GOD_RAY_SHADER_PATH):
		var ray_sh: Shader = load(GOD_RAY_SHADER_PATH) as Shader
		if ray_sh != null:
			var shaft_mi: MeshInstance3D = MeshInstance3D.new()
			shaft_mi.name = "LightAuraShaft"
			var shaft_cyl: CylinderMesh = CylinderMesh.new()
			shaft_cyl.top_radius = 0.42
			shaft_cyl.bottom_radius = 0.26
			shaft_cyl.height = 0.34
			shaft_cyl.radial_segments = 24
			shaft_cyl.rings = 3
			shaft_cyl.cap_top = false
			shaft_cyl.cap_bottom = false
			shaft_mi.mesh = shaft_cyl
			var shaft_mat: ShaderMaterial = ShaderMaterial.new()
			shaft_mat.shader = ray_sh
			shaft_mat.set_shader_parameter("ray_color", Color(aura_col.r, aura_col.g, aura_col.b, 0.13))
			shaft_mat.set_shader_parameter("ray_intensity", 0.38)
			shaft_mat.set_shader_parameter("fresnel_power", 2.2)
			shaft_mi.material_override = shaft_mat
			shaft_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			shaft_mi.position = Vector3(0.0, 0.66, z_mid - 0.05)
			rig.add_child(shaft_mi)

	var chest_light: OmniLight3D = OmniLight3D.new()
	chest_light.name = "TreasureGlowLight"
	chest_light.shadow_enabled = false
	chest_light.omni_range = 2.2
	chest_light.light_energy = 0.55
	chest_light.light_color = aura_col
	chest_light.position = Vector3(0.0, 0.66, z_mid + 0.16)
	rig.add_child(chest_light)

	if instant_open:
		lid_pivot.rotation_degrees.x = -52.0
	else:
		lid_pivot.rotation_degrees.x = 0.0
		rig.scale = Vector3.ONE * 0.66
		var open_tw: Tween = rig.create_tween()
		open_tw.tween_property(rig, "scale", Vector3.ONE * 0.78, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var lid_tw: Tween = lid_pivot.create_tween()
		lid_tw.tween_property(lid_pivot, "rotation_degrees:x", -58.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		lid_tw.tween_property(lid_pivot, "rotation_degrees:x", -52.0, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	return rig


static func _rarity_key_for_tier(tier: int) -> String:
	match tier:
		1:
			return "common"
		2:
			return "rare"
		3:
			return "epic"
		_:
			return "legendary"


func _mobile_touch_scale() -> float:
	if GameData != null and GameData.has_method("combat_ui"):
		var cui: Dictionary = GameData.combat_ui()
		return clampf(float(cui.get("mobileTouchScale", 1.0)), 0.85, 1.35)
	return 1.0


func _open_chest_reward(reset_slot_idx: int = -1) -> void:
	# Interactive Multi-Step 3D Card-Flip Castle Crush Chest Reveal over Live 3D Torchlit Sanctum!
	_clear_modals()
	var env_cfg: Dictionary = _pres_env_cfg()
	var chest_3d_on: bool = bool(env_cfg.get("chest3dCeremonyEnabled", true))
	var is_instant_qa: bool = (QA != null and QA.active) or DisplayServer.get_name() == "headless"
	var is_qa_flip_mid: bool = (QA != null and QA.active and QA.scenario == "chest-flip-mid")
	var touch_scale: float = _mobile_touch_scale()
	for hm: HeroModel in _showcase_models:
		if is_instance_valid(hm):
			hm.visible = false
	if chest_3d_on:
		_chest_3d_ceremony_active = true
		_chest_3d_slot_idx = reset_slot_idx
		if _monument_3d != null and is_instance_valid(_monument_3d):
			_monument_3d.visible = false
		_spawn_chest_ceremony_rig(reset_slot_idx, is_instant_qa)
		if cam != null:
			var sway_x_init: float = sin(_time_acc * TAU / 10.0) * 0.28 * 0.22
			cam.look_at_from_position(Vector3(sway_x_init, 2.95, 7.8), Vector3(0.0, 1.15, 0.0), Vector3.UP)
	if _lobby_hub_container != null:
		_lobby_hub_container.visible = false
	if _clan_tab != null:
		_clan_tab.visible = false
	if _event_tab != null:
		_event_tab.visible = false
	if AudioBus != null:
		AudioBus.duck_bgm(-6.5, 0.48)
		AudioBus.play_archetype_sfx("chest_rumble", 0.03, -4.0)
		AudioBus.play_archetype_sfx("chest_burst", 0.02, -3.0)
	var dim: Control = Control.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.clip_contents = true
	dim.draw.connect(func() -> void: _draw_chest_sanctum_vignette(dim))
	_modal_layer.add_child(dim)

	var stage_ctrl: Control = Control.new()
	stage_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_ctrl.offset_left = 68.0
	stage_ctrl.offset_right = -68.0
	stage_ctrl.offset_top = 74.0
	stage_ctrl.offset_bottom = -32.0
	stage_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_layer.add_child(stage_ctrl)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_BEGIN
	vb.add_theme_constant_override("separation", 6)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_ctrl.add_child(vb)

	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_hb.add_theme_constant_override("separation", 14)
	vb.add_child(top_hb)

	var top_rib: CcRibbonHeader = CcRibbonHeader.new("MỞ RƯƠNG BÁU VẬT THÀNH ELYNDRA", "gold")
	top_rib.custom_minimum_size = Vector2(520.0, 40.0)
	top_hb.add_child(top_rib)

	# Build 3-card reward sequence from player's unique deck heroes
	var heroes: Array[String] = _unique_deck_heroes()
	var pool_ids: Array[String] = []
	for hid_cand: String in heroes:
		if pool_ids.size() < 3:
			pool_ids.append(hid_cand)
	for fb_id: String in ["solan", "lyra", "seren"]:
		if pool_ids.size() < 3 and not pool_ids.has(fb_id):
			pool_ids.append(fb_id)
	var copy_bonuses: Array[int] = []
	var raw_bonuses: Array = Session.get_chests_config().get("cardBonusCopies", [2, 3, 1]) as Array if Session != null else [2, 3, 1]
	for b_v: Variant in raw_bonuses:
		copy_bonuses.append(maxi(1, int(b_v)))
	while copy_bonuses.size() < 3:
		copy_bonuses.append(1)
	var init_step: int = 3 if (QA != null and QA.active and QA.scenario == "chest-summary") else 0
	var cur_step: Array[int] = [init_step] # 0, 1, 2 = single card reveal; 3 = grand 3-card summary

	# Upper Stage Container (includes +28px 3D mid-flip perspective headroom while finishing well above _chest_rig_3d)
	var upper_stage: CenterContainer = CenterContainer.new()
	upper_stage.custom_minimum_size = Vector2(780.0, 276.0)
	upper_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(upper_stage)

	var swipe_hint_lbl: Label = Label.new()
	swipe_hint_lbl.text = "↔ Chạm hoặc vuốt ngang để lật thẻ"
	swipe_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	swipe_hint_lbl.add_theme_font_size_override("font_size", 13)
	swipe_hint_lbl.add_theme_color_override("font_color", Color(0.88, 0.92, 0.98, 0.80))
	swipe_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(swipe_hint_lbl)

	var mid_spacer: Control = Control.new()
	mid_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(mid_spacer)

	# Lower Row: 3D Gold Coin Stack (+120) | Open Glowing Treasure Chest w/ Rays | Flip & Claim CTAs
	var bot_row: HBoxContainer = HBoxContainer.new()
	bot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_row.add_theme_constant_override("separation", 42)
	vb.add_child(bot_row)

	var gold_vb: VBoxContainer = VBoxContainer.new()
	gold_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	if chest_3d_on:
		gold_vb.custom_minimum_size.x = 224.0
	bot_row.add_child(gold_vb)
	var coin_art: Control = Control.new()
	coin_art.custom_minimum_size = Vector2(110.0, 92.0)
	coin_art.draw.connect(func() -> void:
		coin_art.draw_circle(coin_art.size * 0.5, 46.0, Color(0.98, 0.88, 0.22, 0.22))
		CcDraw.draw_emblem(coin_art, Rect2(Vector2.ZERO, coin_art.size), "coin_stack")
	)
	gold_vb.add_child(coin_art)
	var reward_tier_key: String = "magic"
	if reset_slot_idx == 0:
		reward_tier_key = "silver"
	elif reset_slot_idx == 1 or reset_slot_idx == -2:
		reward_tier_key = "gold"
	elif reset_slot_idx == 2 or reset_slot_idx == -1:
		reward_tier_key = "magic"
	var open_rwd_cfg: Dictionary = Session.get_chest_reward_for_tier(reward_tier_key) if Session != null else {}
	var rw_gold: int = int(open_rwd_cfg.get("gold", 120))
	var rw_gems: int = int(open_rwd_cfg.get("gems", 15))
	var rw_xp: int = int(open_rwd_cfg.get("xp", 80))

	var g_lbl: Label = Label.new()
	g_lbl.text = "+%d Vàng · +%d Ngọc" % [rw_gold, rw_gems]
	g_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g_lbl.add_theme_font_size_override("font_size", 19)
	g_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
	gold_vb.add_child(g_lbl)

	var open_ch: Control = Control.new()
	if chest_3d_on:
		open_ch.custom_minimum_size = Vector2(252.0, 172.0)
		open_ch.pivot_offset = Vector2(126.0, 122.0)
		open_ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		open_ch.custom_minimum_size = Vector2(204.0, 168.0)
		open_ch.pivot_offset = Vector2(102.0, 120.0)
		open_ch.draw.connect(func() -> void:
			CcDraw.draw_open_chest_rays(open_ch, Rect2(Vector2.ZERO, open_ch.size), _time_acc * 1.45)
		)
	bot_row.add_child(open_ch)
	_open_chest_visual = null if chest_3d_on else open_ch
	if not chest_3d_on:
		UiFx.shake_control(open_ch, 9.0, 0.32)

	var cta_vb: VBoxContainer = VBoxContainer.new()
	cta_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	cta_vb.add_theme_constant_override("separation", 8)
	bot_row.add_child(cta_vb)

	var flip_btn: CcBevelButton = CcBevelButton.new("LẬT THẺ TIẾP (2)", "blue", 12.0)
	flip_btn.custom_minimum_size = Vector2(224.0, maxf(50.0, round(50.0 * touch_scale)))
	flip_btn.add_theme_font_size_override("font_size", 16)
	cta_vb.add_child(flip_btn)

	var ok_btn: CcBevelButton = CcBevelButton.new("NHẬN THƯỞNG", "green", 16.0)
	ok_btn.set_sparkle(true)
	ok_btn.custom_minimum_size = Vector2(224.0, maxf(62.0, round(62.0 * touch_scale)))
	ok_btn.add_theme_font_size_override("font_size", 20)
	ok_btn.pressed.connect(func() -> void:
		var burst_origin: Vector2 = open_ch.global_position + open_ch.size * 0.5
		if Session != null:
			var copies_map: Dictionary = {}
			for i_cp: int in range(mini(pool_ids.size(), copy_bonuses.size())):
				var hid_cp: String = pool_ids[i_cp]
				copies_map[hid_cp] = int(copies_map.get(hid_cp, 0)) + copy_bonuses[i_cp]
			Session.add_card_copies(copies_map)
			Session.bump_quest_stat("chestsOpened", 1)
			Session.add_currency(rw_gold, rw_gems, rw_xp)
			if reset_slot_idx == -2:
				Session.consume_victory_chest()
			elif reset_slot_idx >= 0 and reset_slot_idx < 3:
				var reset_arr: Array = Session.get_chests_config().get("resetUnlockSeconds", CHEST_RESET_SECS) as Array
				var rst_sec: int = int(reset_arr[reset_slot_idx]) if reset_slot_idx < reset_arr.size() else CHEST_RESET_SECS[reset_slot_idx]
				Session.set_chest_remaining(reset_slot_idx, rst_sec, true)
		if AudioBus != null:
			AudioBus.play_archetype_sfx("quest_claim", 0.03, -3.0)
		_open_chest_visual = null
		_clear_modals()
		_refresh_chest_slots()
		UiFx.spawn_shockwave_sparks(_fx_overlay, burst_origin, Color("#FACC15"), 20)
		UiFx.spawn_currency_burst(_fx_overlay, burst_origin, _header, 9, 4, 3)
	)
	cta_vb.add_child(ok_btn)

	var active_cv_ref: Array[CardView] = [null]
	var active_flip_tw_ref: Array[Tween] = [null]
	var scrub_state: Dictionary = {
		"down": false,
		"scrubbing": false,
		"start_pos": Vector2.ZERO,
		"last_pos": Vector2.ZERO,
		"last_usec": 0,
		"vx": 0.0,
	}

	var render_step: Array[Callable] = [Callable()]
	var advance_fn: Callable = func() -> void:
		if cur_step[0] >= pool_ids.size():
			return
		scrub_state["down"] = false
		scrub_state["scrubbing"] = false
		cur_step[0] += 1
		render_step[0].call(true)

	var handle_scrub: Callable = func(ev: InputEvent, src_ctrl: Control, tap_advances: bool) -> void:
		if cur_step[0] >= pool_ids.size():
			return
		var is_press: bool = false
		var is_release: bool = false
		var is_move: bool = false
		var gpos: Vector2 = Vector2.ZERO
		var ev_vx: float = 0.0
		if ev is InputEventMouseButton:
			var mb: InputEventMouseButton = ev as InputEventMouseButton
			if mb.button_index != MOUSE_BUTTON_LEFT:
				return
			is_press = mb.pressed
			is_release = not mb.pressed
			gpos = src_ctrl.get_global_transform_with_canvas() * mb.position
		elif ev is InputEventMouseMotion:
			if not bool(scrub_state["down"]):
				return
			var mm: InputEventMouseMotion = ev as InputEventMouseMotion
			is_move = true
			gpos = src_ctrl.get_global_transform_with_canvas() * mm.position
			ev_vx = mm.velocity.x
		elif ev is InputEventScreenTouch:
			var st: InputEventScreenTouch = ev as InputEventScreenTouch
			if st.index != 0:
				return
			is_press = st.pressed
			is_release = not st.pressed
			gpos = src_ctrl.get_global_transform_with_canvas() * st.position
		elif ev is InputEventScreenDrag:
			if not bool(scrub_state["down"]):
				return
			var sd: InputEventScreenDrag = ev as InputEventScreenDrag
			if sd.index != 0:
				return
			is_move = true
			gpos = src_ctrl.get_global_transform_with_canvas() * sd.position
			ev_vx = sd.velocity.x
		else:
			return

		if is_press:
			if bool(scrub_state["down"]):
				return
			scrub_state["down"] = true
			scrub_state["scrubbing"] = false
			scrub_state["start_pos"] = gpos
			scrub_state["last_pos"] = gpos
			scrub_state["last_usec"] = Time.get_ticks_usec()
			scrub_state["vx"] = 0.0
		elif is_move:
			var now_u: int = Time.get_ticks_usec()
			var dt: float = clampf(float(now_u - int(scrub_state["last_usec"])) / 1000000.0, 0.001, 0.12)
			var start_p: Vector2 = scrub_state["start_pos"] as Vector2
			var last_p: Vector2 = scrub_state["last_pos"] as Vector2
			var dx: float = gpos.x - start_p.x
			var dy: float = gpos.y - start_p.y
			var inst_vx: float = (gpos.x - last_p.x) / dt
			if absf(ev_vx) > absf(inst_vx):
				inst_vx = ev_vx
			scrub_state["vx"] = lerpf(float(scrub_state["vx"]), inst_vx, 0.65)
			scrub_state["last_pos"] = gpos
			scrub_state["last_usec"] = now_u
			if not bool(scrub_state["scrubbing"]) and absf(dx) >= 6.0 and absf(dx) >= absf(dy) * 0.55:
				scrub_state["scrubbing"] = true
				var ftw: Tween = active_flip_tw_ref[0]
				if ftw != null and ftw.is_valid():
					ftw.kill()
				active_flip_tw_ref[0] = null
			if bool(scrub_state["scrubbing"]):
				var cv_cur: CardView = active_cv_ref[0]
				if cv_cur != null and is_instance_valid(cv_cur):
					var prog: float = clampf(absf(dx) / 150.0, 0.0, 1.0)
					var dir_x: float = 1.0 if dx >= 0.0 else -1.0
					var tilt_x: float = clampf(-dy / 450.0, -0.14, 0.14)
					var tilt_y: float = clampf(dx / 380.0, -0.20, 0.20)
					cv_cur.set_flip_3d(prog, tilt_x, tilt_y, dir_x, 0.0, false)
		elif is_release:
			if not bool(scrub_state["down"]):
				return
			var start_p_r: Vector2 = scrub_state["start_pos"] as Vector2
			var dx_r: float = gpos.x - start_p_r.x
			var dy_r: float = gpos.y - start_p_r.y
			var vx_r: float = float(scrub_state["vx"])
			var was_scrub: bool = bool(scrub_state["scrubbing"])
			scrub_state["down"] = false
			scrub_state["scrubbing"] = false
			if absf(dx_r) >= 48.0 or absf(vx_r) >= 180.0:
				advance_fn.call()
			elif was_scrub:
				var cv_settle: CardView = active_cv_ref[0]
				if cv_settle != null and is_instance_valid(cv_settle):
					cv_settle.reset_flip_3d()
			elif tap_advances and Vector2(dx_r, dy_r).length() < 14.0:
				advance_fn.call()

	dim.gui_input.connect(func(ev: InputEvent) -> void:
		handle_scrub.call(ev, dim, false)
	)
	dim.tree_exiting.connect(func() -> void:
		active_cv_ref.clear()
		active_flip_tw_ref.clear()
		render_step.clear()
	)

	render_step[0] = func(animate: bool) -> void:
		_chest_halo_visuals.clear()
		active_cv_ref[0] = null
		var prev_ftw: Tween = active_flip_tw_ref[0]
		if prev_ftw != null and prev_ftw.is_valid():
			prev_ftw.kill()
		active_flip_tw_ref[0] = null
		for ch: Node in upper_stage.get_children():
			ch.queue_free()
		var s_idx: int = cur_step[0]
		if animate and not is_instant_qa:
			if chest_3d_on and _chest_rig_3d != null and is_instance_valid(_chest_rig_3d):
				_chest_rig_3d.scale = Vector3(1.06, 0.80, 1.06) * 0.78
				var bounce_tw: Tween = _chest_rig_3d.create_tween()
				bounce_tw.tween_property(_chest_rig_3d, "scale", Vector3.ONE * 0.78, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				var lid_piv_n: Node3D = _chest_rig_3d.get_node_or_null("LidHingePivot") as Node3D
				if lid_piv_n != null:
					lid_piv_n.rotation_degrees.x = -58.0
					lid_piv_n.create_tween().tween_property(lid_piv_n, "rotation_degrees:x", -52.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			else:
				open_ch.scale = Vector2(1.16, 0.86)
				open_ch.create_tween().tween_property(open_ch, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				UiFx.shake_control(open_ch, 7.5, 0.24)
			if AudioBus != null:
				AudioBus.play_archetype_sfx("card_flip", 0.05, -4.5)
				if s_idx < pool_ids.size():
					var h_sfx: Dictionary = GameData.get_hero(pool_ids[s_idx]) if GameData != null else {}
					var tier_sfx: int = CardView.rarity_for_cost(int(h_sfx.get("cost", 3)))
					var sfx_key: String = "card_reveal_common" if tier_sfx <= 1 else ("card_reveal_rare" if tier_sfx == 2 else ("card_reveal_epic" if tier_sfx == 3 else "card_reveal_legendary"))
					AudioBus.play_archetype_sfx(sfx_key, 0.03, -3.0)
				else:
					AudioBus.play_archetype_sfx("chest_burst", 0.03, -3.0)

		if s_idx >= pool_ids.size():
			# Grand 3-Card Summary View!
			flip_btn.visible = false
			swipe_hint_lbl.visible = false
			top_rib.title_text = "TỔNG KẾT BÁU VẬT ĐÃ NHẬN (3/3 THẺ)"
			top_rib.queue_redraw()
			var sum_hb: HBoxContainer = HBoxContainer.new()
			sum_hb.alignment = BoxContainer.ALIGNMENT_CENTER
			sum_hb.add_theme_constant_override("separation", 26)
			upper_stage.add_child(sum_hb)
			for i_all: int in range(pool_ids.size()):
				var pid: String = pool_ids[i_all]
				var ph: Dictionary = GameData.get_hero(pid) if GameData != null else {}
				var ptier: int = CardView.rarity_for_cost(int(ph.get("cost", 3)))
				var pcol: Color = CardView.border_for_rarity(ptier)
				var item_vb: VBoxContainer = VBoxContainer.new()
				item_vb.alignment = BoxContainer.ALIGNMENT_CENTER
				item_vb.add_theme_constant_override("separation", 4)
				sum_hb.add_child(item_vb)
				var plbl: Label = Label.new()
				plbl.text = "%s (+%d)" % [str(ph.get("name", pid)), copy_bonuses[i_all]]
				plbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				plbl.add_theme_font_size_override("font_size", 16)
				plbl.add_theme_color_override("font_color", pcol.lightened(0.25))
				item_vb.add_child(plbl)
				var sum_halo: Control = Control.new()
				sum_halo.custom_minimum_size = Vector2(138.0, 180.0)
				sum_halo.pivot_offset = Vector2(69.0, 90.0)
				var pcol_cap: Color = pcol
				var phase_cap: float = float(i_all) * 0.85
				sum_halo.draw.connect(func() -> void:
					_draw_rarity_god_rays(sum_halo, pcol_cap, 82.0, phase_cap)
				)
				item_vb.add_child(sum_halo)
				_chest_halo_visuals.append(sum_halo)
				var pcv: CardView = CardView.new()
				pcv.position = Vector2(5.0, 4.0)
				sum_halo.add_child(pcv)
				pcv.setup(pid, -1, false, Vector2(128.0, 172.0))
				pcv.set_marker("count:%d" % copy_bonuses[i_all])
				pcv.set_showcase_foil(true)
				pcv.set_interactive(true)
				pcv.enable_touch_tilt = true
				if not is_instant_qa:
					var pcv_cap: CardView = pcv
					var prar_cap: String = _rarity_key_for_tier(ptier)
					UiFx.play_card_flip_3d(pcv, {
						"delay": float(i_all) * 0.07,
						"duration": 0.34,
						"dir": -1.0 if i_all == 0 else 1.0,
						"axis": 0.0,
						"on_midpoint": func() -> void:
							if is_instance_valid(pcv_cap) and _fx_overlay != null and is_instance_valid(_fx_overlay):
								UiFx.spawn_rarity_flip_burst(_fx_overlay, pcv_cap.get_global_rect().get_center(), prar_cap)
					})
				else:
					pcv.reset_flip_3d()
			return

		var rem: int = pool_ids.size() - 1 - s_idx
		flip_btn.visible = true
		swipe_hint_lbl.visible = true
		flip_btn.text = ("LẬT THẺ TIẾP (%d)" % rem) if rem > 0 else "XEM TỔNG KẾT (3/3)"

		var cards_row: HBoxContainer = HBoxContainer.new()
		cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
		cards_row.add_theme_constant_override("separation", 86)
		upper_stage.add_child(cards_row)

		# Left Interactive 3D Blue Shield Card Stack with Remaining Counter Badge!
		var back_btn: Button = Button.new()
		back_btn.flat = true
		back_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		back_btn.custom_minimum_size = Vector2(146.0, 194.0)
		var back_empty_sb: StyleBoxEmpty = StyleBoxEmpty.new()
		for st_b: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			back_btn.add_theme_stylebox_override(st_b, back_empty_sb)
		var step_at_bind: int = s_idx
		back_btn.pressed.connect(func() -> void:
			if cur_step[0] == step_at_bind:
				advance_fn.call()
		)
		back_btn.gui_input.connect(func(ev: InputEvent) -> void:
			handle_scrub.call(ev, back_btn, false)
		)
		back_btn.draw.connect(func() -> void:
			back_btn.draw_circle(back_btn.size * 0.5, 90.0, Color(0.18, 0.58, 0.98, 0.24))
			for stk: int in [1, 0]:
				var soff: Vector2 = Vector2(float(stk) * 4.0, float(stk) * 4.0)
				CcDraw.draw_card_back(back_btn, Rect2(Vector2(6.0, 6.0) + soff, back_btn.size - Vector2(18.0, 18.0)), false)
			if rem > 0:
				var bc: Vector2 = back_btn.size - Vector2(22.0, 22.0)
				back_btn.draw_circle(bc + Vector2(0.0, 2.5), 17.0, Color(0, 0, 0, 0.6))
				back_btn.draw_circle(bc, 17.0, Color("#FACC15"))
				back_btn.draw_circle(bc, 14.5, Color("#DC2626"))
				var f: Font = ThemeFactory.font_bold()
				if f != null:
					back_btn.draw_string_outline(f, Vector2(bc.x - 14.0, bc.y + 6.0), str(rem), HORIZONTAL_ALIGNMENT_CENTER, 28.0, 16, 4, Color("#09070F"))
					back_btn.draw_string(f, Vector2(bc.x - 14.0, bc.y + 6.0), str(rem), HORIZONTAL_ALIGNMENT_CENTER, 28.0, 16, Color("#FFFFFF"))
		)
		cards_row.add_child(back_btn)

		var reward_id: String = pool_ids[s_idx]
		var h_data: Dictionary = GameData.get_hero(reward_id) if GameData != null else {}
		var r_tier: int = CardView.rarity_for_cost(int(h_data.get("cost", 3)))
		var halo_col: Color = CardView.border_for_rarity(r_tier)
		var role_id: String = str(h_data.get("role", "vanguard"))
		var orig_id: String = str(h_data.get("origin", "dawn"))

		var rev_vb: VBoxContainer = VBoxContainer.new()
		rev_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		rev_vb.add_theme_constant_override("separation", 2)
		cards_row.add_child(rev_vb)

		var r_title: Label = Label.new()
		r_title.text = "%s  +%d Thẻ" % [str(h_data.get("name", "Solan")), copy_bonuses[s_idx]]
		r_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		r_title.add_theme_font_size_override("font_size", 20)
		rev_vb.add_child(r_title)

		var badge_hb: HBoxContainer = HBoxContainer.new()
		badge_hb.alignment = BoxContainer.ALIGNMENT_CENTER
		badge_hb.add_theme_constant_override("separation", 5)
		rev_vb.add_child(badge_hb)
		badge_hb.add_child(CcIcons.make_control("role", role_id, Vector2(15.0, 15.0), true))
		badge_hb.add_child(CcIcons.make_control("origin", orig_id, Vector2(15.0, 15.0), true))
		var r_sub: Label = Label.new()
		r_sub.text = CardView.rarity_name_vi(r_tier)
		r_sub.add_theme_font_size_override("font_size", 14)
		r_sub.add_theme_color_override("font_color", halo_col.lightened(0.22))
		badge_hb.add_child(r_sub)

		var flip_headroom: Control = Control.new()
		flip_headroom.custom_minimum_size = Vector2(0.0, 26.0)
		flip_headroom.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rev_vb.add_child(flip_headroom)

		var card_halo: Control = Control.new()
		card_halo.custom_minimum_size = Vector2(160.0, 198.0)
		card_halo.pivot_offset = Vector2(80.0, 99.0)
		card_halo.mouse_filter = Control.MOUSE_FILTER_PASS
		card_halo.gui_input.connect(func(ev: InputEvent) -> void:
			handle_scrub.call(ev, card_halo, true)
		)
		card_halo.draw.connect(func() -> void:
			_draw_rarity_god_rays(card_halo, halo_col, 92.0, float(s_idx) * 0.7)
		)
		rev_vb.add_child(card_halo)
		_chest_halo_visuals.append(card_halo)

		var cv: CardView = CardView.new()
		cv.position = Vector2(8.0, 3.0)
		card_halo.add_child(cv)
		cv.setup(reward_id, -1, false, Vector2(144.0, 192.0))
		cv.set_marker("count:%d" % copy_bonuses[s_idx])
		cv.set_showcase_foil(true)
		cv.set_interactive(true)
		cv.enable_touch_tilt = true
		active_cv_ref[0] = cv

		var rar_key: String = _rarity_key_for_tier(r_tier)
		if is_qa_flip_mid:
			cv.set_flip_3d(0.64, -0.05, 0.12, 1.0, 0.0, false)
			if is_inside_tree():
				var cv_qa_cap: CardView = cv
				var rar_qa_cap: String = rar_key
				get_tree().process_frame.connect(func() -> void:
					if is_instance_valid(cv_qa_cap):
						cv_qa_cap.reset_flip_3d()
						cv_qa_cap.set_flip_3d(0.64, -0.05, 0.12, 1.0, 0.0, false)
						if _fx_overlay != null and is_instance_valid(_fx_overlay):
							var qa_center: Vector2 = cv_qa_cap.get_global_rect().get_center()
							if qa_center.length_squared() < 4.0:
								qa_center = Vector2(756.0, 268.0)
							UiFx.spawn_rarity_flip_burst(_fx_overlay, qa_center, rar_qa_cap)
				, CONNECT_ONE_SHOT)
		elif not is_instant_qa:
			var stack_off: Vector2 = Vector2(-232.0, 10.0)
			if back_btn.size.x > 1.0 and card_halo.size.x > 1.0:
				stack_off = back_btn.get_global_rect().get_center() - card_halo.get_global_rect().get_center()
			card_halo.offset_transform_enabled = true
			card_halo.offset_transform_position = stack_off
			card_halo.offset_transform_scale = Vector2(0.86, 0.86)
			var fly_tw: Tween = card_halo.create_tween().set_parallel(true)
			fly_tw.tween_property(card_halo, "offset_transform_position", Vector2.ZERO, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			fly_tw.tween_property(card_halo, "offset_transform_scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			var cv_cap: CardView = cv
			var rar_cap: String = rar_key
			active_flip_tw_ref[0] = UiFx.play_card_flip_3d(cv, {
				"duration": 0.36,
				"dir": 1.0,
				"axis": 0.0,
				"on_midpoint": func() -> void:
					if is_instance_valid(cv_cap) and _fx_overlay != null and is_instance_valid(_fx_overlay):
						var mid_c: Vector2 = cv_cap.get_global_rect().get_center()
						if mid_c.length_squared() < 4.0:
							mid_c = _fx_overlay.size * 0.5 + Vector2(90.0, -70.0)
						UiFx.spawn_rarity_flip_burst(_fx_overlay, mid_c, rar_cap)
			})
		else:
			cv.reset_flip_3d()

	flip_btn.pressed.connect(func() -> void:
		advance_fn.call()
	)
	render_step[0].call(not is_instant_qa)


func _open_store_modal() -> void:
	# Matches UI-baseline Store ("Piggy Bank" glowing cyan vault + 3 Silver-Gold Deal Pillars + Horizontal Pack Cards Row)
	var store_items: Array = GameData.items() if GameData != null else []
	var has_store_items: bool = not store_items.is_empty()
	var touch_scale: float = _mobile_touch_scale()
	var h44: float = maxf(44.0, roundf(44.0 * touch_scale))
	var h46: float = maxf(46.0, roundf(46.0 * touch_scale))
	var h50: float = maxf(50.0, roundf(50.0 * touch_scale))
	var is_instant_qa: bool = (QA != null and QA.active) or DisplayServer.get_name() == "headless"
	var is_qa_store_flip_mid: bool = (QA != null and QA.active and QA.scenario == "store-flip-mid")

	var vb: VBoxContainer = _make_modal_shell("CỬA HÀNG & ƯU ĐÃI TRONG NGÀY", Vector2(940.0, 556.0) if has_store_items else Vector2(920.0, 520.0))
	vb.add_theme_constant_override("separation", 8)
	var hb: HBoxContainer = HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 16)
	vb.add_child(hb)

	# Left Column: Glowing Cyan-Ice Kho Tinh Hoa (Aether Vault from meta.vault)
	var vst: Dictionary = Session.get_vault_state() if Session != null else {
		"title": "Kho Tinh Hoa", "tier": 1, "maxTier": 10, "gold": 480, "xp": 160,
		"fillPercent": 40, "gemCost": 120, "bonusCardCopies": 3, "crackable": true,
	}
	var left_col: VBoxContainer = VBoxContainer.new()
	left_col.custom_minimum_size = Vector2(268.0, 0.0)
	left_col.add_theme_constant_override("separation", 6)
	hb.add_child(left_col)
	var vault_rib: CcRibbonHeader = CcRibbonHeader.new(str(vst.get("title", "Kho Tinh Hoa")), "crimson")
	vault_rib.custom_minimum_size = Vector2(0.0, 34.0)
	left_col.add_child(vault_rib)

	var piggy: PanelContainer = PanelContainer.new()
	piggy.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pig_sb: StyleBoxFlat = ThemeFactory._bevel_box(Color("#4B7C88"), Color("#A5F3FC"), Color("#164E63"), 4, 10, 12, 10)
	pig_sb.shadow_color = Color(0.40, 0.92, 0.98, 0.35)
	pig_sb.shadow_size = 12
	piggy.add_theme_stylebox_override("panel", pig_sb)
	left_col.add_child(piggy)

	var pvb: VBoxContainer = VBoxContainer.new()
	pvb.alignment = BoxContainer.ALIGNMENT_CENTER
	pvb.add_theme_constant_override("separation", 8)
	piggy.add_child(pvb)

	var top_pig_hb: HBoxContainer = HBoxContainer.new()
	top_pig_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_pig_hb.add_theme_constant_override("separation", 10)
	pvb.add_child(top_pig_hb)

	var lv_vb: VBoxContainer = VBoxContainer.new()
	lv_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_pig_hb.add_child(lv_vb)
	var lv_lbl: Label = Label.new()
	lv_lbl.text = "Cấp %d/%d" % [int(vst.get("tier", 1)), int(vst.get("maxTier", 10))]
	lv_lbl.add_theme_font_size_override("font_size", 20)
	lv_vb.add_child(lv_lbl)
	var lv_bar: ProgressBar = ProgressBar.new()
	lv_bar.custom_minimum_size = Vector2(114.0, 16.0)
	lv_bar.value = float(vst.get("fillPercent", 40))
	lv_bar.show_percentage = false
	lv_bar.add_theme_stylebox_override("fill", ThemeFactory.pill(Color("#FACC15"), Color("#FEF08A")))
	lv_vb.add_child(lv_bar)

	var pig_art: Control = Control.new()
	pig_art.custom_minimum_size = Vector2(92.0, 88.0)
	pig_art.draw.connect(func() -> void:
		CcDraw.draw_emblem(pig_art, Rect2(Vector2.ZERO, pig_art.size), "arcane_piggy")
	)
	top_pig_hb.add_child(pig_art)

	var bonus_lbl: Label = Label.new()
	bonus_lbl.text = "Tích luỹ (%d%%): +%s Vàng · +%d XP\nThưởng đập kho: +%d Mảnh Tướng" % [
		int(vst.get("fillPercent", 40)),
		CcHeaderBar._format_num(int(vst.get("gold", 480))),
		int(vst.get("xp", 160)),
		int(vst.get("bonusCardCopies", 3)),
	]
	bonus_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bonus_lbl.add_theme_font_size_override("font_size", 13)
	bonus_lbl.add_theme_color_override("font_color", Color("#ECFEFF"))
	pvb.add_child(bonus_lbl)

	var vault_gem_cost: int = int(vst.get("gemCost", 120))
	var vault_crackable: bool = bool(vst.get("crackable", false))
	var vault_can_afford: bool = vault_crackable and (Session == null or int(Session.save_data.get("gems", 0)) >= vault_gem_cost)
	var pbtn: CcBevelButton = CcBevelButton.new("ĐẬP KHO · %d NGỌC" % vault_gem_cost, "green" if vault_can_afford else "silver", 12.0)
	pbtn.set_sparkle(vault_can_afford)
	pbtn.custom_minimum_size = Vector2(216.0, h50)
	pbtn.add_theme_font_size_override("font_size", 16)
	pbtn.pressed.connect(func() -> void:
		var crack_origin: Vector2 = pbtn.global_position + pbtn.size * 0.5
		if Session != null:
			var crack_res: Dictionary = Session.crack_vault()
			if not crack_res.is_empty():
				if AudioBus != null:
					AudioBus.play_archetype_sfx("quest_claim", 0.03, -2.5)
				UiFx.spawn_shockwave_sparks(_fx_overlay, crack_origin, Color("#38BDF8"), 22)
				UiFx.spawn_currency_burst(_fx_overlay, crack_origin, _header, 9, 0, 4)
				_open_store_modal()
				return
		if AudioBus != null:
			AudioBus.play_sfx("res://assets/audio/sfx/ui_error.wav", 0.03, -4.0)
		UiFx.shake_control(pbtn, 6.0, 0.22)
		pbtn.text = "THIẾU NGỌC" if vault_crackable else "CHƯA ĐỦ TÍCH LUỸ"
		pbtn.set_sparkle(false)
		pbtn.configure("silver")
	)
	pvb.add_child(pbtn)

	# Right Column: Deals of the Day (3 Metallic Stone-Gold Pillars) + Horizontal Store Packs
	var deals_vb: VBoxContainer = VBoxContainer.new()
	deals_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deals_vb.add_theme_constant_override("separation", 6)
	hb.add_child(deals_vb)
	var rem_day_sec: int = 86400 - (int(Time.get_unix_time_from_system()) % 86400)
	_store_deals_rib = CcRibbonHeader.new("Tướng Tinh Tuyển Hôm Nay · Làm mới sau %s" % _format_hms(rem_day_sec), "crimson")
	_store_deals_rib.custom_minimum_size = Vector2(0.0, 34.0)
	deals_vb.add_child(_store_deals_rib)

	var cards_hb: HBoxContainer = HBoxContainer.new()
	cards_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_hb.add_theme_constant_override("separation", 10)
	deals_vb.add_child(cards_hb)

	var pillar_sb: StyleBoxFlat = ThemeFactory._bevel_box(Color("#646A73"), Color("#D4AF37"), Color("#2E3238"), 3, 8, 8, 6)
	var forge_cfg: Dictionary = Session.get_forge_config() if Session != null else {}
	var meta_forge_raw: Variant = GameData.meta().get("forge", null) if GameData != null else null
	var raw_meta_deals: Variant = (meta_forge_raw as Dictionary).get("dailyDeals", null) if meta_forge_raw is Dictionary else null
	var deals_list: Array = []
	if raw_meta_deals is Array and not (raw_meta_deals as Array).is_empty():
		deals_list = (raw_meta_deals as Array).duplicate(true)
	elif GameData != null and not GameData.items().is_empty():
		var items_arr: Array = GameData.items()
		var xp_pm: int = int(forge_cfg.get("xpPerMana", 50))
		for i_it: int in range(mini(3, items_arr.size())):
			if items_arr[i_it] is Dictionary:
				var it_d: Dictionary = items_arr[i_it] as Dictionary
				deals_list.append({
					"heroId": str(it_d.get("heroId", "lyra")),
					"goldCost": int(it_d.get("price", 40)),
					"copies": int(it_d.get("copies", 2)),
					"xpGain": xp_pm,
				})
	if deals_list.is_empty():
		deals_list = (forge_cfg.get("dailyDeals", []) as Array) if not forge_cfg.is_empty() else [
			{ "heroId": "lyra", "goldCost": 200, "xpGain": 60 },
			{ "heroId": "solan", "goldCost": 600, "xpGain": 60 },
			{ "heroId": "vesper", "goldCost": 1200, "xpGain": 60 },
		]

	var store_hero_ids: Array[String] = []
	for d_pre_v: Variant in deals_list:
		if d_pre_v is Dictionary:
			var d_hid: String = str((d_pre_v as Dictionary).get("heroId", "")).strip_edges()
			if d_hid != "" and not store_hero_ids.has(d_hid) and ((GameData != null and GameData.heroes_by_id.has(d_hid)) or DrawDeck.is_spell_id(d_hid)):
				store_hero_ids.append(d_hid)
	for it_pre_v: Variant in store_items:
		if it_pre_v is Dictionary:
			var s_hid: String = str((it_pre_v as Dictionary).get("heroId", "")).strip_edges()
			if s_hid != "" and not store_hero_ids.has(s_hid) and ((GameData != null and GameData.heroes_by_id.has(s_hid)) or DrawDeck.is_spell_id(s_hid)):
				store_hero_ids.append(s_hid)

	_store_deal_cards.clear()
	_store_pack_cards.clear()
	var deal_rarities: Array[String] = []
	for deal_idx: int in range(deals_list.size()):
		var deal_d: Dictionary = deals_list[deal_idx] as Dictionary
		var hid: String = str(deal_d.get("heroId", "lyra"))
		var price_gold: int = int(deal_d.get("goldCost", deal_d.get("price", 200)))
		var deal_xp: int = int(deal_d.get("xpGain", int(forge_cfg.get("xpPerMana", 60))))
		var has_copies: bool = deal_d.has("copies")
		var deal_copies: int = maxi(1, int(deal_d.get("copies", 2)))
		var hd: Dictionary = GameData.get_hero(hid) if GameData != null else {}
		var rtier: int = CardView.rarity_for_cost(int(hd.get("cost", 3)))
		var rar_key: String = _rarity_key_for_tier(rtier)

		var slot_p: PanelContainer = PanelContainer.new()
		slot_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_p.add_theme_stylebox_override("panel", pillar_sb)
		cards_hb.add_child(slot_p)

		var svb: VBoxContainer = VBoxContainer.new()
		svb.alignment = BoxContainer.ALIGNMENT_CENTER
		svb.add_theme_constant_override("separation", 3)
		slot_p.add_child(svb)

		var nm_l: Label = Label.new()
		nm_l.text = str(hd.get("name", hid))
		nm_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm_l.add_theme_font_size_override("font_size", 16)
		svb.add_child(nm_l)

		var rar_l: Label = Label.new()
		var rarity_txt: String = CardView.rarity_name_vi(rtier)
		rar_l.text = ("%s · ×%d (+%d XP)" % [rarity_txt, deal_copies, deal_xp]) if has_copies else ("%s · +%d XP" % [rarity_txt, deal_xp])
		rar_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rar_l.add_theme_font_size_override("font_size", 12)
		rar_l.add_theme_color_override("font_color", CardView.border_for_rarity(rtier).lightened(0.22))
		svb.add_child(rar_l)

		# CardView Vector2(98.0, 126.0) + asymmetric +18px top / +4px bottom 3D flip headroom (148px tall wrapper)
		var cv_wrap: MarginContainer = MarginContainer.new()
		cv_wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cv_wrap.add_theme_constant_override("margin_top", 18)
		cv_wrap.add_theme_constant_override("margin_bottom", 4)
		cv_wrap.mouse_filter = Control.MOUSE_FILTER_PASS
		svb.add_child(cv_wrap)
		var cv: CardView = CardView.new()
		cv_wrap.add_child(cv)
		cv.setup(hid, -1, false, Vector2(98.0, 126.0), true)
		cv.set_marker("count:%d" % deal_copies)
		cv.set_interactive(true)
		cv.enable_touch_tilt = true
		_store_deal_cards.append(cv)
		deal_rarities.append(rar_key)

		var cap_id: String = hid
		var cap_rar_key: String = rar_key
		var cap_cv: CardView = cv
		var inspect_deal_fn: Callable = func(_c: CardView) -> void:
			if _card_tooltip != null:
				var cur_deck: Array[String] = Session.get_deck() if Session != null else []
				_card_tooltip.show_for(cap_id, cur_deck, store_hero_ids)
		cv.tapped.connect(inspect_deal_fn)
		cv.long_pressed.connect(inspect_deal_fn)

		if not is_instant_qa:
			UiFx.play_card_flip_3d(cv, {
				"delay": float(deal_idx) * 0.07,
				"duration": 0.34,
				"dir": -1.0 if deal_idx == 0 else 1.0,
				"axis": 0.0,
				"fx_layer": _fx_overlay,
				"rarity": cap_rar_key,
			})
		else:
			cv.reset_flip_3d()

		var price_label: String = "%s VÀNG" % CcHeaderBar._format_num(price_gold)
		var buy_b: CcBevelButton = CcBevelButton.new(price_label, "amber", 8.0)
		buy_b.custom_minimum_size = Vector2(142.0, h46)
		buy_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		buy_b.add_theme_font_size_override("font_size", 14)
		var cap_price: int = price_gold
		var cap_xp: int = deal_xp
		var cap_copies: int = deal_copies
		buy_b.pressed.connect(func() -> void:
			if Session != null and Session.forge_card(cap_id, cap_price, cap_xp):
				Session.add_card_copies({ cap_id: cap_copies })
				if AudioBus != null:
					AudioBus.play_sfx("res://assets/audio/sfx/merge.wav", 0.04, -3.0)
				if _header != null:
					_header.refresh_from_session()
				buy_b.text = "ĐÃ MUA ✓"
				buy_b.configure("green")
				buy_b.disabled = true
				if is_instance_valid(cap_cv):
					if not is_instant_qa:
						UiFx.play_card_flip_3d(cap_cv, {
							"duration": 0.34,
							"dir": 1.0,
							"axis": 0.0,
							"fx_layer": _fx_overlay,
							"rarity": cap_rar_key,
						})
					else:
						cap_cv.reset_flip_3d()
			else:
				buy_b.text = "THIẾU VÀNG"
		)
		svb.add_child(buy_b)

	if is_qa_store_flip_mid and not _store_deal_cards.is_empty():
		var mid_i: int = mini(1, _store_deal_cards.size() - 1)
		var mid_cv: CardView = _store_deal_cards[mid_i]
		var mid_rar: String = deal_rarities[mid_i] if mid_i < deal_rarities.size() else "rare"
		mid_cv.set_flip_3d(0.62, -0.05, 0.12, 1.0, 0.0, false)
		if is_inside_tree():
			get_tree().process_frame.connect(func() -> void:
				if is_instance_valid(mid_cv):
					mid_cv.reset_flip_3d()
					mid_cv.set_flip_3d(0.62, -0.05, 0.12, 1.0, 0.0, false)
					if _fx_overlay != null and is_instance_valid(_fx_overlay):
						var qa_center: Vector2 = mid_cv.get_global_rect().get_center()
						if qa_center.length_squared() < 4.0:
							qa_center = Vector2(760.0, 286.0)
						UiFx.spawn_rarity_flip_burst(_fx_overlay, qa_center, mid_rar)
			, CONNECT_ONE_SHOT)

	if has_store_items:
		var items_hdr_rib: CcRibbonHeader = CcRibbonHeader.new("📦 GÓI VẬT PHẨM CỬA HÀNG", "gold")
		items_hdr_rib.custom_minimum_size = Vector2(0.0, 26.0)
		deals_vb.add_child(items_hdr_rib)

		var items_scroll: ScrollContainer = ScrollContainer.new()
		items_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		items_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		items_scroll.custom_minimum_size = Vector2(0.0, 126.0)
		deals_vb.add_child(items_scroll)

		var items_row: HBoxContainer = HBoxContainer.new()
		items_row.add_theme_constant_override("separation", 8)
		items_scroll.add_child(items_row)

		var item_card_sb: StyleBoxFlat = ThemeFactory._bevel_box(Color("#2D2546"), Color("#D4AF37"), Color("#151024"), 2, 8, 6, 5)
		for it_var: Variant in store_items:
			if not (it_var is Dictionary):
				continue
			var it_dict: Dictionary = (it_var as Dictionary).duplicate(true)
			var it_hid: String = str(it_dict.get("heroId", "")).strip_edges()
			var it_price: int = maxi(0, int(it_dict.get("price", it_dict.get("goldCost", 40))))
			var it_copies: int = maxi(1, int(it_dict.get("copies", 2)))
			var it_xp: int = maxi(0, int(it_dict.get("xpGain", it_copies * 15)))
			var it_hero_d: Dictionary = GameData.get_hero(it_hid) if (GameData != null and it_hid != "") else {}
			var it_name: String = str(it_dict.get("name", it_hero_d.get("name", it_hid if it_hid != "" else "Vật Phẩm"))).strip_edges()

			# Horizontal Store Pack Card (196x114): 3 cards + 2*8px sep = 604px <= 614px viewport (zero right-edge clipping!)
			var it_panel: PanelContainer = PanelContainer.new()
			it_panel.custom_minimum_size = Vector2(196.0, 114.0)
			it_panel.mouse_filter = Control.MOUSE_FILTER_PASS
			it_panel.add_theme_stylebox_override("panel", item_card_sb)
			items_row.add_child(it_panel)

			var it_hb: HBoxContainer = HBoxContainer.new()
			it_hb.alignment = BoxContainer.ALIGNMENT_CENTER
			it_hb.add_theme_constant_override("separation", 6)
			it_hb.mouse_filter = Control.MOUSE_FILTER_PASS
			it_panel.add_child(it_hb)

			var it_art_wrap: CenterContainer = CenterContainer.new()
			it_art_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			it_art_wrap.mouse_filter = Control.MOUSE_FILTER_PASS
			it_hb.add_child(it_art_wrap)
			if it_hid != "" and ((GameData != null and GameData.heroes_by_id.has(it_hid)) or DrawDeck.is_spell_id(it_hid)):
				var it_cv: CardView = CardView.new()
				it_art_wrap.add_child(it_cv)
				it_cv.setup(it_hid, -1, true, Vector2(58.0, 76.0), true)
				it_cv.set_marker("count:%d" % it_copies)
				it_cv.set_interactive(true)
				it_cv.enable_touch_tilt = true
				_store_pack_cards.append(it_cv)
				var cap_it_hid: String = it_hid
				var inspect_pack_fn: Callable = func(_c: CardView) -> void:
					if _card_tooltip != null:
						var cur_deck: Array[String] = Session.get_deck() if Session != null else []
						_card_tooltip.show_for(cap_it_hid, cur_deck, store_hero_ids)
				it_cv.tapped.connect(inspect_pack_fn)
				it_cv.long_pressed.connect(inspect_pack_fn)
			else:
				var chest_ic: Control = Control.new()
				chest_ic.custom_minimum_size = Vector2(58.0, 76.0)
				chest_ic.draw.connect(func() -> void:
					CcDraw.draw_emblem(chest_ic, Rect2(Vector2(5.0, 10.0), Vector2(48.0, 54.0)), "treasure_pile")
				)
				it_art_wrap.add_child(chest_ic)

			var it_vb: VBoxContainer = VBoxContainer.new()
			it_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			it_vb.alignment = BoxContainer.ALIGNMENT_CENTER
			it_vb.add_theme_constant_override("separation", 3)
			it_vb.mouse_filter = Control.MOUSE_FILTER_PASS
			it_hb.add_child(it_vb)

			var it_nm_l: Label = Label.new()
			it_nm_l.text = it_name
			it_nm_l.clip_text = true
			it_nm_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			it_nm_l.add_theme_font_size_override("font_size", 12)
			it_nm_l.add_theme_color_override("font_color", Color("#FEF08A"))
			it_vb.add_child(it_nm_l)

			var it_sub_l: Label = Label.new()
			it_sub_l.text = "×%d · +%d XP" % [it_copies, it_xp]
			it_sub_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			it_sub_l.add_theme_font_size_override("font_size", 11)
			it_sub_l.add_theme_color_override("font_color", Color("#BAE6FD"))
			it_vb.add_child(it_sub_l)

			var it_btn: CcBevelButton = CcBevelButton.new("%s VÀNG" % CcHeaderBar._format_num(it_price), "amber", 6.0)
			it_btn.custom_minimum_size = Vector2(108.0, h44)
			it_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			it_btn.add_theme_font_size_override("font_size", 12)
			var cap_item_dict: Dictionary = it_dict
			it_btn.pressed.connect(func() -> void:
				var buy_origin: Vector2 = it_btn.global_position + it_btn.size * 0.5
				var buy_res: Dictionary = Session.buy_store_item(cap_item_dict) if Session != null else {}
				if not buy_res.is_empty():
					if AudioBus != null:
						AudioBus.play_sfx("res://assets/audio/sfx/merge.wav", 0.04, -3.0)
					UiFx.spawn_shockwave_sparks(_fx_overlay, buy_origin, Color("#FACC15"), 14)
					UiFx.spawn_currency_burst(_fx_overlay, buy_origin, _header, 0, 0, 2)
					if _header != null:
						_header.refresh_from_session()
					it_btn.text = "ĐÃ MUA ✓"
					it_btn.configure("green")
					it_btn.disabled = true
				else:
					if AudioBus != null:
						AudioBus.play_sfx("res://assets/audio/sfx/ui_error.wav", 0.03, -4.0)
					UiFx.shake_control(it_btn, 5.0, 0.20)
					it_btn.text = "THIẾU VÀNG"
			)
			it_vb.add_child(it_btn)


func _open_event_drawer() -> void:
	# Exact Castle Crush Right-Sliding "PRIZES OF THE WEEK + GAME OF THE DAY" Drawer!
	_clear_modals()
	_set_hub_background_interactive(false)
	var touch_scale: float = _mobile_touch_scale()
	var h44: float = maxf(44.0, roundf(44.0 * touch_scale))
	var is_instant_qa: bool = (QA != null and QA.active) or DisplayServer.get_name() == "headless"

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.07, 0.65)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if _is_backdrop_dismiss_input(ev):
			_clear_modals()
	)
	_modal_layer.add_child(dim)

	var drawer: PanelContainer = PanelContainer.new()
	drawer.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	drawer.offset_left = -740.0
	drawer.offset_right = -58.0
	drawer.offset_top = 8.0
	drawer.offset_bottom = -8.0
	var d_sb: StyleBoxFlat = ThemeFactory._bevel_box(Color("#475159"), Color("#D4AF37"), Color("#1E242B"), 4, 12, 20, 16)
	drawer.add_theme_stylebox_override("panel", d_sb)
	_modal_layer.add_child(drawer)
	_active_modal_panel = drawer
	if not is_instant_qa:
		drawer.offset_left = 40.0
		drawer.offset_right = 722.0
		var dtw: Tween = drawer.create_tween().set_parallel(true)
		dtw.tween_property(drawer, "offset_left", -740.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		dtw.tween_property(drawer, "offset_right", -58.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	vb.mouse_filter = Control.MOUSE_FILTER_PASS
	drawer.add_child(vb)

	var ev_cfg: Dictionary = Session.get_events_config() if Session != null else {}
	var ev_prog: Dictionary = Session.get_event_progress() if Session != null else { "wins": 1, "milestones": ev_cfg.get("milestones", []) }
	var hdr_hb: HBoxContainer = HBoxContainer.new()
	vb.add_child(hdr_hb)
	var p_title: Label = Label.new()
	p_title.text = str(ev_cfg.get("title", "PHẦN THƯỞNG TUẦN · ĐẤU TRƯỜNG ELYNDRA"))
	p_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_title.add_theme_font_size_override("font_size", 18)
	hdr_hb.add_child(p_title)
	var close_ev_b: CcBevelButton = ThemeFactory.make_close_button(_clear_modals, Vector2(h44, h44))
	hdr_hb.add_child(close_ev_b)
	if close_ev_b.is_inside_tree():
		close_ev_b.call_deferred("grab_focus")

	# 7-Step Weekly Reward Track with interactive Claimable Milestones (>=44px claim buttons inside 146px milestone cards)
	var track_hb: HBoxContainer = HBoxContainer.new()
	track_hb.add_theme_constant_override("separation", 8)
	track_hb.mouse_filter = Control.MOUSE_FILTER_PASS
	vb.add_child(track_hb)

	var render_track: Array[Callable] = [Callable()]
	render_track[0] = func() -> void:
		for ch_t: Node in track_hb.get_children():
			ch_t.queue_free()
		var cur_ev_prog: Dictionary = Session.get_event_progress() if Session != null else ev_prog
		var cur_wins: int = int(cur_ev_prog.get("wins", 1))
		var prizes: Array = cur_ev_prog.get("milestones", []) as Array
		for pr_v: Variant in prizes:
			var pr: Dictionary = pr_v as Dictionary
			var ms_id: String = str(pr.get("id", ""))
			var is_cl: bool = bool(pr.get("claimed", false))
			var is_claimable: bool = bool(pr.get("claimable", false))
			var req_w: int = maxi(1, int(pr.get("requiredWins", 1)))
			var sp: PanelContainer = PanelContainer.new()
			sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sp.custom_minimum_size = Vector2(74.0, maxf(146.0, roundf(146.0 * touch_scale)))
			sp.mouse_filter = Control.MOUSE_FILTER_PASS
			var active_s: bool = is_claimable or bool(pr.get("highlight", false))
			var border_c: Color = Color("#4ADE80") if is_cl else (Color("#FACC15") if active_s else Color("#64748B"))
			var bg_c: Color = Color("#1F3B2E") if is_cl else (Color("#64748BE8") if is_claimable else Color("#334155B8"))
			sp.add_theme_stylebox_override("panel", ThemeFactory.card_style(border_c, bg_c))
			track_hb.add_child(sp)
			var svb: VBoxContainer = VBoxContainer.new()
			svb.alignment = BoxContainer.ALIGNMENT_CENTER
			svb.add_theme_constant_override("separation", 3)
			svb.mouse_filter = Control.MOUSE_FILTER_PASS
			sp.add_child(svb)
			var ic_c: Control = Control.new()
			ic_c.custom_minimum_size = Vector2(46.0, 44.0)
			ic_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var pkind: String = str(pr.get("iconKey", "silver"))
			ic_c.draw.connect(func() -> void:
				if pkind == "silver" or pkind == "gold" or pkind == "magic":
					CcDraw.draw_chest(ic_c, Rect2(3, 4, 40, 36), pkind)
				elif pkind == "coin":
					CcDraw.draw_coin_3d(ic_c, ic_c.size * 0.5, 17.0)
				else:
					CcDraw.draw_card_back(ic_c, Rect2(9, 2, 28, 40), pkind == "card_epic")
			)
			svb.add_child(ic_c)
			var ql: Label = Label.new()
			ql.text = str(pr.get("label", "1x"))
			ql.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			ql.add_theme_font_size_override("font_size", 14)
			ql.add_theme_color_override("font_color", Color("#FEF08A"))
			svb.add_child(ql)
			if is_cl:
				var cl_l: Label = Label.new()
				cl_l.text = "✓ NHẬN"
				cl_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				cl_l.add_theme_font_size_override("font_size", 11)
				cl_l.add_theme_color_override("font_color", Color("#4ADE80"))
				svb.add_child(cl_l)
			elif is_claimable:
				var claim_b: CcBevelButton = CcBevelButton.new("NHẬN", "amber", 6.0)
				claim_b.set_sparkle(true)
				claim_b.custom_minimum_size = Vector2(64.0, h44)
				claim_b.add_theme_font_size_override("font_size", 11)
				claim_b.pressed.connect(func() -> void:
					var origin_ev: Vector2 = claim_b.global_position + claim_b.size * 0.5
					if Session != null:
						var res_ev: Dictionary = Session.claim_event_milestone(ms_id)
						if not res_ev.is_empty():
							if AudioBus != null:
								AudioBus.play_archetype_sfx("quest_claim", 0.03, -2.5)
							UiFx.spawn_shockwave_sparks(_fx_overlay, origin_ev, Color("#FACC15"), 18)
							UiFx.spawn_currency_burst(_fx_overlay, origin_ev, _header, 6, 3, 2)
							_refresh_data()
							render_track[0].call()
				)
				svb.add_child(claim_b)
			else:
				var req_l: Label = Label.new()
				req_l.text = "%d/%d T" % [mini(cur_wins, req_w), req_w]
				req_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				req_l.add_theme_font_size_override("font_size", 11)
				req_l.add_theme_color_override("font_color", Color("#94A3B8"))
				svb.add_child(req_l)
	render_track[0].call()

	# Game of the Day Section: Giant Gold-Rimmed Mana Hexagon + Mode Title + 2 Big Beveled CTAs
	var gotd_lbl: Label = Label.new()
	gotd_lbl.text = "%s · Thắng mùa này: %d" % [str(ev_cfg.get("resetLabel", "CHẾ ĐỘ HÔM NAY · Đổi mới sau: 04g 33p")), int(ev_prog.get("wins", 1))]
	gotd_lbl.add_theme_font_size_override("font_size", 16)
	gotd_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
	vb.add_child(gotd_lbl)

	var mid_hb: HBoxContainer = HBoxContainer.new()
	mid_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	mid_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_theme_constant_override("separation", 24)
	mid_hb.mouse_filter = Control.MOUSE_FILTER_PASS
	vb.add_child(mid_hb)

	var mode_badge_txt: String = str(ev_cfg.get("modeBadge", "5★"))
	var big_hex: Control = Control.new()
	big_hex.custom_minimum_size = Vector2(138.0, 138.0)
	big_hex.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	big_hex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	big_hex.draw.connect(func() -> void:
		var hc: Vector2 = big_hex.size * 0.5
		CcDraw.draw_mana_hex(big_hex, hc, 54.0, true, false, true)
		var f: Font = ThemeFactory.font_bold()
		if f != null:
			big_hex.draw_string_outline(f, Vector2(0.0, hc.y + 13.0), mode_badge_txt, HORIZONTAL_ALIGNMENT_CENTER, big_hex.size.x, 36, 7, Color("#09070F"))
			big_hex.draw_string(f, Vector2(0.0, hc.y + 13.0), mode_badge_txt, HORIZONTAL_ALIGNMENT_CENTER, big_hex.size.x, 36, Color("#FFFFFF"))
	)
	mid_hb.add_child(big_hex)

	var mode_vb: VBoxContainer = VBoxContainer.new()
	mode_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	mode_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_vb.mouse_filter = Control.MOUSE_FILTER_PASS
	mid_hb.add_child(mode_vb)
	var m_h: Label = Label.new()
	m_h.text = str(ev_cfg.get("modeTitle", "Đấu Trường Cấm & Chọn"))
	m_h.add_theme_font_size_override("font_size", 26)
	mode_vb.add_child(m_h)
	var m_d: Label = Label.new()
	m_d.text = str(ev_cfg.get("subtitle", "Cấm 2 tướng khắc chế · Chọn Snake 5 tướng chủ lực · Ghép sao 3★!"))
	m_d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m_d.add_theme_font_size_override("font_size", 16)
	m_d.add_theme_color_override("font_color", Color("#CBD5E1"))
	mode_vb.add_child(m_d)

	var cta_row: HBoxContainer = HBoxContainer.new()
	cta_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cta_row.add_theme_constant_override("separation", 22)
	vb.add_child(cta_row)

	var cta_h: float = maxf(70.0, roundf(70.0 * touch_scale))
	var b_deck: CcBevelButton = CcBevelButton.new("XEM BỘ BÀI", "blue", 18.0)
	b_deck.custom_minimum_size = Vector2(240.0, cta_h)
	b_deck.add_theme_font_size_override("font_size", 20)
	b_deck.pressed.connect(_on_deck_pressed)
	cta_row.add_child(b_deck)

	var b_go: CcBevelButton = CcBevelButton.new("CHIẾN ĐẤU", "purple", 18.0)
	b_go.custom_minimum_size = Vector2(260.0, cta_h)
	b_go.add_theme_font_size_override("font_size", 24)
	b_go.pressed.connect(_on_draft_pressed)
	cta_row.add_child(b_go)

	# Outward horizontal swipe (dx >= 48px) dismisses right Event drawer
	_bind_horizontal_swipe([drawer, vb, track_hb, mid_hb], func(dx: float) -> void:
		if dx >= 48.0:
			_clear_modals()
	)


func _open_clan_drawer() -> void:
	# Exact Castle Crush Left-Sliding Stone & Gold Clan Drawer (`Viet Nam No.1`)!
	_clear_modals()
	_set_hub_background_interactive(false)
	var touch_scale: float = _mobile_touch_scale()
	var h44: float = maxf(44.0, roundf(44.0 * touch_scale))
	var h46: float = maxf(46.0, roundf(46.0 * touch_scale))
	var is_instant_qa: bool = (QA != null and QA.active) or DisplayServer.get_name() == "headless"

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.07, 0.60)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if _is_backdrop_dismiss_input(ev):
			_clear_modals()
	)
	_modal_layer.add_child(dim)

	var drawer: PanelContainer = PanelContainer.new()
	drawer.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	drawer.offset_left = 58.0
	drawer.offset_right = 568.0
	drawer.offset_top = 8.0
	drawer.offset_bottom = -8.0
	drawer.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#525B65"), Color("#D4AF37"), Color("#1E242B"), 4, 12, 16, 14))
	_modal_layer.add_child(drawer)
	_active_modal_panel = drawer
	if not is_instant_qa:
		drawer.offset_left = -520.0
		drawer.offset_right = -10.0
		var ctw: Tween = drawer.create_tween().set_parallel(true)
		ctw.tween_property(drawer, "offset_left", 58.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		ctw.tween_property(drawer, "offset_right", 568.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	vb.mouse_filter = Control.MOUSE_FILTER_PASS
	drawer.add_child(vb)

	var cst_init: Dictionary = Session.get_clan_state() if Session != null else {
		"name": "Viet Nam No.1", "tag": "VN1", "description": "Bang hội Chiến Tướng Elyndra",
		"memberCount": 38, "maxMembers": 50, "minRankPoints": 800,
		"requestCooldownSec": 14400, "cooldownRemainingSec": 0, "canRequest": true, "messages": [],
	}

	# Clan Top Header: [i] Viet Nam No.1 [X] + Clan Card Request & Donate Row
	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 10)
	vb.add_child(top_hb)

	var info_b: CcBevelButton = CcBevelButton.new("i", "blue", 8.0)
	info_b.custom_minimum_size = Vector2(h44, h44)
	info_b.add_theme_font_size_override("font_size", 22)
	top_hb.add_child(info_b)

	var cname: Label = Label.new()
	cname.text = "%s (%d/%d)" % [str(cst_init.get("name", "Viet Nam No.1")), int(cst_init.get("memberCount", 38)), int(cst_init.get("maxMembers", 50))]
	cname.clip_text = true
	cname.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cname.add_theme_font_size_override("font_size", 21)
	cname.add_theme_color_override("font_color", Color("#FEF08A"))
	top_hb.add_child(cname)
	var close_cl_b: CcBevelButton = ThemeFactory.make_close_button(_clear_modals, Vector2(h44, h44))
	top_hb.add_child(close_cl_b)
	if close_cl_b.is_inside_tree():
		close_cl_b.call_deferred("grab_focus")

	var clan_act_hb: HBoxContainer = HBoxContainer.new()
	clan_act_hb.add_theme_constant_override("separation", 8)
	vb.add_child(clan_act_hb)

	var req_b: CcBevelButton = CcBevelButton.new("Xin Thẻ Bang Hội", "green", 8.0)
	req_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	req_b.custom_minimum_size = Vector2(180.0, h44)
	req_b.add_theme_font_size_override("font_size", 13)
	clan_act_hb.add_child(req_b)

	var donate_b: CcBevelButton = CcBevelButton.new("🤝 QUYÊN GÓP (+Vàng/XP)", "amber", 8.0)
	donate_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	donate_b.custom_minimum_size = Vector2(210.0, h44)
	donate_b.add_theme_font_size_override("font_size", 13)
	clan_act_hb.add_child(donate_b)

	# Toggleable Clan Info Banner
	var info_banner: PanelContainer = PanelContainer.new()
	info_banner.visible = false
	info_banner.add_theme_stylebox_override("panel", ThemeFactory._flat(Color("#232B35"), Color("#38BDF8"), 2, 8, 10, 8))
	vb.add_child(info_banner)
	var info_lbl: Label = Label.new()
	info_lbl.text = "Tag [%s] · %s\nYêu cầu tối thiểu: %d 🏆 · Hồi xin thẻ: %s" % [
		str(cst_init.get("tag", "VN1")),
		str(cst_init.get("description", "")),
		int(cst_init.get("minRankPoints", 800)),
		_format_hms(int(cst_init.get("requestCooldownSec", 14400))),
	]
	info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_lbl.add_theme_font_size_override("font_size", 12)
	info_lbl.add_theme_color_override("font_color", Color("#BAE6FD"))
	info_banner.add_child(info_lbl)
	info_b.pressed.connect(func() -> void:
		info_banner.visible = not info_banner.visible
	)

	# Friendly Battle + Chat Input Row
	var chat_hb: HBoxContainer = HBoxContainer.new()
	chat_hb.add_theme_constant_override("separation", 8)
	vb.add_child(chat_hb)

	var fb_btn: CcBevelButton = CcBevelButton.new("Giao Hữu\nPvP 1v1", "amber", 8.0)
	fb_btn.custom_minimum_size = Vector2(106.0, h46)
	fb_btn.add_theme_font_size_override("font_size", 14)
	fb_btn.pressed.connect(_open_pvp_modal)
	chat_hb.add_child(fb_btn)

	var chat_in: LineEdit = LineEdit.new()
	chat_in.placeholder_text = "Nhập tin nhắn bang hội..."
	chat_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_in.custom_minimum_size = Vector2(160.0, h44)
	chat_hb.add_child(chat_in)

	var send_b: CcBevelButton = CcBevelButton.new("GỬI", "blue", 8.0)
	send_b.custom_minimum_size = Vector2(72.0, h46)
	send_b.add_theme_font_size_override("font_size", 14)
	chat_hb.add_child(send_b)

	# Member Feed List inside ScrollContainer
	var feed_scroll: ScrollContainer = ScrollContainer.new()
	feed_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	feed_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	feed_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	vb.add_child(feed_scroll)

	var feed_vb: VBoxContainer = VBoxContainer.new()
	feed_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feed_vb.add_theme_constant_override("separation", 8)
	feed_vb.mouse_filter = Control.MOUSE_FILTER_PASS
	feed_scroll.add_child(feed_vb)

	var refresh_clan_ui: Array[Callable] = [Callable()]
	refresh_clan_ui[0] = func() -> void:
		var cst: Dictionary = Session.get_clan_state() if Session != null else cst_init
		if bool(cst.get("canRequest", true)):
			req_b.text = "Xin Thẻ Bang Hội"
			req_b.configure("green")
		else:
			req_b.text = "CHỜ %s" % _format_hms(int(cst.get("cooldownRemainingSec", 0)))
			req_b.configure("silver")
		req_b.queue_redraw()
		if bool(cst.get("canDonate", true)):
			donate_b.text = "🤝 QUYÊN GÓP (+Vàng/XP)"
			donate_b.configure("amber")
		else:
			donate_b.text = "🤝 CHỜ %s" % _format_hms(int(cst.get("donateCooldownRemainingSec", 0)))
			donate_b.configure("silver")
		donate_b.queue_redraw()
		for ch_f: Node in feed_vb.get_children():
			ch_f.queue_free()
		var entries: Array = cst.get("messages", []) as Array
		for e_v: Variant in entries:
			var e: Dictionary = e_v as Dictionary
			var ep: PanelContainer = PanelContainer.new()
			ep.mouse_filter = Control.MOUSE_FILTER_PASS
			ep.add_theme_stylebox_override("panel", ThemeFactory._flat(Color("#3E4650"), Color("#64748B"), 1, 6, 10, 8))
			feed_vb.add_child(ep)
			var evb: VBoxContainer = VBoxContainer.new()
			evb.add_theme_constant_override("separation", 2)
			evb.mouse_filter = Control.MOUSE_FILTER_PASS
			ep.add_child(evb)
			var eh: HBoxContainer = HBoxContainer.new()
			eh.mouse_filter = Control.MOUSE_FILTER_PASS
			evb.add_child(eh)
			var nl: Label = Label.new()
			nl.text = "%s · %s" % [str(e.get("sender", "")), str(e.get("role", "Thành Viên"))]
			nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nl.add_theme_font_size_override("font_size", 15)
			nl.add_theme_color_override("font_color", Color("#FEF08A"))
			eh.add_child(nl)
			var tl: Label = Label.new()
			tl.text = str(e.get("timeLabel", ""))
			tl.add_theme_font_size_override("font_size", 12)
			tl.add_theme_color_override("font_color", Color("#94A3B8"))
			eh.add_child(tl)
			var ml: Label = Label.new()
			ml.text = str(e.get("text", ""))
			ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ml.add_theme_font_size_override("font_size", 14)
			ml.add_theme_color_override("font_color", Color(str(e.get("color", "#FFFFFF"))))
			evb.add_child(ml)

	req_b.pressed.connect(func() -> void:
		var req_origin: Vector2 = req_b.global_position + req_b.size * 0.5
		var heroes_pool: Array[String] = _unique_deck_heroes()
		var lead_hero: String = heroes_pool[0] if not heroes_pool.is_empty() else "solan"
		if Session != null:
			var req_res: Dictionary = Session.request_clan_card(lead_hero)
			if not req_res.is_empty():
				if AudioBus != null:
					AudioBus.play_archetype_sfx("quest_claim", 0.03, -3.0)
				UiFx.spawn_shockwave_sparks(_fx_overlay, req_origin, Color("#4ADE80"), 18)
				UiFx.spawn_currency_burst(_fx_overlay, req_origin, _header, 0, 0, 3)
				if _header != null:
					_header.refresh_from_session()
				refresh_clan_ui[0].call()
				return
		if AudioBus != null:
			AudioBus.play_sfx("res://assets/audio/sfx/ui_error.wav", 0.03, -4.0)
		UiFx.shake_control(req_b, 5.0, 0.20)
		refresh_clan_ui[0].call()
	)

	donate_b.pressed.connect(func() -> void:
		var don_origin: Vector2 = donate_b.global_position + donate_b.size * 0.5
		if Session != null:
			var don_res: Dictionary = Session.donate_clan_card()
			if not don_res.is_empty():
				if AudioBus != null:
					AudioBus.play_archetype_sfx("quest_claim", 0.03, -3.0)
				UiFx.spawn_shockwave_sparks(_fx_overlay, don_origin, Color("#FACC15"), 18)
				UiFx.spawn_currency_burst(_fx_overlay, don_origin, _header, 6, 0, 2)
				if _header != null:
					_header.refresh_from_session()
				refresh_clan_ui[0].call()
				return
		if AudioBus != null:
			AudioBus.play_sfx("res://assets/audio/sfx/ui_error.wav", 0.03, -4.0)
		UiFx.shake_control(donate_b, 5.0, 0.20)
		var rem_cd: int = int((Session.get_clan_state() if Session != null else {}).get("donateCooldownRemainingSec", 0))
		donate_b.text = "🤝 CHỜ %s" % _format_hms(rem_cd)
		donate_b.configure("silver")
		donate_b.queue_redraw()
	)

	var submit_chat: Callable = func() -> void:
		if Session != null and Session.post_clan_chat(chat_in.text):
			chat_in.text = ""
			if AudioBus != null:
				AudioBus.play_sfx("res://assets/audio/sfx/ui_click.wav", 0.04, -5.0)
			refresh_clan_ui[0].call()

	send_b.pressed.connect(submit_chat)
	chat_in.text_submitted.connect(func(_txt: String) -> void: submit_chat.call())
	refresh_clan_ui[0].call()

	# Outward horizontal swipe (dx <= -48px) dismisses left Clan drawer
	_bind_horizontal_swipe([drawer, vb, feed_scroll], func(dx: float) -> void:
		if dx <= -48.0:
			_clear_modals()
	)


func _open_news_modal() -> void:
	var vb: VBoxContainer = _make_modal_shell("NHẬT KÝ CHIẾN SỰ (REPLAY 3D) & BẢN TIN ELYNDRA", Vector2(900.0, 540.0))

	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	vb.add_child(cols)

	# Left Column: Deterministic 3D Match History & Replay Launcher
	var hist_vb: VBoxContainer = VBoxContainer.new()
	hist_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hist_vb.size_flags_stretch_ratio = 1.25
	hist_vb.add_theme_constant_override("separation", 8)
	cols.add_child(hist_vb)

	hist_vb.add_child(CcRibbonHeader.new("🎬 LỊCH SỬ TRẬN ĐẤU · PHÁT LẠI 3D", "gold"))

	var hist_list: Array = Session.get_replay_history().duplicate(true) if Session != null else []
	if hist_list.is_empty():
		hist_list = [
			{
				"seed": 2026,
				"playerDeck": GameData.default_arena_deck.duplicate(),
				"enemyDeck": GameData.enemy_arena_deck.duplicate(),
				"difficulty": "normal",
				"mulligan": [],
				"commands": [
					{ "tick": 35, "type": "play", "cid": "seren", "uid": 0, "lane": 1, "x": -9.8 },
					{ "tick": 110, "type": "play", "cid": "solan", "uid": 1, "lane": 1, "x": -10.5 },
					{ "tick": 190, "type": "play", "cid": "ezran", "uid": 2, "lane": 2, "x": -11.2 },
				],
				"winner": 0,
				"mvpHero": "solan",
				"mvpDamage": 2480,
				"highestStar": 2,
				"towers": 2,
				"kills": 11,
				"durationSec": 98,
			},
			{
				"seed": 31337,
				"playerDeck": GameData.default_arena_deck.duplicate(),
				"enemyDeck": GameData.enemy_arena_deck.duplicate(),
				"difficulty": "hard",
				"mulligan": [],
				"commands": [
					{ "tick": 40, "type": "play", "cid": "kael", "uid": 0, "lane": 0, "x": -9.5 },
					{ "tick": 120, "type": "play", "cid": "vesper", "uid": 1, "lane": 1, "x": -11.0 },
				],
				"winner": 0,
				"mvpHero": "vesper",
				"mvpDamage": 3120,
				"highestStar": 3,
				"towers": 3,
				"kills": 14,
				"durationSec": 114,
			},
		]

	for i: int in range(mini(4, hist_list.size())):
		var entry: Dictionary = hist_list[i] as Dictionary
		var is_w: bool = int(entry.get("winner", 0)) == 0
		var mvp_id: String = str(entry.get("mvpHero", "solan"))
		var h_cfg: Dictionary = GameData.get_hero(mvp_id) if GameData != null else {}
		var h_nm: String = str(h_cfg.get("name", mvp_id))
		var r_id: String = str(h_cfg.get("role", "vanguard"))
		var st_cnt: int = clampi(int(entry.get("highestStar", 2)), 1, 3)

		var rp: PanelContainer = PanelContainer.new()
		rp.add_theme_stylebox_override(
			"panel",
			ThemeFactory._flat(Color("#28203F"), Color("#4ADE80") if is_w else Color("#F87171"), 2, 10, 10, 8),
		)
		hist_vb.add_child(rp)

		var rhb: HBoxContainer = HBoxContainer.new()
		rhb.add_theme_constant_override("separation", 10)
		rp.add_child(rhb)

		rhb.add_child(CcIcons.make_control("role", r_id, Vector2(30.0, 30.0), true))

		var info_vb: VBoxContainer = VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 2)
		rhb.add_child(info_vb)

		var mr_hist: Dictionary = Session.get_match_rewards_config() if Session != null else { "win": { "rankPoints": 28 }, "loss": { "rankPoints": 16 } }
		var win_rp_h: int = int((mr_hist["win"] as Dictionary).get("rankPoints", 28))
		var loss_rp_h: int = int((mr_hist["loss"] as Dictionary).get("rankPoints", 16))
		var t_l: Label = Label.new()
		t_l.text = "%s · MVP %s %s" % [("CHIẾN THẮNG (+%d 🏆)" % win_rp_h) if is_w else ("THẤT BẠI (-%d 🏆)" % loss_rp_h), h_nm, "★".repeat(st_cnt)]
		t_l.add_theme_font_size_override("font_size", 14)
		t_l.add_theme_color_override("font_color", Color("#86EFAC") if is_w else Color("#FCA5A5"))
		info_vb.add_child(t_l)

		var s_l: Label = Label.new()
		s_l.text = "Sát thương MVP: %d · Phá trụ: %d · Hạ gục: %d · %ds" % [
			int(entry.get("mvpDamage", 0)),
			int(entry.get("towers", 0)),
			int(entry.get("kills", 0)),
			int(entry.get("durationSec", 90)),
		]
		s_l.add_theme_font_size_override("font_size", 11)
		s_l.add_theme_color_override("font_color", Color("#CBD5E1"))
		info_vb.add_child(s_l)

		var rep_h44: float = maxf(44.0, roundf(44.0 * _mobile_touch_scale()))
		var play_rep_b: CcBevelButton = CcBevelButton.new("▶ XEM 3D", "green", 8.0)
		play_rep_b.custom_minimum_size = Vector2(maxf(108.0, roundf(108.0 * _mobile_touch_scale())), rep_h44)
		play_rep_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		play_rep_b.add_theme_font_size_override("font_size", 13)
		var cap_entry: Dictionary = entry.duplicate(true)
		play_rep_b.pressed.connect(func() -> void:
			if PvpClient != null and PvpClient.is_room_active():
				PvpClient.leave_room()
			if Session != null:
				Session.active_battle = null
				Session.active_replay = cap_entry
			Router.go("battle")
		)
		rhb.add_child(play_rep_b)

	# Right Column: Patch Notes & Announcements
	var news_vb: VBoxContainer = VBoxContainer.new()
	news_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	news_vb.size_flags_stretch_ratio = 0.85
	news_vb.add_theme_constant_override("separation", 8)
	cols.add_child(news_vb)

	news_vb.add_child(CcRibbonHeader.new("📜 BẢN TIN CẬP NHẬT", "crimson"))

	var news_list: Array = Session.get_news_items() if Session != null else [
		{ "title": "ĐẤU ONLINE PvP & CẤM CHỌN 1v1", "body": "Tạo mã phòng trực tuyến 12 ký tự, hỗ trợ cả Bộ bài 14 lá & Cấm Chọn Snake 1v1!" },
		{ "title": "RẠP PHÁT LẠI REPLAY 3D", "body": "Tự động lưu 8 trận gần nhất và phát lại chính xác 100% ở tốc độ 1×/2×/4×." },
		{ "title": "LÒ RÈN & LƯU TRỮ NGUYÊN TỬ", "body": "Rèn nâng cấp thẻ bằng Vàng thật, bảo vệ dữ liệu chống hỏng tệp lưu." },
	]
	for item_v: Variant in news_list:
		var item: Dictionary = item_v as Dictionary
		var card_p: PanelContainer = PanelContainer.new()
		card_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card_p.add_theme_stylebox_override("panel", ThemeFactory.card_style(Color("#A855F7"), Color("#3B1B6ECC")))
		news_vb.add_child(card_p)
		var ivb: VBoxContainer = VBoxContainer.new()
		ivb.add_theme_constant_override("separation", 3)
		card_p.add_child(ivb)
		var h_l: Label = Label.new()
		h_l.text = str(item.get("title", ""))
		h_l.add_theme_font_size_override("font_size", 13)
		h_l.add_theme_color_override("font_color", Color("#FEF08A"))
		ivb.add_child(h_l)
		var b_l: Label = Label.new()
		b_l.text = str(item.get("body", ""))
		b_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b_l.add_theme_font_size_override("font_size", 11)
		ivb.add_child(b_l)


func _on_showcase_hero_tapped(idx: int) -> void:
	if idx < 0 or idx >= _showcase_models.size() or idx >= _showcase_ids.size():
		return
	var hm: HeroModel = _showcase_models[idx]
	var hid: String = _showcase_ids[idx]
	if hm != null and is_instance_valid(hm):
		hm.play_state("attack")
		var base_y: float = hm.position.y
		var tw: Tween = hm.create_tween().set_parallel(true)
		hm.position.y = base_y + 0.24
		hm.scale = Vector3.ONE * 1.14
		tw.tween_property(hm, "position:y", base_y, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(hm, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var role_id: String = str(GameData.get_hero(hid).get("role", "vanguard")) if GameData != null else "vanguard"
	if AudioBus != null:
		AudioBus.play_archetype_sfx(role_id, 0.04, -5.0)
	if _card_tooltip != null:
		_card_tooltip.show_for(hid)


func _open_codex_modal() -> void:
	var vb: VBoxContainer = _make_modal_shell("CẨM NANG 5 TỘC NGUYÊN TỐ & 5 HỆ CHIẾN ĐẤU", Vector2(920.0, 560.0))

	var tip_bar: PanelContainer = PanelContainer.new()
	tip_bar.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#1E1633"), Color("#EAC165")))
	vb.add_child(tip_bar)
	var tip_l: Label = Label.new()
	tip_l.text = "⚔ QUY TẮC KHẮC CHẾ: Đỡ Đòn chắn Đánh Xa · Cận Chiến/Sát Thủ áp sát Pháp Sư · Pháp Sư dọn cụm Đỡ Đòn · Hỗ Trợ duy trì tiền tuyến!"
	tip_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tip_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip_l.add_theme_font_size_override("font_size", 13)
	tip_l.add_theme_color_override("font_color", Color("#FEF08A"))
	tip_bar.add_child(tip_l)

	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 12)
	vb.add_child(cols)

	# Left Column: 5 Combat Roles (Archetypes)
	var role_vb: VBoxContainer = VBoxContainer.new()
	role_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	role_vb.add_theme_constant_override("separation", 6)
	cols.add_child(role_vb)

	var role_hdr: Label = Label.new()
	role_hdr.text = "🛡 5 HỆ CHIẾN ĐẤU (VAI TRÒ TRÊN SÂN)"
	role_hdr.add_theme_font_size_override("font_size", 14)
	role_hdr.add_theme_color_override("font_color", Color("#93C5FD"))
	role_vb.add_child(role_hdr)

	var role_descs: Array[Array] = [
		["guardian", "Đỡ Đòn · Hộ Vệ", "%s Tăng Máu tối đa & Khiên mở giao tranh. Đứng tuyến đầu chắn đạn trụ & cung thủ." % _codex_tier_prefix("guardian", "(2)/(4)/(6)")],
		["vanguard", "Cận Chiến · Tiên Phong", "%s Tăng Sát thương đòn đánh & Tốc chạy. Đột kích mạnh, chém chữ X dồn mục tiêu." % _codex_tier_prefix("vanguard", "(2)/(4)/(6)")],
		["ranger", "Đánh Xa · Du Hiệp", "%s Tăng Tốc đánh liên hoàn. Bắn tên quỹ đạo căng từ tuyến sau, bào máu trụ cực nhanh." % _codex_tier_prefix("ranger", "(2)/(4)/(6)")],
		["mage", "Pháp Sư · Thuật Sư", "%s Khuếch đại Sát thương Kỹ năng & giảm hồi chiêu. Nổ diện rộng xoá sổ đội hình địch." % _codex_tier_prefix("mage", "(2)/(4)/(6)")],
		["support", "Hỗ Trợ · Dẫn Linh", "%s Hồi máu định kỳ & tạo Khiên năng lượng bảo kê chủ lực sống sót qua bão lửa." % _codex_tier_prefix("support", "(2)/(4)/(6)")],
	]
	var roles_meta_map: Dictionary = GameData.roles_by_id if GameData != null else {}
	for rd: Array in role_descs:
		var r_key: String = str(rd[0])
		var r_meta: Dictionary = roles_meta_map.get(r_key, {}) as Dictionary
		var r_hex: String = str(r_meta.get("colorHex", "")).strip_edges()
		if r_hex == "" and r_meta.get("color", null) is String:
			r_hex = str(r_meta["color"]).strip_edges()
		var r_col: Color = Color(r_hex) if r_hex.begins_with("#") else CcIcons.role_color(r_key)
		var r_title: String = _format_codex_trait_title(r_meta, str(rd[1]))
		var r_eff: String = _format_codex_trait_summary(r_key, r_meta, str(rd[2]))
		var rp: PanelContainer = PanelContainer.new()
		rp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rp.add_theme_stylebox_override("panel", ThemeFactory._flat(Color("#2B2342"), r_col, 2, 8, 8, 6))
		role_vb.add_child(rp)
		var rhb: HBoxContainer = HBoxContainer.new()
		rhb.add_theme_constant_override("separation", 8)
		rp.add_child(rhb)
		rhb.add_child(CcIcons.make_control("role", r_key, Vector2(30.0, 30.0), true))
		var rtvb: VBoxContainer = VBoxContainer.new()
		rtvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rtvb.add_theme_constant_override("separation", 2)
		rhb.add_child(rtvb)
		var rt_l: Label = Label.new()
		rt_l.text = r_title
		rt_l.add_theme_font_size_override("font_size", 13)
		rt_l.add_theme_color_override("font_color", r_col.lightened(0.28))
		rtvb.add_child(rt_l)
		var rb_l: Label = Label.new()
		rb_l.text = r_eff
		rb_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rb_l.add_theme_font_size_override("font_size", 11)
		rb_l.add_theme_color_override("font_color", Color("#E2E8F0"))
		rtvb.add_child(rb_l)

	# Right Column: 5 Elemental Origins
	var orig_vb: VBoxContainer = VBoxContainer.new()
	orig_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	orig_vb.add_theme_constant_override("separation", 6)
	cols.add_child(orig_vb)

	var orig_hdr: Label = Label.new()
	orig_hdr.text = "✦ 5 TỘC NGUYÊN TỐ (CỘNG HƯỞNG ĐỘI HÌNH)"
	orig_hdr.add_theme_font_size_override("font_size", 14)
	orig_hdr.add_theme_color_override("font_color", Color("#FDE047"))
	orig_vb.add_child(orig_hdr)

	var orig_descs: Array[Array] = [
		["dawn", "Bình Minh (Dawn)", "%s Hào quang thánh quang tăng Sát thương & Hồi phục bền bỉ cho toàn phe." % _codex_tier_prefix("dawn", "(2)/(4)/(6)"), "#FACC15"],
		["grove", "Lâm Linh (Grove)", "%s Sinh lực cổ thụ gia tăng Máu tối đa & tái tạo giáp tự nhiên." % _codex_tier_prefix("grove", "(2)/(4)/(6)"), "#4ADE80"],
		["void", "Hư Không (Void)", "%s Xuyên phá phòng ngự, bùng nổ sát thương chuẩn & hút sinh lực." % _codex_tier_prefix("void", "(2)/(4)/(6)"), "#C084FC"],
		["frost", "Băng Thệ (Frost)", "%s Đòn đánh phủ sương làm chậm tốc độ di chuyển & đóng băng kẻ địch." % _codex_tier_prefix("frost", "(2)/(4)/(6)"), "#38BDF8"],
		["storm", "Lôi Đình (Storm)", "%s Tích tụ điện quang tăng mạnh Tốc chạy, Tốc đánh & giật sét lan." % _codex_tier_prefix("storm", "(2)/(4)/(6)"), "#F97316"],
	]
	var origins_meta_map: Dictionary = GameData.origins_by_id if GameData != null else {}
	for od: Array in orig_descs:
		var o_key: String = str(od[0])
		var o_meta: Dictionary = origins_meta_map.get(o_key, {}) as Dictionary
		var o_hex: String = str(o_meta.get("colorHex", "")).strip_edges()
		if o_hex == "" and o_meta.get("color", null) is String:
			o_hex = str(o_meta["color"]).strip_edges()
		var o_col: Color = Color(o_hex if o_hex.begins_with("#") else str(od[3]))
		var o_title: String = _format_codex_trait_title(o_meta, str(od[1]))
		var o_eff: String = _format_codex_trait_summary(o_key, o_meta, str(od[2]))
		var op: PanelContainer = PanelContainer.new()
		op.size_flags_vertical = Control.SIZE_EXPAND_FILL
		op.add_theme_stylebox_override("panel", ThemeFactory._flat(Color("#2B2342"), o_col, 2, 8, 8, 6))
		orig_vb.add_child(op)
		var ohb: HBoxContainer = HBoxContainer.new()
		ohb.add_theme_constant_override("separation", 8)
		op.add_child(ohb)
		ohb.add_child(CcIcons.make_control("origin", o_key, Vector2(30.0, 30.0), true))
		var otvb: VBoxContainer = VBoxContainer.new()
		otvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		otvb.add_theme_constant_override("separation", 2)
		ohb.add_child(otvb)
		var ot_l: Label = Label.new()
		ot_l.text = o_title
		ot_l.add_theme_font_size_override("font_size", 13)
		ot_l.add_theme_color_override("font_color", o_col.lightened(0.22))
		otvb.add_child(ot_l)
		var ob_l: Label = Label.new()
		ob_l.text = o_eff
		ob_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ob_l.add_theme_font_size_override("font_size", 11)
		ob_l.add_theme_color_override("font_color", Color("#E2E8F0"))
		otvb.add_child(ob_l)


static func _format_codex_trait_title(meta_d: Dictionary, fallback_title: String) -> String:
	var t_name: String = str(meta_d.get("name", "")).strip_edges()
	var t_title: String = str(meta_d.get("title", "")).strip_edges()
	var chosen: String = fallback_title
	if t_title != "" and t_name != "" and not t_title.contains(t_name):
		chosen = "%s · %s" % [t_name, t_title]
	elif t_title != "":
		chosen = t_title
	elif t_name != "":
		chosen = t_name
	var t_icon: String = str(meta_d.get("icon", "")).strip_edges()
	if t_icon != "" and not chosen.begins_with(t_icon):
		chosen = "%s %s" % [t_icon, chosen]
	return chosen


func _format_codex_trait_summary(tid: String, meta_d: Dictionary, fallback_desc: String) -> String:
	var raw_sum: String = str(meta_d.get("summary", meta_d.get("effect", ""))).strip_edges()
	if raw_sum == "":
		return fallback_desc
	var slash_tiers: String = _codex_tier_slash(tid)
	if slash_tiers == "":
		return raw_sum
	if raw_sum.begins_with("Mốc ") and raw_sum.contains(":"):
		var colon_idx: int = raw_sum.find(":")
		return "Mốc %s:%s" % [slash_tiers, raw_sum.substr(colon_idx + 1)]
	var paren_tiers: String = _codex_tier_prefix(tid, "")
	if not raw_sum.contains(slash_tiers) and (paren_tiers == "" or not raw_sum.contains(paren_tiers)):
		return "%s %s" % [paren_tiers if paren_tiers != "" else ("Mốc %s:" % slash_tiers), raw_sum]
	return raw_sum


func _codex_tier_slash(tid: String) -> String:
	if GameData == null:
		return ""
	var gp: Dictionary = _gameplay_cfg()
	var arena_var: Variant = gp.get("arena", {})
	var arena_cfg: Dictionary = (arena_var as Dictionary) if arena_var is Dictionary else {}
	var tiers_var: Variant = arena_cfg.get("tiers", {})
	var tiers_map: Dictionary = (tiers_var as Dictionary) if tiers_var is Dictionary else {}
	var arr_v: Variant = tiers_map.get(tid, null)
	if arr_v is Array and not (arr_v as Array).is_empty():
		var parts: PackedStringArray = PackedStringArray()
		for item_v: Variant in (arr_v as Array):
			if item_v is Dictionary:
				parts.append(str(int((item_v as Dictionary).get("required", 2))))
		if not parts.is_empty():
			return "/".join(parts)
	return ""


func _codex_tier_prefix(tid: String, fallback: String) -> String:
	if GameData == null:
		return fallback
	var gp: Dictionary = _gameplay_cfg()
	var arena_var: Variant = gp.get("arena", {})
	var arena_cfg: Dictionary = (arena_var as Dictionary) if arena_var is Dictionary else {}
	var tiers_var: Variant = arena_cfg.get("tiers", {})
	var tiers_map: Dictionary = (tiers_var as Dictionary) if tiers_var is Dictionary else {}
	var arr_v: Variant = tiers_map.get(tid, null)
	if arr_v is Array and not (arr_v as Array).is_empty():
		var parts: PackedStringArray = PackedStringArray()
		for item_v: Variant in (arr_v as Array):
			if item_v is Dictionary:
				parts.append("(%d)" % int((item_v as Dictionary).get("required", 2)))
		if not parts.is_empty():
			return "/".join(parts)
	return fallback


func _open_ranking_modal() -> void:
	var vb: VBoxContainer = _make_modal_shell("ĐƯỜNG DANH VỌNG & BẢNG XẾP HẠNG CAO THỦ", Vector2(860.0, 540.0))

	var my_trophies: int = 1212
	if Session != null:
		var sp_r: Dictionary = Session.get_starter_profile()
		var mr_r: Dictionary = Session.get_match_rewards_config()
		var wins: int = int(Session.save_data.get("wins", 0))
		var losses: int = int(Session.save_data.get("losses", 0))
		var win_rp_r: int = int((mr_r["win"] as Dictionary).get("rankPoints", 28))
		var loss_rp_r: int = int((mr_r["loss"] as Dictionary).get("rankPoints", 16))
		my_trophies = maxi(0, int(Session.save_data.get("rankPoints", int(sp_r.get("rankPoints", 1212)) + wins * win_rp_r - losses * loss_rp_r)))
	var my_name: String = str(Session.save_data.get("playerName", "Chiến Tướng")) if Session != null else "Chiến Tướng"

	# Top Trophy Road Tier Strip (unified 8 tiers from Session.get_rank_tiers())
	var road_panel: PanelContainer = PanelContainer.new()
	road_panel.add_theme_stylebox_override("panel", ThemeFactory._flat(Color("#241B38"), Color("#EAC165"), 2, 10, 12, 10))
	vb.add_child(road_panel)

	var road_vb: VBoxContainer = VBoxContainer.new()
	road_vb.add_theme_constant_override("separation", 6)
	road_panel.add_child(road_vb)

	var road_title: Label = Label.new()
	road_title.text = "🏆 LỘ TRÌNH DANH VỌNG MÙA 1 — CÚP HIỆN TẠI: %d 🏆" % my_trophies
	road_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	road_title.add_theme_font_size_override("font_size", 15)
	road_title.add_theme_color_override("font_color", Color("#FEF08A"))
	road_vb.add_child(road_title)

	var tiers_hb: HBoxContainer = HBoxContainer.new()
	tiers_hb.add_theme_constant_override("separation", 5)
	road_vb.add_child(tiers_hb)

	var leagues: Array = Session.get_rank_tiers() if Session != null else []
	for lg_v: Variant in leagues:
		var lg: Dictionary = lg_v as Dictionary
		var min_pts: int = int(lg.get("minPoints", 0))
		var reached: bool = my_trophies >= min_pts
		var lcol: Color = Color(str(lg.get("color", "#A855F7")))
		var lp: PanelContainer = PanelContainer.new()
		lp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lp.add_theme_stylebox_override("panel", ThemeFactory._flat(Color("#362A52") if reached else Color("#181326"), lcol if reached else Color("#475569"), 2, 8, 4, 6))
		tiers_hb.add_child(lp)
		var lvb: VBoxContainer = VBoxContainer.new()
		lvb.alignment = BoxContainer.ALIGNMENT_CENTER
		lp.add_child(lvb)
		var ln: Label = Label.new()
		ln.text = ("✓ " if reached else "") + str(lg.get("name", ""))
		ln.clip_text = true
		ln.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ln.add_theme_font_size_override("font_size", 11)
		ln.add_theme_color_override("font_color", lcol.lightened(0.25) if reached else Color("#94A3B8"))
		lvb.add_child(ln)
		var lt: Label = Label.new()
		lt.text = "%d 🏆" % min_pts
		lt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lt.add_theme_font_size_override("font_size", 11)
		lt.add_theme_color_override("font_color", Color("#FEF08A") if reached else Color("#64748B"))
		lvb.add_child(lt)

	# Server Top Warlords Leaderboard Table inside Vertical ScrollContainer
	var lb_scroll: ScrollContainer = ScrollContainer.new()
	lb_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lb_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lb_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(lb_scroll)

	var lb_vb: VBoxContainer = VBoxContainer.new()
	lb_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lb_vb.add_theme_constant_override("separation", 5)
	lb_scroll.add_child(lb_vb)

	var bots_src: Array = Session.get_leaderboard_bots() if Session != null else []
	var my_clan: String = str(Session.get_clan_state().get("name", "Viet Nam No.1")) if Session != null else "Viet Nam No.1"
	var entries: Array[Dictionary] = []
	for bv: Variant in bots_src:
		if bv is Dictionary:
			var bd: Dictionary = (bv as Dictionary).duplicate()
			bd["is_me"] = false
			entries.append(bd)
	entries.append({
		"name": my_name,
		"clan": my_clan,
		"points": my_trophies,
		"role": "vanguard",
		"is_me": true,
	})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("points", 0)) > int(b.get("points", 0))
	)
	for rank_idx: int in range(entries.size()):
		var w: Dictionary = entries[rank_idx]
		var rank_num: int = rank_idx + 1
		var is_me: bool = bool(w.get("is_me", false))
		var row_p: PanelContainer = PanelContainer.new()
		row_p.custom_minimum_size = Vector2(0.0, 42.0)
		row_p.add_theme_stylebox_override(
			"panel",
			ThemeFactory._flat(Color("#4C1D95") if is_me else Color("#28213D"), Color("#FACC15") if is_me else Color("#64748B"), 2 if is_me else 1, 8, 12, 6),
		)
		lb_vb.add_child(row_p)

		var rhb: HBoxContainer = HBoxContainer.new()
		rhb.add_theme_constant_override("separation", 12)
		row_p.add_child(rhb)

		var rk_l: Label = Label.new()
		rk_l.text = "#%d" % rank_num
		rk_l.custom_minimum_size = Vector2(38.0, 0.0)
		rk_l.add_theme_font_size_override("font_size", 16)
		rk_l.add_theme_color_override("font_color", Color("#FEF08A") if rank_num <= 3 or is_me else Color("#CBD5E1"))
		rhb.add_child(rk_l)

		rhb.add_child(CcIcons.make_control("role", str(w.get("role", "vanguard")), Vector2(22.0, 22.0), true))

		var nm_l: Label = Label.new()
		nm_l.text = "%s%s" % [str(w.get("name", "")), " (BẠN)" if is_me else ""]
		nm_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm_l.add_theme_font_size_override("font_size", 15)
		nm_l.add_theme_color_override("font_color", Color("#FEF08A") if is_me else Color("#FFFFFF"))
		rhb.add_child(nm_l)

		var cl_l: Label = Label.new()
		cl_l.text = "[%s]" % str(w.get("clan", "Viet Nam No.1"))
		cl_l.add_theme_font_size_override("font_size", 13)
		cl_l.add_theme_color_override("font_color", Color("#93C5FD"))
		rhb.add_child(cl_l)

		var tr_l: Label = Label.new()
		tr_l.text = "🏆 %d" % int(w.get("points", 0))
		tr_l.custom_minimum_size = Vector2(90.0, 0.0)
		tr_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tr_l.add_theme_font_size_override("font_size", 15)
		tr_l.add_theme_color_override("font_color", Color("#FDE047"))
		rhb.add_child(tr_l)


func _next_seed() -> int:
	if QA != null and QA.active:
		return 2026
	return int(Time.get_unix_time_from_system()) & 0x7FFFFFFF


func _open_pvp_modal() -> void:
	var vb: VBoxContainer = _make_modal_shell("ĐẤU TRỰC TUYẾN PvP 1v1 · PHÒNG ĐẤU THỜI GIAN THỰC", Vector2(880.0, 520.0))

	var srv_url: String = PvpClient.base_url if PvpClient != null else "http://127.0.0.1:8787"
	var top_pvp_hb: HBoxContainer = HBoxContainer.new()
	top_pvp_hb.add_theme_constant_override("separation", 10)
	vb.add_child(top_pvp_hb)

	var status_pill: PanelContainer = PanelContainer.new()
	status_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_pill.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#132822"), Color("#4ADE80")))
	top_pvp_hb.add_child(status_pill)

	var status_lbl: Label = Label.new()
	status_lbl.text = "🟢 MÁY CHỦ PvP SẴN SÀNG · %s" % srv_url
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_lbl.add_theme_font_size_override("font_size", 13)
	status_lbl.add_theme_color_override("font_color", Color("#86EFAC"))
	status_pill.add_child(status_lbl)

	var pvp_ts: float = _mobile_touch_scale()
	var pvp_h44: float = maxf(44.0, roundf(44.0 * pvp_ts))
	var pvp_h52: float = maxf(52.0, roundf(52.0 * pvp_ts))
	var sel_mode: Array[String] = ["custom"]
	var m_custom_b: CcBevelButton = CcBevelButton.new("BỘ BÀI 14 LÁ", "amber", 8.0)
	m_custom_b.custom_minimum_size = Vector2(maxf(136.0, roundf(136.0 * pvp_ts)), pvp_h44)
	m_custom_b.add_theme_font_size_override("font_size", 12)
	top_pvp_hb.add_child(m_custom_b)

	var m_draft_b: CcBevelButton = CcBevelButton.new("CẤM CHỌN 1v1", "stone", 8.0)
	m_draft_b.custom_minimum_size = Vector2(maxf(140.0, roundf(140.0 * pvp_ts)), pvp_h44)
	m_draft_b.add_theme_font_size_override("font_size", 12)
	top_pvp_hb.add_child(m_draft_b)

	m_custom_b.pressed.connect(func() -> void:
		sel_mode[0] = "custom"
		m_custom_b.configure("amber")
		m_draft_b.configure("stone")
	)
	m_draft_b.pressed.connect(func() -> void:
		sel_mode[0] = "draft"
		m_custom_b.configure("stone")
		m_draft_b.configure("amber")
	)

	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	vb.add_child(cols)

	# Left Card: Host / Create Room
	var host_p: PanelContainer = PanelContainer.new()
	host_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_p.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#2B2344"), Color("#EAC165"), Color("#161126"), 3, 12, 16, 14))
	cols.add_child(host_p)

	var hvb: VBoxContainer = VBoxContainer.new()
	hvb.alignment = BoxContainer.ALIGNMENT_CENTER
	hvb.add_theme_constant_override("separation", 10)
	host_p.add_child(hvb)

	hvb.add_child(CcRibbonHeader.new("CHỦ PHÒNG · TẠO MÃ ĐẤU", "gold"))

	var h_desc: Label = Label.new()
	h_desc.text = "Tạo phòng đấu Arena 14 lá trên máy chủ và gửi mã phòng 12 ký tự cho bạn bè để giao chiến trực tiếp!"
	h_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_desc.add_theme_font_size_override("font_size", 13)
	h_desc.add_theme_color_override("font_color", Color("#E2E8F0"))
	hvb.add_child(h_desc)

	var code_well: PanelContainer = PanelContainer.new()
	code_well.custom_minimum_size = Vector2(0.0, 56.0)
	code_well.add_theme_stylebox_override("panel", ThemeFactory._flat(Color("#120D1F"), Color("#FACC15"), 2, 10, 12, 8))
	hvb.add_child(code_well)

	var code_lbl: Label = Label.new()
	var init_code: String = "A8F419C20E7B" if (QA != null and QA.active) else (PvpClient.room_code if (PvpClient != null and PvpClient.room_code != "") else "CHƯA TẠO PHÒNG")
	code_lbl.text = init_code
	code_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	code_lbl.add_theme_font_size_override("font_size", 22)
	code_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
	code_well.add_child(code_lbl)

	var wait_lbl: Label = Label.new()
	wait_lbl.text = "⏳ Đang chờ Chiến Tướng thứ 2 vào phòng..." if (QA != null and QA.active) else "Nhấn [TẠO PHÒNG MỚI] để lấy mã phòng trực tuyến."
	wait_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wait_lbl.add_theme_font_size_override("font_size", 13)
	wait_lbl.add_theme_color_override("font_color", Color("#7DD3FC"))
	hvb.add_child(wait_lbl)

	var host_btns: HBoxContainer = HBoxContainer.new()
	host_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	host_btns.add_theme_constant_override("separation", 10)
	hvb.add_child(host_btns)

	var create_b: CcBevelButton = CcBevelButton.new("TẠO PHÒNG MỚI", "green", 12.0)
	create_b.custom_minimum_size = Vector2(184.0, pvp_h52)
	create_b.add_theme_font_size_override("font_size", 16)
	host_btns.add_child(create_b)

	var copy_b: CcBevelButton = CcBevelButton.new("SAO CHÉP MÃ", "amber", 10.0)
	copy_b.custom_minimum_size = Vector2(142.0, pvp_h52)
	copy_b.add_theme_font_size_override("font_size", 14)
	copy_b.pressed.connect(func() -> void:
		if code_lbl.text != "" and code_lbl.text != "CHƯA TẠO PHÒNG":
			DisplayServer.clipboard_set(code_lbl.text)
			wait_lbl.text = "✓ Đã sao chép mã %s vào bộ nhớ tạm!" % code_lbl.text
	)
	host_btns.add_child(copy_b)

	# Right Card: Join Room by Code
	var join_p: PanelContainer = PanelContainer.new()
	join_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_p.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#2B2344"), Color("#38BDF8"), Color("#161126"), 3, 12, 16, 14))
	cols.add_child(join_p)

	var jvb: VBoxContainer = VBoxContainer.new()
	jvb.alignment = BoxContainer.ALIGNMENT_CENTER
	jvb.add_theme_constant_override("separation", 10)
	join_p.add_child(jvb)

	jvb.add_child(CcRibbonHeader.new("KHÁCH MỜI · NHẬP MÃ PHÒNG", "crimson"))

	var j_desc: Label = Label.new()
	j_desc.text = "Nhập mã phòng từ người chơi khác để lập tức ghép trận đối kháng trực tuyến (hỗ trợ Đổi bài & Biểu cảm 2 chiều)."
	j_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	j_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	j_desc.add_theme_font_size_override("font_size", 13)
	j_desc.add_theme_color_override("font_color", Color("#E2E8F0"))
	jvb.add_child(j_desc)

	var code_in: LineEdit = LineEdit.new()
	code_in.placeholder_text = "Nhập mã phòng 12 ký tự (VD: A8F419C20E7B)..."
	code_in.alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_in.max_length = 24
	code_in.custom_minimum_size = Vector2(0.0, 52.0)
	code_in.add_theme_font_size_override("font_size", 18)
	jvb.add_child(code_in)

	var j_msg: Label = Label.new()
	j_msg.text = "Bộ bài mang theo: 14 lá chuẩn Arena hiện tại của bạn"
	j_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	j_msg.add_theme_font_size_override("font_size", 13)
	j_msg.add_theme_color_override("font_color", Color("#C4B5FD"))
	jvb.add_child(j_msg)

	var join_btns: HBoxContainer = HBoxContainer.new()
	join_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	join_btns.add_theme_constant_override("separation", 10)
	jvb.add_child(join_btns)

	var paste_b: CcBevelButton = CcBevelButton.new("DÁN MÃ", "stone", 10.0)
	paste_b.custom_minimum_size = Vector2(116.0, pvp_h52)
	paste_b.add_theme_font_size_override("font_size", 14)
	paste_b.pressed.connect(func() -> void:
		code_in.text = DisplayServer.clipboard_get().strip_edges().to_upper()
	)
	join_btns.add_child(paste_b)

	var join_b: CcBevelButton = CcBevelButton.new("VÀO PHÒNG NGAY!", "purple", 12.0)
	join_b.custom_minimum_size = Vector2(204.0, pvp_h52)
	join_b.add_theme_font_size_override("font_size", 16)
	join_btns.add_child(join_b)

	create_b.pressed.connect(func() -> void:
		if PvpClient == null:
			return
		create_b.disabled = true
		wait_lbl.text = "Đang kết nối máy chủ tạo phòng..."
		var deck_cards: Array = Session.get_deck() if Session != null else GameData.default_arena_deck.duplicate()
		var res: Dictionary = await PvpClient.create_room(deck_cards, sel_mode[0])
		if not is_instance_valid(wait_lbl):
			return
		create_b.disabled = false
		if res.has("error"):
			wait_lbl.text = "⚠ " + str(res["error"])
			wait_lbl.add_theme_color_override("font_color", Color("#FCA5A5"))
		else:
			code_lbl.text = str(res.get("code", PvpClient.room_code))
			wait_lbl.text = "⏳ Đang chờ đối thủ nhập mã %s..." % code_lbl.text
			wait_lbl.add_theme_color_override("font_color", Color("#86EFAC"))
	)

	join_b.pressed.connect(func() -> void:
		if PvpClient == null:
			return
		join_b.disabled = true
		j_msg.text = "Đang vào phòng đấu..."
		var deck_cards: Array = Session.get_deck() if Session != null else GameData.default_arena_deck.duplicate()
		var res: Dictionary = await PvpClient.join_room(code_in.text, deck_cards, sel_mode[0])
		if not is_instance_valid(j_msg):
			return
		join_b.disabled = false
		if res.has("error"):
			j_msg.text = "⚠ " + str(res["error"])
			j_msg.add_theme_color_override("font_color", Color("#FCA5A5"))
		elif not bool(res.get("waiting", true)):
			if Session != null:
				Session.active_battle = null
			Router.go("draft" if str(res.get("mode", "")) == "draft" else "mulligan")
	)

	if PvpClient != null:
		var on_room_pkt: Callable = func(pkt: Dictionary) -> void:
			if not is_instance_valid(wait_lbl):
				return
			if not bool(pkt.get("waiting", true)) and str(pkt.get("code", "")) != "":
				if Session != null:
					Session.active_battle = null
				Router.go("draft" if str(pkt.get("mode", "")) == "draft" else "mulligan")
		if not PvpClient.room_updated.is_connected(on_room_pkt):
			PvpClient.room_updated.connect(on_room_pkt)
		if QA == null or not QA.active:
			_probe_pvp_health_for_label(status_lbl, status_pill, srv_url)


func _probe_pvp_health_for_label(lbl: Label, pill: PanelContainer, srv_url: String) -> void:
	var ok: bool = await PvpClient.check_health()
	if not is_instance_valid(lbl) or not is_instance_valid(pill):
		return
	if ok:
		lbl.text = "🟢 MÁY CHỦ PvP TRỰC TUYẾN SẴN SÀNG · %s" % srv_url
		lbl.add_theme_color_override("font_color", Color("#86EFAC"))
		pill.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#132822"), Color("#4ADE80")))
	else:
		lbl.text = "🟠 MÁY CHỦ CHƯA BẬT (%s) — Chạy `npm run start` để mở PvP" % srv_url
		lbl.add_theme_color_override("font_color", Color("#FDE047"))
		pill.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#2E2112"), Color("#F59E0B")))


func _open_quests_modal() -> void:
	var vb: VBoxContainer = _make_modal_shell("NHIỆM VỤ NGÀY & THÀNH TỰU CHIẾN TRƯỜNG", Vector2(910.0, 552.0))
	vb.mouse_filter = Control.MOUSE_FILTER_PASS
	var q_ts: float = _mobile_touch_scale()
	var q_h44: float = maxf(44.0, roundf(44.0 * q_ts))
	var q_btn_w: float = maxf(114.0, roundf(114.0 * q_ts))
	_quests_active_tab = "daily"

	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	top_bar.add_theme_constant_override("separation", 12)
	vb.add_child(top_bar)

	var q_init_list: Array[Dictionary] = Session.get_quests_catalog() if Session != null else []
	var daily_cnt_q: int = 0
	var achieve_cnt_q: int = 0
	for q_i: Dictionary in q_init_list:
		var raw_c: String = str(q_i.get("category", "daily"))
		if raw_c == "achieve" or raw_c == "achievement":
			achieve_cnt_q += 1
		else:
			daily_cnt_q += 1

	var tab_daily: CcBevelButton = CcBevelButton.new("☀ NHIỆM VỤ NGÀY (%d)" % daily_cnt_q, "amber", 10.0)
	tab_daily.custom_minimum_size = Vector2(236.0, q_h44)
	tab_daily.add_theme_font_size_override("font_size", 15)
	top_bar.add_child(tab_daily)

	var tab_achieve: CcBevelButton = CcBevelButton.new("🏆 THÀNH TỰU CHIẾN TRƯỜNG (%d)" % achieve_cnt_q, "stone", 10.0)
	tab_achieve.custom_minimum_size = Vector2(276.0, q_h44)
	tab_achieve.add_theme_font_size_override("font_size", 15)
	top_bar.add_child(tab_achieve)

	var sp_q: Control = Control.new()
	sp_q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(sp_q)

	var summary_pill: PanelContainer = PanelContainer.new()
	summary_pill.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#132822"), Color("#4ADE80")))
	top_bar.add_child(summary_pill)
	var summary_lbl: Label = Label.new()
	summary_lbl.add_theme_font_size_override("font_size", 13)
	summary_lbl.add_theme_color_override("font_color", Color("#86EFAC"))
	summary_pill.add_child(summary_lbl)

	var scroll_q: ScrollContainer = ScrollContainer.new()
	scroll_q.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll_q.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_q.mouse_filter = Control.MOUSE_FILTER_PASS
	vb.add_child(scroll_q)

	var list_vb: VBoxContainer = VBoxContainer.new()
	list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vb.add_theme_constant_override("separation", 8)
	list_vb.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll_q.add_child(list_vb)

	var cur_cat: Array[String] = ["daily"]
	var populate_fn: Array[Callable] = [Callable()]
	populate_fn[0] = func() -> void:
		for ch: Node in list_vb.get_children():
			ch.queue_free()
		var all_q: Array[Dictionary] = Session.get_quests_catalog() if Session != null else []
		var done_cnt: int = 0
		var ready_cnt: int = 0
		for q_chk: Dictionary in all_q:
			if bool(q_chk.get("claimed", false)) or bool(q_chk.get("claimable", false)):
				done_cnt += 1
			if bool(q_chk.get("claimable", false)):
				ready_cnt += 1
		summary_lbl.text = "Hoàn thành: %d/%d · Có thể nhận: %d" % [done_cnt, all_q.size(), ready_cnt]

		for q: Dictionary in all_q:
			var q_cat_raw: String = str(q.get("category", "daily"))
			var norm_cat: String = "achieve" if q_cat_raw == "achievement" else q_cat_raw
			if norm_cat != cur_cat[0]:
				continue
			var qid: String = str(q["id"])
			var is_cl: bool = bool(q.get("claimed", false))
			var is_rdy: bool = bool(q.get("claimable", false))
			var cur_v: int = int(q.get("current", 0))
			var tgt_v: int = maxi(1, int(q.get("target", 1)))

			var card_p: PanelContainer = PanelContainer.new()
			card_p.mouse_filter = Control.MOUSE_FILTER_PASS
			var b_col: Color = Color("#4ADE80") if is_rdy else (Color("#64748B") if is_cl else Color("#D4AF37"))
			card_p.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#2D2546") if not is_cl else Color("#1E1B2B"), b_col, Color("#151024"), 3, 10, 14, 10))
			list_vb.add_child(card_p)

			var rhb: HBoxContainer = HBoxContainer.new()
			rhb.add_theme_constant_override("separation", 12)
			rhb.mouse_filter = Control.MOUSE_FILTER_PASS
			card_p.add_child(rhb)

			var ic_ctrl: Control = CcIcons.make_control(str(q.get("iconGroup", "stat")), str(q.get("iconKey", "star")), Vector2(42.0, 42.0), true)
			ic_ctrl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			rhb.add_child(ic_ctrl)

			var mid_vb: VBoxContainer = VBoxContainer.new()
			mid_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			mid_vb.add_theme_constant_override("separation", 3)
			mid_vb.mouse_filter = Control.MOUSE_FILTER_PASS
			rhb.add_child(mid_vb)

			var t_hb: HBoxContainer = HBoxContainer.new()
			t_hb.add_theme_constant_override("separation", 8)
			t_hb.mouse_filter = Control.MOUSE_FILTER_PASS
			mid_vb.add_child(t_hb)

			var qlbl: Label = Label.new()
			qlbl.text = str(q.get("title", ""))
			qlbl.add_theme_font_size_override("font_size", 16)
			qlbl.add_theme_color_override("font_color", Color("#FEF08A") if is_rdy else Color("#F8FAFC"))
			t_hb.add_child(qlbl)

			var dlbl: Label = Label.new()
			dlbl.text = "·  " + str(q.get("desc", ""))
			dlbl.add_theme_font_size_override("font_size", 13)
			dlbl.add_theme_color_override("font_color", Color("#CBD5E1"))
			t_hb.add_child(dlbl)

			var prog_hb: HBoxContainer = HBoxContainer.new()
			prog_hb.add_theme_constant_override("separation", 8)
			prog_hb.mouse_filter = Control.MOUSE_FILTER_PASS
			mid_vb.add_child(prog_hb)

			var pbar: ProgressBar = ProgressBar.new()
			pbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pbar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			pbar.custom_minimum_size = Vector2(220.0, 16.0)
			pbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pbar.max_value = float(tgt_v)
			pbar.value = float(mini(cur_v, tgt_v))
			pbar.show_percentage = false
			pbar.add_theme_stylebox_override("background", ThemeFactory.pill(Color("#0E0A1B"), Color("#475569")))
			pbar.add_theme_stylebox_override("fill", ThemeFactory.pill(Color("#22C55E") if (is_rdy or is_cl) else Color("#38BDF8"), Color("#86EFAC") if (is_rdy or is_cl) else Color("#BAE6FD")))
			prog_hb.add_child(pbar)

			var ptxt: Label = Label.new()
			ptxt.text = "%d/%d" % [mini(cur_v, tgt_v), tgt_v]
			ptxt.custom_minimum_size = Vector2(46.0, 0.0)
			ptxt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			ptxt.add_theme_font_size_override("font_size", 13)
			ptxt.add_theme_color_override("font_color", Color("#86EFAC") if (is_rdy or is_cl) else Color("#BAE6FD"))
			prog_hb.add_child(ptxt)

			# Reward Cluster (3D Coin + 3D Emerald)
			var rew_hb: HBoxContainer = HBoxContainer.new()
			rew_hb.alignment = BoxContainer.ALIGNMENT_CENTER
			rew_hb.add_theme_constant_override("separation", 6)
			rew_hb.mouse_filter = Control.MOUSE_FILTER_PASS
			rhb.add_child(rew_hb)

			var rew_icon: Control = Control.new()
			rew_icon.custom_minimum_size = Vector2(138.0, 36.0)
			rew_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var g_amt: int = int(q.get("gold", 200))
			var gm_amt: int = int(q.get("gems", 10))
			rew_icon.draw.connect(func() -> void:
				CcDraw.draw_coin_3d(rew_icon, Vector2(14.0, 18.0), 11.5)
				CcDraw.draw_gem_3d(rew_icon, Vector2(82.0, 18.0), 11.0, Color("#22C55E"))
				var f: Font = ThemeFactory.font_bold()
				if f != null:
					rew_icon.draw_string_outline(f, Vector2(28.0, 23.5), "+%d" % g_amt, HORIZONTAL_ALIGNMENT_LEFT, 50.0, 14, 4, Color("#09070F"))
					rew_icon.draw_string(f, Vector2(28.0, 23.5), "+%d" % g_amt, HORIZONTAL_ALIGNMENT_LEFT, 50.0, 14, Color("#FEF08A"))
					rew_icon.draw_string_outline(f, Vector2(96.0, 23.5), "+%d" % gm_amt, HORIZONTAL_ALIGNMENT_LEFT, 42.0, 14, 4, Color("#09070F"))
					rew_icon.draw_string(f, Vector2(96.0, 23.5), "+%d" % gm_amt, HORIZONTAL_ALIGNMENT_LEFT, 42.0, 14, Color("#86EFAC"))
			)
			rew_hb.add_child(rew_icon)

			if is_rdy:
				var cbtn: CcBevelButton = CcBevelButton.new("NHẬN!", "green", 10.0)
				cbtn.set_sparkle(true)
				cbtn.custom_minimum_size = Vector2(q_btn_w, q_h44)
				cbtn.add_theme_font_size_override("font_size", 15)
				cbtn.pressed.connect(func() -> void:
					var origin_p: Vector2 = cbtn.global_position + cbtn.size * 0.5
					var res_q: Dictionary = Session.claim_quest(qid) if Session != null else {}
					if not res_q.is_empty():
						if AudioBus != null:
							AudioBus.play_archetype_sfx("quest_claim", 0.03, -2.5)
						UiFx.spawn_shockwave_sparks(_fx_overlay, origin_p, Color("#4ADE80"), 18)
						UiFx.spawn_currency_burst(_fx_overlay, origin_p, _header, 6, 3, 2)
						populate_fn[0].call()
				)
				rhb.add_child(cbtn)
			elif is_cl:
				var dbtn: CcBevelButton = CcBevelButton.new("ĐÃ NHẬN ✓", "stone", 10.0)
				dbtn.disabled = true
				dbtn.custom_minimum_size = Vector2(q_btn_w, q_h44)
				dbtn.add_theme_font_size_override("font_size", 13)
				rhb.add_child(dbtn)
			else:
				var gbtn: CcBevelButton = CcBevelButton.new("ĐẾN NGAY ▶", "blue", 10.0)
				gbtn.custom_minimum_size = Vector2(q_btn_w, q_h44)
				gbtn.add_theme_font_size_override("font_size", 13)
				var st_key: String = str(q.get("stat", ""))
				gbtn.pressed.connect(func() -> void:
					_clear_modals()
					if st_key == "sandboxTested":
						_on_sandbox_pressed()
					elif st_key == "cardsForged":
						_on_deck_pressed()
					elif st_key == "chestsOpened":
						_open_chest_reward()
					else:
						_on_quick_pressed()
				)
				rhb.add_child(gbtn)

	var set_quest_tab: Callable = func(target_cat: String) -> void:
		if cur_cat[0] == target_cat:
			return
		cur_cat[0] = target_cat
		_quests_active_tab = target_cat
		tab_daily.configure("amber" if target_cat == "daily" else "stone")
		tab_achieve.configure("amber" if target_cat == "achieve" else "stone")
		populate_fn[0].call()

	tab_daily.pressed.connect(func() -> void:
		set_quest_tab.call("daily")
	)
	tab_achieve.pressed.connect(func() -> void:
		set_quest_tab.call("achieve")
	)
	var quest_panel: Control = _active_modal_panel if _active_modal_panel != null else vb
	_bind_horizontal_swipe([quest_panel, vb, scroll_q], func(dx: float) -> void:
		if absf(dx) >= 48.0:
			set_quest_tab.call("achieve" if cur_cat[0] == "daily" else "daily")
	)
	populate_fn[0].call()


func _on_sandbox_pressed() -> void:
	if PvpClient != null and PvpClient.is_room_active():
		PvpClient.leave_room()
	if Session != null:
		Session.end_campaign_run()
		Session.sandbox_mode = true
		Session.active_replay = {}
		Session.active_battle = null
	Router.go("battle")


func _on_draft_pressed() -> void:
	if PvpClient != null and PvpClient.is_room_active():
		PvpClient.leave_room()
	if Session != null:
		Session.end_campaign_run()
		Session.sandbox_mode = false
		Session.match_seed = _next_seed()
		Session.active_battle = null
	Router.go("draft")


func _on_quick_pressed() -> void:
	if PvpClient != null and PvpClient.is_room_active():
		PvpClient.leave_room()
	if Session != null:
		Session.end_campaign_run()
		Session.sandbox_mode = false
		Session.pending_player_deck = Session.get_deck()
		Session.pending_enemy_deck = GameData.enemy_arena_deck.duplicate()
		Session.match_seed = _next_seed()
		Session.active_battle = null
	Router.go("mulligan")


func _on_campaign_pressed() -> void:
	if PvpClient != null and PvpClient.is_room_active():
		PvpClient.leave_room()
	if Session != null:
		Session.end_campaign_run()
	Router.go("campaign")


func _on_deck_pressed() -> void:
	Router.go("deck")


func _open_settings() -> void:
	Router.push_overlay(str(Router.SCENES["settings"]))


func _trigger_showcase_idle_pose(idx: int) -> void:
	if idx < 0 or idx >= _showcase_models.size():
		return
	var hm: HeroModel = _showcase_models[idx]
	if hm == null or not is_instance_valid(hm):
		return
	hm.play_state("attack" if randf() < 0.6 else "cast")
	var ring_mi: MeshInstance3D = hm.get_node_or_null("TeamRing") as MeshInstance3D
	if ring_mi != null and ring_mi.material_override is StandardMaterial3D:
		var rmat: StandardMaterial3D = ring_mi.material_override as StandardMaterial3D
		var base_e: float = rmat.emission_energy_multiplier
		var rtw: Tween = hm.create_tween()
		rtw.tween_property(rmat, "emission_energy_multiplier", 3.6, 0.25)
		rtw.tween_property(rmat, "emission_energy_multiplier", base_e, 0.65)
	var base_y: float = hm.position.y
	var ptw: Tween = hm.create_tween()
	ptw.tween_property(hm, "position:y", base_y + 0.14, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	ptw.tween_property(hm, "position:y", base_y, 0.24).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	ptw.tween_interval(0.85)
	ptw.tween_callback(func() -> void:
		if is_instance_valid(hm):
			hm.play_state("idle")
	)


static func _format_hms(total_sec: int) -> String:
	var s: int = maxi(0, total_sec)
	var h: int = s / 3600
	var m: int = (s % 3600) / 60
	var sec: int = s % 60
	return "%d:%02d:%02d" % [h, m, sec]


func _speedup_gem_cost(rem_sec: int) -> int:
	var sp_cfg: Dictionary = (Session.get_chests_config().get("speedup", {}) as Dictionary) if Session != null else {}
	var sec_per_gem: float = maxf(1.0, float(sp_cfg.get("secondsPerGem", 600)))
	var min_g: int = maxi(1, int(sp_cfg.get("minGems", 1)))
	var max_g: int = maxi(min_g, int(sp_cfg.get("maxGems", 24)))
	return clampi(int(ceil(float(maxi(1, rem_sec)) / sec_per_gem)), min_g, max_g)


func _tick_chest_timers() -> void:
	if Session == null:
		return
	var changed: bool = false
	for i: int in range(3):
		var cur: int = Session.get_chest_remaining(i)
		if cur > 0:
			Session.set_chest_remaining(i, cur - 1, false)
			changed = true
	if changed:
		_refresh_chest_slots()
	if _store_deals_rib != null and is_instance_valid(_store_deals_rib):
		var rem_day_sec: int = 86400 - (int(Time.get_unix_time_from_system()) % 86400)
		_store_deals_rib.title_text = "Tướng Tinh Tuyển Hôm Nay · Làm mới sau %s" % _format_hms(rem_day_sec)
		_store_deals_rib.queue_redraw()
	if _timed_chest_modal_lbl != null and is_instance_valid(_timed_chest_modal_lbl) and _timed_chest_modal_slot >= 0:
		var rem_m: int = Session.get_chest_remaining(_timed_chest_modal_slot)
		if rem_m <= 0:
			var open_s: int = _timed_chest_modal_slot
			_clear_modals()
			_open_chest_reward(open_s)
		else:
			_timed_chest_modal_lbl.text = "⏳ Còn lại: %s" % _format_hms(rem_m)
			if _timed_chest_speedup_btn != null and is_instance_valid(_timed_chest_speedup_btn):
				_timed_chest_speedup_btn.text = "MỞ NGAY\n%d NGỌC" % _speedup_gem_cost(rem_m)


func _on_victory_chest_pressed() -> void:
	if Session == null:
		_open_chest_reward(-2)
		return
	var vprog: Dictionary = Session.get_victory_crown_progress()
	if bool(vprog.get("ready", false)):
		_open_chest_reward(-2)
	else:
		if AudioBus != null:
			AudioBus.play_sfx("res://assets/audio/sfx/ui_error.wav", 0.03, -4.0)
		if _vic_chest_btn != null:
			UiFx.shake_control(_vic_chest_btn, 6.0, 0.22)


func _on_ready_chest_pressed() -> void:
	if Session == null:
		_open_chest_reward()
		return
	var r_gems: int = int(Session.get_chests_config().get("readyOpenGems", 24))
	if Session.spend_gems(r_gems):
		_open_chest_reward()
	else:
		if AudioBus != null:
			AudioBus.play_sfx("res://assets/audio/sfx/ui_error.wav", 0.03, -4.0)
		if _ready_chest_btn != null:
			UiFx.shake_control(_ready_chest_btn, 6.0, 0.22)
			_ready_chest_btn.text = "THIẾU NGỌC"
			_ready_chest_btn.set_sparkle(false)
			_ready_chest_btn.configure("silver")


func _refresh_chest_slots() -> void:
	var castle_lv: int = Session.get_castle_level() if Session != null else (_header.castle_level if _header != null else 5)
	var defaults_t: Array = (Session.get_chests_config().get("initialUnlockSeconds", [6852, 10800, 14400]) as Array) if Session != null else [6852, 10800, 14400]
	for i: int in range(mini(3, _chest_slot_btns.size())):
		var b: CcBevelButton = _chest_slot_btns[i]
		if b == null or not is_instance_valid(b):
			continue
		var rem_s: int = Session.get_chest_remaining(i) if Session != null else int(defaults_t[i])
		if rem_s <= 0:
			b.text = "MỞ NGAY!\nThành %d" % castle_lv
			b.draw_chest_tier = "ready"
			b.configure("green")
			b.set_sparkle(true)
		else:
			b.text = "%s\nThành %d" % [_format_hms(rem_s), castle_lv]
			b.draw_chest_tier = CHEST_SLOT_TIERS[i]
			b.configure("stone")
			b.set_sparkle(false)


func _on_chest_slot_pressed(slot_idx: int) -> void:
	var rem_s: int = Session.get_chest_remaining(slot_idx) if Session != null else 0
	if rem_s <= 0:
		_open_chest_reward(slot_idx)
	else:
		_open_timed_chest_modal(slot_idx)


func _open_timed_chest_modal(slot_idx: int) -> void:
	var tier_k: String = CHEST_SLOT_TIERS[clampi(slot_idx, 0, 2)]
	var tier_names: Dictionary = {
		"silver": "RƯƠNG BẠC ELYNDRA",
		"gold": "RƯƠNG VÀNG HOÀNG GIA",
		"magic": "RƯƠNG MA THUẬT TỐI THƯỢNG",
	}
	var rem_s: int = Session.get_chest_remaining(slot_idx) if Session != null else 6852
	var vb: VBoxContainer = _make_modal_shell(str(tier_names.get(tier_k, "RƯƠNG BÁU VẬT")), Vector2(560.0, 390.0))
	_timed_chest_modal_slot = slot_idx

	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_hb.add_theme_constant_override("separation", 24)
	vb.add_child(top_hb)

	var chest_art: Control = Control.new()
	chest_art.custom_minimum_size = Vector2(126.0, 114.0)
	chest_art.draw.connect(func() -> void:
		CcDraw.draw_chest(chest_art, Rect2(Vector2(6.0, 6.0), chest_art.size - Vector2(12.0, 12.0)), tier_k)
	)
	top_hb.add_child(chest_art)

	var info_vb: VBoxContainer = VBoxContainer.new()
	info_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	info_vb.add_theme_constant_override("separation", 8)
	top_hb.add_child(info_vb)

	var timer_lbl: Label = Label.new()
	timer_lbl.text = "⏳ Còn lại: %s" % _format_hms(rem_s)
	timer_lbl.add_theme_font_size_override("font_size", 22)
	timer_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
	info_vb.add_child(timer_lbl)
	_timed_chest_modal_lbl = timer_lbl

	var preview_p: PanelContainer = PanelContainer.new()
	preview_p.add_theme_stylebox_override("panel", ThemeFactory.inset_box_style())
	info_vb.add_child(preview_p)

	var prev_lbl: Label = Label.new()
	var chests_cfg: Dictionary = Session.get_chests_config() if Session != null else {}
	var tier_rwds_var: Variant = chests_cfg.get("tierRewards", {})
	var tier_rwds: Dictionary = (tier_rwds_var as Dictionary) if tier_rwds_var is Dictionary else {}
	var fb_open_var: Variant = chests_cfg.get("openReward", {})
	var raw_tier_var: Variant = tier_rwds.get(tier_k, fb_open_var)
	var open_rwd_p: Dictionary = (raw_tier_var as Dictionary) if raw_tier_var is Dictionary else ((fb_open_var as Dictionary) if fb_open_var is Dictionary else {})
	prev_lbl.text = "Phần thưởng dự kiến:\n• +%d Vàng · +%d Ngọc · +%d XP\n• 3 Thẻ Tướng từ Bộ Bài Hiện Tại" % [
		int(open_rwd_p.get("gold", 120)),
		int(open_rwd_p.get("gems", 15)),
		int(open_rwd_p.get("xp", 80)),
	]
	prev_lbl.add_theme_font_size_override("font_size", 14)
	prev_lbl.add_theme_color_override("font_color", Color("#BAE6FD"))
	preview_p.add_child(prev_lbl)

	var btn_hb: HBoxContainer = HBoxContainer.new()
	btn_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_hb.add_theme_constant_override("separation", 16)
	vb.add_child(btn_hb)

	var close_b: CcBevelButton = CcBevelButton.new("CHỜ MỞ", "stone", 10.0)
	close_b.custom_minimum_size = Vector2(148.0, 56.0)
	close_b.add_theme_font_size_override("font_size", 16)
	close_b.pressed.connect(_clear_modals)
	btn_hb.add_child(close_b)

	var gem_cost: int = _speedup_gem_cost(rem_s)
	var can_gems: bool = (Session == null or int(Session.save_data.get("gems", 455)) >= gem_cost)
	var speed_b: CcBevelButton = CcBevelButton.new("MỞ NGAY\n%d NGỌC" % gem_cost, "green" if can_gems else "silver", 12.0)
	speed_b.set_sparkle(can_gems)
	speed_b.custom_minimum_size = Vector2(210.0, 56.0)
	speed_b.add_theme_font_size_override("font_size", 16)
	_timed_chest_speedup_btn = speed_b
	speed_b.pressed.connect(func() -> void:
		var cur_rem: int = Session.get_chest_remaining(slot_idx) if Session != null else 0
		var cur_cost: int = _speedup_gem_cost(cur_rem)
		if Session != null and Session.spend_gems(cur_cost):
			Session.set_chest_remaining(slot_idx, 0, true)
			_clear_modals()
			_refresh_chest_slots()
			_open_chest_reward(slot_idx)
		else:
			if AudioBus != null:
				AudioBus.play_sfx("res://assets/audio/sfx/ui_error.wav", 0.03, -4.0)
			UiFx.shake_control(speed_b, 6.0, 0.22)
			speed_b.text = "THIẾU NGỌC"
			speed_b.set_sparkle(false)
			speed_b.configure("silver")
	)
	btn_hb.add_child(speed_b)
