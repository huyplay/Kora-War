class_name VfxPool
extends Node3D
## Pre-allocated pooled 3D combat VFX (floating damage, projectiles, sparks, merges, spell zones).

const FONT_BOLD_PATH := "res://assets/fonts/BeVietnamPro-Bold.ttf"

var _num_pool: Array[Label3D] = []
var _proj_pool: Array[MeshInstance3D] = []
var _spark_pool: Array[CPUParticles3D] = []
var _ring_pool: Array[MeshInstance3D] = []
var _beam_pool: Array[MeshInstance3D] = []
var _burst_pool: Array[CPUParticles3D] = []
var _spell_zones: Dictionary = {}
var _bold_font: Font = null


func _ready() -> void:
	_bold_font = load(FONT_BOLD_PATH) as Font if ResourceLoader.exists(FONT_BOLD_PATH) else null
	_init_pools()


func _quality_mult() -> float:
	if Session != null:
		var s: Dictionary = Session.get_settings()
		if str(s.get("quality", "high")) == "low":
			return 0.5
	return 1.0


func _init_pools() -> void:
	for i: int in range(36):
		var lbl: Label3D = Label3D.new()
		lbl.visible = false
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test = true
		lbl.render_priority = 20
		lbl.outline_size = 8
		lbl.outline_modulate = Color("#0F172A")
		if _bold_font != null:
			lbl.font = _bold_font
		add_child(lbl)
		_num_pool.append(lbl)

	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 0.14
	sph.height = 0.28
	for i: int in range(32):
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = sph
		mi.visible = false
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.emission_enabled = true
		mat.emission_energy_multiplier = 2.0
		mi.material_override = mat
		add_child(mi)
		_proj_pool.append(mi)

	for i: int in range(28):
		var cp: CPUParticles3D = _make_burst_particles(8, 0.28, 3.2, 0.09)
		add_child(cp)
		_spark_pool.append(cp)

	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.72
	torus.outer_radius = 0.92
	torus.rings = 24
	torus.ring_segments = 8
	for i: int in range(24):
		var rmi: MeshInstance3D = MeshInstance3D.new()
		rmi.mesh = torus
		rmi.visible = false
		var rm: StandardMaterial3D = StandardMaterial3D.new()
		rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmi.material_override = rm
		add_child(rmi)
		_ring_pool.append(rmi)

	var beam_cyl: CylinderMesh = CylinderMesh.new()
	beam_cyl.top_radius = 0.08
	beam_cyl.bottom_radius = 0.14
	beam_cyl.height = 1.0
	for i: int in range(24):
		var bmi: MeshInstance3D = MeshInstance3D.new()
		bmi.mesh = beam_cyl
		bmi.visible = false
		var bm: StandardMaterial3D = StandardMaterial3D.new()
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.albedo_color = Color("#FACC15")
		bmi.material_override = bm
		add_child(bmi)
		_beam_pool.append(bmi)

	for i: int in range(24):
		var bp: CPUParticles3D = _make_burst_particles(24, 0.6, 5.5, 0.14)
		add_child(bp)
		_burst_pool.append(bp)


func _make_burst_particles(count: int, lifetime: float, vel: float, size: float) -> CPUParticles3D:
	var cp: CPUParticles3D = CPUParticles3D.new()
	cp.emitting = false
	cp.one_shot = true
	cp.explosiveness = 0.92
	cp.amount = count
	cp.lifetime = lifetime
	cp.direction = Vector3(0.0, 1.0, 0.0)
	cp.spread = 85.0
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


func damage_number(pos: Vector3, value: int, kind: String = "damage") -> void:
	if _num_pool.is_empty():
		return
	var lbl: Label3D = _num_pool.pop_back()
	lbl.visible = true
	lbl.text = ("+%d" % value) if kind == "heal" else str(value)
	var col: Color = Color("#F8FAFC")
	if kind == "heal":
		col = Color("#4ADE80")
	elif kind == "core":
		col = Color("#FACC15")
	lbl.modulate = col
	lbl.font_size = clampi(42 + value / 12, 42, 68)
	lbl.pixel_size = 0.0055
	lbl.position = pos + Vector3(randf_range(-0.25, 0.25), 1.4, randf_range(-0.15, 0.15))

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y + 0.9, 0.7).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.7).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func() -> void:
		lbl.visible = false
		_num_pool.append(lbl)
	)


func projectile(from_pos: Vector3, to_pos: Vector3, color: Color) -> void:
	if _proj_pool.is_empty():
		return
	var mi: MeshInstance3D = _proj_pool.pop_back()
	mi.visible = true
	var mat: StandardMaterial3D = mi.material_override as StandardMaterial3D
	mat.albedo_color = color
	mat.emission = color
	mi.position = from_pos + Vector3(0.0, 0.9, 0.0)
	var end_p: Vector3 = to_pos + Vector3(0.0, 0.85, 0.0)
	var mid_p: Vector3 = (mi.position + end_p) * 0.5 + Vector3(0.0, 0.55, 0.0)

	var tw: Tween = create_tween()
	tw.tween_property(mi, "position", mid_p, 0.11).set_ease(Tween.EASE_OUT)
	tw.tween_property(mi, "position", end_p, 0.11).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		mi.visible = false
		_proj_pool.append(mi)
		hit_spark(to_pos, color)
	)


func hit_spark(pos: Vector3, color: Color) -> void:
	if _spark_pool.is_empty():
		return
	var cp: CPUParticles3D = _spark_pool.pop_back()
	cp.amount = maxi(3, int(round(8.0 * _quality_mult())))
	cp.color = color
	cp.position = pos + Vector3(0.0, 0.85, 0.0)
	cp.restart()
	cp.emitting = true
	get_tree().create_timer(0.32).timeout.connect(func() -> void:
		if is_instance_valid(cp):
			cp.emitting = false
			_spark_pool.append(cp)
	)


func spawn_ring(pos: Vector3, color: Color) -> void:
	if _ring_pool.is_empty():
		return
	var rmi: MeshInstance3D = _ring_pool.pop_back()
	rmi.visible = true
	rmi.position = Vector3(pos.x, 0.06, pos.z)
	rmi.scale = Vector3(0.45, 0.25, 0.45)
	var mat: StandardMaterial3D = rmi.material_override as StandardMaterial3D
	mat.albedo_color = Color(color.r, color.g, color.b, 0.95)
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(rmi, "scale", Vector3(1.8, 0.25, 1.8), 0.4).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.4)
	tw.chain().tween_callback(func() -> void:
		rmi.visible = false
		_ring_pool.append(rmi)
	)


func merge_beam(from_pos: Vector3, to_pos: Vector3) -> void:
	if _beam_pool.is_empty():
		return
	var bmi: MeshInstance3D = _beam_pool.pop_back()
	bmi.visible = true
	var a: Vector3 = from_pos + Vector3(0.0, 0.8, 0.0)
	var b: Vector3 = to_pos + Vector3(0.0, 0.8, 0.0)
	var diff: Vector3 = b - a
	var dist: float = maxf(0.2, diff.length())
	bmi.position = (a + b) * 0.5
	if dist > 0.25:
		bmi.look_at_from_position(bmi.position, b, Vector3.UP)
		bmi.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	bmi.scale = Vector3(1.0, dist, 1.0)
	var mat: StandardMaterial3D = bmi.material_override as StandardMaterial3D
	mat.albedo_color = Color("#FACC15")
	var tw: Tween = create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.45)
	tw.tween_callback(func() -> void:
		bmi.visible = false
		bmi.rotation = Vector3.ZERO
		_beam_pool.append(bmi)
	)


func star_burst(pos: Vector3) -> void:
	_trigger_burst(pos + Vector3(0.0, 1.0, 0.0), Color("#FACC15"), 24)
	spawn_ring(pos, Color("#FACC15"))


func big_burst(pos: Vector3) -> void:
	_trigger_burst(pos + Vector3(0.0, 1.4, 0.0), Color("#FB923C"), 32)
	spawn_ring(pos, Color("#EF4444"))


func pulse_wave(lane_z: float, side: int) -> void:
	var col: Color = Color("#38BDF8") if side == 0 else Color("#FB7185")
	for x_i: int in range(-10, 11, 5):
		spawn_ring(Vector3(float(x_i), 0.0, lane_z), col)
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
	get_tree().create_timer(0.68).timeout.connect(func() -> void:
		if is_instance_valid(cp):
			cp.emitting = false
			_burst_pool.append(cp)
	)


func spell_telegraph(zone_id: int, pos: Vector3, radius: float, color: Color, _warn_time: float) -> void:
	if _spell_zones.has(zone_id):
		return
	var holder: Node3D = Node3D.new()
	holder.position = Vector3(pos.x, 0.05, pos.z)
	add_child(holder)

	var disc: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 0.04
	disc.mesh = cm
	var dmat: StandardMaterial3D = StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.albedo_color = Color(color.r, color.g, color.b, 0.28)
	disc.material_override = dmat
	holder.add_child(disc)

	var rim: MeshInstance3D = MeshInstance3D.new()
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = maxf(0.1, radius - 0.12)
	tm.outer_radius = radius
	rim.mesh = tm
	rim.scale = Vector3(1.0, 0.2, 1.0)
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.albedo_color = Color(color.r, color.g, color.b, 0.9)
	rim.material_override = rmat
	holder.add_child(rim)

	var tw: Tween = holder.create_tween().set_loops()
	tw.tween_property(rim, "scale", Vector3(1.06, 0.2, 1.06), 0.22)
	tw.tween_property(rim, "scale", Vector3(0.96, 0.2, 0.96), 0.22)

	_spell_zones[zone_id] = {
		"node": holder,
		"activated": false,
		"color": color,
		"radius": radius,
	}


func spell_activate(zone_id: int, spell_id: String) -> void:
	if not _spell_zones.has(zone_id):
		return
	var rec: Dictionary = _spell_zones[zone_id] as Dictionary
	if bool(rec.get("activated", false)):
		return
	rec["activated"] = true
	var holder: Node3D = rec["node"] as Node3D
	var col: Color = rec["color"] as Color
	var pos: Vector3 = holder.position

	_trigger_burst(pos + Vector3(0.0, 0.5, 0.0), col, 22)
	if spell_id == "lightning":
		var bolt: MeshInstance3D = MeshInstance3D.new()
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = 0.22
		cyl.bottom_radius = 0.45
		cyl.height = 9.0
		bolt.mesh = cyl
		bolt.position = Vector3(0.0, 4.5, 0.0)
		var bm: StandardMaterial3D = StandardMaterial3D.new()
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.albedo_color = Color("#FEF08A")
		bolt.material_override = bm
		holder.add_child(bolt)
		var tw: Tween = bolt.create_tween()
		tw.tween_property(bm, "albedo_color:a", 0.0, 0.28)
		tw.tween_callback(bolt.queue_free)
	elif spell_id == "fire":
		var flame: CPUParticles3D = _make_burst_particles(int(round(18.0 * _quality_mult())), 0.5, 3.8, 0.15)
		flame.one_shot = false
		flame.color = Color("#FB923C")
		holder.add_child(flame)
		flame.emitting = true
	elif spell_id == "heal":
		var hp_part: CPUParticles3D = _make_burst_particles(16, 0.7, 2.8, 0.12)
		hp_part.color = Color("#4ADE80")
		holder.add_child(hp_part)
		hp_part.emitting = true
	elif spell_id == "shield":
		var dome: MeshInstance3D = MeshInstance3D.new()
		var sp: SphereMesh = SphereMesh.new()
		sp.radius = float(rec.get("radius", 2.5)) * 0.85
		sp.height = sp.radius * 1.4
		dome.mesh = sp
		var dm: StandardMaterial3D = StandardMaterial3D.new()
		dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dm.albedo_color = Color(1.0, 0.89, 0.55, 0.4)
		dome.material_override = dm
		holder.add_child(dome)
		var tw: Tween = dome.create_tween()
		tw.tween_property(dm, "albedo_color:a", 0.0, 0.45)
		tw.tween_callback(dome.queue_free)


func spell_clear(zone_id: int) -> void:
	if not _spell_zones.has(zone_id):
		return
	var rec: Dictionary = _spell_zones[zone_id] as Dictionary
	var holder: Node3D = rec.get("node", null) as Node3D
	_spell_zones.erase(zone_id)
	if holder != null and is_instance_valid(holder):
		holder.queue_free()


func active_spell_zone_ids() -> Array:
	return _spell_zones.keys()


func clear_all_spell_zones() -> void:
	for zid: Variant in _spell_zones.keys():
		var rec: Dictionary = _spell_zones[zid] as Dictionary
		var holder: Node3D = rec.get("node", null) as Node3D
		if holder != null and is_instance_valid(holder):
			holder.queue_free()
	_spell_zones.clear()

