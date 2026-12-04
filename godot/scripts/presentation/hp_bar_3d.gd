class_name HpBar3D
extends Node3D
## Billboarded 3D health + shield + star badge bar.

var bar_width: float = 1.1
var bar_height: float = 0.13

var _bg_mesh: MeshInstance3D
var _fill_pivot: Node3D
var _fill_mesh: MeshInstance3D
var _shield_pivot: Node3D
var _shield_mesh: MeshInstance3D
var _star_label: Label3D
var _fill_mat: StandardMaterial3D


func setup(width: float = 1.1, height: float = 0.13, side: int = 0, show_stars: int = 0) -> void:
	bar_width = width
	bar_height = height
	for ch: Node in get_children():
		ch.queue_free()

	var q_bg: QuadMesh = QuadMesh.new()
	q_bg.size = Vector2(bar_width + 0.06, bar_height + 0.05)
	_bg_mesh = MeshInstance3D.new()
	_bg_mesh.mesh = q_bg
	var bg_mat: StandardMaterial3D = _unshaded_mat(Color("#0B1220"), 9)
	_bg_mesh.material_override = bg_mat
	add_child(_bg_mesh)

	_fill_pivot = Node3D.new()
	_fill_pivot.position = Vector3(-bar_width * 0.5, 0.0, 0.002)
	add_child(_fill_pivot)

	var q_fill: QuadMesh = QuadMesh.new()
	q_fill.size = Vector2(bar_width, bar_height)
	_fill_mesh = MeshInstance3D.new()
	_fill_mesh.mesh = q_fill
	_fill_mesh.position = Vector3(bar_width * 0.5, 0.0, 0.0)
	_fill_mat = _unshaded_mat(Color("#38BDF8") if side == 0 else Color("#FB7185"), 10)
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

	_star_label = Label3D.new()
	_star_label.position = Vector3(0.0, bar_height * 0.5 + 0.17, 0.005)
	_star_label.font_size = 44
	_star_label.pixel_size = 0.0045
	_star_label.outline_size = 8
	_star_label.outline_modulate = Color("#0F172A")
	_star_label.modulate = Color("#FACC15")
	_star_label.no_depth_test = true
	_star_label.render_priority = 12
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
	if _fill_mat != null:
		_fill_mat.albedo_color = Color("#38BDF8") if side == 0 else Color("#FB7185")


func set_stars(star_count: int) -> void:
	if _star_label == null:
		return
	if star_count <= 0:
		_star_label.visible = false
		return
	_star_label.visible = true
	var stars_txt: String = ""
	for _i: int in range(clampi(star_count, 1, 3)):
		stars_txt += "★"
	_star_label.text = stars_txt
	_star_label.modulate = Color("#FACC15") if star_count >= 2 else Color("#E2E8F0")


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
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.no_depth_test = true
	m.render_priority = prio
	return m

