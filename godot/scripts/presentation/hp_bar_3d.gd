class_name HpBar3D
extends Node3D
## Billboarded 3D Castle Crush circular Team/Archetype Medallion + Health/Shield bar + Live Skill Charge Gauge.

var bar_width: float = 1.1
var bar_height: float = 0.13
var role_id: String = ""

var _bg_mesh: MeshInstance3D
var _fill_pivot: Node3D
var _fill_mesh: MeshInstance3D
var _shield_pivot: Node3D
var _shield_mesh: MeshInstance3D
var _skill_bg: MeshInstance3D
var _skill_pivot: Node3D
var _skill_mesh: MeshInstance3D
var _skill_mat: StandardMaterial3D
var _medallion_ring: MeshInstance3D
var _medallion_disc: MeshInstance3D
var _star_label: Label3D
var _fill_mat: StandardMaterial3D
var _medallion_mat: StandardMaterial3D


func setup(width: float = 1.1, height: float = 0.13, side: int = 0, show_stars: int = 0, p_role: String = "") -> void:
	bar_width = width
	bar_height = height
	role_id = p_role
	for ch: Node in get_children():
		ch.queue_free()

	var has_skill_bar: bool = (show_stars > 0)
	var total_bg_h: float = (bar_height + 0.095) if has_skill_bar else (bar_height + 0.05)
	var bg_y: float = -0.022 if has_skill_bar else 0.0

	var q_bg: QuadMesh = QuadMesh.new()
	q_bg.size = Vector2(bar_width + 0.06, total_bg_h)
	_bg_mesh = MeshInstance3D.new()
	_bg_mesh.mesh = q_bg
	_bg_mesh.position = Vector3(0.0, bg_y, 0.0)
	_bg_mesh.material_override = _unshaded_mat(Color("#09070F"), 9)
	add_child(_bg_mesh)

	_fill_pivot = Node3D.new()
	_fill_pivot.position = Vector3(-bar_width * 0.5, 0.0, 0.002)
	add_child(_fill_pivot)

	var q_fill: QuadMesh = QuadMesh.new()
	q_fill.size = Vector2(bar_width, bar_height)
	_fill_mesh = MeshInstance3D.new()
	_fill_mesh.mesh = q_fill
	_fill_mesh.position = Vector3(bar_width * 0.5, 0.0, 0.0)
	_fill_mat = _unshaded_mat(Color("#2563EB") if side == 0 else Color("#DC2626"), 10)
	_fill_mesh.material_override = _fill_mat
	_fill_pivot.add_child(_fill_mesh)

	_shield_pivot = Node3D.new()
	_shield_pivot.position = Vector3(-bar_width * 0.5, 0.0, 0.004)
	_shield_pivot.visible = false
	add_child(_shield_pivot)

	var q_sh: QuadMesh = QuadMesh.new()
	q_sh.size = Vector2(bar_width, bar_height * 0.85)
	_shield_mesh = MeshInstance3D.new()
	_shield_mesh.mesh = q_sh
	_shield_mesh.position = Vector3(bar_width * 0.5, 0.0, 0.0)
	_shield_mesh.material_override = _unshaded_mat(Color("#F8FAFC"), 11)
	_shield_pivot.add_child(_shield_mesh)

	if has_skill_bar:
		# Live Golden/Role Skill Cooldown Charge Gauge right beneath HP bar!
		var sk_y: float = -bar_height * 0.5 - 0.032
		_skill_pivot = Node3D.new()
		_skill_pivot.position = Vector3(-bar_width * 0.5, sk_y, 0.003)
		add_child(_skill_pivot)

		var q_sk: QuadMesh = QuadMesh.new()
		q_sk.size = Vector2(bar_width, 0.038)
		_skill_mesh = MeshInstance3D.new()
		_skill_mesh.mesh = q_sk
		_skill_mesh.position = Vector3(bar_width * 0.5, 0.0, 0.0)
		_skill_mat = _unshaded_mat(Color("#FACC15"), 10)
		_skill_mesh.material_override = _skill_mat
		_skill_pivot.add_child(_skill_mesh)

		# Castle Crush Circular Archetype + Star Medallion on left end of HP bar
		var m_pos: Vector3 = Vector3(-bar_width * 0.5 - 0.15, 0.0, 0.006)
		var ring_m: SphereMesh = SphereMesh.new()
		ring_m.radius = 0.20
		ring_m.height = 0.40
		_medallion_ring = MeshInstance3D.new()
		_medallion_ring.mesh = ring_m
		_medallion_ring.scale = Vector3(1.0, 1.0, 0.08)
		_medallion_ring.position = m_pos
		var r_col: Color = CcIcons.role_color(role_id) if role_id != "" else Color("#FDE047")
		_medallion_ring.material_override = _unshaded_mat(Color("#FDE047") if show_stars >= 2 else r_col, 11)
		add_child(_medallion_ring)

		var disc_m: SphereMesh = SphereMesh.new()
		disc_m.radius = 0.15
		disc_m.height = 0.30
		_medallion_disc = MeshInstance3D.new()
		_medallion_disc.mesh = disc_m
		_medallion_disc.scale = Vector3(1.0, 1.0, 0.09)
		_medallion_disc.position = m_pos + Vector3(0.0, 0.0, 0.003)
		_medallion_mat = _unshaded_mat(Color("#1D4ED8") if side == 0 else Color("#B91C1C"), 12)
		_medallion_disc.material_override = _medallion_mat
		add_child(_medallion_disc)

		_star_label = Label3D.new()
		_star_label.position = m_pos + Vector3(0.0, 0.0, 0.01)
		_star_label.font_size = 42
		_star_label.pixel_size = 0.0044
		_star_label.outline_size = 9
		_star_label.outline_modulate = Color("#09070F")
		_star_label.no_depth_test = true
		_star_label.render_priority = 13
		var bold_font: Font = ThemeFactory.font_bold()
		if bold_font != null:
			_star_label.font = bold_font
		add_child(_star_label)
		set_stars(show_stars)


func _process(_delta: float) -> void:
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var cam: Camera3D = vp.get_camera_3d()
	if cam != null:
		global_basis = cam.global_basis


func set_team(side: int) -> void:
	var c: Color = Color("#2563EB") if side == 0 else Color("#DC2626")
	if _fill_mat != null:
		_fill_mat.albedo_color = c
	if _medallion_mat != null:
		_medallion_mat.albedo_color = c


func set_stars(star_count: int) -> void:
	if _star_label == null:
		return
	if star_count <= 0:
		_star_label.visible = false
		return
	_star_label.visible = true
	var clamped: int = clampi(star_count, 1, 3)
	var role_sym: String = ""
	match role_id:
		"guardian": role_sym = "🛡"
		"vanguard": role_sym = "⚔"
		"ranger": role_sym = "➤"
		"mage": role_sym = "✦"
		"support": role_sym = "✚"
	_star_label.text = ("%s%d" % [role_sym, clamped]) if clamped == 1 else ("%d★" % clamped)
	_star_label.modulate = Color("#FEF08A") if clamped >= 2 else Color("#FFFFFF")
	if _medallion_ring != null:
		var r_col: Color = CcIcons.role_color(role_id) if role_id != "" else Color("#09070F")
		_medallion_ring.material_override = _unshaded_mat(Color("#FACC15") if clamped >= 2 else r_col, 11)


func set_skill_ratio(ratio: float) -> void:
	if _skill_pivot == null:
		return
	var r: float = clampf(ratio, 0.0, 1.0)
	_skill_pivot.scale.x = maxf(0.02, r)
	if _skill_mat != null:
		_skill_mat.albedo_color = Color("#FEF08A") if r >= 0.92 else Color("#F59E0B")


func set_values(hp: float, max_hp: float, shield: float = 0.0) -> void:
	if _fill_pivot == null:
		return
	var denom: float = maxf(1.0, max_hp)
	var ratio: float = clampf(hp / denom, 0.0, 1.0)
	_fill_pivot.scale.x = maxf(0.001, ratio)
	_fill_pivot.visible = ratio > 0.001

	if _shield_pivot != null:
		var sh_ratio: float = clampf(shield / denom, 0.0, 1.0 - ratio * 0.5)
		if sh_ratio > 0.005:
			_shield_pivot.visible = true
			var start_x: float = minf(bar_width * ratio, bar_width * (1.0 - sh_ratio))
			_shield_pivot.position.x = -bar_width * 0.5 + start_x
			_shield_pivot.scale.x = clampf(sh_ratio, 0.01, 1.0)
		else:
			_shield_pivot.visible = false


static func _unshaded_mat(col: Color, prio: int) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mat.no_depth_test = true
	mat.render_priority = prio
	return mat
