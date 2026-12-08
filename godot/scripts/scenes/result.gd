extends Node3D
## Prestige Post-Match Result screen featuring 3-Tier Sculpted Octagonal Obsidian & Gilded-Bronze Podium,
## Glowing tactical_reticle.gdshader Astrolabe Crest, Victory Floating 3D Golden Crown Halo vs Solemn Moonlit
## Steel-Sapphire Defeat Mood, 3D MVP Card-Flip Showcase Plaque, Dual-Team Comparison Stat Pills, and Mobile Ergonomics.

const HDRI_PATH := "res://assets/hdri/sky_1k.hdr"
const GOD_RAY_SHADER_PATH := "res://assets/shaders/env/god_ray.gdshader"
const STAINED_GLASS_SHADER_PATH := "res://assets/shaders/env/stained_glass.gdshader"
const RETICLE_SHADER_PATH := "res://assets/shaders/vfx/tactical_reticle.gdshader"

const RANK_TIERS: Array[Dictionary] = [
	{ "name": "Đồng", "min": 0, "max": 200, "color": "#B45309" },
	{ "name": "Bạc", "min": 200, "max": 400, "color": "#94A3B8" },
	{ "name": "Vàng", "min": 400, "max": 600, "color": "#FACC15" },
	{ "name": "Bạch Kim", "min": 600, "max": 800, "color": "#2DD4BF" },
	{ "name": "Kim Cương", "min": 800, "max": 1000, "color": "#38BDF8" },
	{ "name": "Tinh Anh", "min": 1000, "max": 1200, "color": "#C084FC" },
	{ "name": "Cao Thủ", "min": 1200, "max": 1500, "color": "#A855F7" },
	{ "name": "Thách Đấu", "min": 1500, "max": 2000, "color": "#F43F5E" },
]

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var cam: Camera3D = $Camera3D
@onready var stage: Node3D = $Stage
@onready var root_ui: Control = $UILayer/RootUI

var _mvp_model: HeroModel = null
var _mvp_rune_ring: Node3D = null
var _mvp_crown_halo: Node3D = null
var _crown_anim_t: float = 0.0
var _data: Dictionary = {}
var _touch_scale: float = 1.0
var _inspectable_heroes: Array[String] = []

var _main_margin: MarginContainer = null
var _cta_buttons: Array[CcBevelButton] = []
var _is_campaign_ui: bool = false
var _mvp_card: CardView = null
var _fx_layer: Control = null
var _tooltip: CardTooltip = null

var _rank_panel: PanelContainer = null
var _tier_pill: PanelContainer = null
var _tier_lbl: Label = null
var _lp_lbl: Label = null
var _lp_bar: ProgressBar = null
var _next_tier_lbl: Label = null


func _ready() -> void:
	_touch_scale = _resolve_touch_scale()
	_data = _resolve_result()
	_setup_env()
	if GameData != null and not GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.connect(_on_content_reloaded)
	_build_3d()
	_build_ui()
	_apply_safe_area_margins()
	var vp: Viewport = get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.connect(_on_viewport_resized)
	call_deferred("_on_viewport_resized")


func _exit_tree() -> void:
	if GameData != null and GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.disconnect(_on_content_reloaded)
	var vp: Viewport = get_viewport()
	if vp != null and vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.disconnect(_on_viewport_resized)
	HeroModel.clear_cached_shaders()


func _on_content_reloaded(_revision: int = -1) -> void:
	_touch_scale = _resolve_touch_scale()
	_apply_safe_area_margins()
	_apply_cta_touch_metrics()
	_setup_env()
	_build_3d()
	_refresh_rank_tier_ui()


func _process(delta: float) -> void:
	if _mvp_model != null and is_instance_valid(_mvp_model):
		_mvp_model.rotation.y += deg_to_rad(22.0) * delta
	if _mvp_rune_ring != null and is_instance_valid(_mvp_rune_ring):
		_mvp_rune_ring.rotation.y -= deg_to_rad(18.0) * delta
	if _mvp_crown_halo != null and is_instance_valid(_mvp_crown_halo):
		if QA == null or not QA.active:
			_crown_anim_t += delta
			_mvp_crown_halo.position.y = 2.22 + sin(_crown_anim_t * 2.1) * 0.045
			_mvp_crown_halo.rotation.y = deg_to_rad(10.0) + sin(_crown_anim_t * 1.1) * 0.14


func _resolve_touch_scale() -> float:
	if GameData != null and GameData.has_method("combat_ui"):
		return clampf(float(GameData.combat_ui().get("mobileTouchScale", 1.0)), 0.85, 1.35)
	return 1.0


func _on_viewport_resized() -> void:
	if not is_inside_tree():
		return
	_apply_safe_area_margins()
	_apply_cta_touch_metrics()


func _apply_safe_area_margins() -> void:
	if _main_margin == null:
		return
	var vp_w: float = get_viewport().get_visible_rect().size.x if get_viewport() != null else 1280.0
	var base_side: int = 64 if vp_w < 1200.0 else 72
	var base_l: int = base_side
	var base_r: int = base_side
	var base_t: int = 8
	var base_b: int = 10
	if OS.has_feature("mobile"):
		var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
		var win: Rect2 = Rect2(Rect2i(DisplayServer.window_get_position(), DisplayServer.window_get_size()))
		if win.size.x > 1.0 and win.size.y > 1.0:
			var inner: Rect2 = safe.intersection(win)
			var vp_sz: Vector2 = get_viewport().get_visible_rect().size
			var to_ui: Vector2 = Vector2(vp_sz.x / win.size.x, vp_sz.y / win.size.y)
			var sl: int = clampi(int(round((inner.position.x - win.position.x) * to_ui.x)), 0, 96)
			var st: int = clampi(int(round((inner.position.y - win.position.y) * to_ui.y)), 0, 48)
			var sr: int = clampi(int(round((win.end.x - inner.end.x) * to_ui.x)), 0, 96)
			var sb: int = clampi(int(round((win.end.y - inner.end.y) * to_ui.y)), 0, 48)
			base_l = maxi(base_l, sl + 14)
			base_r = maxi(base_r, sr + 14)
			base_t = maxi(base_t, st + 6)
			base_b = maxi(base_b, sb + 8)
	_main_margin.add_theme_constant_override("margin_left", base_l)
	_main_margin.add_theme_constant_override("margin_right", base_r)
	_main_margin.add_theme_constant_override("margin_top", base_t)
	_main_margin.add_theme_constant_override("margin_bottom", base_b)


func _apply_cta_touch_metrics() -> void:
	var h_cta: float = maxf(54.0, roundf((54.0 if _is_campaign_ui else 56.0) * _touch_scale))
	for btn: CcBevelButton in _cta_buttons:
		if btn != null and is_instance_valid(btn):
			btn.custom_minimum_size.y = h_cta


func _is_result_victory() -> bool:
	var camp_d: Dictionary = _data.get("campaign", {}) as Dictionary
	if not camp_d.is_empty():
		return bool(camp_d.get("won", int(_data.get("winner", 1)) == 0))
	return int(_data.get("winner", 1)) == 0


func _env_cfg() -> Dictionary:
	if GameData != null:
		return GameData.presentation().get("environment", {}) as Dictionary
	return {}


func _is_low_quality() -> bool:
	if Session != null:
		return str(Session.get_settings().get("quality", "high")) == "low"
	return false


func _setup_env() -> void:
	var env_cfg: Dictionary = _env_cfg()
	var is_win_env: bool = _is_result_victory()
	if world_env != null and world_env.environment != null:
		var env: Environment = world_env.environment
		env.background_mode = Environment.BG_COLOR
		var base_bg: Color = Color(str(env_cfg.get("sanctumBgColor", "#120E1D")))
		env.background_color = base_bg if is_win_env else base_bg.lerp(Color("#0B1324"), 0.52)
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
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		var base_amb: Color = Color(str(env_cfg.get("sanctumAmbientColor", env_cfg.get("ambientColor", "#9B8CE0"))))
		env.ambient_light_color = base_amb if is_win_env else base_amb.lerp(Color("#60A5FA"), 0.45)
		env.ambient_light_energy = float(env_cfg.get("sanctumAmbientEnergy", env_cfg.get("ambientEnergy", 0.85))) * (1.0 if is_win_env else 0.90)
		env.tonemap_mode = Environment.TONE_MAPPER_AGX
		env.glow_enabled = bool(env_cfg.get("glowEnabled", true))
		env.glow_intensity = float(env_cfg.get("glowIntensity", 0.44))
		env.glow_bloom = float(env_cfg.get("glowBloom", 0.14))
		env.glow_hdr_threshold = float(env_cfg.get("glowHdrThreshold", 0.88))

	var sun_node: DirectionalLight3D = get_node_or_null("Sun") as DirectionalLight3D
	if sun_node != null:
		sun_node.light_color = Color("#FFF2D6") if is_win_env else Color("#BFDBFE")
		sun_node.light_energy = 1.25 if is_win_env else 0.92

	var rim: DirectionalLight3D = get_node_or_null("SanctumRimLight") as DirectionalLight3D
	if rim == null:
		rim = DirectionalLight3D.new()
		rim.name = "SanctumRimLight"
		rim.shadow_enabled = false
		add_child(rim)
	rim.light_color = Color(str(env_cfg.get("rimColor", "#60A5FA"))) if is_win_env else Color("#60A5FA")
	rim.light_energy = float(env_cfg.get("sanctumRimEnergy", 0.68)) * (1.0 if is_win_env else 1.22)
	rim.rotation_degrees = Vector3(-34.0, 155.0, 0.0)

	if cam != null:
		cam.look_at_from_position(Vector3(1.55, 2.55, 6.4), Vector3(0.1, 1.25, 0.0), Vector3.UP)


func _resolve_result() -> Dictionary:
	if QA != null and QA.active:
		if QA.scenario == "result-defeat":
			var qa_defeat: Dictionary = {
				"winner": 1,
				"highestStar": 2,
				"mvpHero": "solan",
				"mvpDamage": 1940.0,
				"stats": [
					{ "damage": 3280.0, "deployed": 14, "kills": 6, "towers": 0, "healed": 410.0, "spent": 44, "skills": 6 },
					{ "damage": 5160.0, "deployed": 17, "kills": 12, "towers": 2, "healed": 690.0, "spent": 50, "skills": 10 },
				],
				"tiers": [
					{ "id": "dawn", "count": 2, "tier": 1, "required": 2 },
					{ "id": "vanguard", "count": 2, "tier": 1, "required": 2 },
				],
				"heroBreakdown": [
					{ "heroId": "solan", "damage": 1940, "star": 2, "skills": 3 },
					{ "heroId": "ezran", "damage": 840, "star": 1, "skills": 2 },
					{ "heroId": "seren", "damage": 500, "star": 1, "skills": 1 },
				],
			}
			if Session != null:
				Session.last_result = qa_defeat
			return qa_defeat
		elif QA.scenario == "result-campaign" or QA.scenario == "result-nightmare":
			if Session != null:
				Session.qa_seed_campaign_progress()
			var is_nm_qa: bool = (QA.scenario == "result-nightmare")
			var qa_camp: Dictionary = {
				"winner": 0,
				"highestStar": 3,
				"mvpHero": "solan",
				"mvpDamage": 3420.0,
				"stats": [
					{ "damage": 6240.0, "deployed": 18, "kills": 14, "towers": 2, "healed": 840.0, "spent": 54, "skills": 11 },
					{ "damage": 3910.0, "deployed": 15, "kills": 8, "towers": 0, "healed": 420.0, "spent": 48, "skills": 7 },
				],
				"tiers": [
					{ "id": "dawn", "count": 4, "tier": 2, "required": 4 },
					{ "id": "vanguard", "count": 2, "tier": 1, "required": 2 },
				],
				"heroBreakdown": [
					{ "heroId": "solan", "damage": 3420, "star": 3, "skills": 5 },
					{ "heroId": "ezran", "damage": 1780, "star": 2, "skills": 3 },
					{ "heroId": "seren", "damage": 1040, "star": 2, "skills": 3 },
				],
				"campaign": {
					"stage": 1 if is_nm_qa else 4,
					"mode": "nightmare" if is_nm_qa else "normal",
					"modifiers": [],
					"won": true,
					"stars": 3,
					"bestStars": 3,
					"firstClear": true,
					"rewards": { "gold": 300, "gems": 27, "xp": 144 } if is_nm_qa else { "gold": 450, "gems": 50, "xp": 320 },
					"nextUnlocked": 6,
				},
			}
			if Session != null:
				Session.last_result = qa_camp
			return qa_camp
	if Session != null and not Session.last_result.is_empty():
		return Session.last_result
	return {
		"winner": 0,
		"highestStar": 2,
		"mvpHero": "solan",
		"mvpDamage": 2480.0,
		"stats": [
			{ "damage": 4820.0, "deployed": 16, "kills": 11, "towers": 2, "healed": 640.0, "spent": 48, "skills": 9 },
			{ "damage": 3150.0, "deployed": 14, "kills": 7, "towers": 0, "healed": 320.0, "spent": 44, "skills": 6 },
		],
		"tiers": [
			{ "id": "dawn", "count": 4, "tier": 2, "required": 4 },
			{ "id": "vanguard", "count": 2, "tier": 1, "required": 2 },
		],
		"heroBreakdown": [
			{ "heroId": "solan", "damage": 2480, "star": 2, "skills": 4 },
			{ "heroId": "ezran", "damage": 1460, "star": 2, "skills": 3 },
			{ "heroId": "seren", "damage": 880, "star": 1, "skills": 2 },
		],
	}


func _build_3d() -> void:
	var prev_mvp_yaw: float = _mvp_model.rotation.y if (_mvp_model != null and is_instance_valid(_mvp_model)) else 0.0
	var prev_ring_yaw: float = _mvp_rune_ring.rotation.y if (_mvp_rune_ring != null and is_instance_valid(_mvp_rune_ring)) else 0.0
	var had_prev_stage: bool = stage.get_child_count() > 0
	for ch: Node in stage.get_children():
		ch.queue_free()
	_mvp_model = null
	_mvp_rune_ring = null
	_mvp_crown_halo = null

	var env_cfg: Dictionary = _env_cfg()
	var low_q: bool = _is_low_quality()
	var camp_d: Dictionary = _data.get("campaign", {}) as Dictionary
	var is_win_3d: bool = _is_result_victory()
	var is_nm_win_3d: bool = is_win_3d and str(camp_d.get("mode", "")) == "nightmare"

	var podium_glow: float = clampf(float(env_cfg.get("resultPodiumGlow", 1.25)), 0.1, 3.0)
	var glow_norm: float = podium_glow / 1.25
	var window_glow: float = float(env_cfg.get("sanctumWindowGlow", 1.35)) * (1.0 if is_win_3d else 0.82)
	var god_ray_intensity: float = float(env_cfg.get("sanctumGodRayIntensity", 1.0)) * (1.0 if is_win_3d else 0.72)
	var base_carpet_col: Color = Color(str(env_cfg.get("sanctumCarpetColor", "#6D1D3A")))
	var carpet_col: Color = base_carpet_col if is_win_3d else Color("#1E293B")

	# Torchlit Castle Hall Floor, Gothic PBR Masonry Back Wall, Stained-Glass Windows & Columns
	var floor_mi: MeshInstance3D = MeshInstance3D.new()
	var fpm: PlaneMesh = PlaneMesh.new()
	fpm.size = Vector2(26.0, 18.0)
	floor_mi.mesh = fpm
	var fmat: StandardMaterial3D = StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/arena/arena-stone-diffuse.webp"):
		fmat.albedo_texture = load("res://assets/textures/arena/arena-stone-diffuse.webp") as Texture2D
	if ResourceLoader.exists("res://assets/textures/arena/arena-stone-normal.webp"):
		fmat.normal_enabled = true
		fmat.normal_texture = load("res://assets/textures/arena/arena-stone-normal.webp") as Texture2D
	if ResourceLoader.exists("res://assets/textures/arena/arena-stone-roughness.webp"):
		fmat.roughness_texture = load("res://assets/textures/arena/arena-stone-roughness.webp") as Texture2D
	fmat.roughness = 0.85
	fmat.albedo_color = Color("#463C58") if is_win_3d else Color("#334155")
	fmat.uv1_scale = Vector3(6.0, 4.0, 1.0)
	floor_mi.material_override = fmat
	stage.add_child(floor_mi)

	var raw_pillar_tint: Color = Color(str(env_cfg.get("sanctumPillarTint", "#6E5D88")))
	var pillar_tint: Color = raw_pillar_tint if is_win_3d else raw_pillar_tint.lerp(Color("#475569"), 0.55)
	var col_mat: StandardMaterial3D = StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/arena/arena-wall-diffuse.webp"):
		col_mat.albedo_texture = load("res://assets/textures/arena/arena-wall-diffuse.webp") as Texture2D
	if ResourceLoader.exists("res://assets/textures/arena/arena-stone-normal.webp"):
		col_mat.normal_enabled = true
		col_mat.normal_texture = load("res://assets/textures/arena/arena-stone-normal.webp") as Texture2D
	if ResourceLoader.exists("res://assets/textures/arena/arena-stone-roughness.webp"):
		col_mat.roughness_texture = load("res://assets/textures/arena/arena-stone-roughness.webp") as Texture2D
	col_mat.albedo_color = pillar_tint
	col_mat.roughness = 0.88
	col_mat.uv1_scale = Vector3(2.0, 2.5, 1.0)

	var back_wall_mat: StandardMaterial3D = StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/arena/arena-wall-diffuse.webp"):
		back_wall_mat.albedo_texture = load("res://assets/textures/arena/arena-wall-diffuse.webp") as Texture2D
	if ResourceLoader.exists("res://assets/textures/arena/arena-stone-normal.webp"):
		back_wall_mat.normal_enabled = true
		back_wall_mat.normal_texture = load("res://assets/textures/arena/arena-stone-normal.webp") as Texture2D
	if ResourceLoader.exists("res://assets/textures/arena/arena-stone-roughness.webp"):
		back_wall_mat.roughness_texture = load("res://assets/textures/arena/arena-stone-roughness.webp") as Texture2D
	back_wall_mat.albedo_color = pillar_tint.darkened(0.42)
	back_wall_mat.roughness = 0.90
	back_wall_mat.uv1_scale = Vector3(8.0, 2.6, 1.0)

	var bronze_mat: StandardMaterial3D = StandardMaterial3D.new()
	bronze_mat.albedo_color = Color("#B47B38") if is_win_3d else Color("#64748B")
	bronze_mat.metallic = 0.72
	bronze_mat.roughness = 0.34

	var banner_mat: StandardMaterial3D = StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/arena/arena-banner-blue.webp"):
		banner_mat.albedo_texture = load("res://assets/textures/arena/arena-banner-blue.webp") as Texture2D
	banner_mat.roughness = 0.78
	banner_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var spandrel_mat: StandardMaterial3D = StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/arena/arena-wall-diffuse.webp"):
		spandrel_mat.albedo_texture = load("res://assets/textures/arena/arena-wall-diffuse.webp") as Texture2D
	if ResourceLoader.exists("res://assets/textures/arena/arena-stone-normal.webp"):
		spandrel_mat.normal_enabled = true
		spandrel_mat.normal_texture = load("res://assets/textures/arena/arena-stone-normal.webp") as Texture2D
	if ResourceLoader.exists("res://assets/textures/arena/arena-stone-roughness.webp"):
		spandrel_mat.roughness_texture = load("res://assets/textures/arena/arena-stone-roughness.webp") as Texture2D
	spandrel_mat.albedo_color = pillar_tint.darkened(0.36)
	spandrel_mat.roughness = 0.88
	spandrel_mat.uv1_scale = Vector3(8.0, 1.4, 1.0)

	var back_wall: MeshInstance3D = MeshInstance3D.new()
	var bwm: BoxMesh = BoxMesh.new()
	bwm.size = Vector3(26.0, 7.2, 0.45)
	back_wall.mesh = bwm
	back_wall.position = Vector3(-1.5, 3.2, -5.85)
	back_wall.material_override = back_wall_mat
	stage.add_child(back_wall)

	var spandrel_wall: MeshInstance3D = MeshInstance3D.new()
	var spwm: BoxMesh = BoxMesh.new()
	spwm.size = Vector3(26.0, 2.85, 0.28)
	spandrel_wall.mesh = spwm
	spandrel_wall.position = Vector3(-1.5, 4.775, -5.08)
	spandrel_wall.material_override = spandrel_mat
	stage.add_child(spandrel_wall)

	var spandrel_rail: MeshInstance3D = MeshInstance3D.new()
	var sprm: BoxMesh = BoxMesh.new()
	sprm.size = Vector3(26.0, 0.08, 0.22)
	spandrel_rail.mesh = sprm
	spandrel_rail.position = Vector3(-1.5, 3.36, -4.96)
	spandrel_rail.material_override = bronze_mat
	stage.add_child(spandrel_rail)

	var dado_plinth: MeshInstance3D = MeshInstance3D.new()
	var dpm: BoxMesh = BoxMesh.new()
	dpm.size = Vector3(26.0, 0.94, 0.16)
	dado_plinth.mesh = dpm
	dado_plinth.position = Vector3(-1.5, 0.47, -5.59)
	dado_plinth.material_override = col_mat
	stage.add_child(dado_plinth)

	var dado_rail: MeshInstance3D = MeshInstance3D.new()
	var drm: BoxMesh = BoxMesh.new()
	drm.size = Vector3(26.0, 0.10, 0.22)
	dado_rail.mesh = drm
	dado_rail.position = Vector3(-1.5, 0.98, -5.56)
	dado_rail.material_override = bronze_mat
	stage.add_child(dado_rail)

	var glass_shader: Shader = load(STAINED_GLASS_SHADER_PATH) as Shader if ResourceLoader.exists(STAINED_GLASS_SHADER_PATH) else null
	var win_acc_a: Color = Color("#F59E0B") if is_win_3d else Color("#60A5FA")
	var win_acc_b: Color = Color("#FBBF24") if is_win_3d else Color("#93C5FD")
	var win_specs: Array[Dictionary] = [
		{ "pos": Vector3(-6.44, 1.87, -5.56), "w": 0.96, "h": 1.66, "pri": Color("#4F46E5") if is_win_3d else Color("#1E3A8A"), "acc": win_acc_a },
		{ "pos": Vector3(-3.27, 1.87, -5.56), "w": 1.04, "h": 1.66, "pri": Color("#2563EB") if is_win_3d else Color("#1D4ED8"), "acc": win_acc_b },
		{ "pos": Vector3(-0.18, 1.87, -5.56), "w": 1.14, "h": 1.66, "pri": Color("#3B82F6") if is_win_3d else Color("#1E40AF"), "acc": win_acc_a },
		{ "pos": Vector3(2.96, 1.87, -5.56), "w": 1.12, "h": 1.66, "pri": Color("#4F46E5") if is_win_3d else Color("#1E3A8A"), "acc": win_acc_b },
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
			col_mat,
			bronze_mat,
		)

	var y_cap_res: float = 2.86
	var y_spring_res: float = 3.00
	var col_r_res: float = 0.56
	for cx_pos: float in [-7.4, -4.4, -1.55, 1.4, 4.35]:
		_build_gothic_fluted_column(stage, cx_pos, -4.8, col_r_res, y_cap_res, col_mat, bronze_mat)

		if cx_pos > -6.0 and cx_pos < 2.0:
			var rod_y: float = 2.56
			var banner_z: float = -4.8 + col_r_res * 1.12 + 0.025
			var banner_w: float = 0.64
			var banner_h: float = 1.56
			var bar: MeshInstance3D = MeshInstance3D.new()
			var bar_mesh: CylinderMesh = CylinderMesh.new()
			bar_mesh.top_radius = 0.036
			bar_mesh.bottom_radius = 0.036
			bar_mesh.height = banner_w + 0.06
			bar.mesh = bar_mesh
			bar.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			bar.position = Vector3(cx_pos, rod_y, banner_z)
			bar.material_override = bronze_mat
			stage.add_child(bar)

			var banner: MeshInstance3D = MeshInstance3D.new()
			var b_quad: QuadMesh = QuadMesh.new()
			b_quad.size = Vector2(banner_w, banner_h)
			banner.mesh = b_quad
			banner.position = Vector3(cx_pos, rod_y - banner_h * 0.5, banner_z + 0.008)
			banner.material_override = banner_mat
			stage.add_child(banner)

	if bool(env_cfg.get("sanctumVaultArchesEnabled", true)):
		var res_bays: Array[Array] = [
			[-7.4, -4.4, 0.36],
			[-4.4, -1.55, 0.38],
			[-1.55, 1.4, 0.38],
			[1.4, 4.35, 0.36],
		]
		for bay_spec: Array in res_bays:
			_build_gothic_rib_vault_arch(
				stage,
				float(bay_spec[0]),
				float(bay_spec[1]),
				y_spring_res,
				float(bay_spec[2]),
				-4.8,
				-5.56,
				col_mat,
				bronze_mat,
			)

	# Strictly 2 OmniLight3D torches in Result scene!
	var torch_col: Color = Color(str(env_cfg.get("torchFlameColor", "#FB923C"))) if is_win_3d else Color("#60A5FA")
	var torch_energy: float = float(env_cfg.get("torchLightEnergy", 2.2)) * (1.0 if is_win_3d else 0.78)
	var ember_cnt: int = clampi(int(env_cfg.get("torchEmberCount", 5)), 0, 10)
	for bx: float in [-4.35, 0.35]:
		var braz: MeshInstance3D = MeshInstance3D.new()
		var bcm: CylinderMesh = CylinderMesh.new()
		bcm.radial_segments = 10
		bcm.top_radius = 0.44
		bcm.bottom_radius = 0.30
		bcm.height = 1.35
		braz.mesh = bcm
		braz.position = Vector3(bx, 0.68, -1.6)
		braz.material_override = col_mat
		stage.add_child(braz)

		var braz_rim: MeshInstance3D = MeshInstance3D.new()
		var brm: TorusMesh = TorusMesh.new()
		brm.inner_radius = 0.34
		brm.outer_radius = 0.46
		braz_rim.mesh = brm
		braz_rim.scale = Vector3(1.0, 0.42, 1.0)
		braz_rim.position = Vector3(bx, 1.34, -1.6)
		braz_rim.material_override = bronze_mat
		stage.add_child(braz_rim)

		var flame_node: Node3D = ArenaBuilder.make_torch_flame_node(torch_col, 1.15 if is_win_3d else 0.90, not low_q, ember_cnt)
		flame_node.position = Vector3(bx, 1.30, -1.6)
		stage.add_child(flame_node)

		var tl: OmniLight3D = OmniLight3D.new()
		tl.position = Vector3(bx, 2.15, -1.1)
		tl.light_color = torch_col
		tl.light_energy = torch_energy
		tl.omni_range = 7.0
		stage.add_child(tl)

	# Inlaid Royal Carpet Runner & Polished Obsidian + 8-Ray Astrolabe Mosaic (Gold on Victory, Moonlit Steel-Sapphire on Defeat)
	_build_sanctum_floor_inlay(stage, Vector3(-1.55, 0.0, 0.0), 1.66, 2.66, -0.65, 9.70, 1.72, carpet_col, is_win_3d, is_nm_win_3d, glow_norm)

	# 3-Tier Sculpted Octagonal Obsidian & Gilded-Bronze Podium + 8 Relief Shields + tactical_reticle.gdshader Astrolabe Crest
	_build_octagonal_heraldic_podium(stage, Vector3(-1.55, 0.0, 0.0), is_win_3d, is_nm_win_3d, podium_glow)

	# Twin Spotlights: Warm Golden on Victory vs Solemn Moonlit Steel-Sapphire (#60A5FA / #475569) on Defeat
	var win_spot_col: Color = Color(str(env_cfg.get("sanctumSpotColor", "#FEF08A")))
	var spot_col_a: Color = win_spot_col if is_win_3d else Color("#60A5FA")
	var spot_col_b: Color = win_spot_col.lerp(Color("#FDE047"), 0.35) if is_win_3d else Color("#475569").lightened(0.32)
	var spot_energy: float = minf(2.8, float(env_cfg.get("sanctumSpotEnergy", 2.8))) * (1.0 if is_win_3d else 0.84)
	for sx_off: float in [-1.45, 1.45]:
		var spot: SpotLight3D = SpotLight3D.new()
		spot.position = Vector3(-1.55 + sx_off, 5.4, 2.2)
		spot.light_color = spot_col_a if sx_off < 0.0 else spot_col_b
		spot.light_energy = spot_energy
		spot.spot_range = 12.5
		spot.spot_angle = 36.0
		stage.add_child(spot)
		spot.look_at(Vector3(-1.55, 1.05, 0.0), Vector3.UP)

	if not low_q and god_ray_intensity > 0.01 and ResourceLoader.exists(GOD_RAY_SHADER_PATH):
		var ray_shader: Shader = load(GOD_RAY_SHADER_PATH) as Shader
		if ray_shader != null:
			var ray_endpoints: Array[Array] = [
				[Vector3(-3.10, 2.32, -4.95), Vector3(-1.68, 0.48, -0.75)],
				[Vector3(-0.12, 2.32, -4.95), Vector3(-0.18, 0.48, -0.75)],
			]
			for r_idx: int in range(ray_endpoints.size()):
				var p_top: Vector3 = ray_endpoints[r_idx][0] as Vector3
				var p_bot: Vector3 = ray_endpoints[r_idx][1] as Vector3
				var ray_cyl: CylinderMesh = CylinderMesh.new()
				ray_cyl.top_radius = 0.24
				ray_cyl.bottom_radius = 0.56
				ray_cyl.height = p_top.distance_to(p_bot)
				ray_cyl.radial_segments = 24
				ray_cyl.rings = 4
				ray_cyl.cap_top = false
				ray_cyl.cap_bottom = false
				var r_mat: ShaderMaterial = ShaderMaterial.new()
				r_mat.shader = ray_shader
				r_mat.set_shader_parameter("ray_intensity", god_ray_intensity)
				r_mat.set_shader_parameter("phase_offset", float(r_idx) * 1.55)
				if not is_win_3d:
					r_mat.set_shader_parameter("ray_color", Color(0.38, 0.65, 0.98, 0.22))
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

	# Glowing rotating arcane rune ring + rising light motes around MVP pedestal
	var aura_col: Color = Color("#C084FC") if is_nm_win_3d else (Color("#FACC15") if is_win_3d else Color("#60A5FA"))

	_mvp_rune_ring = Node3D.new()
	_mvp_rune_ring.position = Vector3(-1.55, 0.57, 0.0)
	_mvp_rune_ring.rotation.y = prev_ring_yaw
	stage.add_child(_mvp_rune_ring)

	var aura_mat: StandardMaterial3D = StandardMaterial3D.new()
	aura_mat.albedo_color = aura_col
	aura_mat.emission_enabled = true
	aura_mat.emission = Color("#F59E0B") if (is_win_3d and not is_nm_win_3d) else (aura_col if is_nm_win_3d else Color("#475569").lerp(Color("#60A5FA"), 0.65))
	aura_mat.emission_energy_multiplier = (1.35 if is_win_3d else 0.85) * glow_norm

	var ring_mi: MeshInstance3D = MeshInstance3D.new()
	var r_tor: TorusMesh = TorusMesh.new()
	r_tor.inner_radius = 1.58
	r_tor.outer_radius = 1.65
	ring_mi.mesh = r_tor
	ring_mi.scale = Vector3(1.0, 0.25, 1.0)
	ring_mi.material_override = aura_mat
	_mvp_rune_ring.add_child(ring_mi)

	var tick_bm: BoxMesh = BoxMesh.new()
	tick_bm.size = Vector3(0.16, 0.02, 0.06)
	for rk: int in range(12):
		var ra: float = float(rk) * TAU / 12.0
		var t_mi: MeshInstance3D = MeshInstance3D.new()
		t_mi.mesh = tick_bm
		t_mi.position = Vector3(cos(ra) * 1.72, 0.0, sin(ra) * 1.72)
		t_mi.rotation.y = -ra
		t_mi.material_override = aura_mat
		_mvp_rune_ring.add_child(t_mi)

	if not low_q:
		var motes: CPUParticles3D = CPUParticles3D.new()
		motes.position = Vector3(-1.55, 0.72, 0.0)
		motes.amount = 10
		motes.lifetime = 2.0
		motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		motes.emission_box_extents = Vector3(1.45, 0.15, 1.45)
		motes.direction = Vector3(0.0, 1.0, 0.0)
		motes.spread = 12.0
		motes.initial_velocity_min = 0.35
		motes.initial_velocity_max = 0.85
		motes.gravity = Vector3(0.0, 0.6, 0.0)
		var m_sphere: SphereMesh = SphereMesh.new()
		m_sphere.radius = 0.055
		m_sphere.height = 0.11
		var m_mat: StandardMaterial3D = StandardMaterial3D.new()
		m_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m_mat.albedo_color = aura_col.lightened(0.25)
		m_sphere.material = m_mat
		motes.mesh = m_sphere
		stage.add_child(motes)
		motes.emitting = true

	var mvp_id: String = str(_data.get("mvpHero", "solan"))
	var h_star: int = int(_data.get("highestStar", 2))
	_mvp_model = HeroModel.new()
	_mvp_model.position = Vector3(-1.55, 0.55, 0.0)
	_mvp_model.rotation.y = prev_mvp_yaw
	stage.add_child(_mvp_model)
	_mvp_model.setup(mvp_id, 0, h_star)
	if _mvp_model._ring_mesh != null:
		_mvp_model._ring_mesh.visible = false
	if _mvp_model.has_node("FacingPivot"):
		(_mvp_model.get_node("FacingPivot") as Node3D).rotation.y = 0.42

	# Floating 3D Golden Crown / Laurel Halo behind & above MVP on Victory (hidden on Defeat!)
	if is_win_3d:
		_mvp_crown_halo = _build_victory_crown_halo(stage, Vector3(-1.55, 2.22, -0.32), is_nm_win_3d, glow_norm)

	var is_interactive: bool = (QA == null or not QA.active) and DisplayServer.get_name() != "headless" and not had_prev_stage
	if is_interactive and is_win_3d:
		_mvp_model.play_state("cast")
		var idle_tw: Tween = create_tween()
		idle_tw.tween_interval(0.85)
		idle_tw.tween_callback(func() -> void:
			if is_instance_valid(_mvp_model):
				_mvp_model.play_state("idle")
		)
	else:
		_mvp_model.play_state("idle")

	if is_win_3d:
		var confetti: CPUParticles3D = CPUParticles3D.new()
		confetti.position = Vector3(-1.55, 4.2, 0.0)
		confetti.amount = 40
		confetti.lifetime = 2.2
		confetti.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		confetti.emission_box_extents = Vector3(2.5, 0.2, 1.5)
		confetti.gravity = Vector3(0.0, -3.5, 0.0)
		confetti.color = Color("#FACC15")
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(0.08, 0.08, 0.02)
		var bmat: StandardMaterial3D = StandardMaterial3D.new()
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bmat.vertex_color_use_as_albedo = true
		bm.material = bmat
		confetti.mesh = bm
		stage.add_child(confetti)
		confetti.emitting = true


static func _build_octagonal_heraldic_podium(
	parent: Node3D,
	center: Vector3,
	is_win: bool,
	is_nightmare: bool,
	podium_glow: float,
) -> Node3D:
	var pod_root: Node3D = Node3D.new()
	pod_root.name = "HeraldicOctagonalPodium"
	pod_root.position = center
	parent.add_child(pod_root)

	var glow_norm: float = clampf(podium_glow / 1.25, 0.1, 2.6)

	var obsidian_mat: StandardMaterial3D = StandardMaterial3D.new()
	obsidian_mat.albedo_color = Color("#1B152B") if is_win else Color("#151E2E")
	obsidian_mat.metallic = 0.42
	obsidian_mat.roughness = 0.22

	var frieze_stone_mat: StandardMaterial3D = StandardMaterial3D.new()
	frieze_stone_mat.albedo_color = Color("#2C2342") if is_win else Color("#1E293B")
	frieze_stone_mat.metallic = 0.28
	frieze_stone_mat.roughness = 0.36

	var metal_trim_mat: StandardMaterial3D = StandardMaterial3D.new()
	metal_trim_mat.albedo_color = Color("#D49B38") if is_win else Color("#64748B")
	metal_trim_mat.metallic = 0.84
	metal_trim_mat.roughness = 0.26

	var gem_col: Color = Color("#C084FC") if is_nightmare else (Color("#FACC15") if is_win else Color("#60A5FA"))
	var gem_mat: StandardMaterial3D = StandardMaterial3D.new()
	gem_mat.albedo_color = gem_col
	gem_mat.metallic = 0.35
	gem_mat.roughness = 0.20
	gem_mat.emission_enabled = true
	gem_mat.emission = Color("#D97706") if (is_win and not is_nightmare) else gem_col
	gem_mat.emission_energy_multiplier = (1.30 if is_win else 0.95) * glow_norm

	# Tier 1: Lower Stepped Octagonal Obsidian Base (height 0.18, y = 0.09)
	var tier1: MeshInstance3D = MeshInstance3D.new()
	var t1_cm: CylinderMesh = CylinderMesh.new()
	t1_cm.radial_segments = 8
	t1_cm.bottom_radius = 1.66
	t1_cm.top_radius = 1.56
	t1_cm.height = 0.18
	tier1.mesh = t1_cm
	tier1.position = Vector3(0.0, 0.09, 0.0)
	tier1.material_override = obsidian_mat
	pod_root.add_child(tier1)

	var trim1: MeshInstance3D = MeshInstance3D.new()
	var tr1_cm: CylinderMesh = CylinderMesh.new()
	tr1_cm.radial_segments = 8
	tr1_cm.bottom_radius = 1.58
	tr1_cm.top_radius = 1.50
	tr1_cm.height = 0.036
	trim1.mesh = tr1_cm
	trim1.position = Vector3(0.0, 0.18, 0.0)
	trim1.material_override = metal_trim_mat
	pod_root.add_child(trim1)

	# Tier 2: Middle Sculpted Octagonal Frieze Drum (height 0.22, y = 0.29) + 8 Heraldic Relief Shields
	var tier2: MeshInstance3D = MeshInstance3D.new()
	var t2_cm: CylinderMesh = CylinderMesh.new()
	t2_cm.radial_segments = 8
	t2_cm.bottom_radius = 1.46
	t2_cm.top_radius = 1.40
	t2_cm.height = 0.22
	tier2.mesh = t2_cm
	tier2.position = Vector3(0.0, 0.29, 0.0)
	tier2.material_override = frieze_stone_mat
	pod_root.add_child(tier2)

	var shield_plate_bm: BoxMesh = BoxMesh.new()
	shield_plate_bm.size = Vector3(0.32, 0.14, 0.065)
	var shield_tip_pm: PrismMesh = PrismMesh.new()
	shield_tip_pm.size = Vector3(0.30, 0.085, 0.062)
	var shield_gem_bm: BoxMesh = BoxMesh.new()
	shield_gem_bm.size = Vector3(0.085, 0.085, 0.082)

	# Flat face normals of an 8-segment CylinderMesh sit midway between vertices (+PI / 8.0)
	var face_r: float = 1.43 * cos(PI / 8.0) + 0.015
	for si: int in range(8):
		var ang: float = float(si) * (TAU / 8.0) + (PI / 8.0)
		var sh_pivot: Node3D = Node3D.new()
		sh_pivot.position = Vector3(sin(ang) * face_r, 0.30, cos(ang) * face_r)
		sh_pivot.rotation.y = ang
		pod_root.add_child(sh_pivot)

		var sh_body: MeshInstance3D = MeshInstance3D.new()
		sh_body.mesh = shield_plate_bm
		sh_body.position = Vector3(0.0, 0.025, 0.0)
		sh_body.material_override = metal_trim_mat
		sh_pivot.add_child(sh_body)

		var sh_tip: MeshInstance3D = MeshInstance3D.new()
		sh_tip.mesh = shield_tip_pm
		sh_tip.rotation_degrees = Vector3(0.0, 0.0, 180.0)
		sh_tip.position = Vector3(0.0, -0.075, 0.0)
		sh_tip.material_override = metal_trim_mat
		sh_pivot.add_child(sh_tip)

		var sh_gem: MeshInstance3D = MeshInstance3D.new()
		sh_gem.mesh = shield_gem_bm
		sh_gem.rotation_degrees = Vector3(0.0, 0.0, 45.0)
		sh_gem.position = Vector3(0.0, 0.015, 0.014)
		sh_gem.material_override = gem_mat
		sh_pivot.add_child(sh_gem)

	# Tier 3: Upper Gilded-Bronze & Obsidian Crown Platform (height 0.15, top at y = 0.55)
	var trim2: MeshInstance3D = MeshInstance3D.new()
	var tr2_cm: CylinderMesh = CylinderMesh.new()
	tr2_cm.radial_segments = 8
	tr2_cm.bottom_radius = 1.43
	tr2_cm.top_radius = 1.40
	tr2_cm.height = 0.036
	trim2.mesh = tr2_cm
	trim2.position = Vector3(0.0, 0.405, 0.0)
	trim2.material_override = metal_trim_mat
	pod_root.add_child(trim2)

	var tier3: MeshInstance3D = MeshInstance3D.new()
	var t3_cm: CylinderMesh = CylinderMesh.new()
	t3_cm.radial_segments = 8
	t3_cm.bottom_radius = 1.37
	t3_cm.top_radius = 1.31
	t3_cm.height = 0.13
	tier3.mesh = t3_cm
	tier3.position = Vector3(0.0, 0.485, 0.0)
	tier3.material_override = obsidian_mat
	pod_root.add_child(tier3)

	var top_bezel: MeshInstance3D = MeshInstance3D.new()
	var tb_cm: CylinderMesh = CylinderMesh.new()
	tb_cm.radial_segments = 8
	tb_cm.bottom_radius = 1.335
	tb_cm.top_radius = 1.305
	tb_cm.height = 0.024
	top_bezel.mesh = tb_cm
	top_bezel.position = Vector3(0.0, 0.542, 0.0)
	top_bezel.material_override = metal_trim_mat
	pod_root.add_child(top_bezel)

	var glow_collar: MeshInstance3D = MeshInstance3D.new()
	var gc_tm: TorusMesh = TorusMesh.new()
	gc_tm.inner_radius = 1.15
	gc_tm.outer_radius = 1.24
	glow_collar.mesh = gc_tm
	glow_collar.scale = Vector3(1.0, 0.25, 1.0)
	glow_collar.position = Vector3(0.0, 0.553, 0.0)
	glow_collar.material_override = gem_mat
	pod_root.add_child(glow_collar)

	# Glowing tactical_reticle.gdshader (reticle_mode = 1) Astrolabe Crest on Top
	if ResourceLoader.exists(RETICLE_SHADER_PATH):
		var ret_shader: Shader = load(RETICLE_SHADER_PATH) as Shader
		if ret_shader != null:
			var crest_mi: MeshInstance3D = MeshInstance3D.new()
			var crest_quad: QuadMesh = QuadMesh.new()
			crest_quad.size = Vector2(2.32, 2.32)
			crest_mi.mesh = crest_quad
			crest_mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			crest_mi.position = Vector3(0.0, 0.558, 0.0)
			crest_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

			var ret_col: Color = Color(0.76, 0.45, 0.99, 0.72) if is_nightmare else (Color(0.98, 0.80, 0.22, 0.72) if is_win else Color(0.376, 0.647, 0.980, 0.68))
			var ret_mat: ShaderMaterial = ShaderMaterial.new()
			ret_mat.shader = ret_shader
			ret_mat.set_shader_parameter("reticle_mode", 1)
			ret_mat.set_shader_parameter("reticle_color", ret_col)
			ret_mat.set_shader_parameter("dir_sign", 0.0)
			ret_mat.set_shader_parameter("intensity", clampf(1.08 * podium_glow, 0.4, 3.0))
			crest_mi.material_override = ret_mat
			pod_root.add_child(crest_mi)

	return pod_root


static func _build_victory_crown_halo(
	parent: Node3D,
	pos: Vector3,
	is_nightmare: bool,
	glow_norm: float,
) -> Node3D:
	var halo_root: Node3D = Node3D.new()
	halo_root.name = "VictoryCrownHalo"
	halo_root.position = pos
	halo_root.rotation_degrees = Vector3(14.0, 10.0, 0.0)
	parent.add_child(halo_root)

	var gold_crown_mat: StandardMaterial3D = StandardMaterial3D.new()
	gold_crown_mat.albedo_color = Color("#FEF08A")
	gold_crown_mat.metallic = 0.88
	gold_crown_mat.roughness = 0.20
	gold_crown_mat.emission_enabled = true
	gold_crown_mat.emission = Color("#D97706") if not is_nightmare else Color("#C084FC")
	gold_crown_mat.emission_energy_multiplier = 1.20 * glow_norm

	var jewel_mat: StandardMaterial3D = StandardMaterial3D.new()
	jewel_mat.albedo_color = Color("#E879F9") if is_nightmare else Color("#EF4444")
	jewel_mat.metallic = 0.25
	jewel_mat.roughness = 0.15
	jewel_mat.emission_enabled = true
	jewel_mat.emission = Color("#C084FC") if is_nightmare else Color("#F43F5E")
	jewel_mat.emission_energy_multiplier = 1.45 * glow_norm

	# Outer Golden Laurel Halo Ring (standing in XY plane behind/above MVP)
	var outer_halo: MeshInstance3D = MeshInstance3D.new()
	var oh_tm: TorusMesh = TorusMesh.new()
	oh_tm.inner_radius = 0.48
	oh_tm.outer_radius = 0.54
	outer_halo.mesh = oh_tm
	outer_halo.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	outer_halo.scale = Vector3(1.0, 0.45, 1.0)
	outer_halo.material_override = gold_crown_mat
	outer_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo_root.add_child(outer_halo)

	var inner_halo: MeshInstance3D = MeshInstance3D.new()
	var ih_tm: TorusMesh = TorusMesh.new()
	ih_tm.inner_radius = 0.36
	ih_tm.outer_radius = 0.39
	inner_halo.mesh = ih_tm
	inner_halo.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	inner_halo.scale = Vector3(1.0, 0.35, 1.0)
	inner_halo.material_override = gold_crown_mat
	inner_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo_root.add_child(inner_halo)

	# 7 Radiating Sculpted Crown Spires / Laurel Petals along the upper & flanking arc
	var spire_pm: PrismMesh = PrismMesh.new()
	spire_pm.size = Vector3(0.11, 0.22, 0.045)
	var jewel_sm: SphereMesh = SphereMesh.new()
	jewel_sm.radius = 0.036
	jewel_sm.height = 0.072

	for ki: int in range(-3, 4):
		var ang: float = PI * 0.5 - float(ki) * 0.36
		var is_center: bool = (ki == 0)
		var is_major_tip: bool = (absi(ki) % 2 == 0)
		var r_sp: float = 0.58 if is_center else (0.55 if is_major_tip else 0.52)
		var sp_mi: MeshInstance3D = MeshInstance3D.new()
		sp_mi.mesh = spire_pm
		sp_mi.position = Vector3(cos(ang) * r_sp, sin(ang) * r_sp, 0.0)
		sp_mi.rotation.z = ang - PI * 0.5
		sp_mi.scale = Vector3(1.22, 1.32, 1.0) if is_center else (Vector3(1.0, 1.08, 1.0) if is_major_tip else Vector3(0.82, 0.78, 1.0))
		sp_mi.material_override = gold_crown_mat
		sp_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo_root.add_child(sp_mi)

		if is_major_tip:
			var j_mi: MeshInstance3D = MeshInstance3D.new()
			j_mi.mesh = jewel_sm
			j_mi.position = Vector3(cos(ang) * 0.50, sin(ang) * 0.50, 0.026)
			j_mi.material_override = jewel_mat
			j_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			halo_root.add_child(j_mi)

	return halo_root


func _inspect_result_hero(hid: String) -> void:
	if hid == "" or _tooltip == null:
		return
	_tooltip.set("allow_forge", false)
	var nav: Array[String] = _inspectable_heroes.duplicate()
	if not nav.has(hid):
		nav.insert(0, hid)
	_tooltip.show_for(hid, [], nav)


func _build_ui() -> void:
	var is_qa: bool = (QA != null and QA.active) or DisplayServer.get_name() == "headless"
	root_ui.theme = ThemeFactory.build()
	root_ui.add_child(CcSidePillars.new(0, 1, 58.0))

	var is_campaign: bool = _data.has("campaign") and (_data["campaign"] is Dictionary)
	_is_campaign_ui = is_campaign
	var camp_dict: Dictionary = _data.get("campaign", {}) as Dictionary
	var is_win: bool = _is_result_victory()

	var mvp_id: String = str(_data.get("mvpHero", "solan"))
	_inspectable_heroes.clear()
	if mvp_id != "":
		_inspectable_heroes.append(mvp_id)
	for hb_v: Variant in (_data.get("heroBreakdown", []) as Array):
		if hb_v is Dictionary:
			var hid_b: String = str((hb_v as Dictionary).get("heroId", ""))
			if hid_b != "" and not _inspectable_heroes.has(hid_b):
				_inspectable_heroes.append(hid_b)

	var margin: MarginContainer = MarginContainer.new()
	_main_margin = margin
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ui.add_child(margin)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.add_theme_constant_override("separation", 12)
	margin.add_child(hb)

	# =========================================================================
	# LEFT COLUMN: Frames 3D MVP Hero + Bottom-Left 3D MVP Card-Flip Showcase Plaque (0% hero occlusion!)
	# =========================================================================
	var left_vb: VBoxContainer = VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.size_flags_stretch_ratio = 0.41
	left_vb.alignment = BoxContainer.ALIGNMENT_END
	left_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(left_vb)

	var mvp_name: String = str(GameData.get_hero(mvp_id).get("name", mvp_id)) if GameData != null else mvp_id
	var mvp_dmg: int = int(round(float(_data.get("mvpDamage", 0.0))))
	var h_star: int = clampi(int(_data.get("highestStar", 1)), 1, 3)
	var stars_txt: String = "★".repeat(h_star)

	var mvp_plaque: PanelContainer = PanelContainer.new()
	mvp_plaque.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mvp_plaque.mouse_filter = Control.MOUSE_FILTER_PASS
	var plaque_accent: Color = Color("#FACC15") if is_win else Color("#60A5FA")
	var plaque_bg: Color = Color("#1B1430EB") if is_win else Color("#111B2EEB")
	var plaque_sb: StyleBoxFlat = ThemeFactory._bevel_box(plaque_bg, plaque_accent, Color("#090712"), 2, 12, 8, 8)
	mvp_plaque.add_theme_stylebox_override("panel", plaque_sb)
	mvp_plaque.gui_input.connect(func(ev: InputEvent) -> void:
		var tapped_plaque: bool = false
		if ev is InputEventMouseButton:
			var mb: InputEventMouseButton = ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				tapped_plaque = true
		elif ev is InputEventScreenTouch:
			if (ev as InputEventScreenTouch).pressed:
				tapped_plaque = true
		if tapped_plaque:
			_inspect_result_hero(mvp_id)
	)
	left_vb.add_child(mvp_plaque)

	var mvp_hb: HBoxContainer = HBoxContainer.new()
	mvp_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	mvp_hb.mouse_filter = Control.MOUSE_FILTER_PASS
	mvp_hb.add_theme_constant_override("separation", 10)
	mvp_plaque.add_child(mvp_hb)

	_mvp_card = CardView.new()
	mvp_hb.add_child(_mvp_card)
	_mvp_card.setup(mvp_id, -1, false, Vector2(106.0, 138.0))
	_mvp_card.pivot_offset = Vector2(53.0, 69.0)
	_mvp_card.set_interactive(true)
	_mvp_card.set_showcase_foil(is_win)
	_mvp_card.tapped.connect(func(_cv: CardView) -> void:
		_inspect_result_hero(mvp_id)
	)
	_mvp_card.long_pressed.connect(func(_cv: CardView) -> void:
		_inspect_result_hero(mvp_id)
	)

	var mvp_info_vb: VBoxContainer = VBoxContainer.new()
	mvp_info_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	mvp_info_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mvp_info_vb.add_theme_constant_override("separation", 4)
	mvp_hb.add_child(mvp_info_vb)

	var mvp_tag_pill: PanelContainer = PanelContainer.new()
	mvp_tag_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mvp_tag_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mvp_tag_pill.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#120D22"), plaque_accent))
	mvp_info_vb.add_child(mvp_tag_pill)

	var mvp_tag_lbl: Label = Label.new()
	mvp_tag_lbl.text = "👑 MVP TRẬN ĐẤU" if is_win else "🛡 MVP ĐỘI HÌNH"
	mvp_tag_lbl.add_theme_font_size_override("font_size", 10)
	mvp_tag_lbl.add_theme_color_override("font_color", plaque_accent.lightened(0.28))
	mvp_tag_pill.add_child(mvp_tag_lbl)

	var mvp_lbl: Label = Label.new()
	mvp_lbl.text = "MVP: %s %s\n%d Sát thương" % [mvp_name, stars_txt, mvp_dmg if is_qa else 0]
	mvp_lbl.add_theme_font_size_override("font_size", 13)
	mvp_lbl.add_theme_color_override("font_color", Color("#FEF08A") if is_win else Color("#BAE6FD"))
	mvp_info_vb.add_child(mvp_lbl)

	var mvp_hint_lbl: Label = Label.new()
	mvp_hint_lbl.text = "🔍 Chạm thẻ xem kỹ năng"
	mvp_hint_lbl.add_theme_font_size_override("font_size", 10)
	mvp_hint_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
	mvp_info_vb.add_child(mvp_hint_lbl)

	# =========================================================================
	# RIGHT COLUMN: Compact Heraldic Shield (376x192) + Rank/Campaign Card + Sleek Stat Pills + >=54px CTAs
	# =========================================================================
	var right_vb: VBoxContainer = VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_stretch_ratio = 0.59
	right_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	right_vb.add_theme_constant_override("separation", 4)
	hb.add_child(right_vb)

	var lp_info: Dictionary = _compute_lp_info(is_win)
	var old_lp: int = int(lp_info["oldLp"])
	var new_lp: int = int(lp_info["newLp"])
	var lp_delta: int = int(lp_info["delta"])
	var mr: Dictionary = _match_rewards_meta()
	var win_cfg: Dictionary = mr.get("win", {}) as Dictionary
	var loss_cfg: Dictionary = mr.get("loss", {}) as Dictionary
	var default_xp: int = int(win_cfg.get("xp", 120)) if is_win else int(loss_cfg.get("xp", 40))
	var xp_gain: int = int(_data.get("xpGain", default_xp))
	var delta_txt: String = ("+%d" % lp_delta) if lp_delta >= 0 else str(lp_delta)
	var camp_stars: int = clampi(int(camp_dict.get("stars", 0)), 0, 3)
	var shield_badge_txt: String = ("%d ★" % camp_stars) if is_campaign else delta_txt

	var shield_wrap: MarginContainer = MarginContainer.new()
	shield_wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	shield_wrap.add_theme_constant_override("margin_bottom", 4)
	right_vb.add_child(shield_wrap)

	var shield: CcHeraldicShield = CcHeraldicShield.new(is_win, shield_badge_txt)
	shield.custom_minimum_size = Vector2(376.0, 192.0)
	shield.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	shield_wrap.add_child(shield)
	shield.pivot_offset = Vector2(188.0, 96.0)
	if not is_qa:
		shield.scale = Vector2(1.24, 1.24)
		shield.create_tween().tween_property(shield, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Middle Progression Card: Campaign Result Panel OR Ranked LP Tier Panel
	var tiers_list: Array[Dictionary] = _get_rank_tiers()
	var old_tier_idx: int = _tier_index_for_lp(old_lp)
	var new_tier_idx: int = _tier_index_for_lp(new_lp)
	var final_tier: Dictionary = tiers_list[new_tier_idx]
	var tier_col: Color = Color(str(final_tier["color"]))

	var rank_panel: PanelContainer = null
	var lp_lbl: Label = null
	var xp_lbl: Label = null
	var lp_bar: ProgressBar = null
	var tier_pill: PanelContainer = null
	var tier_lbl: Label = null
	var camp_star_ctrls: Array[Control] = []
	var camp_rwd_gold_lbl: Label = null
	var camp_rwd_gem_lbl: Label = null
	var camp_rwd_xp_lbl: Label = null

	var camp_mode: String = str(camp_dict.get("mode", "normal")) if is_campaign else "normal"
	var camp_mods: Array = (camp_dict.get("modifiers", []) as Array) if is_campaign else []
	if is_campaign:
		var camp_stage_idx: int = int(camp_dict.get("stage", 0))
		var first_clear: bool = bool(camp_dict.get("firstClear", false))
		var rwd: Dictionary = camp_dict.get("rewards", {}) as Dictionary
		var is_nm_res: bool = (camp_mode == "nightmare")
		var is_daily_res: bool = (camp_mode == "daily")
		var camp_col: Color = Color("#60A5FA") if not is_win else (Color("#DC2626") if is_nm_res else (Color("#38BDF8") if is_daily_res else Color("#FACC15")))
		var camp_bg: Color = Color("#131D30") if not is_win else (Color("#24122E") if is_nm_res else Color("#1F1833"))

		var camp_panel: PanelContainer = PanelContainer.new()
		camp_panel.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(camp_bg, camp_col, Color("#0B0D18"), 2, 10, 10, 5))
		right_vb.add_child(camp_panel)

		var cvb: VBoxContainer = VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 3)
		camp_panel.add_child(cvb)

		var c_top: HBoxContainer = HBoxContainer.new()
		c_top.add_theme_constant_override("separation", 6)
		cvb.add_child(c_top)

		var c_title: Label = Label.new()
		c_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c_title.text = ("ẢI %d · CHINH PHỤC!" if is_win else "ẢI %d · THẤT BẠI") % (camp_stage_idx + 1)
		c_title.add_theme_font_size_override("font_size", 15)
		c_title.add_theme_color_override("font_color", Color("#F5D0FE") if (is_nm_res and is_win) else (Color("#FEF08A") if is_win else Color("#BAE6FD")))
		c_top.add_child(c_title)

		if is_nm_res or is_daily_res:
			var m_pill: PanelContainer = PanelContainer.new()
			m_pill.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#3B0A2A") if is_nm_res else Color("#0A253D"), Color("#E879F9") if is_nm_res else Color("#38BDF8")))
			c_top.add_child(m_pill)
			var m_lbl: Label = Label.new()
			m_lbl.text = "☠ ÁC MỘNG" if is_nm_res else "⚡ THỬ THÁCH NGÀY"
			m_lbl.add_theme_font_size_override("font_size", 10)
			m_lbl.add_theme_color_override("font_color", Color("#F5D0FE") if is_nm_res else Color("#BAE6FD"))
			m_pill.add_child(m_lbl)

		if first_clear and is_win:
			var fc_pill: PanelContainer = PanelContainer.new()
			fc_pill.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#78350F"), Color("#FACC15")))
			c_top.add_child(fc_pill)
			var fc_lbl: Label = Label.new()
			fc_lbl.text = "LẦN ĐẦU!"
			fc_lbl.add_theme_font_size_override("font_size", 10)
			fc_lbl.add_theme_color_override("font_color", Color("#FEF9C3"))
			fc_pill.add_child(fc_lbl)

		var stars_hb: HBoxContainer = HBoxContainer.new()
		stars_hb.add_theme_constant_override("separation", 4)
		c_top.add_child(stars_hb)
		for si: int in range(3):
			var lit_star: bool = si < camp_stars
			var st_ctrl: Control = Control.new()
			st_ctrl.custom_minimum_size = Vector2(24.0, 24.0)
			st_ctrl.pivot_offset = Vector2(12.0, 12.0)
			st_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var lit_cap: bool = lit_star
			var nm_cap: bool = is_nm_res
			st_ctrl.draw.connect(func() -> void:
				_draw_campaign_star(st_ctrl, st_ctrl.size * 0.5, 10.8, lit_cap, nm_cap)
			)
			if lit_star and not is_qa:
				st_ctrl.scale = Vector2(0.1, 0.1)
				st_ctrl.modulate.a = 0.0
			stars_hb.add_child(st_ctrl)
			camp_star_ctrls.append(st_ctrl)

		if is_daily_res and not camp_mods.is_empty():
			var mod_flow: HFlowContainer = HFlowContainer.new()
			mod_flow.add_theme_constant_override("h_separation", 6)
			mod_flow.add_theme_constant_override("v_separation", 4)
			cvb.add_child(mod_flow)
			for mv: Variant in camp_mods:
				var md: Dictionary = mv as Dictionary
				var mp: PanelContainer = PanelContainer.new()
				mp.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#0F1A2E"), Color("#38BDF8")))
				mod_flow.add_child(mp)
				var ml: Label = Label.new()
				ml.text = "✦ %s" % str(md.get("label", ""))
				ml.add_theme_font_size_override("font_size", 10)
				ml.add_theme_color_override("font_color", Color("#BAE6FD"))
				mp.add_child(ml)

		var c_bot: HBoxContainer = HBoxContainer.new()
		c_bot.add_theme_constant_override("separation", 10)
		cvb.add_child(c_bot)

		if is_win:
			var g_val: int = int(rwd.get("gold", 0))
			var m_val: int = int(rwd.get("gems", 0))
			var x_val: int = int(rwd.get("xp", 0))

			var coin_ic: Control = Control.new()
			coin_ic.custom_minimum_size = Vector2(18.0, 18.0)
			coin_ic.draw.connect(func() -> void: CcDraw.draw_coin_3d(coin_ic, coin_ic.size * 0.5, 8.0))
			c_bot.add_child(coin_ic)
			camp_rwd_gold_lbl = Label.new()
			camp_rwd_gold_lbl.text = "+%d Vàng" % (g_val if is_qa else 0)
			camp_rwd_gold_lbl.add_theme_font_size_override("font_size", 12)
			camp_rwd_gold_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
			c_bot.add_child(camp_rwd_gold_lbl)

			var gem_ic: Control = Control.new()
			gem_ic.custom_minimum_size = Vector2(18.0, 18.0)
			gem_ic.draw.connect(func() -> void: CcDraw.draw_gem_3d(gem_ic, gem_ic.size * 0.5, 8.0, Color("#22C55E")))
			c_bot.add_child(gem_ic)
			camp_rwd_gem_lbl = Label.new()
			camp_rwd_gem_lbl.text = "+%d Ngọc" % (m_val if is_qa else 0)
			camp_rwd_gem_lbl.add_theme_font_size_override("font_size", 12)
			camp_rwd_gem_lbl.add_theme_color_override("font_color", Color("#86EFAC"))
			c_bot.add_child(camp_rwd_gem_lbl)

			camp_rwd_xp_lbl = Label.new()
			camp_rwd_xp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			camp_rwd_xp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			camp_rwd_xp_lbl.text = "+%d XP" % (x_val if is_qa else 0)
			camp_rwd_xp_lbl.add_theme_font_size_override("font_size", 12)
			camp_rwd_xp_lbl.add_theme_color_override("font_color", Color("#BAE6FD"))
			c_bot.add_child(camp_rwd_xp_lbl)
		else:
			var loss_hint: Label = Label.new()
			loss_hint.text = "Chưa nhận thưởng — Điều chỉnh đội hình và thử lại!"
			loss_hint.add_theme_font_size_override("font_size", 12)
			loss_hint.add_theme_color_override("font_color", Color("#CBD5E1"))
			c_bot.add_child(loss_hint)
	else:
		rank_panel = PanelContainer.new()
		_rank_panel = rank_panel
		var rank_bg: Color = Color("#1F1833") if is_win else Color("#141E30")
		rank_panel.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(rank_bg, tier_col, Color("#0B0D18"), 2, 10, 10, 5))
		right_vb.add_child(rank_panel)

		var rank_vb: VBoxContainer = VBoxContainer.new()
		rank_vb.add_theme_constant_override("separation", 3)
		rank_panel.add_child(rank_vb)

		var rank_top: HBoxContainer = HBoxContainer.new()
		rank_top.add_theme_constant_override("separation", 8)
		rank_vb.add_child(rank_top)
		rank_top.add_child(CcDraw.make_trophy_control(Vector2(20.0, 20.0)))

		tier_pill = PanelContainer.new()
		_tier_pill = tier_pill
		var init_tier: Dictionary = tiers_list[new_tier_idx if is_qa else old_tier_idx]
		tier_pill.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#120D22"), Color(str(init_tier["color"]))))
		rank_top.add_child(tier_pill)
		tier_lbl = Label.new()
		_tier_lbl = tier_lbl
		tier_lbl.text = str(init_tier["name"])
		tier_lbl.add_theme_font_size_override("font_size", 12)
		tier_lbl.add_theme_color_override("font_color", Color(str(init_tier["color"])).lightened(0.25))
		tier_pill.add_child(tier_lbl)

		lp_lbl = Label.new()
		_lp_lbl = lp_lbl
		lp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lp_lbl.add_theme_font_size_override("font_size", 14)
		lp_lbl.add_theme_color_override("font_color", Color("#4ADE80") if lp_delta >= 0 else Color("#FCA5A5"))
		lp_lbl.text = "%d LP (%s)" % [new_lp if is_qa else old_lp, delta_txt]
		rank_top.add_child(lp_lbl)

		xp_lbl = Label.new()
		xp_lbl.add_theme_font_size_override("font_size", 12)
		xp_lbl.add_theme_color_override("font_color", Color("#BAE6FD"))
		xp_lbl.text = "+%d XP" % (xp_gain if is_qa else 0)
		rank_top.add_child(xp_lbl)

		var rank_bot: HBoxContainer = HBoxContainer.new()
		rank_bot.add_theme_constant_override("separation", 8)
		rank_vb.add_child(rank_bot)

		lp_bar = ProgressBar.new()
		_lp_bar = lp_bar
		lp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lp_bar.custom_minimum_size = Vector2(0.0, 10.0)
		lp_bar.show_percentage = false
		lp_bar.add_theme_stylebox_override("background", ThemeFactory.pill(Color("#0E0A1A"), Color("#334155")))
		lp_bar.add_theme_stylebox_override("fill", ThemeFactory.pill(tier_col, tier_col.lightened(0.32)))
		_apply_tier_bar(lp_bar, new_lp if is_qa else old_lp)
		rank_bot.add_child(lp_bar)

		var next_lbl: Label = Label.new()
		_next_tier_lbl = next_lbl
		next_lbl.add_theme_font_size_override("font_size", 11)
		next_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
		next_lbl.text = _next_tier_text(new_tier_idx)
		rank_bot.add_child(next_lbl)

	# =========================================================================
	# Sleek Battle Summary Box: 3 Horizontal Dual-Team Comparison Stat Pills + Hero Bars + HFlow Synergies
	# =========================================================================
	var stats_box: PanelContainer = PanelContainer.new()
	var stats_sb: StyleBoxFlat = ThemeFactory.violet_modal_style()
	if not is_win:
		stats_sb.bg_color = Color("#131C2EEB")
		stats_sb.border_color = Color("#60A5FA")
	stats_sb.content_margin_left = 10.0
	stats_sb.content_margin_right = 10.0
	stats_sb.content_margin_top = 8.0
	stats_sb.content_margin_bottom = 8.0
	stats_box.add_theme_stylebox_override("panel", stats_sb)
	right_vb.add_child(stats_box)

	var svb: VBoxContainer = VBoxContainer.new()
	svb.add_theme_constant_override("separation", 4)
	stats_box.add_child(svb)

	# Compact Dual-Team Legend Header
	var team_hdr_hb: HBoxContainer = HBoxContainer.new()
	team_hdr_hb.add_theme_constant_override("separation", 8)
	svb.add_child(team_hdr_hb)

	var th_ally: Label = Label.new()
	th_ally.text = "🛡 ĐỘI TA"
	th_ally.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th_ally.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	th_ally.add_theme_font_size_override("font_size", 11)
	th_ally.add_theme_color_override("font_color", Color("#7DD3FC"))
	team_hdr_hb.add_child(th_ally)

	var th_mid: Label = Label.new()
	th_mid.text = "SO SÁNH TRẬN ĐẤU"
	th_mid.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	th_mid.add_theme_font_size_override("font_size", 10)
	th_mid.add_theme_color_override("font_color", Color("#94A3B8"))
	team_hdr_hb.add_child(th_mid)

	var th_enemy: Label = Label.new()
	th_enemy.text = "ĐỐI THỦ ⚔"
	th_enemy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th_enemy.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	th_enemy.add_theme_font_size_override("font_size", 11)
	th_enemy.add_theme_color_override("font_color", Color("#FCA5A5"))
	team_hdr_hb.add_child(th_enemy)

	var stats_arr: Array = _data.get("stats", [{}, {}]) as Array
	var st0: Dictionary = stats_arr[0] as Dictionary if stats_arr.size() > 0 else {}
	var st1: Dictionary = stats_arr[1] as Dictionary if stats_arr.size() > 1 else {}
	var ally_dmg: int = int(round(float(st0.get("damage", 0.0))))
	var enemy_dmg: int = int(round(float(st1.get("damage", 0.0))))

	var pills_vb: VBoxContainer = VBoxContainer.new()
	pills_vb.add_theme_constant_override("separation", 3)
	svb.add_child(pills_vb)

	var dmg_pill_refs: Dictionary = _add_dual_stat_pill(
		pills_vb,
		"sword",
		"Tổng sát thương",
		str(ally_dmg if is_qa else 0),
		str(enemy_dmg if is_qa else 0),
		ally_dmg >= enemy_dmg,
	)
	var ally_dmg_lbl: Label = dmg_pill_refs["ally"] as Label
	var enemy_dmg_lbl: Label = dmg_pill_refs["enemy"] as Label

	var a_kills: int = int(st0.get("kills", 0))
	var a_towers: int = int(st0.get("towers", 0))
	var e_kills: int = int(st1.get("kills", 0))
	var e_towers: int = int(st1.get("towers", 0))
	_add_dual_stat_pill(
		pills_vb,
		"bow",
		"Hạ gục / Phá trụ",
		"%d / %d" % [a_kills, a_towers],
		"%d / %d" % [e_kills, e_towers],
		(a_towers * 10 + a_kills) >= (e_towers * 10 + e_kills),
	)

	var a_heal: int = int(round(float(st0.get("healed", 0.0))))
	var a_sk: int = int(st0.get("skills", 0))
	var e_heal: int = int(round(float(st1.get("healed", 0.0))))
	var e_sk: int = int(st1.get("skills", 0))
	_add_dual_stat_pill(
		pills_vb,
		"heart",
		"Hồi máu / Kỹ năng",
		"%d / %d" % [a_heal, a_sk],
		"%d / %d" % [e_heal, e_sk],
		(a_heal + a_sk * 25) >= (e_heal + e_sk * 25),
	)

	# TFT-Style Per-Hero Top Damage Contribution Bars (tappable for read-only CardTooltip!)
	var hb_arr: Array = _data.get("heroBreakdown", []) as Array
	var bar_anims: Array[Dictionary] = []
	if not hb_arr.is_empty():
		var sep: ColorRect = ColorRect.new()
		sep.custom_minimum_size = Vector2(0.0, 1.0)
		sep.color = Color(0.92, 0.76, 0.40, 0.28) if is_win else Color(0.38, 0.65, 0.98, 0.28)
		svb.add_child(sep)

		var top_d: float = maxf(1.0, float((hb_arr[0] as Dictionary).get("damage", 1)))
		var hero_bars_vb: VBoxContainer = VBoxContainer.new()
		hero_bars_vb.add_theme_constant_override("separation", 3)
		svb.add_child(hero_bars_vb)

		for hi: int in range(mini(3, hb_arr.size())):
			var hr: Dictionary = hb_arr[hi] as Dictionary
			var h_id: String = str(hr.get("heroId", "solan"))
			var h_dmg: int = int(hr.get("damage", 0))
			var h_st: int = clampi(int(hr.get("star", 1)), 1, 3)
			var h_cfg: Dictionary = GameData.get_hero(h_id) if GameData != null else {}
			var h_nm: String = str(h_cfg.get("name", h_id))
			var r_id: String = str(h_cfg.get("role", "vanguard"))
			var r_col: Color = CcIcons.role_color(r_id)

			var row_hb: HBoxContainer = HBoxContainer.new()
			row_hb.mouse_filter = Control.MOUSE_FILTER_STOP
			row_hb.add_theme_constant_override("separation", 6)
			var hid_cap: String = h_id
			row_hb.gui_input.connect(func(ev: InputEvent) -> void:
				var tapped_row: bool = false
				if ev is InputEventMouseButton:
					var mb: InputEventMouseButton = ev as InputEventMouseButton
					if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
						tapped_row = true
				elif ev is InputEventScreenTouch:
					if (ev as InputEventScreenTouch).pressed:
						tapped_row = true
				if tapped_row:
					_inspect_result_hero(hid_cap)
			)
			if not is_qa:
				row_hb.modulate.a = 0.0
			hero_bars_vb.add_child(row_hb)

			row_hb.add_child(CcIcons.make_control("role", r_id, Vector2(16.0, 16.0), true))

			var nm_l: Label = Label.new()
			nm_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			nm_l.text = "%s %s" % [h_nm, "★".repeat(h_st)]
			nm_l.custom_minimum_size = Vector2(102.0, 0.0)
			nm_l.add_theme_font_size_override("font_size", 11)
			nm_l.add_theme_color_override("font_color", Color("#FEF08A") if hi == 0 else Color("#F8FAFC"))
			row_hb.add_child(nm_l)

			var d_bar: ProgressBar = ProgressBar.new()
			d_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			d_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			d_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			d_bar.custom_minimum_size = Vector2(0.0, 9.0)
			d_bar.max_value = top_d
			d_bar.value = float(h_dmg) if is_qa else 0.0
			d_bar.show_percentage = false
			d_bar.add_theme_stylebox_override("background", ThemeFactory.pill(Color("#140F24"), Color("#334155")))
			d_bar.add_theme_stylebox_override("fill", ThemeFactory.pill(r_col, r_col.lightened(0.32)))
			row_hb.add_child(d_bar)

			var dmg_l: Label = Label.new()
			dmg_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dmg_l.text = str(h_dmg if is_qa else 0)
			dmg_l.custom_minimum_size = Vector2(44.0, 0.0)
			dmg_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			dmg_l.add_theme_font_size_override("font_size", 11)
			dmg_l.add_theme_color_override("font_color", Color("#FDE047") if hi == 0 else Color("#E2E8F0"))
			row_hb.add_child(dmg_l)

			bar_anims.append({ "row": row_hb, "bar": d_bar, "lbl": dmg_l, "dmg": h_dmg, "idx": hi })

	# Responsive HFlowContainer Synergy Bar (zero 1152x720 horizontal overflow!)
	var syn_hb: HFlowContainer = HFlowContainer.new()
	syn_hb.alignment = FlowContainer.ALIGNMENT_CENTER
	syn_hb.add_theme_constant_override("h_separation", 6)
	syn_hb.add_theme_constant_override("v_separation", 4)
	svb.add_child(syn_hb)
	for t_var: Variant in (_data.get("tiers", []) as Array):
		var td: Dictionary = t_var as Dictionary
		var tid: String = str(td.get("id", ""))
		var is_org: bool = GameData != null and GameData.traits_origins.has(tid)
		var meta: Dictionary = ((GameData.traits_origins.get(tid, {}) if is_org else GameData.traits_roles.get(tid, {})) as Dictionary) if GameData != null else {}
		var col: Color = Color(str(meta.get("color", "#FACC15")))
		var pill: PanelContainer = PanelContainer.new()
		pill.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#1E1B2EE8"), col))
		syn_hb.add_child(pill)

		var syn_inner_hb: HBoxContainer = HBoxContainer.new()
		syn_inner_hb.alignment = BoxContainer.ALIGNMENT_CENTER
		syn_inner_hb.add_theme_constant_override("separation", 4)
		syn_inner_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_child(syn_inner_hb)

		syn_inner_hb.add_child(CcIcons.make_control("origin" if is_org else "role", tid, Vector2(14.0, 14.0), false))
		var l: Label = Label.new()
		l.text = "%s (%d/%d)" % [str(meta.get("name", tid)), int(td.get("count", 0)), int(td.get("required", 2))]
		l.add_theme_font_size_override("font_size", 11)
		l.add_theme_color_override("font_color", col.lightened(0.22))
		syn_inner_hb.add_child(l)

	# Bottom Thumb-Zone CTA Row (>= 54px)
	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 10 if is_campaign else 16)
	right_vb.add_child(btn_row)

	_cta_buttons.clear()
	var h_cta: float = maxf(54.0, roundf((54.0 if is_campaign else 56.0) * _touch_scale))

	if is_campaign:
		var st_idx_btn: int = int(camp_dict.get("stage", 0))
		var total_stages: int = Session.get_campaign_stages().size() if Session != null else 10
		if is_win and camp_mode == "normal" and st_idx_btn + 1 < total_stages:
			var next_btn: CcBevelButton = CcBevelButton.new("ẢI TIẾP ▶", "green", 14.0)
			next_btn.set_sparkle(true)
			next_btn.custom_minimum_size = Vector2(162.0, h_cta)
			next_btn.add_theme_font_size_override("font_size", 18)
			next_btn.pressed.connect(func() -> void:
				if Session != null and Session.start_campaign_stage(st_idx_btn + 1, "normal"):
					Router.go("mulligan")
			)
			btn_row.add_child(next_btn)
			_cta_buttons.append(next_btn)
		else:
			var retry_btn: CcBevelButton = CcBevelButton.new("THỬ LẠI", "green", 14.0)
			retry_btn.set_sparkle(true)
			retry_btn.custom_minimum_size = Vector2(162.0, h_cta)
			retry_btn.add_theme_font_size_override("font_size", 18)
			retry_btn.pressed.connect(func() -> void:
				if Session != null and Session.start_campaign_stage(st_idx_btn, camp_mode):
					Router.go("mulligan")
			)
			btn_row.add_child(retry_btn)
			_cta_buttons.append(retry_btn)

		var map_btn: CcBevelButton = CcBevelButton.new("BẢN ĐỒ", "amber", 14.0)
		map_btn.custom_minimum_size = Vector2(142.0, h_cta)
		map_btn.add_theme_font_size_override("font_size", 18)
		map_btn.pressed.connect(func() -> void:
			if Session != null:
				Session.end_campaign_run()
			Router.go("campaign")
		)
		btn_row.add_child(map_btn)
		_cta_buttons.append(map_btn)

		var home_btn: CcBevelButton = CcBevelButton.new("VỀ SẢNH", "purple", 14.0)
		home_btn.custom_minimum_size = Vector2(142.0, h_cta)
		home_btn.add_theme_font_size_override("font_size", 18)
		home_btn.pressed.connect(func() -> void:
			if Session != null:
				Session.end_campaign_run()
			Router.go("lobby")
		)
		btn_row.add_child(home_btn)
		_cta_buttons.append(home_btn)
	else:
		var lobby_btn: CcBevelButton = CcBevelButton.new("OK · VỀ SẢNH", "green", 16.0)
		lobby_btn.set_sparkle(true)
		lobby_btn.custom_minimum_size = Vector2(216.0, h_cta)
		lobby_btn.add_theme_font_size_override("font_size", 21)
		lobby_btn.pressed.connect(func() -> void: Router.go("lobby"))
		btn_row.add_child(lobby_btn)
		_cta_buttons.append(lobby_btn)

		var rematch_btn: CcBevelButton = CcBevelButton.new("ĐẤU LẠI", "purple", 16.0)
		rematch_btn.custom_minimum_size = Vector2(196.0, h_cta)
		rematch_btn.add_theme_font_size_override("font_size", 20)
		rematch_btn.pressed.connect(func() -> void:
			if Session != null:
				Session.match_seed = (Session.match_seed + 1) & 0x7FFFFFFF
				Session.active_battle = null
			Router.go("mulligan")
		)
		btn_row.add_child(rematch_btn)
		_cta_buttons.append(rematch_btn)

	# Floating FX Layer & Read-Only CardTooltip
	_fx_layer = Control.new()
	_fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_layer.z_index = 95
	root_ui.add_child(_fx_layer)

	_tooltip = CardTooltip.new()
	_tooltip.z_index = 98
	root_ui.add_child(_tooltip)
	_tooltip.set("allow_forge", false)

	if is_qa:
		_mvp_card.reset_flip_3d()
	else:
		UiFx.play_card_flip_3d(_mvp_card, {
			"delay": 0.10,
			"duration": 0.34,
			"red_back": not is_win,
			"fx_layer": _fx_layer,
		})
		if is_campaign:
			var rwd_c: Dictionary = camp_dict.get("rewards", {}) as Dictionary
			_animate_campaign_result(
				camp_stars, camp_star_ctrls,
				int(rwd_c.get("gold", 0)), int(rwd_c.get("gems", 0)), int(rwd_c.get("xp", 0)),
				camp_rwd_gold_lbl, camp_rwd_gem_lbl, camp_rwd_xp_lbl,
				mvp_name, stars_txt, mvp_dmg, mvp_lbl,
				ally_dmg, ally_dmg_lbl, enemy_dmg, enemy_dmg_lbl,
				bar_anims,
				camp_mode == "nightmare",
			)
		else:
			_animate_result(
				old_lp, new_lp, delta_txt, xp_gain,
				mvp_name, stars_txt, mvp_dmg, mvp_lbl,
				ally_dmg, ally_dmg_lbl, enemy_dmg, enemy_dmg_lbl,
				lp_lbl, xp_lbl, lp_bar, tier_pill, tier_lbl,
				old_tier_idx, new_tier_idx, rank_panel, tier_col, bar_anims,
			)


static func _add_dual_stat_pill(
	parent: VBoxContainer,
	icon_key: String,
	metric_title: String,
	ally_text: String,
	enemy_text: String,
	ally_leads: bool,
) -> Dictionary:
	var pill_p: PanelContainer = PanelContainer.new()
	var border_col: Color = Color("#38BDF8") if ally_leads else Color("#F87171")
	var pill_sb: StyleBoxFlat = ThemeFactory._flat(Color("#120E22EB"), border_col.darkened(0.28), 1, 8, 8, 3)
	pill_p.add_theme_stylebox_override("panel", pill_sb)
	parent.add_child(pill_p)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 8)
	pill_p.add_child(hb)

	# Sapphire Ally Left Bar + Value
	var ally_pip: ColorRect = ColorRect.new()
	ally_pip.custom_minimum_size = Vector2(3.0, 16.0)
	ally_pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ally_pip.color = Color("#38BDF8")
	hb.add_child(ally_pip)

	var ally_lbl: Label = Label.new()
	ally_lbl.text = ally_text
	ally_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ally_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	ally_lbl.add_theme_font_size_override("font_size", 13)
	ally_lbl.add_theme_color_override("font_color", Color("#FFFFFF") if ally_leads else Color("#BAE6FD"))
	hb.add_child(ally_lbl)

	# Center Icon + Metric Title
	var mid_hb: HBoxContainer = HBoxContainer.new()
	mid_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	mid_hb.add_theme_constant_override("separation", 5)
	hb.add_child(mid_hb)

	mid_hb.add_child(CcIcons.make_control("stat", icon_key, Vector2(15.0, 15.0), false))

	var title_lbl: Label = Label.new()
	title_lbl.text = metric_title
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 11)
	title_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
	mid_hb.add_child(title_lbl)

	# Crimson Enemy Right Value + Bar
	var enemy_lbl: Label = Label.new()
	enemy_lbl.text = enemy_text
	enemy_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enemy_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	enemy_lbl.add_theme_font_size_override("font_size", 13)
	enemy_lbl.add_theme_color_override("font_color", Color("#FECDD3") if not ally_leads else Color("#FCA5A5"))
	hb.add_child(enemy_lbl)

	var enemy_pip: ColorRect = ColorRect.new()
	enemy_pip.custom_minimum_size = Vector2(3.0, 16.0)
	enemy_pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	enemy_pip.color = Color("#EF4444")
	hb.add_child(enemy_pip)

	return { "ally": ally_lbl, "enemy": enemy_lbl }


func _animate_campaign_result(
	stars_earned: int, star_ctrls: Array[Control],
	rwd_gold: int, rwd_gems: int, rwd_xp: int,
	gold_lbl: Label, gem_lbl: Label, xp_lbl: Label,
	mvp_name: String, stars_txt: String, mvp_dmg: int, mvp_lbl: Label,
	ally_dmg: int, ally_dmg_lbl: Label, enemy_dmg: int, enemy_dmg_lbl: Label,
	bar_anims: Array[Dictionary],
	is_nightmare: bool = false,
) -> void:
	var last_tick_step: Array[int] = [-1]
	var tw: Tween = create_tween()
	tw.tween_method(func(u: float) -> void:
		var step_idx: int = int(floor(u * 8.0))
		if step_idx > last_tick_step[0] and u < 0.99:
			last_tick_step[0] = step_idx
			if AudioBus != null:
				AudioBus.play_archetype_sfx("count_tick", 0.04, -10.0)
		mvp_lbl.text = "MVP: %s %s\n%d Sát thương" % [mvp_name, stars_txt, int(round(lerpf(0.0, float(mvp_dmg), u)))]
		ally_dmg_lbl.text = str(int(round(lerpf(0.0, float(ally_dmg), u))))
		enemy_dmg_lbl.text = str(int(round(lerpf(0.0, float(enemy_dmg), u))))
		if gold_lbl != null:
			gold_lbl.text = "+%d Vàng" % int(round(lerpf(0.0, float(rwd_gold), u)))
		if gem_lbl != null:
			gem_lbl.text = "+%d Ngọc" % int(round(lerpf(0.0, float(rwd_gems), u)))
		if xp_lbl != null:
			xp_lbl.text = "+%d XP" % int(round(lerpf(0.0, float(rwd_xp), u)))
	, 0.0, 1.0, 0.60).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	for si: int in range(mini(stars_earned, star_ctrls.size())):
		var sc: Control = star_ctrls[si]
		var stw: Tween = sc.create_tween()
		stw.tween_interval(0.14 + float(si) * 0.22)
		stw.tween_property(sc, "modulate:a", 1.0, 0.08)
		stw.parallel().tween_property(sc, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		stw.tween_callback(func() -> void:
			if AudioBus != null:
				AudioBus.play_archetype_sfx("star_up_3" if si == 2 else "rank_up", 0.03, -3.0)
			var fx_parent: Control = _fx_layer if (_fx_layer != null and is_instance_valid(_fx_layer)) else root_ui
			if is_instance_valid(sc) and is_instance_valid(fx_parent):
				var local_pt: Vector2 = fx_parent.get_global_transform().affine_inverse() * sc.get_global_rect().get_center()
				UiFx.spawn_shockwave_sparks(fx_parent, local_pt, Color("#C084FC") if is_nightmare else Color("#FACC15"), 12)
		)

	_animate_hero_bars(bar_anims)


static func _draw_campaign_star(ci: CanvasItem, center: Vector2, r_out: float, lit: bool, is_nightmare: bool = false) -> void:
	var r_in: float = r_out * 0.44
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(10):
		var ang: float = -PI * 0.5 + float(i) * (PI / 5.0)
		var rad: float = r_out if i % 2 == 0 else r_in
		pts.append(center + Vector2(cos(ang), sin(ang)) * rad)
	ci.draw_colored_polygon(CcDraw.shift_poly(pts, Vector2(0.0, 2.0)), Color(0.0, 0.0, 0.0, 0.60))
	if lit:
		if is_nightmare:
			CcDraw.draw_grad_poly(ci, pts, Color("#C084FC"), Color("#7E22CE"))
			ci.draw_polyline(CcDraw.close_polyline(pts), Color("#DC2626"), 1.6, true)
		else:
			CcDraw.draw_grad_poly(ci, pts, Color("#FEF08A"), Color("#D97706"))
			ci.draw_polyline(CcDraw.close_polyline(pts), Color("#451A03"), 1.4, true)
	else:
		ci.draw_colored_polygon(pts, Color("#334155"))
		ci.draw_polyline(CcDraw.close_polyline(pts), Color("#0F172A"), 1.2, true)


func _animate_result(
	old_lp: int, new_lp: int, delta_txt: String, xp_gain: int,
	mvp_name: String, stars_txt: String, mvp_dmg: int, mvp_lbl: Label,
	ally_dmg: int, ally_dmg_lbl: Label, enemy_dmg: int, enemy_dmg_lbl: Label,
	lp_lbl: Label, xp_lbl: Label, lp_bar: ProgressBar, tier_pill: PanelContainer, tier_lbl: Label,
	old_tier_idx: int, new_tier_idx: int, rank_panel: PanelContainer, tier_col: Color,
	bar_anims: Array[Dictionary],
) -> void:
	var last_tick_step: Array[int] = [-1]
	var cur_tier_shown: Array[int] = [old_tier_idx]
	var tw: Tween = create_tween()
	tw.tween_method(func(u: float) -> void:
		var step_idx: int = int(floor(u * 8.0))
		if step_idx > last_tick_step[0] and u < 0.99:
			last_tick_step[0] = step_idx
			if AudioBus != null:
				AudioBus.play_archetype_sfx("count_tick", 0.04, -10.0)

		var cur_lp: int = int(round(lerpf(float(old_lp), float(new_lp), u)))
		var cur_xp: int = int(round(lerpf(0.0, float(xp_gain), u)))
		var cur_mvp: int = int(round(lerpf(0.0, float(mvp_dmg), u)))
		var cur_a: int = int(round(lerpf(0.0, float(ally_dmg), u)))
		var cur_e: int = int(round(lerpf(0.0, float(enemy_dmg), u)))

		lp_lbl.text = "%d LP (%s)" % [cur_lp, delta_txt]
		xp_lbl.text = "+%d XP" % cur_xp
		mvp_lbl.text = "MVP: %s %s\n%d Sát thương" % [mvp_name, stars_txt, cur_mvp]
		ally_dmg_lbl.text = str(cur_a)
		enemy_dmg_lbl.text = str(cur_e)
		_apply_tier_bar(lp_bar, cur_lp)

		var t_idx: int = _tier_index_for_lp(cur_lp)
		if t_idx != cur_tier_shown[0]:
			cur_tier_shown[0] = t_idx
			var td: Dictionary = _get_rank_tiers()[t_idx]
			var tc: Color = Color(str(td["color"]))
			tier_lbl.text = str(td["name"])
			tier_lbl.add_theme_color_override("font_color", tc.lightened(0.25))
			tier_pill.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#120D22"), tc))
	, 0.0, 1.0, 0.62).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if new_tier_idx > old_tier_idx:
		tw.tween_callback(func() -> void:
			if AudioBus != null:
				AudioBus.play_archetype_sfx("rank_up", 0.03, -2.5)
			var fx_parent: Control = _fx_layer if (_fx_layer != null and is_instance_valid(_fx_layer)) else root_ui
			if is_instance_valid(rank_panel) and is_instance_valid(fx_parent):
				var local_pt: Vector2 = fx_parent.get_global_transform().affine_inverse() * rank_panel.get_global_rect().get_center()
				UiFx.spawn_shockwave_sparks(fx_parent, local_pt, tier_col, 22)
		)

	_animate_hero_bars(bar_anims)


func _animate_hero_bars(bar_anims: Array[Dictionary]) -> void:
	for item: Dictionary in bar_anims:
		var row_hb: HBoxContainer = item["row"] as HBoxContainer
		var d_bar: ProgressBar = item["bar"] as ProgressBar
		var dmg_l: Label = item["lbl"] as Label
		var target_dmg: int = int(item["dmg"])
		var idx: int = int(item["idx"])
		var rtw: Tween = row_hb.create_tween()
		rtw.tween_interval(0.07 + float(idx) * 0.07)
		rtw.tween_property(row_hb, "modulate:a", 1.0, 0.14)
		rtw.parallel().tween_method(func(v: float) -> void:
			d_bar.value = float(target_dmg) * v
			dmg_l.text = str(int(round(float(target_dmg) * v)))
		, 0.0, 1.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


static func _match_rewards_meta() -> Dictionary:
	if GameData != null:
		var mr: Variant = GameData.meta().get("matchRewards", null)
		if mr is Dictionary:
			return mr as Dictionary
	return {}


func _compute_lp_info(is_win: bool) -> Dictionary:
	var mr: Dictionary = _match_rewards_meta()
	var win_rp: int = int((mr.get("win", {}) as Dictionary).get("rankPoints", 28))
	var loss_rp: int = int((mr.get("loss", {}) as Dictionary).get("rankPoints", 16))
	var delta: int = int(_data.get("lpDelta", win_rp if is_win else -loss_rp))
	var old_lp: int = -1
	var new_lp: int = -1

	if _data.has("oldLp") and _data.has("newLp"):
		old_lp = maxi(0, int(_data["oldLp"]))
		new_lp = maxi(0, int(_data["newLp"]))
		delta = new_lp - old_lp
	elif _data.has("rankPoints"):
		new_lp = maxi(0, int(_data["rankPoints"]))
		old_lp = maxi(0, new_lp - delta)
	elif Session != null and Session.save_data.has("oldLp") and Session.save_data.has("newLp"):
		old_lp = maxi(0, int(Session.save_data["oldLp"]))
		new_lp = maxi(0, int(Session.save_data["newLp"]))
		delta = new_lp - old_lp
	elif Session != null and Session.save_data.has("rankPoints"):
		new_lp = maxi(0, int(Session.save_data["rankPoints"]))
		old_lp = maxi(0, new_lp - delta)
	else:
		var wins: int = int(Session.save_data.get("wins", 0)) if Session != null else 0
		var losses: int = int(Session.save_data.get("losses", 0)) if Session != null else 0
		var base_lp: int = maxi(0, 1212 + wins * win_rp - losses * loss_rp)
		if Session != null and not Session.last_result.is_empty():
			new_lp = base_lp
			old_lp = maxi(0, new_lp - delta)
		else:
			old_lp = base_lp
			new_lp = maxi(0, old_lp + delta)

	return { "oldLp": old_lp, "newLp": new_lp, "delta": delta }


func _refresh_rank_tier_ui() -> void:
	if _tier_lbl == null or not is_instance_valid(_tier_lbl):
		return
	var is_campaign: bool = _data.has("campaign") and (_data["campaign"] is Dictionary)
	if is_campaign:
		return
	var is_win: bool = (int(_data.get("winner", 1)) == 0)
	var lp_info: Dictionary = _compute_lp_info(is_win)
	var new_lp: int = int(lp_info["newLp"])
	var lp_delta: int = int(lp_info["delta"])
	var delta_txt: String = ("+%d" % lp_delta) if lp_delta >= 0 else str(lp_delta)
	var tiers_list: Array[Dictionary] = _get_rank_tiers()
	var tier_idx: int = _tier_index_for_lp(new_lp)
	var td: Dictionary = tiers_list[tier_idx]
	var tc: Color = Color(str(td["color"]))

	_tier_lbl.text = str(td["name"])
	_tier_lbl.add_theme_color_override("font_color", tc.lightened(0.25))
	if _tier_pill != null and is_instance_valid(_tier_pill):
		_tier_pill.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#120D22"), tc))
	if _rank_panel != null and is_instance_valid(_rank_panel):
		var rank_bg: Color = Color("#1F1833") if is_win else Color("#141E30")
		_rank_panel.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(rank_bg, tc, Color("#0B0D18"), 2, 10, 10, 5))
	if _lp_lbl != null and is_instance_valid(_lp_lbl):
		_lp_lbl.text = "%d LP (%s)" % [new_lp, delta_txt]
		_lp_lbl.add_theme_color_override("font_color", Color("#4ADE80") if lp_delta >= 0 else Color("#FCA5A5"))
	if _lp_bar != null and is_instance_valid(_lp_bar):
		_lp_bar.add_theme_stylebox_override("fill", ThemeFactory.pill(tc, tc.lightened(0.32)))
		_apply_tier_bar(_lp_bar, new_lp)
	if _next_tier_lbl != null and is_instance_valid(_next_tier_lbl):
		_next_tier_lbl.text = _next_tier_text(tier_idx)


static func _get_rank_tiers() -> Array[Dictionary]:
	if Session != null and Session.has_method("get_rank_tiers"):
		var s_raw: Array = Session.get_rank_tiers()
		var s_out: Array[Dictionary] = []
		for st_var: Variant in s_raw:
			if st_var is Dictionary:
				var sd: Dictionary = st_var as Dictionary
				var mn: int = int(sd.get("minPoints", sd.get("min", 0)))
				var mx: int = int(sd.get("maxPoints", sd.get("max", mn + 500)))
				s_out.append({
					"id": str(sd.get("id", "")),
					"name": str(sd.get("name", "")),
					"min": mn,
					"max": mx,
					"minPoints": mn,
					"maxPoints": mx,
					"color": str(sd.get("color", "#FACC15")),
				})
		if not s_out.is_empty():
			return s_out
	if GameData != null:
		var raw_var: Variant = GameData.meta().get("rankTiers", null)
		if raw_var is Array and not (raw_var as Array).is_empty():
			var parsed: Array[Dictionary] = []
			for t_var: Variant in (raw_var as Array):
				if t_var is Dictionary:
					var td: Dictionary = t_var as Dictionary
					parsed.append({
						"id": str(td.get("id", "")),
						"name": str(td.get("name", "")),
						"min": int(td.get("minPoints", td.get("min", 0))),
						"max": int(td.get("max", 0)),
						"color": str(td.get("color", "#FACC15")),
					})
			if not parsed.is_empty():
				parsed.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
					return int(a["min"]) < int(b["min"])
				)
				for i: int in range(parsed.size()):
					if int(parsed[i]["max"]) <= int(parsed[i]["min"]):
						parsed[i]["max"] = int(parsed[i + 1]["min"]) if (i + 1 < parsed.size()) else (int(parsed[i]["min"]) + 500)
				return parsed
	return RANK_TIERS


static func _tier_index_for_lp(lp: int) -> int:
	var tiers: Array[Dictionary] = _get_rank_tiers()
	for i: int in range(tiers.size() - 1, -1, -1):
		if lp >= int(tiers[i]["min"]):
			return i
	return 0


static func _apply_tier_bar(bar: ProgressBar, lp: int) -> void:
	var tiers: Array[Dictionary] = _get_rank_tiers()
	var idx: int = _tier_index_for_lp(lp)
	var td: Dictionary = tiers[idx]
	var lo: float = float(td["min"])
	var hi: float = float(td["max"])
	bar.min_value = 0.0
	bar.max_value = maxf(1.0, hi - lo)
	bar.value = clampf(float(lp) - lo, 0.0, bar.max_value)


static func _next_tier_text(tier_idx: int) -> String:
	var tiers: Array[Dictionary] = _get_rank_tiers()
	if tier_idx >= tiers.size() - 1:
		return "ĐỈNH CAO"
	var nxt: Dictionary = tiers[tier_idx + 1]
	return "→ %s (%d)" % [str(nxt["name"]), int(nxt["min"])]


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

	var jamb_h: float = y_spring + half_h
	for side_s: float in [-1.0, 1.0]:
		var jamb: MeshInstance3D = MeshInstance3D.new()
		var jm: BoxMesh = BoxMesh.new()
		jm.size = Vector3(0.085, jamb_h, 0.12)
		jamb.mesh = jm
		jamb.position = Vector3(side_s * half_w, -half_h + jamb_h * 0.5, 0.03)
		jamb.material_override = bronze_mat
		root_w.add_child(jamb)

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
	is_win: bool = true,
	is_nightmare: bool = false,
	glow_norm: float = 1.0,
) -> Node3D:
	var inlay_root: Node3D = Node3D.new()
	parent.add_child(inlay_root)

	var obsidian_mat: StandardMaterial3D = StandardMaterial3D.new()
	obsidian_mat.albedo_color = Color("#151122") if is_win else Color("#0F172A")
	obsidian_mat.metallic = 0.36
	obsidian_mat.roughness = 0.17

	var gold_inlay_mat: StandardMaterial3D = StandardMaterial3D.new()
	gold_inlay_mat.albedo_color = Color("#D4AF37") if is_win else Color("#475569").lightened(0.18)
	gold_inlay_mat.metallic = 0.86 if is_win else 0.72
	gold_inlay_mat.roughness = 0.24 if is_win else 0.32

	var crest_col: Color = Color("#C084FC") if is_nightmare else (Color("#FACC15") if is_win else Color("#60A5FA"))
	var arcane_ring_mat: StandardMaterial3D = StandardMaterial3D.new()
	arcane_ring_mat.albedo_color = crest_col
	arcane_ring_mat.metallic = 0.45
	arcane_ring_mat.roughness = 0.25
	arcane_ring_mat.emission_enabled = true
	arcane_ring_mat.emission = Color("#F59E0B") if (is_win and not is_nightmare) else crest_col
	arcane_ring_mat.emission_energy_multiplier = (1.20 if is_win else 0.85) * glow_norm

	var velvet_mat: StandardMaterial3D = StandardMaterial3D.new()
	velvet_mat.albedo_color = carpet_col
	velvet_mat.metallic = 0.04
	velvet_mat.roughness = 0.92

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

	var outer_ring: MeshInstance3D = MeshInstance3D.new()
	var orm: TorusMesh = TorusMesh.new()
	orm.inner_radius = astrolabe_r - 0.16
	orm.outer_radius = astrolabe_r - 0.07
	outer_ring.mesh = orm
	outer_ring.scale = Vector3(1.0, 0.22, 1.0)
	outer_ring.position = Vector3(ped_center.x, 0.032, ped_center.z)
	outer_ring.material_override = gold_inlay_mat
	inlay_root.add_child(outer_ring)

	var arc_r: float = lerpf(ped_bot_r, astrolabe_r, 0.54)
	var arcane_ring: MeshInstance3D = MeshInstance3D.new()
	var arm: TorusMesh = TorusMesh.new()
	arm.inner_radius = arc_r - 0.04
	arm.outer_radius = arc_r + 0.04
	arcane_ring.mesh = arm
	arcane_ring.scale = Vector3(1.0, 0.22, 1.0)
	arcane_ring.position = Vector3(ped_center.x, 0.033, ped_center.z)
	arcane_ring.material_override = arcane_ring_mat
	inlay_root.add_child(arcane_ring)

	var ped_collar: MeshInstance3D = MeshInstance3D.new()
	var pcm: TorusMesh = TorusMesh.new()
	pcm.inner_radius = ped_bot_r - 0.02
	pcm.outer_radius = ped_bot_r + 0.10
	ped_collar.mesh = pcm
	ped_collar.scale = Vector3(1.0, 0.26, 1.0)
	ped_collar.position = Vector3(ped_center.x, 0.045, ped_center.z)
	ped_collar.material_override = gold_inlay_mat
	inlay_root.add_child(ped_collar)

	var spoke_len: float = maxf(0.30, (astrolabe_r - 0.11) - (ped_bot_r + 0.02))
	var spoke_mid_r: float = (ped_bot_r + 0.02) + spoke_len * 0.5
	for sp_i: int in range(8):
		var ang: float = float(sp_i) * PI * 0.25
		var spoke: MeshInstance3D = MeshInstance3D.new()
		var sbm: BoxMesh = BoxMesh.new()
		sbm.size = Vector3(0.095 if sp_i % 2 == 0 else 0.065, 0.020, spoke_len)
		spoke.mesh = sbm
		spoke.position = Vector3(ped_center.x + sin(ang) * spoke_mid_r, 0.031, ped_center.z + cos(ang) * spoke_mid_r)
		spoke.rotation.y = ang
		spoke.material_override = gold_inlay_mat
		inlay_root.add_child(spoke)

		var node_local_x: float = sin(ang) * arc_r
		if absf(node_local_x) >= carpet_w * 0.56:
			var node_mi: MeshInstance3D = MeshInstance3D.new()
			var nbm: BoxMesh = BoxMesh.new()
			nbm.size = Vector3(0.12, 0.024, 0.12)
			node_mi.mesh = nbm
			node_mi.position = Vector3(ped_center.x + node_local_x, 0.035, ped_center.z + cos(ang) * arc_r)
			node_mi.rotation.y = ang + PI * 0.25
			node_mi.material_override = gold_inlay_mat
			inlay_root.add_child(node_mi)

	var border_w: float = 0.11
	var body_w: float = maxf(0.5, carpet_w - border_w * 2.0)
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
		psm.size = Vector3(0.028, 0.018, carpet_len)
		pinstripe.mesh = psm
		pinstripe.position = Vector3(ped_center.x + side_s * (body_w * 0.5 - 0.11), 0.056, carpet_z)
		pinstripe.material_override = gold_inlay_mat
		inlay_root.add_child(pinstripe)

	var front_fringe: MeshInstance3D = MeshInstance3D.new()
	var ffm: BoxMesh = BoxMesh.new()
	ffm.size = Vector3(carpet_w, 0.018, 0.09)
	front_fringe.mesh = ffm
	front_fringe.position = Vector3(ped_center.x, 0.056, carpet_z + carpet_len * 0.5)
	front_fringe.material_override = gold_inlay_mat
	inlay_root.add_child(front_fringe)

	return inlay_root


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

	var scotia: MeshInstance3D = MeshInstance3D.new()
	var sc_m: TorusMesh = TorusMesh.new()
	sc_m.inner_radius = r * 0.92
	sc_m.outer_radius = r * 1.16
	scotia.mesh = sc_m
	scotia.scale = Vector3(1.0, 0.42, 1.0)
	scotia.position = Vector3(0.0, 0.60, 0.0)
	scotia.material_override = bronze_mat
	col_root.add_child(scotia)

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

	var mid_collar: MeshInstance3D = MeshInstance3D.new()
	var mc_m: TorusMesh = TorusMesh.new()
	mc_m.inner_radius = r * 0.92
	mc_m.outer_radius = r * 1.12
	mid_collar.mesh = mc_m
	mid_collar.scale = Vector3(1.0, 0.36, 1.0)
	mid_collar.position = Vector3(0.0, shaft_mid_y, 0.0)
	mid_collar.material_override = bronze_mat
	col_root.add_child(mid_collar)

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
	miter_pin_mesh.top_radius = 0.098
	miter_pin_mesh.bottom_radius = 0.098
	miter_pin_mesh.height = 0.38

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

			var vous_pos: Vector2 = mid + outward_n * 0.068
			var voussoir: MeshInstance3D = MeshInstance3D.new()
			var vm: BoxMesh = BoxMesh.new()
			vm.size = Vector3(seg_len * 1.26, 0.196, 0.38)
			voussoir.mesh = vm
			voussoir.position = Vector3(vous_pos.x, vous_pos.y, z_arch)
			voussoir.rotation.z = ang_z
			voussoir.material_override = stone_mat
			arch_root.add_child(voussoir)

			if s_i < segs - 1:
				var joint_pos: Vector2 = p1 + outward_n * 0.068
				var miter_pin: MeshInstance3D = MeshInstance3D.new()
				miter_pin.mesh = miter_pin_mesh
				miter_pin.rotation_degrees = Vector3(90.0, 0.0, 0.0)
				miter_pin.position = Vector3(joint_pos.x, joint_pos.y, z_arch)
				miter_pin.material_override = stone_mat
				arch_root.add_child(miter_pin)

			var soffit_pos: Vector2 = mid - inward_n * 0.042
			soffit_pos.y = maxf(y_spring + 0.01, soffit_pos.y)
			var soffit: MeshInstance3D = MeshInstance3D.new()
			var sm: BoxMesh = BoxMesh.new()
			sm.size = Vector3(seg_len * 1.24, 0.062, 0.42)
			soffit.mesh = sm
			soffit.position = Vector3(soffit_pos.x, soffit_pos.y, z_arch)
			soffit.rotation.z = ang_z
			soffit.material_override = bronze_mat
			arch_root.add_child(soffit)

	var apex_y: float = y_spring + arch_rise + 0.05
	var keystone: MeshInstance3D = MeshInstance3D.new()
	var km: BoxMesh = BoxMesh.new()
	km.size = Vector3(0.26, 0.26, 0.46)
	keystone.mesh = km
	keystone.position = Vector3(x_mid, apex_y, z_arch)
	keystone.material_override = stone_mat
	arch_root.add_child(keystone)

	var boss_ring: MeshInstance3D = MeshInstance3D.new()
	var brm: CylinderMesh = CylinderMesh.new()
	brm.radial_segments = 8
	brm.top_radius = 0.12
	brm.bottom_radius = 0.145
	brm.height = 0.50
	boss_ring.mesh = brm
	boss_ring.rotation_degrees = Vector3(90.0, 0.0, 22.5)
	boss_ring.position = Vector3(x_mid, apex_y, z_arch)
	boss_ring.material_override = bronze_mat
	arch_root.add_child(boss_ring)

	var boss_gem: MeshInstance3D = MeshInstance3D.new()
	var bgm: SphereMesh = SphereMesh.new()
	bgm.radius = 0.072
	bgm.height = 0.144
	boss_gem.mesh = bgm
	boss_gem.position = Vector3(x_mid, apex_y, z_arch + 0.25)
	boss_gem.material_override = bronze_mat
	arch_root.add_child(boss_gem)

	return arch_root
