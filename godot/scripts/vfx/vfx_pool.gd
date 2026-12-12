class_name VfxPool
extends Node3D
## Pooled 3D Shader & Particle Combat VFX for Kora War (Godot 4.7 Mobile):
## - 3D Crescent Sword Slashes (`sword_slash.gdshader`)
## - Arcane Ground Shockwave Runes (`shockwave_rune.gdshader`)
## - Plasma / Solar / Frost Energy Beams (`energy_beam.gdshader`)
## - Hexagonal Fresnel Forcefield Domes (`energy_dome.gdshader`)
## - Swirling Elemental Vortex Pillars (`elemental_pillar.gdshader`)
## - Bespoke Signature Skill Choreography for all 20 Heroes & 8 Spells.

const FONT_BOLD_PATH := "res://assets/fonts/BeVietnamPro-Bold.ttf"
const SH_SLASH := "res://assets/shaders/vfx/sword_slash.gdshader"
const SH_RUNE := "res://assets/shaders/vfx/shockwave_rune.gdshader"
const SH_BEAM := "res://assets/shaders/vfx/energy_beam.gdshader"
const SH_DOME := "res://assets/shaders/vfx/energy_dome.gdshader"
const SH_PILLAR := "res://assets/shaders/vfx/elemental_pillar.gdshader"
const SH_TORNADO := "res://assets/shaders/vfx/wind_tornado.gdshader"
const SH_CRATER := "res://assets/shaders/vfx/molten_crater.gdshader"
const SH_SCORCH := "res://assets/shaders/vfx/ground_scorch.gdshader"
const SH_RETICLE := "res://assets/shaders/vfx/tactical_reticle.gdshader"
const SH_CRYSTAL_SHARD := "res://assets/shaders/env/crystal_shard.gdshader"
const SH_TORCH_FLAME := "res://assets/shaders/env/torch_flame.gdshader"
const BRIDGE_HALF_X: float = 13.85
const BRIDGE_HALF_Z: float = 6.75

var _num_pool: Array[Label3D] = []
var _all_num_labels: Array[Label3D] = []
var _callout_pool: Array[Label3D] = []
var _all_callout_labels: Array[Label3D] = []
var _proj_pool: Array[MeshInstance3D] = []
var _all_projs: Array[MeshInstance3D] = []
var _arrow_pool: Array[Dictionary] = []
var _all_arrows: Array[Dictionary] = []
var _comet_pool: Array[Dictionary] = []
var _all_comets: Array[Dictionary] = []
var _thrown_weapon_pool: Array[Dictionary] = []
var _all_thrown: Array[Dictionary] = []
var _tower_bolt_pool: Array[Dictionary] = []
var _all_tower_bolts: Array[Dictionary] = []
var _spark_pool: Array[CPUParticles3D] = []
var _slash_pool: Array[MeshInstance3D] = []
var _all_slashes: Array[MeshInstance3D] = []
var _rune_pool: Array[MeshInstance3D] = []
var _beam_pool: Array[MeshInstance3D] = []
var _dome_pool: Array[MeshInstance3D] = []
var _pillar_pool: Array[MeshInstance3D] = []
var _debris_pool: Array[MeshInstance3D] = []
var _all_debris: Array[MeshInstance3D] = []
var _burst_pool: Array[CPUParticles3D] = []
var _dust_pool: Array[CPUParticles3D] = []
var _soul_pool: Array[CPUParticles3D] = []
var _scorch_pool: Array[Dictionary] = []
var _active_scorches: Array[Dictionary] = []
var _scorch_seq: int = 0
var _spell_zones: Dictionary = {}
var _transient_spell_fx: Array[Node3D] = []
var _active_callouts: Array[Dictionary] = []
var _hero_callout_last_ms: Dictionary = {}
var _dmg_slot_tracker: Dictionary = {}
var _dot_coalesce_map: Dictionary = {}
var _active_tweens: Array[Tween] = []
var _cached_units_node: Node = null
var _cached_ctrl_node: BattleController = null
var _cached_arena_node: ArenaBuilder = null

var _bold_font: Font = null
static var _shared_merge_orb_mesh: SphereMesh = null
static var _shared_flare_disc_mesh: CylinderMesh = null


static func _get_shared_merge_orb_mesh() -> SphereMesh:
	if _shared_merge_orb_mesh == null:
		_shared_merge_orb_mesh = SphereMesh.new()
		_shared_merge_orb_mesh.radial_segments = 12
		_shared_merge_orb_mesh.rings = 6
		_shared_merge_orb_mesh.radius = 0.24
		_shared_merge_orb_mesh.height = 0.48
	return _shared_merge_orb_mesh


static func _get_shared_flare_disc_mesh() -> CylinderMesh:
	if _shared_flare_disc_mesh == null:
		_shared_flare_disc_mesh = CylinderMesh.new()
		_shared_flare_disc_mesh.radial_segments = 20
		_shared_flare_disc_mesh.top_radius = 1.0
		_shared_flare_disc_mesh.bottom_radius = 1.04
		_shared_flare_disc_mesh.height = 0.018
	return _shared_flare_disc_mesh


static func _merge_origin_color(hero_id: String, new_star: int) -> Color:
	var fallback: Color = Color("#FACC15") if new_star >= 3 else Color("#38BDF8")
	if hero_id == "" or GameData == null:
		return fallback
	var h: Dictionary = GameData.get_hero(hero_id)
	var origin_id: String = str(h.get("origin", "")).strip_edges().to_lower()
	match origin_id:
		"dawn":
			return Color("#FACC15")
		"grove":
			return Color("#34D399")
		"void":
			return Color("#A855F7")
		"frost":
			return Color("#38BDF8")
		"storm":
			return Color("#F59E0B")
	var org: Dictionary = GameData.traits_origins.get(origin_id, {}) as Dictionary
	if org.has("color"):
		return parse_admin_color(org.get("color", fallback), fallback)
	return fallback
var _sh_slash: Shader = null
var _sh_rune: Shader = null
var _sh_beam: Shader = null
var _sh_dome: Shader = null
var _sh_pillar: Shader = null
var _sh_tornado: Shader = null
var _sh_crater: Shader = null
var _sh_scorch: Shader = null
var _sh_reticle: Shader = null
var _sh_crystal: Shader = null
var _sh_torch: Shader = null


func _ready() -> void:
	_bold_font = load(FONT_BOLD_PATH) as Font if ResourceLoader.exists(FONT_BOLD_PATH) else null
	_sh_slash = load(SH_SLASH) as Shader if ResourceLoader.exists(SH_SLASH) else null
	_sh_rune = load(SH_RUNE) as Shader if ResourceLoader.exists(SH_RUNE) else null
	_sh_beam = load(SH_BEAM) as Shader if ResourceLoader.exists(SH_BEAM) else null
	_sh_dome = load(SH_DOME) as Shader if ResourceLoader.exists(SH_DOME) else null
	_sh_pillar = load(SH_PILLAR) as Shader if ResourceLoader.exists(SH_PILLAR) else null
	_sh_tornado = load(SH_TORNADO) as Shader if ResourceLoader.exists(SH_TORNADO) else null
	_sh_crater = load(SH_CRATER) as Shader if ResourceLoader.exists(SH_CRATER) else null
	_sh_scorch = load(SH_SCORCH) as Shader if ResourceLoader.exists(SH_SCORCH) else null
	_sh_reticle = load(SH_RETICLE) as Shader if ResourceLoader.exists(SH_RETICLE) else null
	_sh_crystal = load(SH_CRYSTAL_SHARD) as Shader if ResourceLoader.exists(SH_CRYSTAL_SHARD) else null
	_sh_torch = load(SH_TORCH_FLAME) as Shader if ResourceLoader.exists(SH_TORCH_FLAME) else null
	_init_pools()


func _vfx_cfg() -> Dictionary:
	if GameData == null:
		return {}
	return GameData.content.get("vfx", {}) as Dictionary


func _presentation_cfg() -> Dictionary:
	if GameData == null:
		return {}
	return GameData.presentation()


func _juice_cfg() -> Dictionary:
	var pres: Dictionary = _presentation_cfg()
	var j: Variant = pres.get("juice", {})
	return j as Dictionary if j is Dictionary else {}


func _combat_ui_cfg() -> Dictionary:
	var pres: Dictionary = _presentation_cfg()
	var cui: Variant = pres.get("combatUi", {})
	return cui as Dictionary if cui is Dictionary else {}


func _spell_vfx_cfg(spell_id: String) -> Dictionary:
	var pres: Dictionary = _presentation_cfg()
	var all_sv: Variant = pres.get("spellVfx", {})
	if all_sv is Dictionary:
		var entry: Variant = (all_sv as Dictionary).get(spell_id, {})
		if entry is Dictionary:
			return entry as Dictionary
	return {}


func _track_tween(tw: Tween) -> Tween:
	var write_idx: int = 0
	for i: int in range(_active_tweens.size()):
		var t: Tween = _active_tweens[i]
		if t != null and t.is_valid() and t.is_running():
			_active_tweens[write_idx] = t
			write_idx += 1
	_active_tweens.resize(write_idx)
	if tw != null:
		_active_tweens.append(tw)
	return tw


func _resolve_scene_refs() -> void:
	var p_root: Node = get_parent()
	if p_root == null:
		return
	if _cached_units_node == null or not is_instance_valid(_cached_units_node):
		_cached_units_node = p_root.get_node_or_null("Units")
		if _cached_units_node == null:
			_cached_units_node = p_root.find_child("Units", true, false)
	if _cached_ctrl_node == null or not is_instance_valid(_cached_ctrl_node):
		_cached_ctrl_node = p_root.get_node_or_null("Controller") as BattleController
		if _cached_ctrl_node == null:
			_cached_ctrl_node = p_root.find_child("Controller", true, false) as BattleController
	if _cached_arena_node == null or not is_instance_valid(_cached_arena_node):
		_cached_arena_node = p_root.get_node_or_null("Arena") as ArenaBuilder
		if _cached_arena_node == null:
			_cached_arena_node = p_root.find_child("Arena", true, false) as ArenaBuilder


func _exit_tree() -> void:
	for t: Tween in _active_tweens:
		if t != null and t.is_valid():
			t.kill()
	_active_tweens.clear()
	for zid: Variant in _spell_zones.keys():
		var rec: Dictionary = _spell_zones[zid] as Dictionary
		var holder: Node3D = rec.get("node", null) as Node3D
		if holder != null and is_instance_valid(holder) and not holder.is_queued_for_deletion():
			holder.free()
	_spell_zones.clear()
	for fx: Node3D in _transient_spell_fx:
		if fx != null and is_instance_valid(fx) and not fx.is_queued_for_deletion():
			fx.free()
	_transient_spell_fx.clear()
	_recycle_all_scorches()
	_active_callouts.clear()
	_hero_callout_last_ms.clear()
	_dmg_slot_tracker.clear()
	_dot_coalesce_map.clear()
	_cached_units_node = null
	_cached_ctrl_node = null
	_cached_arena_node = null


func _quality_mult() -> float:
	if Session != null:
		var s: Dictionary = Session.get_settings()
		if str(s.get("quality", "high")) == "low":
			return 0.5
	return 1.0


func _flash_scale() -> float:
	var base: float = 1.0
	if Session != null and bool(Session.get_settings().get("reduceFlash", false)):
		base = 0.58
	var cfg_int: float = clampf(float(_vfx_cfg().get("intensity", 1.0)), 0.25, 2.5)
	return base * cfg_int


func _weapon_vfx_scale() -> float:
	return clampf(float(_juice_cfg().get("weaponVfxScale", 1.0)), 0.4, 2.5)


static func _weapon_style_for(weapon: String) -> int:
	match weapon:
		"daggers":
			return 1
		"hammer":
			return 2
		_:
			return 0


static func _orient_along_tangent(rig: Node3D, pos: Vector3, tangent: Vector3, rig_scale: Vector3) -> void:
	rig.position = pos
	if tangent.length_squared() > 1e-6:
		var z_axis: Vector3 = (-tangent).normalized()
		var up_ref: Vector3 = Vector3.FORWARD if absf(z_axis.dot(Vector3.UP)) > 0.98 else Vector3.UP
		var x_axis: Vector3 = up_ref.cross(z_axis).normalized()
		var y_axis: Vector3 = z_axis.cross(x_axis).normalized()
		rig.basis = Basis(x_axis, y_axis, z_axis)
	rig.scale = rig_scale


func _init_pools() -> void:
	for i: int in range(48):
		var lbl: Label3D = Label3D.new()
		lbl.visible = false
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test = true
		lbl.render_priority = 22
		lbl.outline_size = 9
		lbl.outline_modulate = Color("#09070F")
		if _bold_font != null:
			lbl.font = _bold_font
		add_child(lbl)
		_num_pool.append(lbl)
		_all_num_labels.append(lbl)

	# Dedicated 10-label callout pool (immune to heavy DoT/damage spam starvation)
	for ci: int in range(10):
		var clbl: Label3D = Label3D.new()
		clbl.visible = false
		clbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		clbl.no_depth_test = true
		clbl.render_priority = 55
		clbl.outline_render_priority = 54
		clbl.outline_size = 10
		clbl.outline_modulate = Color("#09070F")
		if _bold_font != null:
			clbl.font = _bold_font

		var pill: MeshInstance3D = MeshInstance3D.new()
		pill.name = "PillBg"
		var pqm: QuadMesh = QuadMesh.new()
		pqm.size = Vector2(2.6, 0.44)
		pill.mesh = pqm
		pill.visible = false
		var pmat: StandardMaterial3D = StandardMaterial3D.new()
		pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		pmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		pmat.billboard_keep_scale = true
		pmat.no_depth_test = true
		pmat.render_priority = 53
		pmat.albedo_color = Color(0.035, 0.027, 0.06, 0.96)
		pill.material_override = pmat
		clbl.add_child(pill)

		var border: MeshInstance3D = MeshInstance3D.new()
		border.name = "BorderBg"
		var bqm: QuadMesh = QuadMesh.new()
		bqm.size = Vector2(2.68, 0.52)
		border.mesh = bqm
		border.visible = false
		var bmat: StandardMaterial3D = StandardMaterial3D.new()
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		bmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		bmat.billboard_keep_scale = true
		bmat.no_depth_test = true
		bmat.render_priority = 52
		bmat.albedo_color = Color(0.98, 0.80, 0.08, 0.96)
		border.material_override = bmat
		clbl.add_child(border)

		add_child(clbl)
		_callout_pool.append(clbl)
		_all_callout_labels.append(clbl)

	# Elongated glowing spear/bolt projectile mesh
	var proj_cyl: CylinderMesh = CylinderMesh.new()
	proj_cyl.top_radius = 0.04
	proj_cyl.bottom_radius = 0.14
	proj_cyl.height = 0.95
	for i: int in range(32):
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = proj_cyl
		mi.visible = false
		mi.material_override = _make_beam_mat(Color("#38BDF8"), 1.42)
		add_child(mi)
		_proj_pool.append(mi)
		_all_projs.append(mi)

	_init_composite_projectile_pools()

	for i: int in range(28):
		var cp: CPUParticles3D = _make_burst_particles(10, 0.28, 3.6, 0.08)
		add_child(cp)
		_spark_pool.append(cp)

	# 3D Crescent Sword Slash quads
	var slash_pm: PlaneMesh = PlaneMesh.new()
	slash_pm.size = Vector2(2.4, 2.4)
	for i: int in range(28):
		var smi: MeshInstance3D = MeshInstance3D.new()
		smi.mesh = slash_pm
		smi.visible = false
		if _sh_slash != null:
			var smat: ShaderMaterial = ShaderMaterial.new()
			smat.shader = _sh_slash
			smi.material_override = smat
		add_child(smi)
		_slash_pool.append(smi)
		_all_slashes.append(smi)

	# Ground Shockwave Arcane Rune quads
	var rune_pm: PlaneMesh = PlaneMesh.new()
	rune_pm.size = Vector2(2.0, 2.0)
	for i: int in range(28):
		var rmi: MeshInstance3D = MeshInstance3D.new()
		rmi.mesh = rune_pm
		rmi.visible = false
		if _sh_rune != null:
			var rmat: ShaderMaterial = ShaderMaterial.new()
			rmat.shader = _sh_rune
			rmi.material_override = rmat
		add_child(rmi)
		_rune_pool.append(rmi)

	# Energy Laser Beams
	var beam_cyl: CylinderMesh = CylinderMesh.new()
	beam_cyl.top_radius = 0.16
	beam_cyl.bottom_radius = 0.22
	beam_cyl.height = 1.0
	for i: int in range(24):
		var bmi: MeshInstance3D = MeshInstance3D.new()
		bmi.mesh = beam_cyl
		bmi.visible = false
		bmi.material_override = _make_beam_mat(Color("#FACC15"), 1.44)
		add_child(bmi)
		_beam_pool.append(bmi)

	# Hexagonal Fresnel Shield Domes
	var dome_sph: SphereMesh = SphereMesh.new()
	dome_sph.radius = 1.0
	dome_sph.height = 1.85
	for i: int in range(18):
		var dmi: MeshInstance3D = MeshInstance3D.new()
		dmi.mesh = dome_sph
		dmi.visible = false
		if _sh_dome != null:
			var dmat: ShaderMaterial = ShaderMaterial.new()
			dmat.shader = _sh_dome
			dmi.material_override = dmat
		add_child(dmi)
		_dome_pool.append(dmi)

	# Elemental Vortex Pillars
	var pil_cyl: CylinderMesh = CylinderMesh.new()
	pil_cyl.top_radius = 0.65
	pil_cyl.bottom_radius = 0.95
	pil_cyl.height = 4.6
	pil_cyl.cap_top = false
	pil_cyl.cap_bottom = false
	for i: int in range(18):
		var pmi: MeshInstance3D = MeshInstance3D.new()
		pmi.mesh = pil_cyl
		pmi.visible = false
		if _sh_pillar != null:
			var pmat: ShaderMaterial = ShaderMaterial.new()
			pmat.shader = _sh_pillar
			pmi.material_override = pmat
		add_child(pmi)
		_pillar_pool.append(pmi)

	for i: int in range(24):
		var bp: CPUParticles3D = _make_burst_particles(24, 0.58, 5.6, 0.13)
		add_child(bp)
		_burst_pool.append(bp)

	for i: int in range(12):
		var dp: CPUParticles3D = _make_dust_particles()
		add_child(dp)
		_dust_pool.append(dp)

	for i: int in range(10):
		var sp: CPUParticles3D = _make_soul_particles()
		add_child(sp)
		_soul_pool.append(sp)

	# 24-item Pooled Magma-Edged Collapse Rubble Chunks (zero runtime mesh/material allocations)
	var debris_bm: BoxMesh = BoxMesh.new()
	debris_bm.size = Vector3(0.36, 0.30, 0.34)
	var debris_pm: PrismMesh = PrismMesh.new()
	debris_pm.size = Vector3(0.40, 0.34, 0.32)
	var debris_mat: StandardMaterial3D = StandardMaterial3D.new()
	debris_mat.albedo_color = Color("#2C242B")
	debris_mat.emission_enabled = true
	debris_mat.emission = Color("#EA580C")
	debris_mat.emission_energy_multiplier = 0.85
	debris_mat.roughness = 0.86
	debris_mat.metallic = 0.14
	for di: int in range(24):
		var d_mi: MeshInstance3D = MeshInstance3D.new()
		d_mi.mesh = debris_bm if (di % 2 == 0) else debris_pm
		d_mi.visible = false
		d_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d_mi.material_override = debris_mat
		add_child(d_mi)
		_debris_pool.append(d_mi)
		_all_debris.append(d_mi)

	# 18-item Persistent Ground Scorch & Elemental Scar Pool (zero runtime allocations)
	var scorch_pm: PlaneMesh = PlaneMesh.new()
	scorch_pm.size = Vector2(2.0, 2.0)
	for i: int in range(18):
		var sc_mi: MeshInstance3D = MeshInstance3D.new()
		sc_mi.mesh = scorch_pm
		sc_mi.visible = false
		sc_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sc_smat: ShaderMaterial = null
		var sc_fb: StandardMaterial3D = null
		if _sh_scorch != null:
			sc_smat = ShaderMaterial.new()
			sc_smat.shader = _sh_scorch
			sc_mi.material_override = sc_smat
		else:
			sc_fb = StandardMaterial3D.new()
			sc_fb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			sc_fb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			sc_fb.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			sc_fb.cull_mode = BaseMaterial3D.CULL_DISABLED
			sc_fb.albedo_color = Color(0.06, 0.04, 0.04, 0.72)
			sc_mi.material_override = sc_fb
		add_child(sc_mi)
		_scorch_pool.append({
			"mi": sc_mi,
			"smat": sc_smat,
			"fb_mat": sc_fb,
			"tween": null,
		})


func _init_composite_projectile_pools() -> void:
	# 1. _arrow_pool (18): 3D Fletched Energy Arrow (shaft + 4-sided diamond head + crossed feather vanes)
	var arr_shaft_cm: CylinderMesh = CylinderMesh.new()
	arr_shaft_cm.radial_segments = 6
	arr_shaft_cm.top_radius = 0.026
	arr_shaft_cm.bottom_radius = 0.034
	arr_shaft_cm.height = 0.96

	var arr_tip_cm: CylinderMesh = CylinderMesh.new()
	arr_tip_cm.radial_segments = 4
	arr_tip_cm.top_radius = 0.0
	arr_tip_cm.bottom_radius = 0.115
	arr_tip_cm.height = 0.34

	var arr_neck_cm: CylinderMesh = CylinderMesh.new()
	arr_neck_cm.radial_segments = 4
	arr_neck_cm.top_radius = 0.115
	arr_neck_cm.bottom_radius = 0.028
	arr_neck_cm.height = 0.14

	var arr_vane_bm: BoxMesh = BoxMesh.new()
	arr_vane_bm.size = Vector3(0.28, 0.022, 0.28)

	for _i: int in range(18):
		var rig: Node3D = Node3D.new()
		rig.visible = false
		var shaft_mat: Material = _make_beam_mat(Color("#4ADE80"), 1.42)
		var head_mat: StandardMaterial3D = StandardMaterial3D.new()
		head_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		head_mat.albedo_color = Color("#BEF264")
		head_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

		var shaft_mi: MeshInstance3D = MeshInstance3D.new()
		shaft_mi.mesh = arr_shaft_cm
		shaft_mi.rotation_degrees.x = -90.0
		shaft_mi.position = Vector3(0.0, 0.0, 0.12)
		shaft_mi.material_override = shaft_mat
		rig.add_child(shaft_mi)

		var tip_mi: MeshInstance3D = MeshInstance3D.new()
		tip_mi.mesh = arr_tip_cm
		tip_mi.rotation_degrees = Vector3(-90.0, 0.0, 45.0)
		tip_mi.position = Vector3(0.0, 0.0, -0.50)
		tip_mi.material_override = head_mat
		rig.add_child(tip_mi)

		var neck_mi: MeshInstance3D = MeshInstance3D.new()
		neck_mi.mesh = arr_neck_cm
		neck_mi.rotation_degrees = Vector3(-90.0, 0.0, 45.0)
		neck_mi.position = Vector3(0.0, 0.0, -0.26)
		neck_mi.material_override = head_mat
		rig.add_child(neck_mi)

		var vane_h: MeshInstance3D = MeshInstance3D.new()
		vane_h.mesh = arr_vane_bm
		vane_h.position = Vector3(0.0, 0.0, 0.46)
		vane_h.material_override = head_mat
		rig.add_child(vane_h)

		var vane_v: MeshInstance3D = MeshInstance3D.new()
		vane_v.mesh = arr_vane_bm
		vane_v.rotation_degrees.z = 90.0
		vane_v.position = Vector3(0.0, 0.0, 0.46)
		vane_v.material_override = head_mat
		rig.add_child(vane_v)

		add_child(rig)
		var arr_rec: Dictionary = {
			"rig": rig,
			"shaft_mat": shaft_mat,
			"head_mat": head_mat,
		}
		_arrow_pool.append(arr_rec)
		_all_arrows.append(arr_rec)

	# 2. _comet_pool (18): 3D Arcane Comet Core + rotating shockwave_rune halo + tapered tail plume
	var cmt_core_sm: SphereMesh = SphereMesh.new()
	cmt_core_sm.radial_segments = 10
	cmt_core_sm.rings = 6
	cmt_core_sm.radius = 0.18
	cmt_core_sm.height = 0.36

	var cmt_corona_sm: SphereMesh = SphereMesh.new()
	cmt_corona_sm.radial_segments = 10
	cmt_corona_sm.rings = 6
	cmt_corona_sm.radius = 0.27
	cmt_corona_sm.height = 0.54

	var cmt_halo_pm: PlaneMesh = PlaneMesh.new()
	cmt_halo_pm.size = Vector2(0.94, 0.94)

	var cmt_tail_cm: CylinderMesh = CylinderMesh.new()
	cmt_tail_cm.radial_segments = 8
	cmt_tail_cm.top_radius = 0.17
	cmt_tail_cm.bottom_radius = 0.015
	cmt_tail_cm.height = 1.06

	for _i: int in range(18):
		var rig: Node3D = Node3D.new()
		rig.visible = false

		var core_mat: StandardMaterial3D = StandardMaterial3D.new()
		core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		core_mat.albedo_color = Color("#FEF08A")

		var corona_mat: StandardMaterial3D = StandardMaterial3D.new()
		corona_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		corona_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		corona_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		corona_mat.albedo_color = Color(0.66, 0.33, 0.97, 0.45)

		var tail_mat: Material = _make_beam_mat(Color("#A855F7"), 1.40)

		var core_mi: MeshInstance3D = MeshInstance3D.new()
		core_mi.mesh = cmt_core_sm
		core_mi.position = Vector3(0.0, 0.0, -0.06)
		core_mi.material_override = core_mat
		rig.add_child(core_mi)

		var corona_mi: MeshInstance3D = MeshInstance3D.new()
		corona_mi.mesh = cmt_corona_sm
		corona_mi.position = Vector3(0.0, 0.0, -0.04)
		corona_mi.material_override = corona_mat
		rig.add_child(corona_mi)

		var halo_piv: Node3D = Node3D.new()
		halo_piv.position = Vector3(0.0, 0.0, -0.04)
		rig.add_child(halo_piv)

		var halo_mi: MeshInstance3D = MeshInstance3D.new()
		halo_mi.mesh = cmt_halo_pm
		halo_mi.rotation_degrees.x = 72.0
		var halo_mat: ShaderMaterial = null
		if _sh_rune != null:
			halo_mat = ShaderMaterial.new()
			halo_mat.shader = _sh_rune
			halo_mat.set_shader_parameter("rune_color", Color("#E879F9"))
			halo_mat.set_shader_parameter("progress", 0.46)
			halo_mat.set_shader_parameter("intensity", 1.38)
			halo_mi.material_override = halo_mat
		else:
			halo_mi.material_override = corona_mat
		halo_piv.add_child(halo_mi)

		var tail_mi: MeshInstance3D = MeshInstance3D.new()
		tail_mi.mesh = cmt_tail_cm
		tail_mi.rotation_degrees.x = -90.0
		tail_mi.position = Vector3(0.0, 0.0, 0.52)
		tail_mi.material_override = tail_mat
		rig.add_child(tail_mi)

		add_child(rig)
		var cmt_rec: Dictionary = {
			"rig": rig,
			"core_mat": core_mat,
			"corona_mat": corona_mat,
			"halo_mat": halo_mat,
			"halo_piv": halo_piv,
			"tail_mat": tail_mat,
		}
		_comet_pool.append(cmt_rec)
		_all_comets.append(cmt_rec)

	# 3. _thrown_weapon_pool (18): Spinning 3D Forged Runic Maul (+ Runic Blade variant for ranged sword/daggers)
	var maul_haft_cm: CylinderMesh = CylinderMesh.new()
	maul_haft_cm.radial_segments = 6
	maul_haft_cm.top_radius = 0.036
	maul_haft_cm.bottom_radius = 0.042
	maul_haft_cm.height = 0.88

	var maul_head_bm: BoxMesh = BoxMesh.new()
	maul_head_bm.size = Vector3(0.26, 0.26, 0.48)

	var maul_face_bm: BoxMesh = BoxMesh.new()
	maul_face_bm.size = Vector3(0.21, 0.21, 0.54)

	var maul_band_bm: BoxMesh = BoxMesh.new()
	maul_band_bm.size = Vector3(0.30, 0.30, 0.15)

	var maul_spike_pm: PrismMesh = PrismMesh.new()
	maul_spike_pm.size = Vector3(0.13, 0.16, 0.13)

	var blade_hilt_cm: CylinderMesh = CylinderMesh.new()
	blade_hilt_cm.radial_segments = 6
	blade_hilt_cm.top_radius = 0.030
	blade_hilt_cm.bottom_radius = 0.034
	blade_hilt_cm.height = 0.28

	var blade_guard_bm: BoxMesh = BoxMesh.new()
	blade_guard_bm.size = Vector3(0.36, 0.08, 0.10)

	var blade_body_bm: BoxMesh = BoxMesh.new()
	blade_body_bm.size = Vector3(0.14, 0.56, 0.048)

	var blade_tip_pm: PrismMesh = PrismMesh.new()
	blade_tip_pm.size = Vector3(0.14, 0.24, 0.048)

	var forged_metal_mat: StandardMaterial3D = StandardMaterial3D.new()
	forged_metal_mat.albedo_color = Color("#1E2433")
	forged_metal_mat.metallic = 0.72
	forged_metal_mat.roughness = 0.28

	for _i: int in range(18):
		var rig: Node3D = Node3D.new()
		rig.visible = false

		var pri_mat: StandardMaterial3D = StandardMaterial3D.new()
		pri_mat.albedo_color = Color("#38BDF8")
		pri_mat.emission_enabled = true
		pri_mat.emission = Color("#38BDF8")
		pri_mat.emission_energy_multiplier = 1.32
		pri_mat.metallic = 0.45
		pri_mat.roughness = 0.22

		var acc_mat: StandardMaterial3D = StandardMaterial3D.new()
		acc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		acc_mat.albedo_color = Color("#FEF08A")

		var spin_piv: Node3D = Node3D.new()
		rig.add_child(spin_piv)

		var maul_grp: Node3D = Node3D.new()
		spin_piv.add_child(maul_grp)

		var haft_mi: MeshInstance3D = MeshInstance3D.new()
		haft_mi.mesh = maul_haft_cm
		haft_mi.position = Vector3(0.0, -0.04, 0.0)
		haft_mi.material_override = forged_metal_mat
		maul_grp.add_child(haft_mi)

		var head_mi: MeshInstance3D = MeshInstance3D.new()
		head_mi.mesh = maul_head_bm
		head_mi.position = Vector3(0.0, 0.28, 0.0)
		head_mi.material_override = forged_metal_mat
		maul_grp.add_child(head_mi)

		var face_mi: MeshInstance3D = MeshInstance3D.new()
		face_mi.mesh = maul_face_bm
		face_mi.position = Vector3(0.0, 0.28, 0.0)
		face_mi.material_override = pri_mat
		maul_grp.add_child(face_mi)

		var band_mi: MeshInstance3D = MeshInstance3D.new()
		band_mi.mesh = maul_band_bm
		band_mi.position = Vector3(0.0, 0.28, 0.0)
		band_mi.material_override = acc_mat
		maul_grp.add_child(band_mi)

		var spike_mi: MeshInstance3D = MeshInstance3D.new()
		spike_mi.mesh = maul_spike_pm
		spike_mi.position = Vector3(0.0, 0.49, 0.0)
		spike_mi.material_override = acc_mat
		maul_grp.add_child(spike_mi)

		var blade_grp: Node3D = Node3D.new()
		blade_grp.visible = false
		spin_piv.add_child(blade_grp)

		var b_hilt: MeshInstance3D = MeshInstance3D.new()
		b_hilt.mesh = blade_hilt_cm
		b_hilt.position = Vector3(0.0, -0.34, 0.0)
		b_hilt.material_override = forged_metal_mat
		blade_grp.add_child(b_hilt)

		var b_guard: MeshInstance3D = MeshInstance3D.new()
		b_guard.mesh = blade_guard_bm
		b_guard.position = Vector3(0.0, -0.18, 0.0)
		b_guard.material_override = acc_mat
		blade_grp.add_child(b_guard)

		var b_body: MeshInstance3D = MeshInstance3D.new()
		b_body.mesh = blade_body_bm
		b_body.position = Vector3(0.0, 0.13, 0.0)
		b_body.material_override = pri_mat
		blade_grp.add_child(b_body)

		var b_tip: MeshInstance3D = MeshInstance3D.new()
		b_tip.mesh = blade_tip_pm
		b_tip.position = Vector3(0.0, 0.53, 0.0)
		b_tip.material_override = acc_mat
		blade_grp.add_child(b_tip)

		add_child(rig)
		var thr_rec: Dictionary = {
			"rig": rig,
			"spin_piv": spin_piv,
			"maul_grp": maul_grp,
			"blade_grp": blade_grp,
			"pri_mat": pri_mat,
			"acc_mat": acc_mat,
		}
		_thrown_weapon_pool.append(thr_rec)
		_all_thrown.append(thr_rec)

	# 4. _tower_bolt_pool (8): 3D Crystalline Plasma Lance + Stabilizing Ring Fin
	var tb_tip_cm: CylinderMesh = CylinderMesh.new()
	tb_tip_cm.radial_segments = 6
	tb_tip_cm.top_radius = 0.0
	tb_tip_cm.bottom_radius = 0.15
	tb_tip_cm.height = 0.64

	var tb_shaft_cm: CylinderMesh = CylinderMesh.new()
	tb_shaft_cm.radial_segments = 6
	tb_shaft_cm.top_radius = 0.15
	tb_shaft_cm.bottom_radius = 0.038
	tb_shaft_cm.height = 0.88

	var tb_ring_tm: TorusMesh = TorusMesh.new()
	tb_ring_tm.inner_radius = 0.18
	tb_ring_tm.outer_radius = 0.23
	tb_ring_tm.rings = 16
	tb_ring_tm.ring_segments = 6

	var tb_fin_bm: BoxMesh = BoxMesh.new()
	tb_fin_bm.size = Vector3(0.48, 0.034, 0.22)

	for _i: int in range(8):
		var rig: Node3D = Node3D.new()
		rig.visible = false

		var lance_mat: Material = _make_beam_mat(Color("#38BDF8"), 1.44)
		var crystal_mat: StandardMaterial3D = StandardMaterial3D.new()
		crystal_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		crystal_mat.albedo_color = Color("#BAE6FD")

		var fin_mat: StandardMaterial3D = StandardMaterial3D.new()
		fin_mat.albedo_color = Color("#FACC15")
		fin_mat.emission_enabled = true
		fin_mat.emission = Color("#F59E0B")
		fin_mat.emission_energy_multiplier = 1.25
		fin_mat.metallic = 0.65
		fin_mat.roughness = 0.22

		var tip_mi: MeshInstance3D = MeshInstance3D.new()
		tip_mi.mesh = tb_tip_cm
		tip_mi.rotation_degrees.x = -90.0
		tip_mi.position = Vector3(0.0, 0.0, -0.44)
		tip_mi.material_override = crystal_mat
		rig.add_child(tip_mi)

		var shaft_mi: MeshInstance3D = MeshInstance3D.new()
		shaft_mi.mesh = tb_shaft_cm
		shaft_mi.rotation_degrees.x = -90.0
		shaft_mi.position = Vector3(0.0, 0.0, 0.32)
		shaft_mi.material_override = lance_mat
		rig.add_child(shaft_mi)

		var fin_piv: Node3D = Node3D.new()
		fin_piv.position = Vector3(0.0, 0.0, 0.15)
		rig.add_child(fin_piv)

		var ring_mi: MeshInstance3D = MeshInstance3D.new()
		ring_mi.mesh = tb_ring_tm
		ring_mi.rotation_degrees.x = 90.0
		ring_mi.material_override = fin_mat
		fin_piv.add_child(ring_mi)

		var fin_h: MeshInstance3D = MeshInstance3D.new()
		fin_h.mesh = tb_fin_bm
		fin_h.material_override = crystal_mat
		fin_piv.add_child(fin_h)

		var fin_v: MeshInstance3D = MeshInstance3D.new()
		fin_v.mesh = tb_fin_bm
		fin_v.rotation_degrees.z = 90.0
		fin_v.material_override = crystal_mat
		fin_piv.add_child(fin_v)

		add_child(rig)
		var tb_rec: Dictionary = {
			"rig": rig,
			"fin_piv": fin_piv,
			"lance_mat": lance_mat,
			"crystal_mat": crystal_mat,
			"fin_mat": fin_mat,
		}
		_tower_bolt_pool.append(tb_rec)
		_all_tower_bolts.append(tb_rec)


func _make_beam_mat(col: Color, intens: float) -> Material:
	if _sh_beam != null:
		var sm: ShaderMaterial = ShaderMaterial.new()
		sm.shader = _sh_beam
		sm.set_shader_parameter("beam_color", col)
		sm.set_shader_parameter("fade", 1.0)
		sm.set_shader_parameter("intensity", intens * _flash_scale())
		return sm
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	return m


func _make_burst_particles(count: int, lifetime: float, vel: float, size: float) -> CPUParticles3D:
	var cp: CPUParticles3D = CPUParticles3D.new()
	cp.emitting = false
	cp.one_shot = true
	cp.explosiveness = 0.92
	cp.amount = count
	cp.lifetime = lifetime
	cp.direction = Vector3(0.0, 1.0, 0.0)
	cp.spread = 82.0
	cp.initial_velocity_min = vel * 0.5
	cp.initial_velocity_max = vel
	cp.gravity = Vector3(0.0, -7.5, 0.0)
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2.0
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mesh.material = mat
	cp.mesh = mesh
	return cp


func _make_dust_particles() -> CPUParticles3D:
	var cp: CPUParticles3D = CPUParticles3D.new()
	cp.emitting = false
	cp.one_shot = true
	cp.explosiveness = 0.94
	cp.amount = 14
	cp.lifetime = 0.42
	cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	cp.emission_sphere_radius = 0.32
	cp.direction = Vector3(0.0, 0.35, 0.0)
	cp.spread = 88.0
	cp.initial_velocity_min = 1.6
	cp.initial_velocity_max = 3.4
	cp.gravity = Vector3(0.0, -3.2, 0.0)
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 0.14
	mesh.height = 0.28
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mesh.material = mat
	cp.mesh = mesh
	return cp


func _make_soul_particles() -> CPUParticles3D:
	var cp: CPUParticles3D = CPUParticles3D.new()
	cp.emitting = false
	cp.one_shot = true
	cp.explosiveness = 0.85
	cp.amount = 14
	cp.lifetime = 0.56
	cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	cp.emission_sphere_radius = 0.28
	cp.direction = Vector3(0.0, 1.0, 0.0)
	cp.spread = 32.0
	cp.initial_velocity_min = 1.8
	cp.initial_velocity_max = 3.6
	cp.gravity = Vector3(0.0, 3.0, 0.0)
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 0.09
	mesh.height = 0.18
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mesh.material = mat
	cp.mesh = mesh
	return cp


func make_unit_shield_dome(radius: float, col: Color) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = radius
	sph.height = radius * 1.9
	mi.mesh = sph
	if _sh_dome != null:
		var sm: ShaderMaterial = ShaderMaterial.new()
		sm.shader = _sh_dome
		sm.set_shader_parameter("dome_color", Color(col.r, col.g, col.b, 0.78))
		sm.set_shader_parameter("base_glow", 0.02)
		sm.set_shader_parameter("rim_power", 3.4)
		sm.set_shader_parameter("intensity", 1.22 * _flash_scale())
		mi.material_override = sm
	return mi


static func parse_admin_color(raw_c: Variant, fallback: Color = Color("#FACC15")) -> Color:
	var col: Color = fallback
	var parsed_ok: bool = false
	if raw_c is Color:
		col = raw_c as Color
		parsed_ok = true
	elif raw_c is int or raw_c is float:
		var ci: int = clampi(int(raw_c), 0, 0xFFFFFF)
		col = Color(
			float((ci >> 16) & 0xFF) / 255.0,
			float((ci >> 8) & 0xFF) / 255.0,
			float(ci & 0xFF) / 255.0,
			1.0,
		)
		parsed_ok = true
	elif raw_c is String:
		var s: String = (raw_c as String).strip_edges()
		if not s.is_empty():
			var clean_s: String = s if s.begins_with("#") else ("#" + s)
			if Color.html_is_valid(clean_s):
				col = Color.html(clean_s)
				parsed_ok = true
	if not parsed_ok:
		col = fallback
	var use_h: float = col.h if col.s > 0.015 else fallback.h
	var use_s: float = maxf(col.s, 0.52)
	var use_v: float = maxf(col.v, 0.68)
	return Color.from_hsv(use_h, use_s, use_v, 1.0)


static func hero_palette(hero_id: String) -> Dictionary:
	var origin_col: Color = origin_color_for_hero(hero_id, Color("#38BDF8"))
	var role: String = "vanguard"
	var weapon: String = "sword"
	var pri: Color = parse_admin_color(origin_col, Color("#38BDF8"))
	var acc: Color = parse_admin_color(pri.lerp(Color("#FEF08A"), 0.38), Color("#FEF08A"))
	if GameData != null and hero_id != "":
		var h: Dictionary = GameData.get_hero(hero_id)
		if not h.is_empty():
			role = str(h.get("role", "vanguard"))
			pri = parse_admin_color(h.get("color", null), pri)
			var fb_acc: Color = Color.from_hsv(fposmod(pri.h + 0.03, 1.0), maxf(0.52, pri.s * 0.85), maxf(0.88, pri.v), 1.0)
			acc = parse_admin_color(h.get("accent", null), fb_acc)
			var raw_w: String = str(h.get("weapon", "")).strip_edges().to_lower()
			if raw_w in ["sword", "daggers", "hammer", "bow", "staff"]:
				weapon = raw_w
			else:
				match role:
					"guardian":
						weapon = "hammer"
					"ranger":
						weapon = "bow"
					"mage", "support":
						weapon = "staff"
					_:
						weapon = "sword"
	return {
		"primary": pri,
		"accent": acc,
		"origin": origin_col,
		"weapon": weapon,
		"role": role,
	}


static func origin_color_for_hero(hero_id: String, fallback: Color = Color("#FACC15")) -> Color:
	if GameData == null or hero_id == "":
		return fallback
	var h: Dictionary = GameData.get_hero(hero_id)
	var org_id: String = str(h.get("origin", ""))
	var org: Dictionary = GameData.traits_origins.get(org_id, {}) as Dictionary
	return Color(str(org.get("color", fallback.to_html())))


func damage_number(pos: Vector3, value: int, kind: String = "damage") -> void:
	var now_ms: int = Time.get_ticks_msec()
	var bucket: Vector2i = Vector2i(int(round(pos.x * 0.7)), int(round(pos.z * 0.5)))
	var is_tiny_dot: bool = (kind == "dot") or (kind == "damage" and value > 0 and value <= 12)
	if is_tiny_dot and _dot_coalesce_map.has(bucket):
		var drec: Dictionary = _dot_coalesce_map[bucket] as Dictionary
		var prev_lbl: Label3D = drec.get("lbl", null) as Label3D
		if now_ms - int(drec.get("time_ms", -999999)) <= 160 and prev_lbl != null and is_instance_valid(prev_lbl) and prev_lbl.visible:
			var new_sum: int = int(drec.get("sum", 0)) + value
			drec["sum"] = new_sum
			drec["time_ms"] = now_ms
			prev_lbl.text = str(new_sum)
			prev_lbl.scale = Vector3.ONE * 1.14
			return

	if _num_pool.is_empty():
		return
	var juice: Dictionary = _juice_cfg()
	var vfx_d: Dictionary = _vfx_cfg()
	var crit_thresh: int = int(juice.get("critThreshold", 85))
	var crit_col: Color = Color(str(juice.get("critColor", "#FDE047")))
	var heal_col: Color = Color(str(vfx_d.get("heal", "#4ADE80")))
	var txt_scale: float = clampf(float(juice.get("floatingTextScale", 1.0)), 0.5, 2.0)

	var slot: int = 0
	if _dmg_slot_tracker.has(bucket):
		var srec: Dictionary = _dmg_slot_tracker[bucket] as Dictionary
		if now_ms - int(srec.get("time_ms", -999999)) <= 160:
			slot = (int(srec.get("slot", 0)) + 1) % 5
	_dmg_slot_tracker[bucket] = { "time_ms": now_ms, "slot": slot }
	var slot_y: float = float(slot) * 0.30
	var slot_x: float = 0.0 if slot == 0 else ((0.24 if slot % 2 == 1 else -0.24) * float((slot + 1) >> 1))

	var lbl: Label3D = _num_pool.pop_back()
	lbl.visible = true
	var is_crit: bool = (kind == "crit") or (kind == "damage" and value >= crit_thresh)
	var col: Color = Color("#FFFFFF")
	if kind == "heal":
		lbl.text = "+%d" % value
		col = heal_col
	elif kind == "shield":
		lbl.text = "+%d 🛡" % value
		col = Color("#38BDF8")
	elif kind == "block":
		lbl.text = "⬡ -%d" % value
		col = Color("#BAE6FD")
	elif is_crit:
		lbl.text = "%d!" % value
		col = crit_col
	else:
		lbl.text = str(value)
		if kind == "core":
			col = crit_col

	var base_font: int = clampi(42 + value / 12, 42, 68)
	if kind == "shield" or kind == "block":
		base_font = clampi(40 + value / 16, 40, 56)
	lbl.font_size = clampi(int(round(float(base_font) * 1.26)), 54, 86) if is_crit else base_font
	lbl.outline_size = 6 if lbl.font_size < 54 else 9
	lbl.modulate = Color(col.r, col.g, col.b, 1.0)
	lbl.outline_modulate = Color(0.035, 0.027, 0.06, 1.0)
	lbl.pixel_size = 0.0054 * txt_scale
	var start_p: Vector3 = pos + Vector3(slot_x + randf_range(-0.10, 0.10), 1.45 + slot_y, randf_range(-0.10, 0.10))
	lbl.position = start_p
	lbl.scale = Vector3.ONE * (1.48 if is_crit else 1.0)

	if is_tiny_dot:
		_dot_coalesce_map[bucket] = { "lbl": lbl, "sum": value, "time_ms": now_ms }

	var sync_alpha: Callable = func(a: float) -> void:
		lbl.modulate = Color(col.r, col.g, col.b, a)
		lbl.outline_modulate = Color(0.035, 0.027, 0.06, a)

	var tw: Tween = _track_tween(create_tween().set_parallel(true))
	if is_crit:
		var dx: float = randf_range(-0.48, 0.48)
		tw.tween_property(lbl, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(lbl, "position:x", start_p.x + dx, 0.78).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(u: float) -> void:
			lbl.position.y = start_p.y + (4.0 * 1.15 * u * (1.0 - u) + 0.45 * u)
		, 0.0, 1.0, 0.78)
		tw.tween_method(sync_alpha, 1.0, 0.0, 0.36).set_delay(0.42).set_ease(Tween.EASE_IN)
	else:
		tw.tween_property(lbl, "position:y", start_p.y + 0.95, 0.68).set_ease(Tween.EASE_OUT)
		tw.tween_method(sync_alpha, 1.0, 0.0, 0.36).set_delay(0.32).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func() -> void:
		if is_tiny_dot and _dot_coalesce_map.has(bucket):
			var cur_drec: Dictionary = _dot_coalesce_map[bucket] as Dictionary
			if cur_drec.get("lbl", null) == lbl:
				_dot_coalesce_map.erase(bucket)
		lbl.visible = false
		lbl.scale = Vector3.ONE
		lbl.outline_size = 9
		lbl.modulate = Color.WHITE
		lbl.outline_modulate = Color(0.035, 0.027, 0.06, 1.0)
		if not _num_pool.has(lbl):
			_num_pool.append(lbl)
	)


func melee_slash(
	pos: Vector3,
	dir_sign: float,
	color: Color,
	scale_mult: float = 1.0,
	tilt_deg: float = 22.0,
	double_cross: bool = false,
	weapon_style: int = 0,
	core_col: Color = Color(-1.0, 0.0, 0.0, 0.0),
) -> void:
	var use_core: Color = core_col if core_col.r >= 0.0 else color.lerp(Color("#FFFBEB"), 0.42)
	_spawn_single_slash(pos, dir_sign, color, scale_mult, tilt_deg, weapon_style, use_core)
	if double_cross:
		_spawn_single_slash(pos + Vector3(0.0, 0.12, 0.0), dir_sign, use_core, scale_mult * 1.08, -tilt_deg - 16.0, weapon_style, use_core.lightened(0.18))


func _spawn_impact_dust(pos: Vector3, tint_col: Color) -> void:
	if _dust_pool.is_empty():
		return
	var cp: CPUParticles3D = _dust_pool.pop_back()
	cp.amount = maxi(5, int(round(12.0 * _quality_mult())))
	var dcol: Color = tint_col.lerp(Color("#CBD5E1"), 0.58)
	cp.color = Color(dcol.r, dcol.g, dcol.b, 0.74)
	cp.position = pos + Vector3(0.0, 0.08, 0.0)
	cp.restart()
	cp.emitting = true
	get_tree().create_timer(0.45).timeout.connect(func() -> void:
		if is_instance_valid(cp):
			cp.emitting = false
			_dust_pool.append(cp)
	)


func weapon_melee_attack(pos: Vector3, dir_sign: float, hero_id: String, scale_mult: float = 1.0) -> void:
	var pal: Dictionary = hero_palette(hero_id)
	var c_pri: Color = pal.get("primary", Color("#FACC15")) as Color
	var c_acc: Color = pal.get("accent", Color("#FEF08A")) as Color
	var weapon: String = str(pal.get("weapon", "sword"))
	var w_scale: float = scale_mult * _weapon_vfx_scale()

	match weapon:
		"daggers":
			# Staggered Dual Cross-Slash (X): +34 deg primary then -36 deg accent 45ms later!
			_spawn_single_slash(pos, dir_sign, c_pri, w_scale * 1.12, 34.0, 1, c_acc)
			if QA != null and QA.active:
				_spawn_single_slash(pos + Vector3(0.0, 0.12, 0.0), dir_sign, c_acc, w_scale * 1.15, -36.0, 1, c_acc.lightened(0.18))
				hit_spark(pos + Vector3(dir_sign * 0.68, 0.18, 0.0), c_acc)
			else:
				get_tree().create_timer(0.045).timeout.connect(func() -> void:
					if is_inside_tree():
						_spawn_single_slash(pos + Vector3(0.0, 0.12, 0.0), dir_sign, c_acc, w_scale * 1.15, -36.0, 1, c_acc.lightened(0.18))
						hit_spark(pos + Vector3(dir_sign * 0.68, 0.18, 0.0), c_acc)
				)
		"hammer":
			# Weighty Tectonic Ground-Crack Cleave (weapon_style = 2) + crater rune ring & dust!
			var imp_p: Vector3 = pos + Vector3(dir_sign * 0.70, 0.0, 0.0)
			_spawn_single_slash(pos + Vector3(dir_sign * 0.16, -0.58, 0.0), dir_sign, c_pri, w_scale * 1.24, 4.0, 2, c_acc)
			spawn_ring(imp_p, c_pri, 1.38 * w_scale, 0.34)
			spawn_ground_scorch(imp_p, 1.18 * w_scale, 4, c_pri, 2.4, 0.9)
			_spawn_impact_dust(imp_p, c_acc)
			hit_spark(imp_p + Vector3(0.0, 0.08, 0.0), c_acc)
		_:
			# Wide Royal Sword Crescent Ribbon (weapon_style = 0) + accent tip spark!
			_spawn_single_slash(pos, dir_sign, c_pri, w_scale * 1.12, 18.0, 0, c_acc)
			hit_spark(pos + Vector3(dir_sign * 0.76, 0.14, 0.0), c_acc)


func guardian_slam(pos: Vector3, dir_sign: float, color: Color, scale_mult: float = 1.0) -> void:
	var w_scale: float = scale_mult * _weapon_vfx_scale()
	var imp_p: Vector3 = pos + Vector3(dir_sign * 0.68, 0.0, 0.0)
	_spawn_single_slash(pos + Vector3(dir_sign * 0.14, -0.58, 0.0), dir_sign, color, w_scale * 1.22, 4.0, 2, color.lightened(0.22))
	spawn_ring(imp_p, color, 1.35 * w_scale, 0.32)
	spawn_ground_scorch(imp_p, 1.22 * w_scale, 4, color, 2.5, 0.95)
	_spawn_impact_dust(imp_p, color)
	hit_spark(imp_p + Vector3(0.0, 0.1, 0.0), Color("#FEF08A"))


func vanguard_flurry(pos: Vector3, dir_sign: float, hero_id: String, _color: Color, scale_mult: float = 1.0) -> void:
	weapon_melee_attack(pos, dir_sign, hero_id, scale_mult)


func tower_cannon_shot(muzzle_pos: Vector3, to_pos: Vector3, side: int) -> void:
	# High-caliber 3D Crystalline Plasma Lance + Stabilizing Ring Fin + Muzzle Flash plunging from Tower Crown!
	var vfx_d: Dictionary = _vfx_cfg()
	var fb_col: Color = Color("#38BDF8") if side == 0 else Color("#EF4444")
	var raw_c: Variant = vfx_d.get("ally", "#38BDF8") if side == 0 else vfx_d.get("enemy", "#EF4444")
	var col: Color = parse_admin_color(raw_c, fb_col)
	var flash_c: Color = col.lerp(Color("#FEF08A"), 0.45)

	_trigger_burst(muzzle_pos, flash_c, 12)

	if not _tower_bolt_pool.is_empty():
		var rec: Dictionary = _tower_bolt_pool.pop_back()
		var rig: Node3D = rec["rig"] as Node3D
		var fin_piv: Node3D = rec["fin_piv"] as Node3D
		var lance_sm: ShaderMaterial = rec.get("lance_mat", null) as ShaderMaterial
		var crystal_mat: StandardMaterial3D = rec["crystal_mat"] as StandardMaterial3D
		var fin_mat: StandardMaterial3D = rec["fin_mat"] as StandardMaterial3D

		if lance_sm != null:
			lance_sm.set_shader_parameter("beam_color", col)
			lance_sm.set_shader_parameter("fade", 1.0)
			lance_sm.set_shader_parameter("intensity", 1.44 * _flash_scale())
		crystal_mat.albedo_color = flash_c
		var trim_c: Color = Color("#FACC15") if side == 0 else Color("#FB923C")
		fin_mat.albedo_color = trim_c
		fin_mat.emission = trim_c.darkened(0.12)

		var p0: Vector3 = muzzle_pos
		var p2: Vector3 = to_pos + Vector3(0.0, 0.82, 0.0)
		var p1: Vector3 = (p0 + p2) * 0.5 + Vector3(0.0, 0.52, 0.0)
		var rig_s: Vector3 = Vector3.ONE * (1.12 * _weapon_vfx_scale())

		rig.visible = true
		fin_piv.rotation = Vector3.ZERO
		_orient_along_tangent(rig, p0, p1 - p0, rig_s)

		var tw: Tween = _track_tween(create_tween())
		tw.tween_method(func(t: float) -> void:
			if not is_instance_valid(rig):
				return
			var pos_t: Vector3 = p0.lerp(p1, t).lerp(p1.lerp(p2, t), t)
			var tang: Vector3 = 2.0 * ((1.0 - t) * (p1 - p0) + t * (p2 - p1))
			_orient_along_tangent(rig, pos_t, tang, rig_s)
			fin_piv.rotation.z = t * TAU * 1.5
		, 0.0, 1.0, 0.17).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			if is_instance_valid(rig):
				rig.visible = false
				rig.transform = Transform3D.IDENTITY
				_tower_bolt_pool.append(rec)
			spawn_ring(to_pos, col, 1.30, 0.28)
			hit_spark(to_pos, Color("#FEF08A"))
		)
		return

	if _proj_pool.is_empty():
		return
	var mi: MeshInstance3D = _proj_pool.pop_back()
	mi.visible = true
	var sm: ShaderMaterial = mi.material_override as ShaderMaterial
	if sm != null:
		sm.set_shader_parameter("beam_color", col)
		sm.set_shader_parameter("fade", 1.0)
		sm.set_shader_parameter("intensity", 1.44 * _flash_scale())

	var end_p: Vector3 = to_pos + Vector3(0.0, 0.85, 0.0)
	mi.position = muzzle_pos
	var diff_v: Vector3 = end_p - muzzle_pos
	if diff_v.length_squared() > 0.04:
		_orient_along_tangent(mi, muzzle_pos, diff_v, Vector3(1.55, 1.45, 1.55))
		mi.rotate_object_local(Vector3.RIGHT, -PI * 0.5)
	else:
		mi.scale = Vector3(1.55, 1.45, 1.55)

	var tw_fb: Tween = _track_tween(create_tween())
	tw_fb.tween_property(mi, "position", end_p, 0.16).set_ease(Tween.EASE_IN)
	tw_fb.tween_callback(func() -> void:
		mi.visible = false
		mi.transform = Transform3D.IDENTITY
		_proj_pool.append(mi)
		spawn_ring(to_pos, col, 1.25, 0.28)
		hit_spark(to_pos, Color("#FEF08A"))
	)


func skill_callout(
	pos: Vector3,
	skill_name: String,
	side: int,
	y_offset: float = 3.25,
	is_spell: bool = false,
	hero_key: String = "",
	spell_color: Color = Color(-1.0, 0.0, 0.0, 0.0),
) -> void:
	if skill_name == "" or _callout_pool.is_empty():
		return

	var now_ms: int = Time.get_ticks_msec()
	var kept_callouts: Array[Dictionary] = []
	var active_hero_pills: int = 0
	for c_rec: Dictionary in _active_callouts:
		var rec_is_spell: bool = bool(c_rec.get("is_spell", false))
		var rec_lbl: Label3D = c_rec.get("lbl", null) as Label3D
		var max_age: int = 1350 if rec_is_spell else 1250
		var age_ms: int = now_ms - int(c_rec.get("time_ms", 0))
		var still_vis: bool = (rec_lbl != null and is_instance_valid(rec_lbl) and rec_lbl.visible)
		if still_vis and age_ms <= max_age:
			c_rec["pos"] = rec_lbl.position
			kept_callouts.append(c_rec)
			if not rec_is_spell:
				active_hero_pills += 1

	if not is_spell:
		var cui: Dictionary = _combat_ui_cfg()
		var hero_max: int = maxi(1, int(cui.get("heroCalloutMax", 4)))
		var hero_cd_ms: int = maxi(0, int(round(float(cui.get("heroCalloutCooldownSec", 2.2)) * 1000.0)))
		if active_hero_pills >= hero_max:
			_active_callouts = kept_callouts
			return
		var cd_key: String = "%d:%s" % [side, hero_key if hero_key != "" else skill_name]
		var prev_ms: int = int(_hero_callout_last_ms.get(cd_key, -999999))
		if now_ms - prev_ms < hero_cd_ms:
			_active_callouts = kept_callouts
			return
		_hero_callout_last_ms[cd_key] = now_ms

	var lbl: Label3D = _callout_pool.pop_back()
	lbl.visible = true
	var border_col: Color = Color("#FACC15") if side == 0 else Color("#EF4444")
	var col: Color = Color("#FEF08A") if side == 0 else Color("#FCA5A5")
	if is_spell:
		if spell_color.r >= 0.0:
			border_col = spell_color
			col = spell_color.lerp(Color("#FFFBEB"), 0.52)
		lbl.text = skill_name.to_upper() if skill_name.begins_with("⚡") else ("✦ [PHÉP] %s ✦" % skill_name.to_upper())
		lbl.font_size = 50
		lbl.pixel_size = 0.0054
		lbl.outline_size = 12
		lbl.render_priority = 59
		lbl.outline_render_priority = 58
	else:
		lbl.text = "★ %s!" % skill_name.to_upper()
		lbl.font_size = 44
		lbl.pixel_size = 0.0050
		lbl.outline_size = 10
		lbl.render_priority = 55
		lbl.outline_render_priority = 54
	lbl.modulate = Color(col.r, col.g, col.b, 1.0)
	lbl.outline_modulate = Color(0.035, 0.027, 0.06, 1.0)

	var pill_w: float = (
		clampf(float(lbl.text.length()) * 0.172 + 0.64, 2.2, 5.2)
		if is_spell
		else clampf(float(lbl.text.length()) * 0.155 + 0.50, 1.7, 4.2)
	)
	var pill_h: float = 0.52 if is_spell else 0.42
	var my_half_w: float = maxf(76.0 if is_spell else 64.0, (pill_w + 0.16) * 25.0)
	var my_half_h: float = 16.0 if is_spell else 13.0

	var eff_y_off: float = maxf(y_offset, 4.35) if is_spell else y_offset
	var float_rise: float = 0.36 if is_spell else 0.72
	var base_y: float = pos.y + eff_y_off
	var cand_x: float = pos.x
	var cand_y: float = base_y
	var cam: Camera3D = get_viewport().get_camera_3d() if get_viewport() != null else null
	if cam != null:
		_resolve_scene_refs()
		var vp_sz: Vector2 = get_viewport().get_visible_rect().size
		var unit_bar_pts: Array[Vector2] = []
		var struct_bar_pts: Array[Vector2] = []
		var seen_unit_ids: Dictionary = {}
		if _cached_units_node != null and is_instance_valid(_cached_units_node):
			for ch_u: Node in _cached_units_node.get_children():
				var u_node: Node3D = ch_u as Node3D
				if u_node == null or not u_node.visible:
					continue
				var uv_typed: UnitView = u_node as UnitView
				var bar_pt: Vector3 = u_node.global_position + Vector3(0.0, 2.55, 0.0)
				if uv_typed != null:
					if uv_typed._dying:
						continue
					seen_unit_ids[uv_typed.unit_id] = true
					if uv_typed.hp_bar != null:
						bar_pt = uv_typed.hp_bar.global_position + Vector3(0.0, 0.18, 0.0)
				if not cam.is_position_behind(bar_pt):
					unit_bar_pts.append(cam.unproject_position(bar_pt))
		if _cached_ctrl_node != null and is_instance_valid(_cached_ctrl_node) and _cached_ctrl_node.sim != null:
			var lanes_arr: Array[float] = _cached_ctrl_node.sim.lanes
			for u_var: Variant in _cached_ctrl_node.sim.units:
				var u_d: Dictionary = u_var as Dictionary
				if float(u_d.get("hp", 0.0)) <= 0.0:
					continue
				var suid: int = int(u_d.get("id", -1))
				if seen_unit_ids.has(suid):
					continue
				var ux: float = float(u_d.get("x", 0.0))
				var ulane: int = clampi(int(u_d.get("lane", 1)), 0, maxi(0, lanes_arr.size() - 1))
				var base_lz: float = lanes_arr[ulane] if not lanes_arr.is_empty() else 0.0
				var sbar_world: Vector3 = Vector3(ux, 2.75, base_lz + UnitView.z_jitter(suid))
				if not cam.is_position_behind(sbar_world):
					unit_bar_pts.append(cam.unproject_position(sbar_world))
		if _cached_arena_node != null and is_instance_valid(_cached_arena_node):
			for sv_dict: Dictionary in [_cached_arena_node.tower_views, _cached_arena_node.core_views]:
				for sv_var: Variant in sv_dict.values():
					var sv: StructureView = sv_var as StructureView
					if sv != null and sv.visible and sv.hp_bar != null and sv.hp_bar.visible:
						var st_world: Vector3 = sv.hp_bar.global_position
						if not cam.is_position_behind(st_world):
							struct_bar_pts.append(cam.unproject_position(st_world))

		var callout_screen_pts: Array[Dictionary] = []
		for c_rec_p: Dictionary in kept_callouts:
			var cp_w: Vector3 = c_rec_p.get("pos", Vector3.ZERO) as Vector3
			if not cam.is_position_behind(cp_w):
				callout_screen_pts.append({
					"sp": cam.unproject_position(cp_w),
					"hw": float(c_rec_p.get("half_w_px", 76.0)),
					"hh": float(c_rec_p.get("half_h_px", 16.0)),
				})

		var offsets: Array[Vector2] = [
			Vector2(0.0, 0.0),
			Vector2(0.0, 0.62),
			Vector2(0.0, 1.24),
			Vector2(1.85, 0.35),
			Vector2(-1.85, 0.35),
			Vector2(1.25, 0.85),
			Vector2(-1.25, 0.85),
			Vector2(0.0, -0.58),
			Vector2(2.45, -0.25),
			Vector2(-2.45, -0.25),
		]
		var found_clear: bool = false
		var best_score: float = -INF
		var best_x: float = pos.x
		var best_y: float = base_y
		var sx_scale: float = vp_sz.x / 1280.0
		var sy_scale: float = vp_sz.y / 720.0
		for off: Vector2 in offsets:
			var cx: float = pos.x + off.x
			var cy: float = maxf(1.05, base_y + off.y)
			var sp: Vector2 = cam.unproject_position(Vector3(cx, cy, pos.z))
			var sp_peak: Vector2 = cam.unproject_position(Vector3(cx, cy + float_rise, pos.z))
			var left_x: float = sp.x - my_half_w
			var right_x: float = sp.x + my_half_w
			var raw_top_safe: float = 78.0
			if left_x < 520.0 * sx_scale:
				raw_top_safe = 102.0
			elif left_x < 890.0 * sx_scale and right_x > 695.0 * sx_scale:
				raw_top_safe = 98.0
			elif right_x >= 890.0 * sx_scale:
				raw_top_safe = 84.0
			var top_safe_y: float = raw_top_safe * sy_scale
			var in_bounds: bool = (sp_peak.y - my_half_h >= top_safe_y) and (sp.y + my_half_h <= vp_sz.y - 155.0 * sy_scale) and (sp.x >= my_half_w + 14.0) and (sp.x <= vp_sz.x - my_half_w - 14.0)
			var overlaps: bool = false
			var min_clear: float = 9999.0
			for csp: Dictionary in callout_screen_pts:
				var op: Vector2 = csp["sp"] as Vector2
				var dx_gap: float = absf(sp.x - op.x) - (my_half_w + float(csp["hw"]) + 10.0)
				var dy_gap: float = absf(sp.y - op.y) - (my_half_h + float(csp["hh"]) + 8.0)
				if dx_gap < 0.0 and dy_gap < 0.0:
					overlaps = true
				min_clear = minf(min_clear, maxf(dx_gap, dy_gap))
			for ub_sp: Vector2 in unit_bar_pts:
				var u_dx_gap: float = absf(sp.x - ub_sp.x) - (my_half_w + 46.0)
				var u_dy_gap: float = absf(sp.y - ub_sp.y) - (my_half_h + 20.0)
				if u_dx_gap < 0.0 and u_dy_gap < 0.0:
					overlaps = true
				min_clear = minf(min_clear, maxf(u_dx_gap, u_dy_gap))
			for sb_sp: Vector2 in struct_bar_pts:
				var s_dx_gap: float = absf(sp.x - sb_sp.x) - (my_half_w + 52.0)
				var s_dy_gap: float = absf(sp.y - sb_sp.y) - (my_half_h + 16.0)
				if s_dx_gap < 0.0 and s_dy_gap < 0.0:
					overlaps = true
				min_clear = minf(min_clear, maxf(s_dx_gap, s_dy_gap))
			if in_bounds and not overlaps:
				cand_x = cx
				cand_y = cy
				found_clear = true
				break
			var top_pen: float = minf(0.0, (sp_peak.y - my_half_h) - top_safe_y) * 2.5
			var bot_pen: float = minf(0.0, (vp_sz.y - 155.0 * sy_scale) - (sp.y + my_half_h)) * 2.0
			var edge_pen: float = minf(sp.x - (my_half_w + 14.0), (vp_sz.x - my_half_w - 14.0) - sp.x)
			var score: float = min_clear + minf(0.0, edge_pen) + top_pen + bot_pen - off.length() * 5.0
			if score > best_score:
				best_score = score
				best_x = cx
				best_y = cy
		if not found_clear and best_score > -INF:
			cand_x = best_x
			cand_y = best_y
	else:
		var stack_idx: int = 0
		for _step: int in range(6):
			var overlaps: bool = false
			for c_rec2: Dictionary in kept_callouts:
				var cp: Vector3 = c_rec2.get("pos", Vector3.ZERO) as Vector3
				if absf(cp.x - cand_x) < 4.4 and absf(cp.z - pos.z) < 2.6 and (absf(cp.y - cand_y) < 0.82 or absf((cp.y + 0.22) - cand_y) < 0.82):
					overlaps = true
					break
			if not overlaps:
				break
			stack_idx += 1
			cand_y += 0.84
			if stack_idx >= 2:
				cand_x = pos.x + (0.42 if stack_idx % 2 == 0 else -0.42)

	kept_callouts.append({
		"lbl": lbl,
		"pos": Vector3(cand_x, cand_y, pos.z),
		"time_ms": now_ms,
		"half_w_px": my_half_w,
		"half_h_px": my_half_h,
		"is_spell": is_spell,
	})
	_active_callouts = kept_callouts

	lbl.position = Vector3(cand_x, cand_y, pos.z)
	lbl.scale = Vector3.ONE * (0.48 if is_spell else 0.55)

	var pill_prio: int = 57 if is_spell else 53
	var border_prio: int = 56 if is_spell else 52
	var pill_bg_col: Color = Color(0.05, 0.035, 0.09, 0.98) if is_spell else Color(0.035, 0.027, 0.06, 0.96)

	var pill: MeshInstance3D = lbl.get_node_or_null("PillBg") as MeshInstance3D
	var pill_mat: StandardMaterial3D = null
	if pill != null:
		var pq: QuadMesh = pill.mesh as QuadMesh
		if pq != null:
			pq.size = Vector2(pill_w, pill_h)
		pill.visible = true
		pill_mat = pill.material_override as StandardMaterial3D
		if pill_mat != null:
			pill_mat.render_priority = pill_prio
			pill_mat.no_depth_test = true
			pill_mat.albedo_color = pill_bg_col

	var border: MeshInstance3D = lbl.get_node_or_null("BorderBg") as MeshInstance3D
	var border_mat: StandardMaterial3D = null
	if border != null:
		var bq: QuadMesh = border.mesh as QuadMesh
		if bq != null:
			bq.size = Vector2(pill_w + (0.13 if is_spell else 0.08), pill_h + (0.11 if is_spell else 0.08))
		border.visible = true
		border_mat = border.material_override as StandardMaterial3D
		if border_mat != null:
			border_mat.render_priority = border_prio
			border_mat.no_depth_test = true
			border_mat.albedo_color = Color(border_col.r, border_col.g, border_col.b, 0.96)

	var sync_alpha: Callable = func(a: float) -> void:
		lbl.modulate = Color(col.r, col.g, col.b, a)
		lbl.outline_modulate = Color(0.035, 0.027, 0.06, a)
		if pill_mat != null:
			pill_mat.albedo_color = Color(pill_bg_col.r, pill_bg_col.g, pill_bg_col.b, pill_bg_col.a * a)
		if border_mat != null:
			border_mat.albedo_color = Color(border_col.r, border_col.g, border_col.b, 0.96 * a)

	var hold_t: float = 1.12 if is_spell else 0.92
	var tw_alpha: Tween = _track_tween(create_tween())
	tw_alpha.tween_interval(hold_t)
	tw_alpha.tween_method(sync_alpha, 1.0, 0.0, 0.25).set_ease(Tween.EASE_IN)

	var tw: Tween = _track_tween(create_tween().set_parallel(true))
	tw.tween_property(lbl, "scale", Vector3.ONE * (1.06 if is_spell else 1.0), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "position:y", lbl.position.y + float_rise, hold_t + 0.25).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func() -> void:
		lbl.visible = false
		lbl.scale = Vector3.ONE
		lbl.outline_size = 10
		lbl.render_priority = 55
		lbl.outline_render_priority = 54
		lbl.modulate = Color.WHITE
		lbl.outline_modulate = Color(0.035, 0.027, 0.06, 1.0)
		if is_instance_valid(pill):
			pill.visible = false
		if is_instance_valid(border):
			border.visible = false
		if not _callout_pool.has(lbl):
			_callout_pool.append(lbl)
	)


func _spawn_single_slash(
	pos: Vector3,
	dir_sign: float,
	color: Color,
	scale_mult: float,
	tilt_deg: float,
	weapon_style: int = 0,
	core_col: Color = Color(-1.0, 0.0, 0.0, 0.0),
) -> void:
	if _slash_pool.is_empty():
		return
	var smi: MeshInstance3D = _slash_pool.pop_back()
	smi.visible = true
	smi.position = pos + Vector3(dir_sign * 0.45, 0.92, 0.0)
	var yaw: float = 0.0 if dir_sign >= 0.0 else PI
	smi.rotation = Vector3(deg_to_rad(tilt_deg), yaw, 0.0)
	smi.scale = Vector3.ONE * scale_mult

	var smat: ShaderMaterial = smi.material_override as ShaderMaterial
	if smat != null:
		var use_core: Color = core_col if core_col.r >= 0.0 else color.lerp(Color("#FFFBEB"), 0.42)
		smat.set_shader_parameter("slash_color", color)
		smat.set_shader_parameter("core_color", use_core)
		smat.set_shader_parameter("weapon_style", weapon_style)
		smat.set_shader_parameter("intensity", 1.42 * _flash_scale())
		smat.set_shader_parameter("progress", 0.05)
		var dur: float = 0.21 if weapon_style == 1 else (0.28 if weapon_style == 2 else 0.24)
		var tw: Tween = _track_tween(create_tween())
		tw.tween_method(func(v: float) -> void:
			smat.set_shader_parameter("progress", v)
		, 0.05, 1.0, dur)
		tw.tween_callback(func() -> void:
			smi.visible = false
			_slash_pool.append(smi)
		)
	else:
		smi.visible = false
		_slash_pool.append(smi)


func projectile(from_pos: Vector3, to_pos: Vector3, color: Color) -> void:
	ranged_projectile(from_pos, to_pos, "", color)


func ranged_projectile(from_pos: Vector3, to_pos: Vector3, hero_id: String, color: Color, arc_h: float = -1.0) -> void:
	var pal: Dictionary = hero_palette(hero_id) if hero_id != "" else {}
	var weapon: String = str(pal.get("weapon", "staff")) if not pal.is_empty() else "staff"
	var c_pri: Color = parse_admin_color(color, Color("#38BDF8"))
	var c_acc: Color = (pal.get("accent", c_pri.lerp(Color("#FEF08A"), 0.40)) as Color) if not pal.is_empty() else c_pri.lerp(Color("#FEF08A"), 0.40)
	var w_scale: float = _weapon_vfx_scale()
	var flash_m: float = _flash_scale()

	if weapon == "bow" and not _arrow_pool.is_empty():
		var rec: Dictionary = _arrow_pool.pop_back()
		var rig: Node3D = rec["rig"] as Node3D
		var shaft_sm: ShaderMaterial = rec.get("shaft_mat", null) as ShaderMaterial
		var head_mat: StandardMaterial3D = rec["head_mat"] as StandardMaterial3D
		if shaft_sm != null:
			shaft_sm.set_shader_parameter("beam_color", c_pri)
			shaft_sm.set_shader_parameter("fade", 1.0)
			shaft_sm.set_shader_parameter("intensity", 1.42 * flash_m)
		head_mat.albedo_color = c_acc

		var p0: Vector3 = from_pos + Vector3(0.0, 1.04, 0.0)
		var p2: Vector3 = to_pos + Vector3(0.0, 0.90, 0.0)
		var apex: float = arc_h if arc_h >= 0.0 else 0.34
		var p1: Vector3 = (p0 + p2) * 0.5 + Vector3(0.0, apex * 2.0, 0.0)
		var rig_s: Vector3 = Vector3.ONE * w_scale

		rig.visible = true
		_orient_along_tangent(rig, p0, p1 - p0, rig_s)

		var tw_a: Tween = _track_tween(create_tween())
		tw_a.tween_method(func(t: float) -> void:
			if not is_instance_valid(rig):
				return
			var pos_t: Vector3 = p0.lerp(p1, t).lerp(p1.lerp(p2, t), t)
			var tang: Vector3 = 2.0 * ((1.0 - t) * (p1 - p0) + t * (p2 - p1))
			_orient_along_tangent(rig, pos_t, tang, rig_s)
		, 0.0, 1.0, 0.16)
		tw_a.tween_callback(func() -> void:
			if is_instance_valid(rig):
				rig.visible = false
				rig.transform = Transform3D.IDENTITY
				_arrow_pool.append(rec)
			hit_spark(to_pos, c_acc)
		)
		return

	if weapon in ["hammer", "sword", "daggers"] and not _thrown_weapon_pool.is_empty():
		var rec_w: Dictionary = _thrown_weapon_pool.pop_back()
		var rig_w: Node3D = rec_w["rig"] as Node3D
		var spin_piv: Node3D = rec_w["spin_piv"] as Node3D
		var maul_grp: Node3D = rec_w["maul_grp"] as Node3D
		var blade_grp: Node3D = rec_w["blade_grp"] as Node3D
		var pri_mat: StandardMaterial3D = rec_w["pri_mat"] as StandardMaterial3D
		var acc_mat: StandardMaterial3D = rec_w["acc_mat"] as StandardMaterial3D

		var is_maul: bool = (weapon == "hammer")
		maul_grp.visible = is_maul
		blade_grp.visible = not is_maul
		pri_mat.albedo_color = c_pri
		pri_mat.emission = c_pri
		pri_mat.emission_energy_multiplier = 1.30 * flash_m
		acc_mat.albedo_color = c_acc

		var p0_w: Vector3 = from_pos + Vector3(0.0, 1.18, 0.0)
		var p2_w: Vector3 = to_pos + Vector3(0.0, 0.88, 0.0)
		var apex_w: float = arc_h if arc_h >= 0.0 else 1.05
		var p1_w: Vector3 = (p0_w + p2_w) * 0.5 + Vector3(0.0, apex_w * 2.0, 0.0)
		var rig_sw: Vector3 = Vector3.ONE * ((0.88 if weapon == "daggers" else 1.08) * w_scale)

		rig_w.visible = true
		spin_piv.rotation = Vector3.ZERO
		_orient_along_tangent(rig_w, p0_w, p1_w - p0_w, rig_sw)

		var tw_w: Tween = _track_tween(create_tween())
		tw_w.tween_method(func(t: float) -> void:
			if not is_instance_valid(rig_w):
				return
			var pos_t: Vector3 = p0_w.lerp(p1_w, t).lerp(p1_w.lerp(p2_w, t), t)
			var tang: Vector3 = 2.0 * ((1.0 - t) * (p1_w - p0_w) + t * (p2_w - p1_w))
			_orient_along_tangent(rig_w, pos_t, tang, rig_sw)
			spin_piv.rotation.x = -t * TAU * 2.25
		, 0.0, 1.0, 0.24)
		tw_w.tween_callback(func() -> void:
			if is_instance_valid(rig_w):
				rig_w.visible = false
				rig_w.transform = Transform3D.IDENTITY
				spin_piv.rotation = Vector3.ZERO
				_thrown_weapon_pool.append(rec_w)
			spawn_ring(to_pos, c_pri, 1.06 * w_scale, 0.28)
			hit_spark(to_pos, c_acc)
		)
		return

	if not _comet_pool.is_empty():
		var rec_c: Dictionary = _comet_pool.pop_back()
		var rig_c: Node3D = rec_c["rig"] as Node3D
		var core_mat: StandardMaterial3D = rec_c["core_mat"] as StandardMaterial3D
		var corona_mat: StandardMaterial3D = rec_c["corona_mat"] as StandardMaterial3D
		var halo_mat: ShaderMaterial = rec_c.get("halo_mat", null) as ShaderMaterial
		var halo_piv: Node3D = rec_c["halo_piv"] as Node3D
		var tail_sm: ShaderMaterial = rec_c.get("tail_mat", null) as ShaderMaterial

		core_mat.albedo_color = c_acc
		corona_mat.albedo_color = Color(c_pri.r, c_pri.g, c_pri.b, 0.44)
		if halo_mat != null:
			halo_mat.set_shader_parameter("rune_color", c_acc)
			halo_mat.set_shader_parameter("progress", 0.46)
			halo_mat.set_shader_parameter("intensity", 1.38 * flash_m)
		if tail_sm != null:
			tail_sm.set_shader_parameter("beam_color", c_pri)
			tail_sm.set_shader_parameter("fade", 1.0)
			tail_sm.set_shader_parameter("intensity", 1.40 * flash_m)

		var p0_c: Vector3 = from_pos + Vector3(0.0, 1.22, 0.0)
		var p2_c: Vector3 = to_pos + Vector3(0.0, 0.90, 0.0)
		var apex_c: float = arc_h if arc_h >= 0.0 else 0.78
		var p1_c: Vector3 = (p0_c + p2_c) * 0.5 + Vector3(0.0, apex_c * 2.0, 0.0)
		var rig_sc: Vector3 = Vector3.ONE * w_scale

		rig_c.visible = true
		halo_piv.rotation = Vector3.ZERO
		_orient_along_tangent(rig_c, p0_c, p1_c - p0_c, rig_sc)

		var tw_c: Tween = _track_tween(create_tween())
		tw_c.tween_method(func(t: float) -> void:
			if not is_instance_valid(rig_c):
				return
			var pos_t: Vector3 = p0_c.lerp(p1_c, t).lerp(p1_c.lerp(p2_c, t), t)
			var tang: Vector3 = 2.0 * ((1.0 - t) * (p1_c - p0_c) + t * (p2_c - p1_c))
			_orient_along_tangent(rig_c, pos_t, tang, rig_sc)
			halo_piv.rotation.z = t * TAU * 1.65
		, 0.0, 1.0, 0.22)
		tw_c.tween_callback(func() -> void:
			if is_instance_valid(rig_c):
				rig_c.visible = false
				rig_c.transform = Transform3D.IDENTITY
				halo_piv.rotation = Vector3.ZERO
				_comet_pool.append(rec_c)
			spawn_ring(to_pos, c_pri, 0.90 * w_scale, 0.24)
			hit_spark(to_pos, c_acc)
		)
		return

	# Overflow fallback pool
	if _proj_pool.is_empty():
		return
	var is_bow: bool = (weapon == "bow")
	var use_arc: float = arc_h if arc_h >= 0.0 else (0.30 if is_bow else 0.78)
	var mi: MeshInstance3D = _proj_pool.pop_back()
	mi.visible = true
	var sm: ShaderMaterial = mi.material_override as ShaderMaterial
	if sm != null:
		sm.set_shader_parameter("beam_color", c_pri)
		sm.set_shader_parameter("fade", 1.0)
		sm.set_shader_parameter("intensity", 1.42 * flash_m)

	var fb_p0: Vector3 = from_pos + Vector3(0.0, 1.06 if is_bow else 1.22, 0.0)
	var fb_p2: Vector3 = to_pos + Vector3(0.0, 0.90, 0.0)
	var fb_p1: Vector3 = (fb_p0 + fb_p2) * 0.5 + Vector3(0.0, use_arc * 2.0, 0.0)
	var fb_s: Vector3 = (Vector3(0.68, 1.38, 0.68) if is_bow else Vector3(1.32, 0.92, 1.32)) * w_scale
	mi.position = fb_p0
	mi.scale = fb_s

	var tw_fb: Tween = _track_tween(create_tween())
	tw_fb.tween_method(func(t: float) -> void:
		if not is_instance_valid(mi):
			return
		var pos_t: Vector3 = fb_p0.lerp(fb_p1, t).lerp(fb_p1.lerp(fb_p2, t), t)
		var tang: Vector3 = 2.0 * ((1.0 - t) * (fb_p1 - fb_p0) + t * (fb_p2 - fb_p1))
		_orient_along_tangent(mi, pos_t, tang, fb_s)
		mi.rotate_object_local(Vector3.RIGHT, -PI * 0.5)
	, 0.0, 1.0, 0.16 if is_bow else 0.22)
	tw_fb.tween_callback(func() -> void:
		mi.visible = false
		mi.transform = Transform3D.IDENTITY
		_proj_pool.append(mi)
		hit_spark(to_pos, c_acc)
		if not is_bow:
			spawn_ring(to_pos, c_pri, 0.88, 0.24)
	)


func hit_spark(pos: Vector3, color: Color) -> void:
	if _spark_pool.is_empty():
		return
	var cp: CPUParticles3D = _spark_pool.pop_back()
	cp.amount = maxi(4, int(round(10.0 * _quality_mult())))
	cp.color = color
	cp.position = pos + Vector3(0.0, 0.88, 0.0)
	cp.restart()
	cp.emitting = true
	get_tree().create_timer(0.32).timeout.connect(func() -> void:
		if is_instance_valid(cp):
			cp.emitting = false
			_spark_pool.append(cp)
	)


func spawn_ring(pos: Vector3, color: Color, radius: float = 1.35, duration: float = 0.45) -> void:
	if _rune_pool.is_empty():
		return
	var eff_r: float = minf(maxf(0.25, radius), 3.2)
	var cx: float = clampf(pos.x, -BRIDGE_HALF_X + eff_r * 0.82, BRIDGE_HALF_X - eff_r * 0.82)
	var cz: float = clampf(pos.z, -BRIDGE_HALF_Z + eff_r * 0.88, BRIDGE_HALF_Z - eff_r * 0.88)
	var rmi: MeshInstance3D = _rune_pool.pop_back()
	rmi.visible = true
	rmi.position = Vector3(cx, 0.055, cz)
	rmi.scale = Vector3(eff_r, 1.0, eff_r)
	var rmat: ShaderMaterial = rmi.material_override as ShaderMaterial
	if rmat != null:
		rmat.set_shader_parameter("rune_color", color)
		rmat.set_shader_parameter("intensity", 1.40 * _flash_scale())
		rmat.set_shader_parameter("progress", 0.05)
		var tw: Tween = create_tween()
		tw.tween_method(func(v: float) -> void:
			rmat.set_shader_parameter("progress", v)
		, 0.05, 1.0, duration)
		tw.tween_callback(func() -> void:
			rmi.visible = false
			_rune_pool.append(rmi)
		)
	else:
		rmi.visible = false
		_rune_pool.append(rmi)


static func _scorch_char_color_for(kind: int) -> Color:
	match kind:
		0:
			return Color(0.065, 0.032, 0.028, 1.0)
		1:
			return Color(0.045, 0.055, 0.115, 1.0)
		2:
			return Color(0.035, 0.135, 0.245, 1.0)
		3:
			return Color(0.075, 0.022, 0.135, 1.0)
		_:
			return Color(0.075, 0.062, 0.058, 1.0)


func spawn_ground_scorch(
	pos: Vector3,
	radius: float,
	kind: int,
	primary_col: Color,
	hold_sec: float = 3.2,
	fade_sec: float = 1.1,
) -> void:
	if not is_inside_tree():
		return
	var scorch_int: float = float(_juice_cfg().get("groundScorchIntensity", 1.0))
	if scorch_int <= 0.01:
		return

	var rec: Dictionary = {}
	if not _scorch_pool.is_empty():
		rec = _scorch_pool.pop_back()
	elif not _active_scorches.is_empty():
		rec = _active_scorches.pop_front()
		var old_tw: Tween = rec.get("tween", null) as Tween
		if old_tw != null and old_tw.is_valid():
			old_tw.kill()
		rec["tween"] = null
	else:
		return

	var mi: MeshInstance3D = rec.get("mi", null) as MeshInstance3D
	if mi == null or not is_instance_valid(mi):
		return

	var cx: float = clampf(pos.x, -13.6, 13.6)
	var cz: float = clampf(pos.z, -6.35, 6.35)
	var cy: float = 0.0272 + float(_scorch_seq % 6) * 0.0008
	var seq_idx: int = _scorch_seq
	_scorch_seq += 1

	var use_kind: int = clampi(kind, 0, 4)
	var char_col: Color = _scorch_char_color_for(use_kind)
	var eff_r: float = clampf(radius, 0.45, 3.6)
	var yaw: float = float((seq_idx * 73) % 360) * (PI / 180.0)

	mi.position = Vector3(cx, cy, cz)
	mi.rotation = Vector3(0.0, yaw, 0.0)
	mi.scale = Vector3(eff_r * 0.58, 1.0, eff_r * 0.58)
	mi.visible = true

	var smat: ShaderMaterial = rec.get("smat", null) as ShaderMaterial
	var fb_mat: StandardMaterial3D = rec.get("fb_mat", null) as StandardMaterial3D
	if smat != null:
		smat.set_shader_parameter("scorch_kind", use_kind)
		smat.set_shader_parameter("char_color", char_col)
		smat.set_shader_parameter("accent_color", primary_col)
		smat.set_shader_parameter("intensity", scorch_int)
		smat.set_shader_parameter("fade", 1.0)
		smat.set_shader_parameter("seed_offset", float(seq_idx) * 1.618)
	elif fb_mat != null:
		var fb_a: float = clampf(0.68 * clampf(scorch_int, 0.0, 1.35), 0.0, 0.86)
		fb_mat.albedo_color = Color(char_col.r, char_col.g, char_col.b, fb_a)

	_active_scorches.append(rec)

	var use_hold: float = maxf(0.10, hold_sec)
	var use_fade: float = maxf(0.15, fade_sec)
	var tw: Tween = _track_tween(create_tween())
	rec["tween"] = tw
	tw.tween_property(mi, "scale", Vector3(eff_r, 1.0, eff_r), 0.10).set_ease(Tween.EASE_OUT)
	tw.tween_interval(use_hold)
	tw.tween_method(func(f: float) -> void:
		if smat != null:
			smat.set_shader_parameter("fade", f)
		elif fb_mat != null:
			var cur_a: float = clampf(0.68 * clampf(scorch_int, 0.0, 1.35) * f, 0.0, 0.86)
			fb_mat.albedo_color = Color(char_col.r, char_col.g, char_col.b, cur_a)
	, 1.0, 0.0, use_fade).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_recycle_single_scorch(rec)
	)


func _recycle_single_scorch(rec: Dictionary) -> void:
	var old_tw: Tween = rec.get("tween", null) as Tween
	if old_tw != null and old_tw.is_valid():
		old_tw.kill()
	rec["tween"] = null
	var mi: MeshInstance3D = rec.get("mi", null) as MeshInstance3D
	if mi != null and is_instance_valid(mi):
		mi.visible = false
	_active_scorches.erase(rec)
	if not _scorch_pool.has(rec):
		_scorch_pool.append(rec)


func _recycle_all_scorches() -> void:
	for i: int in range(_active_scorches.size() - 1, -1, -1):
		var rec: Dictionary = _active_scorches[i]
		var old_tw: Tween = rec.get("tween", null) as Tween
		if old_tw != null and old_tw.is_valid():
			old_tw.kill()
		rec["tween"] = null
		var mi: MeshInstance3D = rec.get("mi", null) as MeshInstance3D
		if mi != null and is_instance_valid(mi):
			mi.visible = false
		if not _scorch_pool.has(rec):
			_scorch_pool.append(rec)
	_active_scorches.clear()


func spawn_pillar(pos: Vector3, color: Color, radius: float = 0.95, height_s: float = 1.0, duration: float = 0.55, intensity_mult: float = 1.0) -> void:
	if _pillar_pool.is_empty():
		return
	var pmi: MeshInstance3D = _pillar_pool.pop_back()
	pmi.visible = true
	pmi.position = Vector3(pos.x, 2.25 * height_s, pos.z)
	pmi.scale = Vector3(radius, height_s, radius)
	var pmat: ShaderMaterial = pmi.material_override as ShaderMaterial
	if pmat != null:
		pmat.set_shader_parameter("pillar_color", color)
		pmat.set_shader_parameter("intensity", 1.08 * _flash_scale() * intensity_mult)
		pmat.set_shader_parameter("fade", 1.0)
		var tw: Tween = create_tween()
		tw.tween_method(func(v: float) -> void:
			pmat.set_shader_parameter("fade", v)
		, 1.0, 0.0, duration)
		tw.tween_callback(func() -> void:
			pmi.visible = false
			_pillar_pool.append(pmi)
		)
	else:
		pmi.visible = false
		_pillar_pool.append(pmi)


func spawn_dome(pos: Vector3, color: Color, radius: float = 1.35, duration: float = 0.62, intensity_mult: float = 1.0) -> void:
	if _dome_pool.is_empty():
		return
	var dmi: MeshInstance3D = _dome_pool.pop_back()
	dmi.visible = true
	dmi.position = Vector3(pos.x, radius * 0.72, pos.z)
	dmi.scale = Vector3.ONE * (radius * 0.4)
	var dmat: ShaderMaterial = dmi.material_override as ShaderMaterial
	if dmat != null:
		dmat.set_shader_parameter("dome_color", Color(color.r, color.g, color.b, 0.82))
		dmat.set_shader_parameter("base_glow", 0.02)
		dmat.set_shader_parameter("rim_power", 3.4)
		dmat.set_shader_parameter("intensity", 1.25 * _flash_scale() * intensity_mult)
		dmat.set_shader_parameter("fade", 1.0)
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_property(dmi, "scale", Vector3.ONE * radius, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(v: float) -> void:
			dmat.set_shader_parameter("fade", v)
		, 1.0, 0.0, duration)
		tw.chain().tween_callback(func() -> void:
			dmi.visible = false
			_dome_pool.append(dmi)
		)
	else:
		dmi.visible = false
		_dome_pool.append(dmi)


func spawn_beam(from_pos: Vector3, to_pos: Vector3, color: Color, thickness: float = 1.0, duration: float = 0.36) -> void:
	if _beam_pool.is_empty():
		return
	var bmi: MeshInstance3D = _beam_pool.pop_back()
	bmi.visible = true
	var a: Vector3 = from_pos + Vector3(0.0, 0.95, 0.0)
	var b: Vector3 = to_pos + Vector3(0.0, 0.95, 0.0)
	var diff: Vector3 = b - a
	var dist: float = maxf(0.3, diff.length())
	bmi.position = (a + b) * 0.5
	if dist > 0.31:
		bmi.look_at_from_position(bmi.position, b, Vector3.UP)
		bmi.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	bmi.scale = Vector3(thickness, dist, thickness)
	var sm: ShaderMaterial = bmi.material_override as ShaderMaterial
	if sm != null:
		sm.set_shader_parameter("beam_color", color)
		sm.set_shader_parameter("intensity", 1.44 * _flash_scale())
		sm.set_shader_parameter("fade", 1.0)
		var tw: Tween = create_tween()
		tw.tween_method(func(v: float) -> void:
			sm.set_shader_parameter("fade", v)
		, 1.0, 0.0, duration)
		tw.tween_callback(func() -> void:
			bmi.visible = false
			bmi.rotation = Vector3.ZERO
			_beam_pool.append(bmi)
		)
	else:
		bmi.visible = false
		_beam_pool.append(bmi)


func hero_skill_vfx(hero_id: String, caster_pos: Vector3, target_pos: Vector3, side: int, skill_label: String = "", callout_y: float = 3.25) -> void:
	var dir_s: float = 1.0 if side == 0 else -1.0
	var imp: Vector3 = target_pos if target_pos.distance_to(caster_pos) > 0.05 else (caster_pos + Vector3(dir_s * 1.8, 0.0, 0.0))
	var pal: Dictionary = hero_palette(hero_id)
	var c_pri: Color = pal.get("primary", Color("#FACC15")) as Color
	var c_acc: Color = pal.get("accent", Color("#FEF08A")) as Color
	var weapon: String = str(pal.get("weapon", "sword"))
	var w_style: int = _weapon_style_for(weapon)
	var w_scale: float = _weapon_vfx_scale()

	charge_ring(caster_pos, c_pri, 1.95, 0.28)
	var resolved_lbl: String = skill_label
	if resolved_lbl == "" and GameData != null:
		resolved_lbl = str(GameData.get_hero(hero_id).get("ability", ""))
	if resolved_lbl != "":
		skill_callout(caster_pos, resolved_lbl, side, callout_y, false, hero_id)

	match hero_id:
		"solan": # Nhật Trảm — Giant descending Sky-Sword + Solar Pillar!
			_spawn_sky_sword(imp, c_pri, 0.24, c_acc)
			spawn_pillar(imp, c_acc, 1.15 * w_scale, 1.25, 0.62)
			spawn_ring(imp, c_pri, 2.4, 0.58)
			spawn_ground_scorch(imp, 1.95 * w_scale, 0, c_pri, 3.4, 1.1)
			_trigger_burst(imp + Vector3(0, 0.8, 0), c_acc, 24)
		"seren": # Thái Dương Ấn — Radiant Solar Flare column + Stun Rune
			spawn_pillar(imp, c_acc, 1.35 * w_scale, 1.5, 0.65)
			spawn_ring(imp, c_pri, 2.5, 0.62)
			spawn_dome(imp, c_acc, 1.6, 0.48)
			spawn_ground_scorch(imp, 2.05 * w_scale, 0, c_acc, 3.4, 1.1)
		"aurelia": # Ánh Sáng Hộ Mệnh — Prismatic Beam + Barrier Dome
			spawn_beam(caster_pos, caster_pos + Vector3(dir_s * 1.6, 0, 0), c_acc, 1.2 * w_scale, 0.42)
			spawn_dome(caster_pos, c_pri, 1.55, 0.72)
			spawn_ring(caster_pos, c_acc, 1.8, 0.5)
		"ezran": # Tinh Tiễn — High-energy Mystic Shot Laser!
			spawn_beam(caster_pos, imp, c_pri, 1.55 * w_scale, 0.38)
			spawn_ring(imp, c_acc, 1.5, 0.42)
			_trigger_burst(imp + Vector3(0, 0.9, 0), c_acc, 20)
		"brann": # Rễ Nguồn — Nature Pulse + Healing Pillar
			spawn_ring(caster_pos, c_pri, 3.0, 0.68)
			spawn_pillar(caster_pos, c_acc, 1.1, 0.85, 0.65)
			spawn_ground_scorch(caster_pos, 2.15 * w_scale, 4, c_pri, 3.3, 1.1)
			_trigger_burst(caster_pos + Vector3(0, 0.8, 0), c_acc, 22)
		"lyra": # Mưa Tên — 5-Arrow Volley!
			spawn_ring(caster_pos, c_pri, 1.3, 0.35)
			for i: int in range(-2, 3):
				var spread_target: Vector3 = imp + Vector3(float(i) * 0.35, 0.0, float(i) * 0.38)
				ranged_projectile(caster_pos, spread_target, "lyra", c_acc if i % 2 == 0 else c_pri, 0.85 + absf(float(i)) * 0.15)
		"faelynn": # Mộng Hoa — Swirling Grove Dream Bloom
			spawn_ring(imp, c_acc, 3.0, 0.70)
			spawn_dome(imp, c_pri, 1.9, 0.55)
			_trigger_burst(imp + Vector3(0, 1.0, 0), c_acc.lightened(0.16), 22)
		"kira": # Vồ Mồi — Twin Ferocious Claw X-Slash + Lifesteal Siphon
			melee_slash(imp, dir_s, c_pri, 1.45 * w_scale, 30.0, true, w_style, c_acc)
			ranged_projectile(imp, caster_pos, "kira", c_pri, 0.55)
		"nyx": # Ám Kích — Blink Void Puff + X-Dagger Slash!
			spawn_ring(caster_pos, c_pri.darkened(0.14), 1.2, 0.35)
			melee_slash(imp, dir_s, c_pri, 1.55 * w_scale, 34.0, true, w_style, c_acc)
			_trigger_burst(imp + Vector3(0, 0.9, 0), c_acc, 22)
		"vesper": # Hố Sao — Abyssal Pool + Binding Vortex
			spawn_ring(imp, c_pri, 3.0, 0.78)
			spawn_pillar(imp, c_pri.darkened(0.12), 1.25, 0.9, 0.68)
			spawn_beam(caster_pos, imp, c_acc, 1.1 * w_scale, 0.35)
			spawn_ground_scorch(imp, 2.15 * w_scale, 3, c_pri, 3.5, 1.2)
		"zhar": # Nuốt Chửng — Jagged Void Spikes Erupting!
			_spawn_crystal_spikes(imp, c_pri, 5)
			spawn_ring(imp, c_acc, 2.1, 0.55)
			spawn_ground_scorch(imp, 1.80 * w_scale, 3, c_pri, 3.2, 1.1)
			ranged_projectile(imp, caster_pos, "zhar", c_acc, 0.45)
		"vael": # Mưa Hư Không — 6 Homing Void Arrows/Missiles!
			for m_i: int in range(6):
				var z_off: float = (float(m_i % 3) - 1.0) * 0.55
				ranged_projectile(caster_pos + Vector3(0, 0.4, z_off * 0.5), imp + Vector3(float(m_i) * 0.2, 0, z_off), "vael", c_acc if m_i % 2 == 0 else c_pri, 1.1 + float(m_i) * 0.14)
		"kael": # Băng Giáp — Unbreakable Ice Dome + Glacial Fissure
			spawn_dome(caster_pos, c_pri, 1.75, 0.75)
			spawn_ring(imp, c_acc, 2.5, 0.58)
			_spawn_crystal_spikes(imp, c_acc, 4)
			spawn_ground_scorch(imp, 1.90 * w_scale, 2, c_acc, 3.3, 1.1)
		"isolde": # Ngục Băng — Giant Ice Obelisk + Frost Nova!
			_spawn_crystal_spikes(imp, c_pri, 6)
			spawn_dome(imp, c_acc, 2.1, 0.68)
			spawn_ring(imp, c_acc.lightened(0.15), 2.6, 0.65)
			spawn_ground_scorch(imp, 2.05 * w_scale, 2, c_pri, 3.4, 1.1)
		"bjorn": # Băng Lao — Heavy Tectonic Frost Cleave + Blizzard Vortex
			melee_slash(imp, dir_s, c_pri, 1.65 * w_scale, 8.0 if w_style == 2 else 14.0, false, w_style, c_acc)
			spawn_ring(imp, c_pri, 2.2, 0.55)
			spawn_ground_scorch(imp, 1.85 * w_scale, 2, c_pri, 3.2, 1.1)
			_trigger_burst(imp + Vector3(0, 0.9, 0), c_acc, 20)
		"mira": # Suối Ngọc — Cascading Healing Wave!
			spawn_beam(caster_pos, caster_pos + Vector3(dir_s * 2.4, 0, 0), c_pri, 1.65 * w_scale, 0.48)
			spawn_pillar(caster_pos, c_acc, 0.95, 0.85, 0.58)
			spawn_ring(caster_pos, c_pri.lerp(c_acc, 0.5), 2.4, 0.55)
		"raiko": # Liên Tiễn — Overhead Thunderbolt + Forked Chain Lightning!
			spawn_pillar(imp, c_pri, 0.65, 1.8, 0.36)
			spawn_beam(caster_pos, imp, c_acc, 1.25 * w_scale, 0.28)
			spawn_beam(imp, imp + Vector3(dir_s * 1.6, 0.2, 0.55), c_pri, 0.95 * w_scale, 0.30)
			spawn_ring(imp, c_pri, 2.4, 0.48)
			spawn_ground_scorch(imp, 1.80 * w_scale, 1, c_pri, 3.2, 1.1)
		"orin": # Thiên Lôi — Storm Forge Pillar + Runic Shockwave
			spawn_pillar(imp, c_pri, 1.15, 1.15, 0.55)
			spawn_ring(imp, c_acc, 2.2, 0.52)
			spawn_ground_scorch(imp, 1.85 * w_scale, 1, c_acc, 3.2, 1.1)
			_trigger_burst(imp + Vector3(0, 1.0, 0), c_acc, 26)
		"zephyr": # Mắt Bão — Swirling Wind Pillar + Storm Dome
			spawn_pillar(caster_pos, c_acc, 1.25, 1.35, 0.68)
			spawn_dome(caster_pos, c_pri, 1.65, 0.68)
			spawn_ring(caster_pos, c_acc.lightened(0.12), 2.5, 0.55)
		"lumi": # Khúc Hồi Sinh — Twin Harmonic Starlight Chords!
			spawn_ring(caster_pos, c_acc, 2.8, 0.62)
			spawn_ring(caster_pos, c_pri, 1.9, 0.48)
			spawn_pillar(caster_pos, c_acc, 0.95, 0.9, 0.55)
		_:
			spawn_pillar(imp, c_pri, 1.0, 1.1, 0.5)
			spawn_ring(imp, c_acc, 2.0, 0.5)


func _spawn_sky_sword(pos: Vector3, col: Color, hold_dur: float = 0.24, guard_col: Color = Color(-1.0, 0.0, 0.0, 0.0)) -> void:
	var holder: Node3D = Node3D.new()
	holder.position = Vector3(pos.x, 5.2, pos.z)
	add_child(holder)
	_register_transient_spell_fx(holder)

	var blade: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.32, 3.4, 0.10)
	blade.mesh = bm
	blade.material_override = _make_beam_mat(col, 1.46)
	holder.add_child(blade)

	var guard: MeshInstance3D = MeshInstance3D.new()
	var gm: BoxMesh = BoxMesh.new()
	gm.size = Vector3(1.15, 0.22, 0.22)
	guard.mesh = gm
	guard.position = Vector3(0.0, 1.1, 0.0)
	var use_gcol: Color = guard_col if guard_col.r >= 0.0 else col.lightened(0.28)
	guard.material_override = _make_beam_mat(use_gcol, 1.44)
	holder.add_child(guard)

	var tw: Tween = holder.create_tween()
	tw.tween_property(holder, "position:y", 1.35, 0.14).set_ease(Tween.EASE_IN)
	tw.tween_interval(hold_dur)
	tw.tween_property(holder, "scale", Vector3(0.1, 1.4, 0.1), 0.18)
	tw.tween_callback(func() -> void:
		_cleanup_transient_spell_fx(holder)
	)


func _spawn_crystal_spikes(pos: Vector3, col: Color, count: int, hold_dur: float = 0.28) -> void:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	add_child(holder)
	_register_transient_spell_fx(holder)
	var mat: Material = _make_beam_mat(col, 1.42)
	for i: int in range(count):
		var ang: float = float(i) * TAU / float(maxi(1, count))
		var r: float = 0.65 if i > 0 else 0.0
		var sp: MeshInstance3D = MeshInstance3D.new()
		var pm: PrismMesh = PrismMesh.new()
		pm.size = Vector3(0.45, 1.85 if i == 0 else 1.25, 0.45)
		sp.mesh = pm
		sp.position = Vector3(cos(ang) * r, 0.6, sin(ang) * r)
		sp.rotation = Vector3(cos(ang) * 0.22, ang, sin(ang) * 0.22)
		sp.material_override = mat
		holder.add_child(sp)
	holder.scale = Vector3(0.2, 0.1, 0.2)
	var tw: Tween = holder.create_tween()
	tw.tween_property(holder, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(hold_dur)
	tw.tween_property(holder, "scale:y", 0.05, 0.18)
	tw.tween_callback(func() -> void:
		_cleanup_transient_spell_fx(holder)
	)


func merge_beam(from_pos: Vector3, to_pos: Vector3, hero_id: String = "") -> void:
	var beam_col: Color = _merge_origin_color(hero_id, 3) if hero_id != "" else Color("#FACC15")
	beam_col = beam_col.lerp(Color("#FACC15"), 0.45)
	spawn_beam(from_pos, to_pos, beam_col, 1.35, 0.45)
	var orb: MeshInstance3D = MeshInstance3D.new()
	orb.mesh = _get_shared_merge_orb_mesh()
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var omat: StandardMaterial3D = StandardMaterial3D.new()
	omat.albedo_color = Color("#FEF08A")
	omat.emission_enabled = true
	omat.emission = beam_col
	omat.emission_energy_multiplier = 3.0 * _flash_scale()
	orb.material_override = omat
	var p0: Vector3 = from_pos + Vector3(0.0, 0.95, 0.0)
	var p1: Vector3 = to_pos + Vector3(0.0, 0.95, 0.0)
	orb.position = p0
	add_child(orb)
	_register_transient_spell_fx(orb)
	var tw: Tween = orb.create_tween()
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(orb):
			return
		var base_p: Vector3 = p0.lerp(p1, t)
		var spiral_r: float = 0.34 * sin(t * PI)
		var ang: float = t * TAU * 2.0
		orb.position = base_p + Vector3(cos(ang) * spiral_r, sin(t * PI) * 1.1, sin(ang) * spiral_r)
	, 0.0, 1.0, 0.18)
	tw.tween_callback(func() -> void:
		_cleanup_transient_spell_fx(orb)
	)


func deploy_dust(pos: Vector3, team_col: Color = Color("#CBD5E1")) -> void:
	spawn_ring(pos, team_col.lightened(0.25), 0.95, 0.28)
	if _dust_pool.is_empty():
		_trigger_burst(pos + Vector3(0.0, 0.12, 0.0), team_col.lerp(Color("#E2E8F0"), 0.65), 14)
		return
	var cp: CPUParticles3D = _dust_pool.pop_back()
	cp.amount = maxi(6, int(round(14.0 * _quality_mult())))
	var dcol: Color = team_col.lerp(Color("#E2E8F0"), 0.65)
	cp.color = Color(dcol.r, dcol.g, dcol.b, 0.78)
	cp.position = pos + Vector3(0.0, 0.08, 0.0)
	cp.restart()
	cp.emitting = true
	get_tree().create_timer(0.48).timeout.connect(func() -> void:
		if is_instance_valid(cp):
			cp.emitting = false
			_dust_pool.append(cp)
	)


func charge_ring(pos: Vector3, color: Color, radius: float = 1.9, duration: float = 0.26) -> void:
	if _rune_pool.is_empty():
		return
	var eff_r: float = minf(maxf(0.25, radius), 3.2)
	var cx: float = clampf(pos.x, -BRIDGE_HALF_X + eff_r * 0.82, BRIDGE_HALF_X - eff_r * 0.82)
	var cz: float = clampf(pos.z, -BRIDGE_HALF_Z + eff_r * 0.88, BRIDGE_HALF_Z - eff_r * 0.88)
	var rmi: MeshInstance3D = _rune_pool.pop_back()
	rmi.visible = true
	rmi.position = Vector3(cx, 0.06, cz)
	rmi.scale = Vector3(eff_r, 1.0, eff_r)
	var rmat: ShaderMaterial = rmi.material_override as ShaderMaterial
	if rmat != null:
		rmat.set_shader_parameter("rune_color", color)
		rmat.set_shader_parameter("intensity", 1.44 * _flash_scale())
		rmat.set_shader_parameter("progress", 0.92)
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_method(func(v: float) -> void:
			rmat.set_shader_parameter("progress", v)
		, 0.92, 0.12, duration)
		tw.tween_property(rmi, "scale", Vector3(eff_r * 0.42, 1.0, eff_r * 0.42), duration).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(func() -> void:
			rmi.visible = false
			_rune_pool.append(rmi)
		)
	else:
		rmi.visible = false
		_rune_pool.append(rmi)


func _spawn_ascending_crown_sparks(pos: Vector3, origin_col: Color, merge_scale: float) -> void:
	if not _soul_pool.is_empty():
		var cp: CPUParticles3D = _soul_pool.pop_back()
		cp.amount = maxi(8, int(round(18.0 * _quality_mult() * clampf(merge_scale / 1.25, 0.6, 1.6))))
		cp.color = Color("#FEF08A").lerp(origin_col.lightened(0.32), 0.22)
		cp.position = pos + Vector3(0.0, 1.35, 0.0)
		cp.restart()
		cp.emitting = true
		get_tree().create_timer(0.62).timeout.connect(func() -> void:
			if is_instance_valid(cp):
				cp.emitting = false
				_soul_pool.append(cp)
		)


func star_up_vfx(pos: Vector3, new_star: int = 2, is_real_merge: bool = true, hero_id: String = "") -> void:
	var merge_scale: float = 1.25
	if GameData != null:
		var j_var: Variant = GameData.presentation().get("juice", {})
		if j_var is Dictionary:
			merge_scale = clampf(float((j_var as Dictionary).get("mergeAscensionIntensity", 1.25)), 0.0, 3.0)
	var origin_col: Color = _merge_origin_color(hero_id, new_star)
	if merge_scale > 0.01:
		var rad_scale: float = lerpf(0.76, 1.24, clampf(merge_scale / 2.5, 0.0, 1.0))
		var int_norm: float = merge_scale / 1.25
		if new_star >= 3:
			charge_ring(pos, origin_col.lerp(Color("#FDE047"), 0.35), 2.8 * rad_scale, 0.28)
			if is_real_merge:
				spawn_pillar(pos, Color("#FEF08A"), 0.86 * rad_scale, 1.75, 0.74, merge_scale)
				spawn_pillar(pos, origin_col, 1.48 * rad_scale, 1.48, 0.68, merge_scale * 0.95)
				spawn_dome(pos, origin_col.lerp(Color("#FACC15"), 0.25), 1.95 * rad_scale, 0.48, merge_scale)
				spawn_ring(pos, origin_col, 2.55 * rad_scale, 0.58)
				spawn_ring(pos, Color("#FEF08A"), 1.68 * rad_scale, 0.42)
				_trigger_burst(pos + Vector3(0.0, 1.15, 0.0), Color("#FDE047"), maxi(10, int(round(30.0 * clampf(int_norm, 0.5, 1.5)))))
				_spawn_ascending_crown_sparks(pos, origin_col, merge_scale)
			else:
				spawn_pillar(pos, origin_col, 1.35 * rad_scale, 1.65, 0.72, merge_scale)
				spawn_ring(pos, origin_col, 2.45 * rad_scale, 0.58)
				spawn_ring(pos, Color("#FEF08A"), 1.65 * rad_scale, 0.42)
				_trigger_burst(pos + Vector3(0.0, 1.1, 0.0), Color("#FDE047"), 28)
		else:
			charge_ring(pos, origin_col, 2.05 * rad_scale, 0.22)
			spawn_pillar(pos, origin_col.lerp(Color("#E2E8F0"), 0.24), 1.08 * rad_scale, 1.22, 0.45, merge_scale * 0.92)
			spawn_ring(pos, origin_col, 1.92 * rad_scale, 0.46)
			_trigger_burst(pos + Vector3(0.0, 0.92, 0.0), origin_col.lightened(0.28), maxi(8, int(round(18.0 * clampf(int_norm, 0.5, 1.4)))))
	if is_real_merge:
		skill_callout(pos, "2★ THĂNG CẤP" if new_star == 2 else "3★ THÁNH HOÁ", 0, 3.65)


func synergy_tier_pulse(unit_positions: Array, color: Color) -> void:
	if unit_positions.is_empty():
		return
	var pts: Array[Vector3] = []
	for p_var: Variant in unit_positions:
		var p: Vector3 = p_var as Vector3
		pts.append(p)
		spawn_ring(p, color, 1.55, 0.36)
		spawn_pillar(p, color, 0.52, 0.72, 0.34, 0.55)
	var pair_cap: int = mini(6, pts.size() - 1)
	for i: int in range(pair_cap):
		spawn_beam(pts[i], pts[i + 1], color, 0.65, 0.32)


func death_soul_burst(pos: Vector3, victim_side: int, hero_id: String = "") -> void:
	var soul_col: Color = Color("#60A5FA") if victim_side == 0 else Color("#FB7185")
	var wisp_col: Color = soul_col.lightened(0.32)
	var pillar_col: Color = soul_col.lightened(0.18)
	if hero_id != "":
		var pal: Dictionary = hero_palette(hero_id)
		var acc: Color = pal.get("accent", wisp_col) as Color
		wisp_col = soul_col.lerp(acc, 0.42).lightened(0.14)
		pillar_col = soul_col.lerp(acc, 0.28)
	spawn_pillar(pos, pillar_col, 0.72, 1.05, 0.45)
	spawn_ring(pos, soul_col, 1.45, 0.40)
	if not _soul_pool.is_empty():
		var sp: CPUParticles3D = _soul_pool.pop_back()
		sp.amount = maxi(6, int(round(14.0 * _quality_mult())))
		sp.color = wisp_col
		sp.position = pos + Vector3(0.0, 0.55, 0.0)
		sp.restart()
		sp.emitting = true
		get_tree().create_timer(0.62).timeout.connect(func() -> void:
			if is_instance_valid(sp):
				sp.emitting = false
				_soul_pool.append(sp)
		)
	else:
		_trigger_burst(pos + Vector3(0.0, 0.75, 0.0), wisp_col, 16)


func tower_collapse_debris(pos: Vector3, chip_count: int = 9) -> void:
	var c_scale: float = clampf(float(_juice_cfg().get("collapseVfxScale", 1.0)), 0.4, 2.5)
	deploy_dust(pos, Color("#94A3B8"))
	var count: int = clampi(int(round(float(chip_count) * _quality_mult() * clampf(c_scale, 0.65, 1.85))), 2, 18)
	for i: int in range(count):
		if _debris_pool.is_empty():
			break
		var chunk: MeshInstance3D = _debris_pool.pop_back()
		var sz_m: float = randf_range(0.75, 1.25) * clampf(c_scale, 0.65, 1.75)
		var start_p: Vector3 = pos + Vector3(randf_range(-0.55, 0.55), randf_range(0.9, 2.2), randf_range(-0.55, 0.55))
		chunk.position = start_p
		chunk.rotation = Vector3.ZERO
		chunk.scale = Vector3(sz_m, sz_m * randf_range(0.7, 1.15), sz_m * randf_range(0.75, 1.2))
		chunk.visible = true
		var ang: float = float(i) * TAU / float(count) + randf_range(-0.25, 0.25)
		var dist: float = randf_range(1.1, 2.55) * clampf(c_scale, 0.75, 1.65)
		var end_p: Vector3 = Vector3(pos.x + cos(ang) * dist, 0.14, pos.z + sin(ang) * dist)
		var arc_h: float = randf_range(1.1, 2.4) * clampf(c_scale, 0.75, 1.5)
		var dur: float = randf_range(0.50, 0.78)
		var rot_target: Vector3 = Vector3(randf_range(-8.0, 8.0), randf_range(-8.0, 8.0), randf_range(-8.0, 8.0))
		var tw: Tween = _track_tween(create_tween().set_parallel(true))
		tw.tween_property(chunk, "position:x", end_p.x, dur).set_ease(Tween.EASE_OUT)
		tw.tween_property(chunk, "position:z", end_p.z, dur).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(u: float) -> void:
			if is_instance_valid(chunk):
				chunk.position.y = lerpf(start_p.y, end_p.y, u) + 4.0 * arc_h * u * (1.0 - u)
		, 0.0, 1.0, dur)
		tw.tween_property(chunk, "rotation", rot_target, dur)
		tw.chain().tween_interval(0.72)
		tw.chain().tween_property(chunk, "scale", Vector3.ZERO, 0.24).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(func() -> void:
			if is_instance_valid(chunk):
				chunk.visible = false
				chunk.scale = Vector3.ONE
				if not _debris_pool.has(chunk):
					_debris_pool.append(chunk)
		)


func star_burst(pos: Vector3, dur_mult: float = 1.0) -> void:
	spawn_pillar(pos, Color("#FDE047"), 1.15, 1.25, 0.58 * dur_mult)
	spawn_ring(pos, Color("#FACC15"), 2.0, 0.52 * dur_mult)
	_trigger_burst(pos + Vector3(0.0, 1.0, 0.0), Color("#FEF08A"), 26)


func boss_intro_vfx(boss_hero: String, pos: Vector3) -> void:
	var pal: Dictionary = hero_palette(boss_hero)
	var col: Color = pal.get("primary", Color("#EF4444")) as Color
	var acc: Color = pal.get("accent", Color("#FACC15")) as Color
	var dm: float = 2.0 if (QA != null and QA.active) else 1.0
	spawn_pillar(pos, col, 1.4, 1.75, 0.72 * dm)
	spawn_ring(pos, Color("#EF4444"), 3.0, 0.62 * dm)
	spawn_ring(pos, acc, 2.1, 0.48 * dm)
	_trigger_burst(pos + Vector3(0.0, 1.1, 0.0), acc, 28)


func boss_signature_vfx(boss_hero: String, pos: Vector3, kind: String, lane_z: float) -> void:
	var dm: float = 2.4 if (QA != null and QA.active) else 1.0
	var p: Vector3 = Vector3(pos.x, 0.0, lane_z)
	match boss_hero:
		"lyra":
			# Arrow rain of thin glowing emerald-gold beams falling onto target lane
			for i: int in range(-2, 3):
				var off: Vector3 = Vector3(float(i) * 0.62, 0.0, (float((i + 2) % 3) - 1.0) * 0.45)
				var top_p: Vector3 = p + off + Vector3(-0.85, 6.2, 0.0)
				var b_col: Color = Color("#4ADE80") if (i % 2 == 0) else Color("#FDE047")
				spawn_beam(top_p, p + off, b_col, 0.42, 0.46 * dm)
			spawn_ring(p, Color("#4ADE80"), 2.5, 0.56 * dm)
			_trigger_burst(p + Vector3(0.0, 0.8, 0.0), Color("#86EFAC"), 22)
		"bjorn":
			# Frost ring of cyan/ice spikes + cold shock ring
			_spawn_crystal_spikes(p, Color("#38BDF8"), 7, 0.52 * dm)
			spawn_ring(p, Color("#BAE6FD"), 2.8, 0.58 * dm)
			spawn_ground_scorch(p, 2.35, 2, Color("#38BDF8"), 3.6, 1.2)
			_trigger_burst(p + Vector3(0.0, 0.9, 0.0), Color("#7DD3FC"), 24)
		"faelynn":
			# Swirling green-pink spore/pollen burst + soft emerald/magenta dome
			spawn_dome(p, Color("#E879F9"), 2.25, 0.64 * dm)
			spawn_ring(p, Color("#4ADE80"), 2.75, 0.60 * dm)
			_trigger_burst(p + Vector3(0.0, 1.0, 0.0), Color("#F0ABFC"), 28)
			_trigger_burst(p + Vector3(0.3, 0.8, -0.3), Color("#4ADE80"), 20)
		"kael":
			# Tall frost blizzard column inside a pale-blue dome
			spawn_pillar(p, Color("#BAE6FD"), 1.35, 1.75, 0.68 * dm)
			spawn_dome(p, Color("#38BDF8"), 2.45, 0.70 * dm)
			spawn_ring(p, Color("#7DD3FC"), 2.7, 0.58 * dm)
			spawn_ground_scorch(p, 2.35, 2, Color("#7DD3FC"), 3.6, 1.2)
		"brann":
			# Ring of jagged earth-brown & vine-green root spikes + earth rings
			_spawn_crystal_spikes(p, Color("#84CC16"), 7, 0.56 * dm)
			_spawn_crystal_spikes(p + Vector3(0.45, 0.0, 0.35), Color("#92400E"), 5, 0.56 * dm)
			spawn_ring(p, Color("#A16207"), 2.95, 0.62 * dm)
			spawn_ring(p, Color("#4ADE80"), 2.05, 0.52 * dm)
			spawn_ground_scorch(p, 2.45, 4, Color("#84CC16"), 3.6, 1.2)
			_trigger_burst(p + Vector3(0.0, 0.8, 0.0), Color("#86EFAC"), 24)
		"nyx":
			# Dark violet smoke clouds + rapid magenta/purple shadow-clone flash beams
			_trigger_burst(p + Vector3(0.0, 0.9, 0.0), Color("#7E22CE"), 26)
			spawn_beam(p + Vector3(-1.8, 0.3, -0.7), p + Vector3(1.8, 0.3, 0.7), Color("#E879F9"), 0.85, 0.42 * dm)
			spawn_beam(p + Vector3(-1.8, 0.3, 0.7), p + Vector3(1.8, 0.3, -0.7), Color("#9333EA"), 0.85, 0.42 * dm)
			spawn_ring(p, Color("#C084FC"), 2.45, 0.55 * dm)
		"orin":
			# 3 jagged electric sky-lightning beams + cyan shock ring
			for li: int in range(-1, 2):
				var l_off: Vector3 = Vector3(float(li) * 0.95, 0.0, float(li) * 0.38)
				spawn_beam(p + l_off + Vector3(0.25, 8.5, 0.0), p + l_off, Color("#60A5FA"), 1.15, 0.42 * dm)
				spawn_beam(p + l_off + Vector3(-0.15, 6.2, 0.2), p + l_off, Color("#FEF08A"), 0.65, 0.38 * dm)
			spawn_ring(p, Color("#38BDF8"), 2.85, 0.58 * dm)
			spawn_ground_scorch(p, 2.40, 1, Color("#38BDF8"), 3.6, 1.2)
		"seren":
			# Radiant holy golden pillar + crimson/gold sword rune ring
			spawn_pillar(p, Color("#FDE047"), 1.35, 1.65, 0.65 * dm)
			_spawn_sky_sword(p, Color("#FACC15"), 0.45 * dm)
			spawn_ring(p, Color("#EF4444"), 2.75, 0.58 * dm)
			spawn_ring(p, Color("#FACC15"), 1.95, 0.48 * dm)
			spawn_ground_scorch(p, 2.35, 0, Color("#FACC15"), 3.6, 1.2)
		"zhar":
			# Dark void vortex rings shrinking inward with deep indigo/crimson core burst
			charge_ring(p, Color("#6D28D9"), 3.05, 0.44 * dm)
			charge_ring(p, Color("#DC2626"), 2.15, 0.36 * dm)
			spawn_dome(p, Color("#7C3AED"), 1.85, 0.56 * dm)
			spawn_ground_scorch(p, 2.35, 3, Color("#7C3AED"), 3.6, 1.2)
			_trigger_burst(p + Vector3(0.0, 0.9, 0.0), Color("#EF4444"), 26)
		"vesper":
			# Cosmic nebula star burst in vivid magenta & electric cyan
			star_burst(p, dm)
			spawn_ring(p, Color("#E879F9"), 3.15, 0.65 * dm)
			spawn_ring(p, Color("#22D3EE"), 2.25, 0.55 * dm)
			spawn_ground_scorch(p, 2.45, 3, Color("#E879F9"), 3.6, 1.2)
			spawn_pillar(p + Vector3(-0.75, 0.0, 0.35), Color("#E879F9"), 0.85, 1.45, 0.65 * dm)
			spawn_pillar(p + Vector3(0.75, 0.0, -0.35), Color("#22D3EE"), 0.85, 1.45, 0.65 * dm)
		_:
			var fallback_col: Color = origin_color_for_hero(boss_hero, Color("#EF4444"))
			spawn_pillar(p, fallback_col, 1.25, 1.5, 0.60 * dm)
			spawn_ring(p, fallback_col, 2.5, 0.55 * dm)
	if kind == "enrage" or kind == "shockwave":
		spawn_ring(p, Color("#FACC15"), 3.25, 0.58 * dm)


func big_burst(pos: Vector3) -> void:
	spawn_pillar(pos, Color("#FB923C"), 1.4, 1.3, 0.55)
	spawn_ring(pos, Color("#EF4444"), 2.5, 0.55)
	spawn_ground_scorch(pos, 2.15, 0, Color("#FB923C"), 4.0, 1.4)
	_trigger_burst(pos + Vector3(0.0, 1.4, 0.0), Color("#FDBA74"), 32)


func pulse_wave(lane_z: float, side: int) -> void:
	# Upgraded 3D Core Resonance Wave: traveling shockfront ring + ley-line pillar sweeping Core -> Core over 0.48s (0 OmniLight3Ds!)
	var is_ally: bool = (side == 0)
	var start_x: float = -12.0 if is_ally else 12.0
	var end_x: float = 12.0 if is_ally else -12.0
	var dir_x: float = 1.0 if is_ally else -1.0
	var pri_col: Color = Color("#10B981") if is_ally else Color("#EF4444")
	var acc_col: Color = Color("#38BDF8") if is_ally else Color("#FACC15")
	var core_col: Color = Color("#A7F3D0") if is_ally else Color("#FED7AA")
	var flash_m: float = _flash_scale()

	if AudioBus != null:
		AudioBus.play_archetype_sfx("pulse_wave", 0.03, -2.5)
		AudioBus.duck_bgm(-5.5, 0.55)

	skill_callout(Vector3(start_x * 0.45, 0.0, lane_z), "⚡ CỘNG HƯỞNG LÕI", side, 3.85, true, "pulse_wave", acc_col)
	spawn_beam(Vector3(start_x, 0.0, lane_z), Vector3(end_x, 0.0, lane_z), pri_col, 1.45, 0.52)
	spawn_ring(Vector3(start_x, 0.0, lane_z), acc_col, 2.35, 0.46)

	var wave_root: Node3D = Node3D.new()
	wave_root.name = "CoreResonanceWave3D"
	wave_root.position = Vector3(start_x, 0.0, lane_z)
	add_child(wave_root)
	_register_transient_spell_fx(wave_root)

	# 1. Upright high-energy shockfront Torus Ring cutting down the lane
	var ring_mat: StandardMaterial3D = StandardMaterial3D.new()
	ring_mat.albedo_color = core_col
	ring_mat.emission_enabled = true
	ring_mat.emission = acc_col
	ring_mat.emission_energy_multiplier = 2.6 * flash_m
	ring_mat.roughness = 0.16

	var shock_ring: MeshInstance3D = MeshInstance3D.new()
	var s_tm: TorusMesh = TorusMesh.new()
	s_tm.inner_radius = 1.12
	s_tm.outer_radius = 1.40
	s_tm.rings = 24
	s_tm.ring_segments = 8
	shock_ring.mesh = s_tm
	shock_ring.position = Vector3(0.0, 1.38, 0.0)
	shock_ring.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	shock_ring.scale = Vector3(1.0, 0.36, 1.08)
	shock_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shock_ring.material_override = ring_mat
	wave_root.add_child(shock_ring)

	# 2. Sweeping Ley-Line Pillar riding the shockfront
	var pil_mi: MeshInstance3D = MeshInstance3D.new()
	var pil_cm: CylinderMesh = CylinderMesh.new()
	pil_cm.radial_segments = 16
	pil_cm.top_radius = 0.52
	pil_cm.bottom_radius = 0.88
	pil_cm.height = 3.8
	pil_cm.cap_top = false
	pil_cm.cap_bottom = false
	pil_mi.mesh = pil_cm
	pil_mi.position = Vector3(0.0, 1.85, 0.0)
	pil_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pil_sm: ShaderMaterial = null
	if _sh_pillar != null:
		pil_sm = ShaderMaterial.new()
		pil_sm.shader = _sh_pillar
		pil_sm.set_shader_parameter("pillar_color", acc_col)
		pil_sm.set_shader_parameter("intensity", 1.35 * flash_m)
		pil_sm.set_shader_parameter("fade", 1.0)
		pil_mi.material_override = pil_sm
	else:
		pil_mi.material_override = ring_mat
	wave_root.add_child(pil_mi)

	# 3. Sweeping Ground Rune Disc + Forward V-Chevron Wavefront Fins
	var ground_disc: MeshInstance3D = MeshInstance3D.new()
	var gd_pm: PlaneMesh = PlaneMesh.new()
	gd_pm.size = Vector2(3.2, 3.2)
	ground_disc.mesh = gd_pm
	ground_disc.position = Vector3(0.0, 0.06, 0.0)
	ground_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gd_sm: ShaderMaterial = null
	if _sh_rune != null:
		gd_sm = ShaderMaterial.new()
		gd_sm.shader = _sh_rune
		gd_sm.set_shader_parameter("rune_color", pri_col)
		gd_sm.set_shader_parameter("progress", 0.42)
		gd_sm.set_shader_parameter("intensity", 1.42 * flash_m)
		ground_disc.material_override = gd_sm
	else:
		ground_disc.material_override = ring_mat
	wave_root.add_child(ground_disc)

	var fin_bm: BoxMesh = BoxMesh.new()
	fin_bm.size = Vector3(1.15, 0.24, 0.14)
	var fin_mat: StandardMaterial3D = StandardMaterial3D.new()
	fin_mat.albedo_color = pri_col.lightened(0.22)
	fin_mat.emission_enabled = true
	fin_mat.emission = pri_col
	fin_mat.emission_energy_multiplier = 2.1 * flash_m
	for fsgn: float in [-1.0, 1.0]:
		var fin: MeshInstance3D = MeshInstance3D.new()
		fin.mesh = fin_bm
		fin.position = Vector3(-dir_x * 0.42, 0.92, fsgn * 0.92)
		fin.rotation_degrees = Vector3(0.0, dir_x * fsgn * 32.0, 0.0)
		fin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fin.material_override = fin_mat
		wave_root.add_child(fin)

	var sweep_dur: float = 0.48
	var next_mark: Array[int] = [0]
	var mark_xs: Array[float] = [
		start_x + dir_x * 4.5,
		start_x + dir_x * 10.5,
		start_x + dir_x * 16.5,
		start_x + dir_x * 22.0,
	]
	var tw: Tween = wave_root.create_tween().set_parallel(true)
	tw.tween_method(func(u: float) -> void:
		if not is_instance_valid(wave_root):
			return
		var cx: float = lerpf(start_x, end_x, u)
		wave_root.position.x = cx
		var pulse_s: float = 0.92 + 0.22 * sin(u * PI)
		shock_ring.scale = Vector3(pulse_s, 0.36, pulse_s * 1.12)
		if gd_sm != null:
			gd_sm.set_shader_parameter("progress", fmod(0.25 + u * 1.6, 0.92))
		var m_idx: int = next_mark[0]
		if m_idx < mark_xs.size():
			var mx: float = mark_xs[m_idx]
			if (dir_x > 0.0 and cx >= mx) or (dir_x < 0.0 and cx <= mx):
				next_mark[0] = m_idx + 1
				var mp: Vector3 = Vector3(mx, 0.0, lane_z)
				spawn_ring(mp, pri_col if m_idx % 2 == 0 else acc_col, 1.9, 0.42)
				_trigger_burst(mp + Vector3(0.0, 0.72, 0.0), core_col, 14)
	, 0.0, 1.0, sweep_dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if pil_sm != null:
		tw.tween_method(func(f: float) -> void:
			pil_sm.set_shader_parameter("fade", f)
		, 1.0, 0.0, 0.16).set_delay(sweep_dur - 0.12)
	tw.chain().tween_callback(func() -> void:
		spawn_ring(Vector3(end_x, 0.0, lane_z), acc_col, 2.55, 0.48)
		_trigger_burst(Vector3(end_x, 1.0, lane_z), core_col, 20)
		_cleanup_transient_spell_fx(wave_root)
	)


func _trigger_burst(pos: Vector3, col: Color, base_amount: int) -> void:
	if _burst_pool.is_empty():
		return
	var cp: CPUParticles3D = _burst_pool.pop_back()
	cp.amount = maxi(6, int(round(float(base_amount) * _quality_mult())))
	cp.color = col
	cp.position = pos
	cp.restart()
	cp.emitting = true
	get_tree().create_timer(0.65).timeout.connect(func() -> void:
		if is_instance_valid(cp):
			cp.emitting = false
			_burst_pool.append(cp)
	)


static func _default_spell_color(spell_id: String) -> Color:
	match spell_id:
		"fire":
			return Color("#F97316")
		"lightning":
			return Color("#FEF08A")
		"ice":
			return Color("#38BDF8")
		"wind":
			return Color("#34D399")
		"heal":
			return Color("#4ADE80")
		"shield":
			return Color("#FACC15")
		"weaken":
			return Color("#A855F7")
		"haste":
			return Color("#38BDF8")
		_:
			return Color("#38BDF8")


func _register_transient_spell_fx(n: Node3D) -> void:
	_transient_spell_fx.append(n)


func _cleanup_transient_spell_fx(n: Node3D) -> void:
	_transient_spell_fx.erase(n)
	if is_instance_valid(n):
		n.queue_free()


func spell_launch_arc(
	from_pos: Vector3,
	to_pos: Vector3,
	spell_id: String,
	duration: float = 0.35,
	color: Color = Color(-1.0, 0.0, 0.0, 0.0),
	arc_apex: float = -1.0,
) -> void:
	var svfx: Dictionary = _spell_vfx_cfg(spell_id)
	if not bool(svfx.get("launchArc", spell_id != "fire")):
		return
	var col: Color = color if color.r >= 0.0 else _default_spell_color(spell_id)
	var use_dur: float = clampf(duration, 0.18, 0.75)
	var apex: float = arc_apex if arc_apex > 0.0 else float(svfx.get("arcApex", 2.65))
	var sv_scale: float = clampf(float(svfx.get("scale", 1.0)), 0.5, 2.2)
	var flash_m: float = _flash_scale()

	spawn_ring(from_pos, col, 0.95 * sv_scale, 0.28)

	var bolt: Node3D = Node3D.new()
	bolt.name = "SpellLaunchArc"
	bolt.position = from_pos
	bolt.scale = Vector3.ONE * sv_scale
	add_child(bolt)
	_register_transient_spell_fx(bolt)

	var orb: MeshInstance3D = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.24
	sm.height = 0.48
	orb.mesh = sm
	var omat: StandardMaterial3D = StandardMaterial3D.new()
	omat.albedo_color = col.lerp(Color.WHITE, 0.32)
	omat.emission_enabled = true
	omat.emission = col
	omat.emission_energy_multiplier = 2.4 * flash_m
	orb.material_override = omat
	bolt.add_child(orb)

	var halo: MeshInstance3D = MeshInstance3D.new()
	var hsm: SphereMesh = SphereMesh.new()
	hsm.radius = 0.40
	hsm.height = 0.80
	halo.mesh = hsm
	var hmat: StandardMaterial3D = StandardMaterial3D.new()
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.albedo_color = Color(col.r, col.g, col.b, 0.40 * flash_m)
	halo.material_override = hmat
	bolt.add_child(halo)

	var tail_mi: MeshInstance3D = MeshInstance3D.new()
	var tcm: CylinderMesh = CylinderMesh.new()
	tcm.top_radius = 0.03
	tcm.bottom_radius = 0.19
	tcm.height = 1.15
	tail_mi.mesh = tcm
	tail_mi.rotation_degrees.z = 90.0
	tail_mi.position = Vector3(-0.45 if to_pos.x >= from_pos.x else 0.45, 0.0, 0.0)
	tail_mi.material_override = _make_beam_mat(col, 2.4 * flash_m)
	bolt.add_child(tail_mi)

	var trail_p: CPUParticles3D = _make_burst_particles(14, 0.22, 1.8, 0.14)
	trail_p.one_shot = false
	trail_p.color = col
	trail_p.gravity = Vector3(0.0, -0.8, 0.0)
	bolt.add_child(trail_p)
	trail_p.emitting = true

	var tw: Tween = bolt.create_tween()
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(bolt):
			return
		var p: Vector3 = from_pos.lerp(to_pos, t)
		p.y += sin(t * PI) * apex
		var prev_p: Vector3 = bolt.position
		bolt.position = p
		var delta_v: Vector3 = p - prev_p
		if delta_v.length_squared() > 1e-5:
			var dx: float = delta_v.x
			var dy: float = delta_v.y
			bolt.rotation.z = atan2(dy, absf(dx) + 0.001) * (1.0 if dx >= 0.0 else -1.0)
	, 0.0, 1.0, use_dur)
	tw.tween_callback(func() -> void:
		if is_instance_valid(trail_p):
			trail_p.emitting = false
		_cleanup_transient_spell_fx(bolt)
	)


func spell_telegraph(
	zone_id: int,
	pos: Vector3,
	radius: float,
	color: Color,
	warn_time: float,
	spell_id: String = "",
	side: int = 0,
) -> void:
	if _spell_zones.has(zone_id):
		return
	var svfx: Dictionary = _spell_vfx_cfg(spell_id)
	var sv_scale: float = clampf(float(svfx.get("scale", 1.0)), 0.5, 2.2)
	var eff_rad: float = radius * sv_scale
	var dir_x: float = 1.0 if side == 0 else -1.0

	var holder: Node3D = Node3D.new()
	holder.position = Vector3(pos.x, 0.05, pos.z)
	add_child(holder)

	var use_warn: float = maxf(0.18, warn_time)

	var rune_mi: MeshInstance3D = MeshInstance3D.new()
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(eff_rad * 2.0, eff_rad * 2.0)
	rune_mi.mesh = pm
	if _sh_rune != null and spell_id != "weaken":
		var rmat: ShaderMaterial = ShaderMaterial.new()
		rmat.shader = _sh_rune
		rmat.set_shader_parameter("rune_color", color)
		rmat.set_shader_parameter("progress", 0.15)
		rmat.set_shader_parameter("intensity", (1.25 if spell_id in ["shield", "heal", "ice"] else 1.75) * _flash_scale())
		rune_mi.material_override = rmat
		var rtw: Tween = holder.create_tween()
		rtw.tween_method(func(v: float) -> void:
			rmat.set_shader_parameter("progress", v)
		, 0.15, 0.85, use_warn)
		holder.add_child(rune_mi)
	else:
		rune_mi.visible = false
		holder.add_child(rune_mi)

	# Bespoke per-spell telegraph container
	var reticle: Node3D = Node3D.new()
	reticle.name = "TelegraphReticle"
	holder.add_child(reticle)

	var ring_mi: MeshInstance3D = MeshInstance3D.new()
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = eff_rad * 0.88
	tm.outer_radius = eff_rad * 0.98
	tm.rings = 24
	tm.ring_segments = 6
	ring_mi.mesh = tm
	ring_mi.scale = Vector3(0.28, 0.15, 0.28)
	var ring_mat: StandardMaterial3D = StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.albedo_color = Color(color.r, color.g, color.b, 0.84)
	ring_mi.material_override = ring_mat
	reticle.add_child(ring_mi)
	reticle.create_tween().tween_property(ring_mi, "scale", Vector3(1.0, 0.15, 1.0), use_warn).set_ease(Tween.EASE_OUT)

	var meteor_node: Node3D = null
	var storm_node: Node3D = null

	match spell_id:
		"wind":
			# Spinning emerald dust ring + 6 inward wind suction lines
			var spin_piv: Node3D = Node3D.new()
			reticle.add_child(spin_piv)
			var s_mat: StandardMaterial3D = StandardMaterial3D.new()
			s_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			s_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			s_mat.albedo_color = Color(0.20, 0.83, 0.60, 0.82)
			var line_bm: BoxMesh = BoxMesh.new()
			line_bm.size = Vector3(eff_rad * 0.55, 0.03, 0.09)
			for wi: int in range(6):
				var wang: float = float(wi) * TAU / 6.0
				var streak: MeshInstance3D = MeshInstance3D.new()
				streak.mesh = line_bm
				streak.position = Vector3(cos(wang) * eff_rad * 0.85, 0.03, sin(wang) * eff_rad * 0.85)
				streak.rotation.y = -wang + 0.32
				streak.material_override = s_mat
				spin_piv.add_child(streak)
				var stw: Tween = spin_piv.create_tween()
				stw.tween_property(streak, "position", Vector3(cos(wang) * 0.22, 0.06, sin(wang) * 0.22), use_warn).set_ease(Tween.EASE_IN)
			reticle.create_tween().tween_property(spin_piv, "rotation:y", TAU * 0.85, use_warn)

		"fire":
			# Darkening thermal bullseye decal on stone + Sky-falling Jagged 3D Flaming Meteor Boulder (y=11.0 -> 0.4)
			var bull_mi: MeshInstance3D = MeshInstance3D.new()
			var bpm: CylinderMesh = CylinderMesh.new()
			bpm.top_radius = eff_rad * 0.90
			bpm.bottom_radius = eff_rad * 0.94
			bpm.height = 0.02
			bull_mi.mesh = bpm
			bull_mi.position = Vector3(0.0, -0.025, 0.0)
			var bmat: StandardMaterial3D = StandardMaterial3D.new()
			bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			bmat.albedo_color = Color(0.09, 0.04, 0.03, 0.22)
			bull_mi.material_override = bmat
			reticle.add_child(bull_mi)
			reticle.create_tween().tween_property(bmat, "albedo_color:a", 0.80, use_warn)

			meteor_node = _build_flaming_meteor_boulder(sv_scale)
			meteor_node.name = "FireMeteor"
			meteor_node.position = Vector3(-dir_x * 5.4, 11.0, 0.0)
			holder.add_child(meteor_node)
			var mtw: Tween = meteor_node.create_tween().set_parallel(true)
			mtw.tween_property(meteor_node, "position", Vector3(0.0, 0.40, 0.0), use_warn).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			mtw.tween_property(meteor_node, "rotation", Vector3(3.4, 2.2, -4.2 * dir_x), use_warn)

		"lightning":
			# Dark anvil thunderhead at y=4.8m with electric-violet rim + ground electric static arcs
			storm_node = _build_anvil_thunderhead(4.8)
			holder.add_child(storm_node)
			storm_node.create_tween().tween_property(storm_node, "scale", Vector3.ONE * sv_scale, use_warn * 0.65).set_ease(Tween.EASE_OUT)

			var static_mat: StandardMaterial3D = StandardMaterial3D.new()
			static_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			static_mat.albedo_color = Color("#FEF08A")
			var arc_bm: BoxMesh = BoxMesh.new()
			arc_bm.size = Vector3(0.55, 0.035, 0.055)
			for si: int in range(6):
				var sang: float = float(si) * TAU / 6.0
				var g_arc: MeshInstance3D = MeshInstance3D.new()
				g_arc.mesh = arc_bm
				g_arc.position = Vector3(cos(sang) * eff_rad * 0.52, 0.03, sin(sang) * eff_rad * 0.52)
				g_arc.rotation.y = -sang + (0.45 if si % 2 == 0 else -0.45)
				g_arc.material_override = static_mat
				reticle.add_child(g_arc)
				var gtw: Tween = reticle.create_tween().set_loops(4)
				gtw.tween_property(g_arc, "scale", Vector3(1.35, 1.0, 1.4), 0.06)
				gtw.tween_property(g_arc, "scale", Vector3(0.35, 1.0, 0.4), 0.06)

		"ice":
			# Expanding hexagonal hoarfrost rime sheet
			var hex_sheet: MeshInstance3D = MeshInstance3D.new()
			var hcm: CylinderMesh = CylinderMesh.new()
			hcm.radial_segments = 6
			hcm.top_radius = eff_rad * 0.94
			hcm.bottom_radius = eff_rad * 0.96
			hcm.height = 0.022
			hex_sheet.mesh = hcm
			hex_sheet.scale = Vector3(0.22, 1.0, 0.22)
			var hmat: StandardMaterial3D = StandardMaterial3D.new()
			hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			hmat.albedo_color = Color(0.02, 0.42, 0.68, 0.46)
			hex_sheet.material_override = hmat
			reticle.add_child(hex_sheet)
			reticle.create_tween().tween_property(hex_sheet, "scale", Vector3.ONE, use_warn).set_ease(Tween.EASE_OUT)

		"heal":
			# Golden-emerald sanctuary rosette on ground
			var ros_mat: StandardMaterial3D = StandardMaterial3D.new()
			ros_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			ros_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			ros_mat.albedo_color = Color(0.98, 0.85, 0.28, 0.76)
			var petal_bm: BoxMesh = BoxMesh.new()
			petal_bm.size = Vector3(eff_rad * 1.45, 0.025, 0.18)
			for ri: int in range(2):
				var arm: MeshInstance3D = MeshInstance3D.new()
				arm.mesh = petal_bm
				arm.rotation.y = float(ri) * PI * 0.5
				arm.material_override = ros_mat
				reticle.add_child(arm)

		"shield":
			# Interlocking golden honeycomb tiles on ground
			var tile_mat: StandardMaterial3D = StandardMaterial3D.new()
			tile_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			tile_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			tile_mat.albedo_color = Color(0.96, 0.74, 0.10, 0.54)
			var tile_cm: CylinderMesh = CylinderMesh.new()
			tile_cm.radial_segments = 6
			tile_cm.top_radius = eff_rad * 0.28
			tile_cm.bottom_radius = eff_rad * 0.28
			tile_cm.height = 0.024
			for ti: int in range(7):
				var tile: MeshInstance3D = MeshInstance3D.new()
				tile.mesh = tile_cm
				if ti > 0:
					var tang: float = float(ti - 1) * TAU / 6.0
					tile.position = Vector3(cos(tang) * eff_rad * 0.52, 0.01, sin(tang) * eff_rad * 0.52)
				tile.scale = Vector3(0.15, 1.0, 0.15)
				tile.material_override = tile_mat
				reticle.add_child(tile)
				reticle.create_tween().tween_property(tile, "scale", Vector3.ONE, use_warn * 0.85).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

		"weaken":
			# Dark Subtractive Abyssal Miasma Pool (#1B0530 alpha 0.76 darkening the stone)
			var miasma: MeshInstance3D = MeshInstance3D.new()
			var mcm: CylinderMesh = CylinderMesh.new()
			mcm.radial_segments = 24
			mcm.top_radius = eff_rad * 0.94
			mcm.bottom_radius = eff_rad * 0.98
			mcm.height = 0.024
			miasma.mesh = mcm
			miasma.position = Vector3(0.0, -0.02, 0.0)
			miasma.scale = Vector3(0.32, 1.0, 0.32)
			var mmat: StandardMaterial3D = StandardMaterial3D.new()
			mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mmat.albedo_color = Color(0.106, 0.020, 0.188, 0.76) # #1B0530
			miasma.material_override = mmat
			reticle.add_child(miasma)
			reticle.create_tween().tween_property(miasma, "scale", Vector3.ONE, use_warn).set_ease(Tween.EASE_OUT)

		"haste":
			# Luminous tailwind runway unfurling along the lane
			var runway: MeshInstance3D = MeshInstance3D.new()
			var rw_pm: PlaneMesh = PlaneMesh.new()
			rw_pm.size = Vector2(eff_rad * 2.1, 2.45)
			runway.mesh = rw_pm
			runway.scale = Vector3(0.15, 1.0, 1.0)
			if _sh_reticle != null:
				var rw_sm: ShaderMaterial = ShaderMaterial.new()
				rw_sm.shader = _sh_reticle
				rw_sm.set_shader_parameter("reticle_mode", 0)
				rw_sm.set_shader_parameter("reticle_color", Color(0.22, 0.74, 0.97, 0.58))
				rw_sm.set_shader_parameter("rect_size", Vector2(eff_rad * 2.1, 2.45))
				rw_sm.set_shader_parameter("dir_sign", dir_x)
				runway.material_override = rw_sm
			else:
				runway.material_override = ring_mat
			reticle.add_child(runway)
			reticle.create_tween().tween_property(runway, "scale:x", 1.0, use_warn).set_ease(Tween.EASE_OUT)

	_spell_zones[zone_id] = {
		"node": holder,
		"reticle": reticle,
		"rune_mi": rune_mi,
		"meteor": meteor_node,
		"storm_cloud": storm_node,
		"activated": false,
		"color": color,
		"radius": eff_rad,
		"spell_id": spell_id,
		"side": side,
	}


func _build_flaming_meteor_boulder(sv_scale: float) -> Node3D:
	var root: Node3D = Node3D.new()
	root.scale = Vector3.ONE * sv_scale

	# Low-poly rocky magma core sphere
	var core_mi: MeshInstance3D = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radial_segments = 8
	sm.rings = 5
	sm.radius = 0.60
	sm.height = 1.18
	core_mi.mesh = sm
	var cmat: StandardMaterial3D = StandardMaterial3D.new()
	cmat.albedo_color = Color("#7C2D12")
	cmat.emission_enabled = true
	cmat.emission = Color("#F97316")
	cmat.emission_energy_multiplier = 2.4 * _flash_scale()
	cmat.roughness = 0.78
	core_mi.material_override = cmat
	root.add_child(core_mi)

	# 5 protruding dark obsidian crags
	var crag_mat: StandardMaterial3D = StandardMaterial3D.new()
	crag_mat.albedo_color = Color("#160A08")
	crag_mat.emission_enabled = true
	crag_mat.emission = Color("#EA580C")
	crag_mat.emission_energy_multiplier = 0.45
	crag_mat.roughness = 0.90
	var crag_dirs: Array[Vector3] = [
		Vector3(0.46, 0.20, 0.14),
		Vector3(-0.42, 0.28, -0.22),
		Vector3(0.12, -0.44, 0.34),
		Vector3(-0.24, -0.32, -0.38),
		Vector3(0.28, 0.42, -0.26),
	]
	var crag_pm: PrismMesh = PrismMesh.new()
	crag_pm.size = Vector3(0.46, 0.56, 0.42)
	for ci: int in range(crag_dirs.size()):
		var dir_v: Vector3 = crag_dirs[ci].normalized()
		var crag: MeshInstance3D = MeshInstance3D.new()
		crag.mesh = crag_pm
		crag.position = dir_v * 0.46
		crag.rotation = Vector3(dir_v.z * 1.4, float(ci) * 1.25, -dir_v.x * 1.4)
		crag.material_override = crag_mat
		root.add_child(crag)

	# Torch-flame shader wake trailing behind the falling boulder
	var flame_wake: Node3D = ArenaBuilder.make_torch_flame_node(Color("#FB923C"), 1.35, _quality_mult() > 0.6, 5)
	flame_wake.position = Vector3(0.0, 0.35, 0.0)
	root.add_child(flame_wake)

	return root


func _build_anvil_thunderhead(height_y: float) -> Node3D:
	var storm_node: Node3D = Node3D.new()
	storm_node.name = "StormCloudTelegraph"
	storm_node.position = Vector3(0.0, height_y, 0.0)
	storm_node.scale = Vector3(0.35, 0.35, 0.35)

	var sc_mat: StandardMaterial3D = StandardMaterial3D.new()
	sc_mat.albedo_color = Color(0.075, 0.086, 0.15, 0.96) # #131626 dark storm-slate
	sc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sc_mat.emission_enabled = true
	sc_mat.emission = Color("#312E81")
	sc_mat.emission_energy_multiplier = 0.14
	sc_mat.roughness = 0.72
	sc_mat.metallic = 0.08
	var cloud_specs: Array[Array] = [
		[Vector3(0.0, 0.02, 0.0), 0.74, 0.64],
		[Vector3(-0.76, -0.04, 0.22), 0.58, 0.52],
		[Vector3(0.76, -0.04, -0.20), 0.58, 0.52],
		[Vector3(0.32, 0.26, 0.28), 0.62, 0.56],
		[Vector3(-0.34, 0.24, -0.26), 0.60, 0.54],
		[Vector3(0.0, 0.36, 0.0), 0.88, 0.44], # Faceted anvil crown
	]
	for spec: Array in cloud_specs:
		var cpuff: MeshInstance3D = MeshInstance3D.new()
		var csm: SphereMesh = SphereMesh.new()
		csm.radial_segments = 10
		csm.rings = 6
		csm.radius = float(spec[1])
		csm.height = float(spec[2])
		cpuff.mesh = csm
		cpuff.position = spec[0] as Vector3
		cpuff.material_override = sc_mat
		storm_node.add_child(cpuff)

	# Glowing electric-cyan/violet underbelly core where the bolt erupts downward
	var strobe_mi: MeshInstance3D = MeshInstance3D.new()
	var st_sm: SphereMesh = SphereMesh.new()
	st_sm.radial_segments = 8
	st_sm.rings = 5
	st_sm.radius = 0.38
	st_sm.height = 0.28
	strobe_mi.mesh = st_sm
	strobe_mi.position = Vector3(0.0, -0.24, 0.0)
	var st_mat: StandardMaterial3D = StandardMaterial3D.new()
	st_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	st_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	st_mat.albedo_color = Color(0.45, 0.82, 1.0, 0.86)
	strobe_mi.material_override = st_mat
	storm_node.add_child(strobe_mi)
	var ftw: Tween = storm_node.create_tween().set_loops(5)
	ftw.tween_property(st_mat, "albedo_color", Color(0.92, 0.96, 1.0, 0.94), 0.05)
	ftw.tween_property(st_mat, "albedo_color", Color(0.48, 0.36, 0.98, 0.34), 0.07)

	return storm_node


func spell_activate(zone_id: int, spell_id: String, side: int = -1) -> bool:
	if not _spell_zones.has(zone_id):
		return false
	var rec: Dictionary = _spell_zones[zone_id] as Dictionary
	if bool(rec.get("activated", false)):
		return false
	rec["activated"] = true
	var holder: Node3D = rec["node"] as Node3D
	var col: Color = rec["color"] as Color
	var rad: float = float(rec.get("radius", 2.5))
	var pos: Vector3 = Vector3(holder.position.x, 0.0, holder.position.z)
	var eff_side: int = side if side >= 0 else int(rec.get("side", 0))
	var dir_x: float = 1.0 if eff_side == 0 else -1.0
	var dm: float = 2.4 if (QA != null and QA.active) else 1.0
	var flash_m: float = _flash_scale()

	var ret: Node3D = rec.get("reticle", null) as Node3D
	if ret != null and is_instance_valid(ret):
		ret.visible = false
	var rune_n: MeshInstance3D = rec.get("rune_mi", null) as MeshInstance3D
	if rune_n != null and is_instance_valid(rune_n):
		rune_n.visible = false
	var met: Node3D = rec.get("meteor", null) as Node3D
	if met != null and is_instance_valid(met):
		met.visible = false
	var st_cloud: Node3D = rec.get("storm_cloud", null) as Node3D
	if st_cloud != null and is_instance_valid(st_cloud):
		st_cloud.visible = false

	_trigger_burst(pos + Vector3(0.0, 0.5, 0.0), col, 20)
	match spell_id:
		"fire":
			_activate_fire_crater(holder, pos, rad, dm, flash_m)
		"lightning":
			_spawn_lightning_strike(pos, rad, dm, flash_m)
		"ice":
			_spawn_ice_glacier_cluster(pos, rad, dm)
		"wind":
			_spawn_wind_tornado(pos, dir_x, rad, dm)
		"heal":
			_spawn_heal_sanctuary(pos, rad, eff_side, dm)
		"shield":
			_spawn_shield_bastion(pos, rad, dm)
		"weaken":
			_spawn_weaken_abyss(pos, rad, dm)
		"haste":
			_spawn_haste_portals(pos, dir_x, rad, dm)
	return true


func _activate_fire_crater(holder: Node3D, pos: Vector3, rad: float, dm: float, flash_m: float) -> void:
	# Brief low magma burst (NO tall duplicate spawn_pillar!) + 6 parabolic flying molten rock chunks
	spawn_pillar(pos, Color("#EA580C"), rad * 0.42, 0.25, 0.24, 0.85)
	spawn_ring(pos, Color("#EF4444"), rad * 0.74, 0.38 * dm)
	spawn_ring(pos, Color("#FB923C"), rad * 1.15, 0.56 * dm)
	spawn_ground_scorch(pos, rad * 1.05, 0, Color("#F97316"), 4.2, 1.4)
	_trigger_burst(pos + Vector3(0.0, 0.48, 0.0), Color("#F97316"), 28)
	_spawn_molten_rock_chunks(pos, rad, dm)

	# Persistent 3.0s DoT: molten_crater.gdshader cracked lava fissure disc (rad * 2.0)
	var crater: MeshInstance3D = MeshInstance3D.new()
	crater.name = "MoltenCraterDisc"
	var cpm: PlaneMesh = PlaneMesh.new()
	cpm.size = Vector2(rad * 2.0, rad * 2.0)
	crater.mesh = cpm
	crater.position = Vector3(0.0, -0.022, 0.0) # World y ~ 0.028 flush on stone deck
	if _sh_crater != null:
		var csm: ShaderMaterial = ShaderMaterial.new()
		csm.shader = _sh_crater
		csm.set_shader_parameter("crust_color", Color(0.086, 0.039, 0.031, 0.95)) # #160A08
		csm.set_shader_parameter("lava_color", Color("#F97316"))
		csm.set_shader_parameter("core_color", Color("#FDE047"))
		csm.set_shader_parameter("intensity", 1.35 * flash_m)
		crater.material_override = csm
	else:
		var fb: StandardMaterial3D = StandardMaterial3D.new()
		fb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fb.albedo_color = Color(0.12, 0.05, 0.04, 0.88)
		crater.material_override = fb
	holder.add_child(crater)

	# 6 perimeter ArenaBuilder.make_torch_flame_node fire tongues burning until spell_clear()
	var with_em: bool = _quality_mult() > 0.6
	for fi: int in range(6):
		var fang: float = float(fi) * TAU / 6.0 + 0.26
		var fr: float = rad * 0.76
		var tongue: Node3D = ArenaBuilder.make_torch_flame_node(
			Color("#FB923C") if fi % 2 == 0 else Color("#F97316"),
			0.80,
			with_em,
			3,
		)
		tongue.position = Vector3(cos(fang) * fr, -0.02, sin(fang) * fr)
		holder.add_child(tongue)


func _spawn_molten_rock_chunks(pos: Vector3, rad: float, dm: float) -> void:
	var rock_mat: StandardMaterial3D = StandardMaterial3D.new()
	rock_mat.albedo_color = Color("#1C0D0A")
	rock_mat.emission_enabled = true
	rock_mat.emission = Color("#F97316")
	rock_mat.emission_energy_multiplier = 1.65 * _flash_scale()
	rock_mat.roughness = 0.86

	var pm: PrismMesh = PrismMesh.new()
	pm.size = Vector3(0.36, 0.34, 0.32)
	for i: int in range(6):
		var chunk: MeshInstance3D = MeshInstance3D.new()
		chunk.mesh = pm
		chunk.material_override = rock_mat
		var start_p: Vector3 = pos + Vector3(randf_range(-0.25, 0.25), 0.35, randf_range(-0.25, 0.25))
		chunk.position = start_p
		add_child(chunk)
		_register_transient_spell_fx(chunk)

		var ang: float = float(i) * TAU / 6.0 + randf_range(-0.22, 0.22)
		var dist: float = rad * randf_range(0.68, 1.18)
		var end_p: Vector3 = Vector3(pos.x + cos(ang) * dist, 0.14, pos.z + sin(ang) * dist)
		var arc_h: float = randf_range(1.6, 2.7)
		var dur: float = 0.56 * minf(dm, 1.5)
		var rot_end: Vector3 = Vector3(randf_range(-7.0, 7.0), randf_range(-7.0, 7.0), randf_range(-7.0, 7.0))

		var tw: Tween = chunk.create_tween().set_parallel(true)
		tw.tween_property(chunk, "position:x", end_p.x, dur).set_ease(Tween.EASE_OUT)
		tw.tween_property(chunk, "position:z", end_p.z, dur).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(u: float) -> void:
			if is_instance_valid(chunk):
				chunk.position.y = lerpf(start_p.y, end_p.y, u) + 4.0 * arc_h * u * (1.0 - u)
		, 0.0, 1.0, dur)
		tw.tween_property(chunk, "rotation", rot_end, dur)
		tw.chain().tween_interval(0.35 * dm)
		tw.chain().tween_property(chunk, "scale", Vector3.ZERO, 0.22)
		tw.chain().tween_callback(func() -> void:
			_cleanup_transient_spell_fx(chunk)
		)


func _spawn_lightning_strike(pos: Vector3, rad: float, dm: float, flash_m: float) -> void:
	var strike_root: Node3D = Node3D.new()
	strike_root.name = "LightningStrike3D"
	strike_root.position = pos
	add_child(strike_root)
	_register_transient_spell_fx(strike_root)

	# Overhead dark anvil thunderhead at y = 4.8m framed cleanly below the top HUD
	var cloud: Node3D = _build_anvil_thunderhead(4.8)
	cloud.scale = Vector3.ONE * 1.18
	strike_root.add_child(cloud)

	# Bold 0.09m white-gold inner core + 0.21m electric-blue/violet outer sheath
	var core_mat: StandardMaterial3D = StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.albedo_color = Color("#FEF9C3")

	var sheath_mat: StandardMaterial3D = StandardMaterial3D.new()
	sheath_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sheath_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sheath_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sheath_mat.albedo_color = Color(0.24, 0.72, 0.98, 0.76)

	var bolt_holder: Node3D = Node3D.new()
	strike_root.add_child(bolt_holder)

	# Sharp zig-zag trunk segments descending through the y = 4.8m thunderhead down to y = 0.0m
	var trunk_pts: Array[Vector3] = [
		Vector3(0.18, 6.2, -0.10),
		Vector3(-0.34, 4.9, 0.14),
		Vector3(0.46, 3.8, -0.18),
		Vector3(-0.44, 2.75, 0.20),
		Vector3(0.48, 1.72, -0.15),
		Vector3(-0.36, 0.82, 0.12),
		Vector3(0.0, 0.0, 0.0),
	]
	for si: int in range(trunk_pts.size() - 1):
		_add_lightning_segment(bolt_holder, trunk_pts[si], trunk_pts[si + 1], 0.09, 0.21, core_mat, sheath_mat)

	# 4 Diagonal Branching Forks splitting off trunk joints (all confined neatly within crater radius)
	var fk_lim: float = rad * 0.82
	var forks: Array[Array] = [
		[trunk_pts[1], trunk_pts[1] + Vector3(0.82, -1.05, 0.36), Vector3(minf(fk_lim, 1.35), 2.55, 0.56)],
		[trunk_pts[2], trunk_pts[2] + Vector3(-0.86, -1.05, -0.38), Vector3(maxf(-fk_lim, -1.32), 1.65, -0.54)],
		[trunk_pts[3], trunk_pts[3] + Vector3(0.78, -1.02, -0.34), Vector3(minf(fk_lim, 1.24), 0.78, -0.48)],
		[trunk_pts[4], trunk_pts[4] + Vector3(-0.72, -0.92, 0.36), Vector3(-rad * 0.66, 0.04, rad * 0.40)],
	]
	for fk: Array in forks:
		_add_lightning_segment(bolt_holder, fk[0] as Vector3, fk[1] as Vector3, 0.046, 0.105, core_mat, sheath_mat)
		_add_lightning_segment(bolt_holder, fk[1] as Vector3, fk[2] as Vector3, 0.032, 0.076, core_mat, sheath_mat)

	# Glowing ground crack ring + scorched fulgurite radial arcs hugging the crater neatly (length <= rad * 0.92)
	var scorch_mi: MeshInstance3D = MeshInstance3D.new()
	var scm: CylinderMesh = CylinderMesh.new()
	scm.top_radius = rad * 0.84
	scm.bottom_radius = rad * 0.90
	scm.height = 0.022
	scorch_mi.mesh = scm
	scorch_mi.position = Vector3(0.0, 0.02, 0.0)
	var sc_mat: StandardMaterial3D = StandardMaterial3D.new()
	sc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sc_mat.albedo_color = Color(0.06, 0.08, 0.15, 0.82)
	scorch_mi.material_override = sc_mat
	strike_root.add_child(scorch_mi)

	var arc_mid_r: float = rad * 0.44
	var arc_end_r: float = rad * 0.85 # Caps stay <= rad * 0.90 <= rad * 0.92
	for gi: int in range(6):
		var gang: float = float(gi) * TAU / 6.0 + 0.18
		var p_mid: Vector3 = Vector3(cos(gang + 0.16) * arc_mid_r, 0.035, sin(gang + 0.16) * arc_mid_r)
		var p_end: Vector3 = Vector3(cos(gang - 0.10) * arc_end_r, 0.035, sin(gang - 0.10) * arc_end_r)
		_add_lightning_segment(bolt_holder, Vector3(0.0, 0.04, 0.0), p_mid, 0.034, 0.076, core_mat, sheath_mat)
		_add_lightning_segment(bolt_holder, p_mid, p_end, 0.022, 0.052, core_mat, sheath_mat)

	# Zero-OmniLight unshaded additive ground-flare + sky-flare flash punch (keeps Battle OmniLight3D <= 7!)
	var reduce_flash: bool = Session != null and bool(Session.get_settings().get("reduceFlash", false))
	if not reduce_flash:
		var flare_mesh: CylinderMesh = _get_shared_flare_disc_mesh()
		var flare_mat: StandardMaterial3D = StandardMaterial3D.new()
		flare_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flare_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		flare_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		flare_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		flare_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var peak_a: float = clampf(0.54 * flash_m, 0.0, 0.92)
		flare_mat.albedo_color = Color(0.867, 0.839, 0.996, peak_a)

		var ground_flare: MeshInstance3D = MeshInstance3D.new()
		ground_flare.mesh = flare_mesh
		ground_flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ground_flare.position = Vector3(0.0, 0.042, 0.0)
		ground_flare.scale = Vector3(rad * 1.14, 1.0, rad * 1.14)
		ground_flare.material_override = flare_mat
		strike_root.add_child(ground_flare)

		var sky_flare: MeshInstance3D = MeshInstance3D.new()
		sky_flare.mesh = flare_mesh
		sky_flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sky_flare.position = Vector3(0.0, 4.55, 0.0)
		sky_flare.scale = Vector3(rad * 0.92, 1.0, rad * 0.92)
		sky_flare.material_override = flare_mat
		strike_root.add_child(sky_flare)

		var ltw: Tween = strike_root.create_tween()
		ltw.tween_property(flare_mat, "albedo_color:a", peak_a * 0.28, 0.05)
		ltw.tween_property(flare_mat, "albedo_color:a", clampf(peak_a * 0.92, 0.0, 0.92), 0.04)
		ltw.tween_property(flare_mat, "albedo_color:a", 0.0, 0.16)

	spawn_ring(pos, Color("#38BDF8"), rad * 0.96, 0.52 * dm)
	spawn_ring(pos, Color("#FEF08A"), rad * 0.62, 0.38 * dm)
	spawn_ground_scorch(pos, rad * 0.96, 1, Color("#38BDF8"), 3.4, 1.2)
	_trigger_burst(pos + Vector3(0.0, 0.55, 0.0), Color("#FEF08A"), 24)

	# Double-strobe flash choreography
	bolt_holder.scale = Vector3(1.18, 1.0, 1.18)
	var stw: Tween = strike_root.create_tween()
	stw.tween_property(bolt_holder, "scale", Vector3(0.56, 1.0, 0.56), 0.045)
	stw.tween_property(bolt_holder, "scale", Vector3(1.24, 1.0, 1.24), 0.04)
	stw.tween_interval(0.26 * dm)
	stw.tween_property(bolt_holder, "scale", Vector3(0.05, 1.0, 0.05), 0.22 * dm)
	stw.parallel().tween_property(cloud, "scale", Vector3(0.18, 0.18, 0.18), 0.24 * dm)
	stw.parallel().tween_property(sc_mat, "albedo_color:a", 0.0, 0.24 * dm)
	stw.tween_callback(func() -> void:
		_cleanup_transient_spell_fx(strike_root)
	)


func _add_lightning_segment(
	parent: Node3D,
	a: Vector3,
	b: Vector3,
	core_r: float,
	sheath_r: float,
	core_mat: Material,
	sheath_mat: Material,
) -> void:
	var diff: Vector3 = b - a
	var seg_len: float = diff.length()
	if seg_len < 0.02:
		return
	var mid: Vector3 = (a + b) * 0.5

	var seg_piv: Node3D = Node3D.new()
	parent.add_child(seg_piv)
	var z_axis: Vector3 = (a - b).normalized()
	var up_axis: Vector3 = Vector3.FORWARD if absf(z_axis.dot(Vector3.UP)) > 0.98 else Vector3.UP
	var x_axis: Vector3 = up_axis.cross(z_axis).normalized()
	var y_axis: Vector3 = z_axis.cross(x_axis).normalized()
	seg_piv.transform = Transform3D(Basis(x_axis, y_axis, z_axis), mid)
	seg_piv.rotate_object_local(Vector3.RIGHT, PI * 0.5)

	var core_mi: MeshInstance3D = MeshInstance3D.new()
	var c_cyl: CylinderMesh = CylinderMesh.new()
	c_cyl.radial_segments = 6
	c_cyl.top_radius = core_r
	c_cyl.bottom_radius = core_r
	c_cyl.height = seg_len + core_r
	core_mi.mesh = c_cyl
	core_mi.material_override = core_mat
	seg_piv.add_child(core_mi)

	var sheath_mi: MeshInstance3D = MeshInstance3D.new()
	var s_cyl: CylinderMesh = CylinderMesh.new()
	s_cyl.radial_segments = 6
	s_cyl.top_radius = sheath_r
	s_cyl.bottom_radius = sheath_r
	s_cyl.height = seg_len + sheath_r * 0.6
	sheath_mi.mesh = s_cyl
	sheath_mi.material_override = sheath_mat
	seg_piv.add_child(sheath_mi)


func _make_ice_crystal_mat(sapphire_col: Color = Color("#0369A1"), glow_s: float = 1.72) -> Material:
	if _sh_crystal != null:
		var sm: ShaderMaterial = ShaderMaterial.new()
		sm.shader = _sh_crystal
		sm.set_shader_parameter("crystal_color", sapphire_col)
		sm.set_shader_parameter("fresnel_power", 1.95)
		sm.set_shader_parameter("glow_strength", glow_s * _flash_scale())
		return sm
	var fb: StandardMaterial3D = StandardMaterial3D.new()
	fb.albedo_color = sapphire_col
	fb.emission_enabled = true
	fb.emission = Color("#38BDF8")
	fb.emission_energy_multiplier = 1.4
	fb.roughness = 0.15
	fb.metallic = 0.22
	return fb


func _build_hex_spire_node(height_m: float, base_r: float, mat: Material) -> Node3D:
	var spire: Node3D = Node3D.new()
	var shaft_h: float = height_m * 0.72
	var tip_h: float = height_m * 0.28

	var shaft: MeshInstance3D = MeshInstance3D.new()
	var scm: CylinderMesh = CylinderMesh.new()
	scm.radial_segments = 6
	scm.bottom_radius = base_r
	scm.top_radius = base_r * 0.58
	scm.height = shaft_h
	shaft.mesh = scm
	shaft.position = Vector3(0.0, shaft_h * 0.5, 0.0)
	shaft.material_override = mat
	spire.add_child(shaft)

	var tip: MeshInstance3D = MeshInstance3D.new()
	var tcm: CylinderMesh = CylinderMesh.new()
	tcm.radial_segments = 6
	tcm.bottom_radius = base_r * 0.58
	tcm.top_radius = 0.0
	tcm.height = tip_h
	tip.mesh = tcm
	tip.position = Vector3(0.0, shaft_h + tip_h * 0.5, 0.0)
	tip.material_override = mat
	spire.add_child(tip)
	return spire


func _spawn_ice_glacier_cluster(pos: Vector3, rad: float, dm: float) -> void:
	# Faceted 3D Glacier Cluster (NO spawn_dome!): 1 central 3.0m hexagonal ice obelisk + 8 outward-angled 1.5m-2.1m perimeter spires
	spawn_ring(pos, Color("#0284C7"), rad * 1.12, 0.62 * dm)
	spawn_ground_scorch(pos, rad * 0.98, 2, Color("#7DD3FC"), 3.5, 1.2)

	var glacier: Node3D = Node3D.new()
	glacier.name = "IceGlacierCluster"
	glacier.position = pos
	add_child(glacier)
	_register_transient_spell_fx(glacier)

	var deep_ice_mat: Material = _make_ice_crystal_mat(Color("#0369A1"), 1.75)
	var mid_ice_mat: Material = _make_ice_crystal_mat(Color("#0284C7"), 1.65)

	# Central 3.0m hexagonal ice obelisk
	var central_obelisk: Node3D = _build_hex_spire_node(3.0, 0.50, deep_ice_mat)
	central_obelisk.rotation_degrees.y = 15.0
	glacier.add_child(central_obelisk)

	# 8 outward-angled 1.5m-2.1m perimeter crystal spires
	for i: int in range(8):
		var ang: float = float(i) * TAU / 8.0 + 0.16
		var spire_h: float = 2.08 if (i % 2 == 0) else 1.56
		var spire_r: float = rad * (0.58 if i % 2 == 0 else 0.44)
		var base_w: float = 0.32 if (i % 2 == 0) else 0.25
		var spire: Node3D = _build_hex_spire_node(spire_h, base_w, deep_ice_mat if i % 2 == 0 else mid_ice_mat)
		spire.position = Vector3(cos(ang) * spire_r, -0.05, sin(ang) * spire_r)
		var tilt: float = deg_to_rad(25.0 if i % 2 == 0 else 19.0)
		spire.rotation = Vector3(sin(ang) * tilt, -ang, -cos(ang) * tilt)
		glacier.add_child(spire)

	# Shattering frost shards flying outward
	var shard_pm: PrismMesh = PrismMesh.new()
	shard_pm.size = Vector3(0.24, 0.36, 0.20)
	for si: int in range(8):
		var sang: float = float(si) * TAU / 8.0 + 0.38
		var sh: MeshInstance3D = MeshInstance3D.new()
		sh.mesh = shard_pm
		sh.material_override = mid_ice_mat
		var s0: Vector3 = pos + Vector3(cos(sang) * 0.35, 0.75, sin(sang) * 0.35)
		var s1: Vector3 = pos + Vector3(cos(sang) * rad * 1.05, 0.12, sin(sang) * rad * 1.05)
		sh.position = s0
		add_child(sh)
		_register_transient_spell_fx(sh)
		var s_dur: float = 0.48 * minf(dm, 1.5)
		var stw: Tween = sh.create_tween().set_parallel(true)
		stw.tween_property(sh, "position:x", s1.x, s_dur).set_ease(Tween.EASE_OUT)
		stw.tween_property(sh, "position:z", s1.z, s_dur).set_ease(Tween.EASE_OUT)
		stw.tween_method(func(u: float) -> void:
			if is_instance_valid(sh):
				sh.position.y = lerpf(s0.y, s1.y, u) + 4.0 * 1.15 * u * (1.0 - u)
		, 0.0, 1.0, s_dur)
		stw.tween_property(sh, "rotation", Vector3(5.0, sang, -4.0), s_dur)
		stw.chain().tween_property(sh, "scale", Vector3.ZERO, 0.18)
		stw.chain().tween_callback(func() -> void:
			_cleanup_transient_spell_fx(sh)
		)

	_trigger_burst(pos + Vector3(0.0, 0.9, 0.0), Color("#38BDF8"), 22)

	glacier.scale = Vector3(0.24, 0.08, 0.24)
	var tw: Tween = glacier.create_tween()
	tw.tween_property(glacier, "scale", Vector3.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.56 * dm)
	tw.tween_property(glacier, "scale", Vector3(1.08, 0.04, 1.08), 0.20 * dm).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_cleanup_transient_spell_fx(glacier)
	)


func _spawn_wind_tornado(pos: Vector3, dir_x: float, rad: float, dm: float) -> void:
	# True 3D Swirling Tornado Funnel: 3 nested tapered open CylinderMesh cones tilted 14 deg forward + 10 orbiting debris/leaf shards + lane wake
	var tornado_root: Node3D = Node3D.new()
	tornado_root.name = "WindTornado3D"
	tornado_root.position = pos - Vector3(dir_x * 0.95, 0.0, 0.0)
	add_child(tornado_root)
	_register_transient_spell_fx(tornado_root)

	# Lane wind-shear ground wake strip
	var wake_mi: MeshInstance3D = MeshInstance3D.new()
	var wake_pm: PlaneMesh = PlaneMesh.new()
	wake_pm.size = Vector2(rad * 2.35, 2.55)
	wake_mi.mesh = wake_pm
	wake_mi.position = Vector3(dir_x * 0.35, 0.035, 0.0)
	if _sh_reticle != null:
		var w_sm: ShaderMaterial = ShaderMaterial.new()
		w_sm.shader = _sh_reticle
		w_sm.set_shader_parameter("reticle_mode", 0)
		w_sm.set_shader_parameter("reticle_color", Color(0.16, 0.78, 0.56, 0.52))
		w_sm.set_shader_parameter("rect_size", Vector2(rad * 2.35, 2.55))
		w_sm.set_shader_parameter("dir_sign", dir_x)
		wake_mi.material_override = w_sm
	tornado_root.add_child(wake_mi)

	var funnel_piv: Node3D = Node3D.new()
	funnel_piv.rotation_degrees.z = -14.0 * dir_x
	tornado_root.add_child(funnel_piv)

	# 2 nested tapered open CylinderMesh cones with semi-transparent emerald helical bands (no AGX whiteout)
	var cone_scales: Array[float] = [1.0, 0.64]
	var cone_speeds: Array[float] = [11.5, 16.0]
	var cone_alphas: Array[float] = [0.42, 0.54]
	var cone_mats: Array[ShaderMaterial] = []
	for ci: int in range(2):
		var sf: float = cone_scales[ci]
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.radial_segments = 24
		cyl.rings = 4
		cyl.top_radius = 1.72 * sf
		cyl.bottom_radius = 0.42 * sf
		cyl.height = 4.6
		cyl.cap_top = false
		cyl.cap_bottom = false

		var cone_mi: MeshInstance3D = MeshInstance3D.new()
		cone_mi.mesh = cyl
		cone_mi.position = Vector3(0.0, 2.25, 0.0)
		if _sh_tornado != null:
			var tmat: ShaderMaterial = ShaderMaterial.new()
			tmat.shader = _sh_tornado
			tmat.set_shader_parameter("wind_color", Color(0.063, 0.725, 0.506, cone_alphas[ci]))
			tmat.set_shader_parameter("core_color", Color("#03221A"))
			tmat.set_shader_parameter("rim_color", Color("#34D399"))
			tmat.set_shader_parameter("twist", 10.5 + float(ci) * 3.5)
			tmat.set_shader_parameter("speed", cone_speeds[ci])
			tmat.set_shader_parameter("intensity", 0.95 * _flash_scale())
			cone_mi.material_override = tmat
			cone_mats.append(tmat)
		funnel_piv.add_child(cone_mi)

	# 10 orbiting 3D debris/leaf shards spiralling upward around the funnel
	var debris_piv: Node3D = Node3D.new()
	funnel_piv.add_child(debris_piv)

	var leaf_mat: StandardMaterial3D = StandardMaterial3D.new()
	leaf_mat.albedo_color = Color("#10B981")
	leaf_mat.emission_enabled = true
	leaf_mat.emission = Color("#34D399")
	leaf_mat.emission_energy_multiplier = 1.35
	leaf_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var rock_debris_mat: StandardMaterial3D = StandardMaterial3D.new()
	rock_debris_mat.albedo_color = Color("#334155")
	rock_debris_mat.roughness = 0.85

	var leaf_pm: PrismMesh = PrismMesh.new()
	leaf_pm.size = Vector3(0.30, 0.14, 0.06)
	var chip_bm: BoxMesh = BoxMesh.new()
	chip_bm.size = Vector3(0.20, 0.15, 0.18)

	for di: int in range(10):
		var frac_h: float = float(di) / 9.0
		var y_h: float = lerpf(0.38, 4.35, frac_h)
		var orbit_r: float = lerpf(0.56, 1.92, frac_h)
		var dang: float = float(di) * (TAU / 10.0) * 1.7
		var shard: MeshInstance3D = MeshInstance3D.new()
		var is_leaf: bool = (di % 3 != 0)
		shard.mesh = leaf_pm if is_leaf else chip_bm
		shard.material_override = leaf_mat if is_leaf else rock_debris_mat
		shard.position = Vector3(cos(dang) * orbit_r, y_h, sin(dang) * orbit_r)
		shard.rotation = Vector3(0.45 * float(di % 3), -dang, 0.65)
		debris_piv.add_child(shard)

	spawn_ring(pos, Color("#10B981"), rad * 1.05, 0.55 * dm)
	_trigger_burst(pos + Vector3(0.0, 0.9, 0.0), Color("#34D399"), 22)

	var sweep_dur: float = 0.72 * dm
	tornado_root.scale = Vector3(0.35, 0.45, 0.35)
	var tw: Tween = tornado_root.create_tween().set_parallel(true)
	tw.tween_property(tornado_root, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(tornado_root, "position:x", pos.x + dir_x * 3.3, sweep_dur).set_ease(Tween.EASE_OUT)
	tw.tween_property(debris_piv, "rotation:y", TAU * 2.4, sweep_dur)
	tw.tween_property(debris_piv, "position:y", 0.45, sweep_dur)
	tw.tween_method(func(f: float) -> void:
		for tm_i: ShaderMaterial in cone_mats:
			if tm_i != null:
				tm_i.set_shader_parameter("fade", f)
	, 1.0, 0.0, 0.24 * dm).set_delay(sweep_dur - 0.18 * dm)
	tw.chain().tween_callback(func() -> void:
		_cleanup_transient_spell_fx(tornado_root)
	)


func _spawn_heal_sanctuary(pos: Vector3, rad: float, eff_side: int, dm: float) -> void:
	# 6 discrete perimeter Volumetric Cathedral Light Shafts (y=0..4.2m, r=0.20m around rad*0.72 so they stay below top HUD & leave heroes clear!)
	spawn_ring(pos, Color("#22C55E"), rad * 1.08, 0.65 * dm)

	var sanc_root: Node3D = Node3D.new()
	sanc_root.name = "HealSanctuary3D"
	sanc_root.position = pos
	add_child(sanc_root)
	_register_transient_spell_fx(sanc_root)

	var shaft_cyl: CylinderMesh = CylinderMesh.new()
	shaft_cyl.radial_segments = 14
	shaft_cyl.top_radius = 0.15
	shaft_cyl.bottom_radius = 0.21
	shaft_cyl.height = 4.2
	shaft_cyl.cap_top = false
	shaft_cyl.cap_bottom = false

	var shaft_mat: Material = null
	var shaft_sm: ShaderMaterial = null
	if _sh_tornado != null:
		shaft_sm = ShaderMaterial.new()
		shaft_sm.shader = _sh_tornado
		shaft_sm.set_shader_parameter("wind_color", Color(0.063, 0.725, 0.506, 0.46))
		shaft_sm.set_shader_parameter("core_color", Color("#03221A"))
		shaft_sm.set_shader_parameter("rim_color", Color("#34D399"))
		shaft_sm.set_shader_parameter("twist", 2.0)
		shaft_sm.set_shader_parameter("speed", 3.5)
		shaft_sm.set_shader_parameter("intensity", 0.95 * _flash_scale())
		shaft_mat = shaft_sm
	else:
		var s_fb: StandardMaterial3D = StandardMaterial3D.new()
		s_fb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		s_fb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		s_fb.albedo_color = Color(0.30, 0.90, 0.55, 0.36)
		shaft_mat = s_fb

	for si: int in range(6):
		var sang: float = float(si) * TAU / 6.0 + 0.25
		var sr: float = rad * 0.72
		var shaft_mi: MeshInstance3D = MeshInstance3D.new()
		shaft_mi.mesh = shaft_cyl
		shaft_mi.position = Vector3(cos(sang) * sr, 2.1, sin(sang) * sr)
		shaft_mi.material_override = shaft_mat
		sanc_root.add_child(shaft_mi)

	# 8 bold 0.64m beveled emerald & gold-rimmed 3D Sanctuary Crosses (blend_mix shaded!) spiralling upward
	var gold_rim_mat: StandardMaterial3D = StandardMaterial3D.new()
	gold_rim_mat.albedo_color = Color("#FACC15")
	gold_rim_mat.emission_enabled = true
	gold_rim_mat.emission = Color("#F59E0B")
	gold_rim_mat.emission_energy_multiplier = 1.15
	gold_rim_mat.metallic = 0.68
	gold_rim_mat.roughness = 0.22

	var emerald_mat: StandardMaterial3D = StandardMaterial3D.new()
	emerald_mat.albedo_color = Color("#10B981")
	emerald_mat.emission_enabled = true
	emerald_mat.emission = Color("#34D399")
	emerald_mat.emission_energy_multiplier = 1.25
	emerald_mat.roughness = 0.24

	var gold_v_bm: BoxMesh = BoxMesh.new()
	gold_v_bm.size = Vector3(0.22, 0.66, 0.07)
	var gold_h_bm: BoxMesh = BoxMesh.new()
	gold_h_bm.size = Vector3(0.66, 0.22, 0.07)
	var em_v_bm: BoxMesh = BoxMesh.new()
	em_v_bm.size = Vector3(0.15, 0.58, 0.11)
	var em_h_bm: BoxMesh = BoxMesh.new()
	em_h_bm.size = Vector3(0.58, 0.15, 0.11)

	var cross_dur: float = 0.82 * dm
	for ci: int in range(8):
		var cang0: float = float(ci) * TAU / 8.0
		var cr_rad: float = rad * (0.46 if ci % 2 == 0 else 0.66)
		var y0: float = 0.42 + float(ci % 3) * 0.28
		var cr: Node3D = Node3D.new()
		cr.position = Vector3(cos(cang0) * cr_rad, y0, sin(cang0) * cr_rad)
		sanc_root.add_child(cr)

		for mesh_pair: Array in [[gold_v_bm, gold_rim_mat], [gold_h_bm, gold_rim_mat], [em_v_bm, emerald_mat], [em_h_bm, emerald_mat]]:
			var part: MeshInstance3D = MeshInstance3D.new()
			part.mesh = mesh_pair[0] as Mesh
			part.material_override = mesh_pair[1] as Material
			cr.add_child(part)

		var ctw: Tween = cr.create_tween().set_parallel(true)
		ctw.tween_method(func(u: float) -> void:
			if is_instance_valid(cr):
				var cur_a: float = cang0 + u * 1.65
				cr.position = Vector3(cos(cur_a) * cr_rad, y0 + u * 2.05, sin(cur_a) * cr_rad)
				cr.rotation.y = -cur_a + PI * 0.5
		, 0.0, 1.0, cross_dur).set_ease(Tween.EASE_OUT)
		ctw.tween_property(cr, "scale", Vector3(0.15, 0.15, 0.15), cross_dur * 0.32).set_delay(cross_dur * 0.68)

	# Rising emerald aura rings on healed units (and center sanctuary ring)
	var aura_mat: StandardMaterial3D = StandardMaterial3D.new()
	aura_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	aura_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aura_mat.albedo_color = Color(0.20, 0.90, 0.55, 0.80)

	var aura_positions: Array[Vector3] = []
	var units_node: Node = get_parent().get_node_or_null("Units") if get_parent() != null else null
	if units_node != null:
		for uch: Node in units_node.get_children():
			if uch is Node3D and int(uch.get("side")) == eff_side:
				var upos: Vector3 = (uch as Node3D).position
				if Vector2(upos.x - pos.x, upos.z - pos.z).length() <= rad + 0.65:
					aura_positions.append(Vector3(upos.x - pos.x, 0.12, upos.z - pos.z))
	if aura_positions.is_empty():
		aura_positions.append(Vector3(0.0, 0.12, 0.0))

	var unit_tm: TorusMesh = TorusMesh.new()
	unit_tm.inner_radius = 0.64
	unit_tm.outer_radius = 0.76
	unit_tm.rings = 20
	unit_tm.ring_segments = 6
	for apos: Vector3 in aura_positions:
		var aring: MeshInstance3D = MeshInstance3D.new()
		aring.mesh = unit_tm
		aring.position = apos
		aring.scale = Vector3(1.0, 0.18, 1.0)
		aring.material_override = aura_mat
		sanc_root.add_child(aring)
		var atw: Tween = aring.create_tween().set_parallel(true)
		atw.tween_property(aring, "position:y", 1.72, 0.68 * dm).set_ease(Tween.EASE_OUT)
		atw.tween_property(aring, "scale", Vector3(0.55, 0.12, 0.55), 0.68 * dm)

	var stw: Tween = sanc_root.create_tween()
	stw.tween_interval(0.62 * dm)
	if shaft_sm != null:
		stw.tween_method(func(f: float) -> void:
			shaft_sm.set_shader_parameter("fade", f)
		, 1.0, 0.0, 0.24 * dm)
	else:
		stw.tween_interval(0.24 * dm)
	stw.tween_callback(func() -> void:
		_cleanup_transient_spell_fx(sanc_root)
	)


func _spawn_shield_bastion(pos: Vector3, rad: float, dm: float) -> void:
	# Crisp Hexagonal Tessellated Forcefield Bastion Dome (blend_mix energy_dome.gdshader) + Giant Descending 3D Royal Aegis Shield Crest + 6 orbiting plates
	spawn_dome(pos, Color(0.96, 0.72, 0.08, 0.84), rad * 0.92, 0.82 * dm, 0.96)
	spawn_ring(pos, Color("#FACC15"), rad * 1.12, 0.58 * dm)

	var flash_m: float = _flash_scale()
	var aegis_root: Node3D = Node3D.new()
	aegis_root.name = "ShieldBastion3D"
	aegis_root.position = pos
	add_child(aegis_root)
	_register_transient_spell_fx(aegis_root)

	var gold_metal: StandardMaterial3D = StandardMaterial3D.new()
	gold_metal.albedo_color = Color("#FACC15")
	gold_metal.emission_enabled = true
	gold_metal.emission = Color("#F59E0B")
	gold_metal.emission_energy_multiplier = 1.35 * flash_m
	gold_metal.metallic = 0.72
	gold_metal.roughness = 0.20

	var royal_blue: StandardMaterial3D = StandardMaterial3D.new()
	royal_blue.albedo_color = Color("#1E3A8A")
	royal_blue.emission_enabled = true
	royal_blue.emission = Color("#2563EB")
	royal_blue.emission_energy_multiplier = 0.75
	royal_blue.metallic = 0.45
	royal_blue.roughness = 0.28

	# Giant Descending 3D Royal Aegis Shield Crest tilted -42 deg toward the 52 deg camera
	var crest: Node3D = Node3D.new()
	crest.name = "RoyalAegisCrest"
	var apex_y: float = rad * 0.85 + 0.58
	crest.position = Vector3(0.0, 4.6, 0.0)
	crest.rotation_degrees.x = -42.0
	aegis_root.add_child(crest)

	# Upper shield body + tapered lower heater tip + golden heraldic rim + sun boss
	var frame_top: MeshInstance3D = MeshInstance3D.new()
	var ft_bm: BoxMesh = BoxMesh.new()
	ft_bm.size = Vector3(1.18, 0.82, 0.14)
	frame_top.mesh = ft_bm
	frame_top.position = Vector3(0.0, 0.24, 0.0)
	frame_top.material_override = gold_metal
	crest.add_child(frame_top)

	var face_top: MeshInstance3D = MeshInstance3D.new()
	var fct_bm: BoxMesh = BoxMesh.new()
	fct_bm.size = Vector3(0.94, 0.64, 0.18)
	face_top.mesh = fct_bm
	face_top.position = Vector3(0.0, 0.24, 0.0)
	face_top.material_override = royal_blue
	crest.add_child(face_top)

	var frame_tip: MeshInstance3D = MeshInstance3D.new()
	var ftip_pm: PrismMesh = PrismMesh.new()
	ftip_pm.size = Vector3(1.18, 0.66, 0.14)
	frame_tip.mesh = ftip_pm
	frame_tip.rotation_degrees.z = 180.0
	frame_tip.position = Vector3(0.0, -0.48, 0.0)
	frame_tip.material_override = gold_metal
	crest.add_child(frame_tip)

	var face_tip: MeshInstance3D = MeshInstance3D.new()
	var fctip_pm: PrismMesh = PrismMesh.new()
	fctip_pm.size = Vector3(0.90, 0.50, 0.18)
	face_tip.mesh = fctip_pm
	face_tip.rotation_degrees.z = 180.0
	face_tip.position = Vector3(0.0, -0.42, 0.0)
	face_tip.material_override = royal_blue
	crest.add_child(face_tip)

	var sun_boss: MeshInstance3D = MeshInstance3D.new()
	var sb_sm: SphereMesh = SphereMesh.new()
	sb_sm.radial_segments = 6
	sb_sm.rings = 3
	sb_sm.radius = 0.24
	sb_sm.height = 0.48
	sun_boss.mesh = sb_sm
	sun_boss.scale = Vector3(1.0, 1.2, 0.55)
	sun_boss.position = Vector3(0.0, 0.14, 0.07)
	sun_boss.material_override = gold_metal
	crest.add_child(sun_boss)

	var ctw: Tween = crest.create_tween()
	ctw.tween_property(crest, "position:y", apex_y, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# 6 orbiting beveled golden Aegis plates around perimeter
	var hex_m: CylinderMesh = CylinderMesh.new()
	hex_m.radial_segments = 6
	hex_m.top_radius = 0.42
	hex_m.bottom_radius = 0.34
	hex_m.height = 0.09

	var orbit_piv: Node3D = Node3D.new()
	aegis_root.add_child(orbit_piv)
	for i: int in range(6):
		var ang: float = float(i) * TAU / 6.0
		var plate: MeshInstance3D = MeshInstance3D.new()
		plate.mesh = hex_m
		plate.material_override = gold_metal
		var pr: float = rad * 0.78
		plate.position = Vector3(cos(ang) * pr, 0.82, sin(ang) * pr)
		plate.rotation = Vector3(0.0, -ang + PI * 0.5, 0.0)
		plate.rotate_object_local(Vector3.RIGHT, PI * 0.5 - 0.24)
		orbit_piv.add_child(plate)

	var tw: Tween = aegis_root.create_tween().set_parallel(true)
	tw.tween_property(orbit_piv, "rotation:y", TAU * 0.75, 0.82 * dm).set_ease(Tween.EASE_OUT)
	tw.tween_property(orbit_piv, "position:y", 0.35, 0.82 * dm).set_ease(Tween.EASE_OUT)
	tw.tween_property(aegis_root, "scale", Vector3(1.06, 0.08, 1.06), 0.22 * dm).set_delay(0.60 * dm)
	tw.chain().tween_callback(func() -> void:
		_cleanup_transient_spell_fx(aegis_root)
	)


func _spawn_weaken_abyss(pos: Vector3, rad: float, dm: float) -> void:
	# Dark Subtractive Abyssal Miasma Pool + Hovering 3D Cursed Obsidian Sundered-Blade / Skull Totem at y=2.7m + 4 Interlocking Torus-Link Chains + Crushing Gravity Rings
	spawn_ground_scorch(pos, rad * 0.98, 3, Color("#A855F7"), 3.6, 1.2)
	var flash_m: float = _flash_scale()
	var hex_root: Node3D = Node3D.new()
	hex_root.name = "WeakenAbyss3D"
	hex_root.position = pos
	add_child(hex_root)
	_register_transient_spell_fx(hex_root)

	# Dark subtractive abyssal miasma pool (#1B0530 alpha 0.78)
	var pool_mi: MeshInstance3D = MeshInstance3D.new()
	var pcm: CylinderMesh = CylinderMesh.new()
	pcm.radial_segments = 24
	pcm.top_radius = rad * 0.95
	pcm.bottom_radius = rad * 0.98
	pcm.height = 0.025
	pool_mi.mesh = pcm
	pool_mi.position = Vector3(0.0, 0.024, 0.0)
	var pmat: StandardMaterial3D = StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.albedo_color = Color(0.106, 0.020, 0.188, 0.78) # #1B0530
	pool_mi.material_override = pmat
	hex_root.add_child(pool_mi)

	var obsidian_mat: StandardMaterial3D = StandardMaterial3D.new()
	obsidian_mat.albedo_color = Color("#1B0B2E")
	obsidian_mat.emission_enabled = true
	obsidian_mat.emission = Color("#581C87")
	obsidian_mat.emission_energy_multiplier = 0.65
	obsidian_mat.metallic = 0.42
	obsidian_mat.roughness = 0.34

	var curse_glow_mat: StandardMaterial3D = StandardMaterial3D.new()
	curse_glow_mat.albedo_color = Color("#6B21A8")
	curse_glow_mat.emission_enabled = true
	curse_glow_mat.emission = Color("#7E22CE")
	curse_glow_mat.emission_energy_multiplier = 1.05 * flash_m

	var totem_accent_mat: StandardMaterial3D = StandardMaterial3D.new()
	totem_accent_mat.albedo_color = Color("#9333EA")
	totem_accent_mat.emission_enabled = true
	totem_accent_mat.emission = Color("#A855F7")
	totem_accent_mat.emission_energy_multiplier = 1.35 * flash_m

	# Hovering 3D Cursed Obsidian Sundered-Blade / Skull Totem at y = 2.7m
	var totem: Node3D = Node3D.new()
	totem.position = Vector3(0.0, 2.7, 0.0)
	hex_root.add_child(totem)

	var cranium: MeshInstance3D = MeshInstance3D.new()
	var cr_sm: SphereMesh = SphereMesh.new()
	cr_sm.radial_segments = 8
	cr_sm.rings = 5
	cr_sm.radius = 0.44
	cr_sm.height = 0.84
	cranium.mesh = cr_sm
	cranium.material_override = obsidian_mat
	totem.add_child(cranium)

	var jaw: MeshInstance3D = MeshInstance3D.new()
	var jaw_bm: BoxMesh = BoxMesh.new()
	jaw_bm.size = Vector3(0.46, 0.32, 0.44)
	jaw.mesh = jaw_bm
	jaw.position = Vector3(0.0, -0.36, 0.06)
	jaw.material_override = obsidian_mat
	totem.add_child(jaw)

	var eye_sm: SphereMesh = SphereMesh.new()
	eye_sm.radius = 0.10
	eye_sm.height = 0.18
	for esgn: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = MeshInstance3D.new()
		eye.mesh = eye_sm
		eye.position = Vector3(esgn * 0.17, -0.04, 0.36)
		eye.material_override = totem_accent_mat
		totem.add_child(eye)

	# Sundered Blade (two fractured diagonal broadsword halves split across the skull totem)
	var hilt: MeshInstance3D = MeshInstance3D.new()
	var h_bm: BoxMesh = BoxMesh.new()
	h_bm.size = Vector3(0.95, 0.14, 0.16)
	hilt.mesh = h_bm
	hilt.position = Vector3(0.0, 0.72, -0.05)
	hilt.rotation_degrees.z = -12.0
	hilt.material_override = totem_accent_mat
	totem.add_child(hilt)

	var upper_blade: MeshInstance3D = MeshInstance3D.new()
	var ub_bm: BoxMesh = BoxMesh.new()
	ub_bm.size = Vector3(0.26, 0.72, 0.09)
	upper_blade.mesh = ub_bm
	upper_blade.position = Vector3(-0.06, 0.32, -0.05)
	upper_blade.rotation_degrees.z = -12.0
	upper_blade.material_override = obsidian_mat
	totem.add_child(upper_blade)

	var lower_tip: MeshInstance3D = MeshInstance3D.new()
	var lt_pm: PrismMesh = PrismMesh.new()
	lt_pm.size = Vector3(0.28, 0.74, 0.09)
	lower_tip.mesh = lt_pm
	lower_tip.position = Vector3(0.16, -0.82, 0.04)
	lower_tip.rotation_degrees.z = 166.0
	lower_tip.material_override = totem_accent_mat
	totem.add_child(lower_tip)

	totem.scale = Vector3.ONE * 0.25
	var ttw: Tween = totem.create_tween()
	ttw.tween_property(totem, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ttw.tween_property(totem, "position:y", 2.42, 0.45 * dm).set_ease(Tween.EASE_IN_OUT)

	# 4 Heavy 3D Interlocking Torus-Link Abyssal Chains whipping inward from perimeter anchor spikes
	var chain_mat: StandardMaterial3D = StandardMaterial3D.new()
	chain_mat.albedo_color = Color("#3B0764")
	chain_mat.emission_enabled = true
	chain_mat.emission = Color("#A855F7")
	chain_mat.emission_energy_multiplier = 1.75 * flash_m
	chain_mat.metallic = 0.65
	chain_mat.roughness = 0.28

	var spike_cm: CylinderMesh = CylinderMesh.new()
	spike_cm.radial_segments = 5
	spike_cm.bottom_radius = 0.22
	spike_cm.top_radius = 0.03
	spike_cm.height = 1.05

	var link_tm: TorusMesh = TorusMesh.new()
	link_tm.inner_radius = 0.11
	link_tm.outer_radius = 0.175
	link_tm.rings = 14
	link_tm.ring_segments = 6

	for ci: int in range(4):
		var cang: float = float(ci) * (TAU / 4.0) + PI * 0.25
		var anchor_p: Vector3 = Vector3(cos(cang) * rad * 0.88, 0.0, sin(cang) * rad * 0.88)

		var spike: MeshInstance3D = MeshInstance3D.new()
		spike.mesh = spike_cm
		spike.position = anchor_p + Vector3(0.0, 0.48, 0.0)
		spike.rotation = Vector3(-sin(cang) * 0.28, -cang, cos(cang) * 0.28)
		spike.material_override = obsidian_mat
		hex_root.add_child(spike)

		var chain_rig: Node3D = Node3D.new()
		var p_from: Vector3 = anchor_p + Vector3(0.0, 0.78, 0.0)
		var p_to: Vector3 = Vector3(cos(cang) * 0.28, 1.65, sin(cang) * 0.28)
		var c_vec: Vector3 = p_to - p_from
		var c_len: float = c_vec.length()
		hex_root.add_child(chain_rig)
		var cz_axis: Vector3 = (p_from - p_to).normalized()
		var cup_axis: Vector3 = Vector3.FORWARD if absf(cz_axis.dot(Vector3.UP)) > 0.98 else Vector3.UP
		var cx_axis: Vector3 = cup_axis.cross(cz_axis).normalized()
		var cy_axis: Vector3 = cz_axis.cross(cx_axis).normalized()
		chain_rig.transform = Transform3D(Basis(cx_axis, cy_axis, cz_axis), p_from)

		var num_links: int = 6
		for li: int in range(num_links):
			var link: MeshInstance3D = MeshInstance3D.new()
			link.mesh = link_tm
			var u_l: float = (float(li) + 0.5) / float(num_links)
			link.position = Vector3(0.0, 0.0, -u_l * c_len)
			link.scale = Vector3(0.88, 1.0, 1.48)
			if li % 2 == 0:
				link.rotation_degrees.x = 90.0
			else:
				link.rotation_degrees = Vector3(90.0, 0.0, 90.0)
			link.material_override = chain_mat
			chain_rig.add_child(link)

		chain_rig.scale = Vector3(1.0, 1.0, 0.12)
		chain_rig.create_tween().tween_property(chain_rig, "scale:z", 1.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Crushing downward deep-violet gravity rings (thin torus tube so #1B0530 pool, skull totem & chains stand out!)
	var grav_tm: TorusMesh = TorusMesh.new()
	grav_tm.inner_radius = rad * 0.77
	grav_tm.outer_radius = rad * 0.82
	grav_tm.rings = 24
	grav_tm.ring_segments = 6
	for gi: int in range(3):
		var gring: MeshInstance3D = MeshInstance3D.new()
		gring.mesh = grav_tm
		var s_g: float = 1.0 - float(gi) * 0.18
		gring.scale = Vector3(s_g, 0.12, s_g)
		gring.position = Vector3(0.0, 2.25 - float(gi) * 0.35, 0.0)
		gring.material_override = curse_glow_mat
		hex_root.add_child(gring)
		var gtw: Tween = gring.create_tween()
		gtw.tween_property(gring, "position:y", 0.12 + float(gi) * 0.06, 0.42 * dm).set_delay(float(gi) * 0.07).set_ease(Tween.EASE_IN)

	var rtw: Tween = hex_root.create_tween()
	rtw.tween_interval(0.60 * dm)
	rtw.tween_property(hex_root, "scale", Vector3(0.85, 0.04, 0.85), 0.22 * dm)
	rtw.tween_callback(func() -> void:
		_cleanup_transient_spell_fx(hex_root)
	)


func _spawn_haste_portals(pos: Vector3, dir_x: float, rad: float, dm: float) -> void:
	# 3 Sequential 3D Golden-Winged Speed-Gate Arches (>>> Chrono Portals) spanning z = +-1.32m, height = 2.4m + directional boost-strip (NO spawn_dome!)
	var flash_m: float = _flash_scale()
	var haste_root: Node3D = Node3D.new()
	haste_root.name = "HastePortals3D"
	haste_root.position = pos
	add_child(haste_root)
	_register_transient_spell_fx(haste_root)

	# Animated directional chevron boost-strip on the ground
	var strip_len: float = maxf(4.6, rad * 2.25)
	var boost_strip: MeshInstance3D = MeshInstance3D.new()
	var bs_pm: PlaneMesh = PlaneMesh.new()
	bs_pm.size = Vector2(strip_len, 2.64)
	boost_strip.mesh = bs_pm
	boost_strip.position = Vector3(dir_x * 0.30, 0.038, 0.0)
	if _sh_reticle != null:
		var bs_sm: ShaderMaterial = ShaderMaterial.new()
		bs_sm.shader = _sh_reticle
		bs_sm.set_shader_parameter("reticle_mode", 0)
		bs_sm.set_shader_parameter("reticle_color", Color(0.22, 0.78, 0.98, 0.62))
		bs_sm.set_shader_parameter("rect_size", Vector2(strip_len, 2.64))
		bs_sm.set_shader_parameter("dir_sign", dir_x)
		bs_sm.set_shader_parameter("intensity", 1.45)
		boost_strip.material_override = bs_sm
	haste_root.add_child(boost_strip)

	var gold_mat: StandardMaterial3D = StandardMaterial3D.new()
	gold_mat.albedo_color = Color("#D97706")
	gold_mat.emission_enabled = true
	gold_mat.emission = Color("#D97706")
	gold_mat.emission_energy_multiplier = 0.45 * flash_m
	gold_mat.metallic = 0.72
	gold_mat.roughness = 0.22

	var cyan_core_mat: StandardMaterial3D = StandardMaterial3D.new()
	cyan_core_mat.albedo_color = Color("#38BDF8")
	cyan_core_mat.emission_enabled = true
	cyan_core_mat.emission = Color("#0284C7")
	cyan_core_mat.emission_energy_multiplier = 1.45 * flash_m

	var pil_cm: CylinderMesh = CylinderMesh.new()
	pil_cm.radial_segments = 6
	pil_cm.bottom_radius = 0.16
	pil_cm.top_radius = 0.12
	pil_cm.height = 2.28

	var conduit_bm: BoxMesh = BoxMesh.new()
	conduit_bm.size = Vector3(0.09, 2.08, 0.09)

	var lintel_bm: BoxMesh = BoxMesh.new()
	lintel_bm.size = Vector3(0.20, 0.20, 1.68)

	var crossbar_bm: BoxMesh = BoxMesh.new()
	crossbar_bm.size = Vector3(0.18, 0.18, 2.74)

	var crossbar_trim_bm: BoxMesh = BoxMesh.new()
	crossbar_trim_bm.size = Vector3(0.22, 0.07, 2.52)

	var wing_pm: PrismMesh = PrismMesh.new()
	wing_pm.size = Vector3(0.40, 1.06, 0.16)

	var x_steps: Array[float] = [-1.55, 0.0, 1.55]
	for gi: int in range(3):
		var gate: Node3D = Node3D.new()
		gate.position = Vector3(dir_x * x_steps[gi], 0.0, 0.0)
		# Tilt each gate -14 deg toward the camera + -14 deg forward lean so all 3 portals read as full 3D arches!
		gate.rotation_degrees = Vector3(0.0, -14.0 * dir_x, -14.0 * dir_x)
		haste_root.add_child(gate)

		# Prominent full-span top arch crossbar + glowing cyan chrono trim bridging both pillars
		var top_crossbar: MeshInstance3D = MeshInstance3D.new()
		top_crossbar.mesh = crossbar_bm
		top_crossbar.position = Vector3(dir_x * 0.06, 2.24, 0.0)
		top_crossbar.material_override = gold_mat
		gate.add_child(top_crossbar)

		var top_trim: MeshInstance3D = MeshInstance3D.new()
		top_trim.mesh = crossbar_trim_bm
		top_trim.position = Vector3(dir_x * 0.08, 2.24, 0.0)
		top_trim.material_override = cyan_core_mat
		gate.add_child(top_trim)

		# Left & right beveled gold-and-cyan pillars at z = +-1.32m
		for zsgn: float in [-1.0, 1.0]:
			var z_p: float = zsgn * 1.32
			var pillar: MeshInstance3D = MeshInstance3D.new()
			pillar.mesh = pil_cm
			pillar.position = Vector3(0.0, 1.14, z_p)
			pillar.material_override = gold_mat
			gate.add_child(pillar)

			var core_strip: MeshInstance3D = MeshInstance3D.new()
			core_strip.mesh = conduit_bm
			core_strip.position = Vector3(dir_x * 0.11, 1.15, z_p - zsgn * 0.05)
			core_strip.material_override = cyan_core_mat
			gate.add_child(core_strip)

			# Thickened overhead forward-swept chevron arch lintel meeting at y = 2.44m center
			var arch_arm: MeshInstance3D = MeshInstance3D.new()
			arch_arm.mesh = lintel_bm
			arch_arm.position = Vector3(dir_x * 0.26, 2.34, zsgn * 0.70)
			arch_arm.rotation = Vector3(-zsgn * 0.18, dir_x * zsgn * 0.30, 0.0)
			arch_arm.material_override = gold_mat
			gate.add_child(arch_arm)

			# Prominent winged golden crests sweeping outward from top shoulders
			var wing: MeshInstance3D = MeshInstance3D.new()
			wing.mesh = wing_pm
			wing.position = Vector3(-dir_x * 0.10, 2.26, zsgn * 1.66)
			wing.rotation_degrees = Vector3(zsgn * 48.0, 0.0, -dir_x * 22.0)
			wing.material_override = gold_mat
			gate.add_child(wing)

		# Glowing cyan chrono keystone at y = 2.48m apex
		var keystone: MeshInstance3D = MeshInstance3D.new()
		var ks_pm: PrismMesh = PrismMesh.new()
		ks_pm.size = Vector3(0.50, 0.44, 0.40)
		keystone.mesh = ks_pm
		keystone.position = Vector3(dir_x * 0.48, 2.48, 0.0)
		keystone.rotation_degrees.z = -90.0 * dir_x
		keystone.material_override = cyan_core_mat
		gate.add_child(keystone)

		gate.scale = Vector3(0.2, 0.05, 0.85)
		var gtw: Tween = gate.create_tween()
		gtw.tween_interval(float(gi) * 0.055)
		gtw.tween_property(gate, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# 3 fast forward tailwind chevrons shooting through the 3 gates
	var chev_arm_bm: BoxMesh = BoxMesh.new()
	chev_arm_bm.size = Vector3(0.95, 0.14, 0.16)
	for ci: int in range(3):
		var chev: Node3D = Node3D.new()
		chev.position = Vector3(-dir_x * (1.7 - float(ci) * 0.85), 1.18, 0.0)
		haste_root.add_child(chev)
		for sgn: float in [-1.0, 1.0]:
			var arm: MeshInstance3D = MeshInstance3D.new()
			arm.mesh = chev_arm_bm
			arm.position = Vector3(-dir_x * 0.28, 0.0, sgn * 0.34)
			arm.rotation.y = dir_x * sgn * 0.65
			arm.material_override = cyan_core_mat
			chev.add_child(arm)
		var ctw: Tween = chev.create_tween().set_parallel(true)
		ctw.tween_property(chev, "position:x", chev.position.x + dir_x * 3.1, 0.65 * dm).set_ease(Tween.EASE_OUT)
		ctw.tween_property(chev, "scale", Vector3(0.2, 0.2, 0.2), 0.22 * dm).set_delay(0.42 * dm)

	spawn_ring(pos, Color("#38BDF8"), rad * 1.12, 0.52 * dm)

	var htw: Tween = haste_root.create_tween()
	htw.tween_interval(0.66 * dm)
	htw.tween_property(haste_root, "scale", Vector3(1.05, 0.05, 0.85), 0.18 * dm)
	htw.tween_callback(func() -> void:
		_cleanup_transient_spell_fx(haste_root)
	)


func spell_clear(zone_id: int) -> void:
	if not _spell_zones.has(zone_id):
		return
	var rec: Dictionary = _spell_zones[zone_id] as Dictionary
	var holder: Node3D = rec.get("node", null) as Node3D
	_spell_zones.erase(zone_id)
	if holder != null and is_instance_valid(holder):
		var tw: Tween = holder.create_tween()
		tw.tween_property(holder, "scale", Vector3(1.05, 0.1, 1.05), 0.22)
		tw.tween_callback(holder.queue_free)


func active_spell_zone_ids() -> Array:
	return _spell_zones.keys()


func clear_all_spell_zones() -> void:
	for zid: Variant in _spell_zones.keys():
		var rec: Dictionary = _spell_zones[zid] as Dictionary
		var holder: Node3D = rec.get("node", null) as Node3D
		if holder != null and is_instance_valid(holder):
			holder.queue_free()
	_spell_zones.clear()
	for fx: Node3D in _transient_spell_fx:
		if fx != null and is_instance_valid(fx):
			fx.queue_free()
	_transient_spell_fx.clear()
	_recycle_all_scorches()
	_hero_callout_last_ms.clear()


func clear_all() -> void:
	for t: Tween in _active_tweens:
		if t != null and t.is_valid():
			t.kill()
	_active_tweens.clear()
	clear_all_spell_zones()
	_active_callouts.clear()
	_dmg_slot_tracker.clear()
	_dot_coalesce_map.clear()

	_num_pool.clear()
	for lbl: Label3D in _all_num_labels:
		if lbl != null and is_instance_valid(lbl):
			lbl.visible = false
			lbl.scale = Vector3.ONE
			lbl.outline_size = 9
			lbl.modulate = Color.WHITE
			lbl.outline_modulate = Color(0.035, 0.027, 0.06, 1.0)
			_num_pool.append(lbl)

	_callout_pool.clear()
	for clbl: Label3D in _all_callout_labels:
		if clbl != null and is_instance_valid(clbl):
			clbl.visible = false
			clbl.scale = Vector3.ONE
			clbl.outline_size = 10
			clbl.render_priority = 55
			clbl.outline_render_priority = 54
			clbl.modulate = Color.WHITE
			clbl.outline_modulate = Color(0.035, 0.027, 0.06, 1.0)
			var p_bg: MeshInstance3D = clbl.get_node_or_null("PillBg") as MeshInstance3D
			if p_bg != null:
				p_bg.visible = false
			var b_bg: MeshInstance3D = clbl.get_node_or_null("BorderBg") as MeshInstance3D
			if b_bg != null:
				b_bg.visible = false
			_callout_pool.append(clbl)

	_debris_pool.clear()
	for d_mi: MeshInstance3D in _all_debris:
		if d_mi != null and is_instance_valid(d_mi):
			d_mi.visible = false
			d_mi.scale = Vector3.ONE
			_debris_pool.append(d_mi)

	_slash_pool.clear()
	for s_mi: MeshInstance3D in _all_slashes:
		if s_mi != null and is_instance_valid(s_mi):
			s_mi.visible = false
			_slash_pool.append(s_mi)

	_proj_pool.clear()
	for pr_mi: MeshInstance3D in _all_projs:
		if pr_mi != null and is_instance_valid(pr_mi):
			pr_mi.visible = false
			pr_mi.transform = Transform3D.IDENTITY
			_proj_pool.append(pr_mi)

	_arrow_pool.clear()
	for a_rec: Dictionary in _all_arrows:
		var a_rig: Node3D = a_rec.get("rig", null) as Node3D
		if a_rig != null and is_instance_valid(a_rig):
			a_rig.visible = false
			a_rig.transform = Transform3D.IDENTITY
			_arrow_pool.append(a_rec)

	_comet_pool.clear()
	for c_rec: Dictionary in _all_comets:
		var c_rig: Node3D = c_rec.get("rig", null) as Node3D
		if c_rig != null and is_instance_valid(c_rig):
			c_rig.visible = false
			c_rig.transform = Transform3D.IDENTITY
			_comet_pool.append(c_rec)

	_thrown_weapon_pool.clear()
	for tw_rec: Dictionary in _all_thrown:
		var tw_rig: Node3D = tw_rec.get("rig", null) as Node3D
		if tw_rig != null and is_instance_valid(tw_rig):
			tw_rig.visible = false
			tw_rig.transform = Transform3D.IDENTITY
			_thrown_weapon_pool.append(tw_rec)

	_tower_bolt_pool.clear()
	for tb_rec: Dictionary in _all_tower_bolts:
		var tb_rig: Node3D = tb_rec.get("rig", null) as Node3D
		if tb_rig != null and is_instance_valid(tb_rig):
			tb_rig.visible = false
			tb_rig.transform = Transform3D.IDENTITY
			_tower_bolt_pool.append(tb_rec)

	for sp: CPUParticles3D in _spark_pool:
		if sp != null and is_instance_valid(sp):
			sp.emitting = false
	for bp: CPUParticles3D in _burst_pool:
		if bp != null and is_instance_valid(bp):
			bp.emitting = false
	for dp: CPUParticles3D in _dust_pool:
		if dp != null and is_instance_valid(dp):
			dp.emitting = false
	for slp: CPUParticles3D in _soul_pool:
		if slp != null and is_instance_valid(slp):
			slp.emitting = false
