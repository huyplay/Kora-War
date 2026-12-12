class_name UnitView
extends Node3D
## Visual representation of one live simulation Unit with distinct combat archetype choreography
## (Guardian Đỡ Đòn, Vanguard Cận Chiến, Ranger Đánh Xa, Mage Pháp Sư, Support Hỗ Trợ),
## live Skill Charge Bar, Freeze/Stun/Haste 3D status visuals, and Shield Dome.

const SH_CRYSTAL_SHARD := "res://assets/shaders/env/crystal_shard.gdshader"
static var _ice_crystal_shader: Shader = null

var unit_id: int = 0
var hero_id: String = ""
var role_id: String = "vanguard"
var side: int = 0
var star: int = 1
var unit_range: float = 1.5
var max_skill_cd: float = 8.0
var model: HeroModel
var hp_bar: HpBar3D
var vfx: VfxPool = null

var _shield_dome: MeshInstance3D = null
var _bastion_ring: MeshInstance3D = null
var _cc_prism: MeshInstance3D = null
var _ice_block: Node3D = null
var _was_frozen: bool = false
var _haste_ring: MeshInstance3D = null
var _boss_aura_ring: MeshInstance3D = null
var _boss_marker: Node3D = null
var is_boss: bool = false
var _stun_spark_cd: float = 0.0
var _motion_tw: Tween = null
var _drop_tw: Tween = null
var _hit_squash_tw: Tween = null
var _shield_flash_tw: Tween = null
var _drop_animating: bool = false
var _last_attack_at: float = -10.0
var _last_skill_at: float = -10.0
var _last_hp: float = -1.0
var _last_shield: float = 0.0
var _dying: bool = false
var _anim_clock: float = 0.0
var _pack_scale: float = 1.0
static var _last_arch_sfx_ms: int = 0
static var _last_shield_sfx_ms: int = 0


func bind(unit: Dictionary, p_vfx: VfxPool = null) -> void:
	unit_id = int(unit.get("id", 0))
	hero_id = str(unit.get("heroId", ""))
	side = int(unit.get("side", 0))
	star = int(unit.get("star", 1))
	unit_range = float(unit.get("range", 1.5))
	vfx = p_vfx
	_last_attack_at = float(unit.get("attackAt", -10.0))
	_last_skill_at = float(unit.get("skillAt", -10.0))
	_last_hp = float(unit.get("hp", 100.0))
	_last_shield = float(unit.get("shield", 0.0))

	if GameData != null:
		var hd: Dictionary = GameData.get_hero(hero_id)
		role_id = str(hd.get("role", "vanguard"))
		max_skill_cd = maxf(1.0, float(hd.get("skillCooldown", 8.0)))

	model = HeroModel.new()
	model.name = "Model"
	add_child(model)
	model.setup(hero_id, side, star)
	model.set_feet_ring_external(true)

	hp_bar = HpBar3D.new()
	hp_bar.name = "HpBar"
	hp_bar.position = Vector3(0.0, model.resolved_height + 0.38, 0.0)
	add_child(hp_bar)
	var bw: float = 1.22 if role_id == "guardian" else 1.05
	hp_bar.setup(bw, 0.13, side, star, role_id)
	hp_bar.set_values(
		float(unit.get("hp", 100.0)),
		float(unit.get("maxHp", 100.0)),
		_last_shield,
	)
	var init_sk_cd: float = float(unit.get("skillCd", 0.0))
	hp_bar.set_skill_ratio(1.0 - clampf(init_sk_cd / max_skill_cd, 0.0, 1.0))

	if _last_shield > 1.0:
		var init_dome: MeshInstance3D = _ensure_shield_dome()
		if init_dome != null:
			init_dome.visible = true

	if bool(unit.get("boss", false)):
		_apply_boss_visuals()

	var ux: float = float(unit.get("x", 0.0))
	var ulane: int = clampi(int(unit.get("lane", 1)), 0, LaneSpace.LANES.size() - 1)
	var base_z: float = LaneSpace.LANES[ulane] + z_jitter(unit_id)

	if QA != null and QA.active:
		position = Vector3(ux, 0.0, base_z)
		scale = Vector3.ONE * _pack_scale
		_drop_animating = false
	else:
		position = Vector3(ux, 2.2, base_z)
		scale = Vector3(0.78, 1.25, 0.78) * _pack_scale
		_drop_animating = true
		_drop_tw = create_tween()
		_drop_tw.tween_property(self, "position:y", 0.0, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_drop_tw.tween_method(func(s: Vector3) -> void:
			scale = s * _pack_scale
		, Vector3(0.78, 1.25, 0.78), Vector3(1.28, 0.72, 1.28), 0.07)
		_drop_tw.tween_method(func(s: Vector3) -> void:
			scale = s * _pack_scale
		, Vector3(1.28, 0.72, 1.28), Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_drop_tw.tween_callback(func() -> void:
			_drop_animating = false
			scale = Vector3.ONE * _pack_scale
		)
	model.play_state("spawn")


func _ensure_cc_prism() -> MeshInstance3D:
	if _cc_prism != null and is_instance_valid(_cc_prism):
		return _cc_prism
	_cc_prism = MeshInstance3D.new()
	var h: float = model.resolved_height if model != null else 1.65
	var cpm: PrismMesh = PrismMesh.new()
	cpm.size = Vector3(0.85, h * 0.95, 0.85)
	_cc_prism.mesh = cpm
	_cc_prism.position = Vector3(0.0, h * 0.48, 0.0)
	_cc_prism.visible = false
	var cc_mat: StandardMaterial3D = StandardMaterial3D.new()
	cc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cc_mat.albedo_color = Color(0.49, 0.83, 0.99, 0.52)
	_cc_prism.material_override = cc_mat
	if is_boss:
		_cc_prism.scale = Vector3.ONE * HeroModel.boss_visual_scale()
	add_child(_cc_prism)
	return _cc_prism


func _ensure_ice_block() -> Node3D:
	if _ice_block != null and is_instance_valid(_ice_block):
		return _ice_block
	_ice_block = _build_frozen_glacier_shards()
	_ice_block.visible = false
	if is_boss:
		_ice_block.scale = Vector3.ONE * HeroModel.boss_visual_scale()
	add_child(_ice_block)
	return _ice_block


func _ensure_haste_ring() -> MeshInstance3D:
	if _haste_ring != null and is_instance_valid(_haste_ring):
		return _haste_ring
	_haste_ring = MeshInstance3D.new()
	var htm: TorusMesh = TorusMesh.new()
	htm.inner_radius = 0.58
	htm.outer_radius = 0.70
	_haste_ring.mesh = htm
	_haste_ring.scale = Vector3(1.0, 0.12, 1.0)
	_haste_ring.position = Vector3(0.0, 0.35, 0.0)
	_haste_ring.visible = false
	var hmat: StandardMaterial3D = StandardMaterial3D.new()
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.albedo_color = Color(0.99, 0.88, 0.28, 0.68)
	_haste_ring.material_override = hmat
	add_child(_haste_ring)
	return _haste_ring


func _ensure_shield_dome() -> MeshInstance3D:
	if _shield_dome != null and is_instance_valid(_shield_dome):
		return _shield_dome
	if vfx == null:
		return null
	var h: float = model.resolved_height if model != null else 1.65
	_shield_dome = vfx.make_unit_shield_dome(0.78 if role_id == "guardian" else 0.72, Color("#38BDF8") if side == 0 else Color("#FDE047"))
	_shield_dome.position = Vector3(0.0, h * 0.5, 0.0)
	_shield_dome.visible = false
	if is_boss:
		_shield_dome.scale = Vector3.ONE * HeroModel.boss_visual_scale()
	add_child(_shield_dome)
	return _shield_dome


func _flash_shield_dome(is_gain: bool) -> void:
	var dome: MeshInstance3D = _ensure_shield_dome()
	if dome == null or not is_inside_tree():
		return
	if _shield_flash_tw != null and _shield_flash_tw.is_valid():
		_shield_flash_tw.kill()
	var base_s: float = HeroModel.boss_visual_scale() if is_boss else 1.0
	var peak_s: float = (1.16 if is_gain else 1.12) * base_s
	dome.scale = Vector3.ONE * peak_s
	_shield_flash_tw = create_tween().set_parallel(true)
	_shield_flash_tw.tween_property(dome, "scale", Vector3.ONE * base_s, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var dmat: ShaderMaterial = dome.material_override as ShaderMaterial
	if dmat != null:
		var peak_int: float = 2.45 if is_gain else 2.85
		dmat.set_shader_parameter("intensity", peak_int)
		_shield_flash_tw.tween_method(func(val: float) -> void:
			if is_instance_valid(dome) and dome.material_override is ShaderMaterial:
				(dome.material_override as ShaderMaterial).set_shader_parameter("intensity", val)
		, peak_int, 1.22, 0.18).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if _dying:
		return
	_anim_clock += delta
	if _cc_prism != null and _cc_prism.visible:
		_cc_prism.rotation.y = _anim_clock * 2.4
		if vfx != null:
			_stun_spark_cd -= delta
			if _stun_spark_cd <= 0.0:
				_stun_spark_cd = 0.24
				vfx.hit_spark(position + Vector3(randf_range(-0.22, 0.22), 0.35, randf_range(-0.18, 0.18)), Color("#FEF08A"))
	if _bastion_ring != null:
		var bs: float = 1.0 + sin(_anim_clock * 3.6) * 0.05
		_bastion_ring.scale = Vector3(bs, 0.14, bs)
	if _boss_aura_ring != null and _boss_aura_ring.visible:
		var bas: float = 1.0 + sin(_anim_clock * 4.2) * 0.06
		_boss_aura_ring.scale = Vector3(bas, 0.18, bas)
		_boss_aura_ring.rotation.y = _anim_clock * 1.1
	if _boss_marker != null and _boss_marker.visible:
		_boss_marker.rotation.y = _anim_clock * 1.8
		_boss_marker.position.y = model.resolved_height + 0.90 + sin(_anim_clock * 3.2) * 0.05
	if model != null and model.feet_rune_ring != null and is_instance_valid(model.feet_rune_ring):
		model.feet_rune_ring.rotation.y += delta * 1.4


static func z_jitter(id_val: int) -> float:
	return float(((id_val * 37) % 7) - 3) * 0.18


func _build_frozen_glacier_shards() -> Node3D:
	var cluster: Node3D = Node3D.new()
	cluster.name = "FrozenGlacierShards"
	if _ice_crystal_shader == null and ResourceLoader.exists(SH_CRYSTAL_SHARD):
		_ice_crystal_shader = load(SH_CRYSTAL_SHARD) as Shader

	var ice_mat: Material = null
	if _ice_crystal_shader != null:
		var sm: ShaderMaterial = ShaderMaterial.new()
		sm.shader = _ice_crystal_shader
		sm.set_shader_parameter("crystal_color", Color("#0369A1"))
		sm.set_shader_parameter("fresnel_power", 2.0)
		sm.set_shader_parameter("glow_strength", 1.7)
		ice_mat = sm
	else:
		var fb: StandardMaterial3D = StandardMaterial3D.new()
		fb.albedo_color = Color("#0284C7")
		fb.emission_enabled = true
		fb.emission = Color("#38BDF8")
		fb.emission_energy_multiplier = 1.4
		fb.roughness = 0.14
		ice_mat = fb

	var shard_heights: Array[float] = [1.18, 0.96, 1.08]
	for i: int in range(3):
		var ang: float = float(i) * (TAU / 3.0) + 0.35
		var sh_h: float = shard_heights[i] * clampf(model.resolved_height / 1.65, 0.8, 1.4)
		var shard_piv: Node3D = Node3D.new()
		var r_off: float = 0.34
		shard_piv.position = Vector3(cos(ang) * r_off, 0.0, sin(ang) * r_off)
		var tilt: float = deg_to_rad(23.0)
		shard_piv.rotation = Vector3(sin(ang) * tilt, -ang, -cos(ang) * tilt)
		cluster.add_child(shard_piv)

		var shaft: MeshInstance3D = MeshInstance3D.new()
		var scm: CylinderMesh = CylinderMesh.new()
		scm.radial_segments = 6
		scm.bottom_radius = 0.22
		scm.top_radius = 0.12
		scm.height = sh_h * 0.68
		shaft.mesh = scm
		shaft.position = Vector3(0.0, sh_h * 0.34, 0.0)
		shaft.material_override = ice_mat
		shard_piv.add_child(shaft)

		var tip: MeshInstance3D = MeshInstance3D.new()
		var pm: PrismMesh = PrismMesh.new()
		pm.size = Vector3(0.24, sh_h * 0.38, 0.22)
		tip.mesh = pm
		tip.position = Vector3(0.0, sh_h * 0.68 + sh_h * 0.18, 0.0)
		tip.material_override = ice_mat
		shard_piv.add_child(tip)
	return cluster


func sync(
	unit: Dictionary,
	alpha: float,
	lanes: Array[float],
	sim_time: float = -1.0,
	packed: Dictionary = {},
	spell_zones: Array = [],
	fire_radius: float = 2.8,
) -> void:
	if _dying:
		return
	var prev_x: float = float(unit.get("previousX", unit.get("x", 0.0)))
	var cur_x: float = float(unit.get("x", 0.0))
	var lane_idx: int = clampi(int(unit.get("lane", 1)), 0, lanes.size() - 1)
	var lane_z: float = lanes[lane_idx] + z_jitter(unit_id)

	# Detect instant blink/dash (e.g. Nyx Assassinate backline jump!)
	if vfx != null and absf(cur_x - prev_x) > 1.35:
		var old_p: Vector3 = Vector3(prev_x, 0.0, lane_z)
		var new_p: Vector3 = Vector3(cur_x, 0.0, lane_z)
		var b_pal: Dictionary = VfxPool.hero_palette(hero_id)
		vfx.spawn_ring(old_p, b_pal.get("primary", Color("#A855F7")) as Color, 1.25, 0.35)
		vfx.spawn_beam(old_p, new_p, b_pal.get("accent", Color("#E879F9")) as Color, 0.85, 0.22)

	if not packed.is_empty():
		position.x = float(packed.get("x", lerpf(prev_x, cur_x, clampf(alpha, 0.0, 1.0))))
		position.z = float(packed.get("z", lane_z))
		var new_ps: float = float(packed.get("scale", 1.0))
		if absf(new_ps - _pack_scale) > 0.005:
			_pack_scale = new_ps
			if not _drop_animating:
				scale = Vector3.ONE * _pack_scale
	else:
		position.x = lerpf(prev_x, cur_x, clampf(alpha, 0.0, 1.0))
		position.z = lane_z
	if not _drop_animating:
		position.y = 0.0

	var new_star: int = int(unit.get("star", 1))
	if new_star != star:
		star = new_star
		model.setup(hero_id, side, star)
		if is_boss:
			model.set_boss_mode(true)
		hp_bar.position.y = model.resolved_height + (0.45 if is_boss else 0.38)
		hp_bar.set_stars(star)
		if _shield_dome != null and is_instance_valid(_shield_dome):
			_shield_dome.position.y = model.resolved_height * 0.5
		if _cc_prism != null and is_instance_valid(_cc_prism):
			_cc_prism.position.y = model.resolved_height * 0.48
		play_star_up_bounce(new_star)

	if bool(unit.get("boss", false)) and not is_boss:
		_apply_boss_visuals()

	var cur_hp: float = float(unit.get("hp", 0.0))
	var cur_sh: float = float(unit.get("shield", 0.0))
	hp_bar.set_values(cur_hp, float(unit.get("maxHp", 100.0)), cur_sh)
	var cur_sk_cd: float = float(unit.get("skillCd", 0.0))
	hp_bar.set_skill_ratio(1.0 - clampf(cur_sk_cd / max_skill_cd, 0.0, 1.0))

	if cur_sh > _last_shield + 1.0:
		var gained_sh: int = maxi(1, int(round(cur_sh - _last_shield)))
		var dome_g: MeshInstance3D = _ensure_shield_dome()
		if dome_g != null:
			dome_g.visible = true
			_flash_shield_dome(true)
		var now_sh_ms: int = Time.get_ticks_msec()
		if AudioBus != null and now_sh_ms - _last_shield_sfx_ms >= 90:
			_last_shield_sfx_ms = now_sh_ms
			AudioBus.play_archetype_sfx("shield_gain", 0.06, -7.0)
		if vfx != null:
			vfx.damage_number(position, gained_sh, "shield")
	elif cur_sh < _last_shield - 1.0 and cur_hp >= _last_hp - 0.5:
		var absorbed_sh: int = maxi(1, int(round(_last_shield - cur_sh)))
		if cur_sh > 1.0:
			var dome_b: MeshInstance3D = _ensure_shield_dome()
			if dome_b != null:
				dome_b.visible = true
				_flash_shield_dome(false)
		elif vfx != null:
			vfx.spawn_ring(position, Color("#7DD3FC"), 0.95, 0.24)
		var now_blk_ms: int = Time.get_ticks_msec()
		if AudioBus != null and now_blk_ms - _last_shield_sfx_ms >= 90:
			_last_shield_sfx_ms = now_blk_ms
			AudioBus.play_archetype_sfx("shield_block", 0.07, -7.0)
		if vfx != null:
			vfx.damage_number(position, absorbed_sh, "block")
	_last_shield = cur_sh

	if cur_sh > 1.0:
		var dome_vis: MeshInstance3D = _ensure_shield_dome()
		if dome_vis != null:
			dome_vis.visible = true
	elif _shield_dome != null and is_instance_valid(_shield_dome):
		_shield_dome.visible = false

	var st: String = str(unit.get("state", "move"))
	var is_frozen: bool = (sim_time >= 0.0 and float(unit.get("frozenUntil", 0.0)) > sim_time)
	var is_stunned: bool = (not is_frozen) and (st == "stunned" or (sim_time >= 0.0 and float(unit.get("stunUntil", 0.0)) > sim_time))
	var is_weakened: bool = (sim_time >= 0.0 and float(unit.get("weakenUntil", 0.0)) > sim_time)
	var is_hasted: bool = (
		sim_time >= 0.0
		and float(unit.get("hasteFactor", 1.0)) > 1.05
		and float(unit.get("hasteUntil", 0.0)) > sim_time
	)
	var is_burning: bool = false
	if sim_time >= 0.0 and not spell_zones.is_empty():
		for z_var: Variant in spell_zones:
			if not (z_var is Dictionary):
				continue
			var z: Dictionary = z_var as Dictionary
			if str(z.get("spellId", "")) != "fire" or int(z.get("side", -1)) == side:
				continue
			if int(z.get("lane", -1)) != lane_idx:
				continue
			if sim_time + 1e-8 >= float(z.get("starts", 0.0)) and sim_time <= float(z.get("ends", 0.0)):
				if absf(cur_x - float(z.get("x", 0.0))) <= fire_radius:
					is_burning = true
					break

	if is_frozen:
		var ib: Node3D = _ensure_ice_block()
		ib.visible = true
		if not _was_frozen and is_inside_tree():
			var base_s: float = HeroModel.boss_visual_scale() if is_boss else 1.0
			ib.scale = Vector3(0.4, 0.15, 0.4) * base_s
			create_tween().tween_property(ib, "scale", Vector3.ONE * base_s, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif _ice_block != null and is_instance_valid(_ice_block):
		_ice_block.visible = false
	_was_frozen = is_frozen

	if is_stunned:
		_ensure_cc_prism().visible = true
	elif _cc_prism != null and is_instance_valid(_cc_prism):
		_cc_prism.visible = false

	if is_hasted:
		_ensure_haste_ring().visible = true
	elif _haste_ring != null and is_instance_valid(_haste_ring):
		_haste_ring.visible = false

	if model != null:
		var st_kind: int = 0
		if is_frozen:
			st_kind = 1
		elif is_burning:
			st_kind = 2
		elif is_weakened:
			st_kind = 3
		elif is_hasted:
			st_kind = 4
		model.set_status_kind(st_kind)

	if hp_bar != null:
		hp_bar.update_statuses(is_frozen, is_stunned, is_burning, is_weakened, is_hasted, cur_sh > 1.0)

	if _last_hp > 0.0 and cur_hp < _last_hp - 0.5:
		if model != null:
			model.flash_rim(Color("#FFFFFF"), 0.09)
		if role_id == "guardian" and vfx != null:
			# Metallic Bastion Block Ring when a Guardian tank absorbs a blow!
			vfx.spawn_ring(position, Color("#7DD3FC"), 0.95, 0.22)
		if not _drop_animating and is_inside_tree():
			if _hit_squash_tw != null and _hit_squash_tw.is_valid():
				_hit_squash_tw.kill()
			scale = Vector3(1.09, 0.91, 1.09) * _pack_scale
			_hit_squash_tw = create_tween().set_parallel(true)
			_hit_squash_tw.tween_property(self, "scale", Vector3.ONE * _pack_scale, 0.11).set_ease(Tween.EASE_OUT)
			if model != null and (_motion_tw == null or not _motion_tw.is_valid() or not _motion_tw.is_running()):
				var kick_dir: float = -1.0 if side == 0 else 1.0
				var kick_amt: float = 0.13 if role_id == "guardian" else 0.20
				model.position.x = kick_dir * kick_amt
				_hit_squash_tw.tween_property(model, "position:x", 0.0, 0.11).set_ease(Tween.EASE_OUT)
	_last_hp = cur_hp

	var atk_at: float = float(unit.get("attackAt", -10.0))
	var sk_at: float = float(unit.get("skillAt", -10.0))
	var dir_s: float = 1.0 if side == 0 else -1.0

	if sk_at > _last_skill_at:
		_last_skill_at = sk_at
		model.play_state("cast")
		_play_ultimate_motion()
	elif atk_at > _last_attack_at:
		_last_attack_at = atk_at
		model.play_state("attack")
		_play_archetype_attack_motion(dir_s)
	else:
		if st == "move":
			model.play_state("move")
		elif st == "stunned":
			model.play_state("stunned")
		else:
			model.play_state("idle")


func refresh_from_config() -> void:
	if GameData != null and hero_id != "":
		var hd: Dictionary = GameData.get_hero(hero_id)
		if not hd.is_empty():
			role_id = str(hd.get("role", role_id))
			unit_range = float(hd.get("range", unit_range))
			max_skill_cd = maxf(1.0, float(hd.get("skillCooldown", max_skill_cd)))
	if model != null and is_instance_valid(model):
		model.set_team_ring(side)


func _play_ultimate_motion() -> void:
	if model == null:
		return
	if _motion_tw != null:
		_motion_tw.kill()
	var pal: Dictionary = VfxPool.hero_palette(hero_id)
	model.flash_rim(pal.get("accent", Color("#FACC15")) as Color, 0.16)
	model.position = Vector3(0.0, 0.26, 0.0)
	model.scale = Vector3.ONE * 1.18
	_motion_tw = create_tween().set_parallel(true)
	_motion_tw.tween_property(model, "position", Vector3.ZERO, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_motion_tw.tween_property(model, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_star_up_bounce(new_star: int) -> void:
	if _dying or model == null or not is_inside_tree():
		return
	if _motion_tw != null and _motion_tw.is_valid():
		_motion_tw.kill()
	var peak_y: float = 0.42 if new_star >= 3 else 0.26
	var pop_s: float = 1.26 if new_star >= 3 else 1.18
	var rim_c: Color = Color("#FACC15") if new_star >= 3 else Color("#E2E8F0")
	model.flash_rim(rim_c, 0.22)
	model.position = Vector3(0.0, peak_y, 0.0)
	model.scale = Vector3.ONE * pop_s
	_motion_tw = create_tween().set_parallel(true)
	_motion_tw.tween_property(model, "position", Vector3.ZERO, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_motion_tw.tween_property(model, "scale", Vector3.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _play_archetype_attack_motion(dir_s: float) -> void:
	if model == null:
		return
	if _motion_tw != null:
		_motion_tw.kill()
	var pal: Dictionary = VfxPool.hero_palette(hero_id)
	var c_pri: Color = pal.get("primary", Color("#FACC15")) as Color
	var c_acc: Color = pal.get("accent", Color("#FEF08A")) as Color
	var weapon: String = str(pal.get("weapon", "sword"))
	var s_mult: float = 1.0 + float(star - 1) * 0.20
	var now_ms: int = Time.get_ticks_msec()
	if AudioBus != null and now_ms - _last_arch_sfx_ms >= 95:
		_last_arch_sfx_ms = now_ms
		AudioBus.play_archetype_sfx(role_id, 0.08, -9.0)

	var is_melee: bool = (unit_range <= 2.0)
	if is_melee:
		match weapon:
			"hammer":
				# Weighty Maul Slam Squash + Tectonic Ground-Crack Cleave!
				model.position = Vector3(dir_s * 0.36, 0.0, 0.0)
				model.scale = Vector3(1.16, 0.85, 1.16)
				model.rotation.z = 0.0
				_motion_tw = create_tween().set_parallel(true)
				_motion_tw.tween_property(model, "position", Vector3.ZERO, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				_motion_tw.tween_property(model, "scale", Vector3.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			"daggers":
				# High-velocity Assassin Lunge + Twin Cross-Slash Twist!
				model.position = Vector3(dir_s * 0.46, 0.07, 0.0)
				model.rotation.z = -dir_s * 0.16
				model.scale = Vector3.ONE
				_motion_tw = create_tween().set_parallel(true)
				_motion_tw.tween_property(model, "position", Vector3.ZERO, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				_motion_tw.tween_property(model, "rotation:z", 0.0, 0.18)
			_:
				# Royal Broadsword / Vanguard Cleave Lunge!
				var is_guard: bool = (role_id == "guardian")
				model.position = Vector3(dir_s * (0.36 if is_guard else 0.42), 0.04, 0.0)
				model.scale = Vector3(1.10, 0.92, 1.10) if is_guard else Vector3.ONE
				model.rotation.z = -dir_s * (0.08 if is_guard else 0.13)
				_motion_tw = create_tween().set_parallel(true)
				_motion_tw.tween_property(model, "position", Vector3.ZERO, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				_motion_tw.tween_property(model, "scale", Vector3.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				_motion_tw.tween_property(model, "rotation:z", 0.0, 0.20)
		if vfx != null:
			vfx.weapon_melee_attack(position, dir_s, hero_id, s_mult)
		return

	# Ranged basic attack motion (projectiles spawned via BattleController "projectile" event)
	match weapon:
		"bow":
			model.position = Vector3(-dir_s * 0.20, 0.0, 0.0)
			_motion_tw = create_tween()
			_motion_tw.tween_property(model, "position", Vector3.ZERO, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if vfx != null:
				vfx.hit_spark(position + Vector3(dir_s * 0.42, 0.15, 0.0), c_acc)
		"hammer", "sword", "daggers":
			# Overhead Forged Runic Maul / Weapon Hurl Snap (e.g. Orin)!
			model.position = Vector3(dir_s * 0.24, 0.14, 0.0)
			model.rotation.z = -dir_s * 0.12
			_motion_tw = create_tween().set_parallel(true)
			_motion_tw.tween_property(model, "position", Vector3.ZERO, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_motion_tw.tween_property(model, "rotation:z", 0.0, 0.22)
			if vfx != null:
				vfx.spawn_ring(position, c_pri, 0.92, 0.26)
		_:
			# Staff Arcane Levitation Float + Foot Casting Rune!
			var lift_y: float = 0.18 if role_id == "support" else 0.24
			model.position = Vector3(0.0, lift_y, 0.0)
			_motion_tw = create_tween()
			_motion_tw.tween_property(model, "position", Vector3.ZERO, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			if vfx != null:
				vfx.spawn_ring(position, c_acc if role_id == "support" else c_pri, 1.0, 0.28)


func die() -> void:
	if _dying:
		return
	_dying = true
	_drop_animating = false
	if _drop_tw != null and _drop_tw.is_valid():
		_drop_tw.kill()
	if _motion_tw != null and _motion_tw.is_valid():
		_motion_tw.kill()
	if _hit_squash_tw != null and _hit_squash_tw.is_valid():
		_hit_squash_tw.kill()
	if _shield_flash_tw != null and _shield_flash_tw.is_valid():
		_shield_flash_tw.kill()
	if hp_bar != null:
		hp_bar.visible = false
	if _shield_dome != null:
		_shield_dome.visible = false
	if _bastion_ring != null:
		_bastion_ring.visible = false
	if _cc_prism != null:
		_cc_prism.visible = false
	if _ice_block != null:
		_ice_block.visible = false
	if _haste_ring != null:
		_haste_ring.visible = false
	if _boss_aura_ring != null:
		_boss_aura_ring.visible = false
	if _boss_marker != null:
		_boss_marker.visible = false
	if vfx != null:
		vfx.spawn_ring(position, Color("#94A3B8"), 1.15, 0.35)

	var dissolve_dur: float = 0.65
	var dissolve_glow: float = 2.2
	if GameData != null:
		var pres: Dictionary = GameData.presentation()
		var j_var: Variant = pres.get("juice", {})
		if j_var is Dictionary:
			var jd: Dictionary = j_var as Dictionary
			dissolve_dur = clampf(float(jd.get("unitDissolveDuration", 0.65)), 0.15, 2.0)
			dissolve_glow = clampf(float(jd.get("unitDissolveEdgeGlow", 2.2)), 0.0, 6.0)
	var origin_col: Color = VfxPool.origin_color_for_hero(hero_id, Color("#38BDF8") if side == 0 else Color("#FB7185"))

	var hit_beat: float = 0.25
	if model != null:
		model.flash_rim(Color("#FFFFFF"), 0.14)
		model.play_state("death")
		var anim_len: float = model.get_clip_length("death")
		if anim_len > 0.05:
			hit_beat = minf(0.45, anim_len * 0.45)

	if not is_inside_tree():
		queue_free()
		return
	var tw: Tween = create_tween()
	tw.tween_interval(hit_beat)
	tw.tween_callback(func() -> void:
		if model != null and is_instance_valid(model):
			model.play_death_dissolve(origin_col, dissolve_dur, dissolve_glow)
	)
	tw.tween_interval(dissolve_dur + 0.06)
	tw.tween_callback(queue_free)


func _apply_boss_visuals() -> void:
	if is_boss or model == null:
		return
	is_boss = true
	model.set_boss_mode(true)
	if hp_bar != null:
		hp_bar.position.y = model.resolved_height + 0.45
		hp_bar.scale = Vector3.ONE * 1.18
	var boss_scale: float = HeroModel.boss_visual_scale()
	if _shield_dome != null:
		_shield_dome.position = Vector3(0.0, model.resolved_height * 0.5, 0.0)
		_shield_dome.scale = Vector3.ONE * boss_scale
	if _cc_prism != null:
		_cc_prism.position = Vector3(0.0, model.resolved_height * 0.48, 0.0)
		_cc_prism.scale = Vector3.ONE * boss_scale
	if _ice_block != null:
		_ice_block.position = Vector3.ZERO
		_ice_block.scale = Vector3.ONE * boss_scale

	if _boss_aura_ring == null:
		_boss_aura_ring = MeshInstance3D.new()
		_boss_aura_ring.name = "BossAuraRing"
		var btm: TorusMesh = TorusMesh.new()
		btm.inner_radius = 1.05
		btm.outer_radius = 1.24
		btm.rings = 24
		btm.ring_segments = 8
		_boss_aura_ring.mesh = btm
		_boss_aura_ring.scale = Vector3(1.0, 0.18, 1.0)
		_boss_aura_ring.position = Vector3(0.0, 0.04, 0.0)
		var bmat: StandardMaterial3D = StandardMaterial3D.new()
		bmat.albedo_color = Color("#EF4444")
		bmat.emission_enabled = true
		bmat.emission = Color("#F59E0B")
		bmat.emission_energy_multiplier = 2.2
		bmat.roughness = 0.25
		_boss_aura_ring.material_override = bmat
		add_child(_boss_aura_ring)

	if _boss_marker == null:
		_boss_marker = Node3D.new()
		_boss_marker.name = "BossMarker"
		_boss_marker.position = Vector3(0.0, model.resolved_height + 0.90, 0.0)
		add_child(_boss_marker)

		var crown_gold: StandardMaterial3D = StandardMaterial3D.new()
		crown_gold.albedo_color = Color("#FACC15")
		crown_gold.emission_enabled = true
		crown_gold.emission = Color("#F59E0B")
		crown_gold.emission_energy_multiplier = 2.0
		crown_gold.metallic = 0.55
		crown_gold.roughness = 0.25

		var gem_red: StandardMaterial3D = StandardMaterial3D.new()
		gem_red.albedo_color = Color("#EF4444")
		gem_red.emission_enabled = true
		gem_red.emission = Color("#DC2626")
		gem_red.emission_energy_multiplier = 2.6

		var band: MeshInstance3D = MeshInstance3D.new()
		var b_tor: TorusMesh = TorusMesh.new()
		b_tor.inner_radius = 0.18
		b_tor.outer_radius = 0.24
		b_tor.rings = 16
		b_tor.ring_segments = 6
		band.mesh = b_tor
		band.scale = Vector3(1.0, 0.45, 1.0)
		band.material_override = crown_gold
		_boss_marker.add_child(band)

		var spike_m: PrismMesh = PrismMesh.new()
		spike_m.size = Vector3(0.11, 0.24, 0.08)
		for i: int in range(4):
			var ang: float = float(i) * (TAU / 4.0)
			var sp: MeshInstance3D = MeshInstance3D.new()
			sp.mesh = spike_m
			sp.position = Vector3(cos(ang) * 0.20, 0.12, sin(ang) * 0.20)
			sp.rotation.y = -ang
			sp.material_override = crown_gold
			_boss_marker.add_child(sp)

		var core_gem: MeshInstance3D = MeshInstance3D.new()
		var gm: SphereMesh = SphereMesh.new()
		gm.radial_segments = 4
		gm.rings = 2
		gm.radius = 0.11
		gm.height = 0.26
		core_gem.mesh = gm
		core_gem.position = Vector3(0.0, 0.14, 0.0)
		core_gem.material_override = gem_red
		_boss_marker.add_child(core_gem)
