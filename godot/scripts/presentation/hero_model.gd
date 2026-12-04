class_name HeroModel
extends Node3D
## Visual 3D character wrapper with AABB height normalisation, animations, team ring and procedural fallback.

const HERO_SCALE: float = 0.75
const STAR_SCALES: Array[float] = [1.0, 1.15, 1.32]

var hero_id: String = ""
var side: int = 0
var star: int = 1
var loaded_real_glb: bool = false
var resolved_height: float = 1.65
var unresolved_clips: Array[String] = []

var _facing_pivot: Node3D
var _pivot: Node3D
var _anim_player: AnimationPlayer
var _ring_mesh: MeshInstance3D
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

	var star_mult: float = STAR_SCALES[star - 1]
	resolved_height = bind_height * HERO_SCALE * star_mult
	_normalize_pivot_bounds(resolved_height)
	_apply_facing(side, yaw_deg)

	_anim_player = _find_animation_player(_pivot)
	if _anim_player != null:
		_configure_animation_loops()
		if not _anim_player.animation_finished.is_connected(_on_animation_finished):
			_anim_player.animation_finished.connect(_on_animation_finished)

	set_team_ring(side)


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

	resolved_height = target_h
	_normalize_pivot_bounds(resolved_height)
	_facing_pivot.rotation.y = (PI / 2.0) if p_side == 0 else (-PI / 2.0)


func set_team_ring(p_side: int) -> void:
	side = p_side
	if _ring_mesh == null or not is_instance_valid(_ring_mesh):
		_ring_mesh = MeshInstance3D.new()
		_ring_mesh.name = "TeamRing"
		var torus: TorusMesh = TorusMesh.new()
		torus.inner_radius = 0.50
		torus.outer_radius = 0.62
		torus.rings = 24
		torus.ring_segments = 8
		_ring_mesh.mesh = torus
		_ring_mesh.scale = Vector3(1.0, 0.25, 1.0)
		_ring_mesh.position = Vector3(0.0, 0.03, 0.0)
		add_child(_ring_mesh)

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	var col: Color = Color("#38BDF8") if side == 0 else Color("#FB7185")
	if star == 3:
		col = col.lerp(Color("#FACC15"), 0.55)
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.6 if star >= 2 else 1.1
	mat.roughness = 0.3
	_ring_mesh.material_override = mat
	var ring_s: float = STAR_SCALES[clampi(star - 1, 0, 2)]
	_ring_mesh.scale = Vector3(ring_s, 0.25, ring_s)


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
	var meshes: Array[MeshInstance3D] = []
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
	for ch: Node in get_children():
		ch.queue_free()
	_ring_mesh = null
	_anim_player = null
	loaded_real_glb = false

