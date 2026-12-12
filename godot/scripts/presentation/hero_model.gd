class_name HeroModel
extends Node3D
## Visual 3D character wrapper with AABB height normalisation, animations, team ring and procedural fallback.

const HERO_SCALE: float = 0.75
const STAR_SCALES: Array[float] = [1.0, 1.15, 1.32]
const SH_STATUS_OVERLAY := "res://assets/shaders/vfx/unit_status_overlay.gdshader"
const SH_AURA_RING := "res://assets/shaders/vfx/unit_aura_ring.gdshader"
const SH_UNIT_DISSOLVE := "res://assets/shaders/vfx/unit_dissolve.gdshader"

var hero_id: String = ""
var side: int = 0
var star: int = 1
var loaded_real_glb: bool = false
var is_boss_unit: bool = false
var resolved_height: float = 1.65
var _base_resolved_height: float = 1.65
var unresolved_clips: Array[String] = []

static var _enemy_core_shader: Shader = null
static var _status_overlay_shader: Shader = null
static var _aura_ring_shader: Shader = null
static var _unit_dissolve_shader: Shader = null
static var _contact_shadow_tex: Texture2D = null
static var _contact_shadow_mat: StandardMaterial3D = null

var _facing_pivot: Node3D
var _pivot: Node3D
var _anim_player: AnimationPlayer
var _ring_mesh: MeshInstance3D
var _aura_ring_mat: ShaderMaterial = null
var _aura_last_phase: float = -1.0
var _contact_shadow: MeshInstance3D = null
var _crown_piv: Node3D = null
var _crown_ring_mi: Node3D = null
var feet_rune_ring: MeshInstance3D = null
var _feet_ring_external: bool = false
var _crown_t: float = 0.0
var _crown_base_y: float = 1.65
var _crown_base_pos: Vector3 = Vector3(0.0, 1.65, 0.0)
var _head_skel: Skeleton3D = null
var _head_bone_idx: int = -1
var _flash_tw: Tween = null
var _dissolve_tw: Tween = null
var _dying: bool = false
var _cached_meshes: Array[MeshInstance3D] = []
var _status_overlay_mat: ShaderMaterial = null
var _status_kind: int = 0
var _flash_weight: float = 0.0
var _overlay_attached: bool = false
var _clips_map: Dictionary = {}
var _loop_state: String = "idle"
var _current_state: String = ""


func setup(p_hero_id: String, p_side: int, p_star: int = 1) -> void:
	hero_id = p_hero_id
	side = p_side
	star = clampi(p_star, 1, 3)
	_clear_children()

	_facing_pivot = Node3D.new()
	_facing_pivot.name = "FacingPivot"
	add_child(_facing_pivot)

	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	_facing_pivot.add_child(_pivot)

	var binding: Dictionary = GameData.get_model_binding(hero_id) if GameData != null else {}
	var glb_path: String = str(binding.get("path", ""))
	var bind_height: float = float(binding.get("height", 2.2))
	var yaw_deg: float = float(binding.get("yaw", 0.0))
	_clips_map = (binding.get("clips", {}) as Dictionary).duplicate()

	if glb_path != "" and ResourceLoader.exists(glb_path):
		var packed: PackedScene = null
		if GameData != null and GameData.preloaded.has(glb_path):
			packed = GameData.preloaded[glb_path] as PackedScene
		if packed == null:
			packed = load(glb_path) as PackedScene
		if packed != null:
			var inst: Node = packed.instantiate()
			if inst != null:
				_pivot.add_child(inst)
				loaded_real_glb = true
	if not loaded_real_glb:
		_build_procedural_fallback()

	_cached_meshes.clear()
	_collect_meshes(_pivot, _cached_meshes)

	var st_sh: Shader = _get_status_overlay_shader()
	if st_sh != null:
		_status_overlay_mat = ShaderMaterial.new()
		_status_overlay_mat.shader = st_sh
		_status_overlay_mat.set_shader_parameter("status_kind", _status_kind)
		_status_overlay_mat.set_shader_parameter("flash_weight", 0.0)
	_flash_weight = 0.0
	_overlay_attached = false
	_sync_overlay_attachment()

	var star_scales: Array[float] = star_scales_cfg()
	var star_mult: float = star_scales[clampi(star - 1, 0, star_scales.size() - 1)]
	resolved_height = bind_height * HERO_SCALE * model_scale_mult() * star_mult
	_base_resolved_height = resolved_height
	is_boss_unit = false
	_normalize_pivot_bounds(resolved_height)
	_apply_facing(side, yaw_deg)

	_anim_player = _find_animation_player(_pivot)
	if _anim_player != null:
		_configure_animation_loops()
		if not _anim_player.animation_finished.is_connected(_on_animation_finished):
			_anim_player.animation_finished.connect(_on_animation_finished)

	_build_contact_shadow(star_mult)
	set_team_ring(side)
	if star >= 3:
		_find_head_bone()
		_build_star_crown()


static func _get_status_overlay_shader() -> Shader:
	if _status_overlay_shader == null and ResourceLoader.exists(SH_STATUS_OVERLAY):
		_status_overlay_shader = load(SH_STATUS_OVERLAY) as Shader
	return _status_overlay_shader


static func _get_aura_ring_shader() -> Shader:
	if _aura_ring_shader == null and ResourceLoader.exists(SH_AURA_RING):
		_aura_ring_shader = load(SH_AURA_RING) as Shader
	return _aura_ring_shader


static func _get_unit_dissolve_shader() -> Shader:
	if _unit_dissolve_shader == null and ResourceLoader.exists(SH_UNIT_DISSOLVE):
		_unit_dissolve_shader = load(SH_UNIT_DISSOLVE) as Shader
	return _unit_dissolve_shader


static func clear_cached_shaders() -> void:
	_enemy_core_shader = null
	_status_overlay_shader = null
	_aura_ring_shader = null
	_unit_dissolve_shader = null
	_contact_shadow_tex = null
	_contact_shadow_mat = null


static func refresh_shared_materials() -> void:
	if _contact_shadow_mat != null:
		var alpha_cfg: float = 0.42
		if GameData != null:
			var pres: Dictionary = GameData.presentation()
			var juice_var: Variant = pres.get("juice", {})
			if juice_var is Dictionary:
				alpha_cfg = clampf(float((juice_var as Dictionary).get("contactShadowAlpha", 0.42)), 0.0, 1.0)
		_contact_shadow_mat.albedo_color = Color(1.0, 1.0, 1.0, alpha_cfg)
	if _status_overlay_shader == null and ResourceLoader.exists(SH_STATUS_OVERLAY):
		_status_overlay_shader = load(SH_STATUS_OVERLAY) as Shader
	if _aura_ring_shader == null and ResourceLoader.exists(SH_AURA_RING):
		_aura_ring_shader = load(SH_AURA_RING) as Shader
	if _unit_dissolve_shader == null and ResourceLoader.exists(SH_UNIT_DISSOLVE):
		_unit_dissolve_shader = load(SH_UNIT_DISSOLVE) as Shader


static func star_scales_cfg() -> Array[float]:
	var out: Array[float] = [STAR_SCALES[0], STAR_SCALES[1], STAR_SCALES[2]]
	if GameData != null:
		var pres: Dictionary = GameData.content.get("presentation", {}) as Dictionary
		var juice: Dictionary = pres.get("juice", {}) as Dictionary
		var arr_var: Variant = juice.get("starScales", null)
		if arr_var is Array:
			var arr: Array = arr_var as Array
			if arr.size() >= 3:
				out[0] = float(arr[0])
				out[1] = float(arr[1])
				out[2] = float(arr[2])
	return out


static func model_scale_mult() -> float:
	if GameData == null:
		return 1.0
	var pres: Dictionary = GameData.content.get("presentation", {}) as Dictionary
	var form: Dictionary = pres.get("formation", {}) as Dictionary
	var ms: float = float(form.get("modelScale", 0.88))
	return clampf(ms / 0.88, 0.5, 2.0)


static func _get_contact_shadow_mat() -> StandardMaterial3D:
	var alpha_cfg: float = 0.42
	if GameData != null:
		var pres: Dictionary = GameData.content.get("presentation", {}) as Dictionary
		var juice: Dictionary = pres.get("juice", {}) as Dictionary
		alpha_cfg = clampf(float(juice.get("contactShadowAlpha", 0.42)), 0.0, 1.0)
	if _contact_shadow_tex == null:
		var sz: int = 64
		var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		var half_s: float = float(sz - 1) * 0.5
		for py: int in range(sz):
			for px: int in range(sz):
				var dx: float = (float(px) - half_s) / half_s
				var dy: float = (float(py) - half_s) / half_s
				var dist: float = sqrt(dx * dx + dy * dy)
				var a: float = pow(clampf(1.0 - dist, 0.0, 1.0), 1.65)
				img.set_pixel(px, py, Color(0.02, 0.02, 0.05, a))
		_contact_shadow_tex = ImageTexture.create_from_image(img)
	if _contact_shadow_mat == null:
		_contact_shadow_mat = StandardMaterial3D.new()
		_contact_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_contact_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_contact_shadow_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_contact_shadow_mat.albedo_texture = _contact_shadow_tex
	_contact_shadow_mat.albedo_color = Color(1.0, 1.0, 1.0, alpha_cfg)
	return _contact_shadow_mat


func _build_contact_shadow(star_mult: float) -> void:
	var enabled: bool = true
	if GameData != null:
		var pres: Dictionary = GameData.content.get("presentation", {}) as Dictionary
		var juice: Dictionary = pres.get("juice", {}) as Dictionary
		enabled = bool(juice.get("contactShadowEnabled", true))
	if not enabled:
		return
	_contact_shadow = MeshInstance3D.new()
	_contact_shadow.name = "ContactShadow"
	var qm: QuadMesh = QuadMesh.new()
	var s_dim: float = 1.44 * star_mult
	qm.size = Vector2(s_dim, s_dim)
	_contact_shadow.mesh = qm
	_contact_shadow.rotation_degrees.x = -90.0
	_contact_shadow.position = Vector3(0.0, 0.02, 0.0)
	_contact_shadow.material_override = _get_contact_shadow_mat()
	add_child(_contact_shadow)


func set_feet_ring_external(enabled: bool) -> void:
	_feet_ring_external = enabled


func _process(delta: float) -> void:
	if _dying:
		return
	_crown_t += delta
	if _aura_ring_mat != null and _ring_mesh != null and is_instance_valid(_ring_mesh) and _ring_mesh.visible:
		var is_qa: bool = (QA != null and QA.active)
		var next_phase: float = 0.0 if is_qa else _crown_t
		var min_step: float = 0.032 if _current_state == "idle" else 0.0001
		if _aura_last_phase < 0.0 or (not is_qa and absf(next_phase - _aura_last_phase) >= min_step) or (is_qa and absf(next_phase - _aura_last_phase) > 0.0001):
			_aura_last_phase = next_phase
			_aura_ring_mat.set_shader_parameter("phase_sec", next_phase)
	if _crown_piv != null and is_instance_valid(_crown_piv) and _crown_piv.visible:
		_update_crown_base_pos()
		var facing_yaw: float = _facing_pivot.rotation.y if (_facing_pivot != null and is_instance_valid(_facing_pivot)) else 0.0
		var bob: float = sin(_crown_t * 3.0) * 0.04
		_crown_piv.rotation.y = facing_yaw + sin(_crown_t * 1.25) * 0.14
		_crown_piv.position = Vector3(_crown_base_pos.x, _crown_base_pos.y + bob, _crown_base_pos.z)
		if _crown_ring_mi != null and is_instance_valid(_crown_ring_mi):
			_crown_ring_mi.rotation.y = -_crown_t * 1.35
	if not _feet_ring_external and feet_rune_ring != null and is_instance_valid(feet_rune_ring) and feet_rune_ring.visible:
		feet_rune_ring.rotation.y = -_crown_t * 1.4


static func boss_visual_scale() -> float:
	if GameData == null:
		return 1.45
	var camp: Dictionary = GameData.meta().get("campaign", {}) as Dictionary
	var boss: Dictionary = camp.get("boss", {}) as Dictionary
	return float(boss.get("visualScale", 1.45))


func set_boss_mode(enabled: bool) -> void:
	if is_boss_unit == enabled:
		return
	is_boss_unit = enabled
	var mult: float = boss_visual_scale() if enabled else 1.0
	resolved_height = _base_resolved_height * mult
	if _facing_pivot != null and is_instance_valid(_facing_pivot):
		_facing_pivot.scale = Vector3.ONE * mult
	var star_scales: Array[float] = star_scales_cfg()
	var ring_s: float = star_scales[clampi(star - 1, 0, star_scales.size() - 1)] * mult
	if _ring_mesh != null and is_instance_valid(_ring_mesh):
		_ring_mesh.scale = Vector3(ring_s, 1.0, ring_s)
	if feet_rune_ring != null and is_instance_valid(feet_rune_ring):
		feet_rune_ring.scale = Vector3(ring_s, 0.18, ring_s)
	if _contact_shadow != null and is_instance_valid(_contact_shadow):
		_contact_shadow.scale = Vector3.ONE * mult
	if _crown_piv != null and is_instance_valid(_crown_piv):
		_crown_base_pos = _compute_target_crown_pos()
		_crown_base_y = _crown_base_pos.y
		_crown_piv.position = _crown_base_pos
		if _facing_pivot != null and is_instance_valid(_facing_pivot):
			_crown_piv.rotation.y = _facing_pivot.rotation.y
		_crown_piv.scale = Vector3.ONE * (1.28 if enabled else 1.0)


func setup_structure(struct_key: String, p_side: int, default_height: float = 4.2) -> void:
	hero_id = struct_key
	side = p_side
	star = 1
	_clear_children()

	_facing_pivot = Node3D.new()
	_facing_pivot.name = "FacingPivot"
	add_child(_facing_pivot)

	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	_facing_pivot.add_child(_pivot)

	var structs: Dictionary = GameData.model_bindings.get("structures", {}) as Dictionary if GameData != null else {}
	var binding: Dictionary = structs.get(struct_key, {}) as Dictionary
	var glb_path: String = str(binding.get("path", ""))
	var target_h: float = float(binding.get("height", default_height))

	if glb_path != "" and ResourceLoader.exists(glb_path):
		var packed: PackedScene = null
		if GameData != null and GameData.preloaded.has(glb_path):
			packed = GameData.preloaded[glb_path] as PackedScene
		if packed == null:
			packed = load(glb_path) as PackedScene
		if packed != null:
			var inst: Node = packed.instantiate()
			if inst != null:
				_pivot.add_child(inst)
				loaded_real_glb = true

	if not loaded_real_glb:
		_build_structure_fallback(target_h, p_side)
	elif struct_key == "core" and p_side == 1:
		_tint_enemy_core_crimson()

	resolved_height = target_h
	_normalize_pivot_bounds(resolved_height)
	_facing_pivot.rotation.y = (PI / 2.0) if p_side == 0 else (-PI / 2.0)


func _tint_enemy_core_crimson() -> void:
	if _pivot == null:
		return
	if _enemy_core_shader == null:
		_enemy_core_shader = Shader.new()
		_enemy_core_shader.code = """shader_type spatial;
render_mode unshaded;
uniform sampler2D albedo_tex : source_color;
void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	float blue_excess = max(tex.b - tex.r, (tex.g + tex.b) * 0.5 - tex.r);
	float mask = smoothstep(0.05, 0.22, blue_excess);
	float lum = clamp(max(tex.b, tex.g), 0.25, 1.0);
	vec3 crimson = vec3(0.94 * lum, 0.22 * lum, 0.24 * lum) * 1.32;
	ALBEDO = mix(tex.rgb, crimson, mask);
}
"""
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(_pivot, meshes)
	for mi: MeshInstance3D in meshes:
		if mi.mesh == null:
			continue
		var surf_cnt: int = mi.mesh.get_surface_count()
		for s_idx: int in range(surf_cnt):
			var orig: Material = mi.get_active_material(s_idx)
			var mat_name: String = orig.resource_name.to_lower() if orig != null else ""
			if mat_name.contains("destroyed"):
				continue
			if orig is BaseMaterial3D:
				var bm: BaseMaterial3D = orig as BaseMaterial3D
				if bm.albedo_texture != null:
					var sm: ShaderMaterial = ShaderMaterial.new()
					sm.shader = _enemy_core_shader
					sm.set_shader_parameter("albedo_tex", bm.albedo_texture)
					mi.set_surface_override_material(s_idx, sm)
				else:
					var red_mat: BaseMaterial3D = bm.duplicate() as BaseMaterial3D
					red_mat.albedo_color = Color("#EF4444")
					red_mat.emission_enabled = true
					red_mat.emission = Color("#EF4444")
					red_mat.emission_energy_multiplier = 1.2
					mi.set_surface_override_material(s_idx, red_mat)


func set_team_ring(p_side: int) -> void:
	side = p_side
	if _ring_mesh == null or not is_instance_valid(_ring_mesh):
		_ring_mesh = MeshInstance3D.new()
		_ring_mesh.name = "TeamRing"
		var pm: PlaneMesh = PlaneMesh.new()
		pm.size = Vector2(1.82, 1.82)
		_ring_mesh.mesh = pm
		_ring_mesh.position = Vector3(0.0, 0.032, 0.0)
		add_child(_ring_mesh)

	var fb_team: Color = Color("#38BDF8") if side == 0 else Color("#FB7185")
	var team_col: Color = fb_team
	var aura_int: float = 1.28
	if GameData != null:
		var vfx_d: Dictionary = GameData.vfx_cfg()
		var raw_team: Variant = vfx_d.get("ally", "#38BDF8") if side == 0 else vfx_d.get("enemy", "#FB7185")
		team_col = VfxPool.parse_admin_color(raw_team, fb_team)
		var pres: Dictionary = GameData.presentation()
		var juice_var: Variant = pres.get("juice", {})
		if juice_var is Dictionary:
			aura_int = clampf(float((juice_var as Dictionary).get("unitAuraIntensity", 1.28)), 0.25, 3.0)

	var pal: Dictionary = VfxPool.hero_palette(hero_id)
	var acc_col: Color = pal.get("accent", team_col) as Color
	var is_guard: int = 1 if str(pal.get("role", "")) == "guardian" else 0

	var ar_sh: Shader = _get_aura_ring_shader()
	if ar_sh != null:
		if _aura_ring_mat == null:
			_aura_ring_mat = ShaderMaterial.new()
		_aura_ring_mat.shader = ar_sh
		_aura_ring_mat.set_shader_parameter("team_color", team_col)
		_aura_ring_mat.set_shader_parameter("accent_color", acc_col)
		_aura_ring_mat.set_shader_parameter("star_tier", star)
		_aura_ring_mat.set_shader_parameter("is_guardian", is_guard)
		_aura_ring_mat.set_shader_parameter("phase_sec", 0.0 if (QA != null and QA.active) else _crown_t)
		_aura_ring_mat.set_shader_parameter("intensity", aura_int)
		_ring_mesh.material_override = _aura_ring_mat
	else:
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(team_col.r, team_col.g, team_col.b, 0.72)
		_ring_mesh.material_override = mat

	var star_scales: Array[float] = star_scales_cfg()
	var mult: float = boss_visual_scale() if is_boss_unit else 1.0
	var ring_s: float = star_scales[clampi(star - 1, 0, star_scales.size() - 1)] * mult
	_ring_mesh.scale = Vector3(ring_s, 1.0, ring_s)


func _find_head_bone() -> void:
	_head_skel = null
	_head_bone_idx = -1
	if _pivot == null:
		return
	var skels: Array[Node] = _pivot.find_children("*", "Skeleton3D", true, false)
	var neck_skel: Skeleton3D = null
	var neck_idx: int = -1
	for s_node: Node in skels:
		var skel: Skeleton3D = s_node as Skeleton3D
		if skel == null:
			continue
		for b: int in range(skel.get_bone_count()):
			var bname: String = skel.get_bone_name(b).to_lower()
			if bname.contains("buffbone") or bname.contains("overhead") or bname.contains("end"):
				continue
			if bname == "head" or bname == "c_head" or bname.ends_with("_head"):
				_head_skel = skel
				_head_bone_idx = b
				return
			if bname.contains("head") and _head_bone_idx < 0:
				_head_skel = skel
				_head_bone_idx = b
			elif bname.contains("neck") and neck_idx < 0:
				neck_skel = skel
				neck_idx = b
	if _head_bone_idx < 0 and neck_idx >= 0:
		_head_skel = neck_skel
		_head_bone_idx = neck_idx


func _compute_target_crown_pos() -> Vector3:
	var scale_mult: float = boss_visual_scale() if is_boss_unit else 1.0
	var hover_off: float = 0.24 * scale_mult
	if _head_skel != null and is_instance_valid(_head_skel) and _head_bone_idx >= 0:
		var bone_origin: Vector3 = _head_skel.get_bone_global_pose(_head_bone_idx).origin
		var head_local: Vector3 = (
			global_transform.affine_inverse() * (_head_skel.global_transform * bone_origin)
			if is_inside_tree()
			else _local_transform_to(_head_skel, self) * bone_origin
		)
		if head_local.y > 0.1:
			var horiz: Vector2 = Vector2(head_local.x, head_local.z).limit_length(0.45)
			return Vector3(horiz.x, head_local.y + hover_off, horiz.y)
	return Vector3(0.0, resolved_height * 0.78 + 0.12, 0.0)


func _compute_target_crown_y() -> float:
	return _compute_target_crown_pos().y


func _update_crown_base_pos() -> void:
	if _current_state == "death":
		return
	_crown_base_pos = _compute_target_crown_pos()
	_crown_base_y = _crown_base_pos.y


func _build_star_crown() -> void:
	_crown_base_pos = _compute_target_crown_pos()
	_crown_base_y = _crown_base_pos.y
	_crown_piv = Node3D.new()
	_crown_piv.name = "StarCrownPivot"
	_crown_piv.position = _crown_base_pos
	if _facing_pivot != null and is_instance_valid(_facing_pivot):
		_crown_piv.rotation.y = _facing_pivot.rotation.y
	add_child(_crown_piv)

	var gold_mat: StandardMaterial3D = StandardMaterial3D.new()
	gold_mat.albedo_color = Color("#FACC15")
	gold_mat.emission_enabled = true
	gold_mat.emission = Color("#F59E0B")
	gold_mat.emission_energy_multiplier = 1.65
	gold_mat.metallic = 0.78
	gold_mat.roughness = 0.16

	var jewel_mat: StandardMaterial3D = StandardMaterial3D.new()
	jewel_mat.albedo_color = Color("#FEF9C3")
	jewel_mat.emission_enabled = true
	jewel_mat.emission = Color("#38BDF8") if side == 0 else Color("#FB7185")
	jewel_mat.emission_energy_multiplier = 2.1
	jewel_mat.metallic = 0.35
	jewel_mat.roughness = 0.14

	var ring_piv: Node3D = Node3D.new()
	ring_piv.name = "CrownHaloRing"
	_crown_piv.add_child(ring_piv)
	_crown_ring_mi = ring_piv

	# Sleek sculpted golden circlet halo
	var halo: MeshInstance3D = MeshInstance3D.new()
	var halo_tm: TorusMesh = TorusMesh.new()
	halo_tm.inner_radius = 0.215
	halo_tm.outer_radius = 0.242
	halo_tm.rings = 24
	halo_tm.ring_segments = 8
	halo.mesh = halo_tm
	halo.scale = Vector3(1.0, 0.16, 1.0)
	halo.material_override = gold_mat
	ring_piv.add_child(halo)

	# 5 slender upward-swept sculpted royal crown spires along front coronet arc
	var arc_angles: Array[float] = [-1.04, -0.52, 0.0, 0.52, 1.04]
	var spire_heights: Array[float] = [0.12, 0.17, 0.23, 0.17, 0.12]
	for ai: int in range(arc_angles.size()):
		var theta: float = arc_angles[ai]
		var sh: float = spire_heights[ai]
		var is_center: bool = (ai == 2)
		var spire_cm: CylinderMesh = CylinderMesh.new()
		spire_cm.radial_segments = 4
		spire_cm.bottom_radius = 0.036 if is_center else 0.028
		spire_cm.top_radius = 0.003
		spire_cm.height = sh

		var spire: MeshInstance3D = MeshInstance3D.new()
		spire.mesh = spire_cm
		var arc_r: float = 0.23
		spire.position = Vector3(sin(theta) * arc_r, sh * 0.48, cos(theta) * arc_r)
		var flare: float = 0.22
		spire.rotation = Vector3(cos(theta) * flare, theta, -sin(theta) * flare)
		spire.material_override = gold_mat
		_crown_piv.add_child(spire)

		if is_center:
			var star_tip: MeshInstance3D = MeshInstance3D.new()
			var st_sm: SphereMesh = SphereMesh.new()
			st_sm.radial_segments = 4
			st_sm.rings = 2
			st_sm.radius = 0.030
			st_sm.height = 0.068
			star_tip.mesh = st_sm
			star_tip.position = Vector3(0.0, sh + 0.02, arc_r + 0.045)
			star_tip.material_override = jewel_mat
			_crown_piv.add_child(star_tip)


func _build_feet_rune_ring() -> void:
	feet_rune_ring = MeshInstance3D.new()
	feet_rune_ring.name = "GoldRuneRing" if star >= 3 else "SilverRuneRing"
	var gtm: TorusMesh = TorusMesh.new()
	gtm.inner_radius = 0.68
	gtm.outer_radius = 0.76
	gtm.rings = 24
	gtm.ring_segments = 8
	feet_rune_ring.mesh = gtm
	var star_scales: Array[float] = star_scales_cfg()
	var ring_s: float = star_scales[clampi(star - 1, 0, star_scales.size() - 1)]
	feet_rune_ring.scale = Vector3(ring_s, 0.18, ring_s)
	feet_rune_ring.position = Vector3(0.0, 0.036, 0.0)
	var gmat: StandardMaterial3D = StandardMaterial3D.new()
	if star >= 3:
		var aura_int: float = 1.9
		if GameData != null:
			var pres_d: Dictionary = GameData.content.get("presentation", {}) as Dictionary
			var juice_d: Dictionary = pres_d.get("juice", {}) as Dictionary
			aura_int = float(juice_d.get("star3AuraIntensity", 1.9))
		gmat.albedo_color = Color(0.98, 0.80, 0.08, 0.78)
		gmat.emission = Color("#FACC15")
		gmat.emission_energy_multiplier = aura_int
		var d_mesh: SphereMesh = SphereMesh.new()
		d_mesh.radial_segments = 4
		d_mesh.rings = 2
		d_mesh.radius = 0.065
		d_mesh.height = 0.15
		for di: int in range(4):
			var dang: float = float(di) * (TAU / 4.0)
			var node_gem: MeshInstance3D = MeshInstance3D.new()
			node_gem.mesh = d_mesh
			node_gem.position = Vector3(cos(dang) * 0.72, 0.05, sin(dang) * 0.72)
			node_gem.material_override = gmat
			feet_rune_ring.add_child(node_gem)
	else:
		gmat.albedo_color = Color(0.89, 0.91, 0.94, 0.72)
		gmat.emission = Color("#38BDF8")
		gmat.emission_energy_multiplier = 1.6
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.emission_enabled = true
	gmat.roughness = 0.25
	feet_rune_ring.material_override = gmat
	add_child(feet_rune_ring)


func set_status_kind(kind: int) -> void:
	var clamped: int = clampi(kind, 0, 4)
	if clamped == _status_kind:
		return
	_status_kind = clamped
	if _status_overlay_mat != null:
		_status_overlay_mat.set_shader_parameter("status_kind", _status_kind)
	_sync_overlay_attachment()


func _set_flash_weight(w: float) -> void:
	_flash_weight = clampf(w, 0.0, 1.0)
	if _status_overlay_mat != null:
		_status_overlay_mat.set_shader_parameter("flash_weight", _flash_weight)
	_sync_overlay_attachment()


func _sync_overlay_attachment() -> void:
	var should_attach: bool = (_status_kind != 0 or _flash_weight > 0.001) and _status_overlay_mat != null
	if should_attach == _overlay_attached:
		return
	_overlay_attached = should_attach
	var mat_to_set: Material = _status_overlay_mat if should_attach else null
	for mi: MeshInstance3D in _cached_meshes:
		if is_instance_valid(mi):
			mi.material_overlay = mat_to_set


func flash_rim(col: Color = Color("#FFFFFF"), duration: float = 0.16) -> void:
	if _pivot == null or not is_instance_valid(_pivot) or not is_inside_tree():
		return
	if _cached_meshes.is_empty():
		_collect_meshes(_pivot, _cached_meshes)
	if _cached_meshes.is_empty():
		return
	if _flash_tw != null and _flash_tw.is_valid():
		_flash_tw.kill()

	var reduce_flash: bool = false
	if Session != null:
		reduce_flash = bool(Session.get_settings().get("reduceFlash", false))
	var peak_weight: float = 0.48 if reduce_flash else 0.92
	var dur: float = maxf(0.04, duration)

	if _status_overlay_mat != null:
		var use_col: Color = col.lerp(Color("#FEF3C7"), 0.25) if col.is_equal_approx(Color.WHITE) else col
		_status_overlay_mat.set_shader_parameter("flash_color", use_col)
		_set_flash_weight(peak_weight)
		_flash_tw = create_tween()
		_flash_tw.tween_method(_set_flash_weight, peak_weight, 0.0, dur).set_ease(Tween.EASE_OUT)
		return

	var fmat: StandardMaterial3D = StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fmat.albedo_color = Color(col.r, col.g, col.b, peak_weight * 0.55)
	for mi: MeshInstance3D in _cached_meshes:
		if is_instance_valid(mi):
			mi.material_overlay = fmat
	_flash_tw = create_tween()
	_flash_tw.tween_property(fmat, "albedo_color:a", 0.0, dur).set_ease(Tween.EASE_OUT)
	_flash_tw.tween_callback(func() -> void:
		for mi: MeshInstance3D in _cached_meshes:
			if is_instance_valid(mi) and mi.material_overlay == fmat:
				mi.material_overlay = null
	)


func play_death_dissolve(edge_col: Color, duration: float = 0.65, edge_glow: float = 2.2) -> void:
	_dying = true
	if _flash_tw != null and _flash_tw.is_valid():
		_flash_tw.kill()
	_flash_tw = null
	if _dissolve_tw != null and _dissolve_tw.is_valid():
		_dissolve_tw.kill()
	_dissolve_tw = null

	_status_kind = 0
	_flash_weight = 0.0
	_sync_overlay_attachment()

	if _ring_mesh != null and is_instance_valid(_ring_mesh):
		_ring_mesh.visible = false
	if _contact_shadow != null and is_instance_valid(_contact_shadow):
		_contact_shadow.visible = false
	if _crown_piv != null and is_instance_valid(_crown_piv):
		_crown_piv.visible = false
	if feet_rune_ring != null and is_instance_valid(feet_rune_ring):
		feet_rune_ring.visible = false

	if _cached_meshes.is_empty() and _pivot != null and is_instance_valid(_pivot):
		_collect_meshes(_pivot, _cached_meshes)

	var dur: float = maxf(0.10, duration)
	var d_sh: Shader = _get_unit_dissolve_shader()
	if d_sh == null or _cached_meshes.is_empty():
		if is_inside_tree():
			_dissolve_tw = create_tween()
			_dissolve_tw.tween_property(self, "scale", Vector3(0.05, 0.05, 0.05), dur).set_ease(Tween.EASE_IN)
		return

	var eff_edge_col: Color = Color(edge_col.r, edge_col.g, edge_col.b, 1.0)
	var eff_glow: float = clampf(edge_glow, 0.0, 6.0)
	var dissolve_mats: Array[ShaderMaterial] = []
	for mi: MeshInstance3D in _cached_meshes:
		if not is_instance_valid(mi) or mi.mesh == null:
			continue
		mi.material_overlay = null
		var surf_cnt: int = mi.mesh.get_surface_count()
		var per_surf_mats: Array[ShaderMaterial] = []
		for s_idx: int in range(surf_cnt):
			var orig: Material = mi.get_active_material(s_idx)
			var dmat: ShaderMaterial = ShaderMaterial.new()
			dmat.shader = d_sh
			var use_albedo_col: Color = Color.WHITE
			if orig is BaseMaterial3D:
				var bm: BaseMaterial3D = orig as BaseMaterial3D
				if bm.albedo_texture != null:
					dmat.set_shader_parameter("albedo_tex", bm.albedo_texture)
				use_albedo_col = bm.albedo_color
			elif orig is ShaderMaterial:
				var osm: ShaderMaterial = orig as ShaderMaterial
				var otex: Variant = osm.get_shader_parameter("albedo_tex")
				if otex is Texture2D:
					dmat.set_shader_parameter("albedo_tex", otex)
			dmat.set_shader_parameter("albedo_color", use_albedo_col)
			dmat.set_shader_parameter("dissolve_amount", 0.0)
			dmat.set_shader_parameter("edge_color", eff_edge_col)
			dmat.set_shader_parameter("edge_width", 0.08)
			dmat.set_shader_parameter("edge_emission", eff_glow)
			per_surf_mats.append(dmat)
			dissolve_mats.append(dmat)
		mi.material_override = null
		for s_idx2: int in range(per_surf_mats.size()):
			mi.set_surface_override_material(s_idx2, per_surf_mats[s_idx2])

	if dissolve_mats.is_empty():
		return
	if not is_inside_tree():
		for dm_snap: ShaderMaterial in dissolve_mats:
			dm_snap.set_shader_parameter("dissolve_amount", 1.0)
		return
	_dissolve_tw = create_tween()
	_dissolve_tw.tween_method(func(v: float) -> void:
		for dm_i: ShaderMaterial in dissolve_mats:
			dm_i.set_shader_parameter("dissolve_amount", v)
	, 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func get_clip_length(state: String) -> float:
	if _anim_player == null:
		return 0.0
	var map_key: String = "walk" if state == "move" else state
	var desired: String = str(_clips_map.get(map_key, state))
	var clip: String = _resolve_clip(desired, state)
	if clip != "" and _anim_player.has_animation(clip):
		var anim: Animation = _anim_player.get_animation(clip)
		if anim != null:
			return anim.length
	return 0.0


func play_state(state: String) -> void:
	_current_state = state
	if _anim_player == null:
		return
	var map_key: String = "walk" if state == "move" else state
	var desired: String = str(_clips_map.get(map_key, state))
	var clip: String = _resolve_clip(desired, state)
	if clip == "":
		if not unresolved_clips.has("%s:%s(%s)" % [hero_id, state, desired]):
			unresolved_clips.append("%s:%s(%s)" % [hero_id, state, desired])
		return
	if state == "idle" or state == "move" or state == "stunned":
		_loop_state = state
		if _anim_player.current_animation == clip and _anim_player.is_playing():
			return
	_anim_player.play(clip, 0.12)


func _on_animation_finished(_anim_name: StringName) -> void:
	if _current_state == "attack" or _current_state == "cast" or _current_state == "spawn":
		play_state(_loop_state)


func _configure_animation_loops() -> void:
	if _anim_player == null:
		return
	for state_key: String in ["idle", "move", "stunned"]:
		var map_key: String = "walk" if state_key == "move" else state_key
		var desired: String = str(_clips_map.get(map_key, state_key))
		var clip: String = _resolve_clip(desired, state_key)
		if clip != "" and _anim_player.has_animation(clip):
			var anim: Animation = _anim_player.get_animation(clip)
			if anim != null:
				anim.loop_mode = Animation.LOOP_LINEAR
	for oneshot_key: String in ["attack", "cast", "spawn", "death"]:
		var desired: String = str(_clips_map.get(oneshot_key, oneshot_key))
		var clip: String = _resolve_clip(desired, oneshot_key)
		if clip != "" and _anim_player.has_animation(clip):
			var anim: Animation = _anim_player.get_animation(clip)
			if anim != null:
				anim.loop_mode = Animation.LOOP_NONE


func _resolve_clip(desired_name: String, state: String) -> String:
	if _anim_player == null:
		return ""
	if desired_name != "" and _anim_player.has_animation(desired_name):
		return desired_name
	var all_clips: PackedStringArray = _anim_player.get_animation_list()
	if desired_name != "":
		var desired_lc: String = desired_name.to_lower()
		for c: String in all_clips:
			if c.to_lower() == desired_lc:
				return c
	var keywords: PackedStringArray
	match state:
		"move":
			keywords = PackedStringArray(["run", "walk", "move"])
		"attack":
			keywords = PackedStringArray(["attack", "hit", "crit"])
		"cast":
			keywords = PackedStringArray(["spell", "cast", "skill"])
		"death":
			keywords = PackedStringArray(["death", "die"])
		"spawn":
			keywords = PackedStringArray(["respawn", "spawn", "idle"])
		_:
			keywords = PackedStringArray(["idle", "stand"])
	for kw: String in keywords:
		for c: String in all_clips:
			if c.to_lower().contains(kw):
				return c
	return ""


func _apply_facing(p_side: int, yaw_deg: float) -> void:
	if _facing_pivot == null:
		return
	var base_yaw: float = (PI / 2.0) if p_side == 0 else (-PI / 2.0)
	_facing_pivot.rotation.y = base_yaw + deg_to_rad(yaw_deg)


func _normalize_pivot_bounds(target_height: float) -> void:
	var combined: AABB = AABB()
	var has_bounds: bool = false
	var meshes: Array[MeshInstance3D] = _cached_meshes
	if meshes.is_empty():
		_collect_meshes(_pivot, meshes)
	for mi: MeshInstance3D in meshes:
		if mi.mesh == null:
			continue
		var local_box: AABB = mi.mesh.get_aabb()
		if local_box.size.length_squared() < 0.00001:
			continue
		var xform: Transform3D = _local_transform_to(mi, _pivot)
		var world_box: AABB = xform * local_box
		if not has_bounds:
			combined = world_box
			has_bounds = true
		else:
			combined = combined.merge(world_box)
	if not has_bounds:
		return
	var raw_h: float = maxf(0.1, combined.size.y)
	var s: float = target_height / raw_h
	_pivot.scale = Vector3.ONE * s
	var cx: float = combined.position.x + combined.size.x * 0.5
	var cz: float = combined.position.z + combined.size.z * 0.5
	_pivot.position = Vector3(-cx * s, -combined.position.y * s, -cz * s)


func _collect_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		out.append(node as MeshInstance3D)
	for child: Node in node.get_children():
		_collect_meshes(child, out)


func _local_transform_to(node: Node3D, ancestor: Node3D) -> Transform3D:
	var xform: Transform3D = Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur != ancestor:
		if cur is Node3D:
			xform = (cur as Node3D).transform * xform
		cur = cur.get_parent()
	return xform


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child: Node in node.get_children():
		var found: AnimationPlayer = _find_animation_player(child)
		if found != null:
			return found
	return null


func _build_procedural_fallback() -> void:
	var origin_color: Color = Color("#8FD9ED")
	if GameData != null:
		var hero: Dictionary = GameData.get_hero(hero_id)
		var origin_id: String = str(hero.get("origin", "dawn"))
		var origin_cfg: Dictionary = GameData.traits_origins.get(origin_id, {}) as Dictionary
		origin_color = Color(str(origin_cfg.get("color", "#8FD9ED")))

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = origin_color
	mat.emission_enabled = true
	mat.emission = origin_color
	mat.emission_energy_multiplier = 0.15
	mat.roughness = 0.45

	var body: MeshInstance3D = MeshInstance3D.new()
	var cap: CapsuleMesh = CapsuleMesh.new()
	cap.radius = 0.35
	cap.height = 1.3
	body.mesh = cap
	body.position = Vector3(0.0, 0.65, 0.0)
	body.material_override = mat
	_pivot.add_child(body)

	var head: MeshInstance3D = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 0.28
	sph.height = 0.56
	head.mesh = sph
	head.position = Vector3(0.0, 1.5, 0.0)
	head.material_override = mat
	_pivot.add_child(head)

	var nose: MeshInstance3D = MeshInstance3D.new()
	var prism: PrismMesh = PrismMesh.new()
	prism.size = Vector3(0.18, 0.16, 0.24)
	nose.mesh = prism
	nose.position = Vector3(0.0, 1.48, 0.30)
	nose.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	nose.material_override = mat
	_pivot.add_child(nose)


func _build_structure_fallback(h: float, p_side: int) -> void:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	var col: Color = Color("#38BDF8") if p_side == 0 else Color("#FB7185")
	mat.albedo_color = Color("#334155")
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 0.35
	var mi: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.7
	cyl.bottom_radius = 1.05
	cyl.height = h
	mi.mesh = cyl
	mi.position = Vector3(0.0, h * 0.5, 0.0)
	mi.material_override = mat
	_pivot.add_child(mi)


func _clear_children() -> void:
	if _flash_tw != null and _flash_tw.is_valid():
		_flash_tw.kill()
	_flash_tw = null
	if _dissolve_tw != null and _dissolve_tw.is_valid():
		_dissolve_tw.kill()
	_dissolve_tw = null
	_dying = false
	_aura_last_phase = -1.0
	_cached_meshes.clear()
	_status_overlay_mat = null
	_flash_weight = 0.0
	_overlay_attached = false
	for ch: Node in get_children():
		ch.queue_free()
	_ring_mesh = null
	_aura_ring_mat = null
	_contact_shadow = null
	_crown_piv = null
	_crown_ring_mi = null
	feet_rune_ring = null
	_head_skel = null
	_head_bone_idx = -1
	_anim_player = null
	loaded_real_glb = false
	is_boss_unit = false

