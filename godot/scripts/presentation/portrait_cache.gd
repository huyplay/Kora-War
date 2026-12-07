extends Node
## Asynchronous 256x320 SubViewport 3D portrait baker with headless gradient fallback.

signal portrait_ready(hero_id: String, tex: Texture2D)

const WIDTH: int = 256
const HEIGHT: int = 320

const HERO_PORTRAIT_OVERRIDES: Dictionary = {
	"orin": {
		"yaw": -0.08,
		"cy_offset_h": -0.03,
		"cx_offset": 0.04,
		"dist_mult": 1.74,
	},
	"kael": {
		"yaw": -0.20,
		"cy_offset_h": -0.01,
		"cx_offset": 0.05,
		"dist_mult": 1.04,
	},
}

var _cache: Dictionary = {}
var _queue: Array[String] = []
var _baking: bool = false
var _exiting: bool = false
var _generation: int = 0


func _ready() -> void:
	if GameData != null and GameData.has_signal("content_reloaded") and not GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.connect(_on_content_reloaded)


func _on_content_reloaded(_revision: int = -1) -> void:
	clear_all()


func _exit_tree() -> void:
	_exiting = true
	if GameData != null and GameData.has_signal("content_reloaded") and GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.disconnect(_on_content_reloaded)
	clear_all()


func clear_all() -> void:
	_generation += 1
	_queue.clear()
	_cache.clear()
	var clear_conns: Array = portrait_ready.get_connections()
	for raw_conn: Variant in clear_conns:
		var conn: Dictionary = raw_conn as Dictionary
		var cb: Callable = conn.get("callable", Callable()) as Callable
		if cb.is_valid():
			var obj: Object = cb.get_object()
			if obj == null or not is_instance_valid(obj) or (obj is Node and (obj as Node).is_queued_for_deletion()):
				portrait_ready.disconnect(cb)
	for ch: Node in get_children():
		if is_instance_valid(ch):
			ch.free()


func get_portrait(hero_id: String) -> Texture2D:
	if _cache.has(hero_id):
		return _cache[hero_id] as Texture2D

	var placeholder: Texture2D = _make_gradient_placeholder(hero_id)
	_cache[hero_id] = placeholder

	if OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		return placeholder

	if not _queue.has(hero_id):
		_queue.append(hero_id)
		if not _baking:
			call_deferred("_process_queue")
	return placeholder


func _process_queue() -> void:
	if _baking or _queue.is_empty():
		return
	_baking = true
	var batch_size: int = 8 if (QA != null and QA.active) else 5
	while not _queue.is_empty() and not _exiting and is_inside_tree():
		var batch: Array[String] = []
		while not _queue.is_empty() and batch.size() < batch_size:
			batch.append(str(_queue.pop_front()))
		var results: Dictionary = await _bake_batch(batch)
		if _exiting or not is_inside_tree():
			break
		for hid_var: Variant in results.keys():
			var hid: String = str(hid_var)
			var baked: Texture2D = results[hid_var] as Texture2D
			if baked != null:
				_cache[hid] = baked
				_emit_portrait_ready_safe(hid, baked)
	_baking = false


func _emit_portrait_ready_safe(hid: String, tex: Texture2D) -> void:
	if _exiting or not is_inside_tree():
		return
	var conns: Array = portrait_ready.get_connections()
	for raw_conn: Variant in conns:
		var conn: Dictionary = raw_conn as Dictionary
		var cb: Callable = conn.get("callable", Callable()) as Callable
		if not cb.is_valid():
			if portrait_ready.is_connected(cb):
				portrait_ready.disconnect(cb)
			continue
		var obj: Object = cb.get_object()
		if obj != null and (not is_instance_valid(obj) or (obj is Node and (obj as Node).is_queued_for_deletion())):
			if portrait_ready.is_connected(cb):
				portrait_ready.disconnect(cb)
			continue
		cb.call(hid, tex)


func _bake_batch(hero_ids: Array[String]) -> Dictionary:
	var out: Dictionary = {}
	var gen: int = _generation
	var jobs: Array[Dictionary] = []
	for hero_id: String in hero_ids:
		var vp: SubViewport = SubViewport.new()
		vp.size = Vector2i(WIDTH, HEIGHT)
		vp.own_world_3d = true
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.msaa_3d = Viewport.MSAA_2X

		var env: Environment = Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.0, 0.0, 0.0, 0.0)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color("#DCE8F8")
		env.ambient_light_energy = 1.15
		env.tonemap_mode = Environment.TONE_MAPPER_AGX

		var we: WorldEnvironment = WorldEnvironment.new()
		we.environment = env
		vp.add_child(we)

		var light: DirectionalLight3D = DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-30.0, 32.0, 0.0)
		light.light_color = Color("#FFF3DC")
		light.light_energy = 1.65
		vp.add_child(light)

		var fill_light: DirectionalLight3D = DirectionalLight3D.new()
		fill_light.rotation_degrees = Vector3(-12.0, -48.0, 0.0)
		fill_light.light_color = Color("#93C5FD")
		fill_light.light_energy = 0.62
		vp.add_child(fill_light)

		var model: HeroModel = HeroModel.new()
		vp.add_child(model)
		model.setup(hero_id, 0, 1)
		if model._ring_mesh != null:
			model._ring_mesh.visible = false
		_hide_portrait_recall_props(model)
		model.play_state("idle")
		var ov_cfg: Dictionary = HERO_PORTRAIT_OVERRIDES.get(hero_id, {}) as Dictionary
		# Slight 3/4 heroic angle toward portrait camera (with per-hero framing overrides)
		if model.has_node("FacingPivot"):
			var fp: Node3D = model.get_node("FacingPivot") as Node3D
			fp.rotation.y = float(ov_cfg.get("yaw", 0.28))

		var h: float = maxf(1.2, model.resolved_height)
		var rim_col: Color = Color("#E9D5FF")
		var rim_energy: float = 3.2
		if GameData != null:
			var h_cfg: Dictionary = GameData.get_hero(hero_id)
			var org_id: String = str(h_cfg.get("origin", ""))
			var org_cfg: Dictionary = GameData.traits_origins.get(org_id, {}) as Dictionary
			if not org_cfg.is_empty():
				rim_col = Color(str(org_cfg.get("color", "#E9D5FF")))
			var pres_cfg: Dictionary = GameData.presentation()
			var juice_cfg: Dictionary = pres_cfg.get("juice", {}) as Dictionary
			rim_energy = float(juice_cfg.get("portraitRimStrength", juice_cfg.get("portraitRimIntensity", 3.2)))
		var rim_light: OmniLight3D = OmniLight3D.new()
		rim_light.position = Vector3(-0.35, h * 0.88, -1.55)
		rim_light.light_color = rim_col
		rim_light.light_energy = rim_energy
		rim_light.omni_range = 4.8
		vp.add_child(rim_light)

		var cam: Camera3D = Camera3D.new()
		cam.fov = 32.0
		cam.current = true
		vp.add_child(cam)
		cam.look_at_from_position(Vector3(0.0, h * 0.68, 1.95), Vector3(0.0, h * 0.64, 0.0), Vector3.UP)

		add_child(vp)
		jobs.append({ "id": hero_id, "vp": vp, "model": model, "cam": cam, "h": h })

	await get_tree().process_frame
	if _exiting or not is_inside_tree() or gen != _generation:
		for job: Dictionary in jobs:
			var vp_f: Variant = job.get("vp", null)
			if vp_f != null and is_instance_valid(vp_f):
				(vp_f as SubViewport).free()
		return out

	for job: Dictionary in jobs:
		var hid: String = str(job["id"])
		var vp_chk: Variant = job.get("vp", null)
		if vp_chk == null or not is_instance_valid(vp_chk):
			continue
		var model: HeroModel = job["model"] as HeroModel
		var cam: Camera3D = job["cam"] as Camera3D
		var h: float = float(job["h"])
		var ov: Dictionary = HERO_PORTRAIT_OVERRIDES.get(hid, {}) as Dictionary
		var posed: Dictionary = _measure_posed_bounds(model, h, hid)
		var cx: float = float(posed.get("cx", 0.0)) + float(ov.get("cx_offset", 0.0))
		var cy: float = float(posed.get("cy", h * 0.64)) + h * float(ov.get("cy_offset_h", 0.0))
		var cz: float = float(posed.get("cz", 0.0))
		var dist: float = float(posed.get("dist", 1.75)) * float(ov.get("dist_mult", 1.0))
		var cam_x_off: float = float(ov.get("cam_x_offset", 0.0))
		cam.look_at_from_position(Vector3(cx + cam_x_off, cy + h * 0.03, cz + dist), Vector3(cx, cy, cz), Vector3.UP)

	await get_tree().process_frame
	if _exiting or not is_inside_tree() or gen != _generation:
		for job: Dictionary in jobs:
			var vp_f2: Variant = job.get("vp", null)
			if vp_f2 != null and is_instance_valid(vp_f2):
				(vp_f2 as SubViewport).free()
		return out
	await get_tree().process_frame
	if _exiting or not is_inside_tree() or gen != _generation:
		for job: Dictionary in jobs:
			var vp_f3: Variant = job.get("vp", null)
			if vp_f3 != null and is_instance_valid(vp_f3):
				(vp_f3 as SubViewport).free()
		return out

	for job: Dictionary in jobs:
		var hid: String = str(job["id"])
		var vp_v: Variant = job.get("vp", null)
		if vp_v != null and is_instance_valid(vp_v):
			var vp: SubViewport = vp_v as SubViewport
			var vtex: ViewportTexture = vp.get_texture()
			if vtex != null:
				var img: Image = vtex.get_image()
				if img != null and not img.is_empty():
					out[hid] = ImageTexture.create_from_image(img)
			vp.free()
	return out


static func _hide_portrait_recall_props(model: HeroModel) -> void:
	var empty_mat: StandardMaterial3D = StandardMaterial3D.new()
	empty_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	empty_mat.albedo_color = Color(0.0, 0.0, 0.0, 0.0)
	var meshes: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
	for n: Node in meshes:
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var surf_cnt: int = mi.mesh.get_surface_count()
		for s_idx: int in range(surf_cnt):
			var mat: Material = mi.mesh.surface_get_material(s_idx)
			if mat != null and mat.resource_name.to_lower().contains("poro"):
				mi.set_surface_override_material(s_idx, empty_mat)


static func _measure_posed_bounds(model: HeroModel, fallback_h: float, _hero_id: String = "") -> Dictionary:
	var skels: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	var inv_root: Transform3D = model.global_transform.affine_inverse()
	var min_x: float = INF
	var max_x: float = -INF
	var min_y: float = INF
	var max_y: float = -INF
	var min_z: float = INF
	var max_z: float = -INF
	var count: int = 0
	var core_xs: Array[float] = []
	var core_zs: Array[float] = []
	var torso_min_y: float = INF
	var head_y: float = -INF
	var head_loc_y: float = -INF
	var neck_y: float = -INF
	var head_pos: Vector3 = Vector3.ZERO
	var has_head_pos: bool = false
	for s_node: Node in skels:
		var skel: Skeleton3D = s_node as Skeleton3D
		if skel == null:
			continue
		var bc: int = skel.get_bone_count()
		for b: int in range(bc):
			var bname: String = skel.get_bone_name(b).to_lower()
			if bname.contains("buffbone") or bname.contains("overhead"):
				if bname.contains("head_loc"):
					var hp_loc: Vector3 = inv_root * (skel.global_transform * skel.get_bone_global_pose(b).origin)
					if hp_loc.y > 0.1 and hp_loc.y < fallback_h * 2.5:
						head_loc_y = maxf(head_loc_y, hp_loc.y)
				continue
			var p: Vector3 = inv_root * (skel.global_transform * skel.get_bone_global_pose(b).origin)
			if p.y < 0.02 or p.y > fallback_h * 2.5 or absf(p.x) > 2.4 or absf(p.z) > 2.4:
				continue
			min_x = minf(min_x, p.x)
			max_x = maxf(max_x, p.x)
			min_y = minf(min_y, p.y)
			max_y = maxf(max_y, p.y)
			min_z = minf(min_z, p.z)
			max_z = maxf(max_z, p.z)
			count += 1
			var is_prop: bool = bname.contains("cape") or bname.contains("cloak") or bname.contains("weapon") or bname.contains("sword") or bname.contains("spear") or bname.contains("staff") or bname.contains("shield") or bname.contains("hair") or bname.contains("tail") or bname.contains("etwahl") or bname.contains("wing")
			if not is_prop:
				if bname == "head" or bname == "c_head" or bname.ends_with("_head") or (bname.contains("head") and not bname.contains("end")):
					if p.y > head_y:
						head_y = p.y
						head_pos = p
						has_head_pos = true
				elif bname.contains("neck"):
					neck_y = maxf(neck_y, p.y)
					core_xs.append(p.x)
					core_zs.append(p.z)
				elif bname.contains("spine") or bname.contains("chest") or bname.contains("pelvis") or bname.contains("hips"):
					torso_min_y = minf(torso_min_y, p.y)
					core_xs.append(p.x)
					core_zs.append(p.z)
	if count < 3:
		return { "cx": 0.0, "cy": fallback_h * 0.64, "cz": 0.0, "dist": clampf(fallback_h * 1.05, 1.55, 2.25) }

	var ref_head_y: float = head_y
	if ref_head_y <= 0.1:
		ref_head_y = head_loc_y if head_loc_y > 0.1 else ((neck_y + fallback_h * 0.08) if neck_y > 0.1 else max_y)

	var cx: float = clampf((min_x + max_x) * 0.5, -0.95, 0.95)
	var cz: float = clampf((min_z + max_z) * 0.5, -0.85, 0.85)
	if not core_xs.is_empty():
		var sum_x: float = 0.0
		var sum_z: float = 0.0
		for vx: float in core_xs:
			sum_x += vx
		for vz: float in core_zs:
			sum_z += vz
		cx = clampf(sum_x / float(core_xs.size()), -1.1, 1.1)
		cz = clampf(sum_z / float(core_zs.size()), -0.95, 0.95)
	if has_head_pos:
		cx = lerpf(cx, clampf(head_pos.x, -1.1, 1.1), 0.65)
		cz = lerpf(cz, clampf(head_pos.z, -0.95, 0.95), 0.50)

	var torso_span: float = (ref_head_y - torso_min_y) if (torso_min_y < INF and ref_head_y > torso_min_y + 0.12) else (fallback_h * 0.44)
	var dist: float = clampf(torso_span * 2.55, 1.32, 2.28)
	if _hero_id in ["orin", "kael", "brann", "zhar", "bjorn"]:
		dist = clampf(dist * 1.12, 1.48, 2.42)
	var half_h: float = dist * 0.286745
	var cy: float = clampf(ref_head_y - half_h * 0.24, fallback_h * 0.28, fallback_h * 1.45)
	return { "cx": cx, "cy": cy, "cz": cz, "dist": dist }


func _make_gradient_placeholder(hero_id: String) -> ImageTexture:
	var c1: Color = Color("#1E293B")
	var c2: Color = Color("#38BDF8")
	if GameData != null:
		var hero: Dictionary = GameData.get_hero(hero_id)
		var origin_id: String = str(hero.get("origin", "dawn"))
		var origin_cfg: Dictionary = GameData.traits_origins.get(origin_id, {}) as Dictionary
		c2 = Color(str(origin_cfg.get("color", "#38BDF8")))
		c1 = c2.darkened(0.65)
	var img: Image = Image.create(WIDTH, HEIGHT, false, Image.FORMAT_RGBA8)
	for y: int in range(HEIGHT):
		var t: float = float(y) / float(HEIGHT - 1)
		var col: Color = c1.lerp(c2, 1.0 - t * 0.85)
		for x: int in range(WIDTH):
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

