class_name StructureView
extends Node3D
## 3D Tower & Castle Core visual with floating rotating Arcane Turret Crystal,
## firing muzzle-flash recoil, siege hit shake + floating damage numbers,
## progressive smoke/fire battle-damage states, and collapse sequence.

var model: HeroModel
var hp_bar: HpBar3D
var vfx: VfxPool = null

var _struct_key: String = "tower"
var _collapsed: bool = false
var _half_damaged: bool = false
var _core_low_danger: bool = false
var _side: int = 0
var _height: float = 4.2
var _last_hp: float = -1.0
var _time_acc: float = 0.0
var _dot_fct_cd: float = 0.0
var _dot_dmg_acc: float = 0.0

var _turret_orb: MeshInstance3D = null
var _orb_mat: StandardMaterial3D = null
var _base_ring: MeshInstance3D = null
var _ring_mat: StandardMaterial3D = null
var _smoke_particles: CPUParticles3D = null
var _fire_particles: CPUParticles3D = null
var _crater_node: Node3D = null
var _crack_node: Node3D = null
var _recoil_tw: Tween = null


func setup(struct_key: String, p_side: int, target_height: float, p_vfx: VfxPool) -> void:
	_struct_key = struct_key
	_side = p_side
	_height = target_height
	vfx = p_vfx
	_last_hp = -1.0
	_collapsed = false
	_half_damaged = false
	_core_low_danger = false

	model = HeroModel.new()
	model.name = "Model"
	add_child(model)
	model.setup_structure(struct_key, p_side, target_height)

	var team_col: Color = Color("#38BDF8") if p_side == 0 else Color("#EF4444")

	# Bastion Ground Aura Ring around Tower/Core base
	_base_ring = MeshInstance3D.new()
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = 1.28 if struct_key == "core" else 0.92
	tm.outer_radius = 1.52 if struct_key == "core" else 1.10
	_base_ring.mesh = tm
	_base_ring.scale = Vector3(1.0, 0.14, 1.0)
	_base_ring.position = Vector3(0.0, 0.035, 0.0)
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.albedo_color = Color(team_col.r, team_col.g, team_col.b, 0.62)
	_base_ring.material_override = _ring_mat
	add_child(_base_ring)

	# Floating Rotating Arcane Turret Crystal at crown of Tower / Core
	_turret_orb = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	var orb_s: float = 0.42 if struct_key == "core" else 0.30
	sm.radius = orb_s
	sm.height = orb_s * 2.5
	sm.radial_segments = 6
	sm.rings = 2
	_turret_orb.mesh = sm
	_turret_orb.position = Vector3(0.0, target_height - 0.32, 0.0)
	_orb_mat = StandardMaterial3D.new()
	_orb_mat.albedo_color = team_col.lightened(0.25)
	_orb_mat.emission_enabled = true
	_orb_mat.emission = team_col
	_orb_mat.emission_energy_multiplier = 2.2
	_turret_orb.material_override = _orb_mat
	add_child(_turret_orb)

	# Progressive Battle-Damage Smoke (<65% HP) & Siege Fire (<35% HP)
	_smoke_particles = _make_siege_particles(10, 1.1, Vector3(0, 1.8, 0), 0.22, Color(0.22, 0.20, 0.24, 0.78))
	_smoke_particles.position = Vector3(0.0, target_height * 0.58, 0.0)
	add_child(_smoke_particles)

	_fire_particles = _make_siege_particles(14, 0.65, Vector3(0, 2.4, 0), 0.16, Color("#F97316"))
	_fire_particles.position = Vector3(0.0, target_height * 0.42, 0.0)
	add_child(_fire_particles)

	hp_bar = HpBar3D.new()
	hp_bar.name = "HpBar"
	var bar_y: float = (target_height + 0.42) if struct_key == "core" else (target_height + 0.34)
	var bar_x: float = (0.6 if p_side == 0 else -0.6) if struct_key == "core" else 0.0
	hp_bar.position = Vector3(bar_x, bar_y, 0.0)
	add_child(hp_bar)
	hp_bar.setup(2.25 if struct_key == "core" else 1.85, 0.20, p_side, 0)


func _process(delta: float) -> void:
	if _collapsed:
		return
	_time_acc += delta
	if _dot_fct_cd > 0.0:
		_dot_fct_cd = maxf(0.0, _dot_fct_cd - delta)
	if _turret_orb != null:
		if _core_low_danger:
			_turret_orb.rotation.y = _time_acc * 5.2
			if _orb_mat != null:
				var pulse: float = 0.5 + 0.5 * sin(_time_acc * 9.0)
				var dcol: Color = Color("#EF4444").lerp(Color("#F97316"), pulse)
				_orb_mat.albedo_color = dcol.lightened(0.2)
				_orb_mat.emission = dcol
				_orb_mat.emission_energy_multiplier = 2.6 + pulse * 1.4
		else:
			_turret_orb.rotation.y = _time_acc * 1.9
		_turret_orb.position.y = (_height - 0.32) + sin(_time_acc * 3.2) * 0.10


func turret_muzzle_world_pos() -> Vector3:
	return global_position + Vector3(0.0, _height - 0.32, 0.0)


func play_fire_pulse() -> void:
	if _collapsed or _turret_orb == null or _orb_mat == null:
		return
	_orb_mat.emission_energy_multiplier = 5.5
	_turret_orb.scale = Vector3.ONE * 1.48
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(_turret_orb, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_orb_mat, "emission_energy_multiplier", 2.2, 0.22)
	if vfx != null:
		var team_c: Color = Color("#7DD3FC") if _side == 0 else Color("#FCA5A5")
		vfx.spawn_ring(global_position + Vector3(0.0, 0.05, 0.0), team_c, 1.35, 0.28)


static func _juice_cfg() -> Dictionary:
	if GameData == null:
		return {}
	var pres: Dictionary = GameData.content.get("presentation", {}) as Dictionary
	return pres.get("juice", {}) as Dictionary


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

	if hp >= max_hp * 0.99 and (_half_damaged or _core_low_danger or _collapsed):
		_collapsed = false
		_half_damaged = false
		_core_low_danger = false
		if model != null:
			model.position.y = 0.0
			model.rotation.z = 0.0
			model.scale = Vector3.ONE
		if _crack_node != null and is_instance_valid(_crack_node):
			_crack_node.visible = false
		if _crater_node != null and is_instance_valid(_crater_node):
			_crater_node.visible = false
		if _turret_orb != null:
			_turret_orb.visible = true
		if _base_ring != null:
			_base_ring.visible = true
		if hp_bar != null:
			hp_bar.visible = true
		if _orb_mat != null:
			var team_col: Color = Color("#38BDF8") if _side == 0 else Color("#EF4444")
			_orb_mat.albedo_color = team_col.lightened(0.25)
			_orb_mat.emission = team_col
			_orb_mat.emission_energy_multiplier = 2.2

	var juice: Dictionary = _juice_cfg()
	var smoke_ratio: float = float(juice.get("towerSmokeHpRatio", 0.68))
	var crack_ratio: float = float(juice.get("towerCrackHpRatio", 0.50))
	var core_danger_ratio: float = float(juice.get("coreDangerHpRatio", 0.35))

	var ratio: float = clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
	_core_low_danger = (_struct_key == "core" and not _collapsed and hp > 0.0 and ratio < core_danger_ratio)
	if not _collapsed and hp > 0.0 and ratio <= crack_ratio and not _half_damaged:
		_half_damaged = true
		if model != null:
			model.rotation.z = 0.065 if _side == 0 else -0.065
			model.flash_rim(Color("#F97316"), 0.28)
		if vfx != null:
			vfx.tower_collapse_debris(global_position, 4)
		_show_half_damage_cracks()

	if _smoke_particles != null:
		_smoke_particles.emitting = (not _collapsed and hp > 0.0 and ratio < smoke_ratio)
	if _fire_particles != null:
		_fire_particles.emitting = (not _collapsed and hp > 0.0 and ratio < core_danger_ratio)
	if _ring_mat != null and not _collapsed and hp > 0.0:
		if ratio < core_danger_ratio:
			_ring_mat.albedo_color = Color(0.98, 0.35, 0.15, 0.82)

	if hp <= 0.0 and not _collapsed:
		_collapsed = true
		_core_low_danger = false
		if _crack_node != null and is_instance_valid(_crack_node):
			_crack_node.visible = false
		if _smoke_particles != null:
			_smoke_particles.emitting = false
		if _fire_particles != null:
			_fire_particles.emitting = false
		if _turret_orb != null:
			_turret_orb.visible = false
		if _base_ring != null:
			_base_ring.visible = false
		if hp_bar != null:
			hp_bar.visible = false
		if vfx != null:
			vfx.big_burst(global_position)
			vfx.tower_collapse_debris(global_position)
		_show_crater_decal()
		if model != null:
			var tw: Tween = create_tween().set_parallel(true)
			tw.tween_property(model, "position:y", -1.05, 0.62).set_ease(Tween.EASE_IN)
			tw.tween_property(model, "rotation:z", 0.22 if _side == 0 else -0.22, 0.62)
			tw.tween_property(model, "scale:y", 0.26, 0.62).set_ease(Tween.EASE_OUT)


func _show_crater_decal() -> void:
	if _crater_node != null and is_instance_valid(_crater_node):
		_crater_node.visible = true
		return
	_crater_node = Node3D.new()
	_crater_node.name = "ScorchedCrater"
	add_child(_crater_node)

	var base_rad: float = 1.65 if _struct_key == "core" else 1.25
	var scorch: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = base_rad
	cm.bottom_radius = base_rad * 1.08
	cm.height = 0.03
	scorch.mesh = cm
	scorch.position = Vector3(0.0, 0.025, 0.0)
	var smat: StandardMaterial3D = StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.albedo_color = Color(0.08, 0.07, 0.07, 0.82)
	scorch.material_override = smat
	_crater_node.add_child(scorch)

	var rim: MeshInstance3D = MeshInstance3D.new()
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = base_rad * 0.72
	tm.outer_radius = base_rad * 1.02
	tm.rings = 18
	tm.ring_segments = 6
	rim.mesh = tm
	rim.scale = Vector3(1.0, 0.22, 1.0)
	rim.position = Vector3(0.0, 0.045, 0.0)
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.albedo_color = Color("#334155")
	rmat.roughness = 0.92
	rim.material_override = rmat
	_crater_node.add_child(rim)

	var ember: MeshInstance3D = MeshInstance3D.new()
	var etm: TorusMesh = TorusMesh.new()
	etm.inner_radius = base_rad * 0.34
	etm.outer_radius = base_rad * 0.56
	etm.rings = 16
	etm.ring_segments = 6
	ember.mesh = etm
	ember.scale = Vector3(1.0, 0.14, 1.0)
	ember.position = Vector3(0.0, 0.048, 0.0)
	var emat: StandardMaterial3D = StandardMaterial3D.new()
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	emat.albedo_color = Color(0.96, 0.45, 0.09, 0.55)
	ember.material_override = emat
	_crater_node.add_child(ember)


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
