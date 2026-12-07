class_name ArenaBuilder
extends Node3D
## Builds the Castle Crush / UI-baseline 3D Stone Bridge Battlefield:
## 3 stone brick lanes, 4 raised bronze-and-lava divider rails, carved stone deploy arrows,
## volcanic chasm backdrop, fortified castle gate bastions with glowing braziers, and structures.

const STONE_DIFF := "res://assets/textures/arena/arena-stone-diffuse.webp"
const STONE_NORM := "res://assets/textures/arena/arena-stone-normal.webp"
const STONE_ROUGH := "res://assets/textures/arena/arena-stone-roughness.webp"
const WALL_DIFF := "res://assets/textures/arena/arena-wall-diffuse.webp"
const BANNER_BLUE := "res://assets/textures/arena/arena-banner-blue.webp"
const BANNER_RED := "res://assets/textures/arena/arena-banner-red.webp"
const SH_ABYSS_LAVA := "res://assets/shaders/env/abyss_lava.gdshader"
const SH_BASALT_CLIFF := "res://assets/shaders/env/basalt_cliff.gdshader"
const SH_CRYSTAL_SHARD := "res://assets/shaders/env/crystal_shard.gdshader"
const SH_LANE_CONDUIT := "res://assets/shaders/env/lane_conduit.gdshader"
const SH_TORCH_FLAME := "res://assets/shaders/env/torch_flame.gdshader"

var tower_views: Dictionary = {}
var core_views: Dictionary = {}

var _deploy_overlays: Array[MeshInstance3D] = []
var _deploy_mats: Array[StandardMaterial3D] = []
var _lane_highlights: Array[MeshInstance3D] = []
var _spell_ring: MeshInstance3D
var _spell_disc: MeshInstance3D
var _spell_ring_mat: StandardMaterial3D
var _spell_disc_mat: StandardMaterial3D
var _spell_target_rings: Array[MeshInstance3D] = []
var _spell_target_mats: Array[StandardMaterial3D] = []
var _spell_preview_labels: Array[Label3D] = []

var _holo_root: Node3D = null
var _holo_model: HeroModel = null
var _holo_hero_id: String = ""
var _holo_mat: StandardMaterial3D = null
var _holo_range_ring: MeshInstance3D = null
var _holo_range_disc: MeshInstance3D = null
var _holo_range_mat: StandardMaterial3D = null
var _holo_disc_mat: StandardMaterial3D = null
var _holo_label: Label3D = null
var _merge_beam: MeshInstance3D = null
var _merge_ring: MeshInstance3D = null


func build(board: Dictionary, vfx: VfxPool) -> void:
	for ch: Node in get_children():
		ch.queue_free()
	tower_views.clear()
	core_views.clear()
	_deploy_overlays.clear()
	_deploy_mats.clear()
	_lane_highlights.clear()
	_spell_target_rings.clear()
	_spell_target_mats.clear()
	_spell_preview_labels.clear()
	_holo_root = null
	_holo_model = null
	_holo_hero_id = ""

	_build_chasm_and_bridge_deck(board)
	_build_lanes_and_ember_rails(board)
	_build_deploy_stone_arrows()
	_build_castle_bastions_and_braziers(board)
	_build_banners()
	_build_overlays(board)
	_build_structures(board, vfx)


static func _env_cfg() -> Dictionary:
	if GameData == null:
		return {}
	var pres: Dictionary = GameData.content.get("presentation", {}) as Dictionary
	return pres.get("environment", {}) as Dictionary


static func make_torch_flame_node(
	flame_color: Color = Color("#FB923C"),
	scale_factor: float = 1.0,
	with_embers: bool = true,
	ember_count: int = 4,
) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "TorchFlame"

	var sh: Shader = load(SH_TORCH_FLAME) as Shader if ResourceLoader.exists(SH_TORCH_FLAME) else null
	var mat: Material = null
	if sh != null:
		var sm: ShaderMaterial = ShaderMaterial.new()
		sm.shader = sh
		sm.set_shader_parameter("flame_color", Color(flame_color.r, flame_color.g, flame_color.b, 1.0))
		sm.set_shader_parameter("time_offset", randf_range(0.0, 6.283))
		sm.set_shader_parameter("intensity", 1.95)
		mat = sm
	else:
		var fallback: StandardMaterial3D = StandardMaterial3D.new()
		fallback.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fallback.albedo_color = flame_color
		fallback.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fallback.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		fallback.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat = fallback

	var qm: QuadMesh = QuadMesh.new()
	qm.size = Vector2(0.95 * scale_factor, 1.38 * scale_factor)
	for qi: int in range(2):
		var quad: MeshInstance3D = MeshInstance3D.new()
		quad.mesh = qm
		quad.position = Vector3(0.0, 0.56 * scale_factor, 0.0)
		quad.rotation_degrees.y = 45.0 + float(qi) * 90.0
		quad.material_override = mat
		root.add_child(quad)

	if with_embers and ember_count > 0:
		var cp: CPUParticles3D = CPUParticles3D.new()
		cp.amount = maxi(1, ember_count)
		cp.lifetime = 0.78
		cp.one_shot = false
		cp.explosiveness = 0.15
		cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		cp.emission_sphere_radius = 0.24 * scale_factor
		cp.direction = Vector3(0.0, 1.0, 0.0)
		cp.spread = 22.0
		cp.initial_velocity_min = 0.9 * scale_factor
		cp.initial_velocity_max = 1.7 * scale_factor
		cp.gravity = Vector3(0.0, 1.1 * scale_factor, 0.0)
		var em_mesh: SphereMesh = SphereMesh.new()
		em_mesh.radius = 0.045 * scale_factor
		em_mesh.height = 0.09 * scale_factor
		var em_mat: StandardMaterial3D = StandardMaterial3D.new()
		em_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		em_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		em_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		em_mat.albedo_color = Color("#FEF08A")
		em_mesh.material = em_mat
		cp.mesh = em_mesh
		cp.position = Vector3(0.0, 0.35 * scale_factor, 0.0)
		cp.emitting = true
		root.add_child(cp)
	return root


func _build_chasm_and_bridge_deck(_board: Dictionary) -> void:
	var env: Dictionary = _env_cfg()
	var abyss_base: Color = Color(str(env.get("abyssBaseColor", "#140D14")))
	var abyss_flow: Color = Color(str(env.get("abyssFlowColor", "#EA580C")))
	var abyss_emis: float = float(env.get("abyssEmission", 1.25))
	var cliff_tint: Color = Color(str(env.get("cliffTint", "#4A3835")))
	var cliff_basalt: Color = Color(str(env.get("cliffBasaltColor", "#1C1721")))
	var cliff_ember: float = float(env.get("cliffEmberGlow", 1.15))
	var bridge_tint: Color = Color(str(env.get("bridgeStoneTint", "#C4AC9A")))
	var crys_ally: Color = Color(str(env.get("crystalAllyColor", "#38BDF8")))
	var crys_enemy: Color = Color(str(env.get("crystalEnemyColor", "#FB7185")))
	var bronze_col: Color = Color(str(env.get("railBronzeColor", "#9A6B3B")))
	var batt_enabled: bool = bool(env.get("battlementsEnabled", true))

	# Volcanic canyon abyss around the 3-lane castle bridge with animated FBM magma/aether shader
	var abyss: MeshInstance3D = MeshInstance3D.new()
	abyss.name = "VolcanicAbyss"
	var apm: PlaneMesh = PlaneMesh.new()
	apm.size = Vector2(56.0, 38.0)
	abyss.mesh = apm
	abyss.position = Vector3(0.0, -0.55, 0.0)
	var abyss_sh: Shader = load(SH_ABYSS_LAVA) as Shader if ResourceLoader.exists(SH_ABYSS_LAVA) else null
	if abyss_sh != null:
		var amat_sh: ShaderMaterial = ShaderMaterial.new()
		amat_sh.shader = abyss_sh
		amat_sh.set_shader_parameter("base_color", abyss_base)
		amat_sh.set_shader_parameter("flow_color", abyss_flow)
		amat_sh.set_shader_parameter("emission_strength", abyss_emis)
		abyss.material_override = amat_sh
	else:
		var amat: StandardMaterial3D = StandardMaterial3D.new()
		amat.albedo_color = abyss_base
		amat.emission_enabled = true
		amat.emission = abyss_flow
		amat.emission_energy_multiplier = 0.55 * abyss_emis
		amat.roughness = 0.95
		abyss.material_override = amat
	add_child(abyss)

	# Organic multi-column Hexagonal Basalt Outcrops behind top edge & along foreground chasm
	var basalt_mat: Material = _basalt_mat(cliff_basalt, abyss_flow, cliff_ember)
	var back_xs: Array[float] = [-14.0, -7.5, 0.0, 7.5, 14.0]
	for idx_b: int in range(back_xs.size()):
		_build_basalt_outcrop(Vector3(back_xs[idx_b], -0.45, -9.6), 1.0, idx_b * 17 + 3, basalt_mat)
	var fg_xs: Array[float] = [-15.2, -10.8, 11.2, 15.4]
	for idx_f: int in range(fg_xs.size()):
		_build_basalt_outcrop(Vector3(fg_xs[idx_f], -0.55, 8.75), 0.78, idx_f * 23 + 11, basalt_mat)

	# 4 carved stone support arches/pillars descending from front bridge edge into the chasm
	var pier_mat: StandardMaterial3D = _wall_pbr_mat(cliff_tint.lightened(0.12), Vector3(1.5, 2.2, 1.0))
	var pier_bm: BoxMesh = BoxMesh.new()
	pier_bm.size = Vector3(1.55, 3.2, 1.45)
	var cap_bm: BoxMesh = BoxMesh.new()
	cap_bm.size = Vector3(2.45, 0.55, 1.65)
	for px: float in [-9.5, -3.2, 3.2, 9.5]:
		var pier: MeshInstance3D = MeshInstance3D.new()
		pier.mesh = pier_bm
		pier.position = Vector3(px, -1.75, 6.95)
		pier.material_override = pier_mat
		add_child(pier)
		var cap: MeshInstance3D = MeshInstance3D.new()
		cap.mesh = cap_bm
		cap.position = Vector3(px, -0.32, 6.95)
		cap.material_override = pier_mat
		add_child(cap)

	# 8 faceted Fresnel Aether crystal clusters seated on hexagonal basalt bases along chasm edges
	var ally_cmat: Material = _crystal_mat(crys_ally)
	var enemy_cmat: Material = _crystal_mat(crys_enemy)
	var base_hex_m: CylinderMesh = CylinderMesh.new()
	base_hex_m.radial_segments = 6
	base_hex_m.top_radius = 0.62
	base_hex_m.bottom_radius = 0.86
	base_hex_m.height = 0.55
	var crystal_spots: Array[Dictionary] = [
		{ "x": -12.4, "z": -8.25, "side": 0 },
		{ "x": -5.8, "z": -8.40, "side": 0 },
		{ "x": 5.8, "z": -8.40, "side": 1 },
		{ "x": 12.4, "z": -8.25, "side": 1 },
		{ "x": -12.2, "z": 8.15, "side": 0 },
		{ "x": -5.6, "z": 8.05, "side": 0 },
		{ "x": 5.6, "z": 8.05, "side": 1 },
		{ "x": 12.2, "z": 8.15, "side": 1 },
	]
	for spot: Dictionary in crystal_spots:
		var sx: float = float(spot["x"])
		var sz: float = float(spot["z"])
		var cmat: Material = ally_cmat if int(spot["side"]) == 0 else enemy_cmat
		var rock_base: MeshInstance3D = MeshInstance3D.new()
		rock_base.mesh = base_hex_m
		rock_base.position = Vector3(sx, -0.18, sz)
		rock_base.material_override = basalt_mat
		add_child(rock_base)
		for ci: int in range(3):
			var shard: MeshInstance3D = MeshInstance3D.new()
			var pm_c: PrismMesh = PrismMesh.new()
			var sc_h: float = 1.48 if ci == 0 else (1.08 if ci == 1 else 0.80)
			pm_c.size = Vector3(0.48, sc_h, 0.42)
			shard.mesh = pm_c
			shard.position = Vector3(sx + float(ci - 1) * 0.34, 0.25 + sc_h * 0.25, sz + (0.18 if ci == 1 else -0.10))
			shard.rotation_degrees = Vector3((12.0 if sz < 0.0 else -12.0) + float(ci) * 6.0, float(ci) * 35.0, float(ci - 1) * 18.0)
			shard.material_override = cmat
			add_child(shard)

	# Main Stone Bridge Deck
	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	floor_mesh.name = "StoneBridgeDeck"
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(33.0, 14.4)
	floor_mesh.mesh = pm
	floor_mesh.material_override = _stone_mat(bridge_tint, Vector3(9.5, 4.2, 1.0))
	add_child(floor_mesh)

	# Crenellated stone battlements along top and bottom bridge parapet walls
	if batt_enabled:
		var merlon_mat: StandardMaterial3D = _wall_pbr_mat(cliff_tint.lightened(0.22), Vector3(1.0, 1.0, 1.0))
		var trim_mat: StandardMaterial3D = StandardMaterial3D.new()
		trim_mat.albedo_color = bronze_col
		trim_mat.metallic = 0.55
		trim_mat.roughness = 0.42
		var merlon_bm: BoxMesh = BoxMesh.new()
		merlon_bm.size = Vector3(1.15, 0.44, 0.46)
		var trim_bm: BoxMesh = BoxMesh.new()
		trim_bm.size = Vector3(1.24, 0.09, 0.52)
		for bz_par: float in [-7.05, 7.05]:
			for bx_par: float in [-13.6, -10.2, -6.8, -3.4, 0.0, 3.4, 6.8, 10.2, 13.6]:
				var merlon: MeshInstance3D = MeshInstance3D.new()
				merlon.mesh = merlon_bm
				merlon.position = Vector3(bx_par, 0.44, bz_par)
				merlon.material_override = merlon_mat
				add_child(merlon)
				var mcap: MeshInstance3D = MeshInstance3D.new()
				mcap.mesh = trim_bm
				mcap.position = Vector3(bx_par, 0.69, bz_par)
				mcap.material_override = trim_mat
				add_child(mcap)


func _build_lanes_and_ember_rails(board: Dictionary) -> void:
	var env: Dictionary = _env_cfg()
	var lane_tint: Color = Color(str(env.get("laneStripTint", "#D4BEA8")))
	var bronze_col: Color = Color(str(env.get("railBronzeColor", "#9A6B3B")))
	var rune_col: Color = Color(str(env.get("railRuneColor", "#38BDF8")))
	var rune_spd: float = float(env.get("railRuneSpeed", 1.2))
	var rune_int: float = float(env.get("railRuneIntensity", 1.65))

	var half_w: float = float(board.get("halfWidth", 1.55))
	var lane_mat: StandardMaterial3D = _stone_mat(lane_tint, Vector3(8.5, 1.05, 1.0))
	lane_mat.roughness = 0.76
	for i: int in range(LaneSpace.LANES.size()):
		var lane_z: float = LaneSpace.LANES[i]
		var strip: MeshInstance3D = MeshInstance3D.new()
		strip.name = "LaneStrip_%d" % i
		var pm: PlaneMesh = PlaneMesh.new()
		pm.size = Vector2(28.5, 2.0 * half_w)
		strip.mesh = pm
		strip.position = Vector3(0.0, 0.015, lane_z)
		strip.material_override = lane_mat
		add_child(strip)

	# 4 Raised Bronze-and-Glowing-Rune Divider Rails + periodic bronze rivet studs
	var bronze_mat: StandardMaterial3D = StandardMaterial3D.new()
	bronze_mat.albedo_color = bronze_col
	bronze_mat.metallic = 0.55
	bronze_mat.roughness = 0.44

	var conduit_mat: Material = null
	var conduit_sh: Shader = load(SH_LANE_CONDUIT) as Shader if ResourceLoader.exists(SH_LANE_CONDUIT) else null
	if conduit_sh != null:
		var csm: ShaderMaterial = ShaderMaterial.new()
		csm.shader = conduit_sh
		csm.set_shader_parameter("bronze_color", bronze_col)
		csm.set_shader_parameter("rune_color", rune_col)
		csm.set_shader_parameter("rune_speed", rune_spd)
		csm.set_shader_parameter("rune_intensity", rune_int)
		conduit_mat = csm
	else:
		var ember_mat: StandardMaterial3D = StandardMaterial3D.new()
		ember_mat.albedo_color = rune_col
		ember_mat.emission_enabled = true
		ember_mat.emission = rune_col
		ember_mat.emission_energy_multiplier = 2.0
		conduit_mat = ember_mat

	var stud_mesh: CylinderMesh = CylinderMesh.new()
	stud_mesh.top_radius = 0.14
	stud_mesh.bottom_radius = 0.17
	stud_mesh.height = 0.10
	stud_mesh.radial_segments = 6

	var rail_zs: Array[float] = [-6.85, -2.4, 2.4, 6.85]
	for rz: float in rail_zs:
		var curb: MeshInstance3D = MeshInstance3D.new()
		var cbm: BoxMesh = BoxMesh.new()
		cbm.size = Vector3(29.6, 0.28, 0.42)
		curb.mesh = cbm
		curb.position = Vector3(0.0, 0.14, rz)
		curb.material_override = bronze_mat
		add_child(curb)

		var seam: MeshInstance3D = MeshInstance3D.new()
		var sbm: BoxMesh = BoxMesh.new()
		sbm.size = Vector3(29.2, 0.08, 0.14)
		seam.mesh = sbm
		seam.position = Vector3(0.0, 0.29, rz)
		seam.material_override = conduit_mat
		add_child(seam)

		for sx: float in [-12.0, -7.2, -2.4, 2.4, 7.2, 12.0]:
			var stud: MeshInstance3D = MeshInstance3D.new()
			stud.mesh = stud_mesh
			stud.position = Vector3(sx, 0.31, rz)
			stud.material_override = bronze_mat
			add_child(stud)

	# Subtle glowing Aether center line across the 3 lanes (x = 0)
	var center_line: MeshInstance3D = MeshInstance3D.new()
	var clm: BoxMesh = BoxMesh.new()
	clm.size = Vector3(0.18, 0.03, 13.6)
	center_line.mesh = clm
	center_line.position = Vector3(0.0, 0.025, 0.0)
	var cl_mat: StandardMaterial3D = StandardMaterial3D.new()
	cl_mat.albedo_color = Color(1.0, 0.72, 0.35, 0.35)
	cl_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cl_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	center_line.material_override = cl_mat
	add_child(center_line)


func _build_deploy_stone_arrows() -> void:
	# Carved Stone Directional Deploy Arrows ("⇨") at left entrance of each lane!
	var arrow_mat: StandardMaterial3D = StandardMaterial3D.new()
	arrow_mat.albedo_color = Color(0.76, 0.85, 0.92, 0.46)
	arrow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	arrow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for lz: float in LaneSpace.LANES:
		var holder: Node3D = Node3D.new()
		holder.position = Vector3(-11.4, 0.03, lz)
		add_child(holder)

		var ring: MeshInstance3D = MeshInstance3D.new()
		var tm: TorusMesh = TorusMesh.new()
		tm.inner_radius = 0.85
		tm.outer_radius = 1.02
		ring.mesh = tm
		ring.scale = Vector3(1.0, 0.15, 1.0)
		ring.material_override = arrow_mat
		holder.add_child(ring)

		var shaft: MeshInstance3D = MeshInstance3D.new()
		var sbm: BoxMesh = BoxMesh.new()
		sbm.size = Vector3(0.95, 0.02, 0.36)
		shaft.mesh = sbm
		shaft.position = Vector3(-0.2, 0.01, 0.0)
		shaft.material_override = arrow_mat
		holder.add_child(shaft)

		var tip: MeshInstance3D = MeshInstance3D.new()
		var pm: PrismMesh = PrismMesh.new()
		pm.size = Vector3(0.85, 0.65, 0.03)
		tip.mesh = pm
		tip.rotation_degrees = Vector3(90.0, 0.0, -90.0)
		tip.position = Vector3(0.45, 0.01, 0.0)
		tip.material_override = arrow_mat
		holder.add_child(tip)


func _build_castle_bastions_and_braziers(_board: Dictionary) -> void:
	var env: Dictionary = _env_cfg()
	var torch_col: Color = Color(str(env.get("torchFlameColor", "#FB923C")))
	var torch_energy: float = float(env.get("torchLightEnergy", 2.2))
	var ember_cnt: int = int(env.get("torchEmberCount", 5))
	var low_q: bool = Session != null and str(Session.get_settings().get("quality", "high")) == "low"

	var wall_mat: StandardMaterial3D = StandardMaterial3D.new()
	if ResourceLoader.exists(WALL_DIFF):
		wall_mat.albedo_texture = load(WALL_DIFF) as Texture2D
	wall_mat.albedo_color = Color("#574842")
	wall_mat.roughness = 0.85

	for side_dir: float in [-1.0, 1.0]:
		var wall: MeshInstance3D = MeshInstance3D.new()
		var wbm: BoxMesh = BoxMesh.new()
		wbm.size = Vector3(2.2, 2.8, 15.2)
		wall.mesh = wbm
		wall.position = Vector3(side_dir * 15.6, 1.1, 0.0)
		wall.material_override = wall_mat
		add_child(wall)

		# Crenellated Castle Gate Pillars & Animated Blazing Braziers along lane entrances
		for bz: float in [-6.85, -2.4, 2.4, 6.85]:
			var bowl: MeshInstance3D = MeshInstance3D.new()
			var cm: CylinderMesh = CylinderMesh.new()
			cm.top_radius = 0.72
			cm.bottom_radius = 0.46
			cm.height = 1.65
			bowl.mesh = cm
			bowl.position = Vector3(side_dir * 14.55, 1.45, bz)
			bowl.material_override = wall_mat
			add_child(bowl)

			var flame_node: Node3D = make_torch_flame_node(torch_col, 1.0, not low_q, ember_cnt)
			flame_node.position = Vector3(side_dir * 14.55, 2.18, bz)
			add_child(flame_node)

		for lbz: float in [-6.8, 6.8]:
			var torch_light: OmniLight3D = OmniLight3D.new()
			torch_light.position = Vector3(side_dir * 13.6, 3.4, lbz)
			torch_light.light_color = torch_col
			torch_light.light_energy = torch_energy
			torch_light.omni_range = 9.5
			add_child(torch_light)


func _build_banners() -> void:
	var infos: Array[Dictionary] = [
		{ "x": -16.2, "tex": BANNER_BLUE, "tint": Color("#2563EB"), "rot": PI * 0.5 },
		{ "x": 16.2, "tex": BANNER_RED, "tint": Color("#DC2626"), "rot": -PI * 0.5 },
	]
	for idx: int in range(infos.size()):
		var info: Dictionary = infos[idx]
		var banner: MeshInstance3D = MeshInstance3D.new()
		banner.name = "Banner_%d" % idx
		var qm: QuadMesh = QuadMesh.new()
		qm.size = Vector2(3.6, 5.2)
		banner.mesh = qm
		banner.position = Vector3(float(info["x"]), 2.8, 0.0)
		banner.rotation.y = float(info["rot"])
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		var tex_p: String = str(info["tex"])
		if ResourceLoader.exists(tex_p):
			mat.albedo_texture = load(tex_p) as Texture2D
		else:
			mat.albedo_color = info["tint"] as Color
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = 0.6
		banner.material_override = mat
		add_child(banner)


func _build_overlays(board: Dictionary) -> void:
	var spawn_min: float = float(board.get("spawnMin", 5.8))
	var spawn_max: float = float(board.get("spawnMax", 13.5))
	var half_w: float = float(board.get("halfWidth", 1.55))
	var zone_w: float = spawn_max - spawn_min
	var center_x: float = -(spawn_min + spawn_max) * 0.5

	for i: int in range(LaneSpace.LANES.size()):
		var lz: float = LaneSpace.LANES[i]
		var ov: MeshInstance3D = MeshInstance3D.new()
		ov.name = "DeployZone_%d" % i
		var pm: PlaneMesh = PlaneMesh.new()
		pm.size = Vector2(zone_w, half_w * 1.9)
		ov.mesh = pm
		ov.position = Vector3(center_x, 0.04, lz)
		ov.visible = false
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.22, 0.74, 0.97, 0.28)
		ov.material_override = mat
		add_child(ov)
		_deploy_overlays.append(ov)
		_deploy_mats.append(mat)

		var lh: MeshInstance3D = MeshInstance3D.new()
		lh.name = "LaneHighlight_%d" % i
		var lpm: PlaneMesh = PlaneMesh.new()
		lpm.size = Vector2(28.0, half_w * 2.0)
		lh.mesh = lpm
		lh.position = Vector3(0.0, 0.035, lz)
		lh.visible = false
		var lmat: StandardMaterial3D = StandardMaterial3D.new()
		lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		lmat.albedo_color = Color(0.98, 0.80, 0.08, 0.22)
		lh.material_override = lmat
		add_child(lh)
		_lane_highlights.append(lh)

	_spell_ring = MeshInstance3D.new()
	_spell_ring.name = "SpellPreviewRing"
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = 0.88
	tm.outer_radius = 1.0
	_spell_ring.mesh = tm
	_spell_ring.visible = false
	_spell_ring_mat = StandardMaterial3D.new()
	_spell_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spell_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_spell_ring.material_override = _spell_ring_mat
	add_child(_spell_ring)

	_spell_disc = MeshInstance3D.new()
	_spell_disc.name = "SpellPreviewDisc"
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.03
	_spell_disc.mesh = cm
	_spell_disc.visible = false
	_spell_disc_mat = StandardMaterial3D.new()
	_spell_disc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spell_disc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_spell_disc.material_override = _spell_disc_mat
	add_child(_spell_disc)

	var bold_font: Font = ThemeFactory.font_bold()
	for ti: int in range(16):
		var tr_mi: MeshInstance3D = MeshInstance3D.new()
		tr_mi.name = "SpellTargetRing_%d" % ti
		var ttm: TorusMesh = TorusMesh.new()
		ttm.inner_radius = 0.78
		ttm.outer_radius = 0.96
		tr_mi.mesh = ttm
		tr_mi.scale = Vector3(1.0, 0.25, 1.0)
		tr_mi.visible = false
		var tmat: StandardMaterial3D = StandardMaterial3D.new()
		tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		tmat.albedo_color = Color(1.0, 0.85, 0.25, 0.9)
		tr_mi.material_override = tmat
		add_child(tr_mi)
		_spell_target_rings.append(tr_mi)
		_spell_target_mats.append(tmat)

		var plbl: Label3D = Label3D.new()
		plbl.name = "SpellPreviewLbl_%d" % ti
		plbl.visible = false
		plbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		plbl.no_depth_test = true
		plbl.render_priority = 48
		plbl.outline_render_priority = 47
		plbl.outline_size = 11
		plbl.outline_modulate = Color("#09070F")
		plbl.font_size = 44
		plbl.pixel_size = 0.0052
		if bold_font != null:
			plbl.font = bold_font
		var pill: MeshInstance3D = MeshInstance3D.new()
		pill.name = "PillBg"
		var pqm: QuadMesh = QuadMesh.new()
		pqm.size = Vector2(1.8, 0.44)
		pill.mesh = pqm
		var pmat: StandardMaterial3D = StandardMaterial3D.new()
		pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		pmat.billboard_keep_scale = true
		pmat.no_depth_test = true
		pmat.render_priority = 46
		pmat.albedo_color = Color(0.035, 0.027, 0.06, 0.88)
		pill.material_override = pmat
		plbl.add_child(pill)
		add_child(plbl)
		_spell_preview_labels.append(plbl)

	_build_holo_preview_nodes()


func _build_holo_preview_nodes() -> void:
	_holo_root = Node3D.new()
	_holo_root.name = "HeroHoloPreview"
	_holo_root.visible = false
	add_child(_holo_root)

	_holo_mat = StandardMaterial3D.new()
	_holo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_holo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_holo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_holo_mat.albedo_color = Color(0.22, 0.78, 1.0, 0.62)

	_holo_range_ring = MeshInstance3D.new()
	var rtm: TorusMesh = TorusMesh.new()
	rtm.inner_radius = 0.93
	rtm.outer_radius = 1.0
	_holo_range_ring.mesh = rtm
	_holo_range_ring.position = Vector3(0.0, 0.06, 0.0)
	_holo_range_mat = StandardMaterial3D.new()
	_holo_range_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_holo_range_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_holo_range_mat.albedo_color = Color(0.25, 0.85, 1.0, 0.88)
	_holo_range_ring.material_override = _holo_range_mat
	_holo_root.add_child(_holo_range_ring)

	_holo_range_disc = MeshInstance3D.new()
	var rcm: CylinderMesh = CylinderMesh.new()
	rcm.top_radius = 1.0
	rcm.bottom_radius = 1.0
	rcm.height = 0.025
	_holo_range_disc.mesh = rcm
	_holo_range_disc.position = Vector3(0.0, 0.045, 0.0)
	_holo_disc_mat = StandardMaterial3D.new()
	_holo_disc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_holo_disc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_holo_disc_mat.albedo_color = Color(0.22, 0.78, 1.0, 0.16)
	_holo_range_disc.material_override = _holo_disc_mat
	_holo_root.add_child(_holo_range_disc)

	_holo_label = Label3D.new()
	_holo_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_holo_label.no_depth_test = true
	_holo_label.fixed_size = true
	_holo_label.pixel_size = 0.00112
	_holo_label.font_size = 21
	_holo_label.outline_size = 7
	_holo_label.outline_modulate = Color("#090612")
	_holo_label.position = Vector3(1.15, 2.35, 0.0)
	_holo_root.add_child(_holo_label)

	var gold_mat: StandardMaterial3D = StandardMaterial3D.new()
	gold_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gold_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gold_mat.albedo_color = Color(1.0, 0.86, 0.22, 0.92)

	_merge_beam = MeshInstance3D.new()
	var bbm: BoxMesh = BoxMesh.new()
	bbm.size = Vector3(1.0, 0.09, 0.16)
	_merge_beam.mesh = bbm
	_merge_beam.visible = false
	_merge_beam.material_override = gold_mat
	add_child(_merge_beam)

	_merge_ring = MeshInstance3D.new()
	var mtm: TorusMesh = TorusMesh.new()
	mtm.inner_radius = 0.88
	mtm.outer_radius = 1.08
	_merge_ring.mesh = mtm
	_merge_ring.scale = Vector3(1.0, 0.28, 1.0)
	_merge_ring.visible = false
	_merge_ring.material_override = gold_mat
	add_child(_merge_ring)


func _build_structures(board: Dictionary, vfx: VfxPool) -> void:
	var tower_x: float = float(board.get("towerX", 9.0))
	var core_x: float = float(board.get("coreX", 14.0))
	var env: Dictionary = _env_cfg()
	var bronze_col: Color = Color(str(env.get("railBronzeColor", "#9A6B3B")))
	var med_glow: float = float(env.get("sanctumMedallionGlow", 1.25))

	for side: int in [0, 1]:
		var x_sign: float = -1.0 if side == 0 else 1.0
		for lane_idx: int in range(LaneSpace.LANES.size()):
			var tpos: Vector3 = Vector3(x_sign * tower_x, 0.0, LaneSpace.LANES[lane_idx])
			_build_sanctum_medallion(tpos, 1.55, side, bronze_col, med_glow)
			var tv: StructureView = StructureView.new()
			var key: String = "%d-%d" % [side, lane_idx]
			tv.name = "Tower_%s" % key
			tv.position = tpos
			add_child(tv)
			tv.setup("tower", side, 4.2, vfx)
			tower_views[key] = tv

		var cpos: Vector3 = Vector3(x_sign * core_x, 0.0, 0.0)
		_build_sanctum_medallion(cpos, 2.15, side, bronze_col, med_glow)
		var cv: StructureView = StructureView.new()
		cv.name = "Core_%d" % side
		cv.position = cpos
		add_child(cv)
		cv.setup("core", side, 5.5, vfx)
		core_views[side] = cv


func _build_sanctum_medallion(pos: Vector3, rad: float, side: int, bronze_col: Color, glow_mult: float) -> void:
	var holder: Node3D = Node3D.new()
	holder.position = Vector3(pos.x, 0.022, pos.z)
	add_child(holder)

	var disc: MeshInstance3D = MeshInstance3D.new()
	var dcm: CylinderMesh = CylinderMesh.new()
	dcm.radial_segments = 16
	dcm.top_radius = rad
	dcm.bottom_radius = rad * 1.06
	dcm.height = 0.045
	disc.mesh = dcm
	var dmat: StandardMaterial3D = StandardMaterial3D.new()
	dmat.albedo_color = Color("#2C242B")
	dmat.roughness = 0.82
	dmat.metallic = 0.2
	disc.material_override = dmat
	holder.add_child(disc)

	var rim: MeshInstance3D = MeshInstance3D.new()
	var rtm: TorusMesh = TorusMesh.new()
	rtm.inner_radius = rad * 0.88
	rtm.outer_radius = rad * 1.01
	rtm.rings = 24
	rtm.ring_segments = 6
	rim.mesh = rtm
	rim.scale = Vector3(1.0, 0.25, 1.0)
	rim.position = Vector3(0.0, 0.024, 0.0)
	var bmat: StandardMaterial3D = StandardMaterial3D.new()
	bmat.albedo_color = bronze_col
	bmat.metallic = 0.62
	bmat.roughness = 0.36
	rim.material_override = bmat
	holder.add_child(rim)

	var rune: MeshInstance3D = MeshInstance3D.new()
	var rnm: TorusMesh = TorusMesh.new()
	rnm.inner_radius = rad * 0.62
	rnm.outer_radius = rad * 0.72
	rnm.rings = 24
	rnm.ring_segments = 6
	rune.mesh = rnm
	rune.scale = Vector3(1.0, 0.20, 1.0)
	rune.position = Vector3(0.0, 0.026, 0.0)
	var team_col: Color = Color("#38BDF8") if side == 0 else Color("#EF4444")
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.albedo_color = team_col
	rmat.emission_enabled = true
	rmat.emission = team_col
	rmat.emission_energy_multiplier = 1.6 * glow_mult
	rune.material_override = rmat
	holder.add_child(rune)


func show_deploy_zones(visible_flag: bool, valid: bool = true) -> void:
	var col: Color = Color(0.22, 0.74, 0.97, 0.28) if valid else Color(0.94, 0.27, 0.27, 0.28)
	for i: int in range(_deploy_overlays.size()):
		_deploy_overlays[i].visible = visible_flag
		_deploy_mats[i].albedo_color = col


func highlight_lane(lane: int) -> void:
	for i: int in range(_lane_highlights.size()):
		_lane_highlights[i].visible = (i == lane)


func show_spell_preview(world_pos: Vector3, radius: float, col: Color, valid: bool, targets: Array = []) -> void:
	hide_hero_preview()
	var tint: Color = col if valid else Color("#EF4444")
	_spell_ring.visible = true
	_spell_ring.position = Vector3(world_pos.x, 0.06, world_pos.z)
	_spell_ring.scale = Vector3(radius, 0.2, radius)
	_spell_ring_mat.albedo_color = Color(tint.r, tint.g, tint.b, 0.92)

	_spell_disc.visible = true
	_spell_disc.position = Vector3(world_pos.x, 0.045, world_pos.z)
	_spell_disc.scale = Vector3(radius, 1.0, radius)
	_spell_disc_mat.albedo_color = Color(tint.r, tint.g, tint.b, 0.26)

	var cam: Camera3D = get_viewport().get_camera_3d() if get_viewport() != null else null
	var placed_labels: Array[Dictionary] = []
	for i: int in range(_spell_target_rings.size()):
		if i < targets.size():
			var td: Dictionary = targets[i] as Dictionary
			var tpos: Vector3 = td.get("pos", Vector3.ZERO) as Vector3
			var friendly: bool = bool(td.get("friendly", false))
			var lethal: bool = bool(td.get("lethal", false))
			var struct_kind: String = str(td.get("structure", ""))
			var t_kind: String = str(td.get("kind", ""))
			var t_amt: int = int(td.get("amount", 0))

			_spell_target_rings[i].visible = true
			_spell_target_rings[i].position = Vector3(tpos.x, 0.12, tpos.z)
			if lethal:
				_spell_target_rings[i].scale = Vector3(1.22, 0.28, 1.22)
				_spell_target_mats[i].albedo_color = Color(0.98, 0.20, 0.24, 0.96)
			elif struct_kind != "":
				_spell_target_rings[i].scale = Vector3(1.38, 0.25, 1.38)
				_spell_target_mats[i].albedo_color = Color(0.98, 0.62, 0.18, 0.94)
			elif friendly:
				_spell_target_rings[i].scale = Vector3(1.0, 0.25, 1.0)
				_spell_target_mats[i].albedo_color = Color(0.28, 0.95, 0.55, 0.92)
			else:
				_spell_target_rings[i].scale = Vector3(1.0, 0.25, 1.0)
				_spell_target_mats[i].albedo_color = Color(1.0, 0.42, 0.22, 0.94)

			if i < _spell_preview_labels.size():
				var plbl: Label3D = _spell_preview_labels[i]
				var txt: String = ""
				var lcol: Color = Color.WHITE
				var y_h: float = 3.25
				if struct_kind == "tower" and t_amt > 0:
					txt = "TRỤ -%d" % t_amt
					lcol = Color("#FB923C")
					y_h = 3.85
				elif struct_kind == "core" and t_amt > 0:
					txt = "LÕI -%d" % t_amt
					lcol = Color("#FB923C")
					y_h = 4.95
				elif t_kind == "damage" and t_amt > 0:
					if lethal:
						txt = "-%d\n☠ HẠ GỤC" % t_amt
						lcol = Color("#FCA5A5")
						y_h = 2.95
					else:
						txt = "-%d" % t_amt
						lcol = Color("#F87171")
						y_h = 2.65
				elif t_kind == "heal" and t_amt > 0:
					txt = "+%d" % t_amt
					lcol = Color("#4ADE80")
					y_h = 2.75
				elif t_kind == "shield" and t_amt > 0:
					txt = "KHIÊN +%d" % t_amt
					lcol = Color("#FDE047")
					y_h = 2.75

				if txt != "":
					var has_nl: bool = txt.contains("\n")
					var cand_pos: Vector3 = Vector3(tpos.x, y_h, tpos.z)
					if cam != null:
						for _step: int in range(6):
							var sp: Vector2 = cam.unproject_position(cand_pos)
							var collides: bool = false
							for prev: Dictionary in placed_labels:
								var ox: float = float(prev.get("sx", 0.0))
								var oy: float = float(prev.get("sy", 0.0))
								var req_dy: float = 38.0 if (has_nl or bool(prev.get("has_nl", false))) else 28.0
								if absf(sp.x - ox) < 118.0 and absf(sp.y - oy) < req_dy:
									collides = true
									break
							if not collides:
								break
							cand_pos.y += 0.45
						var final_sp: Vector2 = cam.unproject_position(cand_pos)
						placed_labels.append({ "sx": final_sp.x, "sy": final_sp.y, "has_nl": has_nl })
					else:
						for _step: int in range(6):
							var collides: bool = false
							for prev_w: Dictionary in placed_labels:
								var pw: Vector3 = prev_w.get("world", Vector3.ZERO) as Vector3
								if absf(cand_pos.x - pw.x) < 3.0 and absf(cand_pos.z - pw.z) < 2.8 and absf(cand_pos.y - pw.y) < 0.95:
									collides = true
									break
							if not collides:
								break
							cand_pos.y += 1.05
						placed_labels.append({ "world": cand_pos, "has_nl": has_nl })

					plbl.visible = true
					plbl.text = txt
					plbl.modulate = lcol
					plbl.position = cand_pos
					var pill_n: MeshInstance3D = plbl.get_node_or_null("PillBg") as MeshInstance3D
					if pill_n != null and pill_n.mesh is QuadMesh:
						var lines: PackedStringArray = txt.split("\n")
						var max_len: int = 0
						for ln: String in lines:
							max_len = maxi(max_len, ln.length())
						var pw: float = clampf(float(max_len) * 0.16 + 0.45, 1.15, 3.2)
						var ph: float = 0.72 if lines.size() >= 2 else 0.42
						(pill_n.mesh as QuadMesh).size = Vector2(pw, ph)
				else:
					plbl.visible = false
		else:
			_spell_target_rings[i].visible = false
			if i < _spell_preview_labels.size():
				_spell_preview_labels[i].visible = false


func hide_spell_preview() -> void:
	if _spell_ring != null:
		_spell_ring.visible = false
	if _spell_disc != null:
		_spell_disc.visible = false
	for r: MeshInstance3D in _spell_target_rings:
		if r != null:
			r.visible = false
	for plbl: Label3D in _spell_preview_labels:
		if plbl != null:
			plbl.visible = false


func show_hero_preview(
	hero_id: String,
	world_pos: Vector3,
	atk_range: float,
	valid: bool,
	has_merge: bool = false,
	merge_pos: Vector3 = Vector3.ZERO,
	merge_star: int = 2,
) -> void:
	if _holo_root == null:
		return
	_holo_root.visible = true
	_holo_root.position = Vector3(world_pos.x, 0.02, world_pos.z)

	if _holo_hero_id != hero_id or _holo_model == null:
		if _holo_model != null and is_instance_valid(_holo_model):
			_holo_model.queue_free()
		_holo_hero_id = hero_id
		_holo_model = HeroModel.new()
		_holo_root.add_child(_holo_model)
		_holo_model.setup(hero_id, 0, maxi(1, merge_star if has_merge else 1))
		_holo_model.play_state("idle")
		_apply_holo_material_recursive(_holo_model)

	var main_col: Color = Color(1.0, 0.85, 0.25, 0.68) if (valid and has_merge) else (Color(0.22, 0.82, 1.0, 0.62) if valid else Color(0.95, 0.25, 0.28, 0.52))
	_holo_mat.albedo_color = main_col

	var r_use: float = maxf(1.25, atk_range)
	_holo_range_ring.scale = Vector3(r_use, 0.18, r_use)
	_holo_range_disc.scale = Vector3(r_use, 1.0, r_use)
	_holo_range_mat.albedo_color = Color(main_col.r, main_col.g, main_col.b, 0.86)
	_holo_disc_mat.albedo_color = Color(main_col.r, main_col.g, main_col.b, 0.13)

	var h_cfg: Dictionary = GameData.get_hero(hero_id) if GameData != null else {}
	var h_name: String = str(h_cfg.get("name", hero_id))
	var role_vi: String = CcIcons.role_combat_title_vi(str(h_cfg.get("role", "vanguard")))
	if valid and has_merge:
		_holo_label.text = "★ HỢP NHẤT %d★ %s!" % [merge_star, h_name.to_upper()]
		_holo_label.modulate = Color("#FEF08A")
	elif valid:
		_holo_label.text = "%s · %s (Tầm %.1fm)" % [h_name, role_vi, atk_range]
		_holo_label.modulate = Color("#BAE6FD")
	else:
		_holo_label.text = "Thả trong vùng sáng phe ta"
		_holo_label.modulate = Color("#FCA5A5")

	if valid and has_merge and _merge_beam != null and _merge_ring != null:
		var p0: Vector3 = Vector3(world_pos.x, 0.32, world_pos.z)
		var p1: Vector3 = Vector3(merge_pos.x, 0.32, merge_pos.z)
		var dist: float = p0.distance_to(p1)
		_merge_ring.visible = true
		_merge_ring.position = Vector3(merge_pos.x, 0.14, merge_pos.z)
		if dist > 0.15:
			_merge_beam.visible = true
			_merge_beam.position = (p0 + p1) * 0.5
			_merge_beam.scale = Vector3(dist, 1.0, 1.0)
			_merge_beam.rotation.y = -atan2(p1.z - p0.z, p1.x - p0.x)
		else:
			_merge_beam.visible = false
	else:
		if _merge_beam != null:
			_merge_beam.visible = false
		if _merge_ring != null:
			_merge_ring.visible = false


func hide_hero_preview() -> void:
	if _holo_root != null:
		_holo_root.visible = false
	if _merge_beam != null:
		_merge_beam.visible = false
	if _merge_ring != null:
		_merge_ring.visible = false


func _apply_holo_material_recursive(n: Node) -> void:
	if n is MeshInstance3D and n.name != "TeamRing":
		(n as MeshInstance3D).material_override = _holo_mat
	for ch: Node in n.get_children():
		_apply_holo_material_recursive(ch)


static func _stone_mat(tint: Color, uv_scale: Vector3) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = tint
	if ResourceLoader.exists(STONE_DIFF):
		mat.albedo_texture = load(STONE_DIFF) as Texture2D
	if ResourceLoader.exists(STONE_ROUGH):
		mat.roughness_texture = load(STONE_ROUGH) as Texture2D
	if ResourceLoader.exists(STONE_NORM):
		mat.normal_enabled = true
		mat.normal_texture = load(STONE_NORM) as Texture2D
	mat.uv1_scale = uv_scale
	return mat


static func _wall_pbr_mat(tint: Color, uv_scale: Vector3) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.88
	if ResourceLoader.exists(WALL_DIFF):
		mat.albedo_texture = load(WALL_DIFF) as Texture2D
	elif ResourceLoader.exists(STONE_DIFF):
		mat.albedo_texture = load(STONE_DIFF) as Texture2D
	if ResourceLoader.exists(STONE_ROUGH):
		mat.roughness_texture = load(STONE_ROUGH) as Texture2D
	if ResourceLoader.exists(STONE_NORM):
		mat.normal_enabled = true
		mat.normal_texture = load(STONE_NORM) as Texture2D
	mat.uv1_scale = uv_scale
	return mat


static func _crystal_mat(col: Color) -> Material:
	var sh: Shader = load(SH_CRYSTAL_SHARD) as Shader if ResourceLoader.exists(SH_CRYSTAL_SHARD) else null
	if sh != null:
		var sm: ShaderMaterial = ShaderMaterial.new()
		sm.shader = sh
		sm.set_shader_parameter("crystal_color", col)
		sm.set_shader_parameter("fresnel_power", 2.2)
		sm.set_shader_parameter("glow_strength", 1.6)
		return sm
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = col.lightened(0.28)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.3
	mat.metallic = 0.22
	mat.roughness = 0.18
	return mat


static func _basalt_mat(basalt_col: Color, magma_col: Color, ember_glow: float) -> Material:
	var sh: Shader = load(SH_BASALT_CLIFF) as Shader if ResourceLoader.exists(SH_BASALT_CLIFF) else null
	if sh != null:
		var sm: ShaderMaterial = ShaderMaterial.new()
		sm.shader = sh
		sm.set_shader_parameter("basalt_color", basalt_col)
		sm.set_shader_parameter("magma_color", magma_col)
		sm.set_shader_parameter("ember_glow", ember_glow)
		return sm
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = basalt_col
	mat.roughness = 0.88
	return mat


func _build_basalt_outcrop(origin: Vector3, scale_f: float, seed_idx: int, mat: Material) -> void:
	var outcrop: Node3D = Node3D.new()
	outcrop.position = origin
	add_child(outcrop)

	var col_specs: Array[Array] = [
		[0.0, 0.0, 1.25, 4.4, 3.0, -4.0],
		[-1.05, 0.45, 0.92, 3.2, -7.0, 6.0],
		[1.10, 0.35, 0.98, 3.5, 6.0, 8.0],
		[-0.55, -0.85, 0.78, 2.5, 8.0, -5.0],
		[0.65, -0.75, 0.72, 2.2, -5.0, -9.0],
	]
	for ci: int in range(col_specs.size()):
		var spec: Array = col_specs[ci]
		var cm: CylinderMesh = CylinderMesh.new()
		cm.radial_segments = 6
		var r_base: float = float(spec[2]) * scale_f
		var h_col: float = (float(spec[3]) + float((seed_idx + ci) % 3) * 0.25) * scale_f
		cm.top_radius = r_base * 0.78
		cm.bottom_radius = r_base * 1.08
		cm.height = h_col
		var col_mi: MeshInstance3D = MeshInstance3D.new()
		col_mi.mesh = cm
		col_mi.position = Vector3(float(spec[0]) * scale_f, h_col * 0.32, float(spec[1]) * scale_f)
		var yaw_off: float = float((seed_idx * 19 + ci * 29) % 60)
		col_mi.rotation_degrees = Vector3(float(spec[4]), yaw_off, float(spec[5]))
		col_mi.material_override = mat
		outcrop.add_child(col_mi)

	var skirt: MeshInstance3D = MeshInstance3D.new()
	var sm: CylinderMesh = CylinderMesh.new()
	sm.radial_segments = 6
	sm.top_radius = 2.15 * scale_f
	sm.bottom_radius = 2.65 * scale_f
	sm.height = 1.1 * scale_f
	skirt.mesh = sm
	skirt.position = Vector3(0.0, -0.35 * scale_f, 0.0)
	skirt.rotation_degrees.y = float(seed_idx % 45)
	skirt.material_override = mat
	outcrop.add_child(skirt)
