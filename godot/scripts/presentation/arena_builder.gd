class_name ArenaBuilder
extends Node3D
## Builds the 3D Kora War battlefield, lanes, river, bridges, banners, deploy overlays and structures.

const STONE_DIFF := "res://assets/textures/arena/arena-stone-diffuse.webp"
const STONE_NORM := "res://assets/textures/arena/arena-stone-normal.webp"
const STONE_ROUGH := "res://assets/textures/arena/arena-stone-roughness.webp"
const WALL_DIFF := "res://assets/textures/arena/arena-wall-diffuse.webp"
const BANNER_BLUE := "res://assets/textures/arena/arena-banner-blue.webp"
const BANNER_RED := "res://assets/textures/arena/arena-banner-red.webp"

var tower_views: Dictionary = {}
var core_views: Dictionary = {}

var _deploy_overlays: Array[MeshInstance3D] = []
var _deploy_mats: Array[StandardMaterial3D] = []
var _lane_highlights: Array[MeshInstance3D] = []
var _spell_ring: MeshInstance3D
var _spell_disc: MeshInstance3D
var _spell_ring_mat: StandardMaterial3D
var _spell_disc_mat: StandardMaterial3D


func build(board: Dictionary, vfx: VfxPool) -> void:
	for ch: Node in get_children():
		ch.queue_free()
	tower_views.clear()
	core_views.clear()
	_deploy_overlays.clear()
	_deploy_mats.clear()
	_lane_highlights.clear()

	_build_ground(board)
	_build_lanes(board)
	_build_river_and_bridges()
	_build_margins_and_walls()
	_build_banners()
	_build_overlays(board)
	_build_structures(board, vfx)


func _build_ground(_board: Dictionary) -> void:
	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	floor_mesh.name = "StoneGround"
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(36.0, 18.0)
	floor_mesh.mesh = pm
	floor_mesh.material_override = _stone_mat(Color("#FFFFFF"), Vector3(9.0, 4.5, 1.0))
	add_child(floor_mesh)


func _build_lanes(board: Dictionary) -> void:
	var half_w: float = float(board.get("halfWidth", 1.55))
	var lane_mat: StandardMaterial3D = _stone_mat(Color("#FFF1D6"), Vector3(7.5, 0.9, 1.0))
	lane_mat.roughness = 0.72
	for i: int in range(LaneSpace.LANES.size()):
		var lane_z: float = LaneSpace.LANES[i]
		var strip: MeshInstance3D = MeshInstance3D.new()
		strip.name = "LaneStrip_%d" % i
		var pm: PlaneMesh = PlaneMesh.new()
		pm.size = Vector2(28.0, 2.0 * half_w)
		strip.mesh = pm
		strip.position = Vector3(0.0, 0.015, lane_z)
		strip.material_override = lane_mat
		add_child(strip)


func _build_river_and_bridges() -> void:
	var river: MeshInstance3D = MeshInstance3D.new()
	river.name = "River"
	var rpm: PlaneMesh = PlaneMesh.new()
	rpm.size = Vector2(2.2, 14.6)
	river.mesh = rpm
	river.position = Vector3(0.0, 0.025, 0.0)
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.albedo_color = Color(0.133, 0.827, 0.933, 0.8)
	rmat.emission_enabled = true
	rmat.emission = Color("#0EA5E9")
	rmat.emission_energy_multiplier = 0.6
	rmat.roughness = 0.08
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	river.material_override = rmat
	add_child(river)

	var bridge_mat: StandardMaterial3D = StandardMaterial3D.new()
	bridge_mat.albedo_color = Color("#9A7B56")
	bridge_mat.roughness = 0.75
	for i: int in range(LaneSpace.LANES.size()):
		var b: MeshInstance3D = MeshInstance3D.new()
		b.name = "Bridge_%d" % i
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(2.6, 0.15, 3.0)
		b.mesh = bm
		b.position = Vector3(0.0, 0.03, LaneSpace.LANES[i])
		b.material_override = bridge_mat
		add_child(b)


func _build_margins_and_walls() -> void:
	var grass_mat: StandardMaterial3D = StandardMaterial3D.new()
	grass_mat.albedo_color = Color("#4D7C3A")
	grass_mat.roughness = 0.9
	for z_sign: float in [-1.0, 1.0]:
		var grass: MeshInstance3D = MeshInstance3D.new()
		var gp: PlaneMesh = PlaneMesh.new()
		gp.size = Vector2(44.0, 10.0)
		grass.mesh = gp
		grass.position = Vector3(0.0, -0.01, z_sign * 11.6)
		grass.material_override = grass_mat
		add_child(grass)

		var wall: MeshInstance3D = MeshInstance3D.new()
		var wm: BoxMesh = BoxMesh.new()
		wm.size = Vector3(36.0, 1.3, 0.7)
		wall.mesh = wm
		wall.position = Vector3(0.0, 0.65, z_sign * 7.4)
		var wmat: StandardMaterial3D = StandardMaterial3D.new()
		if ResourceLoader.exists(WALL_DIFF):
			wmat.albedo_texture = load(WALL_DIFF) as Texture2D
		else:
			wmat.albedo_color = Color("#64748B")
		wmat.uv1_scale = Vector3(12.0, 1.0, 1.0)
		wmat.roughness = 0.85
		wall.material_override = wmat
		add_child(wall)


func _build_banners() -> void:
	var infos: Array[Dictionary] = [
		{ "x": -16.0, "tex": BANNER_BLUE, "tint": Color("#38BDF8"), "rot": PI * 0.5 },
		{ "x": 16.0, "tex": BANNER_RED, "tint": Color("#FB7185"), "rot": -PI * 0.5 },
	]
	for idx: int in range(infos.size()):
		var info: Dictionary = infos[idx]
		var banner: MeshInstance3D = MeshInstance3D.new()
		banner.name = "Banner_%d" % idx
		var qm: QuadMesh = QuadMesh.new()
		qm.size = Vector2(3.6, 5.4)
		banner.mesh = qm
		banner.position = Vector3(float(info["x"]), 2.7, 0.0)
		banner.rotation.y = float(info["rot"])
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		var tex_p: String = str(info["tex"])
		if ResourceLoader.exists(tex_p):
			mat.albedo_texture = load(tex_p) as Texture2D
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

	for i: int in range(LaneSpace.LANES.size()):
		var lz: float = LaneSpace.LANES[i]
		var ov: MeshInstance3D = MeshInstance3D.new()
		ov.name = "DeployZone_%d" % i
		var pm: PlaneMesh = PlaneMesh.new()
		pm.size = Vector2(zone_w, half_w * 1.9)
		ov.mesh = pm
		ov.position = Vector3(center_x, 0.04, lz)
		ov.visible = false
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.22, 0.74, 0.97, 0.28)
		ov.material_override = mat
		add_child(ov)
		_deploy_overlays.append(ov)
		_deploy_mats.append(mat)

		var lh: MeshInstance3D = MeshInstance3D.new()
		lh.name = "LaneHighlight_%d" % i
		var lpm: PlaneMesh = PlaneMesh.new()
		lpm.size = Vector2(28.0, half_w * 2.0)
		lh.mesh = lpm
		lh.position = Vector3(0.0, 0.035, lz)
		lh.visible = false
		var lmat: StandardMaterial3D = StandardMaterial3D.new()
		lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		lmat.albedo_color = Color(0.98, 0.80, 0.08, 0.22)
		lh.material_override = lmat
		add_child(lh)
		_lane_highlights.append(lh)

	_spell_ring = MeshInstance3D.new()
	_spell_ring.name = "SpellPreviewRing"
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = 0.88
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
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.03
	_spell_disc.mesh = cm
	_spell_disc.visible = false
	_spell_disc_mat = StandardMaterial3D.new()
	_spell_disc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spell_disc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_spell_disc.material_override = _spell_disc_mat
	add_child(_spell_disc)


func _build_structures(board: Dictionary, vfx: VfxPool) -> void:
	var tower_x: float = float(board.get("towerX", 9.0))
	var core_x: float = float(board.get("coreX", 14.0))

	for side: int in [0, 1]:
		var x_sign: float = -1.0 if side == 0 else 1.0
		for lane_idx: int in range(LaneSpace.LANES.size()):
			var tv: StructureView = StructureView.new()
			var key: String = "%d-%d" % [side, lane_idx]
			tv.name = "Tower_%s" % key
			tv.position = Vector3(x_sign * tower_x, 0.0, LaneSpace.LANES[lane_idx])
			add_child(tv)
			tv.setup("tower", side, 4.2, vfx)
			tower_views[key] = tv

		var cv: StructureView = StructureView.new()
		cv.name = "Core_%d" % side
		cv.position = Vector3(x_sign * core_x, 0.0, 0.0)
		add_child(cv)
		cv.setup("core", side, 5.5, vfx)
		core_views[side] = cv


func show_deploy_zones(visible_flag: bool, valid: bool = true) -> void:
	var col: Color = Color(0.22, 0.74, 0.97, 0.28) if valid else Color(0.94, 0.27, 0.27, 0.28)
	for i: int in range(_deploy_overlays.size()):
		_deploy_overlays[i].visible = visible_flag
		_deploy_mats[i].albedo_color = col


func highlight_lane(lane: int) -> void:
	for i: int in range(_lane_highlights.size()):
		_lane_highlights[i].visible = (i == lane)


func show_spell_preview(world_pos: Vector3, radius: float, col: Color, valid: bool) -> void:
	var tint: Color = col if valid else Color("#EF4444")
	_spell_ring.visible = true
	_spell_ring.position = Vector3(world_pos.x, 0.06, world_pos.z)
	_spell_ring.scale = Vector3(radius, 0.2, radius)
	_spell_ring_mat.albedo_color = Color(tint.r, tint.g, tint.b, 0.92)

	_spell_disc.visible = true
	_spell_disc.position = Vector3(world_pos.x, 0.045, world_pos.z)
	_spell_disc.scale = Vector3(radius, 1.0, radius)
	_spell_disc_mat.albedo_color = Color(tint.r, tint.g, tint.b, 0.26)


func hide_spell_preview() -> void:
	if _spell_ring != null:
		_spell_ring.visible = false
	if _spell_disc != null:
		_spell_disc.visible = false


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

