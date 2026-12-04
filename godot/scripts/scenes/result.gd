extends Node3D
## Post-match Result screen with rotating 3D MVP Hero, stats breakdown and rematch controls.

const HDRI_PATH := "res://assets/hdri/sky_1k.hdr"

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var cam: Camera3D = $Camera3D
@onready var stage: Node3D = $Stage
@onready var root_ui: Control = $UILayer/RootUI

var _mvp_model: HeroModel = null
var _data: Dictionary = {}


func _ready() -> void:
	_setup_env()
	_data = _resolve_result()
	_build_3d()
	_build_ui()


func _process(delta: float) -> void:
	if _mvp_model != null:
		_mvp_model.rotation.y += deg_to_rad(20.0) * delta


func _setup_env() -> void:
	if world_env != null and world_env.environment != null:
		var env: Environment = world_env.environment
		if ResourceLoader.exists(HDRI_PATH):
			var hdr_tex: Texture2D = load(HDRI_PATH) as Texture2D
			if hdr_tex != null:
				var pano: PanoramaSkyMaterial = PanoramaSkyMaterial.new()
				pano.panorama = hdr_tex
				env.sky.sky_material = pano
			else:
				env.sky.sky_material = ProceduralSkyMaterial.new()
		else:
			env.sky.sky_material = ProceduralSkyMaterial.new()
	if cam != null:
		cam.look_at_from_position(Vector3(1.8, 2.6, 6.4), Vector3(0.4, 1.35, 0.0), Vector3.UP)


func _resolve_result() -> Dictionary:
	if Session != null and not Session.last_result.is_empty():
		return Session.last_result
	return {
		"winner": 0,
		"highestStar": 2,
		"mvpHero": "solan",
		"mvpDamage": 2480.0,
		"stats": [
			{ "damage": 4820.0, "deployed": 16, "kills": 11, "towers": 2, "healed": 640.0, "spent": 48, "skills": 9 },
			{ "damage": 3150.0, "deployed": 14, "kills": 7, "towers": 0, "healed": 320.0, "spent": 44, "skills": 6 },
		],
		"tiers": [
			{ "id": "dawn", "count": 4, "tier": 2, "required": 4 },
			{ "id": "vanguard", "count": 2, "tier": 1, "required": 2 },
		],
	}


func _build_3d() -> void:
	var ped: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = 1.35
	cm.bottom_radius = 1.55
	cm.height = 0.55
	ped.mesh = cm
	ped.position = Vector3(-1.4, 0.275, 0.0)
	var pmat: StandardMaterial3D = StandardMaterial3D.new()
	pmat.albedo_color = Color("#1E293B")
	pmat.roughness = 0.4
	ped.material_override = pmat
	stage.add_child(ped)

	var spot: SpotLight3D = SpotLight3D.new()
	spot.position = Vector3(-1.4, 5.5, 2.2)
	spot.light_color = Color("#FEF08A")
	spot.light_energy = 5.0
	spot.spot_range = 12.0
	spot.spot_angle = 40.0
	stage.add_child(spot)
	spot.look_at(Vector3(-1.4, 1.0, 0.0), Vector3.UP)

	var mvp_id: String = str(_data.get("mvpHero", "solan"))
	var h_star: int = int(_data.get("highestStar", 2))
	_mvp_model = HeroModel.new()
	_mvp_model.position = Vector3(-1.4, 0.55, 0.0)
	stage.add_child(_mvp_model)
	_mvp_model.setup(mvp_id, 0, h_star)
	if _mvp_model.has_node("FacingPivot"):
		(_mvp_model.get_node("FacingPivot") as Node3D).rotation.y = 0.0
	_mvp_model.play_state("idle")

	if int(_data.get("winner", 1)) == 0:
		var confetti: CPUParticles3D = CPUParticles3D.new()
		confetti.position = Vector3(-1.4, 4.2, 0.0)
		confetti.amount = 36
		confetti.lifetime = 2.2
		confetti.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		confetti.emission_box_extents = Vector3(2.5, 0.2, 1.5)
		confetti.gravity = Vector3(0.0, -3.5, 0.0)
		confetti.color = Color("#FACC15")
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(0.08, 0.08, 0.02)
		var bmat: StandardMaterial3D = StandardMaterial3D.new()
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bmat.vertex_color_use_as_albedo = true
		bm.material = bmat
		confetti.mesh = bm
		stage.add_child(confetti)
		confetti.emitting = true


func _build_ui() -> void:
	root_ui.theme = ThemeFactory.build()
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	root_ui.add_child(margin)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_child(hb)

	# Left space frames the 3D MVP
	var left_sp: Control = Control.new()
	left_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_sp.size_flags_stretch_ratio = 0.44
	hb.add_child(left_sp)

	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 0.56
	right_panel.add_theme_stylebox_override("panel", ThemeFactory.card_style(Color("#D4AF37"), Color("#0F172AE8")))
	hb.add_child(right_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	right_panel.add_child(vb)

	var is_win: bool = int(_data.get("winner", 1)) == 0
	var banner: Label = Label.new()
	banner.text = "CHIẾN THẮNG!" if is_win else "THẤT BẠI"
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_font_size_override("font_size", 44)
	banner.add_theme_color_override("font_color", Color("#FACC15") if is_win else Color("#FB7185"))
	banner.add_theme_constant_override("outline_size", 8)
	if ThemeFactory.font_bold() != null:
		banner.add_theme_font_override("font", ThemeFactory.font_bold())
	vb.add_child(banner)
	banner.scale = Vector2(0.5, 0.5)
	var tw: Tween = create_tween()
	tw.tween_property(banner, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var mvp_id: String = str(_data.get("mvpHero", "solan"))
	var hero: Dictionary = GameData.get_hero(mvp_id)
	var h_star: int = int(_data.get("highestStar", 1))
	var stars_str: String = ""
	for _i: int in range(clampi(h_star, 1, 3)):
		stars_str += "★"

	var mvp_lbl: Label = Label.new()
	mvp_lbl.text = "MVP: %s · %d sát thương   |   Cấp sao cao nhất: %s" % [
		str(hero.get("name", mvp_id)), int(round(float(_data.get("mvpDamage", 0.0)))), stars_str
	]
	mvp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mvp_lbl.add_theme_font_size_override("font_size", 18)
	mvp_lbl.add_theme_color_override("font_color", Color("#7DD3FC"))
	vb.add_child(mvp_lbl)

	# Stats Table (3 cols: Label, TA, ĐỊCH)
	var stats_arr: Array = _data.get("stats", [{}, {}]) as Array
	var st0: Dictionary = stats_arr[0] as Dictionary if stats_arr.size() > 0 else {}
	var st1: Dictionary = stats_arr[1] as Dictionary if stats_arr.size() > 1 else {}

	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 4)
	vb.add_child(grid)

	_add_cell(grid, "CHỈ SỐ", Color("#94A3B8"), true)
	_add_cell(grid, "TA", Color("#38BDF8"), true)
	_add_cell(grid, "ĐỊCH", Color("#FB7185"), true)

	var rows: Array[Array] = [
		["Sát thương", "damage"],
		["Tướng triển khai", "deployed"],
		["Hạ gục", "kills"],
		["Trụ phá huỷ", "towers"],
		["Hồi máu", "healed"],
		["Năng lượng đã dùng", "spent"],
		["Kỹ năng", "skills"],
	]
	for r: Array in rows:
		var k: String = str(r[1])
		_add_cell(grid, str(r[0]), Color("#E2E8F0"), false)
		_add_cell(grid, str(int(round(float(st0.get(k, 0))))), Color("#F8FAFC"), false)
		_add_cell(grid, str(int(round(float(st1.get(k, 0))))), Color("#CBD5E1"), false)

	# Tiers
	var tier_row: HFlowContainer = HFlowContainer.new()
	tier_row.add_theme_constant_override("h_separation", 6)
	vb.add_child(tier_row)
	for tr_var: Variant in (_data.get("tiers", []) as Array):
		var tr_d: Dictionary = tr_var as Dictionary
		var tid: String = str(tr_d.get("id", ""))
		var is_org: bool = GameData.traits_origins.has(tid)
		var meta: Dictionary = (GameData.traits_origins.get(tid, {}) if is_org else GameData.traits_roles.get(tid, {})) as Dictionary
		var col: Color = Color(str(meta.get("color", "#CBD5E1")))
		var p: PanelContainer = PanelContainer.new()
		p.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#0F172AE0"), col))
		tier_row.add_child(p)
		var tl: Label = Label.new()
		tl.text = "%s (%d/%d)" % [str(meta.get("name", tid)), int(tr_d.get("count", 0)), int(tr_d.get("required", 0))]
		tl.add_theme_font_size_override("font_size", 14)
		tl.add_theme_color_override("font_color", col)
		p.add_child(tl)

	var wins_v: int = int(Session.save_data.get("wins", 0)) if Session != null else 0
	var losses_v: int = int(Session.save_data.get("losses", 0)) if Session != null else 0
	var rec_lbl: Label = Label.new()
	rec_lbl.text = "Tổng: Thắng %d · Thua %d" % [wins_v, losses_v]
	rec_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rec_lbl.add_theme_font_size_override("font_size", 16)
	vb.add_child(rec_lbl)

	var sp: Control = Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sp)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	vb.add_child(btn_row)

	var rematch_btn: Button = Button.new()
	rematch_btn.text = "ĐẤU LẠI"
	rematch_btn.custom_minimum_size = Vector2(210.0, 68.0)
	UiFx.primary(rematch_btn)
	UiFx.wire_button(rematch_btn)
	rematch_btn.pressed.connect(func() -> void:
		if Session != null:
			Session.active_battle = null
			Session.match_seed += 1
		Router.go("mulligan")
	)
	btn_row.add_child(rematch_btn)

	var lobby_btn: Button = Button.new()
	lobby_btn.text = "VỀ SẢNH"
	lobby_btn.custom_minimum_size = Vector2(210.0, 68.0)
	UiFx.wire_button(lobby_btn)
	lobby_btn.pressed.connect(func() -> void:
		if Session != null:
			Session.active_battle = null
		Router.go("lobby")
	)
	btn_row.add_child(lobby_btn)


func _add_cell(grid: GridContainer, txt: String, col: Color, bold_flag: bool) -> void:
	var l: Label = Label.new()
	l.text = txt
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_color_override("font_color", col)
	l.add_theme_font_size_override("font_size", 16 if not bold_flag else 17)
	if bold_flag and ThemeFactory.font_bold() != null:
		l.add_theme_font_override("font", ThemeFactory.font_bold())
	grid.add_child(l)

