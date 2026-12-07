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

var _num_pool: Array[Label3D] = []
var _proj_pool: Array[MeshInstance3D] = []
var _spark_pool: Array[CPUParticles3D] = []
var _slash_pool: Array[MeshInstance3D] = []
var _rune_pool: Array[MeshInstance3D] = []
var _beam_pool: Array[MeshInstance3D] = []
var _dome_pool: Array[MeshInstance3D] = []
var _pillar_pool: Array[MeshInstance3D] = []
var _burst_pool: Array[CPUParticles3D] = []
var _dust_pool: Array[CPUParticles3D] = []
var _soul_pool: Array[CPUParticles3D] = []
var _spell_zones: Dictionary = {}
var _transient_spell_fx: Array[Node3D] = []
var _active_callouts: Array[Dictionary] = []
var _active_tweens: Array[Tween] = []

var _bold_font: Font = null
var _sh_slash: Shader = null
var _sh_rune: Shader = null
var _sh_beam: Shader = null
var _sh_dome: Shader = null
var _sh_pillar: Shader = null


func _ready() -> void:
	_bold_font = load(FONT_BOLD_PATH) as Font if ResourceLoader.exists(FONT_BOLD_PATH) else null
	_sh_slash = load(SH_SLASH) as Shader if ResourceLoader.exists(SH_SLASH) else null
	_sh_rune = load(SH_RUNE) as Shader if ResourceLoader.exists(SH_RUNE) else null
	_sh_beam = load(SH_BEAM) as Shader if ResourceLoader.exists(SH_BEAM) else null
	_sh_dome = load(SH_DOME) as Shader if ResourceLoader.exists(SH_DOME) else null
	_sh_pillar = load(SH_PILLAR) as Shader if ResourceLoader.exists(SH_PILLAR) else null
	_init_pools()


func _vfx_cfg() -> Dictionary:
	if GameData == null:
		return {}
	return GameData.content.get("vfx", {}) as Dictionary


func _juice_cfg() -> Dictionary:
	if GameData == null:
		return {}
	var pres: Dictionary = GameData.content.get("presentation", {}) as Dictionary
	return pres.get("juice", {}) as Dictionary


func _track_tween(tw: Tween) -> Tween:
	var kept: Array[Tween] = []
	for t: Tween in _active_tweens:
		if t != null and t.is_valid() and t.is_running():
			kept.append(t)
	_active_tweens = kept
	if tw != null:
		_active_tweens.append(tw)
	return tw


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
	_active_callouts.clear()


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


func _init_pools() -> void:
	for i: int in range(38):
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

	# Elongated glowing spear/bolt projectile mesh
	var proj_cyl: CylinderMesh = CylinderMesh.new()
	proj_cyl.top_radius = 0.04
	proj_cyl.bottom_radius = 0.14
	proj_cyl.height = 0.95
	for i: int in range(32):
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = proj_cyl
		mi.visible = false
		mi.material_override = _make_beam_mat(Color("#38BDF8"), 2.8)
		add_child(mi)
		_proj_pool.append(mi)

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
		bmi.material_override = _make_beam_mat(Color("#FACC15"), 2.8)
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
		sm.set_shader_parameter("dome_color", Color(col.r, col.g, col.b, 0.72))
		sm.set_shader_parameter("intensity", 1.55 * _flash_scale())
		mi.material_override = sm
	return mi


static func origin_color_for_hero(hero_id: String, fallback: Color = Color("#FACC15")) -> Color:
	if GameData == null or hero_id == "":
		return fallback
	var h: Dictionary = GameData.get_hero(hero_id)
	var org_id: String = str(h.get("origin", ""))
	var org: Dictionary = GameData.traits_origins.get(org_id, {}) as Dictionary
	return Color(str(org.get("color", fallback.to_html())))


func damage_number(pos: Vector3, value: int, kind: String = "damage") -> void:
	if _num_pool.is_empty():
		return
	var juice: Dictionary = _juice_cfg()
	var vfx_d: Dictionary = _vfx_cfg()
	var crit_thresh: int = int(juice.get("critThreshold", 85))
	var crit_col: Color = Color(str(juice.get("critColor", "#FDE047")))
	var heal_col: Color = Color(str(vfx_d.get("heal", "#4ADE80")))
	var txt_scale: float = clampf(float(juice.get("floatingTextScale", 1.0)), 0.5, 2.0)

	var lbl: Label3D = _num_pool.pop_back()
	lbl.visible = true
	var is_crit: bool = (kind == "crit") or (kind == "damage" and value >= crit_thresh)
	if kind == "heal":
		lbl.text = "+%d" % value
	elif is_crit:
		lbl.text = "%d!" % value
	else:
		lbl.text = str(value)
	var col: Color = Color("#FFFFFF")
	if kind == "heal":
		col = heal_col
	elif kind == "core" or is_crit:
		col = crit_col
	var base_font: int = clampi(42 + value / 12, 42, 68)
	lbl.font_size = clampi(int(round(float(base_font) * 1.26)), 54, 86) if is_crit else base_font
	lbl.outline_size = 6 if lbl.font_size < 54 else 9
	lbl.modulate = Color(col.r, col.g, col.b, 1.0)
	lbl.outline_modulate = Color(0.035, 0.027, 0.06, 1.0)
	lbl.pixel_size = 0.0054 * txt_scale
	var start_p: Vector3 = pos + Vector3(randf_range(-0.24, 0.24), 1.45, randf_range(-0.14, 0.14))
	lbl.position = start_p
	lbl.scale = Vector3.ONE * (1.48 if is_crit else 1.0)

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
		lbl.visible = false
		lbl.scale = Vector3.ONE
		lbl.outline_size = 9
		lbl.modulate = Color.WHITE
		lbl.outline_modulate = Color(0.035, 0.027, 0.06, 1.0)
		_num_pool.append(lbl)
	)


func melee_slash(
	pos: Vector3,
	dir_sign: float,
	color: Color,
	scale_mult: float = 1.0,
	tilt_deg: float = 22.0,
	double_cross: bool = false,
) -> void:
	_spawn_single_slash(pos, dir_sign, color, scale_mult, tilt_deg)
	if double_cross:
		_spawn_single_slash(pos + Vector3(0.0, 0.12, 0.0), dir_sign, color.lightened(0.22), scale_mult * 1.08, -tilt_deg - 16.0)


func guardian_slam(pos: Vector3, dir_sign: float, color: Color, scale_mult: float = 1.0) -> void:
	# Heavy Đỡ Đòn Earthshaker Maul/Shield Slam: horizontal shock-cleave + ground tremor rune!
	_spawn_single_slash(pos + Vector3(0.0, -0.22, 0.0), dir_sign, color.lightened(0.18), scale_mult * 1.18, 4.0)
	spawn_ring(pos + Vector3(dir_sign * 0.65, 0.0, 0.0), color, 1.35 * scale_mult, 0.32)
	hit_spark(pos + Vector3(dir_sign * 0.72, 0.1, 0.0), Color("#FEF08A"))


func vanguard_flurry(pos: Vector3, dir_sign: float, hero_id: String, color: Color, scale_mult: float = 1.0) -> void:
	# Fast Cận Chiến / Sát Thủ Blade Choreography: Twin X-Dagger/Claw Slashes for Nyx/Kira, Broad Arc for Solan/Bjorn!
	var is_dual: bool = hero_id in ["nyx", "kira"]
	melee_slash(pos, dir_sign, color, scale_mult * 1.12, 32.0 if is_dual else 18.0, is_dual)
	if is_dual:
		hit_spark(pos + Vector3(dir_sign * 0.65, 0.2, 0.0), color.lightened(0.3))


func tower_cannon_shot(muzzle_pos: Vector3, to_pos: Vector3, side: int) -> void:
	# High-caliber Arcane Bastion Cannon Bolt plunging from Tower Crown onto enemy!
	var col: Color = Color("#38BDF8") if side == 0 else Color("#EF4444")
	if _proj_pool.is_empty():
		return
	var mi: MeshInstance3D = _proj_pool.pop_back()
	mi.visible = true
	var sm: ShaderMaterial = mi.material_override as ShaderMaterial
	if sm != null:
		sm.set_shader_parameter("beam_color", col)
		sm.set_shader_parameter("fade", 1.0)
		sm.set_shader_parameter("intensity", 3.4 * _flash_scale())

	var end_p: Vector3 = to_pos + Vector3(0.0, 0.85, 0.0)
	mi.position = muzzle_pos
	if muzzle_pos.distance_to(end_p) > 0.2:
		mi.look_at_from_position(muzzle_pos, end_p, Vector3.UP)
		mi.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	mi.scale = Vector3(1.55, 1.45, 1.55)

	var tw: Tween = create_tween()
	tw.tween_property(mi, "position", end_p, 0.16).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		mi.visible = false
		mi.rotation = Vector3.ZERO
		_proj_pool.append(mi)
		spawn_ring(to_pos, col, 1.25, 0.28)
		hit_spark(to_pos, Color("#FEF08A"))
	)


func skill_callout(pos: Vector3, skill_name: String, side: int, y_offset: float = 3.25, is_spell: bool = false) -> void:
	if skill_name == "" or _num_pool.is_empty():
		return
	var lbl: Label3D = _num_pool.pop_back()
	lbl.visible = true
	var col: Color = Color("#FEF08A") if side == 0 else Color("#FCA5A5")
	lbl.text = ("[PHÉP] %s!" % skill_name.to_upper()) if is_spell else ("★ %s!" % skill_name.to_upper())
	lbl.outline_size = 11
	lbl.render_priority = 55
	lbl.outline_render_priority = 54
	lbl.modulate = Color(col.r, col.g, col.b, 1.0)
	lbl.outline_modulate = Color(0.035, 0.027, 0.06, 1.0)
	lbl.font_size = 46
	lbl.pixel_size = 0.0052

	var now_ms: int = Time.get_ticks_msec()
	var kept_callouts: Array[Dictionary] = []
	for c_rec: Dictionary in _active_callouts:
		var age_ms: int = now_ms - int(c_rec.get("time_ms", 0))
		if age_ms <= 850:
			kept_callouts.append(c_rec)

	var pill_w: float = clampf(float(lbl.text.length()) * 0.16 + 0.55, 1.8, 4.4)
	var my_half_w: float = maxf(110.0, (pill_w + 0.12) * 48.0)

	var base_y: float = pos.y + y_offset
	var cand_x: float = pos.x
	var cand_y: float = base_y
	var cam: Camera3D = get_viewport().get_camera_3d() if get_viewport() != null else null
	if cam != null:
		var vp_sz: Vector2 = get_viewport().get_visible_rect().size
		var offsets: Array[Vector2] = [
			Vector2(0.0, 0.0),
			Vector2(0.0, 0.62),
			Vector2(0.0, 1.24),
			Vector2(0.0, -0.62),
			Vector2(0.0, -1.24),
			Vector2(-3.9, 0.0),
			Vector2(3.9, 0.0),
			Vector2(-3.9, 0.62),
			Vector2(3.9, 0.62),
			Vector2(-3.9, -0.62),
			Vector2(3.9, -0.62),
			Vector2(0.0, 1.86),
			Vector2(-3.9, -1.24),
			Vector2(3.9, -1.24),
		]
		var found_clear: bool = false
		var best_score: float = -INF
		var best_x: float = pos.x
		var best_y: float = base_y
		for off: Vector2 in offsets:
			var cx: float = pos.x + off.x
			var cy: float = maxf(1.2, base_y + off.y)
			var sp: Vector2 = cam.unproject_position(Vector3(cx, cy, pos.z))
			var in_bounds: bool = sp.y >= 108.0 and sp.x >= my_half_w + 14.0 and sp.x <= vp_sz.x - my_half_w - 14.0
			var overlaps: bool = false
			var min_clear: float = 9999.0
			for c_rec2: Dictionary in kept_callouts:
				var cp: Vector3 = c_rec2.get("pos", Vector3.ZERO) as Vector3
				var op: Vector2 = cam.unproject_position(cp)
				var other_half_w: float = float(c_rec2.get("half_w_px", 110.0))
				var dx_gap: float = absf(sp.x - op.x) - (my_half_w + other_half_w + 14.0)
				var dy_gap: float = absf(sp.y - op.y) - 36.0
				if dx_gap < 0.0 and dy_gap < 0.0:
					overlaps = true
				min_clear = minf(min_clear, maxf(dx_gap, dy_gap))
			if in_bounds and not overlaps:
				cand_x = cx
				cand_y = cy
				found_clear = true
				break
			if sp.y >= 108.0:
				var edge_pen: float = minf(sp.x - (my_half_w + 14.0), (vp_sz.x - my_half_w - 14.0) - sp.x)
				var score: float = min_clear + minf(0.0, edge_pen)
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
				if absf(cp.x - cand_x) < 4.2 and absf(cp.z - pos.z) < 2.6 and absf(cp.y - cand_y) < 0.72:
					overlaps = true
					break
			if not overlaps:
				break
			stack_idx += 1
			cand_y += 0.74
			if stack_idx >= 2:
				cand_x = pos.x + (0.35 if stack_idx % 2 == 0 else -0.35)

	kept_callouts.append({ "pos": Vector3(cand_x, cand_y, pos.z), "time_ms": now_ms, "half_w_px": my_half_w })
	_active_callouts = kept_callouts

	lbl.position = Vector3(cand_x, cand_y, pos.z)
	lbl.scale = Vector3.ONE * 0.55

	var pill: MeshInstance3D = lbl.get_node_or_null("PillBg") as MeshInstance3D
	if pill == null:
		pill = MeshInstance3D.new()
		pill.name = "PillBg"
		var qm: QuadMesh = QuadMesh.new()
		qm.size = Vector2(2.6, 0.44)
		pill.mesh = qm
		pill.position = Vector3.ZERO
		var pmat: StandardMaterial3D = StandardMaterial3D.new()
		pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		pmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		pmat.billboard_keep_scale = true
		pmat.no_depth_test = true
		pmat.render_priority = 53
		pmat.albedo_color = Color(0.035, 0.027, 0.06, 0.98)
		pill.material_override = pmat
		lbl.add_child(pill)
	(pill.mesh as QuadMesh).size = Vector2(pill_w, 0.44)
	pill.visible = true
	var pill_mat: StandardMaterial3D = pill.material_override as StandardMaterial3D
	if pill_mat != null:
		pill_mat.render_priority = 53
		pill_mat.no_depth_test = true
		pill_mat.albedo_color = Color(0.035, 0.027, 0.06, 0.98)

	var border_col: Color = Color("#FACC15") if side == 0 else Color("#EF4444")
	var border: MeshInstance3D = lbl.get_node_or_null("BorderBg") as MeshInstance3D
	if border == null:
		border = MeshInstance3D.new()
		border.name = "BorderBg"
		var bqm: QuadMesh = QuadMesh.new()
		bqm.size = Vector2(2.68, 0.52)
		border.mesh = bqm
		border.position = Vector3.ZERO
		var bmat: StandardMaterial3D = StandardMaterial3D.new()
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		bmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		bmat.billboard_keep_scale = true
		bmat.no_depth_test = true
		bmat.render_priority = 52
		bmat.albedo_color = Color(border_col.r, border_col.g, border_col.b, 0.95)
		border.material_override = bmat
		lbl.add_child(border)
	(border.mesh as QuadMesh).size = Vector2(pill_w + 0.08, 0.52)
	border.visible = true
	var border_mat: StandardMaterial3D = border.material_override as StandardMaterial3D
	if border_mat != null:
		border_mat.render_priority = 52
		border_mat.no_depth_test = true
		border_mat.albedo_color = Color(border_col.r, border_col.g, border_col.b, 0.95)

	var sync_alpha: Callable = func(a: float) -> void:
		lbl.modulate = Color(col.r, col.g, col.b, a)
		lbl.outline_modulate = Color(0.035, 0.027, 0.06, a)
		if pill_mat != null:
			pill_mat.albedo_color = Color(0.035, 0.027, 0.06, 0.98 * a)
		if border_mat != null:
			border_mat.albedo_color = Color(border_col.r, border_col.g, border_col.b, 0.95 * a)

	var tw_alpha: Tween = create_tween()
	tw_alpha.tween_interval(0.95)
	tw_alpha.tween_method(sync_alpha, 1.0, 0.0, 0.25).set_ease(Tween.EASE_IN)

	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(lbl, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "position:y", lbl.position.y + 0.85, 1.20).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func() -> void:
		lbl.visible = false
		lbl.scale = Vector3.ONE
		lbl.outline_size = 9
		lbl.render_priority = 22
		lbl.outline_render_priority = 21
		lbl.modulate = Color.WHITE
		lbl.outline_modulate = Color(0.035, 0.027, 0.06, 1.0)
		if is_instance_valid(pill):
			pill.visible = false
		if is_instance_valid(border):
			border.visible = false
		_num_pool.append(lbl)
	)


func _spawn_single_slash(pos: Vector3, dir_sign: float, color: Color, scale_mult: float, tilt_deg: float) -> void:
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
		smat.set_shader_parameter("slash_color", color)
		smat.set_shader_parameter("intensity", 2.5 * _flash_scale())
		smat.set_shader_parameter("progress", 0.05)
		var tw: Tween = create_tween()
		tw.tween_method(func(v: float) -> void:
			smat.set_shader_parameter("progress", v)
		, 0.05, 1.0, 0.25)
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
	if _proj_pool.is_empty():
		return
	var role_id: String = ""
	if GameData != null and hero_id != "":
		role_id = str(GameData.get_hero(hero_id).get("role", ""))
	var is_ranger: bool = (role_id == "ranger")
	var use_arc: float = arc_h if arc_h >= 0.0 else (0.14 if is_ranger else 0.78)
	var half_dur: float = 0.075 if is_ranger else 0.115

	var mi: MeshInstance3D = _proj_pool.pop_back()
	mi.visible = true
	var sm: ShaderMaterial = mi.material_override as ShaderMaterial
	if sm != null:
		sm.set_shader_parameter("beam_color", color)
		sm.set_shader_parameter("fade", 1.0)
		sm.set_shader_parameter("intensity", (3.2 if is_ranger else 2.8) * _flash_scale())

	var start_p: Vector3 = from_pos + Vector3(0.0, 1.02 if is_ranger else 1.22, 0.0)
	var end_p: Vector3 = to_pos + Vector3(0.0, 0.90, 0.0)
	var mid_p: Vector3 = (start_p + end_p) * 0.5 + Vector3(0.0, use_arc, 0.0)
	mi.position = start_p
	if start_p.distance_to(end_p) > 0.2:
		mi.look_at_from_position(start_p, end_p, Vector3.UP)
		mi.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	# Sleek piercing arrow/bolt for Rangers vs wide glowing Arcane Comet Orb for Mages/Supports!
	mi.scale = Vector3(0.68, 1.38, 0.68) if is_ranger else Vector3(1.32, 0.92, 1.32)

	var tw: Tween = create_tween()
	tw.tween_property(mi, "position", mid_p, half_dur).set_ease(Tween.EASE_OUT)
	tw.tween_property(mi, "position", end_p, half_dur).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		mi.visible = false
		mi.rotation = Vector3.ZERO
		_proj_pool.append(mi)
		hit_spark(to_pos, color)
		if not is_ranger:
			spawn_ring(to_pos, color, 0.88, 0.24)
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
	var rmi: MeshInstance3D = _rune_pool.pop_back()
	rmi.visible = true
	rmi.position = Vector3(pos.x, 0.055, pos.z)
	rmi.scale = Vector3(radius, 1.0, radius)
	var rmat: ShaderMaterial = rmi.material_override as ShaderMaterial
	if rmat != null:
		rmat.set_shader_parameter("rune_color", color)
		rmat.set_shader_parameter("intensity", 2.2 * _flash_scale())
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
		pmat.set_shader_parameter("intensity", 2.7 * _flash_scale() * intensity_mult)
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
		dmat.set_shader_parameter("dome_color", color)
		dmat.set_shader_parameter("intensity", 2.0 * _flash_scale() * intensity_mult)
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
		sm.set_shader_parameter("intensity", 3.0 * _flash_scale())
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
	charge_ring(caster_pos, origin_color_for_hero(hero_id), 1.95, 0.28)
	var resolved_lbl: String = skill_label
	if resolved_lbl == "" and GameData != null:
		resolved_lbl = str(GameData.get_hero(hero_id).get("ability", ""))
	if resolved_lbl != "":
		skill_callout(caster_pos, resolved_lbl, side, callout_y)

	match hero_id:
		"solan": # Phán Quyết Bình Minh — Giant descending Golden Sky-Sword + Solar Pillar!
			_spawn_sky_sword(imp, Color("#FACC15"))
			spawn_pillar(imp, Color("#FDE047"), 1.15, 1.25, 0.62)
			spawn_ring(imp, Color("#FACC15"), 2.4, 0.58)
			_trigger_burst(imp + Vector3(0, 0.8, 0), Color("#FEF08A"), 24)
		"seren": # Thái Dương Hạ San — Blinding Solar Flare column + Stun Rune
			spawn_pillar(imp, Color("#FEF08A"), 1.35, 1.5, 0.65)
			spawn_ring(imp, Color("#F59E0B"), 2.5, 0.62)
			spawn_dome(imp, Color("#FDE047"), 1.6, 0.48)
		"aurelia": # Lăng Kính Hộ Thể — Prismatic Rainbow/Gold Beam + Barrier Dome
			spawn_beam(caster_pos, caster_pos + Vector3(dir_s * 1.6, 0, 0), Color("#FEF08A"), 1.2, 0.42)
			spawn_dome(caster_pos, Color("#FDE047"), 1.55, 0.72)
			spawn_ring(caster_pos, Color("#FACC15"), 1.8, 0.5)
		"ezran": # Cung Ánh Sáng — High-energy Mystic Shot Laser!
			spawn_beam(caster_pos, imp, Color("#38BDF8"), 1.55, 0.38)
			spawn_ring(imp, Color("#FDE047"), 1.5, 0.42)
			_trigger_burst(imp + Vector3(0, 0.9, 0), Color("#7DD3FC"), 20)
		"brann": # Rễ Cây Hồi Sinh — Emerald Nature Pulse + Healing Pillar
			spawn_ring(caster_pos, Color("#22C55E"), 3.0, 0.68)
			spawn_pillar(caster_pos, Color("#4ADE80"), 1.1, 0.85, 0.65)
			_trigger_burst(caster_pos + Vector3(0, 0.8, 0), Color("#86EFAC"), 22)
		"lyra": # Mưa Tên Băng Lâm — 5-Arrow Emerald-Frost Volley!
			spawn_ring(caster_pos, Color("#4ADE80"), 1.3, 0.35)
			for i: int in range(-2, 3):
				var spread_target: Vector3 = imp + Vector3(float(i) * 0.35, 0.0, float(i) * 0.38)
				ranged_projectile(caster_pos, spread_target, "lyra", Color("#67E8F9"), 0.85 + absf(float(i)) * 0.15)
		"faelynn": # Phấn Hoa Mộng Mị — Swirling Magenta-Grove Dream Bloom
			spawn_ring(imp, Color("#E879F9"), 3.0, 0.70)
			spawn_dome(imp, Color("#4ADE80"), 1.9, 0.55)
			_trigger_burst(imp + Vector3(0, 1.0, 0), Color("#F0ABFC"), 22)
		"kira": # Vồ Mồi Hoang Dã — Twin Ferocious Claw X-Slash + Lifesteal Siphon
			melee_slash(imp, dir_s, Color("#4ADE80"), 1.45, 28.0, true)
			ranged_projectile(imp, caster_pos, "kira", Color("#22C55E"), 0.55)
		"nyx": # Ám Sát Hư Không — Blink Void Puff + Crimson-Violet X-Dagger Slash!
			spawn_ring(caster_pos, Color("#9333EA"), 1.2, 0.35)
			melee_slash(imp, dir_s, Color("#E879F9"), 1.55, 34.0, true)
			_trigger_burst(imp + Vector3(0, 0.9, 0), Color("#C084FC"), 22)
		"vesper": # Vùng Trói Hắc Ám — Dark Abyssal Pool + Binding Vortex
			spawn_ring(imp, Color("#A855F7"), 3.0, 0.78)
			spawn_pillar(imp, Color("#9333EA"), 1.25, 0.9, 0.68)
			spawn_beam(caster_pos, imp, Color("#C084FC"), 1.1, 0.35)
		"zhar": # Đứt Gãy Hư Không — Jagged Purple Void Spikes Erupting!
			_spawn_crystal_spikes(imp, Color("#A855F7"), 5)
			spawn_ring(imp, Color("#C084FC"), 2.1, 0.55)
			ranged_projectile(imp, caster_pos, "zhar", Color("#EF4444"), 0.45)
		"vael": # Mưa Đạn Hư Không — 6 Homing Plasma Void Missiles!
			for m_i: int in range(6):
				var z_off: float = (float(m_i % 3) - 1.0) * 0.55
				ranged_projectile(caster_pos + Vector3(0, 0.4, z_off * 0.5), imp + Vector3(float(m_i) * 0.2, 0, z_off), "vael", Color("#E879F9"), 1.1 + float(m_i) * 0.14)
		"kael": # Tối Hậu Thư Băng Giá — Unbreakable Ice Dome + Glacial Fissure
			spawn_dome(caster_pos, Color("#38BDF8"), 1.75, 0.75)
			spawn_ring(imp, Color("#7DD3FC"), 2.5, 0.58)
			_spawn_crystal_spikes(imp, Color("#BAE6FD"), 4)
		"isolde": # Hầm Mộ Vĩnh Cửu — Giant Ice Obelisk + Frost Nova!
			_spawn_crystal_spikes(imp, Color("#38BDF8"), 6)
			spawn_dome(imp, Color("#7DD3FC"), 2.1, 0.68)
			spawn_ring(imp, Color("#BAE6FD"), 2.6, 0.65)
		"bjorn": # Bão Tuyết Càn Quét — Heavy Frost Cleave + Blizzard Vortex
			melee_slash(imp, dir_s, Color("#7DD3FC"), 1.68, 14.0, false)
			spawn_ring(imp, Color("#38BDF8"), 2.2, 0.55)
			_trigger_burst(imp + Vector3(0, 0.9, 0), Color("#E0F2FE"), 20)
		"mira": # Sóng Thuỷ Triều — Cascading Aqua-Emerald Healing Wave!
			spawn_beam(caster_pos, caster_pos + Vector3(dir_s * 2.4, 0, 0), Color("#06B6D4"), 1.65, 0.48)
			spawn_pillar(caster_pos, Color("#22D3EE"), 0.95, 0.85, 0.58)
			spawn_ring(caster_pos, Color("#34D399"), 2.4, 0.55)
		"raiko": # Bão Sấm Sét — Overhead Thunderbolt + Forked Chain Lightning!
			spawn_pillar(imp, Color("#60A5FA"), 0.65, 1.8, 0.36)
			spawn_beam(caster_pos, imp, Color("#FEF08A"), 1.25, 0.28)
			spawn_beam(imp, imp + Vector3(dir_s * 1.6, 0.2, 0.55), Color("#38BDF8"), 0.95, 0.30)
			spawn_ring(imp, Color("#60A5FA"), 2.4, 0.48)
		"orin": # Hoả Dương Hiệu Triệu — Molten Forge Pillar + Magma Shockwave
			spawn_pillar(imp, Color("#F97316"), 1.15, 1.15, 0.55)
			spawn_ring(imp, Color("#FB923C"), 2.2, 0.52)
			_trigger_burst(imp + Vector3(0, 1.0, 0), Color("#FDE047"), 26)
		"zephyr": # Mắt Bão Hộ Vệ — Swirling Cyan Wind Tornado + Dual Storm Domes
			spawn_pillar(caster_pos, Color("#67E8F9"), 1.25, 1.35, 0.68)
			spawn_dome(caster_pos, Color("#38BDF8"), 1.65, 0.68)
			spawn_ring(caster_pos, Color("#A5F3FC"), 2.5, 0.55)
		"lumi": # Khúc Ca Bầu Trời — Twin Harmonic Starlight Chords!
			spawn_ring(caster_pos, Color("#FDE047"), 2.8, 0.62)
			spawn_ring(caster_pos, Color("#38BDF8"), 1.9, 0.48)
			spawn_pillar(caster_pos, Color("#FEF08A"), 0.95, 0.9, 0.55)
		_:
			var o_col: Color = origin_color_for_hero(hero_id)
			spawn_pillar(imp, o_col, 1.0, 1.1, 0.5)
			spawn_ring(imp, o_col, 2.0, 0.5)


func _spawn_sky_sword(pos: Vector3, col: Color, hold_dur: float = 0.24) -> void:
	var holder: Node3D = Node3D.new()
	holder.position = Vector3(pos.x, 5.2, pos.z)
	add_child(holder)
	_register_transient_spell_fx(holder)

	var blade: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.32, 3.4, 0.10)
	blade.mesh = bm
	blade.material_override = _make_beam_mat(col, 3.4)
	holder.add_child(blade)

	var guard: MeshInstance3D = MeshInstance3D.new()
	var gm: BoxMesh = BoxMesh.new()
	gm.size = Vector3(1.15, 0.22, 0.22)
	guard.mesh = gm
	guard.position = Vector3(0.0, 1.1, 0.0)
	guard.material_override = _make_beam_mat(Color("#FFFFFF"), 3.0)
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
	var mat: Material = _make_beam_mat(col, 2.5)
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


func merge_beam(from_pos: Vector3, to_pos: Vector3) -> void:
	spawn_beam(from_pos, to_pos, Color("#FACC15"), 1.35, 0.45)
	var orb: MeshInstance3D = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.24
	sm.height = 0.48
	orb.mesh = sm
	var omat: StandardMaterial3D = StandardMaterial3D.new()
	omat.albedo_color = Color("#FEF08A")
	omat.emission_enabled = true
	omat.emission = Color("#FACC15")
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
	var rmi: MeshInstance3D = _rune_pool.pop_back()
	rmi.visible = true
	rmi.position = Vector3(pos.x, 0.06, pos.z)
	rmi.scale = Vector3(radius, 1.0, radius)
	var rmat: ShaderMaterial = rmi.material_override as ShaderMaterial
	if rmat != null:
		rmat.set_shader_parameter("rune_color", color)
		rmat.set_shader_parameter("intensity", 2.5 * _flash_scale())
		rmat.set_shader_parameter("progress", 0.92)
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_method(func(v: float) -> void:
			rmat.set_shader_parameter("progress", v)
		, 0.92, 0.12, duration)
		tw.tween_property(rmi, "scale", Vector3(radius * 0.42, 1.0, radius * 0.42), duration).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(func() -> void:
			rmi.visible = false
			_rune_pool.append(rmi)
		)
	else:
		rmi.visible = false
		_rune_pool.append(rmi)


func star_up_vfx(pos: Vector3, new_star: int = 2, announce: bool = false) -> void:
	if new_star >= 3:
		charge_ring(pos, Color("#FDE047"), 2.8, 0.26)
		spawn_pillar(pos, Color("#FACC15"), 1.35, 1.65, 0.72)
		spawn_ring(pos, Color("#FACC15"), 2.45, 0.58)
		spawn_ring(pos, Color("#FEF08A"), 1.65, 0.42)
		_trigger_burst(pos + Vector3(0.0, 1.1, 0.0), Color("#FDE047"), 30)
	else:
		spawn_pillar(pos, Color("#E2E8F0"), 1.05, 1.15, 0.42)
		spawn_ring(pos, Color("#38BDF8"), 1.85, 0.45)
		_trigger_burst(pos + Vector3(0.0, 0.9, 0.0), Color("#BAE6FD"), 18)
	if announce:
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


func death_soul_burst(pos: Vector3, victim_side: int) -> void:
	var soul_col: Color = Color("#60A5FA") if victim_side == 0 else Color("#FB7185")
	spawn_pillar(pos, soul_col.lightened(0.2), 0.72, 1.05, 0.45)
	spawn_ring(pos, soul_col, 1.45, 0.40)
	if not _soul_pool.is_empty():
		var sp: CPUParticles3D = _soul_pool.pop_back()
		sp.amount = maxi(6, int(round(14.0 * _quality_mult())))
		sp.color = soul_col.lightened(0.35)
		sp.position = pos + Vector3(0.0, 0.55, 0.0)
		sp.restart()
		sp.emitting = true
		get_tree().create_timer(0.62).timeout.connect(func() -> void:
			if is_instance_valid(sp):
				sp.emitting = false
				_soul_pool.append(sp)
		)
	else:
		_trigger_burst(pos + Vector3(0.0, 0.75, 0.0), soul_col.lightened(0.4), 16)


func tower_collapse_debris(pos: Vector3, chip_count: int = 9) -> void:
	deploy_dust(pos, Color("#94A3B8"))
	var stone_mat: StandardMaterial3D = StandardMaterial3D.new()
	stone_mat.albedo_color = Color("#64748B")
	stone_mat.roughness = 0.88
	var count: int = maxi(2, int(round(float(chip_count) * _quality_mult())))
	for i: int in range(count):
		var chunk: MeshInstance3D = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		var sz: float = randf_range(0.24, 0.44)
		bm.size = Vector3(sz, sz * randf_range(0.65, 1.15), sz * randf_range(0.75, 1.25))
		chunk.mesh = bm
		chunk.material_override = stone_mat
		var start_p: Vector3 = pos + Vector3(randf_range(-0.55, 0.55), randf_range(0.9, 2.2), randf_range(-0.55, 0.55))
		chunk.position = start_p
		add_child(chunk)
		_register_transient_spell_fx(chunk)
		var ang: float = float(i) * TAU / float(count) + randf_range(-0.25, 0.25)
		var dist: float = randf_range(1.1, 2.5)
		var end_p: Vector3 = Vector3(pos.x + cos(ang) * dist, 0.14, pos.z + sin(ang) * dist)
		var arc_h: float = randf_range(1.1, 2.4)
		var dur: float = randf_range(0.52, 0.80)
		var rot_target: Vector3 = Vector3(randf_range(-8.0, 8.0), randf_range(-8.0, 8.0), randf_range(-8.0, 8.0))
		var tw: Tween = chunk.create_tween().set_parallel(true)
		tw.tween_property(chunk, "position:x", end_p.x, dur).set_ease(Tween.EASE_OUT)
		tw.tween_property(chunk, "position:z", end_p.z, dur).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(u: float) -> void:
			chunk.position.y = lerpf(start_p.y, end_p.y, u) + 4.0 * arc_h * u * (1.0 - u)
		, 0.0, 1.0, dur)
		tw.tween_property(chunk, "rotation", rot_target, dur)
		tw.chain().tween_interval(0.75)
		tw.chain().tween_property(chunk, "scale", Vector3.ZERO, 0.25).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(func() -> void:
			_cleanup_transient_spell_fx(chunk)
		)


func star_burst(pos: Vector3, dur_mult: float = 1.0) -> void:
	spawn_pillar(pos, Color("#FDE047"), 1.15, 1.25, 0.58 * dur_mult)
	spawn_ring(pos, Color("#FACC15"), 2.0, 0.52 * dur_mult)
	_trigger_burst(pos + Vector3(0.0, 1.0, 0.0), Color("#FEF08A"), 26)


func boss_intro_vfx(boss_hero: String, pos: Vector3) -> void:
	var col: Color = origin_color_for_hero(boss_hero, Color("#EF4444"))
	var dm: float = 2.0 if (QA != null and QA.active) else 1.0
	spawn_pillar(pos, col, 1.4, 1.75, 0.72 * dm)
	spawn_ring(pos, Color("#EF4444"), 3.0, 0.62 * dm)
	spawn_ring(pos, Color("#FACC15"), 2.1, 0.48 * dm)
	_trigger_burst(pos + Vector3(0.0, 1.1, 0.0), col.lightened(0.25), 28)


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
		"brann":
			# Ring of jagged earth-brown & vine-green root spikes + earth rings
			_spawn_crystal_spikes(p, Color("#84CC16"), 7, 0.56 * dm)
			_spawn_crystal_spikes(p + Vector3(0.45, 0.0, 0.35), Color("#92400E"), 5, 0.56 * dm)
			spawn_ring(p, Color("#A16207"), 2.95, 0.62 * dm)
			spawn_ring(p, Color("#4ADE80"), 2.05, 0.52 * dm)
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
		"seren":
			# Radiant holy golden pillar + crimson/gold sword rune ring
			spawn_pillar(p, Color("#FDE047"), 1.35, 1.65, 0.65 * dm)
			_spawn_sky_sword(p, Color("#FACC15"), 0.45 * dm)
			spawn_ring(p, Color("#EF4444"), 2.75, 0.58 * dm)
			spawn_ring(p, Color("#FACC15"), 1.95, 0.48 * dm)
		"zhar":
			# Dark void vortex rings shrinking inward with deep indigo/crimson core burst
			charge_ring(p, Color("#6D28D9"), 3.05, 0.44 * dm)
			charge_ring(p, Color("#DC2626"), 2.15, 0.36 * dm)
			spawn_dome(p, Color("#7C3AED"), 1.85, 0.56 * dm)
			_trigger_burst(p + Vector3(0.0, 0.9, 0.0), Color("#EF4444"), 26)
		"vesper":
			# Cosmic nebula star burst in vivid magenta & electric cyan
			star_burst(p, dm)
			spawn_ring(p, Color("#E879F9"), 3.15, 0.65 * dm)
			spawn_ring(p, Color("#22D3EE"), 2.25, 0.55 * dm)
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
	_trigger_burst(pos + Vector3(0.0, 1.4, 0.0), Color("#FDBA74"), 32)


func pulse_wave(lane_z: float, side: int) -> void:
	var col: Color = Color("#38BDF8") if side == 0 else Color("#FB7185")
	spawn_beam(Vector3(-12.0, 0.0, lane_z), Vector3(12.0, 0.0, lane_z), col, 2.2, 0.52)
	for x_i: int in range(-10, 11, 5):
		spawn_ring(Vector3(float(x_i), 0.0, lane_z), col, 1.8, 0.48)
		_trigger_burst(Vector3(float(x_i), 0.6, lane_z), col, 12)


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
) -> void:
	var col: Color = color if color.r >= 0.0 else _default_spell_color(spell_id)
	var use_dur: float = clampf(duration, 0.18, 0.55)
	var flash_m: float = _flash_scale()

	spawn_ring(from_pos, col, 0.95, 0.28)

	var bolt: Node3D = Node3D.new()
	bolt.name = "SpellLaunchArc"
	bolt.position = from_pos
	add_child(bolt)
	_register_transient_spell_fx(bolt)

	var orb: MeshInstance3D = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.24
	sm.height = 0.48
	orb.mesh = sm
	var omat: StandardMaterial3D = StandardMaterial3D.new()
	omat.albedo_color = col.lerp(Color.WHITE, 0.42)
	omat.emission_enabled = true
	omat.emission = col
	omat.emission_energy_multiplier = 3.2 * flash_m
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
	hmat.albedo_color = Color(col.r, col.g, col.b, 0.45 * flash_m)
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
	tail_mi.material_override = _make_beam_mat(col, 2.8 * flash_m)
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
		p.y += sin(t * PI) * 2.65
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
	var holder: Node3D = Node3D.new()
	holder.position = Vector3(pos.x, 0.05, pos.z)
	add_child(holder)

	var use_warn: float = maxf(0.18, warn_time)

	var rune_mi: MeshInstance3D = MeshInstance3D.new()
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(radius * 2.0, radius * 2.0)
	rune_mi.mesh = pm
	if _sh_rune != null:
		var rmat: ShaderMaterial = ShaderMaterial.new()
		rmat.shader = _sh_rune
		rmat.set_shader_parameter("rune_color", color)
		rmat.set_shader_parameter("progress", 0.15)
		rmat.set_shader_parameter("intensity", 2.0 * _flash_scale())
		rune_mi.material_override = rmat
		var rtw: Tween = holder.create_tween()
		rtw.tween_method(func(v: float) -> void:
			rmat.set_shader_parameter("progress", v)
		, 0.15, 0.85, use_warn)
	holder.add_child(rune_mi)

	# Pulsing target reticle ring expanding toward perimeter
	var reticle: Node3D = Node3D.new()
	reticle.name = "TelegraphReticle"
	holder.add_child(reticle)

	var ring_mi: MeshInstance3D = MeshInstance3D.new()
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = radius * 0.86
	tm.outer_radius = radius * 0.96
	tm.rings = 24
	tm.ring_segments = 6
	ring_mi.mesh = tm
	ring_mi.scale = Vector3(0.25, 0.16, 0.25)
	var ring_mat: StandardMaterial3D = StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.albedo_color = Color(color.r, color.g, color.b, 0.85)
	ring_mi.material_override = ring_mat
	reticle.add_child(ring_mi)
	reticle.create_tween().tween_property(ring_mi, "scale", Vector3(1.0, 0.16, 1.0), use_warn).set_ease(Tween.EASE_OUT)

	# High falling-object preview reticle above target
	var high_ring: MeshInstance3D = MeshInstance3D.new()
	var htm: TorusMesh = TorusMesh.new()
	htm.inner_radius = 0.55
	htm.outer_radius = 0.72
	htm.rings = 18
	htm.ring_segments = 6
	high_ring.mesh = htm
	high_ring.scale = Vector3(1.0, 0.2, 1.0)
	high_ring.position = Vector3(0.0, 3.2, 0.0)
	high_ring.material_override = ring_mat
	reticle.add_child(high_ring)
	reticle.create_tween().tween_property(high_ring, "position:y", 0.35, use_warn).set_ease(Tween.EASE_IN)

	var meteor_node: Node3D = null
	if spell_id == "fire":
		meteor_node = Node3D.new()
		meteor_node.name = "FireMeteor"
		var dir_x: float = 1.0 if side == 0 else -1.0
		var m_start: Vector3 = Vector3(-dir_x * 6.5, 9.5, 0.0)
		meteor_node.position = m_start
		holder.add_child(meteor_node)

		var core_mi: MeshInstance3D = MeshInstance3D.new()
		var sm: SphereMesh = SphereMesh.new()
		sm.radius = 0.58
		sm.height = 1.16
		core_mi.mesh = sm
		var cmat: StandardMaterial3D = StandardMaterial3D.new()
		cmat.albedo_color = Color("#FEF08A")
		cmat.emission_enabled = true
		cmat.emission = Color("#F97316")
		cmat.emission_energy_multiplier = 3.2 * _flash_scale()
		core_mi.material_override = cmat
		meteor_node.add_child(core_mi)

		var tail_p: CPUParticles3D = _make_burst_particles(18, 0.36, 2.2, 0.20)
		tail_p.one_shot = false
		tail_p.color = Color("#FB923C")
		tail_p.gravity = Vector3(0.0, 1.8, 0.0)
		meteor_node.add_child(tail_p)
		tail_p.emitting = true

		meteor_node.create_tween().tween_property(meteor_node, "position", Vector3(0.0, 0.45, 0.0), use_warn).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	var storm_node: Node3D = null
	if spell_id == "lightning":
		storm_node = Node3D.new()
		storm_node.name = "StormCloudTelegraph"
		storm_node.position = Vector3(0.0, 4.35, 0.0)
		storm_node.scale = Vector3(0.35, 0.35, 0.35)
		holder.add_child(storm_node)

		var sc_mat: StandardMaterial3D = StandardMaterial3D.new()
		sc_mat.albedo_color = Color(0.075, 0.098, 0.155, 0.88)
		sc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sc_mat.emission_enabled = true
		sc_mat.emission = Color("#1E293B")
		sc_mat.emission_energy_multiplier = 0.5
		sc_mat.roughness = 0.92
		var cloud_offsets: Array[Vector3] = [
			Vector3(0.0, 0.0, 0.0),
			Vector3(-0.56, -0.05, 0.22),
			Vector3(0.56, -0.05, -0.18),
			Vector3(0.20, 0.20, 0.26),
			Vector3(-0.26, 0.16, -0.26),
		]
		for coff: Vector3 in cloud_offsets:
			var cpuff: MeshInstance3D = MeshInstance3D.new()
			var csm: SphereMesh = SphereMesh.new()
			csm.radius = 0.52
			csm.height = 0.72
			cpuff.mesh = csm
			cpuff.position = coff
			cpuff.material_override = sc_mat
			storm_node.add_child(cpuff)

		var spark_mat: Material = _make_beam_mat(Color("#FEF08A"), 3.0 * _flash_scale())
		var spark_bm: BoxMesh = BoxMesh.new()
		spark_bm.size = Vector3(0.09, 0.85, 0.09)
		for si: int in range(3):
			var arc: MeshInstance3D = MeshInstance3D.new()
			arc.mesh = spark_bm
			arc.position = Vector3(float(si - 1) * 0.48, -0.45, (0.20 if si % 2 == 0 else -0.20))
			arc.rotation_degrees = Vector3(12.0, 0.0, 26.0 * (-1.0 if si % 2 == 0 else 1.0))
			arc.material_override = spark_mat
			storm_node.add_child(arc)
			var atw: Tween = storm_node.create_tween().set_loops(3)
			atw.tween_property(arc, "scale", Vector3(1.2, 1.35, 1.2), 0.08)
			atw.tween_property(arc, "scale", Vector3(0.4, 0.35, 0.4), 0.08)

		storm_node.create_tween().tween_property(storm_node, "scale", Vector3.ONE, use_warn).set_ease(Tween.EASE_OUT)

	_spell_zones[zone_id] = {
		"node": holder,
		"reticle": reticle,
		"rune_mi": rune_mi,
		"meteor": meteor_node,
		"storm_cloud": storm_node,
		"activated": false,
		"color": color,
		"radius": radius,
		"spell_id": spell_id,
		"side": side,
	}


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
	var pos: Vector3 = holder.position
	var eff_side: int = side if side >= 0 else int(rec.get("side", 0))
	var dir_x: float = 1.0 if eff_side == 0 else -1.0
	var dm: float = 2.4 if (QA != null and QA.active) else 1.0
	var flash_m: float = _flash_scale()

	var ret: Node3D = rec.get("reticle", null) as Node3D
	if ret != null and is_instance_valid(ret):
		ret.visible = false
	var met: Node3D = rec.get("meteor", null) as Node3D
	if met != null and is_instance_valid(met):
		met.visible = false
	var st_cloud: Node3D = rec.get("storm_cloud", null) as Node3D
	if st_cloud != null and is_instance_valid(st_cloud):
		st_cloud.visible = false

	_trigger_burst(pos + Vector3(0.0, 0.5, 0.0), col, 22)
	match spell_id:
		"fire":
			big_burst(pos)
			spawn_pillar(pos, Color("#F97316"), rad * 0.54, 1.15, 0.85 * dm)
			spawn_ring(pos, Color("#FB923C"), rad * 1.18, 0.58 * dm)

			# Scorch crater decal + crackling fire ring left inside holder until spell_clear
			var scorch: MeshInstance3D = MeshInstance3D.new()
			var scm: CylinderMesh = CylinderMesh.new()
			scm.top_radius = rad * 0.88
			scm.bottom_radius = rad * 0.94
			scm.height = 0.03
			scorch.mesh = scm
			scorch.position = Vector3(0.0, -0.02, 0.0)
			var smat: StandardMaterial3D = StandardMaterial3D.new()
			smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			smat.albedo_color = Color(0.10, 0.07, 0.06, 0.84)
			scorch.material_override = smat
			holder.add_child(scorch)

			var ember_ring: MeshInstance3D = MeshInstance3D.new()
			var etm: TorusMesh = TorusMesh.new()
			etm.inner_radius = rad * 0.72
			etm.outer_radius = rad * 0.92
			ember_ring.mesh = etm
			ember_ring.scale = Vector3(1.0, 0.16, 1.0)
			var emat: StandardMaterial3D = StandardMaterial3D.new()
			emat.albedo_color = Color("#EA580C")
			emat.emission_enabled = true
			emat.emission = Color("#F97316")
			emat.emission_energy_multiplier = 2.4 * flash_m
			ember_ring.material_override = emat
			holder.add_child(ember_ring)

			var flame: CPUParticles3D = _make_burst_particles(int(round(20.0 * _quality_mult())), 0.52, 4.0, 0.16)
			flame.one_shot = false
			flame.color = Color("#FB923C")
			holder.add_child(flame)
			flame.emitting = true
		"lightning":
			_spawn_lightning_strike(pos, rad, dm, flash_m)
		"ice":
			spawn_ring(pos, Color("#38BDF8"), rad * 1.15, 0.65 * dm)
			spawn_dome(pos, Color("#7DD3FC"), rad * 0.82, 0.58 * dm)
			_spawn_crystal_spikes(pos, Color("#7DD3FC"), 7, 0.62 * dm)
			_spawn_crystal_spikes(pos + Vector3(0.55, 0.0, -0.4), Color("#BAE6FD"), 5, 0.56 * dm)
			_trigger_burst(pos + Vector3(0.0, 0.75, 0.0), Color("#E0F2FE"), 26)
		"wind":
			_spawn_wind_tornado(pos, dir_x, rad, dm)
		"heal":
			spawn_pillar(pos, Color("#22C55E"), rad * 0.50, 1.22, 0.75 * dm, 0.58)
			spawn_pillar(pos, Color("#FDE047"), rad * 0.24, 1.30, 0.65 * dm, 0.50)
			spawn_ring(pos, Color("#86EFAC"), rad * 1.08, 0.62 * dm)
			_spawn_heal_crosses(pos, rad, dm)
		"shield":
			spawn_dome(pos, Color("#FACC15"), rad * 0.90, 0.72 * dm, 0.55)
			spawn_ring(pos, Color("#FACC15"), rad * 1.12, 0.55 * dm)
			_spawn_shield_bubbles(pos, rad, dm)
		"weaken":
			spawn_ring(pos, Color("#9333EA"), rad * 1.10, 0.70 * dm)
			spawn_pillar(pos, Color("#7E22CE"), rad * 0.45, 0.95, 0.58 * dm)
			_spawn_weaken_chains(pos, rad, dm)
		"haste":
			spawn_dome(pos, Color("#38BDF8"), rad * 0.85, 0.55 * dm, 0.22)
			spawn_ring(pos, Color("#38BDF8"), rad * 1.15, 0.55 * dm)
			spawn_ring(pos, Color("#A5F3FC"), rad * 0.75, 0.46 * dm)
			_spawn_haste_streaks(pos, dir_x, rad, dm)
	return true


func _spawn_lightning_strike(pos: Vector3, rad: float, dm: float, flash_m: float) -> void:
	# Compact dark translucent thundercloud cluster overhead at y ~ 4.4m
	var cloud: Node3D = Node3D.new()
	cloud.position = pos + Vector3(0.0, 4.4, 0.0)
	add_child(cloud)
	_register_transient_spell_fx(cloud)
	var cmat: StandardMaterial3D = StandardMaterial3D.new()
	cmat.albedo_color = Color(0.118, 0.161, 0.231, 0.84)
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.emission_enabled = true
	cmat.emission = Color("#334155")
	cmat.emission_energy_multiplier = 0.6
	cmat.roughness = 0.9
	var offsets: Array[Vector3] = [
		Vector3(0.0, 0.0, 0.0),
		Vector3(-0.52, -0.06, 0.18),
		Vector3(0.52, -0.06, -0.15),
		Vector3(0.18, 0.18, 0.24),
		Vector3(-0.24, 0.14, -0.24),
	]
	for off: Vector3 in offsets:
		var puff: MeshInstance3D = MeshInstance3D.new()
		var sm: SphereMesh = SphereMesh.new()
		sm.radius = 0.48
		sm.height = 0.68
		puff.mesh = sm
		puff.position = off
		puff.material_override = cmat
		cloud.add_child(puff)
	var ctw: Tween = cloud.create_tween()
	ctw.tween_interval(0.55 * dm)
	ctw.tween_property(cloud, "scale", Vector3(0.2, 0.2, 0.2), 0.25 * dm)
	ctw.tween_callback(func() -> void:
		_cleanup_transient_spell_fx(cloud)
	)

	# 3 jagged electric golden-cyan lightning bolts slamming down
	for bi: int in range(-1, 2):
		var target_off: Vector3 = Vector3(float(bi) * 0.60, 0.0, float(bi) * 0.28)
		var p_top: Vector3 = pos + target_off + Vector3(float(bi) * 0.16, 4.2, 0.0)
		var p_mid1: Vector3 = pos + target_off + Vector3(0.36 * (1.0 if bi % 2 == 0 else -1.0), 2.8, 0.20)
		var p_mid2: Vector3 = pos + target_off + Vector3(-0.32 * (1.0 if bi % 2 == 0 else -1.0), 1.4, -0.20)
		var p_bot: Vector3 = pos + target_off
		var b_col: Color = Color("#FEF08A") if bi == 0 else Color("#38BDF8")
		var thick: float = 0.85 if bi == 0 else 0.55
		spawn_beam(p_top, p_mid1, b_col, thick, 0.52 * dm)
		spawn_beam(p_mid1, p_mid2, b_col, thick, 0.52 * dm)
		spawn_beam(p_mid2, p_bot, b_col, thick, 0.52 * dm)

	spawn_pillar(pos, Color("#FEF08A"), 0.72, 2.0, 0.36 * dm * flash_m)
	spawn_ring(pos, Color("#60A5FA"), rad * 1.15, 0.50 * dm)
	_trigger_burst(pos + Vector3(0.0, 0.65, 0.0), Color("#FEF08A"), 28)


func _spawn_wind_tornado(pos: Vector3, dir_x: float, rad: float, dm: float) -> void:
	# Full-lane sweeping curved crescent wind-wall (~2.5m wide across Z) + trailing gust ribbons
	var wall: Node3D = Node3D.new()
	wall.position = pos - Vector3(dir_x * 1.15, 0.0, 0.0)
	add_child(wall)
	_register_transient_spell_fx(wall)

	var flash_m: float = _flash_scale()
	var wmat: StandardMaterial3D = StandardMaterial3D.new()
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	wmat.albedo_color = Color(0.38, 0.96, 0.78, 0.56)

	var edge_mat: StandardMaterial3D = StandardMaterial3D.new()
	edge_mat.albedo_color = Color("#A7F3D0")
	edge_mat.emission_enabled = true
	edge_mat.emission = Color("#34D399")
	edge_mat.emission_energy_multiplier = 2.2 * flash_m
	edge_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var blade_bm: BoxMesh = BoxMesh.new()
	blade_bm.size = Vector3(0.24, 2.25, 0.52)
	var crest_bm: BoxMesh = BoxMesh.new()
	crest_bm.size = Vector3(0.14, 2.40, 0.44)
	for bi: int in range(7):
		var frac: float = (float(bi) / 6.0) * 2.0 - 1.0 # -1.0 .. +1.0 across ~2.5m lane width
		var z_off: float = frac * 1.25
		var curve_x: float = dir_x * (1.0 - frac * frac) * 0.72
		var blade: MeshInstance3D = MeshInstance3D.new()
		blade.mesh = blade_bm
		blade.position = Vector3(curve_x, 1.12, z_off)
		blade.rotation.y = -dir_x * frac * 0.55
		blade.rotation.z = -dir_x * 0.22
		blade.material_override = wmat
		wall.add_child(blade)

		var crest: MeshInstance3D = MeshInstance3D.new()
		crest.mesh = crest_bm
		crest.position = Vector3(curve_x + dir_x * 0.14, 1.18, z_off)
		crest.rotation.y = -dir_x * frac * 0.55
		crest.rotation.z = -dir_x * 0.26
		crest.material_override = edge_mat
		wall.add_child(crest)

	# Trailing translucent horizontal gust ribbons
	var rib_bm: BoxMesh = BoxMesh.new()
	rib_bm.size = Vector3(1.85, 0.10, 0.28)
	for ri: int in range(4):
		var rfrac: float = (float(ri) / 3.0) * 2.0 - 1.0
		var rib: MeshInstance3D = MeshInstance3D.new()
		rib.mesh = rib_bm
		rib.position = Vector3(-dir_x * (0.65 + float(ri % 2) * 0.35), 0.45 + float(ri) * 0.42, rfrac * 1.05)
		rib.material_override = edge_mat
		wall.add_child(rib)

	spawn_ring(pos, Color("#34D399"), rad, 0.55 * dm)
	_trigger_burst(pos + Vector3(0.0, 1.0, 0.0), Color("#6EE7B7"), 24)

	var sweep_dur: float = 0.64 * dm
	var tw: Tween = wall.create_tween().set_parallel(true)
	tw.tween_property(wall, "position:x", pos.x + dir_x * 3.4, sweep_dur).set_ease(Tween.EASE_OUT)
	tw.tween_property(wall, "scale", Vector3(1.22, 1.08, 1.12), sweep_dur * 0.65)
	tw.chain().tween_property(wall, "scale", Vector3(0.25, 1.15, 0.15), 0.16 * dm)
	tw.chain().tween_callback(func() -> void:
		_cleanup_transient_spell_fx(wall)
	)


func _spawn_heal_crosses(pos: Vector3, rad: float, dm: float) -> void:
	var cross_mat: StandardMaterial3D = StandardMaterial3D.new()
	cross_mat.albedo_color = Color("#86EFAC")
	cross_mat.emission_enabled = true
	cross_mat.emission = Color("#4ADE80")
	cross_mat.emission_energy_multiplier = 2.4
	var v_bm: BoxMesh = BoxMesh.new()
	v_bm.size = Vector3(0.10, 0.34, 0.06)
	var h_bm: BoxMesh = BoxMesh.new()
	h_bm.size = Vector3(0.34, 0.10, 0.06)
	for i: int in range(8):
		var ang: float = float(i) * TAU / 8.0
		var r: float = randf_range(0.3, rad * 0.72)
		var cr: Node3D = Node3D.new()
		cr.position = pos + Vector3(cos(ang) * r, randf_range(0.4, 1.1), sin(ang) * r)
		add_child(cr)
		_register_transient_spell_fx(cr)
		var vm: MeshInstance3D = MeshInstance3D.new()
		vm.mesh = v_bm
		vm.material_override = cross_mat
		cr.add_child(vm)
		var hm: MeshInstance3D = MeshInstance3D.new()
		hm.mesh = h_bm
		hm.material_override = cross_mat
		cr.add_child(hm)
		var dur: float = 0.76 * dm
		var tw: Tween = cr.create_tween().set_parallel(true)
		tw.tween_property(cr, "position:y", cr.position.y + 1.85, dur).set_ease(Tween.EASE_OUT)
		tw.tween_property(cr, "rotation:y", PI * 1.5, dur)
		tw.tween_property(cr, "scale", Vector3(0.2, 0.2, 0.2), dur * 0.4).set_delay(dur * 0.6)
		tw.chain().tween_callback(func() -> void:
			_cleanup_transient_spell_fx(cr)
		)


func _spawn_shield_bubbles(pos: Vector3, rad: float, dm: float) -> void:
	# Orbiting beveled golden hexagonal Aegis plates around a radiant sanctuary ring
	var flash_m: float = _flash_scale()
	var aegis_root: Node3D = Node3D.new()
	aegis_root.position = pos
	add_child(aegis_root)
	_register_transient_spell_fx(aegis_root)

	var sanc_mat: StandardMaterial3D = StandardMaterial3D.new()
	sanc_mat.albedo_color = Color(0.99, 0.90, 0.35, 0.82)
	sanc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sanc_mat.emission_enabled = true
	sanc_mat.emission = Color("#FEF08A")
	sanc_mat.emission_energy_multiplier = 2.0 * flash_m

	var sanc_ring: MeshInstance3D = MeshInstance3D.new()
	var stm: TorusMesh = TorusMesh.new()
	stm.inner_radius = rad * 0.78
	stm.outer_radius = rad * 0.92
	stm.rings = 24
	stm.ring_segments = 6
	sanc_ring.mesh = stm
	sanc_ring.position = Vector3(0.0, 0.12, 0.0)
	sanc_ring.scale = Vector3(1.0, 0.22, 1.0)
	sanc_ring.material_override = sanc_mat
	aegis_root.add_child(sanc_ring)

	var plate_mat: StandardMaterial3D = StandardMaterial3D.new()
	plate_mat.albedo_color = Color(0.99, 0.85, 0.25, 0.72)
	plate_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	plate_mat.emission_enabled = true
	plate_mat.emission = Color("#FACC15")
	plate_mat.emission_energy_multiplier = 2.1 * flash_m
	plate_mat.metallic = 0.65
	plate_mat.roughness = 0.22

	var hex_m: CylinderMesh = CylinderMesh.new()
	hex_m.radial_segments = 6
	hex_m.top_radius = 0.40
	hex_m.bottom_radius = 0.32
	hex_m.height = 0.08

	var orbit_piv: Node3D = Node3D.new()
	aegis_root.add_child(orbit_piv)
	for i: int in range(6):
		var ang: float = float(i) * TAU / 6.0
		var plate: MeshInstance3D = MeshInstance3D.new()
		plate.mesh = hex_m
		plate.material_override = plate_mat
		var pr: float = rad * 0.68
		plate.position = Vector3(cos(ang) * pr, 0.82, sin(ang) * pr)
		# Stand plate upright facing outward along radial direction with slight outward bevel
		plate.rotation = Vector3(0.0, -ang + PI * 0.5, 0.0)
		plate.rotate_object_local(Vector3.RIGHT, PI * 0.5 - 0.24)
		orbit_piv.add_child(plate)

	var tw: Tween = aegis_root.create_tween().set_parallel(true)
	tw.tween_property(orbit_piv, "rotation:y", TAU * 0.75, 0.78 * dm).set_ease(Tween.EASE_OUT)
	tw.tween_property(orbit_piv, "position:y", 0.45, 0.78 * dm).set_ease(Tween.EASE_OUT)
	tw.tween_property(aegis_root, "scale", Vector3(1.06, 0.12, 1.06), 0.22 * dm).set_delay(0.56 * dm)
	tw.chain().tween_callback(func() -> void:
		_cleanup_transient_spell_fx(aegis_root)
	)


func _spawn_weaken_chains(pos: Vector3, rad: float, dm: float) -> void:
	# Crossed 45-degree locking violet-magenta curse chains + dark hex dome + sinking debuff shards
	var flash_m: float = _flash_scale()
	var hex_root: Node3D = Node3D.new()
	hex_root.position = pos
	add_child(hex_root)
	_register_transient_spell_fx(hex_root)

	# Brief dark hex dome
	var dark_dome: MeshInstance3D = MeshInstance3D.new()
	var dsm: SphereMesh = SphereMesh.new()
	dsm.radius = rad * 0.82
	dsm.height = rad * 1.45
	dark_dome.mesh = dsm
	var dmat: StandardMaterial3D = StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.albedo_color = Color(0.24, 0.05, 0.42, 0.48)
	dark_dome.material_override = dmat
	hex_root.add_child(dark_dome)

	var cmat: StandardMaterial3D = StandardMaterial3D.new()
	cmat.albedo_color = Color("#E879F9")
	cmat.emission_enabled = true
	cmat.emission = Color("#9333EA")
	cmat.emission_energy_multiplier = 2.4 * flash_m
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.13, 2.05, 0.13)
	for i: int in range(4):
		var ang: float = float(i) * (TAU / 4.0) + PI * 0.25
		var pair: Node3D = Node3D.new()
		pair.position = Vector3(cos(ang) * rad * 0.84, 0.92, sin(ang) * rad * 0.84)
		pair.rotation.y = -ang
		hex_root.add_child(pair)
		for side_sign: float in [-1.0, 1.0]:
			var bar: MeshInstance3D = MeshInstance3D.new()
			bar.mesh = bm
			bar.material_override = cmat
			bar.rotation_degrees.z = 45.0 * side_sign
			pair.add_child(bar)
		var ptw: Tween = pair.create_tween().set_parallel(true)
		ptw.tween_property(pair, "position:x", cos(ang) * rad * 0.36, 0.42 * dm).set_ease(Tween.EASE_IN)
		ptw.tween_property(pair, "position:z", sin(ang) * rad * 0.36, 0.42 * dm).set_ease(Tween.EASE_IN)

	# Sinking downward debuff shards
	var shard_m: CylinderMesh = CylinderMesh.new()
	shard_m.radial_segments = 4
	shard_m.top_radius = 0.22
	shard_m.bottom_radius = 0.0
	shard_m.height = 0.48
	var smat: StandardMaterial3D = StandardMaterial3D.new()
	smat.albedo_color = Color("#F0ABFC")
	smat.emission_enabled = true
	smat.emission = Color("#C026D3")
	smat.emission_energy_multiplier = 2.6 * flash_m
	for si: int in range(6):
		var sang: float = float(si) * (TAU / 6.0)
		var sr: float = rad * 0.48
		var sh: MeshInstance3D = MeshInstance3D.new()
		sh.mesh = shard_m
		sh.material_override = smat
		sh.position = Vector3(cos(sang) * sr, 1.85 + float(si % 2) * 0.35, sin(sang) * sr)
		hex_root.add_child(sh)
		var stw: Tween = sh.create_tween()
		stw.tween_property(sh, "position:y", 0.24, 0.62 * dm).set_ease(Tween.EASE_IN)

	var rtw: Tween = hex_root.create_tween()
	rtw.tween_interval(0.46 * dm)
	rtw.tween_property(hex_root, "scale", Vector3(0.15, 0.05, 0.15), 0.24 * dm)
	rtw.tween_callback(func() -> void:
		_cleanup_transient_spell_fx(hex_root)
	)


func _spawn_haste_streaks(pos: Vector3, dir_x: float, rad: float, dm: float) -> void:
	# Bold 3D golden-cyan forward chevrons (>>>) + luminous ground tailwind runway strip
	var flash_m: float = _flash_scale()
	var haste_root: Node3D = Node3D.new()
	haste_root.position = pos
	add_child(haste_root)
	_register_transient_spell_fx(haste_root)

	var runway_mi: MeshInstance3D = MeshInstance3D.new()
	var r_bm: BoxMesh = BoxMesh.new()
	r_bm.size = Vector3(rad * 2.25, 0.03, 1.65)
	runway_mi.mesh = r_bm
	runway_mi.position = Vector3(dir_x * 0.45, 0.06, 0.0)
	var r_mat: StandardMaterial3D = StandardMaterial3D.new()
	r_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	r_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	r_mat.albedo_color = Color(0.22, 0.74, 0.97, 0.68)
	runway_mi.material_override = r_mat
	haste_root.add_child(runway_mi)

	var gold_mat: StandardMaterial3D = StandardMaterial3D.new()
	gold_mat.albedo_color = Color("#F59E0B")
	gold_mat.emission_enabled = true
	gold_mat.emission = Color("#FACC15")
	gold_mat.emission_energy_multiplier = 2.4 * flash_m

	var nose_mat: StandardMaterial3D = StandardMaterial3D.new()
	nose_mat.albedo_color = Color("#FEF08A")
	nose_mat.emission_enabled = true
	nose_mat.emission = Color("#FEF08A")
	nose_mat.emission_energy_multiplier = 2.6 * flash_m

	var arm_bm: BoxMesh = BoxMesh.new()
	arm_bm.size = Vector3(1.18, 0.20, 0.22)
	var nose_bm: BoxMesh = BoxMesh.new()
	nose_bm.size = Vector3(0.32, 0.22, 0.24)
	for i: int in range(5):
		var chev: Node3D = Node3D.new()
		var x_spread: float = dir_x * lerpf(-1.6, 1.6, float(i) / 4.0)
		var z_off: float = (float(i % 3) - 1.0) * rad * 0.22
		var y_off: float = 1.0 + float(i % 3) * 0.22
		chev.position = Vector3(x_spread, y_off, z_off)
		haste_root.add_child(chev)
		for sgn: float in [-1.0, 1.0]:
			var arm: MeshInstance3D = MeshInstance3D.new()
			arm.mesh = arm_bm
			arm.material_override = gold_mat
			arm.position = Vector3(-dir_x * 0.36, 0.0, sgn * 0.36)
			arm.rotation.y = dir_x * sgn * 0.66
			chev.add_child(arm)
		var nose: MeshInstance3D = MeshInstance3D.new()
		nose.mesh = nose_bm
		nose.material_override = nose_mat
		nose.position = Vector3(dir_x * 0.08, 0.0, 0.0)
		chev.add_child(nose)
		var ctw: Tween = chev.create_tween().set_parallel(true)
		ctw.tween_property(chev, "position:x", chev.position.x + dir_x * 2.2, 0.60 * dm).set_ease(Tween.EASE_OUT)
		ctw.tween_property(chev, "scale", Vector3(0.25, 0.25, 0.25), 0.20 * dm).set_delay(0.40 * dm)

	var htw: Tween = haste_root.create_tween()
	htw.tween_interval(0.56 * dm)
	htw.tween_property(haste_root, "scale", Vector3(1.05, 0.05, 0.15), 0.16 * dm)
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
