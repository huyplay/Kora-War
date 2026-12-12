class_name StructureView
extends Node3D
## 3D Tower & Castle Core visual with floating rotating Arcane Turret Crystal,
## octagonal masonry plinths, bronze buttress ribs with emissive rune-channels,
## heraldic team side pennants, firing muzzle-flash recoil, siege hit shake,
## progressive smoke/fire battle-damage states, and collapse sequence.

const SH_CRYSTAL_CORE := "res://assets/shaders/vfx/crystal_core.gdshader"
const SH_TACTICAL_RETICLE := "res://assets/shaders/vfx/tactical_reticle.gdshader"
const SH_MOLTEN_CRATER := "res://assets/shaders/vfx/molten_crater.gdshader"
const BANNER_BLUE := "res://assets/textures/arena/arena-banner-blue.webp"
const BANNER_RED := "res://assets/textures/arena/arena-banner-red.webp"

var model: HeroModel
var hp_bar: HpBar3D
var vfx: VfxPool = null

var _struct_key: String = "tower"
var _collapsed: bool = false
var _half_damaged: bool = false
var _core_low_danger: bool = false
var _low_hp_danger: bool = false
var _side: int = 0
var _height: float = 4.2
var _last_hp: float = -1.0
var _time_acc: float = 0.0
var _halo_boost_t: float = 0.0
var _halo_angle: float = 0.0
var _astrolabe_angle: float = 0.0
var _dot_fct_cd: float = 0.0
var _dot_dmg_acc: float = 0.0

var _turret_orb: Node3D = null
var _orb_mat: StandardMaterial3D = null
var _orb_shader_mat: ShaderMaterial = null
var _halo_ring_a: MeshInstance3D = null
var _halo_ring_b: MeshInstance3D = null
var _core_astrolabe: Node3D = null
var _astrolabe_outer: Node3D = null
var _astrolabe_inner: Node3D = null
var _astrolabe_outer_mat: StandardMaterial3D = null
var _astrolabe_inner_mat: StandardMaterial3D = null
var _satellite_orbit: Node3D = null
var _core_satellites: Array[Node3D] = []
var _core_plinth: Node3D = null
var _buttress_root: Node3D = null
var _rune_channel_mat: StandardMaterial3D = null
var _banner_root: Node3D = null
var _banner_pennants: Array[MeshInstance3D] = []
var _base_ring: MeshInstance3D = null
var _ring_mat: StandardMaterial3D = null
var _emergency_ward_ring: MeshInstance3D = null
var _emergency_ward_mat: Material = null
var _smoke_particles: CPUParticles3D = null
var _fire_particles: CPUParticles3D = null
var _crater_node: Node3D = null
var _crack_node: Node3D = null
var _recoil_tw: Tween = null
var _rune_pulse_tw: Tween = null
var _collapse_tw: Tween = null

var _juice_cfg: Dictionary = {}
var _halo_speed: float = 1.4
var _astro_speed: float = 1.25
var _core_glow: float = 2.2
var _tower_rune_glow: float = 1.75
var _smoke_ratio: float = 0.68
var _crack_ratio: float = 0.50
var _core_danger_hp_ratio: float = 0.35
var _collapse_vfx_scale: float = 1.0
var _banners_enabled: bool = true


func _ready() -> void:
	_refresh_cached_config()
	if GameData != null and not GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.connect(_on_content_reloaded)


func _exit_tree() -> void:
	if _recoil_tw != null and _recoil_tw.is_valid():
		_recoil_tw.kill()
	if _rune_pulse_tw != null and _rune_pulse_tw.is_valid():
		_rune_pulse_tw.kill()
	if _collapse_tw != null and _collapse_tw.is_valid():
		_collapse_tw.kill()
	if GameData != null and GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.disconnect(_on_content_reloaded)


func _on_content_reloaded(_revision: int = -1) -> void:
	_refresh_cached_config()
	apply_config()


func _refresh_cached_config() -> void:
	_juice_cfg = _read_juice_cfg()
	_halo_speed = float(_juice_cfg.get("towerHaloSpeed", 1.4))
	_astro_speed = float(_juice_cfg.get("coreAstrolabeSpeed", 1.25))
	_core_glow = float(_juice_cfg.get("coreGlowEnergy", 2.2))
	_tower_rune_glow = float(_juice_cfg.get("towerRuneGlow", 1.75))
	_smoke_ratio = float(_juice_cfg.get("towerSmokeHpRatio", 0.68))
	_crack_ratio = float(_juice_cfg.get("towerCrackHpRatio", 0.50))
	_collapse_vfx_scale = clampf(float(_juice_cfg.get("collapseVfxScale", 1.0)), 0.4, 2.5)
	_banners_enabled = bool(_juice_cfg.get("towerBannersEnabled", true))
	_core_danger_hp_ratio = _resolve_core_danger_ratio(_juice_cfg)


func setup(struct_key: String, p_side: int, target_height: float, p_vfx: VfxPool) -> void:
	_struct_key = struct_key
	_side = p_side
	_height = target_height
	vfx = p_vfx
	_last_hp = -1.0
	_collapsed = false
	_half_damaged = false
	_core_low_danger = false
	_low_hp_danger = false
	_astrolabe_angle = 0.0
	_banner_pennants.clear()
	_core_satellites.clear()
	_core_astrolabe = null
	_astrolabe_outer = null
	_astrolabe_inner = null
	_astrolabe_outer_mat = null
	_astrolabe_inner_mat = null
	_satellite_orbit = null
	_emergency_ward_ring = null
	_emergency_ward_mat = null

	model = HeroModel.new()
	model.name = "Model"
	add_child(model)
	model.setup_structure(struct_key, p_side, target_height)

	var is_core: bool = (struct_key == "core")
	var team_col: Color = Color("#38BDF8") if p_side == 0 else Color("#EF4444")

	# Bastion Ground Aura Ring around Tower/Core masonry plinth base
	_base_ring = MeshInstance3D.new()
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = 1.82 if is_core else 1.18
	tm.outer_radius = 2.02 if is_core else 1.36
	_base_ring.mesh = tm
	_base_ring.scale = Vector3(1.0, 0.14, 1.0)
	_base_ring.position = Vector3(0.0, 0.035, 0.0)
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.albedo_color = Color(team_col.r, team_col.g, team_col.b, 0.62)
	_base_ring.material_override = _ring_mat
	add_child(_base_ring)

	if is_core:
		_emergency_ward_ring = MeshInstance3D.new()
		_emergency_ward_ring.name = "CoreEmergencyWardRing"
		var ward_pm: PlaneMesh = PlaneMesh.new()
		ward_pm.size = Vector2(5.1, 5.1)
		_emergency_ward_ring.mesh = ward_pm
		_emergency_ward_ring.position = Vector3(0.0, 0.042, 0.0)
		_emergency_ward_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_emergency_ward_ring.visible = false
		var ward_sh: Shader = load(SH_TACTICAL_RETICLE) as Shader if ResourceLoader.exists(SH_TACTICAL_RETICLE) else null
		if ward_sh != null:
			var wsm: ShaderMaterial = ShaderMaterial.new()
			wsm.shader = ward_sh
			wsm.set_shader_parameter("reticle_mode", 1)
			wsm.set_shader_parameter("reticle_color", Color(0.937, 0.267, 0.267, 0.76))
			wsm.set_shader_parameter("dir_sign", 0.0)
			wsm.set_shader_parameter("intensity", 1.65)
			_emergency_ward_mat = wsm
		else:
			var wfb: StandardMaterial3D = StandardMaterial3D.new()
			wfb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			wfb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			wfb.albedo_color = Color(0.937, 0.267, 0.267, 0.56)
			_emergency_ward_mat = wfb
		_emergency_ward_ring.material_override = _emergency_ward_mat
		add_child(_emergency_ward_ring)

	# Floating Rotating Faceted Bipyramid Crystal + 2 Tilted Counter-Rotating Arcane Halos
	_refresh_cached_config()
	var fresnel_p: float = float(_juice_cfg.get("crystalFresnelPower", 2.4))
	var pulse_spd: float = float(_juice_cfg.get("crystalPulseSpeed", 2.6))
	var core_glow: float = _core_glow
	var tower_rune_glow: float = _tower_rune_glow
	var banners_enabled: bool = _banners_enabled

	_turret_orb = Node3D.new()
	_turret_orb.name = "CrystalTurretOrb"
	_turret_orb.position = Vector3(0.0, target_height - 0.32, 0.0)
	add_child(_turret_orb)

	var orb_r: float = 0.44 if is_core else 0.32
	var cone_h: float = orb_r * 1.55
	var cone_m: CylinderMesh = CylinderMesh.new()
	cone_m.radial_segments = 6
	cone_m.top_radius = 0.0
	cone_m.bottom_radius = orb_r
	cone_m.height = cone_h

	var orb_sh: Shader = load(SH_CRYSTAL_CORE) as Shader if ResourceLoader.exists(SH_CRYSTAL_CORE) else null
	var use_mat: Material = null
	if orb_sh != null:
		_orb_shader_mat = ShaderMaterial.new()
		_orb_shader_mat.shader = orb_sh
		_orb_shader_mat.set_shader_parameter("core_color", team_col)
		_orb_shader_mat.set_shader_parameter("fresnel_power", fresnel_p)
		_orb_shader_mat.set_shader_parameter("pulse_speed", pulse_spd)
		_orb_shader_mat.set_shader_parameter("glow_energy", core_glow)
		use_mat = _orb_shader_mat
	else:
		_orb_mat = StandardMaterial3D.new()
		_orb_mat.albedo_color = team_col.lightened(0.25)
		_orb_mat.emission_enabled = true
		_orb_mat.emission = team_col
		_orb_mat.emission_energy_multiplier = core_glow
		use_mat = _orb_mat

	var top_cone: MeshInstance3D = MeshInstance3D.new()
	top_cone.mesh = cone_m
	top_cone.position = Vector3(0.0, cone_h * 0.5, 0.0)
	top_cone.material_override = use_mat
	_turret_orb.add_child(top_cone)

	var bot_cone: MeshInstance3D = MeshInstance3D.new()
	bot_cone.mesh = cone_m
	bot_cone.position = Vector3(0.0, -cone_h * 0.5, 0.0)
	bot_cone.rotation_degrees.x = 180.0
	bot_cone.material_override = use_mat
	_turret_orb.add_child(bot_cone)

	# Two tilted counter-rotating bronze/arcane halo rings around the crystal
	var halo_rad: float = orb_r * 1.68
	var h_tm: TorusMesh = TorusMesh.new()
	h_tm.inner_radius = halo_rad * 0.88
	h_tm.outer_radius = halo_rad
	h_tm.rings = 20
	h_tm.ring_segments = 6

	var halo_mat_a: StandardMaterial3D = StandardMaterial3D.new()
	halo_mat_a.albedo_color = Color("#B48046")
	halo_mat_a.metallic = 0.65
	halo_mat_a.roughness = 0.28
	halo_mat_a.emission_enabled = true
	halo_mat_a.emission = team_col
	halo_mat_a.emission_energy_multiplier = 0.75

	var halo_mat_b: StandardMaterial3D = StandardMaterial3D.new()
	halo_mat_b.albedo_color = team_col.lightened(0.2)
	halo_mat_b.emission_enabled = true
	halo_mat_b.emission = team_col
	halo_mat_b.emission_energy_multiplier = 1.65

	_halo_ring_a = MeshInstance3D.new()
	_halo_ring_a.mesh = h_tm
	_halo_ring_a.scale = Vector3(1.0, 0.28, 1.0)
	_halo_ring_a.rotation_degrees.z = 22.0
	_halo_ring_a.material_override = halo_mat_a
	_turret_orb.add_child(_halo_ring_a)

	_halo_ring_b = MeshInstance3D.new()
	_halo_ring_b.mesh = h_tm
	_halo_ring_b.scale = Vector3(1.16, 0.24, 1.16)
	_halo_ring_b.rotation_degrees.z = -22.0
	_halo_ring_b.material_override = halo_mat_b
	_turret_orb.add_child(_halo_ring_b)

	# Core Citadel Double-Gimbal Astrolabe Rings + 3 Orbiting Faceted Bipyramid Crystal Satellites
	if is_core:
		_build_core_astrolabe(target_height, team_col, core_glow, use_mat)

	# 8-sided stone & bronze collar masonry plinth on both Towers and Cores
	_build_masonry_plinth(is_core)

	# 4 vertical bronze buttress ribs + inset emissive team-colored masonry rune-channels
	_build_buttress_ribs_and_rune_channels(is_core, team_col, tower_rune_glow)

	# Bronze crossbar + 2 heraldic team side pennants on each Tower
	if not is_core and banners_enabled:
		_build_tower_banners(team_col)

	# Progressive Battle-Damage Smoke (<65% HP) & Siege Fire (<35% HP)
	_smoke_particles = _make_siege_particles(10, 1.1, Vector3(0, 1.8, 0), 0.22, Color(0.22, 0.20, 0.24, 0.78))
	_smoke_particles.position = Vector3(0.0, target_height * 0.58, 0.0)
	add_child(_smoke_particles)

	_fire_particles = _make_siege_particles(14, 0.65, Vector3(0, 2.4, 0), 0.16, Color("#F97316"))
	_fire_particles.position = Vector3(0.0, target_height * 0.42, 0.0)
	add_child(_fire_particles)

	hp_bar = HpBar3D.new()
	hp_bar.name = "HpBar"
	var bar_y: float = (target_height + 0.42) if is_core else (target_height + 0.34)
	var bar_x: float = (0.6 if p_side == 0 else -0.6) if is_core else 0.0
	hp_bar.position = Vector3(bar_x, bar_y, 0.0)
	add_child(hp_bar)
	hp_bar.setup(2.25 if is_core else 1.85, 0.20, p_side, 0)


func apply_config() -> void:
	_refresh_cached_config()
	var fresnel_p: float = float(_juice_cfg.get("crystalFresnelPower", 2.4))
	var pulse_spd: float = float(_juice_cfg.get("crystalPulseSpeed", 2.6))
	var core_glow: float = _core_glow
	var rune_glow: float = _tower_rune_glow
	var banners_enabled: bool = _banners_enabled
	var team_col: Color = Color("#38BDF8") if _side == 0 else Color("#EF4444")

	if not _collapsed:
		if _orb_shader_mat != null:
			_orb_shader_mat.set_shader_parameter("fresnel_power", fresnel_p)
			_orb_shader_mat.set_shader_parameter("pulse_speed", pulse_spd)
			if not _core_low_danger:
				_orb_shader_mat.set_shader_parameter("core_color", team_col)
				_orb_shader_mat.set_shader_parameter("glow_energy", core_glow)
		elif _orb_mat != null and not _core_low_danger:
			_orb_mat.albedo_color = team_col.lightened(0.25)
			_orb_mat.emission = team_col
			_orb_mat.emission_energy_multiplier = core_glow

		if _astrolabe_outer_mat != null and not _core_low_danger:
			_astrolabe_outer_mat.albedo_color = Color("#C89B4B")
			_astrolabe_outer_mat.emission = team_col.lerp(Color("#F59E0B"), 0.58)
			_astrolabe_outer_mat.emission_energy_multiplier = 0.46 * (core_glow / 2.2)

		if _astrolabe_inner_mat != null and not _core_low_danger:
			_astrolabe_inner_mat.albedo_color = team_col.lightened(0.24)
			_astrolabe_inner_mat.emission = team_col
			_astrolabe_inner_mat.emission_energy_multiplier = 0.84 * core_glow

	if _rune_channel_mat != null and not _collapsed:
		if not _low_hp_danger:
			_rune_channel_mat.albedo_color = team_col.lightened(0.26)
			_rune_channel_mat.emission = team_col
		_rune_channel_mat.emission_energy_multiplier = rune_glow

	if _struct_key == "tower":
		if _banner_root != null and is_instance_valid(_banner_root):
			_banner_root.visible = banners_enabled and not _collapsed
		elif banners_enabled and not _collapsed:
			_build_tower_banners(team_col)
	elif _struct_key == "core" and _emergency_ward_ring != null and is_instance_valid(_emergency_ward_ring):
		_emergency_ward_ring.visible = (not _collapsed and _core_low_danger)


func _process(delta: float) -> void:
	if _collapsed:
		return
	_time_acc += delta
	if _dot_fct_cd > 0.0:
		_dot_fct_cd = maxf(0.0, _dot_fct_cd - delta)
	var halo_spd: float = _halo_speed
	if _halo_boost_t > 0.0:
		_halo_boost_t = maxf(0.0, _halo_boost_t - delta)
		halo_spd *= 2.8
	_halo_angle += delta * halo_spd

	if _turret_orb != null:
		if _core_low_danger:
			_turret_orb.rotation.y = _time_acc * 5.2
			var pulse: float = 0.5 + 0.5 * sin(_time_acc * 9.0)
			var dcol: Color = Color("#EF4444").lerp(Color("#F97316"), pulse)
			if _orb_shader_mat != null:
				_orb_shader_mat.set_shader_parameter("core_color", dcol)
				_orb_shader_mat.set_shader_parameter("glow_energy", 2.8 + pulse * 1.4)
			elif _orb_mat != null:
				_orb_mat.albedo_color = dcol.lightened(0.2)
				_orb_mat.emission = dcol
				_orb_mat.emission_energy_multiplier = 2.6 + pulse * 1.4
		else:
			_turret_orb.rotation.y = _time_acc * 1.9
		_turret_orb.position.y = (_height - 0.32) + sin(_time_acc * 3.2) * 0.10
		if _halo_ring_a != null:
			_halo_ring_a.rotation.y = _halo_angle
		if _halo_ring_b != null:
			_halo_ring_b.rotation.y = -_halo_angle * 1.25

	if _core_astrolabe != null and _core_astrolabe.visible:
		var astro_spd: float = _astro_speed
		if _core_low_danger:
			astro_spd *= 2.85
		if _halo_boost_t > 0.0:
			astro_spd *= 1.75
		_astrolabe_angle += delta * astro_spd
		_core_astrolabe.position.y = (_height - 0.44) + sin(_time_acc * 2.6) * 0.06
		if _astrolabe_outer != null:
			_astrolabe_outer.basis = Basis.from_euler(Vector3(deg_to_rad(24.0), _astrolabe_angle * 0.28, deg_to_rad(14.0))) * Basis(Vector3.UP, _astrolabe_angle)
		if _astrolabe_inner != null:
			_astrolabe_inner.basis = Basis.from_euler(Vector3(deg_to_rad(-18.0), -_astrolabe_angle * 0.36, deg_to_rad(-32.0))) * Basis(Vector3.UP, -_astrolabe_angle * 1.35)
		if _satellite_orbit != null:
			_satellite_orbit.rotation.y = _astrolabe_angle * 0.82
		for si: int in range(_core_satellites.size()):
			var sat: Node3D = _core_satellites[si]
			if sat != null and is_instance_valid(sat):
				var phase_off: float = float(si) * (TAU / 3.0)
				sat.position.y = sin(_time_acc * 3.4 + phase_off) * 0.10
				sat.rotation.y = -_astrolabe_angle * 2.1 + phase_off
		if _core_low_danger:
			var a_pulse: float = 0.5 + 0.5 * sin(_time_acc * 9.0)
			var a_dcol: Color = Color("#EF4444").lerp(Color("#F97316"), a_pulse)
			var c_glow: float = _core_glow
			if _astrolabe_outer_mat != null:
				_astrolabe_outer_mat.emission = a_dcol
				_astrolabe_outer_mat.emission_energy_multiplier = (0.72 + 0.58 * a_pulse) * (c_glow / 2.2)
			if _astrolabe_inner_mat != null:
				_astrolabe_inner_mat.albedo_color = a_dcol.lightened(0.22)
				_astrolabe_inner_mat.emission = a_dcol
				_astrolabe_inner_mat.emission_energy_multiplier = c_glow * (1.05 + 0.48 * a_pulse)

	if _low_hp_danger and _rune_channel_mat != null:
		var pulse_active: bool = (_rune_pulse_tw != null and _rune_pulse_tw.is_running())
		if not pulse_active:
			var r_pulse: float = 0.5 + 0.5 * sin(_time_acc * 8.5)
			var team_base: Color = Color("#38BDF8") if _side == 0 else Color("#EF4444")
			var danger_col: Color = team_base.lerp(Color("#F97316"), 0.72 + 0.28 * r_pulse)
			_rune_channel_mat.albedo_color = danger_col.lightened(0.22)
			_rune_channel_mat.emission = danger_col
			_rune_channel_mat.emission_energy_multiplier = _tower_rune_glow * (1.12 + 0.36 * r_pulse)

	for pi_idx: int in range(_banner_pennants.size()):
		var pen: MeshInstance3D = _banner_pennants[pi_idx]
		if pen != null and is_instance_valid(pen):
			pen.rotation_degrees.x = -4.0 + sin(_time_acc * 2.6 + float(pi_idx) * 1.4) * 3.2

	if _core_low_danger and _emergency_ward_ring != null and is_instance_valid(_emergency_ward_ring) and _emergency_ward_ring.visible:
		var w_pulse: float = 0.5 + 0.5 * sin(_time_acc * 7.8)
		var w_sc: float = 1.0 + 0.055 * w_pulse
		_emergency_ward_ring.scale = Vector3(w_sc, 1.0, w_sc)
		if _emergency_ward_mat is ShaderMaterial:
			var wsm: ShaderMaterial = _emergency_ward_mat as ShaderMaterial
			var w_col: Color = Color("#EF4444").lerp(Color("#F97316"), 0.28 * w_pulse)
			w_col.a = 0.64 + 0.22 * w_pulse
			wsm.set_shader_parameter("reticle_color", w_col)
			wsm.set_shader_parameter("intensity", 1.50 + 0.65 * w_pulse)
		elif _emergency_ward_mat is StandardMaterial3D:
			(_emergency_ward_mat as StandardMaterial3D).albedo_color = Color(0.94, 0.24, 0.20, 0.45 + 0.22 * w_pulse)


func turret_muzzle_world_pos() -> Vector3:
	return global_position + Vector3(0.0, _height - 0.32, 0.0)


func play_fire_pulse() -> void:
	if _collapsed or _turret_orb == null:
		return
	var base_glow: float = _core_glow
	var rune_glow: float = _tower_rune_glow
	_halo_boost_t = 0.32
	_turret_orb.scale = Vector3.ONE * 1.48
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(_turret_orb, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _orb_shader_mat != null:
		_orb_shader_mat.set_shader_parameter("glow_energy", 5.5)
		tw.tween_method(func(v: float) -> void:
			if _orb_shader_mat != null:
				_orb_shader_mat.set_shader_parameter("glow_energy", v)
		, 5.5, base_glow, 0.22)
	elif _orb_mat != null:
		_orb_mat.emission_energy_multiplier = 5.5
		tw.tween_property(_orb_mat, "emission_energy_multiplier", base_glow, 0.22)

	if _rune_channel_mat != null:
		if _rune_pulse_tw != null and _rune_pulse_tw.is_valid():
			_rune_pulse_tw.kill()
		_rune_channel_mat.emission_energy_multiplier = 4.2
		_rune_pulse_tw = create_tween()
		_rune_pulse_tw.tween_property(_rune_channel_mat, "emission_energy_multiplier", rune_glow, 0.26).set_ease(Tween.EASE_OUT)

	if vfx != null:
		var team_c: Color = Color("#7DD3FC") if _side == 0 else Color("#FCA5A5")
		vfx.spawn_ring(global_position + Vector3(0.0, 0.05, 0.0), team_c, 1.35, 0.28)


static func _read_juice_cfg() -> Dictionary:
	if GameData == null:
		return {}
	var pres: Dictionary = GameData.presentation()
	var j: Variant = pres.get("juice", {})
	return j as Dictionary if j is Dictionary else {}


static func _combat_ui_cfg() -> Dictionary:
	if GameData == null:
		return {}
	if GameData.has_method("combat_ui"):
		return GameData.combat_ui()
	var pres: Dictionary = GameData.presentation()
	var cui: Variant = pres.get("combatUi", {})
	return cui as Dictionary if cui is Dictionary else {}


static func _resolve_core_danger_ratio(juice_dict: Dictionary) -> float:
	if juice_dict.has("coreDangerHpRatio"):
		return clampf(float(juice_dict.get("coreDangerHpRatio", 0.35)), 0.05, 0.85)
	var cui: Dictionary = _combat_ui_cfg()
	if cui.has("coreDangerHpRatio"):
		return clampf(float(cui.get("coreDangerHpRatio", 0.35)), 0.05, 0.85)
	return 0.35


static func _core_danger_ratio() -> float:
	return _resolve_core_danger_ratio(_read_juice_cfg())


func update_hp(hp: float, max_hp: float) -> void:
	if hp_bar != null:
		hp_bar.set_values(hp, max_hp, 0.0)

	if _last_hp > 0.0 and hp < _last_hp - 0.5:
		var drop: float = _last_hp - hp
		if drop >= 10.0 or hp <= 0.0:
			var dmg: int = maxi(1, int(round(drop)))
			_play_hit_recoil(dmg)
			_dot_dmg_acc = 0.0
		else:
			_dot_dmg_acc += drop
			if _dot_fct_cd <= 0.0 and _dot_dmg_acc >= 2.0:
				_play_hit_recoil(maxi(1, int(round(_dot_dmg_acc))))
				_dot_dmg_acc = 0.0
				_dot_fct_cd = 0.25
	_last_hp = hp

	var team_col: Color = Color("#38BDF8") if _side == 0 else Color("#EF4444")
	var tower_rune_glow: float = _tower_rune_glow

	if hp >= max_hp * 0.99 and (_half_damaged or _core_low_danger or _low_hp_danger or _collapsed):
		if _collapse_tw != null and _collapse_tw.is_valid():
			_collapse_tw.kill()
		_collapse_tw = null
		_collapsed = false
		_half_damaged = false
		_core_low_danger = false
		_low_hp_danger = false
		if model != null:
			model.position = Vector3.ZERO
			model.rotation = Vector3.ZERO
			model.scale = Vector3.ONE
		if _crack_node != null and is_instance_valid(_crack_node):
			_crack_node.visible = false
		if _crater_node != null and is_instance_valid(_crater_node):
			_crater_node.visible = false
		if _turret_orb != null:
			_turret_orb.visible = true
			_turret_orb.scale = Vector3.ONE
		if _core_astrolabe != null:
			_core_astrolabe.visible = true
		if _base_ring != null:
			_base_ring.visible = true
		if _emergency_ward_ring != null and is_instance_valid(_emergency_ward_ring):
			_emergency_ward_ring.visible = false
		if _ring_mat != null:
			_ring_mat.albedo_color = Color(team_col.r, team_col.g, team_col.b, 0.62)
		if _banner_root != null and is_instance_valid(_banner_root):
			_banner_root.visible = _banners_enabled
		if hp_bar != null:
			hp_bar.visible = true
		_restore_siege_particles()
		var base_glow: float = _core_glow
		if _orb_shader_mat != null:
			_orb_shader_mat.set_shader_parameter("core_color", team_col)
			_orb_shader_mat.set_shader_parameter("glow_energy", base_glow)
		elif _orb_mat != null:
			_orb_mat.albedo_color = team_col.lightened(0.25)
			_orb_mat.emission = team_col
			_orb_mat.emission_energy_multiplier = base_glow
		if _astrolabe_outer_mat != null:
			_astrolabe_outer_mat.albedo_color = Color("#C89B4B")
			_astrolabe_outer_mat.emission = team_col.lerp(Color("#F59E0B"), 0.58)
			_astrolabe_outer_mat.emission_energy_multiplier = 0.46 * (base_glow / 2.2)
		if _astrolabe_inner_mat != null:
			_astrolabe_inner_mat.albedo_color = team_col.lightened(0.24)
			_astrolabe_inner_mat.emission = team_col
			_astrolabe_inner_mat.emission_energy_multiplier = 0.84 * base_glow
		if _rune_channel_mat != null:
			_rune_channel_mat.albedo_color = team_col.lightened(0.26)
			_rune_channel_mat.emission = team_col
			_rune_channel_mat.emission_energy_multiplier = tower_rune_glow

	var smoke_ratio: float = _smoke_ratio
	var crack_ratio: float = _crack_ratio
	var core_danger_ratio: float = _core_danger_hp_ratio

	var is_core: bool = (_struct_key == "core")
	var ratio: float = clampf(float(hp) / float(max_hp), 0.0, 1.0) if max_hp > 0.0 else 1.0
	var prev_danger: bool = _low_hp_danger
	var prev_core_danger: bool = _core_low_danger
	_low_hp_danger = (not _collapsed and hp > 0.0 and max_hp > 0.0 and ratio <= core_danger_ratio)
	_core_low_danger = (is_core and max_hp > 0.0 and not _collapsed and hp > 0.0 and ratio <= core_danger_ratio)
	if _emergency_ward_ring != null and is_instance_valid(_emergency_ward_ring):
		_emergency_ward_ring.visible = _core_low_danger

	if prev_core_danger and not _core_low_danger and not _collapsed and hp > 0.0:
		var c_base_glow: float = _core_glow
		if _orb_shader_mat != null:
			_orb_shader_mat.set_shader_parameter("core_color", team_col)
			_orb_shader_mat.set_shader_parameter("glow_energy", c_base_glow)
		elif _orb_mat != null:
			_orb_mat.albedo_color = team_col.lightened(0.25)
			_orb_mat.emission = team_col
			_orb_mat.emission_energy_multiplier = c_base_glow
		if _astrolabe_outer_mat != null:
			_astrolabe_outer_mat.albedo_color = Color("#C89B4B")
			_astrolabe_outer_mat.emission = team_col.lerp(Color("#F59E0B"), 0.58)
			_astrolabe_outer_mat.emission_energy_multiplier = 0.46 * (c_base_glow / 2.2)
		if _astrolabe_inner_mat != null:
			_astrolabe_inner_mat.albedo_color = team_col.lightened(0.24)
			_astrolabe_inner_mat.emission = team_col
			_astrolabe_inner_mat.emission_energy_multiplier = 0.84 * c_base_glow

	if _rune_channel_mat != null and not _collapsed and hp > 0.0:
		if _low_hp_danger:
			var ember_shift: Color = team_col.lerp(Color("#F97316"), 0.82)
			_rune_channel_mat.albedo_color = ember_shift.lightened(0.22)
			_rune_channel_mat.emission = ember_shift
		elif prev_danger:
			_rune_channel_mat.albedo_color = team_col.lightened(0.26)
			_rune_channel_mat.emission = team_col
			_rune_channel_mat.emission_energy_multiplier = tower_rune_glow

	if not _collapsed and hp > 0.0 and ratio <= crack_ratio and not _half_damaged:
		_half_damaged = true
		if model != null:
			model.rotation.z = 0.065 if _side == 0 else -0.065
			model.flash_rim(Color("#F97316"), 0.28)
		if vfx != null:
			vfx.tower_collapse_debris(global_position, 4)
		_show_half_damage_cracks()

	if not _collapsed:
		if _smoke_particles != null and _smoke_particles.is_inside_tree():
			_smoke_particles.emitting = (hp > 0.0 and ratio < smoke_ratio)
		if _fire_particles != null and _fire_particles.is_inside_tree():
			_fire_particles.emitting = (hp > 0.0 and ratio < core_danger_ratio)
	if _ring_mat != null and not _collapsed and hp > 0.0:
		if ratio <= core_danger_ratio:
			_ring_mat.albedo_color = Color(0.98, 0.35, 0.15, 0.82)
		else:
			_ring_mat.albedo_color = Color(team_col.r, team_col.g, team_col.b, 0.62)

	if hp <= 0.0 and not _collapsed:
		collapse()


func collapse() -> void:
	if _collapsed:
		return
	_collapsed = true
	_core_low_danger = false
	_low_hp_danger = false
	if _emergency_ward_ring != null and is_instance_valid(_emergency_ward_ring):
		_emergency_ward_ring.visible = false
	if _rune_pulse_tw != null and _rune_pulse_tw.is_valid():
		_rune_pulse_tw.kill()
	if _recoil_tw != null and _recoil_tw.is_valid():
		_recoil_tw.kill()
	if _collapse_tw != null and _collapse_tw.is_valid():
		_collapse_tw.kill()
	if _banner_root != null and is_instance_valid(_banner_root):
		_banner_root.visible = false
	if _crack_node != null and is_instance_valid(_crack_node):
		_crack_node.visible = false
	if _base_ring != null:
		_base_ring.visible = false
	if hp_bar != null:
		hp_bar.visible = false

	var is_core: bool = (_struct_key == "core")
	var c_scale: float = _collapse_vfx_scale
	var team_col: Color = Color("#38BDF8") if _side == 0 else Color("#FB7185")
	var tilt_end: float = 0.22 if _side == 0 else -0.22

	if not is_inside_tree():
		if _rune_channel_mat != null:
			_rune_channel_mat.emission_energy_multiplier = 0.0
		if _turret_orb != null:
			_turret_orb.visible = false
		if _core_astrolabe != null:
			_core_astrolabe.visible = false
		if model != null:
			model.position = Vector3(0.0, -1.05, 0.0)
			model.rotation.z = tilt_end
			model.scale = Vector3(1.04, 0.26, 1.04)
		_show_crater_decal()
		_activate_ruin_smolder()
		return

	# Stage 1 (0.00s -> 0.10s): Fracture tremor + orb overload flash
	if _turret_orb != null:
		_turret_orb.scale = Vector3.ONE * 1.45
	if _orb_shader_mat != null:
		_orb_shader_mat.set_shader_parameter("core_color", Color("#FEF08A"))
		_orb_shader_mat.set_shader_parameter("glow_energy", 6.5)
	elif _orb_mat != null:
		_orb_mat.albedo_color = Color("#FEF9C3")
		_orb_mat.emission = Color("#FEF08A")
		_orb_mat.emission_energy_multiplier = 6.5
	if _rune_channel_mat != null:
		_rune_channel_mat.albedo_color = Color("#FEF08A")
		_rune_channel_mat.emission = Color("#F97316")
		_rune_channel_mat.emission_energy_multiplier = 5.2
	if model != null:
		model.flash_rim(Color("#FDE047"), 0.16)

	_collapse_tw = create_tween()
	if model != null:
		_collapse_tw.tween_property(model, "position", Vector3(0.14, 0.0, -0.08), 0.033)
		_collapse_tw.tween_property(model, "position", Vector3(-0.14, 0.0, 0.09), 0.033)
		_collapse_tw.tween_property(model, "position", Vector3(0.09, 0.0, -0.05), 0.034)
	else:
		_collapse_tw.tween_interval(0.10)

	# Stage 2 (0.10s): Crystal / Astrolabe shatter burst + shockwave + SFX
	_collapse_tw.tween_callback(func() -> void:
		if _turret_orb != null and is_instance_valid(_turret_orb):
			_turret_orb.visible = false
		if _core_astrolabe != null and is_instance_valid(_core_astrolabe):
			_core_astrolabe.visible = false
		if _rune_channel_mat != null:
			_rune_channel_mat.emission_energy_multiplier = 0.0
		if AudioBus != null:
			# Core shatter boom + ducking fires immediately from BattleController._check_core_shatter();
			# Stage 2 layers masonry crumble cleanly without duplicating core_shatter.
			AudioBus.play_archetype_sfx("stone_crumble", 0.05, -2.0 if is_core else -2.5)
		if vfx != null:
			vfx.big_burst(global_position)
			vfx.spawn_ring(global_position, Color("#FDE047") if is_core else Color("#FB923C"), (3.1 if is_core else 2.2) * c_scale, 0.55)
			vfx.spawn_dome(global_position + Vector3(0.0, _height * 0.52, 0.0), team_col, (1.85 if is_core else 1.25) * c_scale, 0.38)
			vfx.hit_spark(global_position + Vector3(0.0, _height - 0.32, 0.0), Color("#FEF08A"))
			vfx.tower_collapse_debris(global_position, 13 if is_core else 9)
	)

	# Stage 3 (0.10s -> 0.70s): Staggered masonry collapse + mid-collapse molten crater emergence
	if model != null:
		_collapse_tw.tween_property(model, "position", Vector3(0.0, -0.36, 0.0), 0.22).set_ease(Tween.EASE_IN)
		_collapse_tw.parallel().tween_property(model, "rotation:z", tilt_end * 0.5, 0.22)
		_collapse_tw.parallel().tween_property(model, "scale", Vector3(1.06, 0.66, 1.06), 0.22)
		_collapse_tw.tween_callback(func() -> void:
			_show_crater_decal()
			if vfx != null:
				vfx.deploy_dust(global_position, Color("#94A3B8"))
		)
		_collapse_tw.tween_property(model, "position:y", -1.05, 0.38).set_ease(Tween.EASE_OUT)
		_collapse_tw.parallel().tween_property(model, "rotation:z", tilt_end, 0.38)
		_collapse_tw.parallel().tween_property(model, "scale", Vector3(1.04, 0.26, 1.04), 0.38).set_ease(Tween.EASE_OUT)
	else:
		_collapse_tw.tween_callback(_show_crater_decal)

	# Stage 4: Persistent smoldering molten ruin with soft residual ash smoke & embers
	_collapse_tw.tween_callback(_activate_ruin_smolder)


func _activate_ruin_smolder() -> void:
	var low_q: bool = Session != null and str(Session.get_settings().get("quality", "high")) == "low"
	if _smoke_particles != null and is_instance_valid(_smoke_particles) and _smoke_particles.is_inside_tree():
		_smoke_particles.position = Vector3(0.0, 0.32, 0.0)
		_smoke_particles.amount = 5
		_smoke_particles.initial_velocity_min = 0.25
		_smoke_particles.initial_velocity_max = 0.65
		_smoke_particles.gravity = Vector3(0.0, 0.55, 0.0)
		_smoke_particles.emitting = not low_q
	if _fire_particles != null and is_instance_valid(_fire_particles) and _fire_particles.is_inside_tree():
		_fire_particles.position = Vector3(0.0, 0.20, 0.0)
		_fire_particles.amount = 6
		_fire_particles.initial_velocity_min = 0.35
		_fire_particles.initial_velocity_max = 0.85
		_fire_particles.gravity = Vector3(0.0, 0.85, 0.0)
		_fire_particles.emitting = not low_q


func _restore_siege_particles() -> void:
	if _smoke_particles != null and is_instance_valid(_smoke_particles):
		_smoke_particles.position = Vector3(0.0, _height * 0.58, 0.0)
		_smoke_particles.amount = 10
		_smoke_particles.initial_velocity_min = 0.6
		_smoke_particles.initial_velocity_max = 1.4
		_smoke_particles.gravity = Vector3(0.0, 1.8, 0.0)
		_smoke_particles.emitting = false
	if _fire_particles != null and is_instance_valid(_fire_particles):
		_fire_particles.position = Vector3(0.0, _height * 0.42, 0.0)
		_fire_particles.amount = 14
		_fire_particles.initial_velocity_min = 0.6
		_fire_particles.initial_velocity_max = 1.4
		_fire_particles.gravity = Vector3(0.0, 2.4, 0.0)
		_fire_particles.emitting = false


func _show_crater_decal() -> void:
	if _crater_node != null and is_instance_valid(_crater_node):
		_crater_node.visible = true
		return
	_crater_node = Node3D.new()
	_crater_node.name = "ScorchedCrater"
	add_child(_crater_node)

	var base_rad: float = 1.85 if _struct_key == "core" else 1.38
	var molten_disc: MeshInstance3D = MeshInstance3D.new()
	molten_disc.name = "MoltenRuinCrater"
	var mpm: PlaneMesh = PlaneMesh.new()
	mpm.size = Vector2(base_rad * 2.35, base_rad * 2.35)
	molten_disc.mesh = mpm
	molten_disc.position = Vector3(0.0, 0.032, 0.0)
	molten_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var crater_sh: Shader = load(SH_MOLTEN_CRATER) as Shader if ResourceLoader.exists(SH_MOLTEN_CRATER) else null
	if crater_sh != null:
		var csm: ShaderMaterial = ShaderMaterial.new()
		csm.shader = crater_sh
		csm.set_shader_parameter("crust_color", Color(0.086, 0.039, 0.031, 0.94))
		csm.set_shader_parameter("lava_color", Color("#EA580C"))
		csm.set_shader_parameter("core_color", Color("#FDE047"))
		csm.set_shader_parameter("crack_scale", 5.2)
		csm.set_shader_parameter("fade", 1.0)
		csm.set_shader_parameter("intensity", 1.32)
		molten_disc.material_override = csm
	else:
		var fb_mat: StandardMaterial3D = StandardMaterial3D.new()
		fb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fb_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fb_mat.albedo_color = Color(0.10, 0.06, 0.05, 0.86)
		molten_disc.material_override = fb_mat
	_crater_node.add_child(molten_disc)

	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.albedo_color = Color("#2C2630")
	rmat.emission_enabled = true
	rmat.emission = Color("#9A3412")
	rmat.emission_energy_multiplier = 0.35
	rmat.roughness = 0.90

	var rim: MeshInstance3D = MeshInstance3D.new()
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = base_rad * 0.72
	tm.outer_radius = base_rad * 1.02
	tm.rings = 18
	tm.ring_segments = 6
	rim.mesh = tm
	rim.scale = Vector3(1.0, 0.22, 1.0)
	rim.position = Vector3(0.0, 0.045, 0.0)
	rim.material_override = rmat
	_crater_node.add_child(rim)

	var rubble_bm: BoxMesh = BoxMesh.new()
	rubble_bm.size = Vector3(0.46, 0.28, 0.38)
	for ri: int in range(4):
		var rang: float = float(ri) * (TAU / 4.0) + 0.42
		var blk: MeshInstance3D = MeshInstance3D.new()
		blk.mesh = rubble_bm
		blk.position = Vector3(cos(rang) * base_rad * 0.82, 0.14, sin(rang) * base_rad * 0.82)
		blk.rotation_degrees = Vector3(14.0 if ri % 2 == 0 else -16.0, rad_to_deg(-rang), 18.0 if ri < 2 else -22.0)
		blk.material_override = rmat
		_crater_node.add_child(blk)


func _show_half_damage_cracks() -> void:
	if _crack_node != null and is_instance_valid(_crack_node):
		_crack_node.visible = true
		return
	_crack_node = Node3D.new()
	_crack_node.name = "HalfHpCracks"
	if model != null:
		model.add_child(_crack_node)
	else:
		add_child(_crack_node)

	var magma_mat: StandardMaterial3D = StandardMaterial3D.new()
	magma_mat.albedo_color = Color("#FEF08A")
	magma_mat.emission_enabled = true
	magma_mat.emission = Color("#F97316")
	magma_mat.emission_energy_multiplier = 2.6

	var strip_bm: BoxMesh = BoxMesh.new()
	strip_bm.size = Vector3(1.18 if _struct_key == "core" else 0.86, 0.09, 0.12)
	for ci: int in range(2):
		var crack: MeshInstance3D = MeshInstance3D.new()
		crack.mesh = strip_bm
		crack.material_override = magma_mat
		var y_frac: float = 0.44 if ci == 0 else 0.57
		crack.position = Vector3(0.0, _height * y_frac, 0.36 if ci == 0 else -0.34)
		crack.rotation_degrees = Vector3(0.0, 18.0 if ci == 0 else -24.0, 28.0 if ci == 0 else -32.0)
		_crack_node.add_child(crack)


func _build_core_astrolabe(target_height: float, team_col: Color, core_glow: float, orb_use_mat: Material) -> void:
	if _core_astrolabe != null and is_instance_valid(_core_astrolabe):
		_core_astrolabe.queue_free()
	_core_satellites.clear()

	_core_astrolabe = Node3D.new()
	_core_astrolabe.name = "CoreCitadelAstrolabe"
	_core_astrolabe.position = Vector3(0.0, target_height - 0.44, 0.0)
	add_child(_core_astrolabe)

	# Outer Gimbal Ring (tilt x = 24 deg, z = 14 deg): burnished gold-bronze + 8 pointer teeth every 45 deg
	_astrolabe_outer = Node3D.new()
	_astrolabe_outer.name = "AstrolabeOuterGimbal"
	_astrolabe_outer.rotation_degrees = Vector3(24.0, 0.0, 14.0)
	_core_astrolabe.add_child(_astrolabe_outer)

	_astrolabe_outer_mat = StandardMaterial3D.new()
	_astrolabe_outer_mat.albedo_color = Color("#C89B4B")
	_astrolabe_outer_mat.metallic = 0.72
	_astrolabe_outer_mat.roughness = 0.26
	_astrolabe_outer_mat.emission_enabled = true
	_astrolabe_outer_mat.emission = team_col.lerp(Color("#F59E0B"), 0.58)
	_astrolabe_outer_mat.emission_energy_multiplier = 0.46 * (core_glow / 2.2)

	var outer_tm: TorusMesh = TorusMesh.new()
	outer_tm.inner_radius = 1.06
	outer_tm.outer_radius = 1.18
	outer_tm.rings = 28
	outer_tm.ring_segments = 8
	var outer_ring_mi: MeshInstance3D = MeshInstance3D.new()
	outer_ring_mi.mesh = outer_tm
	outer_ring_mi.scale = Vector3(1.0, 0.30, 1.0)
	outer_ring_mi.material_override = _astrolabe_outer_mat
	_astrolabe_outer.add_child(outer_ring_mi)

	var tooth_pm: PrismMesh = PrismMesh.new()
	tooth_pm.size = Vector3(0.13, 0.19, 0.065)
	for ti: int in range(8):
		var tang: float = float(ti) * (TAU / 8.0)
		var tooth: MeshInstance3D = MeshInstance3D.new()
		tooth.mesh = tooth_pm
		tooth.position = Vector3(cos(tang) * 0.98, 0.0, sin(tang) * 0.98)
		tooth.rotation = Vector3(0.0, -tang - PI * 0.5, 0.0)
		tooth.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		tooth.material_override = _astrolabe_outer_mat
		_astrolabe_outer.add_child(tooth)

	# Inner Gimbal Ring (tilt x = -18 deg, z = -32 deg): emissive team-colored + 4 cardinal diamond pips
	_astrolabe_inner = Node3D.new()
	_astrolabe_inner.name = "AstrolabeInnerGimbal"
	_astrolabe_inner.rotation_degrees = Vector3(-18.0, 0.0, -32.0)
	_core_astrolabe.add_child(_astrolabe_inner)

	_astrolabe_inner_mat = StandardMaterial3D.new()
	_astrolabe_inner_mat.albedo_color = team_col.lightened(0.24)
	_astrolabe_inner_mat.metallic = 0.28
	_astrolabe_inner_mat.roughness = 0.20
	_astrolabe_inner_mat.emission_enabled = true
	_astrolabe_inner_mat.emission = team_col
	_astrolabe_inner_mat.emission_energy_multiplier = 0.84 * core_glow

	var inner_tm: TorusMesh = TorusMesh.new()
	inner_tm.inner_radius = 0.82
	inner_tm.outer_radius = 0.92
	inner_tm.rings = 24
	inner_tm.ring_segments = 8
	var inner_ring_mi: MeshInstance3D = MeshInstance3D.new()
	inner_ring_mi.mesh = inner_tm
	inner_ring_mi.scale = Vector3(1.0, 0.26, 1.0)
	inner_ring_mi.material_override = _astrolabe_inner_mat
	_astrolabe_inner.add_child(inner_ring_mi)

	var pip_bm: BoxMesh = BoxMesh.new()
	pip_bm.size = Vector3(0.13, 0.075, 0.13)
	for pi: int in range(4):
		var pang: float = float(pi) * (TAU / 4.0)
		var pip: MeshInstance3D = MeshInstance3D.new()
		pip.mesh = pip_bm
		pip.position = Vector3(cos(pang) * 0.95, 0.0, sin(pang) * 0.95)
		pip.rotation = Vector3(0.0, -pang + PI * 0.25, 0.0)
		pip.material_override = _astrolabe_inner_mat
		_astrolabe_inner.add_child(pip)

	# 3 Orbiting Faceted Bipyramid Crystal Satellites at orbit_r = 1.38m around local (0.0, -0.22, 0.0)
	_satellite_orbit = Node3D.new()
	_satellite_orbit.name = "CoreSatelliteOrbit"
	_satellite_orbit.position = Vector3(0.0, -0.22, 0.0)
	_core_astrolabe.add_child(_satellite_orbit)

	var sat_cone_m: CylinderMesh = CylinderMesh.new()
	sat_cone_m.radial_segments = 6
	sat_cone_m.top_radius = 0.0
	sat_cone_m.bottom_radius = 0.145
	sat_cone_m.height = 0.24

	var sat_collar_tm: TorusMesh = TorusMesh.new()
	sat_collar_tm.inner_radius = 0.135
	sat_collar_tm.outer_radius = 0.18
	sat_collar_tm.rings = 14
	sat_collar_tm.ring_segments = 6

	var orbit_r: float = 1.38
	for si: int in range(3):
		var sang: float = float(si) * (TAU / 3.0)
		var sat: Node3D = Node3D.new()
		sat.name = "CrystalSatellite_%d" % si
		sat.position = Vector3(cos(sang) * orbit_r, 0.0, sin(sang) * orbit_r)
		_satellite_orbit.add_child(sat)

		var s_top: MeshInstance3D = MeshInstance3D.new()
		s_top.mesh = sat_cone_m
		s_top.position = Vector3(0.0, 0.12, 0.0)
		s_top.material_override = orb_use_mat
		sat.add_child(s_top)

		var s_bot: MeshInstance3D = MeshInstance3D.new()
		s_bot.mesh = sat_cone_m
		s_bot.position = Vector3(0.0, -0.12, 0.0)
		s_bot.rotation_degrees.x = 180.0
		s_bot.material_override = orb_use_mat
		sat.add_child(s_bot)

		var s_collar: MeshInstance3D = MeshInstance3D.new()
		s_collar.mesh = sat_collar_tm
		s_collar.scale = Vector3(1.0, 0.28, 1.0)
		s_collar.material_override = _astrolabe_outer_mat
		sat.add_child(s_collar)

		_core_satellites.append(sat)


func _build_masonry_plinth(is_core: bool) -> void:
	if _core_plinth != null and is_instance_valid(_core_plinth):
		return
	_core_plinth = Node3D.new()
	_core_plinth.name = "MasonryOctagonalPlinth"
	add_child(_core_plinth)

	var stone_mat: StandardMaterial3D = StandardMaterial3D.new()
	stone_mat.albedo_color = Color("#443C46")
	stone_mat.roughness = 0.78

	var bronze_mat: StandardMaterial3D = StandardMaterial3D.new()
	bronze_mat.albedo_color = Color("#9A6B3B")
	bronze_mat.metallic = 0.64
	bronze_mat.roughness = 0.34

	var base_oct: MeshInstance3D = MeshInstance3D.new()
	var om1: CylinderMesh = CylinderMesh.new()
	om1.radial_segments = 8
	om1.top_radius = 1.62 if is_core else 0.98
	om1.bottom_radius = 1.84 if is_core else 1.16
	om1.height = 0.38 if is_core else 0.30
	base_oct.mesh = om1
	base_oct.position = Vector3(0.0, 0.19 if is_core else 0.15, 0.0)
	base_oct.material_override = stone_mat
	_core_plinth.add_child(base_oct)

	var collar: MeshInstance3D = MeshInstance3D.new()
	var om2: CylinderMesh = CylinderMesh.new()
	om2.radial_segments = 8
	om2.top_radius = 1.46 if is_core else 0.84
	om2.bottom_radius = 1.56 if is_core else 0.94
	om2.height = 0.14 if is_core else 0.12
	collar.mesh = om2
	collar.position = Vector3(0.0, 0.43 if is_core else 0.34, 0.0)
	collar.material_override = bronze_mat
	_core_plinth.add_child(collar)

	if is_core:
		var pedestal: MeshInstance3D = MeshInstance3D.new()
		var om3: CylinderMesh = CylinderMesh.new()
		om3.radial_segments = 8
		om3.top_radius = 0.96
		om3.bottom_radius = 1.26
		om3.height = 0.20
		pedestal.mesh = om3
		pedestal.position = Vector3(0.0, 0.56, 0.0)
		pedestal.material_override = stone_mat
		_core_plinth.add_child(pedestal)


func _build_buttress_ribs_and_rune_channels(is_core: bool, team_col: Color, tower_rune_glow: float) -> void:
	if _buttress_root != null and is_instance_valid(_buttress_root):
		_buttress_root.queue_free()
	_buttress_root = Node3D.new()
	_buttress_root.name = "ButtressRuneChannels"
	if model != null:
		model.add_child(_buttress_root)
	else:
		add_child(_buttress_root)

	var bronze_mat: StandardMaterial3D = StandardMaterial3D.new()
	bronze_mat.albedo_color = Color("#9A6B3B")
	bronze_mat.metallic = 0.64
	bronze_mat.roughness = 0.34

	_rune_channel_mat = StandardMaterial3D.new()
	_rune_channel_mat.albedo_color = team_col.lightened(0.26)
	_rune_channel_mat.emission_enabled = true
	_rune_channel_mat.emission = team_col
	_rune_channel_mat.emission_energy_multiplier = tower_rune_glow
	_rune_channel_mat.metallic = 0.24
	_rune_channel_mat.roughness = 0.22

	var rib_r: float = 0.58 if is_core else 0.63
	var rib_h: float = 2.86 if is_core else 2.32
	var rib_y: float = 1.98 if is_core else 1.56
	var taper_deg: float = 5.2 if is_core else 3.8

	var spine_bm: BoxMesh = BoxMesh.new()
	spine_bm.size = Vector3(0.20 if is_core else 0.16, rib_h, 0.26 if is_core else 0.20)
	var spur_bm: BoxMesh = BoxMesh.new()
	spur_bm.size = Vector3(0.28 if is_core else 0.24, 0.52 if is_core else 0.36, 0.38 if is_core else 0.28)
	var rune_bm: BoxMesh = BoxMesh.new()
	rune_bm.size = Vector3(0.088 if is_core else 0.072, rib_h - 0.24, 0.065 if is_core else 0.055)

	for bi: int in range(4):
		var ang: float = PI * 0.25 + float(bi) * (PI * 0.5)
		var rib_piv: Node3D = Node3D.new()
		rib_piv.rotation.y = ang
		_buttress_root.add_child(rib_piv)

		var spine: MeshInstance3D = MeshInstance3D.new()
		spine.mesh = spine_bm
		spine.position = Vector3(0.0, rib_y, rib_r)
		spine.rotation_degrees.x = -taper_deg
		spine.material_override = bronze_mat
		rib_piv.add_child(spine)

		var spur: MeshInstance3D = MeshInstance3D.new()
		spur.mesh = spur_bm
		spur.position = Vector3(0.0, 0.74 if is_core else 0.52, rib_r + (0.22 if is_core else 0.11))
		spur.rotation_degrees.x = -20.0 if is_core else -14.0
		spur.material_override = bronze_mat
		rib_piv.add_child(spur)

		var rune_strip: MeshInstance3D = MeshInstance3D.new()
		rune_strip.mesh = rune_bm
		rune_strip.position = Vector3(0.0, rib_y + 0.02, rib_r + (0.112 if is_core else 0.088))
		rune_strip.rotation_degrees.x = -taper_deg
		rune_strip.material_override = _rune_channel_mat
		rib_piv.add_child(rune_strip)


func _build_tower_banners(team_col: Color) -> void:
	if _banner_root != null and is_instance_valid(_banner_root):
		_banner_root.queue_free()
	_banner_pennants.clear()
	_banner_root = Node3D.new()
	_banner_root.name = "TowerHeraldicBanners"
	if model != null:
		model.add_child(_banner_root)
	else:
		add_child(_banner_root)

	var bronze_mat: StandardMaterial3D = StandardMaterial3D.new()
	bronze_mat.albedo_color = Color("#9A6B3B")
	bronze_mat.metallic = 0.65
	bronze_mat.roughness = 0.34

	var crossbar: MeshInstance3D = MeshInstance3D.new()
	var bar_cm: CylinderMesh = CylinderMesh.new()
	bar_cm.radial_segments = 8
	bar_cm.top_radius = 0.042
	bar_cm.bottom_radius = 0.042
	bar_cm.height = 1.92
	crossbar.mesh = bar_cm
	crossbar.position = Vector3(0.0, 2.62, 0.16)
	crossbar.rotation_degrees.z = 90.0
	crossbar.material_override = bronze_mat
	_banner_root.add_child(crossbar)

	var clasp: MeshInstance3D = MeshInstance3D.new()
	var clasp_bm: BoxMesh = BoxMesh.new()
	clasp_bm.size = Vector3(0.34, 0.16, 0.24)
	clasp.mesh = clasp_bm
	clasp.position = Vector3(0.0, 2.62, 0.14)
	clasp.material_override = bronze_mat
	_banner_root.add_child(clasp)

	var finial_cm: CylinderMesh = CylinderMesh.new()
	finial_cm.radial_segments = 6
	finial_cm.top_radius = 0.008
	finial_cm.bottom_radius = 0.072
	finial_cm.height = 0.16
	for fx_sign: float in [-1.0, 1.0]:
		var finial: MeshInstance3D = MeshInstance3D.new()
		finial.mesh = finial_cm
		finial.position = Vector3(fx_sign * 1.02, 2.62, 0.16)
		finial.rotation_degrees.z = -fx_sign * 90.0
		finial.material_override = bronze_mat
		_banner_root.add_child(finial)

	var tex_p: String = BANNER_BLUE if _side == 0 else BANNER_RED
	var pen_mat: StandardMaterial3D = StandardMaterial3D.new()
	if ResourceLoader.exists(tex_p):
		pen_mat.albedo_texture = load(tex_p) as Texture2D
		pen_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		pen_mat.alpha_scissor_threshold = 0.35
	else:
		pen_mat.albedo_color = team_col
	pen_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pen_mat.roughness = 0.60
	pen_mat.emission_enabled = true
	pen_mat.emission = team_col
	pen_mat.emission_energy_multiplier = 0.18

	var pen_qm: QuadMesh = QuadMesh.new()
	pen_qm.size = Vector2(0.48, 1.12)
	for sx_sign: float in [-1.0, 1.0]:
		var pen: MeshInstance3D = MeshInstance3D.new()
		pen.mesh = pen_qm
		pen.position = Vector3(sx_sign * 0.74, 2.04, 0.18)
		pen.rotation_degrees = Vector3(-4.0, -sx_sign * 18.0, 0.0)
		pen.material_override = pen_mat
		_banner_root.add_child(pen)
		_banner_pennants.append(pen)


func _play_hit_recoil(dmg: int) -> void:
	if model != null:
		if _recoil_tw != null:
			_recoil_tw.kill()
		model.scale = Vector3(1.09, 0.91, 1.09)
		model.position.x = -0.12 if _side == 0 else 0.12
		_recoil_tw = create_tween().set_parallel(true)
		_recoil_tw.tween_property(model, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_recoil_tw.tween_property(model, "position:x", 0.0, 0.14)
	if vfx != null:
		vfx.hit_spark(global_position + Vector3(0.0, 1.35, 0.0), Color("#FDBA74"))
		if _struct_key == "tower":
			vfx.damage_number(global_position + Vector3(0.0, 1.2, 0.0), dmg, "core")
			vfx.spawn_ring(global_position, Color("#FB923C"), 1.55, 0.30)


static func _make_siege_particles(cnt: int, life: float, grav: Vector3, sz: float, col: Color) -> CPUParticles3D:
	var cp: CPUParticles3D = CPUParticles3D.new()
	cp.emitting = false
	cp.amount = cnt
	cp.lifetime = life
	cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	cp.emission_sphere_radius = 0.55
	cp.direction = Vector3(0.0, 1.0, 0.0)
	cp.spread = 28.0
	cp.initial_velocity_min = 0.6
	cp.initial_velocity_max = 1.4
	cp.gravity = grav
	cp.color = col
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = sz
	sph.height = sz * 2.0
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	sph.material = mat
	cp.mesh = sph
	return cp
