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
const SH_ABYSS_MIST := "res://assets/shaders/env/abyss_mist.gdshader"
const SH_BASALT_CLIFF := "res://assets/shaders/env/basalt_cliff.gdshader"
const SH_CRYSTAL_SHARD := "res://assets/shaders/env/crystal_shard.gdshader"
const SH_LANE_CONDUIT := "res://assets/shaders/env/lane_conduit.gdshader"
const SH_TORCH_FLAME := "res://assets/shaders/env/torch_flame.gdshader"
const SH_ARCANE_PORTAL := "res://assets/shaders/env/arcane_portal.gdshader"
const SH_TACTICAL_RETICLE := "res://assets/shaders/vfx/tactical_reticle.gdshader"

var tower_views: Dictionary = {}
var core_views: Dictionary = {}

var _deploy_overlays: Array[MeshInstance3D] = []
var _deploy_mats: Array[Material] = []
var _lane_highlights: Array[MeshInstance3D] = []
var _lane_highlight_mats: Array[Material] = []
var _deploy_last_valid: bool = true
var _preview_spell_id: String = ""
var _preview_dir_sign: float = 0.0

var _abyss_mat: Material = null
var _abyss_mist_mat: Material = null
var _abyss_mist_planes: Array[MeshInstance3D] = []
var _abyss_ember_curtains: Array[CPUParticles3D] = []
var _bastion_pennants: Array[MeshInstance3D] = []
var _torch_base_energy: float = 2.2
var _lava_bounce_base_energy: float = 1.89
var _atmo_phase_t: float = 0.0
var _phase_speed_mult: float = 1.0
var _phase_atmo_tw: Tween = null
var _applied_phase_key: String = ""
var _basalt_shared_mat: Material = null
var _bridge_deck_mat: StandardMaterial3D = null
var _bridge_rib_mat: StandardMaterial3D = null
var _lane_strip_mat: StandardMaterial3D = null
var _rail_bronze_mat: StandardMaterial3D = null
var _rail_conduit_mat: Material = null
var _ally_crystal_mat: Material = null
var _enemy_crystal_mat: Material = null
var _torch_lights: Array[OmniLight3D] = []
var _lava_bounce_lights: Array[OmniLight3D] = []
var _vista_ruins_root: Node3D = null
var _parapet_battlements_root: Node3D = null
var _bastion_crenellations_root: Node3D = null
var _bastion_turrets_root: Node3D = null
var _ally_gate_portal_mat: Material = null
var _enemy_gate_portal_mat: Material = null
var _ally_turret_slit_mat: StandardMaterial3D = null
var _enemy_turret_slit_mat: StandardMaterial3D = null
var _ally_portal_mats: Array[Material] = []
var _enemy_portal_mats: Array[Material] = []
var _ally_portal_core_mat: StandardMaterial3D = null
var _enemy_portal_core_mat: StandardMaterial3D = null
var _center_line_mat: StandardMaterial3D = null
var _clash_seal_reticle_mat: Material = null
var _clash_seal_gem_mat: StandardMaterial3D = null
var _match_phase_id: String = "opening"
var _match_is_overtime: bool = false

var _spell_ring: MeshInstance3D
var _spell_disc: MeshInstance3D
var _spell_ring_mat: StandardMaterial3D
var _spell_disc_mat: Material
var _spell_target_rings: Array[MeshInstance3D] = []
var _spell_target_mats: Array[StandardMaterial3D] = []
var _spell_preview_labels: Array[Label3D] = []

var _holo_root: Node3D = null
var _holo_model: HeroModel = null
var _holo_hero_id: String = ""
var _holo_mat: Material = null
var _holo_range_ring: MeshInstance3D = null
var _holo_range_disc: MeshInstance3D = null
var _holo_range_mat: StandardMaterial3D = null
var _holo_disc_mat: StandardMaterial3D = null
var _holo_label: Label3D = null
var _merge_beam: MeshInstance3D = null
var _merge_ring: MeshInstance3D = null


func _exit_tree() -> void:
	if _phase_atmo_tw != null and _phase_atmo_tw.is_valid():
		_phase_atmo_tw.kill()
	_phase_atmo_tw = null


func _process(delta: float) -> void:
	var is_qa: bool = (QA != null and QA.active)
	if is_qa:
		if _abyss_mist_mat is ShaderMaterial and absf(_atmo_phase_t - 1.8) > 0.001:
			_atmo_phase_t = 1.8
			(_abyss_mist_mat as ShaderMaterial).set_shader_parameter("phase_sec", _atmo_phase_t)
		return
	_atmo_phase_t += delta
	if _abyss_mist_mat is ShaderMaterial and not _abyss_mist_planes.is_empty():
		var first_mist: MeshInstance3D = _abyss_mist_planes[0]
		if first_mist != null and is_instance_valid(first_mist) and first_mist.visible:
			(_abyss_mist_mat as ShaderMaterial).set_shader_parameter("phase_sec", _atmo_phase_t)
	var wind_freq: float = 2.4 * _phase_speed_mult
	var wind_amp: float = 3.2 * minf(1.85, _phase_speed_mult)
	for pi: int in range(_bastion_pennants.size()):
		var pen: MeshInstance3D = _bastion_pennants[pi]
		if pen != null and is_instance_valid(pen):
			pen.rotation_degrees.x = -2.0 + sin(_atmo_phase_t * wind_freq + float(pi) * 1.57) * wind_amp
	for ti: int in range(_torch_lights.size()):
		var tl: OmniLight3D = _torch_lights[ti]
		if tl != null and is_instance_valid(tl):
			var tflick: float = 1.0 + 0.052 * sin(_atmo_phase_t * 6.3 + float(ti) * 2.1) + 0.026 * sin(_atmo_phase_t * 13.7 + float(ti) * 4.3)
			tl.light_energy = _torch_base_energy * tflick
	for li: int in range(_lava_bounce_lights.size()):
		var lbl: OmniLight3D = _lava_bounce_lights[li]
		if lbl != null and is_instance_valid(lbl):
			var lflick: float = 1.0 + 0.048 * sin(_atmo_phase_t * 3.1 + float(li) * 1.9) + 0.028 * sin(_atmo_phase_t * 7.4 + float(li) * 3.2)
			lbl.light_energy = _lava_bounce_base_energy * lflick


func build(board: Dictionary, vfx: VfxPool) -> void:
	if _phase_atmo_tw != null and _phase_atmo_tw.is_valid():
		_phase_atmo_tw.kill()
	_phase_atmo_tw = null
	for ch: Node in get_children():
		ch.queue_free()
	tower_views.clear()
	core_views.clear()
	_deploy_overlays.clear()
	_deploy_mats.clear()
	_lane_highlights.clear()
	_lane_highlight_mats.clear()
	_torch_lights.clear()
	_lava_bounce_lights.clear()
	_abyss_mist_planes.clear()
	_abyss_ember_curtains.clear()
	_bastion_pennants.clear()
	_ally_portal_mats.clear()
	_enemy_portal_mats.clear()
	_spell_target_rings.clear()
	_spell_target_mats.clear()
	_spell_preview_labels.clear()
	_abyss_mat = null
	_abyss_mist_mat = null
	_atmo_phase_t = 1.8 if (QA != null and QA.active) else 0.0
	_phase_speed_mult = 1.0
	_applied_phase_key = ""
	_basalt_shared_mat = null
	_bridge_deck_mat = null
	_bridge_rib_mat = null
	_lane_strip_mat = null
	_rail_bronze_mat = null
	_rail_conduit_mat = null
	_ally_crystal_mat = null
	_enemy_crystal_mat = null
	_vista_ruins_root = null
	_parapet_battlements_root = null
	_bastion_crenellations_root = null
	_bastion_turrets_root = null
	_ally_gate_portal_mat = null
	_enemy_gate_portal_mat = null
	_ally_turret_slit_mat = null
	_enemy_turret_slit_mat = null
	_ally_portal_core_mat = null
	_enemy_portal_core_mat = null
	_center_line_mat = null
	_clash_seal_reticle_mat = null
	_clash_seal_gem_mat = null
	_match_phase_id = "opening"
	_match_is_overtime = false
	_holo_root = null
	_holo_model = null
	_holo_hero_id = ""
	_preview_spell_id = ""
	_preview_dir_sign = 0.0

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
	var pres: Dictionary = GameData.presentation()
	var env: Variant = pres.get("environment", {})
	return env as Dictionary if env is Dictionary else {}


static func _combat_ui_cfg() -> Dictionary:
	if GameData == null:
		return {}
	var pres: Dictionary = GameData.presentation()
	var cui: Variant = pres.get("combatUi", {})
	return cui as Dictionary if cui is Dictionary else {}


static func _juice_cfg() -> Dictionary:
	if GameData == null:
		return {}
	var pres: Dictionary = GameData.presentation()
	var j: Variant = pres.get("juice", {})
	return j as Dictionary if j is Dictionary else {}


static func _parse_reticle_color(raw: String, def_alpha: float) -> Color:
	var c: Color = Color(raw)
	if c.a >= 0.99:
		c.a = def_alpha
	return c


func apply_config() -> void:
	var env: Dictionary = _env_cfg()
	var abyss_base: Color = Color(str(env.get("abyssBaseColor", "#140D14")))
	var abyss_flow: Color = Color(str(env.get("abyssFlowColor", "#EA580C")))
	var abyss_emis: float = float(env.get("abyssEmission", 1.25))
	var cliff_basalt: Color = Color(str(env.get("cliffBasaltColor", "#1C1721")))
	var cliff_ember: float = float(env.get("cliffEmberGlow", 1.15))
	var bridge_tint: Color = Color(str(env.get("bridgeStoneTint", "#C4AC9A")))
	var lane_tint: Color = Color(str(env.get("laneStripTint", "#D4BEA8")))
	var bronze_col: Color = Color(str(env.get("railBronzeColor", "#9A6B3B")))
	var rune_col: Color = Color(str(env.get("railRuneColor", "#38BDF8")))
	var rune_spd: float = float(env.get("railRuneSpeed", 1.2))
	var rune_int: float = float(env.get("railRuneIntensity", 1.65))
	var crys_ally: Color = Color(str(env.get("crystalAllyColor", "#38BDF8")))
	var crys_enemy: Color = Color(str(env.get("crystalEnemyColor", "#FB7185")))
	var torch_col: Color = Color(str(env.get("torchFlameColor", "#FB923C")))
	var torch_energy: float = float(env.get("torchLightEnergy", 2.2))
	var lava_bounce: float = float(env.get("lavaBounceEnergy", 1.35))
	var mist_int: float = clampf(float(env.get("abyssMistIntensity", 1.0)), 0.0, 2.5)
	var abyss_embers: int = clampi(int(env.get("abyssEmberCount", 18)), 0, 48)
	var spawn_portal_glow: float = float(env.get("spawnPortalGlow", 1.55))
	var bastion_portal_glow: float = float(env.get("bastionPortalGlow", 1.45))
	var batt_enabled: bool = bool(env.get("battlementsEnabled", true))
	var turrets_enabled: bool = bool(env.get("bastionTurretsEnabled", true))
	var vista_enabled: bool = bool(env.get("vistaRuinsEnabled", true))
	var low_q: bool = Session != null and str(Session.get_settings().get("quality", "high")) == "low"

	if _abyss_mat is ShaderMaterial:
		var asm: ShaderMaterial = _abyss_mat as ShaderMaterial
		asm.set_shader_parameter("base_color", abyss_base)
		asm.set_shader_parameter("flow_color", abyss_flow)
		asm.set_shader_parameter("emission_strength", abyss_emis)
	elif _abyss_mat is StandardMaterial3D:
		(_abyss_mat as StandardMaterial3D).albedo_color = abyss_base

	if _basalt_shared_mat is ShaderMaterial:
		var bsm: ShaderMaterial = _basalt_shared_mat as ShaderMaterial
		bsm.set_shader_parameter("basalt_color", cliff_basalt)
		bsm.set_shader_parameter("magma_color", abyss_flow)
		bsm.set_shader_parameter("ember_glow", cliff_ember)
		bsm.set_shader_parameter("bounce_strength", lava_bounce)

	if _bridge_deck_mat != null:
		_bridge_deck_mat.albedo_color = bridge_tint.darkened(0.22)
	if _bridge_rib_mat != null:
		_bridge_rib_mat.albedo_color = bridge_tint.lightened(0.06)
	if _lane_strip_mat != null:
		_lane_strip_mat.albedo_color = lane_tint
	if _rail_bronze_mat != null:
		_rail_bronze_mat.albedo_color = bronze_col
	if _rail_conduit_mat is ShaderMaterial:
		var csm: ShaderMaterial = _rail_conduit_mat as ShaderMaterial
		csm.set_shader_parameter("bronze_color", bronze_col)
		csm.set_shader_parameter("rune_color", rune_col)
		csm.set_shader_parameter("rune_speed", rune_spd)
		csm.set_shader_parameter("rune_intensity", rune_int)

	if _ally_crystal_mat is ShaderMaterial:
		(_ally_crystal_mat as ShaderMaterial).set_shader_parameter("crystal_color", crys_ally)
	if _enemy_crystal_mat is ShaderMaterial:
		(_enemy_crystal_mat as ShaderMaterial).set_shader_parameter("crystal_color", crys_enemy)

	_torch_base_energy = torch_energy
	for tl: OmniLight3D in _torch_lights:
		if is_instance_valid(tl):
			tl.light_color = torch_col
			tl.light_energy = torch_energy

	_lava_bounce_base_energy = 1.40 * lava_bounce
	for lbl: OmniLight3D in _lava_bounce_lights:
		if is_instance_valid(lbl):
			lbl.light_color = abyss_flow
			lbl.light_energy = _lava_bounce_base_energy

	var mist_base_rgb: Color = abyss_base.lerp(abyss_flow, 0.22)
	var mist_col_cfg: Color = Color(mist_base_rgb.r, mist_base_rgb.g, mist_base_rgb.b, 0.44)
	if _abyss_mist_mat is ShaderMaterial:
		var msm_cfg: ShaderMaterial = _abyss_mist_mat as ShaderMaterial
		msm_cfg.set_shader_parameter("mist_color", mist_col_cfg)
		msm_cfg.set_shader_parameter("glow_color", abyss_flow)
		msm_cfg.set_shader_parameter("mist_intensity", mist_int)
	elif _abyss_mist_mat is StandardMaterial3D:
		(_abyss_mist_mat as StandardMaterial3D).albedo_color = Color(mist_col_cfg.r, mist_col_cfg.g, mist_col_cfg.b, clampf(0.28 * mist_int, 0.0, 0.55))
	for mp: MeshInstance3D in _abyss_mist_planes:
		if mp != null and is_instance_valid(mp):
			mp.visible = mist_int > 0.01

	var embers_on: bool = (not low_q) and abyss_embers > 0
	for ec: CPUParticles3D in _abyss_ember_curtains:
		if ec != null and is_instance_valid(ec):
			ec.amount = maxi(1, abyss_embers)
			ec.visible = embers_on
			ec.emitting = embers_on

	if _vista_ruins_root != null and is_instance_valid(_vista_ruins_root):
		_vista_ruins_root.visible = vista_enabled and not low_q
	elif vista_enabled and not low_q:
		_build_vista_ruins(env)

	if _parapet_battlements_root != null and is_instance_valid(_parapet_battlements_root):
		_parapet_battlements_root.visible = batt_enabled
	if _bastion_crenellations_root != null and is_instance_valid(_bastion_crenellations_root):
		_bastion_crenellations_root.visible = batt_enabled
	if _bastion_turrets_root != null and is_instance_valid(_bastion_turrets_root):
		_bastion_turrets_root.visible = turrets_enabled

	if _ally_gate_portal_mat is ShaderMaterial:
		(_ally_gate_portal_mat as ShaderMaterial).set_shader_parameter("glow_intensity", bastion_portal_glow)
	elif _ally_gate_portal_mat is StandardMaterial3D:
		(_ally_gate_portal_mat as StandardMaterial3D).emission_energy_multiplier = bastion_portal_glow
	if _enemy_gate_portal_mat is ShaderMaterial:
		(_enemy_gate_portal_mat as ShaderMaterial).set_shader_parameter("glow_intensity", bastion_portal_glow)
	elif _enemy_gate_portal_mat is StandardMaterial3D:
		(_enemy_gate_portal_mat as StandardMaterial3D).emission_energy_multiplier = bastion_portal_glow

	if _ally_turret_slit_mat != null:
		_ally_turret_slit_mat.albedo_color = crys_ally.lightened(0.25)
		_ally_turret_slit_mat.emission = crys_ally
		_ally_turret_slit_mat.emission_energy_multiplier = 1.45 * maxf(0.4, bastion_portal_glow)
	if _enemy_turret_slit_mat != null:
		_enemy_turret_slit_mat.albedo_color = crys_enemy.lightened(0.20)
		_enemy_turret_slit_mat.emission = crys_enemy
		_enemy_turret_slit_mat.emission_energy_multiplier = 1.45 * maxf(0.4, bastion_portal_glow)

	var ally_pcol: Color = Color(crys_ally.r, crys_ally.g, crys_ally.b, 0.62)
	for apm_i: Material in _ally_portal_mats:
		if apm_i is ShaderMaterial:
			var apsm: ShaderMaterial = apm_i as ShaderMaterial
			apsm.set_shader_parameter("reticle_color", ally_pcol)
			apsm.set_shader_parameter("intensity", spawn_portal_glow)
		elif apm_i is StandardMaterial3D:
			(apm_i as StandardMaterial3D).albedo_color = Color(crys_ally.r, crys_ally.g, crys_ally.b, 0.38)

	var enemy_pcol: Color = Color(crys_enemy.r, crys_enemy.g, crys_enemy.b, 0.46)
	for epm_i: Material in _enemy_portal_mats:
		if epm_i is ShaderMaterial:
			var epsm: ShaderMaterial = epm_i as ShaderMaterial
			epsm.set_shader_parameter("reticle_color", enemy_pcol)
			epsm.set_shader_parameter("intensity", spawn_portal_glow * 0.65)
		elif epm_i is StandardMaterial3D:
			(epm_i as StandardMaterial3D).albedo_color = Color(crys_enemy.r, crys_enemy.g, crys_enemy.b, 0.24)

	if _ally_portal_core_mat != null:
		_ally_portal_core_mat.albedo_color = crys_ally.lightened(0.28)
		_ally_portal_core_mat.emission = crys_ally
		_ally_portal_core_mat.emission_energy_multiplier = 1.45 * spawn_portal_glow
	if _enemy_portal_core_mat != null:
		_enemy_portal_core_mat.albedo_color = crys_enemy.lightened(0.15)
		_enemy_portal_core_mat.emission = crys_enemy
		_enemy_portal_core_mat.emission_energy_multiplier = 1.45 * spawn_portal_glow * 0.65

	for tv_var: Variant in tower_views.values():
		var tv_item: StructureView = tv_var as StructureView
		if tv_item != null and is_instance_valid(tv_item):
			tv_item.apply_config()
	for cv_var: Variant in core_views.values():
		var cv_item: StructureView = cv_var as StructureView
		if cv_item != null and is_instance_valid(cv_item):
			cv_item.apply_config()

	var cui: Dictionary = _combat_ui_cfg()
	var dep_hex: String = str(cui.get("deployValidColor", "#38BDF8")) if _deploy_last_valid else str(cui.get("deployInvalidColor", "#EF4444"))
	var dep_col: Color = _parse_reticle_color(dep_hex, 0.52)
	for dm_i: Material in _deploy_mats:
		_set_reticle_mat_color(dm_i, dep_col)
	var lh_col: Color = _parse_reticle_color(str(cui.get("laneHighlightColor", "#FACC15")), 0.38)
	for lhm_i: Material in _lane_highlight_mats:
		_set_reticle_mat_color(lhm_i, lh_col)

	set_match_intensity(_match_phase_id, _match_is_overtime, true)


func set_match_intensity(phase_id: String, is_overtime: bool, instant: bool = false) -> void:
	var eff_phase: String = "overtime" if (is_overtime or phase_id == "overtime") else phase_id
	var phase_key: String = "%s:%d" % [eff_phase, 1 if is_overtime else 0]
	if not instant and phase_key == _applied_phase_key:
		return
	_match_phase_id = phase_id
	_match_is_overtime = is_overtime
	_applied_phase_key = phase_key

	var env: Dictionary = _env_cfg()
	var juice: Dictionary = _juice_cfg()
	var abyss_flow: Color = Color(str(env.get("abyssFlowColor", "#EA580C")))
	var base_abyss_emis: float = float(env.get("abyssEmission", 1.25))
	var base_mist_int: float = clampf(float(env.get("abyssMistIntensity", 1.0)), 0.0, 2.5)
	var phase_shift: float = clampf(float(env.get("phaseAtmosphereShift", 1.0)), 0.0, 2.0)
	var c_shift: float = clampf(phase_shift, 0.0, 1.0)
	var bronze_col: Color = Color(str(env.get("railBronzeColor", "#9A6B3B")))
	var base_rune_col: Color = Color(str(env.get("railRuneColor", "#38BDF8")))
	var base_rune_spd: float = float(env.get("railRuneSpeed", 1.2))
	var base_rune_int: float = float(env.get("railRuneIntensity", 1.65))
	var crys_ally: Color = Color(str(env.get("crystalAllyColor", "#38BDF8")))
	var crys_enemy: Color = Color(str(env.get("crystalEnemyColor", "#FB7185")))
	var spawn_portal_glow: float = float(env.get("spawnPortalGlow", 1.55))
	var ot_edge_int: float = clampf(float(juice.get("overtimeEdgeIntensity", 1.25)), 0.0, 3.0)
	var ot_norm: float = ot_edge_int / 1.25

	var conduit_col: Color = base_rune_col
	var conduit_spd: float = base_rune_spd
	var conduit_int: float = base_rune_int
	var seal_ret_col: Color = Color(0.98, 0.80, 0.22, 0.52)
	var seal_ret_int: float = 1.35
	var seal_gem_col: Color = base_rune_col
	var seal_gem_int: float = 1.85
	var cline_col: Color = Color(0.98, 0.78, 0.30, 0.48)
	var portal_mult: float = 1.0
	var ally_p_tint: Color = crys_ally
	var enemy_p_tint: Color = crys_enemy

	var tgt_abyss_spd: float = 0.18
	var tgt_abyss_emis: float = base_abyss_emis
	var tgt_mist_int: float = base_mist_int
	var tgt_mist_drift: float = 0.50
	var tgt_mist_glow: Color = abyss_flow
	var ember_vel_mult: float = 1.0
	_phase_speed_mult = 1.0

	if is_overtime or eff_phase == "overtime":
		var eff_ot: float = maxf(0.25, ot_norm)
		conduit_col = Color("#F97316").lerp(Color("#EF4444"), 0.46)
		conduit_spd = base_rune_spd * 2.2
		conduit_int = clampf(base_rune_int * 1.38 * eff_ot, 0.25, 5.8)
		seal_ret_col = Color(0.937, 0.267, 0.267, clampf(0.74 * eff_ot, 0.25, 0.92))
		seal_ret_int = clampf(1.85 * eff_ot, 0.45, 3.0)
		seal_gem_col = Color("#F97316")
		seal_gem_int = 2.55 * eff_ot
		cline_col = Color(0.976, 0.451, 0.086, clampf(0.64 * eff_ot, 0.20, 0.88))
		portal_mult = 1.40 * eff_ot
		ally_p_tint = crys_ally.lerp(Color("#F97316"), 0.62)
		enemy_p_tint = Color("#EF4444")
		tgt_abyss_spd = clampf(0.18 + 0.54 * phase_shift, 0.12, 1.85)
		tgt_abyss_emis = clampf(base_abyss_emis * (1.0 + 0.72 * phase_shift), 0.2, 4.8)
		tgt_mist_int = clampf(base_mist_int * (1.0 + 0.65 * phase_shift), 0.0, 2.5)
		tgt_mist_drift = clampf(0.50 + 0.95 * phase_shift, 0.2, 2.8)
		tgt_mist_glow = abyss_flow.lerp(Color("#EF4444"), 0.58 * c_shift)
		ember_vel_mult = 1.0 + 1.10 * phase_shift
		_phase_speed_mult = 2.15
	elif eff_phase == "double":
		conduit_col = base_rune_col.lerp(Color("#FACC15"), 0.46)
		conduit_spd = base_rune_spd * 1.65
		conduit_int = clampf(base_rune_int * 1.28, 0.25, 5.8)
		seal_ret_col = Color(0.988, 0.878, 0.278, 0.68)
		seal_ret_int = 1.72
		seal_gem_col = base_rune_col.lerp(Color("#FACC15"), 0.55)
		seal_gem_int = 2.35
		cline_col = Color(0.42, 0.88, 0.99, 0.58)
		portal_mult = 1.25
		ally_p_tint = crys_ally.lerp(Color("#FDE047"), 0.34)
		enemy_p_tint = crys_enemy.lerp(Color("#FACC15"), 0.28)
		tgt_abyss_spd = clampf(0.18 + 0.26 * phase_shift, 0.12, 1.65)
		tgt_abyss_emis = clampf(base_abyss_emis * (1.0 + 0.42 * phase_shift), 0.2, 4.5)
		tgt_mist_int = clampf(base_mist_int * (1.0 + 0.38 * phase_shift), 0.0, 2.5)
		tgt_mist_drift = clampf(0.50 + 0.55 * phase_shift, 0.2, 2.5)
		tgt_mist_glow = abyss_flow.lerp(Color("#FACC15"), 0.35 * c_shift)
		ember_vel_mult = 1.0 + 0.65 * phase_shift
		_phase_speed_mult = 1.62
	elif eff_phase == "clash":
		conduit_col = base_rune_col.lerp(Color("#F59E0B"), 0.18 * c_shift)
		conduit_spd = base_rune_spd * (1.0 + 0.22 * c_shift)
		conduit_int = clampf(base_rune_int * (1.0 + 0.12 * c_shift), 0.25, 5.8)
		seal_ret_col = Color(0.98, 0.82, 0.24, 0.58)
		seal_ret_int = 1.48
		seal_gem_col = base_rune_col.lerp(Color("#F59E0B"), 0.20 * c_shift)
		seal_gem_int = 2.02
		cline_col = Color(0.98, 0.78, 0.30, 0.53)
		portal_mult = 1.0 + 0.10 * c_shift
		ally_p_tint = crys_ally.lerp(Color("#7DD3FC"), 0.18 * c_shift)
		enemy_p_tint = crys_enemy.lerp(Color("#F97316"), 0.16 * c_shift)
		tgt_abyss_spd = clampf(0.18 + 0.10 * phase_shift, 0.12, 1.50)
		tgt_abyss_emis = clampf(base_abyss_emis * (1.0 + 0.18 * phase_shift), 0.2, 4.2)
		tgt_mist_int = clampf(base_mist_int * (1.0 + 0.16 * phase_shift), 0.0, 2.5)
		tgt_mist_drift = clampf(0.50 + 0.22 * phase_shift, 0.2, 2.2)
		tgt_mist_glow = abyss_flow.lerp(Color("#F97316"), 0.22 * c_shift)
		ember_vel_mult = 1.0 + 0.28 * phase_shift
		_phase_speed_mult = 1.22

	if _rail_conduit_mat is ShaderMaterial:
		var csm: ShaderMaterial = _rail_conduit_mat as ShaderMaterial
		csm.set_shader_parameter("bronze_color", bronze_col)
		csm.set_shader_parameter("rune_color", conduit_col)
		csm.set_shader_parameter("rune_speed", conduit_spd)
		csm.set_shader_parameter("rune_intensity", conduit_int)
	elif _rail_conduit_mat is StandardMaterial3D:
		var em_mat: StandardMaterial3D = _rail_conduit_mat as StandardMaterial3D
		em_mat.albedo_color = conduit_col
		em_mat.emission = conduit_col
		em_mat.emission_energy_multiplier = conduit_int * 1.2

	if _center_line_mat != null:
		_center_line_mat.albedo_color = cline_col

	if _clash_seal_reticle_mat is ShaderMaterial:
		var ssm: ShaderMaterial = _clash_seal_reticle_mat as ShaderMaterial
		ssm.set_shader_parameter("reticle_color", seal_ret_col)
		ssm.set_shader_parameter("intensity", seal_ret_int)
	elif _clash_seal_reticle_mat is StandardMaterial3D:
		(_clash_seal_reticle_mat as StandardMaterial3D).albedo_color = seal_ret_col

	if _clash_seal_gem_mat != null:
		_clash_seal_gem_mat.albedo_color = seal_gem_col.lightened(0.25)
		_clash_seal_gem_mat.emission = seal_gem_col
		_clash_seal_gem_mat.emission_energy_multiplier = seal_gem_int

	var ally_pcol: Color = Color(ally_p_tint.r, ally_p_tint.g, ally_p_tint.b, 0.62 if portal_mult <= 1.01 else 0.72)
	var ally_pint: float = clampf(spawn_portal_glow * portal_mult, 0.4, 3.0)
	for apm_i: Material in _ally_portal_mats:
		if apm_i is ShaderMaterial:
			var apsm: ShaderMaterial = apm_i as ShaderMaterial
			apsm.set_shader_parameter("reticle_color", ally_pcol)
			apsm.set_shader_parameter("intensity", ally_pint)
		elif apm_i is StandardMaterial3D:
			(apm_i as StandardMaterial3D).albedo_color = Color(ally_p_tint.r, ally_p_tint.g, ally_p_tint.b, 0.38)

	var enemy_pcol: Color = Color(enemy_p_tint.r, enemy_p_tint.g, enemy_p_tint.b, 0.46 if portal_mult <= 1.01 else 0.58)
	var enemy_pint: float = clampf(spawn_portal_glow * 0.65 * portal_mult, 0.4, 3.0)
	for epm_i: Material in _enemy_portal_mats:
		if epm_i is ShaderMaterial:
			var epsm: ShaderMaterial = epm_i as ShaderMaterial
			epsm.set_shader_parameter("reticle_color", enemy_pcol)
			epsm.set_shader_parameter("intensity", enemy_pint)
		elif epm_i is StandardMaterial3D:
			(epm_i as StandardMaterial3D).albedo_color = Color(enemy_p_tint.r, enemy_p_tint.g, enemy_p_tint.b, 0.26)

	if _ally_portal_core_mat != null:
		_ally_portal_core_mat.albedo_color = ally_p_tint.lightened(0.28)
		_ally_portal_core_mat.emission = ally_p_tint
		_ally_portal_core_mat.emission_energy_multiplier = 1.45 * spawn_portal_glow * portal_mult
	if _enemy_portal_core_mat != null:
		_enemy_portal_core_mat.albedo_color = enemy_p_tint.lightened(0.15)
		_enemy_portal_core_mat.emission = enemy_p_tint
		_enemy_portal_core_mat.emission_energy_multiplier = 1.45 * spawn_portal_glow * 0.65 * portal_mult

	for ec_p: CPUParticles3D in _abyss_ember_curtains:
		if ec_p != null and is_instance_valid(ec_p):
			ec_p.initial_velocity_min = 0.85 * ember_vel_mult
			ec_p.initial_velocity_max = 1.65 * ember_vel_mult
			ec_p.gravity = Vector3(0.0, 0.45 * ember_vel_mult, 0.0)

	var should_snap: bool = instant or (QA != null and QA.active) or OS.has_feature("headless") or DisplayServer.get_name() == "headless" or not is_inside_tree()
	if _phase_atmo_tw != null and _phase_atmo_tw.is_valid():
		_phase_atmo_tw.kill()
	_phase_atmo_tw = null

	if should_snap:
		if _abyss_mat is ShaderMaterial:
			var asm_s: ShaderMaterial = _abyss_mat as ShaderMaterial
			asm_s.set_shader_parameter("flow_speed", tgt_abyss_spd)
			asm_s.set_shader_parameter("emission_strength", tgt_abyss_emis)
		if _abyss_mist_mat is ShaderMaterial:
			var msm_s: ShaderMaterial = _abyss_mist_mat as ShaderMaterial
			msm_s.set_shader_parameter("mist_intensity", tgt_mist_int)
			msm_s.set_shader_parameter("drift_speed", tgt_mist_drift)
			msm_s.set_shader_parameter("glow_color", tgt_mist_glow)
	else:
		_phase_atmo_tw = create_tween().set_parallel(true)
		if _abyss_mat is ShaderMaterial:
			var asm_t: ShaderMaterial = _abyss_mat as ShaderMaterial
			var cur_aspd_v: Variant = asm_t.get_shader_parameter("flow_speed")
			var cur_aemis_v: Variant = asm_t.get_shader_parameter("emission_strength")
			var from_aspd: float = float(cur_aspd_v) if (cur_aspd_v is float or cur_aspd_v is int) else 0.18
			var from_aemis: float = float(cur_aemis_v) if (cur_aemis_v is float or cur_aemis_v is int) else base_abyss_emis
			_phase_atmo_tw.tween_method(func(v: float) -> void:
				if _abyss_mat is ShaderMaterial:
					(_abyss_mat as ShaderMaterial).set_shader_parameter("flow_speed", v)
			, from_aspd, tgt_abyss_spd, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_phase_atmo_tw.tween_method(func(v: float) -> void:
				if _abyss_mat is ShaderMaterial:
					(_abyss_mat as ShaderMaterial).set_shader_parameter("emission_strength", v)
			, from_aemis, tgt_abyss_emis, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		if _abyss_mist_mat is ShaderMaterial:
			var msm_t: ShaderMaterial = _abyss_mist_mat as ShaderMaterial
			var cur_mint_v: Variant = msm_t.get_shader_parameter("mist_intensity")
			var cur_mdrift_v: Variant = msm_t.get_shader_parameter("drift_speed")
			var cur_mglow_v: Variant = msm_t.get_shader_parameter("glow_color")
			var from_mint: float = float(cur_mint_v) if (cur_mint_v is float or cur_mint_v is int) else base_mist_int
			var from_mdrift: float = float(cur_mdrift_v) if (cur_mdrift_v is float or cur_mdrift_v is int) else 0.50
			var from_mglow: Color = cur_mglow_v as Color if cur_mglow_v is Color else abyss_flow
			_phase_atmo_tw.tween_method(func(v: float) -> void:
				if _abyss_mist_mat is ShaderMaterial:
					(_abyss_mist_mat as ShaderMaterial).set_shader_parameter("mist_intensity", v)
			, from_mint, tgt_mist_int, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_phase_atmo_tw.tween_method(func(v: float) -> void:
				if _abyss_mist_mat is ShaderMaterial:
					(_abyss_mist_mat as ShaderMaterial).set_shader_parameter("drift_speed", v)
			, from_mdrift, tgt_mist_drift, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_phase_atmo_tw.tween_method(func(c: Color) -> void:
				if _abyss_mist_mat is ShaderMaterial:
					(_abyss_mist_mat as ShaderMaterial).set_shader_parameter("glow_color", c)
			, from_mglow, tgt_mist_glow, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


static func _set_reticle_mat_color(mat: Material, col: Color) -> void:
	if mat is ShaderMaterial:
		(mat as ShaderMaterial).set_shader_parameter("reticle_color", col)
	elif mat is StandardMaterial3D:
		(mat as StandardMaterial3D).albedo_color = col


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
	var lava_bounce: float = float(env.get("lavaBounceEnergy", 1.35))
	var vista_enabled: bool = bool(env.get("vistaRuinsEnabled", true))
	var low_q: bool = Session != null and str(Session.get_settings().get("quality", "high")) == "low"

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
		_abyss_mat = amat_sh
	else:
		var amat: StandardMaterial3D = StandardMaterial3D.new()
		amat.albedo_color = abyss_base
		amat.emission_enabled = true
		amat.emission = abyss_flow
		amat.emission_energy_multiplier = 0.55 * abyss_emis
		amat.roughness = 0.95
		abyss.material_override = amat
		_abyss_mat = amat
	add_child(abyss)

	# Organic multi-column Hexagonal Basalt Outcrops behind top edge & along foreground chasm
	var basalt_mat: Material = _basalt_mat(cliff_basalt, abyss_flow, cliff_ember, lava_bounce)
	_basalt_shared_mat = basalt_mat
	var back_xs: Array[float] = [-14.0, -7.5, 0.0, 7.5, 14.0]
	for idx_b: int in range(back_xs.size()):
		_build_basalt_outcrop(Vector3(back_xs[idx_b], -0.45, -9.6), 1.0, idx_b * 17 + 3, basalt_mat)
	var fg_xs: Array[float] = [-15.2, -10.8, 11.2, 15.4]
	for idx_f: int in range(fg_xs.size()):
		_build_basalt_outcrop(Vector3(fg_xs[idx_f], -0.55, 8.75), 0.78, idx_f * 23 + 11, basalt_mat)

	# 4 carved stone support piers + 3D front/back cornice fascia slabs + vaulted viaduct arch corbels
	var pier_mat: StandardMaterial3D = _wall_pbr_mat(cliff_tint.lightened(0.12), Vector3(1.5, 2.2, 1.0))
	var fascia_mat: StandardMaterial3D = _wall_pbr_mat(cliff_tint.lightened(0.16), Vector3(11.0, 0.65, 1.0))
	var viaduct_bronze_mat: StandardMaterial3D = StandardMaterial3D.new()
	viaduct_bronze_mat.albedo_color = bronze_col
	viaduct_bronze_mat.metallic = 0.56
	viaduct_bronze_mat.roughness = 0.42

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

	var fascia_bm: BoxMesh = BoxMesh.new()
	fascia_bm.size = Vector3(33.2, 0.62, 0.54)
	var drip_bm: BoxMesh = BoxMesh.new()
	drip_bm.size = Vector3(33.36, 0.14, 0.68)
	var cornice_bronze_bm: BoxMesh = BoxMesh.new()
	cornice_bronze_bm.size = Vector3(33.42, 0.065, 0.72)
	for bz_fascia: float in [-7.16, 7.16]:
		var fascia: MeshInstance3D = MeshInstance3D.new()
		fascia.mesh = fascia_bm
		fascia.position = Vector3(0.0, -0.32, bz_fascia)
		fascia.material_override = fascia_mat
		add_child(fascia)

		var drip: MeshInstance3D = MeshInstance3D.new()
		drip.mesh = drip_bm
		drip.position = Vector3(0.0, -0.07, bz_fascia)
		drip.material_override = pier_mat
		add_child(drip)

		var c_trim: MeshInstance3D = MeshInstance3D.new()
		c_trim.mesh = cornice_bronze_bm
		c_trim.position = Vector3(0.0, -0.025, bz_fascia)
		c_trim.material_override = viaduct_bronze_mat
		add_child(c_trim)

	var haunch_bm: BoxMesh = BoxMesh.new()
	haunch_bm.size = Vector3(2.08, 0.44, 0.92)
	var soffit_bm: BoxMesh = BoxMesh.new()
	soffit_bm.size = Vector3(1.62, 0.36, 0.96)
	var arch_key_bm: BoxMesh = BoxMesh.new()
	arch_key_bm.size = Vector3(0.64, 0.58, 1.12)
	var arch_boss_bm: BoxMesh = BoxMesh.new()
	arch_boss_bm.size = Vector3(0.46, 0.14, 1.18)
	for ax: float in [-6.35, 0.0, 6.35]:
		var h_left: MeshInstance3D = MeshInstance3D.new()
		h_left.mesh = haunch_bm
		h_left.position = Vector3(ax - 1.56, -0.96, 7.02)
		h_left.rotation_degrees.z = 26.0
		h_left.material_override = pier_mat
		add_child(h_left)

		var h_right: MeshInstance3D = MeshInstance3D.new()
		h_right.mesh = haunch_bm
		h_right.position = Vector3(ax + 1.56, -0.96, 7.02)
		h_right.rotation_degrees.z = -26.0
		h_right.material_override = pier_mat
		add_child(h_right)

		var soffit: MeshInstance3D = MeshInstance3D.new()
		soffit.mesh = soffit_bm
		soffit.position = Vector3(ax, -0.56, 7.02)
		soffit.material_override = pier_mat
		add_child(soffit)

		var a_key: MeshInstance3D = MeshInstance3D.new()
		a_key.mesh = arch_key_bm
		a_key.position = Vector3(ax, -0.52, 7.08)
		a_key.material_override = fascia_mat
		add_child(a_key)

		var a_boss: MeshInstance3D = MeshInstance3D.new()
		a_boss.mesh = arch_boss_bm
		a_boss.position = Vector3(ax, -0.78, 7.08)
		a_boss.material_override = viaduct_bronze_mat
		add_child(a_boss)

	var outer_corbel_bm: BoxMesh = BoxMesh.new()
	outer_corbel_bm.size = Vector3(1.95, 0.42, 0.88)
	for ox_sign: float in [-1.0, 1.0]:
		var o_corbel: MeshInstance3D = MeshInstance3D.new()
		o_corbel.mesh = outer_corbel_bm
		o_corbel.position = Vector3(ox_sign * 11.15, -0.92, 7.02)
		o_corbel.rotation_degrees.z = ox_sign * 25.0
		o_corbel.material_override = pier_mat
		add_child(o_corbel)

	# 8 faceted Fresnel Aether crystal clusters seated on hexagonal basalt bases along chasm edges
	var ally_cmat: Material = _crystal_mat(crys_ally)
	var enemy_cmat: Material = _crystal_mat(crys_enemy)
	_ally_crystal_mat = ally_cmat
	_enemy_crystal_mat = enemy_cmat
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

	# 3 non-shadow chasm lava-bounce OmniLight3Ds washing viaduct arches, piers & cliff bases
	_lava_bounce_base_energy = 1.40 * lava_bounce
	var bounce_specs: Array[Dictionary] = [
		{ "pos": Vector3(-6.35, -1.15, 7.85), "range": 9.2 },
		{ "pos": Vector3(6.35, -1.15, 7.85), "range": 9.2 },
		{ "pos": Vector3(0.0, -0.80, -9.40), "range": 10.8 },
	]
	for bspec: Dictionary in bounce_specs:
		var lbl: OmniLight3D = OmniLight3D.new()
		lbl.shadow_enabled = false
		lbl.position = bspec["pos"] as Vector3
		lbl.light_color = abyss_flow
		lbl.light_energy = _lava_bounce_base_energy
		lbl.omni_range = float(bspec["range"])
		lbl.omni_attenuation = 1.25
		add_child(lbl)
		_lava_bounce_lights.append(lbl)

	# 2 chasm-flank volumetric mist / heat-haze veil planes strictly outside the 3 playable lanes
	var mist_int: float = clampf(float(env.get("abyssMistIntensity", 1.0)), 0.0, 2.5)
	var mist_base_rgb: Color = abyss_base.lerp(abyss_flow, 0.22)
	var mist_col: Color = Color(mist_base_rgb.r, mist_base_rgb.g, mist_base_rgb.b, 0.44)
	var mist_sh: Shader = load(SH_ABYSS_MIST) as Shader if ResourceLoader.exists(SH_ABYSS_MIST) else null
	if mist_sh != null:
		var msm: ShaderMaterial = ShaderMaterial.new()
		msm.shader = mist_sh
		msm.set_shader_parameter("mist_color", mist_col)
		msm.set_shader_parameter("glow_color", abyss_flow)
		msm.set_shader_parameter("mist_intensity", mist_int)
		msm.set_shader_parameter("drift_speed", 0.5)
		msm.set_shader_parameter("phase_sec", _atmo_phase_t)
		_abyss_mist_mat = msm
	else:
		var mfb: StandardMaterial3D = StandardMaterial3D.new()
		mfb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mfb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mfb.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mfb.cull_mode = BaseMaterial3D.CULL_DISABLED
		mfb.albedo_color = Color(mist_col.r, mist_col.g, mist_col.b, clampf(0.28 * mist_int, 0.0, 0.55))
		_abyss_mist_mat = mfb

	var mist_specs: Array[Dictionary] = [
		{ "name": "AbyssMistNorth", "z": -8.6, "depth": 4.2 },
		{ "name": "AbyssMistSouth", "z": 8.1, "depth": 3.6 },
	]
	for mspec: Dictionary in mist_specs:
		var mp: MeshInstance3D = MeshInstance3D.new()
		mp.name = str(mspec["name"])
		var mpm: PlaneMesh = PlaneMesh.new()
		mpm.size = Vector2(36.0, float(mspec["depth"]))
		mp.mesh = mpm
		mp.position = Vector3(0.0, -0.08, float(mspec["z"]))
		mp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mp.material_override = _abyss_mist_mat
		mp.visible = mist_int > 0.01
		add_child(mp)
		_abyss_mist_planes.append(mp)

	# 2 rising chasm volcanic ember CPUParticles3D curtains (0 new OmniLight3Ds; disabled on low quality)
	var abyss_embers: int = clampi(int(env.get("abyssEmberCount", 18)), 0, 48)
	var ember_sm: SphereMesh = SphereMesh.new()
	ember_sm.radial_segments = 4
	ember_sm.rings = 2
	ember_sm.radius = 0.052
	ember_sm.height = 0.104
	var ember_mat: StandardMaterial3D = StandardMaterial3D.new()
	ember_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ember_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ember_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ember_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	ember_mat.albedo_color = Color("#FEF08A")
	ember_sm.material = ember_mat
	var embers_on: bool = (not low_q) and abyss_embers > 0
	var ember_zs: Array[float] = [-8.6, 8.2]
	for ei: int in range(ember_zs.size()):
		var cp_em: CPUParticles3D = CPUParticles3D.new()
		cp_em.name = "AbyssEmberCurtain_%d" % ei
		cp_em.position = Vector3(0.0, -0.35, ember_zs[ei])
		cp_em.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cp_em.amount = maxi(1, abyss_embers)
		cp_em.lifetime = 2.4
		cp_em.preprocess = 1.2
		cp_em.one_shot = false
		cp_em.explosiveness = 0.0
		cp_em.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		cp_em.emission_box_extents = Vector3(15.5, 0.16, 0.72)
		cp_em.direction = Vector3(0.15, 1.0, 0.0)
		cp_em.spread = 22.0
		cp_em.initial_velocity_min = 0.85
		cp_em.initial_velocity_max = 1.65
		cp_em.gravity = Vector3(0.0, 0.45, 0.0)
		cp_em.scale_amount_min = 0.65
		cp_em.scale_amount_max = 1.35
		cp_em.color = Color("#FDBA74")
		cp_em.mesh = ember_sm
		cp_em.visible = embers_on
		cp_em.emitting = embers_on
		add_child(cp_em)
		_abyss_ember_curtains.append(cp_em)

	# Distant 3D Citadel Ruined Aqueduct Vista across upper chasm horizon
	if vista_enabled and not low_q:
		_build_vista_ruins(env)

	# Main Stone Bridge Deck (darkened 22% so recessed AO gutters contrast against raised lane strips)
	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	floor_mesh.name = "StoneBridgeDeck"
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(33.0, 14.4)
	floor_mesh.mesh = pm
	_bridge_deck_mat = _stone_mat(bridge_tint.darkened(0.22), Vector3(9.5, 4.2, 1.0))
	floor_mesh.material_override = _bridge_deck_mat
	add_child(floor_mesh)

	# Crenellated stone battlements along top and bottom bridge parapet walls
	_parapet_battlements_root = Node3D.new()
	_parapet_battlements_root.name = "BridgeParapetBattlements"
	_parapet_battlements_root.visible = batt_enabled
	add_child(_parapet_battlements_root)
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
			_parapet_battlements_root.add_child(merlon)
			var mcap: MeshInstance3D = MeshInstance3D.new()
			mcap.mesh = trim_bm
			mcap.position = Vector3(bx_par, 0.69, bz_par)
			mcap.material_override = trim_mat
			_parapet_battlements_root.add_child(mcap)


func _build_vista_ruins(env: Dictionary) -> void:
	if _vista_ruins_root != null and is_instance_valid(_vista_ruins_root):
		_vista_ruins_root.queue_free()
	_vista_ruins_root = Node3D.new()
	_vista_ruins_root.name = "VistaRuinedAqueduct"
	add_child(_vista_ruins_root)

	var cliff_tint: Color = Color(str(env.get("cliffTint", "#4A3835")))
	var cliff_basalt: Color = Color(str(env.get("cliffBasaltColor", "#1C1721")))
	var abyss_flow: Color = Color(str(env.get("abyssFlowColor", "#EA580C")))
	var cliff_ember: float = float(env.get("cliffEmberGlow", 1.15))
	var lava_bounce: float = float(env.get("lavaBounceEnergy", 1.35))
	var bronze_col: Color = Color(str(env.get("railBronzeColor", "#9A6B3B")))
	var crys_ally: Color = Color(str(env.get("crystalAllyColor", "#38BDF8")))
	var crys_enemy: Color = Color(str(env.get("crystalEnemyColor", "#FB7185")))

	var basalt_mat: Material = _basalt_shared_mat if _basalt_shared_mat != null else _basalt_mat(cliff_basalt, abyss_flow, cliff_ember, lava_bounce)
	var ally_cmat: Material = _ally_crystal_mat if _ally_crystal_mat != null else _crystal_mat(crys_ally)
	var enemy_cmat: Material = _enemy_crystal_mat if _enemy_crystal_mat != null else _crystal_mat(crys_enemy)
	var ruin_stone_mat: StandardMaterial3D = _wall_pbr_mat(cliff_tint.darkened(0.06), Vector3(1.6, 2.8, 1.0))
	var ruin_bronze_mat: StandardMaterial3D = StandardMaterial3D.new()
	ruin_bronze_mat.albedo_color = bronze_col.darkened(0.08)
	ruin_bronze_mat.metallic = 0.58
	ruin_bronze_mat.roughness = 0.44

	var crag_cm: CylinderMesh = CylinderMesh.new()
	crag_cm.radial_segments = 6
	crag_cm.top_radius = 1.44
	crag_cm.bottom_radius = 1.98
	crag_cm.height = 0.95

	var collar_cm: CylinderMesh = CylinderMesh.new()
	collar_cm.radial_segments = 8
	collar_cm.top_radius = 0.94
	collar_cm.bottom_radius = 0.90
	collar_cm.height = 0.22

	var capital_cm: CylinderMesh = CylinderMesh.new()
	capital_cm.radial_segments = 8
	capital_cm.top_radius = 1.14
	capital_cm.bottom_radius = 0.86
	capital_cm.height = 0.36

	var springer_main_bm: BoxMesh = BoxMesh.new()
	springer_main_bm.size = Vector3(1.85, 0.46, 0.86)
	var springer_tip_bm: BoxMesh = BoxMesh.new()
	springer_tip_bm.size = Vector3(1.05, 0.36, 0.78)
	var springer_stub_bm: BoxMesh = BoxMesh.new()
	springer_stub_bm.size = Vector3(0.95, 0.40, 0.82)

	var beacon_tall_pm: PrismMesh = PrismMesh.new()
	beacon_tall_pm.size = Vector3(0.42, 1.28, 0.38)
	var beacon_sub_pm: PrismMesh = PrismMesh.new()
	beacon_sub_pm.size = Vector3(0.32, 0.84, 0.30)

	var pillar_specs: Array[Dictionary] = [
		{ "x": -10.8, "z": -13.3, "h": 4.9, "rot": Vector3(4.5, 14.0, -5.5), "sdir": 1.0, "side": 0 },
		{ "x": -3.8, "z": -14.2, "h": 5.5, "rot": Vector3(-3.5, -18.0, 4.8), "sdir": -1.0, "side": 0 },
		{ "x": 3.8, "z": -14.1, "h": 5.3, "rot": Vector3(4.0, 22.0, -4.5), "sdir": 1.0, "side": 1 },
		{ "x": 10.8, "z": -13.2, "h": 4.7, "rot": Vector3(-5.0, -12.0, 5.8), "sdir": -1.0, "side": 1 },
	]
	for pspec: Dictionary in pillar_specs:
		var px: float = float(pspec["x"])
		var pz: float = float(pspec["z"])
		var ph: float = float(pspec["h"])
		var sdir: float = float(pspec["sdir"])
		var p_cmat: Material = ally_cmat if int(pspec["side"]) == 0 else enemy_cmat

		var crag: MeshInstance3D = MeshInstance3D.new()
		crag.mesh = crag_cm
		crag.position = Vector3(px, -0.38, pz)
		crag.material_override = basalt_mat
		_vista_ruins_root.add_child(crag)

		var pillar_piv: Node3D = Node3D.new()
		pillar_piv.position = Vector3(px, -0.10, pz)
		pillar_piv.rotation_degrees = pspec["rot"] as Vector3
		_vista_ruins_root.add_child(pillar_piv)

		var shaft_cm: CylinderMesh = CylinderMesh.new()
		shaft_cm.radial_segments = 8
		shaft_cm.top_radius = 0.74
		shaft_cm.bottom_radius = 1.02
		shaft_cm.height = ph
		var shaft: MeshInstance3D = MeshInstance3D.new()
		shaft.mesh = shaft_cm
		shaft.position = Vector3(0.0, ph * 0.44, 0.0)
		shaft.material_override = ruin_stone_mat
		pillar_piv.add_child(shaft)

		for cy_frac: float in [0.46, 0.84]:
			var col_ring: MeshInstance3D = MeshInstance3D.new()
			col_ring.mesh = collar_cm
			col_ring.position = Vector3(0.0, ph * cy_frac, 0.0)
			col_ring.material_override = ruin_bronze_mat
			pillar_piv.add_child(col_ring)

		var cap_abacus: MeshInstance3D = MeshInstance3D.new()
		cap_abacus.mesh = capital_cm
		cap_abacus.position = Vector3(0.0, ph * 0.90, 0.0)
		cap_abacus.material_override = ruin_stone_mat
		pillar_piv.add_child(cap_abacus)

		var sp_main: MeshInstance3D = MeshInstance3D.new()
		sp_main.mesh = springer_main_bm
		sp_main.position = Vector3(sdir * 1.12, ph * 0.98, 0.0)
		sp_main.rotation_degrees.z = sdir * 31.0
		sp_main.material_override = ruin_stone_mat
		pillar_piv.add_child(sp_main)

		var sp_tip: MeshInstance3D = MeshInstance3D.new()
		sp_tip.mesh = springer_tip_bm
		sp_tip.position = Vector3(sdir * 2.02, ph * 1.10, 0.0)
		sp_tip.rotation_degrees.z = sdir * 46.0
		sp_tip.material_override = ruin_stone_mat
		pillar_piv.add_child(sp_tip)

		var sp_stub: MeshInstance3D = MeshInstance3D.new()
		sp_stub.mesh = springer_stub_bm
		sp_stub.position = Vector3(-sdir * 0.78, ph * 0.93, 0.0)
		sp_stub.rotation_degrees.z = -sdir * 26.0
		sp_stub.material_override = ruin_stone_mat
		pillar_piv.add_child(sp_stub)

		var b_main: MeshInstance3D = MeshInstance3D.new()
		b_main.mesh = beacon_tall_pm
		b_main.position = Vector3(0.0, ph * 0.94 + 0.62, 0.0)
		b_main.rotation_degrees = Vector3(8.0, 22.0, -6.0 * sdir)
		b_main.material_override = p_cmat
		pillar_piv.add_child(b_main)

		var b_sub: MeshInstance3D = MeshInstance3D.new()
		b_sub.mesh = beacon_sub_pm
		b_sub.position = Vector3(-sdir * 0.30, ph * 0.94 + 0.40, 0.14)
		b_sub.rotation_degrees = Vector3(-12.0, -34.0, 16.0 * sdir)
		b_sub.material_override = p_cmat
		pillar_piv.add_child(b_sub)

	# 2 sunken broken bridge slabs jutting out of the molten lava at (±3.9, -0.42, -10.9)
	var slab_bm: BoxMesh = BoxMesh.new()
	slab_bm.size = Vector3(2.90, 0.46, 1.95)
	var slab_curb_bm: BoxMesh = BoxMesh.new()
	slab_curb_bm.size = Vector3(2.25, 0.22, 0.30)
	var rubble_cm: CylinderMesh = CylinderMesh.new()
	rubble_cm.radial_segments = 6
	rubble_cm.top_radius = 0.88
	rubble_cm.bottom_radius = 1.28
	rubble_cm.height = 0.65
	for sx_sign: float in [-1.0, 1.0]:
		var slab_piv: Node3D = Node3D.new()
		slab_piv.position = Vector3(sx_sign * 3.9, -0.42, -10.9)
		slab_piv.rotation_degrees = Vector3(10.5, sx_sign * 14.0, -sx_sign * 13.5)
		_vista_ruins_root.add_child(slab_piv)

		var slab_mi: MeshInstance3D = MeshInstance3D.new()
		slab_mi.mesh = slab_bm
		slab_mi.material_override = ruin_stone_mat
		slab_piv.add_child(slab_mi)

		var curb_rem: MeshInstance3D = MeshInstance3D.new()
		curb_rem.mesh = slab_curb_bm
		curb_rem.position = Vector3(-0.18 * sx_sign, 0.30, 0.78)
		curb_rem.material_override = ruin_bronze_mat
		slab_piv.add_child(curb_rem)

		var rub_mi: MeshInstance3D = MeshInstance3D.new()
		rub_mi.mesh = rubble_cm
		rub_mi.position = Vector3(sx_sign * 0.85, -0.14, 0.35)
		rub_mi.material_override = basalt_mat
		slab_piv.add_child(rub_mi)


func _build_lanes_and_ember_rails(board: Dictionary) -> void:
	var env: Dictionary = _env_cfg()
	var bridge_tint: Color = Color(str(env.get("bridgeStoneTint", "#C4AC9A")))
	var lane_tint: Color = Color(str(env.get("laneStripTint", "#D4BEA8")))
	var bronze_col: Color = Color(str(env.get("railBronzeColor", "#9A6B3B")))
	var rune_col: Color = Color(str(env.get("railRuneColor", "#38BDF8")))
	var rune_spd: float = float(env.get("railRuneSpeed", 1.2))
	var rune_int: float = float(env.get("railRuneIntensity", 1.65))

	var half_w: float = float(board.get("halfWidth", 1.55))
	var strip_w: float = minf(2.58, 2.0 * half_w)
	var lane_mat: StandardMaterial3D = _stone_mat(lane_tint, Vector3(8.5, 0.92, 1.0))
	lane_mat.roughness = 0.76
	_lane_strip_mat = lane_mat
	for i: int in range(LaneSpace.LANES.size()):
		var lane_z: float = LaneSpace.LANES[i]
		var strip: MeshInstance3D = MeshInstance3D.new()
		strip.name = "LaneStrip_%d" % i
		var pm: PlaneMesh = PlaneMesh.new()
		pm.size = Vector2(28.5, strip_w)
		strip.mesh = pm
		strip.position = Vector3(0.0, 0.018, lane_z)
		strip.material_override = lane_mat
		add_child(strip)

	# 4 Raised Bronze-and-Glowing-Rune Divider Rails + periodic bronze rivet studs
	var bronze_mat: StandardMaterial3D = StandardMaterial3D.new()
	bronze_mat.albedo_color = bronze_col
	bronze_mat.metallic = 0.55
	bronze_mat.roughness = 0.44
	_rail_bronze_mat = bronze_mat

	# 6 flush transverse stone-and-bronze keystone cross-ribs breaking the 33m floor into 7 architectural bridge bays
	_bridge_rib_mat = _stone_mat(bridge_tint.lightened(0.06), Vector3(0.45, 4.2, 1.0))
	_bridge_rib_mat.roughness = 0.74
	var rib_stone_bm: BoxMesh = BoxMesh.new()
	rib_stone_bm.size = Vector3(0.56, 0.022, 14.24)
	var rib_bronze_bm: BoxMesh = BoxMesh.new()
	rib_bronze_bm.size = Vector3(0.15, 0.025, 14.12)
	var rib_edge_key_bm: BoxMesh = BoxMesh.new()
	rib_edge_key_bm.size = Vector3(0.84, 0.44, 0.44)
	var rib_edge_cap_bm: BoxMesh = BoxMesh.new()
	rib_edge_cap_bm.size = Vector3(0.66, 0.08, 0.48)
	var rib_rail_collar_bm: BoxMesh = BoxMesh.new()
	rib_rail_collar_bm.size = Vector3(0.68, 0.24, 0.52)

	var rail_zs: Array[float] = [-6.85, -2.4, 2.4, 6.85]
	for rib_x: float in [-11.45, -6.4, -2.7, 2.7, 6.4, 11.45]:
		var r_stone: MeshInstance3D = MeshInstance3D.new()
		r_stone.mesh = rib_stone_bm
		r_stone.position = Vector3(rib_x, 0.012, 0.0)
		r_stone.material_override = _bridge_rib_mat
		add_child(r_stone)

		var r_tie: MeshInstance3D = MeshInstance3D.new()
		r_tie.mesh = rib_bronze_bm
		r_tie.position = Vector3(rib_x, 0.014, 0.0)
		r_tie.material_override = bronze_mat
		add_child(r_tie)

		for kz: float in [-7.20, 7.20]:
			var r_key: MeshInstance3D = MeshInstance3D.new()
			r_key.mesh = rib_edge_key_bm
			r_key.position = Vector3(rib_x, -0.06, kz)
			r_key.material_override = _bridge_rib_mat
			add_child(r_key)

			var r_kcap: MeshInstance3D = MeshInstance3D.new()
			r_kcap.mesh = rib_edge_cap_bm
			r_kcap.position = Vector3(rib_x, 0.17, kz)
			r_kcap.material_override = bronze_mat
			add_child(r_kcap)

		for rz_c: float in rail_zs:
			var r_col: MeshInstance3D = MeshInstance3D.new()
			r_col.mesh = rib_rail_collar_bm
			r_col.position = Vector3(rib_x, 0.12, rz_c)
			r_col.material_override = bronze_mat
			add_child(r_col)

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
	_rail_conduit_mat = conduit_mat

	var stud_mesh: CylinderMesh = CylinderMesh.new()
	stud_mesh.top_radius = 0.14
	stud_mesh.bottom_radius = 0.17
	stud_mesh.height = 0.10
	stud_mesh.radial_segments = 6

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

	# Subtle glowing Aether center line across the 3 lanes (x = 0) + Carved Mid-Bridge Aether Clash Seal
	var center_line: MeshInstance3D = MeshInstance3D.new()
	var clm: BoxMesh = BoxMesh.new()
	clm.size = Vector3(0.20, 0.028, 13.6)
	center_line.mesh = clm
	center_line.position = Vector3(0.0, 0.024, 0.0)
	var cl_mat: StandardMaterial3D = StandardMaterial3D.new()
	cl_mat.albedo_color = Color(0.98, 0.78, 0.30, 0.48)
	cl_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cl_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	center_line.material_override = cl_mat
	_center_line_mat = cl_mat
	add_child(center_line)

	_build_mid_bridge_clash_seal(bronze_mat, rune_col)


func _build_mid_bridge_clash_seal(bronze_mat: StandardMaterial3D, rune_col: Color) -> void:
	var seal: Node3D = Node3D.new()
	seal.name = "MidBridgeClashSeal"
	seal.position = Vector3(0.0, 0.020, 0.0)
	add_child(seal)

	# Carved dark basalt stone inlay disc flush in the center lane stone deck
	var inlay: MeshInstance3D = MeshInstance3D.new()
	var icm: CylinderMesh = CylinderMesh.new()
	icm.radial_segments = 16
	icm.top_radius = 1.44
	icm.bottom_radius = 1.48
	icm.height = 0.022
	inlay.mesh = icm
	var imat: StandardMaterial3D = StandardMaterial3D.new()
	imat.albedo_color = Color("#241D26")
	imat.roughness = 0.80
	imat.metallic = 0.25
	inlay.material_override = imat
	seal.add_child(inlay)

	# Beveled antique bronze outer ring + 4 cardinal clash compass points
	var outer_rim: MeshInstance3D = MeshInstance3D.new()
	var rtm: TorusMesh = TorusMesh.new()
	rtm.inner_radius = 1.28
	rtm.outer_radius = 1.45
	rtm.rings = 24
	rtm.ring_segments = 6
	outer_rim.mesh = rtm
	outer_rim.scale = Vector3(1.0, 0.16, 1.0)
	outer_rim.position = Vector3(0.0, 0.014, 0.0)
	outer_rim.material_override = bronze_mat
	seal.add_child(outer_rim)

	var point_pm: PrismMesh = PrismMesh.new()
	point_pm.size = Vector3(0.46, 0.44, 0.032)
	for pi: int in range(4):
		var pang: float = float(pi) * (TAU / 4.0)
		var pt: MeshInstance3D = MeshInstance3D.new()
		pt.mesh = point_pm
		pt.position = Vector3(cos(pang) * 1.54, 0.014, sin(pang) * 1.54)
		pt.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		pt.rotation.y = -pang - PI * 0.5
		pt.material_override = bronze_mat
		seal.add_child(pt)

	# Glowing Aether Clash Rune Ring inside the seal
	var rune_disc: MeshInstance3D = MeshInstance3D.new()
	var rpm: PlaneMesh = PlaneMesh.new()
	rpm.size = Vector2(2.44, 2.44)
	rune_disc.mesh = rpm
	rune_disc.position = Vector3(0.0, 0.015, 0.0)
	var ret_sh: Shader = load(SH_TACTICAL_RETICLE) as Shader if ResourceLoader.exists(SH_TACTICAL_RETICLE) else null
	if ret_sh != null:
		var rsm: ShaderMaterial = ShaderMaterial.new()
		rsm.shader = ret_sh
		rsm.set_shader_parameter("reticle_mode", 1)
		rsm.set_shader_parameter("reticle_color", Color(0.98, 0.80, 0.22, 0.52))
		rsm.set_shader_parameter("dir_sign", 0.0)
		rsm.set_shader_parameter("intensity", 1.35)
		rune_disc.material_override = rsm
		_clash_seal_reticle_mat = rsm
	else:
		var rfb: StandardMaterial3D = StandardMaterial3D.new()
		rfb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rfb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rfb.albedo_color = Color(0.98, 0.80, 0.22, 0.52)
		rune_disc.material_override = rfb
		_clash_seal_reticle_mat = rfb
	seal.add_child(rune_disc)

	# Central carved Aether diamond star crest flush on the stone
	var gem_mat: StandardMaterial3D = StandardMaterial3D.new()
	gem_mat.albedo_color = rune_col.lightened(0.25)
	gem_mat.emission_enabled = true
	gem_mat.emission = rune_col
	gem_mat.emission_energy_multiplier = 1.85
	gem_mat.metallic = 0.35
	gem_mat.roughness = 0.18
	_clash_seal_gem_mat = gem_mat

	var center_gem: MeshInstance3D = MeshInstance3D.new()
	var gsm: CylinderMesh = CylinderMesh.new()
	gsm.radial_segments = 6
	gsm.top_radius = 0.26
	gsm.bottom_radius = 0.34
	gsm.height = 0.036
	center_gem.mesh = gsm
	center_gem.position = Vector3(0.0, 0.018, 0.0)
	center_gem.material_override = gem_mat
	seal.add_child(center_gem)

	# Smaller outer lane center-line bronze clash medallions at z = -4.6 and z = +4.6
	var mini_cm: CylinderMesh = CylinderMesh.new()
	mini_cm.radial_segments = 8
	mini_cm.top_radius = 0.44
	mini_cm.bottom_radius = 0.48
	mini_cm.height = 0.022
	var mini_gem_cm: CylinderMesh = CylinderMesh.new()
	mini_gem_cm.radial_segments = 6
	mini_gem_cm.top_radius = 0.18
	mini_gem_cm.bottom_radius = 0.22
	mini_gem_cm.height = 0.030
	for side_z: float in [LaneSpace.LANES[0], LaneSpace.LANES[2]]:
		var m_base: MeshInstance3D = MeshInstance3D.new()
		m_base.mesh = mini_cm
		m_base.position = Vector3(0.0, 0.004, side_z)
		m_base.material_override = bronze_mat
		seal.add_child(m_base)

		var m_gem: MeshInstance3D = MeshInstance3D.new()
		m_gem.mesh = mini_gem_cm
		m_gem.position = Vector3(0.0, 0.012, side_z)
		m_gem.material_override = gem_mat
		seal.add_child(m_gem)


func _build_deploy_stone_arrows() -> void:
	# 3D Inlaid Runic Spawn Portals on Ally left (x = -11.45) + subtle Dark-Iron/Crimson Enemy Waystones on right (x = +11.45)
	var env: Dictionary = _env_cfg()
	var bronze_col: Color = Color(str(env.get("railBronzeColor", "#9A6B3B")))
	var crys_ally: Color = Color(str(env.get("crystalAllyColor", "#38BDF8")))
	var crys_enemy: Color = Color(str(env.get("crystalEnemyColor", "#FB7185")))
	var spawn_portal_glow: float = float(env.get("spawnPortalGlow", 1.55))

	var obsidian_ally_mat: StandardMaterial3D = StandardMaterial3D.new()
	obsidian_ally_mat.albedo_color = Color("#1B1624")
	obsidian_ally_mat.roughness = 0.36
	obsidian_ally_mat.metallic = 0.28

	var obsidian_enemy_mat: StandardMaterial3D = StandardMaterial3D.new()
	obsidian_enemy_mat.albedo_color = Color("#19131C")
	obsidian_enemy_mat.roughness = 0.42
	obsidian_enemy_mat.metallic = 0.32

	var ally_bezel_mat: StandardMaterial3D = _rail_bronze_mat if _rail_bronze_mat != null else StandardMaterial3D.new()
	if _rail_bronze_mat == null:
		ally_bezel_mat.albedo_color = bronze_col
		ally_bezel_mat.metallic = 0.58
		ally_bezel_mat.roughness = 0.38

	var enemy_iron_mat: StandardMaterial3D = StandardMaterial3D.new()
	enemy_iron_mat.albedo_color = bronze_col.darkened(0.38).lerp(Color("#4A252D"), 0.35)
	enemy_iron_mat.metallic = 0.68
	enemy_iron_mat.roughness = 0.42

	_ally_portal_core_mat = StandardMaterial3D.new()
	_ally_portal_core_mat.albedo_color = crys_ally.lightened(0.28)
	_ally_portal_core_mat.emission_enabled = true
	_ally_portal_core_mat.emission = crys_ally
	_ally_portal_core_mat.emission_energy_multiplier = 1.45 * spawn_portal_glow
	_ally_portal_core_mat.metallic = 0.32
	_ally_portal_core_mat.roughness = 0.18

	_enemy_portal_core_mat = StandardMaterial3D.new()
	_enemy_portal_core_mat.albedo_color = crys_enemy.lightened(0.15)
	_enemy_portal_core_mat.emission_enabled = true
	_enemy_portal_core_mat.emission = crys_enemy
	_enemy_portal_core_mat.emission_energy_multiplier = 1.45 * spawn_portal_glow * 0.65
	_enemy_portal_core_mat.metallic = 0.32
	_enemy_portal_core_mat.roughness = 0.24

	var disc_cm: CylinderMesh = CylinderMesh.new()
	disc_cm.radial_segments = 20
	disc_cm.top_radius = 1.06
	disc_cm.bottom_radius = 1.12
	disc_cm.height = 0.024

	var rim_tm: TorusMesh = TorusMesh.new()
	rim_tm.inner_radius = 0.93
	rim_tm.outer_radius = 1.10
	rim_tm.rings = 24
	rim_tm.ring_segments = 6

	var clasp_bm: BoxMesh = BoxMesh.new()
	clasp_bm.size = Vector3(0.22, 0.048, 0.16)

	var portal_pm: PlaneMesh = PlaneMesh.new()
	portal_pm.size = Vector2(1.86, 1.86)

	var bezel_shaft_bm: BoxMesh = BoxMesh.new()
	bezel_shaft_bm.size = Vector3(0.72, 0.036, 0.30)
	var bezel_tip_pm: PrismMesh = PrismMesh.new()
	bezel_tip_pm.size = Vector3(0.68, 0.58, 0.042)

	var core_shaft_bm: BoxMesh = BoxMesh.new()
	core_shaft_bm.size = Vector3(0.56, 0.046, 0.13)
	var core_tip_pm: PrismMesh = PrismMesh.new()
	core_tip_pm.size = Vector3(0.42, 0.38, 0.050)
	var tail_gem_cm: CylinderMesh = CylinderMesh.new()
	tail_gem_cm.radial_segments = 4
	tail_gem_cm.top_radius = 0.10
	tail_gem_cm.bottom_radius = 0.14
	tail_gem_cm.height = 0.052

	var ret_sh: Shader = load(SH_TACTICAL_RETICLE) as Shader if ResourceLoader.exists(SH_TACTICAL_RETICLE) else null

	for side_idx: int in [0, 1]:
		var is_ally: bool = (side_idx == 0)
		var portal_x: float = -11.45 if is_ally else 11.45
		var flow_sign: float = 1.0 if is_ally else -1.0
		var obs_mat: StandardMaterial3D = obsidian_ally_mat if is_ally else obsidian_enemy_mat
		var bzl_mat: StandardMaterial3D = ally_bezel_mat if is_ally else enemy_iron_mat
		var core_mat: StandardMaterial3D = _ally_portal_core_mat if is_ally else _enemy_portal_core_mat
		var p_col: Color = Color(crys_ally.r, crys_ally.g, crys_ally.b, 0.62) if is_ally else Color(crys_enemy.r, crys_enemy.g, crys_enemy.b, 0.46)
		var p_int: float = spawn_portal_glow if is_ally else (spawn_portal_glow * 0.65)

		var portal_disc_mat: Material = null
		if ret_sh != null:
			var psm: ShaderMaterial = ShaderMaterial.new()
			psm.shader = ret_sh
			psm.set_shader_parameter("reticle_mode", 1)
			psm.set_shader_parameter("reticle_color", p_col)
			psm.set_shader_parameter("dir_sign", flow_sign)
			psm.set_shader_parameter("intensity", p_int)
			portal_disc_mat = psm
		else:
			var pfb: StandardMaterial3D = StandardMaterial3D.new()
			pfb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			pfb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			pfb.albedo_color = Color(p_col.r, p_col.g, p_col.b, 0.34 if is_ally else 0.22)
			portal_disc_mat = pfb

		if is_ally:
			_ally_portal_mats.append(portal_disc_mat)
		else:
			_enemy_portal_mats.append(portal_disc_mat)

		for lane_i: int in range(LaneSpace.LANES.size()):
			var lz: float = LaneSpace.LANES[lane_i]
			var holder: Node3D = Node3D.new()
			holder.name = ("AllySpawnPortal_%d" if is_ally else "EnemyWaystone_%d") % lane_i
			holder.position = Vector3(portal_x, 0.026, lz)
			add_child(holder)

			var disc: MeshInstance3D = MeshInstance3D.new()
			disc.mesh = disc_cm
			disc.material_override = obs_mat
			holder.add_child(disc)

			var rim: MeshInstance3D = MeshInstance3D.new()
			rim.mesh = rim_tm
			rim.scale = Vector3(1.0, 0.24, 1.0)
			rim.position = Vector3(0.0, 0.015, 0.0)
			rim.material_override = bzl_mat
			holder.add_child(rim)

			for ci: int in range(4):
				var cang: float = float(ci) * (TAU / 4.0)
				var clasp: MeshInstance3D = MeshInstance3D.new()
				clasp.mesh = clasp_bm
				clasp.position = Vector3(cos(cang) * 1.04, 0.018, sin(cang) * 1.04)
				clasp.rotation.y = -cang
				clasp.material_override = bzl_mat
				holder.add_child(clasp)

			var p_disc: MeshInstance3D = MeshInstance3D.new()
			p_disc.mesh = portal_pm
			p_disc.position = Vector3(0.0, 0.016, 0.0)
			p_disc.material_override = portal_disc_mat
			holder.add_child(p_disc)

			var b_shaft: MeshInstance3D = MeshInstance3D.new()
			b_shaft.mesh = bezel_shaft_bm
			b_shaft.position = Vector3(-0.18 * flow_sign, 0.024, 0.0)
			b_shaft.material_override = bzl_mat
			holder.add_child(b_shaft)

			var b_tip: MeshInstance3D = MeshInstance3D.new()
			b_tip.mesh = bezel_tip_pm
			b_tip.rotation_degrees = Vector3(90.0, 0.0, -90.0 * flow_sign)
			b_tip.position = Vector3(0.32 * flow_sign, 0.025, 0.0)
			b_tip.material_override = bzl_mat
			holder.add_child(b_tip)

			var c_shaft: MeshInstance3D = MeshInstance3D.new()
			c_shaft.mesh = core_shaft_bm
			c_shaft.position = Vector3(-0.16 * flow_sign, 0.028, 0.0)
			c_shaft.material_override = core_mat
			holder.add_child(c_shaft)

			var c_tip: MeshInstance3D = MeshInstance3D.new()
			c_tip.mesh = core_tip_pm
			c_tip.rotation_degrees = Vector3(90.0, 0.0, -90.0 * flow_sign)
			c_tip.position = Vector3(0.29 * flow_sign, 0.029, 0.0)
			c_tip.material_override = core_mat
			holder.add_child(c_tip)

			var t_gem: MeshInstance3D = MeshInstance3D.new()
			t_gem.mesh = tail_gem_cm
			t_gem.position = Vector3(-0.54 * flow_sign, 0.028, 0.0)
			t_gem.material_override = core_mat
			holder.add_child(t_gem)


func _build_castle_bastions_and_braziers(_board: Dictionary) -> void:
	var env: Dictionary = _env_cfg()
	var torch_col: Color = Color(str(env.get("torchFlameColor", "#FB923C")))
	var torch_energy: float = float(env.get("torchLightEnergy", 2.2))
	_torch_base_energy = torch_energy
	var ember_cnt: int = int(env.get("torchEmberCount", 5))
	var bronze_col: Color = Color(str(env.get("railBronzeColor", "#9A6B3B")))
	var cliff_tint: Color = Color(str(env.get("cliffTint", "#4A3835")))
	var crys_ally: Color = Color(str(env.get("crystalAllyColor", "#38BDF8")))
	var crys_enemy: Color = Color(str(env.get("crystalEnemyColor", "#FB7185")))
	var batt_enabled: bool = bool(env.get("battlementsEnabled", true))
	var turrets_enabled: bool = bool(env.get("bastionTurretsEnabled", true))
	var bastion_portal_glow: float = float(env.get("bastionPortalGlow", 1.45))
	var low_q: bool = Session != null and str(Session.get_settings().get("quality", "high")) == "low"

	var bastion_wall_mat: StandardMaterial3D = _wall_pbr_mat(Color("#5C4C45"), Vector3(2.2, 1.4, 1.0))
	var pilaster_stone_mat: StandardMaterial3D = _wall_pbr_mat(Color("#66544C"), Vector3(1.1, 2.4, 1.0))
	var voussoir_stone_mat: StandardMaterial3D = _wall_pbr_mat(cliff_tint.lightened(0.20), Vector3(0.8, 0.8, 1.0))
	var merlon_stone_mat: StandardMaterial3D = _wall_pbr_mat(cliff_tint.lightened(0.22), Vector3(1.0, 1.0, 1.0))
	var turret_stone_mat: StandardMaterial3D = _wall_pbr_mat(Color("#564741"), Vector3(3.0, 2.2, 1.0))
	var brazier_stone_mat: StandardMaterial3D = _wall_pbr_mat(Color("#574842"), Vector3(2.0, 1.2, 1.0))
	var bronze_trim_mat: StandardMaterial3D = StandardMaterial3D.new()
	bronze_trim_mat.albedo_color = bronze_col
	bronze_trim_mat.metallic = 0.60
	bronze_trim_mat.roughness = 0.38

	var iron_portcullis_mat: StandardMaterial3D = StandardMaterial3D.new()
	iron_portcullis_mat.albedo_color = Color("#1E222D")
	iron_portcullis_mat.metallic = 0.78
	iron_portcullis_mat.roughness = 0.32

	var slate_spire_mat: StandardMaterial3D = StandardMaterial3D.new()
	slate_spire_mat.albedo_color = Color("#343240").lerp(bronze_col, 0.28)
	slate_spire_mat.metallic = 0.52
	slate_spire_mat.roughness = 0.44

	var slit_recess_mat: StandardMaterial3D = StandardMaterial3D.new()
	slit_recess_mat.albedo_color = Color("#120E18")
	slit_recess_mat.roughness = 0.92

	_ally_turret_slit_mat = StandardMaterial3D.new()
	_ally_turret_slit_mat.albedo_color = crys_ally.lightened(0.25)
	_ally_turret_slit_mat.emission_enabled = true
	_ally_turret_slit_mat.emission = crys_ally
	_ally_turret_slit_mat.emission_energy_multiplier = 1.45 * maxf(0.4, bastion_portal_glow)

	_enemy_turret_slit_mat = StandardMaterial3D.new()
	_enemy_turret_slit_mat.albedo_color = crys_enemy.lightened(0.20)
	_enemy_turret_slit_mat.emission_enabled = true
	_enemy_turret_slit_mat.emission = crys_enemy
	_enemy_turret_slit_mat.emission_energy_multiplier = 1.45 * maxf(0.4, bastion_portal_glow)

	_bastion_crenellations_root = Node3D.new()
	_bastion_crenellations_root.name = "BastionCurtainCrenellations"
	_bastion_crenellations_root.visible = batt_enabled
	add_child(_bastion_crenellations_root)

	_bastion_turrets_root = Node3D.new()
	_bastion_turrets_root.name = "BastionWatchTurrets"
	_bastion_turrets_root.visible = turrets_enabled
	add_child(_bastion_turrets_root)

	var portal_sh: Shader = load(SH_ARCANE_PORTAL) as Shader if ResourceLoader.exists(SH_ARCANE_PORTAL) else null

	# Shared Curtain Wall & Gatehouse Meshes
	var wall_wing_bm: BoxMesh = BoxMesh.new()
	wall_wing_bm.size = Vector3(2.2, 2.8, 6.05)
	var wall_back_bm: BoxMesh = BoxMesh.new()
	wall_back_bm.size = Vector3(1.7, 2.8, 3.2)

	var pilaster_bm: BoxMesh = BoxMesh.new()
	pilaster_bm.size = Vector3(0.62, 3.60, 0.72)
	var pilaster_step_bm: BoxMesh = BoxMesh.new()
	pilaster_step_bm.size = Vector3(0.76, 0.40, 0.82)
	var plinth_band_bm: BoxMesh = BoxMesh.new()
	plinth_band_bm.size = Vector3(0.78, 0.14, 0.86)
	var impost_band_bm: BoxMesh = BoxMesh.new()
	impost_band_bm.size = Vector3(0.74, 0.14, 0.82)

	var voussoir_bm: BoxMesh = BoxMesh.new()
	voussoir_bm.size = Vector3(0.46, 0.36, 0.76)
	var voussoir_trim_bm: BoxMesh = BoxMesh.new()
	voussoir_trim_bm.size = Vector3(0.48, 0.075, 0.80)
	var keystone_pm: PrismMesh = PrismMesh.new()
	keystone_pm.size = Vector3(0.52, 0.48, 0.84)

	var port_vbar_bm: BoxMesh = BoxMesh.new()
	port_vbar_bm.size = Vector3(0.085, 1.60, 0.085)
	var port_spike_pm: PrismMesh = PrismMesh.new()
	port_spike_pm.size = Vector3(0.13, 0.26, 0.13)
	var port_hbar_bm: BoxMesh = BoxMesh.new()
	port_hbar_bm.size = Vector3(2.86, 0.10, 0.105)

	var portal_qm: QuadMesh = QuadMesh.new()
	portal_qm.size = Vector2(2.96, 3.44)

	var cw_merlon_bm: BoxMesh = BoxMesh.new()
	cw_merlon_bm.size = Vector3(0.66, 0.50, 0.74)
	var cw_coping_bm: BoxMesh = BoxMesh.new()
	cw_coping_bm.size = Vector3(0.74, 0.09, 0.82)

	var tur_shaft_cm: CylinderMesh = CylinderMesh.new()
	tur_shaft_cm.radial_segments = 8
	tur_shaft_cm.bottom_radius = 1.16
	tur_shaft_cm.top_radius = 1.00
	tur_shaft_cm.height = 3.55

	var tur_corbel_cm: CylinderMesh = CylinderMesh.new()
	tur_corbel_cm.radial_segments = 8
	tur_corbel_cm.bottom_radius = 1.01
	tur_corbel_cm.top_radius = 1.14
	tur_corbel_cm.height = 0.12

	var tur_parapet_cm: CylinderMesh = CylinderMesh.new()
	tur_parapet_cm.radial_segments = 8
	tur_parapet_cm.bottom_radius = 1.13
	tur_parapet_cm.top_radius = 1.15
	tur_parapet_cm.height = 0.16

	var tur_merlon_bm: BoxMesh = BoxMesh.new()
	tur_merlon_bm.size = Vector3(0.42, 0.34, 0.24)
	var tur_merlon_cap_bm: BoxMesh = BoxMesh.new()
	tur_merlon_cap_bm.size = Vector3(0.46, 0.06, 0.28)

	var tur_spire_cm: CylinderMesh = CylinderMesh.new()
	tur_spire_cm.radial_segments = 8
	tur_spire_cm.bottom_radius = 0.94
	tur_spire_cm.top_radius = 0.06
	tur_spire_cm.height = 0.68

	var slit_recess_bm: BoxMesh = BoxMesh.new()
	slit_recess_bm.size = Vector3(0.24, 0.96, 0.10)
	var slit_glow_bm: BoxMesh = BoxMesh.new()
	slit_glow_bm.size = Vector3(0.10, 0.80, 0.12)

	var bowl_rim_tm: TorusMesh = TorusMesh.new()
	bowl_rim_tm.inner_radius = 0.62
	bowl_rim_tm.outer_radius = 0.78
	bowl_rim_tm.rings = 18
	bowl_rim_tm.ring_segments = 6

	var pennant_qm: QuadMesh = QuadMesh.new()
	pennant_qm.size = Vector2(1.14, 2.16)
	var rod_cm: CylinderMesh = CylinderMesh.new()
	rod_cm.radial_segments = 8
	rod_cm.top_radius = 0.045
	rod_cm.bottom_radius = 0.045
	rod_cm.height = 1.36

	var arch_steps: Array[Array] = [
		[1.56, 2.98, 22.0],
		[1.24, 3.34, 38.0],
		[0.82, 3.64, 52.0],
		[0.38, 3.84, 66.0],
	]

	for side_dir: float in [-1.0, 1.0]:
		var is_ally_side: bool = (side_dir < 0.0)
		var side_idx: int = 0 if is_ally_side else 1

		# Split curtain wall into left/right wings + recessed gatehouse back wall so the central archway alcove is open
		for wz_wing: float in [-4.575, 4.575]:
			var wall_wing: MeshInstance3D = MeshInstance3D.new()
			wall_wing.mesh = wall_wing_bm
			wall_wing.position = Vector3(side_dir * 15.6, 1.1, wz_wing)
			wall_wing.material_override = bastion_wall_mat
			add_child(wall_wing)

		var wall_back: MeshInstance3D = MeshInstance3D.new()
		wall_back.mesh = wall_back_bm
		wall_back.position = Vector3(side_dir * 15.85, 1.1, 0.0)
		wall_back.material_override = bastion_wall_mat
		add_child(wall_back)

		# 3D Bastion Gatehouse Portcullis Archway & Dimensional Sanctum Portal
		var gatehouse: Node3D = Node3D.new()
		gatehouse.name = "BastionGatehouse_%d" % side_idx
		gatehouse.position = Vector3(side_dir * 14.62, 0.0, 0.0)
		gatehouse.rotation.y = -side_dir * PI * 0.5
		add_child(gatehouse)

		for px_sgn: float in [-1.0, 1.0]:
			var pil_x: float = px_sgn * 1.82
			var pilaster: MeshInstance3D = MeshInstance3D.new()
			pilaster.mesh = pilaster_bm
			pilaster.position = Vector3(pil_x, 1.80, 0.0)
			pilaster.material_override = pilaster_stone_mat
			gatehouse.add_child(pilaster)

			var pil_step: MeshInstance3D = MeshInstance3D.new()
			pil_step.mesh = pilaster_step_bm
			pil_step.position = Vector3(pil_x, 0.20, 0.0)
			pil_step.material_override = voussoir_stone_mat
			gatehouse.add_child(pil_step)

			var plinth_band: MeshInstance3D = MeshInstance3D.new()
			plinth_band.mesh = plinth_band_bm
			plinth_band.position = Vector3(pil_x, 0.42, 0.0)
			plinth_band.material_override = bronze_trim_mat
			gatehouse.add_child(plinth_band)

			var impost_band: MeshInstance3D = MeshInstance3D.new()
			impost_band.mesh = impost_band_bm
			impost_band.position = Vector3(pil_x, 2.88, 0.0)
			impost_band.material_override = bronze_trim_mat
			gatehouse.add_child(impost_band)

			for vi: int in range(arch_steps.size()):
				var vspec: Array = arch_steps[vi]
				var vx: float = px_sgn * float(vspec[0])
				var vy: float = float(vspec[1])
				var vrot: float = -px_sgn * float(vspec[2])

				var voussoir: MeshInstance3D = MeshInstance3D.new()
				voussoir.mesh = voussoir_bm
				voussoir.position = Vector3(vx, vy, 0.02)
				voussoir.rotation_degrees.z = vrot
				voussoir.material_override = voussoir_stone_mat if (vi % 2 == 0) else pilaster_stone_mat
				gatehouse.add_child(voussoir)

				var v_trim: MeshInstance3D = MeshInstance3D.new()
				v_trim.mesh = voussoir_trim_bm
				v_trim.position = Vector3(vx, vy + 0.16, 0.02)
				v_trim.rotation_degrees.z = vrot
				v_trim.material_override = bronze_trim_mat
				gatehouse.add_child(v_trim)

		var keystone: MeshInstance3D = MeshInstance3D.new()
		keystone.mesh = keystone_pm
		keystone.position = Vector3(0.0, 3.96, 0.06)
		keystone.rotation_degrees.z = 180.0
		keystone.material_override = bronze_trim_mat
		gatehouse.add_child(keystone)

		# Forged Iron Portcullis Grille raised partway (y = 1.85..3.45, spikes at y = 1.72)
		for bx_port: float in [-1.08, -0.54, 0.0, 0.54, 1.08]:
			var vbar: MeshInstance3D = MeshInstance3D.new()
			vbar.mesh = port_vbar_bm
			vbar.position = Vector3(bx_port, 2.65, 0.10)
			vbar.material_override = iron_portcullis_mat
			gatehouse.add_child(vbar)

			var spike: MeshInstance3D = MeshInstance3D.new()
			spike.mesh = port_spike_pm
			spike.position = Vector3(bx_port, 1.72, 0.10)
			spike.rotation_degrees.z = 180.0
			spike.material_override = iron_portcullis_mat
			gatehouse.add_child(spike)

		for hy_port: float in [2.04, 2.84]:
			var hbar: MeshInstance3D = MeshInstance3D.new()
			hbar.mesh = port_hbar_bm
			hbar.position = Vector3(0.0, hy_port, 0.10)
			hbar.material_override = iron_portcullis_mat
			gatehouse.add_child(hbar)

		# Dimensional Sanctum Portal Plane
		var p_primary: Color = Color("#0284C7") if is_ally_side else Color("#DC2626")
		var p_accent: Color = Color("#7DD3FC") if is_ally_side else Color("#FB923C")
		var gate_pmat: Material = null
		if portal_sh != null:
			var gsm: ShaderMaterial = ShaderMaterial.new()
			gsm.shader = portal_sh
			gsm.set_shader_parameter("portal_primary", p_primary)
			gsm.set_shader_parameter("portal_accent", p_accent)
			gsm.set_shader_parameter("void_color", Color(0.03, 0.02, 0.07, 0.96))
			gsm.set_shader_parameter("swirl_speed", 1.35)
			gsm.set_shader_parameter("glow_intensity", bastion_portal_glow)
			gate_pmat = gsm
		else:
			var gfb: StandardMaterial3D = StandardMaterial3D.new()
			gfb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			gfb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			gfb.cull_mode = BaseMaterial3D.CULL_DISABLED
			gfb.albedo_color = Color(p_primary.r, p_primary.g, p_primary.b, 0.88)
			gfb.emission_enabled = true
			gfb.emission = p_accent
			gfb.emission_energy_multiplier = bastion_portal_glow
			gate_pmat = gfb

		if is_ally_side:
			_ally_gate_portal_mat = gate_pmat
		else:
			_enemy_gate_portal_mat = gate_pmat

		var portal_plane: MeshInstance3D = MeshInstance3D.new()
		portal_plane.name = "DimensionalSanctumPortal"
		portal_plane.mesh = portal_qm
		portal_plane.position = Vector3(0.0, 1.82, -0.14)
		portal_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		portal_plane.material_override = gate_pmat
		gatehouse.add_child(portal_plane)

		# Curtain-Wall Crenellations flanking the gatehouse
		for cw_z: float in [-5.85, -4.60, -3.35, 3.35, 4.60, 5.85]:
			var cw_merlon: MeshInstance3D = MeshInstance3D.new()
			cw_merlon.mesh = cw_merlon_bm
			cw_merlon.position = Vector3(side_dir * 14.88, 2.75, cw_z)
			cw_merlon.material_override = merlon_stone_mat
			_bastion_crenellations_root.add_child(cw_merlon)

			var cw_cap: MeshInstance3D = MeshInstance3D.new()
			cw_cap.mesh = cw_coping_bm
			cw_cap.position = Vector3(side_dir * 14.88, 3.04, cw_z)
			cw_cap.material_override = bronze_trim_mat
			_bastion_crenellations_root.add_child(cw_cap)

		# Corner Octagonal Watch-Turrets (2 per side, y_max = 4.40, zero new OmniLight3Ds)
		var slit_mat: StandardMaterial3D = _ally_turret_slit_mat if is_ally_side else _enemy_turret_slit_mat
		for tz: float in [-7.35, 7.35]:
			var turret: Node3D = Node3D.new()
			turret.name = "BastionTurret_%d_%s" % [side_idx, "N" if tz < 0.0 else "S"]
			turret.position = Vector3(side_dir * 15.65, 0.0, tz)
			turret.rotation.y = -side_dir * PI * 0.5
			_bastion_turrets_root.add_child(turret)

			var t_shaft: MeshInstance3D = MeshInstance3D.new()
			t_shaft.mesh = tur_shaft_cm
			t_shaft.position = Vector3(0.0, 1.775, 0.0)
			t_shaft.material_override = turret_stone_mat
			turret.add_child(t_shaft)

			var t_corbel: MeshInstance3D = MeshInstance3D.new()
			t_corbel.mesh = tur_corbel_cm
			t_corbel.position = Vector3(0.0, 3.52, 0.0)
			t_corbel.material_override = bronze_trim_mat
			turret.add_child(t_corbel)

			var t_parapet: MeshInstance3D = MeshInstance3D.new()
			t_parapet.mesh = tur_parapet_cm
			t_parapet.position = Vector3(0.0, 3.63, 0.0)
			t_parapet.material_override = voussoir_stone_mat
			turret.add_child(t_parapet)

			for mi_c: int in range(6):
				var mang: float = float(mi_c) * (TAU / 6.0)
				var mx: float = cos(mang) * 1.02
				var mz: float = sin(mang) * 1.02
				var myaw: float = -mang + PI * 0.5

				var t_merlon: MeshInstance3D = MeshInstance3D.new()
				t_merlon.mesh = tur_merlon_bm
				t_merlon.position = Vector3(mx, 3.84, mz)
				t_merlon.rotation.y = myaw
				t_merlon.material_override = merlon_stone_mat
				turret.add_child(t_merlon)

				var t_mcap: MeshInstance3D = MeshInstance3D.new()
				t_mcap.mesh = tur_merlon_cap_bm
				t_mcap.position = Vector3(mx, 4.03, mz)
				t_mcap.rotation.y = myaw
				t_mcap.material_override = bronze_trim_mat
				turret.add_child(t_mcap)

			var t_spire: MeshInstance3D = MeshInstance3D.new()
			t_spire.mesh = tur_spire_cm
			t_spire.position = Vector3(0.0, 4.06, 0.0)
			t_spire.material_override = slate_spire_mat
			turret.add_child(t_spire)

			# Inward-facing glowing team-colored vertical arrow-slit
			var slit_piv: Node3D = Node3D.new()
			slit_piv.rotation.y = (-0.22 * (-side_dir)) if tz < 0.0 else 0.0
			turret.add_child(slit_piv)

			var slit_recess: MeshInstance3D = MeshInstance3D.new()
			slit_recess.mesh = slit_recess_bm
			slit_recess.position = Vector3(0.0, 2.24, 1.04)
			slit_recess.material_override = slit_recess_mat
			slit_piv.add_child(slit_recess)

			var slit_glow: MeshInstance3D = MeshInstance3D.new()
			slit_glow.mesh = slit_glow_bm
			slit_glow.position = Vector3(0.0, 2.24, 1.06)
			slit_glow.material_override = slit_mat
			slit_piv.add_child(slit_glow)

		# 2 inward-facing heraldic team pennants per side hung on bastion inner wall (visible inside 1280x720)
		var pen_tex_p: String = BANNER_BLUE if is_ally_side else BANNER_RED
		var pen_team_col: Color = Color("#2563EB") if is_ally_side else Color("#DC2626")
		var pen_mat: StandardMaterial3D = StandardMaterial3D.new()
		if ResourceLoader.exists(pen_tex_p):
			pen_mat.albedo_texture = load(pen_tex_p) as Texture2D
			pen_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			pen_mat.alpha_scissor_threshold = 0.35
		else:
			pen_mat.albedo_color = pen_team_col
		pen_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		pen_mat.roughness = 0.62
		pen_mat.emission_enabled = true
		pen_mat.emission = pen_team_col
		pen_mat.emission_energy_multiplier = 0.18

		for pz: float in [-4.6, 4.6]:
			var pennant: MeshInstance3D = MeshInstance3D.new()
			pennant.mesh = pennant_qm
			pennant.position = Vector3(side_dir * 14.42, 2.05, pz)
			pennant.rotation.y = -side_dir * (PI * 0.5)
			pennant.material_override = pen_mat
			add_child(pennant)
			_bastion_pennants.append(pennant)

			var rod: MeshInstance3D = MeshInstance3D.new()
			rod.mesh = rod_cm
			rod.position = Vector3(side_dir * 14.41, 3.12, pz)
			rod.rotation_degrees.x = 90.0
			rod.material_override = bronze_trim_mat
			add_child(rod)

		# Crenellated Castle Gate Pillars & Animated Blazing Braziers along lane entrances
		for bz: float in [-6.85, -2.4, 2.4, 6.85]:
			var bowl: MeshInstance3D = MeshInstance3D.new()
			var cm: CylinderMesh = CylinderMesh.new()
			cm.top_radius = 0.72
			cm.bottom_radius = 0.46
			cm.height = 1.65
			bowl.mesh = cm
			bowl.position = Vector3(side_dir * 14.55, 1.45, bz)
			bowl.material_override = brazier_stone_mat
			add_child(bowl)

			var bowl_rim: MeshInstance3D = MeshInstance3D.new()
			bowl_rim.mesh = bowl_rim_tm
			bowl_rim.scale = Vector3(1.0, 0.32, 1.0)
			bowl_rim.position = Vector3(side_dir * 14.55, 2.26, bz)
			bowl_rim.material_override = bronze_trim_mat
			add_child(bowl_rim)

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
			_torch_lights.append(torch_light)


func _build_banners() -> void:
	var infos: Array[Dictionary] = [
		{ "x": -16.82, "tex": BANNER_BLUE, "tint": Color("#2563EB"), "rot": PI * 0.5 },
		{ "x": 16.82, "tex": BANNER_RED, "tint": Color("#DC2626"), "rot": -PI * 0.5 },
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
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			mat.alpha_scissor_threshold = 0.35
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

	var cui: Dictionary = _combat_ui_cfg()
	var dep_valid_col: Color = _parse_reticle_color(str(cui.get("deployValidColor", "#38BDF8")), 0.52)
	var lh_col: Color = _parse_reticle_color(str(cui.get("laneHighlightColor", "#FACC15")), 0.38)
	var ret_sh: Shader = load(SH_TACTICAL_RETICLE) as Shader if ResourceLoader.exists(SH_TACTICAL_RETICLE) else null

	for i: int in range(LaneSpace.LANES.size()):
		var lz: float = LaneSpace.LANES[i]
		var ov: MeshInstance3D = MeshInstance3D.new()
		ov.name = "DeployZone_%d" % i
		var pm: PlaneMesh = PlaneMesh.new()
		var dz_size: Vector2 = Vector2(zone_w, half_w * 1.9)
		pm.size = dz_size
		ov.mesh = pm
		ov.position = Vector3(center_x, 0.04, lz)
		ov.visible = false
		var d_mat: Material = null
		if ret_sh != null:
			var dsm: ShaderMaterial = ShaderMaterial.new()
			dsm.shader = ret_sh
			dsm.set_shader_parameter("reticle_mode", 0)
			dsm.set_shader_parameter("reticle_color", dep_valid_col)
			dsm.set_shader_parameter("rect_size", dz_size)
			dsm.set_shader_parameter("dir_sign", 1.0)
			d_mat = dsm
		else:
			var dfb: StandardMaterial3D = StandardMaterial3D.new()
			dfb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			dfb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			dfb.albedo_color = dep_valid_col
			d_mat = dfb
		ov.material_override = d_mat
		add_child(ov)
		_deploy_overlays.append(ov)
		_deploy_mats.append(d_mat)

		var lh: MeshInstance3D = MeshInstance3D.new()
		lh.name = "LaneHighlight_%d" % i
		var lpm: PlaneMesh = PlaneMesh.new()
		var lh_size: Vector2 = Vector2(28.0, half_w * 2.0)
		lpm.size = lh_size
		lh.mesh = lpm
		lh.position = Vector3(0.0, 0.035, lz)
		lh.visible = false
		var l_mat: Material = null
		if ret_sh != null:
			var lsm: ShaderMaterial = ShaderMaterial.new()
			lsm.shader = ret_sh
			lsm.set_shader_parameter("reticle_mode", 0)
			lsm.set_shader_parameter("reticle_color", lh_col)
			lsm.set_shader_parameter("rect_size", lh_size)
			lsm.set_shader_parameter("dir_sign", 1.0)
			l_mat = lsm
		else:
			var lfb: StandardMaterial3D = StandardMaterial3D.new()
			lfb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			lfb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			lfb.albedo_color = lh_col
			l_mat = lfb
		lh.material_override = l_mat
		add_child(lh)
		_lane_highlights.append(lh)
		_lane_highlight_mats.append(l_mat)

	_spell_ring = MeshInstance3D.new()
	_spell_ring.name = "SpellPreviewRing"
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = 0.92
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
	var sp_pm: PlaneMesh = PlaneMesh.new()
	sp_pm.size = Vector2(2.0, 2.0)
	_spell_disc.mesh = sp_pm
	_spell_disc.visible = false
	if ret_sh != null:
		var spsm: ShaderMaterial = ShaderMaterial.new()
		spsm.shader = ret_sh
		spsm.set_shader_parameter("reticle_mode", 1)
		spsm.set_shader_parameter("reticle_color", Color(0.22, 0.74, 0.97, 0.58))
		spsm.set_shader_parameter("dir_sign", 0.0)
		_spell_disc_mat = spsm
	else:
		var spfb: StandardMaterial3D = StandardMaterial3D.new()
		spfb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		spfb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_spell_disc_mat = spfb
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

	var ret_sh: Shader = load(SH_TACTICAL_RETICLE) as Shader if ResourceLoader.exists(SH_TACTICAL_RETICLE) else null
	if ret_sh != null:
		var hsm: ShaderMaterial = ShaderMaterial.new()
		hsm.shader = ret_sh
		hsm.set_shader_parameter("reticle_mode", 2)
		hsm.set_shader_parameter("reticle_color", Color(0.22, 0.78, 1.0, 0.76))
		hsm.set_shader_parameter("intensity", 1.32)
		_holo_mat = hsm
	else:
		var hfb: StandardMaterial3D = StandardMaterial3D.new()
		hfb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hfb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hfb.albedo_color = Color(0.22, 0.78, 1.0, 0.62)
		_holo_mat = hfb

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
	_holo_disc_mat.albedo_color = Color(0.22, 0.78, 1.0, 0.14)
	_holo_range_disc.material_override = _holo_disc_mat
	_holo_root.add_child(_holo_range_disc)

	_holo_label = Label3D.new()
	_holo_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_holo_label.no_depth_test = true
	_holo_label.render_priority = 49
	_holo_label.outline_render_priority = 48
	_holo_label.pixel_size = 0.0050
	_holo_label.font_size = 40
	_holo_label.outline_size = 10
	_holo_label.outline_modulate = Color("#090612")
	_holo_label.position = Vector3(0.0, 2.75, 0.0)
	var bold_f: Font = ThemeFactory.font_bold()
	if bold_f != null:
		_holo_label.font = bold_f

	var holo_pill: MeshInstance3D = MeshInstance3D.new()
	holo_pill.name = "PillBg"
	var hp_qm: QuadMesh = QuadMesh.new()
	hp_qm.size = Vector2(3.2, 0.48)
	holo_pill.mesh = hp_qm
	var hp_mat: StandardMaterial3D = StandardMaterial3D.new()
	hp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hp_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	hp_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hp_mat.billboard_keep_scale = true
	hp_mat.no_depth_test = true
	hp_mat.render_priority = 47
	hp_mat.albedo_color = Color(0.035, 0.027, 0.06, 0.94)
	holo_pill.material_override = hp_mat
	_holo_label.add_child(holo_pill)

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


func set_preview_spell_context(spell_id: String, side: int = 0) -> void:
	_preview_spell_id = spell_id
	var sgn: float = 1.0 if side == 0 else -1.0
	_preview_dir_sign = sgn if spell_id in ["wind", "haste"] else 0.0


func show_deploy_zones(visible_flag: bool, valid: bool = true) -> void:
	_deploy_last_valid = valid
	var cui: Dictionary = _combat_ui_cfg()
	var hex: String = str(cui.get("deployValidColor", "#38BDF8")) if valid else str(cui.get("deployInvalidColor", "#EF4444"))
	var col: Color = _parse_reticle_color(hex, 0.52)
	for i: int in range(_deploy_overlays.size()):
		_deploy_overlays[i].visible = visible_flag
		_set_reticle_mat_color(_deploy_mats[i], col)


func highlight_lane(lane: int) -> void:
	var cui: Dictionary = _combat_ui_cfg()
	var lh_col: Color = _parse_reticle_color(str(cui.get("laneHighlightColor", "#FACC15")), 0.38)
	for i: int in range(_lane_highlights.size()):
		_lane_highlights[i].visible = (i == lane)
		if i < _lane_highlight_mats.size():
			_set_reticle_mat_color(_lane_highlight_mats[i], lh_col)


func show_spell_preview(
	world_pos: Vector3,
	radius: float,
	col: Color,
	valid: bool,
	targets: Array = [],
	spell_id: String = "",
) -> void:
	hide_hero_preview()
	var cui: Dictionary = _combat_ui_cfg()
	var invalid_col: Color = Color(str(cui.get("deployInvalidColor", "#EF4444")))
	var tint: Color = col if valid else invalid_col
	var eff_spell: String = spell_id if spell_id != "" else _preview_spell_id
	var dir_s: float = 1.0 if eff_spell in ["wind", "haste"] else _preview_dir_sign

	_spell_ring.visible = true
	_spell_ring.position = Vector3(world_pos.x, 0.058, world_pos.z)
	_spell_ring.scale = Vector3(radius, 0.16, radius)
	_spell_ring_mat.albedo_color = Color(tint.r, tint.g, tint.b, 0.78)

	_spell_disc.visible = true
	_spell_disc.position = Vector3(world_pos.x, 0.045, world_pos.z)
	_spell_disc.scale = Vector3(radius, 1.0, radius)
	if _spell_disc_mat is ShaderMaterial:
		var spsm: ShaderMaterial = _spell_disc_mat as ShaderMaterial
		spsm.set_shader_parameter("reticle_color", Color(tint.r, tint.g, tint.b, 0.58))
		spsm.set_shader_parameter("dir_sign", dir_s)
	elif _spell_disc_mat is StandardMaterial3D:
		(_spell_disc_mat as StandardMaterial3D).albedo_color = Color(tint.r, tint.g, tint.b, 0.26)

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
	_preview_spell_id = ""
	_preview_dir_sign = 0.0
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

	var cui: Dictionary = _combat_ui_cfg()
	var valid_c: Color = _parse_reticle_color(str(cui.get("deployValidColor", "#38BDF8")), 0.78)
	var invalid_c: Color = _parse_reticle_color(str(cui.get("deployInvalidColor", "#EF4444")), 0.68)
	var main_col: Color = Color(1.0, 0.85, 0.25, 0.82) if (valid and has_merge) else (valid_c if valid else invalid_c)
	_set_reticle_mat_color(_holo_mat, main_col)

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
	_holo_label.position = Vector3(0.0, 2.75, 0.0)
	var holo_pill_n: MeshInstance3D = _holo_label.get_node_or_null("PillBg") as MeshInstance3D
	if holo_pill_n != null and holo_pill_n.mesh is QuadMesh:
		var hpw: float = clampf(float(_holo_label.text.length()) * 0.145 + 0.52, 2.0, 5.2)
		(holo_pill_n.mesh as QuadMesh).size = Vector2(hpw, 0.46)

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


static func _basalt_mat(basalt_col: Color, magma_col: Color, ember_glow: float, bounce_strength: float = 1.35) -> Material:
	var sh: Shader = load(SH_BASALT_CLIFF) as Shader if ResourceLoader.exists(SH_BASALT_CLIFF) else null
	if sh != null:
		var sm: ShaderMaterial = ShaderMaterial.new()
		sm.shader = sh
		sm.set_shader_parameter("basalt_color", basalt_col)
		sm.set_shader_parameter("magma_color", magma_col)
		sm.set_shader_parameter("ember_glow", ember_glow)
		sm.set_shader_parameter("bounce_strength", bounce_strength)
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
		[0.0, 0.0, 1.25, 5.15, 3.0, -4.0],
		[-1.08, 0.48, 0.92, 2.85, -7.5, 6.0],
		[1.12, 0.36, 1.00, 4.05, 6.0, 8.0],
		[-0.58, -0.88, 0.80, 2.15, 8.5, -5.0],
		[0.68, -0.78, 0.72, 1.58, -5.5, -9.5],
	]
	for ci: int in range(col_specs.size()):
		var spec: Array = col_specs[ci]
		var cm: CylinderMesh = CylinderMesh.new()
		cm.radial_segments = 6
		var r_base: float = float(spec[2]) * scale_f
		var h_col: float = (float(spec[3]) + float((seed_idx + ci * 2) % 4) * 0.34) * scale_f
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

		# Stepped beveled hexagonal crown cap tier atop primary columns (ci == 0 and ci == 2)
		if ci == 0 or ci == 2:
			var crown_cm: CylinderMesh = CylinderMesh.new()
			crown_cm.radial_segments = 6
			var crown_h: float = (0.46 if ci == 0 else 0.38) * scale_f
			crown_cm.bottom_radius = cm.top_radius * 0.88
			crown_cm.top_radius = cm.top_radius * 0.65
			crown_cm.height = crown_h
			var crown_mi: MeshInstance3D = MeshInstance3D.new()
			crown_mi.mesh = crown_cm
			var step_off: float = (0.055 if ci == 0 else -0.045) * scale_f
			crown_mi.position = Vector3(step_off, h_col * 0.5 + crown_h * 0.42, -step_off * 0.6)
			crown_mi.material_override = mat
			col_mi.add_child(crown_mi)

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
