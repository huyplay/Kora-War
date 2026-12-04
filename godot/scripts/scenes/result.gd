extends Node3D
## UI-baseline Post-Match Result screen featuring the ornate Castle Crush Heraldic Shield,
## Liên Quân / TFT Rank & LP progression bar, animated stat/DPS count-up, 3D MVP Hero
## with twin golden spotlight beams, and Emerald Bevel CTA.

const RANK_TIERS: Array[Dictionary] = [
	{ "name": "Đồng", "min": 0, "max": 200, "color": "#B45309" },
	{ "name": "Bạc", "min": 200, "max": 400, "color": "#94A3B8" },
	{ "name": "Vàng", "min": 400, "max": 600, "color": "#FACC15" },
	{ "name": "Bạch Kim", "min": 600, "max": 800, "color": "#2DD4BF" },
	{ "name": "Kim Cương", "min": 800, "max": 1000, "color": "#38BDF8" },
	{ "name": "Tinh Anh", "min": 1000, "max": 1200, "color": "#C084FC" },
	{ "name": "Cao Thủ", "min": 1200, "max": 1500, "color": "#A855F7" },
	{ "name": "Thách Đấu", "min": 1500, "max": 2000, "color": "#F43F5E" },
]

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
		_mvp_model.rotation.y += deg_to_rad(22.0) * delta


func _setup_env() -> void:
	if world_env != null and world_env.environment != null:
		var env: Environment = world_env.environment
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color("#120D1D")
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color("#9B8CE0")
		env.ambient_light_energy = 0.9
		env.tonemap_mode = Environment.TONE_MAPPER_AGX
	if cam != null:
		cam.look_at_from_position(Vector3(1.55, 2.55, 6.4), Vector3(0.1, 1.25, 0.0), Vector3.UP)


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
		"heroBreakdown": [
			{ "heroId": "solan", "damage": 2480, "star": 2, "skills": 4 },
			{ "heroId": "ezran", "damage": 1460, "star": 2, "skills": 3 },
			{ "heroId": "seren", "damage": 880, "star": 1, "skills": 2 },
		],
	}


func _build_3d() -> void:
	# Torchlit Castle Victory Hall Floor, Columns & Braziers behind MVP Pedestal
	var floor_mi: MeshInstance3D = MeshInstance3D.new()
	var fpm: PlaneMesh = PlaneMesh.new()
	fpm.size = Vector2(26.0, 18.0)
	floor_mi.mesh = fpm
	var fmat: StandardMaterial3D = StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/arena/arena-stone-diffuse.webp"):
		fmat.albedo_texture = load("res://assets/textures/arena/arena-stone-diffuse.webp") as Texture2D
	if ResourceLoader.exists("res://assets/textures/arena/arena-stone-normal.webp"):
		fmat.normal_enabled = true
		fmat.normal_texture = load("res://assets/textures/arena/arena-stone-normal.webp") as Texture2D
	fmat.albedo_color = Color("#463C58")
	fmat.uv1_scale = Vector3(6.0, 4.0, 1.0)
	floor_mi.material_override = fmat
	stage.add_child(floor_mi)

	var col_mat: StandardMaterial3D = StandardMaterial3D.new()
	col_mat.albedo_color = Color("#241C38")
	col_mat.roughness = 0.88
	for cx_pos: float in [-4.4, -1.55, 1.4, 4.2]:
		var col_mi: MeshInstance3D = MeshInstance3D.new()
		var ccm: CylinderMesh = CylinderMesh.new()
		ccm.top_radius = 0.72
		ccm.bottom_radius = 0.85
		ccm.height = 6.2
		col_mi.mesh = ccm
		col_mi.position = Vector3(cx_pos, 2.8, -4.8)
		col_mi.material_override = col_mat
		stage.add_child(col_mi)

	var fire_mat: StandardMaterial3D = StandardMaterial3D.new()
	fire_mat.albedo_color = Color("#FACC15")
	fire_mat.emission_enabled = true
	fire_mat.emission = Color("#F97316")
	fire_mat.emission_energy_multiplier = 3.0
	for bx: float in [-3.4, 0.35]:
		var braz: MeshInstance3D = MeshInstance3D.new()
		var bcm: CylinderMesh = CylinderMesh.new()
		bcm.top_radius = 0.42
		bcm.bottom_radius = 0.28
		bcm.height = 1.35
		braz.mesh = bcm
		braz.position = Vector3(bx, 0.68, -1.6)
		braz.material_override = col_mat
		stage.add_child(braz)

		var flm: MeshInstance3D = MeshInstance3D.new()
		var flcm: CylinderMesh = CylinderMesh.new()
		flcm.top_radius = 0.05
		flcm.bottom_radius = 0.32
		flcm.height = 0.72
		flm.mesh = flcm
		flm.position = Vector3(bx, 1.65, -1.6)
		flm.material_override = fire_mat
		stage.add_child(flm)

		var tl: OmniLight3D = OmniLight3D.new()
		tl.position = Vector3(bx, 2.2, -1.1)
		tl.light_color = Color("#FB923C")
		tl.light_energy = 1.9
		tl.omni_range = 6.5
		stage.add_child(tl)

	var ped: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = 1.35
	cm.bottom_radius = 1.55
	cm.height = 0.55
	ped.mesh = cm
	ped.position = Vector3(-1.55, 0.275, 0.0)
	var pmat: StandardMaterial3D = StandardMaterial3D.new()
	pmat.albedo_color = Color("#3A334A")
	pmat.roughness = 0.45
	ped.material_override = pmat
	stage.add_child(ped)

	var lava_rim: MeshInstance3D = MeshInstance3D.new()
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = 1.18
	tm.outer_radius = 1.35
	lava_rim.mesh = tm
	lava_rim.scale = Vector3(1.0, 0.3, 1.0)
	lava_rim.position = Vector3(-1.55, 0.56, 0.0)
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.albedo_color = Color("#FACC15")
	rmat.emission_enabled = true
	rmat.emission = Color("#F59E0B")
	rmat.emission_energy_multiplier = 2.0
	lava_rim.material_override = rmat
	stage.add_child(lava_rim)

	# Twin Warm Golden Spotlight Beams framing the 3D MVP Hero with soft vertex-alpha falloff
	var beam_mat: StandardMaterial3D = StandardMaterial3D.new()
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_mat.vertex_color_use_as_albedo = true
	beam_mat.albedo_color = Color.WHITE
	var beam_mesh: ArrayMesh = _build_soft_beam_mesh(0.26, 2.75, 7.6, Color(1.0, 0.88, 0.42, 0.20))

	for sx_off: float in [-1.45, 1.45]:
		var spot: SpotLight3D = SpotLight3D.new()
		spot.position = Vector3(-1.55 + sx_off, 5.4, 2.2)
		spot.light_color = Color("#FEF08A") if sx_off < 0.0 else Color("#FDE047")
		spot.light_energy = 4.6
		spot.spot_range = 12.5
		spot.spot_angle = 36.0
		stage.add_child(spot)
		spot.look_at(Vector3(-1.55, 1.05, 0.0), Vector3.UP)

		var beam: MeshInstance3D = MeshInstance3D.new()
		beam.mesh = beam_mesh
		beam.material_override = beam_mat
		beam.position = Vector3(-1.55 + sx_off * 0.62, 3.85, 0.18)
		beam.rotation_degrees = Vector3(-4.0, 12.0, 13.0 if sx_off < 0.0 else -13.0)
		stage.add_child(beam)

	var mvp_id: String = str(_data.get("mvpHero", "solan"))
	var h_star: int = int(_data.get("highestStar", 2))
	_mvp_model = HeroModel.new()
	_mvp_model.position = Vector3(-1.55, 0.55, 0.0)
	stage.add_child(_mvp_model)
	_mvp_model.setup(mvp_id, 0, h_star)
	if _mvp_model.has_node("FacingPivot"):
		(_mvp_model.get_node("FacingPivot") as Node3D).rotation.y = 0.0

	var is_interactive: bool = (QA == null or not QA.active) and DisplayServer.get_name() != "headless"
	if is_interactive:
		_mvp_model.play_state("cast")
		var idle_tw: Tween = create_tween()
		idle_tw.tween_interval(0.85)
		idle_tw.tween_callback(func() -> void:
			if is_instance_valid(_mvp_model):
				_mvp_model.play_state("idle")
		)
	else:
		_mvp_model.play_state("idle")

	if int(_data.get("winner", 1)) == 0:
		var confetti: CPUParticles3D = CPUParticles3D.new()
		confetti.position = Vector3(-1.55, 4.2, 0.0)
		confetti.amount = 40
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
	var is_qa: bool = (QA != null and QA.active) or DisplayServer.get_name() == "headless"
	root_ui.theme = ThemeFactory.build()
	root_ui.add_child(CcSidePillars.new(0, 1, 58.0))

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 72)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 72)
	margin.add_theme_constant_override("margin_bottom", 12)
	root_ui.add_child(margin)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.add_theme_constant_override("separation", 14)
	margin.add_child(hb)

	# Left frames the 3D MVP Hero + MVP Caption Plaque
	var left_vb: VBoxContainer = VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.size_flags_stretch_ratio = 0.40
	left_vb.alignment = BoxContainer.ALIGNMENT_END
	left_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(left_vb)

	var mvp_id: String = str(_data.get("mvpHero", "solan"))
	var mvp_name: String = str(GameData.get_hero(mvp_id).get("name", mvp_id))
	var mvp_dmg: int = int(round(float(_data.get("mvpDamage", 0.0))))
	var h_star: int = clampi(int(_data.get("highestStar", 1)), 1, 3)
	var stars_txt: String = "★".repeat(h_star)

	var mvp_plaque: PanelContainer = PanelContainer.new()
	mvp_plaque.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mvp_plaque.add_theme_stylebox_override("panel", ThemeFactory.violet_modal_style())
	left_vb.add_child(mvp_plaque)
	var mvp_lbl: Label = Label.new()
	mvp_lbl.text = "MVP: %s %s\n%d Sát thương" % [mvp_name, stars_txt, mvp_dmg if is_qa else 0]
	mvp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mvp_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
	mvp_plaque.add_child(mvp_lbl)

	# Right Column: Heraldic Shield + Rank/LP Bar + Stats Card + Emerald OK & Rematch Buttons
	var right_vb: VBoxContainer = VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_stretch_ratio = 0.60
	right_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	right_vb.add_theme_constant_override("separation", 4)
	hb.add_child(right_vb)

	var is_win: bool = int(_data.get("winner", 1)) == 0
	var lp_info: Dictionary = _compute_lp_info(is_win)
	var old_lp: int = int(lp_info["oldLp"])
	var new_lp: int = int(lp_info["newLp"])
	var lp_delta: int = int(lp_info["delta"])
	var xp_gain: int = int(_data.get("xpGain", 120 if is_win else 40))
	var delta_txt: String = ("+%d" % lp_delta) if lp_delta >= 0 else str(lp_delta)

	var shield_wrap: MarginContainer = MarginContainer.new()
	shield_wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	shield_wrap.add_theme_constant_override("margin_bottom", 14)
	right_vb.add_child(shield_wrap)

	var shield: CcHeraldicShield = CcHeraldicShield.new(is_win, delta_txt)
	shield.custom_minimum_size = Vector2(400.0, 226.0)
	shield.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	shield_wrap.add_child(shield)
	shield.pivot_offset = Vector2(200.0, 113.0)
	if not is_qa:
		shield.scale = Vector2(1.28, 1.28)
		shield.create_tween().tween_property(shield, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Rank & Trophy/LP Tier Progress Panel
	var old_tier_idx: int = _tier_index_for_lp(old_lp)
	var new_tier_idx: int = _tier_index_for_lp(new_lp)
	var final_tier: Dictionary = RANK_TIERS[new_tier_idx]
	var tier_col: Color = Color(str(final_tier["color"]))

	var rank_panel: PanelContainer = PanelContainer.new()
	rank_panel.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#1F1833"), tier_col, Color("#0E0A18"), 2, 10, 12, 6))
	right_vb.add_child(rank_panel)

	var rank_vb: VBoxContainer = VBoxContainer.new()
	rank_vb.add_theme_constant_override("separation", 4)
	rank_panel.add_child(rank_vb)

	var rank_top: HBoxContainer = HBoxContainer.new()
	rank_top.add_theme_constant_override("separation", 8)
	rank_vb.add_child(rank_top)
	rank_top.add_child(CcDraw.make_trophy_control(Vector2(22.0, 22.0)))

	var tier_pill: PanelContainer = PanelContainer.new()
	var init_tier: Dictionary = RANK_TIERS[new_tier_idx if is_qa else old_tier_idx]
	tier_pill.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#120D22"), Color(str(init_tier["color"]))))
	rank_top.add_child(tier_pill)
	var tier_lbl: Label = Label.new()
	tier_lbl.text = str(init_tier["name"])
	tier_lbl.add_theme_font_size_override("font_size", 13)
	tier_lbl.add_theme_color_override("font_color", Color(str(init_tier["color"])).lightened(0.25))
	tier_pill.add_child(tier_lbl)

	var lp_lbl: Label = Label.new()
	lp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lp_lbl.add_theme_font_size_override("font_size", 15)
	lp_lbl.add_theme_color_override("font_color", Color("#4ADE80") if lp_delta >= 0 else Color("#FCA5A5"))
	lp_lbl.text = "%d LP (%s)" % [new_lp if is_qa else old_lp, delta_txt]
	rank_top.add_child(lp_lbl)

	var xp_lbl: Label = Label.new()
	xp_lbl.add_theme_font_size_override("font_size", 13)
	xp_lbl.add_theme_color_override("font_color", Color("#BAE6FD"))
	xp_lbl.text = "+%d XP" % (xp_gain if is_qa else 0)
	rank_top.add_child(xp_lbl)

	var rank_bot: HBoxContainer = HBoxContainer.new()
	rank_bot.add_theme_constant_override("separation", 8)
	rank_vb.add_child(rank_bot)

	var lp_bar: ProgressBar = ProgressBar.new()
	lp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lp_bar.custom_minimum_size = Vector2(0.0, 12.0)
	lp_bar.show_percentage = false
	lp_bar.add_theme_stylebox_override("background", ThemeFactory.pill(Color("#0E0A1A"), Color("#334155")))
	lp_bar.add_theme_stylebox_override("fill", ThemeFactory.pill(tier_col, tier_col.lightened(0.32)))
	_apply_tier_bar(lp_bar, new_lp if is_qa else old_lp)
	rank_bot.add_child(lp_bar)

	var next_lbl: Label = Label.new()
	next_lbl.add_theme_font_size_override("font_size", 11)
	next_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
	next_lbl.text = _next_tier_text(new_tier_idx)
	rank_bot.add_child(next_lbl)

	# Compact Royal Violet Battle Summary Box
	var stats_box: PanelContainer = PanelContainer.new()
	stats_box.add_theme_stylebox_override("panel", ThemeFactory.violet_modal_style())
	right_vb.add_child(stats_box)

	var svb: VBoxContainer = VBoxContainer.new()
	svb.add_theme_constant_override("separation", 5)
	stats_box.add_child(svb)

	var stats_arr: Array = _data.get("stats", [{}, {}]) as Array
	var st0: Dictionary = stats_arr[0] as Dictionary if stats_arr.size() > 0 else {}
	var st1: Dictionary = stats_arr[1] as Dictionary if stats_arr.size() > 1 else {}
	var ally_dmg: int = int(round(float(st0.get("damage", 0.0))))
	var enemy_dmg: int = int(round(float(st1.get("damage", 0.0))))

	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 2)
	svb.add_child(grid)

	_add_cell(grid, "CHỈ SỐ TRẬN", Color("#CBD5E1"), HORIZONTAL_ALIGNMENT_LEFT)
	_add_cell(grid, "ĐỘI TA", Color("#7DD3FC"), HORIZONTAL_ALIGNMENT_CENTER)
	_add_cell(grid, "ĐỐI THỦ", Color("#FCA5A5"), HORIZONTAL_ALIGNMENT_CENTER)

	_add_cell(grid, "Tổng sát thương", Color("#F8FAFC"), HORIZONTAL_ALIGNMENT_LEFT)
	var ally_dmg_lbl: Label = _add_cell(grid, str(ally_dmg if is_qa else 0), Color("#FFFFFF"), HORIZONTAL_ALIGNMENT_CENTER)
	var enemy_dmg_lbl: Label = _add_cell(grid, str(enemy_dmg if is_qa else 0), Color("#E2E8F0"), HORIZONTAL_ALIGNMENT_CENTER)

	var extra_rows: Array[Array] = [
		["Hạ gục / Phá trụ", "%d / %d" % [int(st0.get("kills", 0)), int(st0.get("towers", 0))], "%d / %d" % [int(st1.get("kills", 0)), int(st1.get("towers", 0))]],
		["Hồi máu / Kỹ năng", "%d / %d" % [int(round(float(st0.get("healed", 0.0)))), int(st0.get("skills", 0))], "%d / %d" % [int(round(float(st1.get("healed", 0.0)))), int(st1.get("skills", 0))]],
	]
	for r: Array in extra_rows:
		_add_cell(grid, str(r[0]), Color("#F8FAFC"), HORIZONTAL_ALIGNMENT_LEFT)
		_add_cell(grid, str(r[1]), Color("#FFFFFF"), HORIZONTAL_ALIGNMENT_CENTER)
		_add_cell(grid, str(r[2]), Color("#E2E8F0"), HORIZONTAL_ALIGNMENT_CENTER)

	# TFT-Style Per-Hero Top Damage Contribution Bars
	var hb_arr: Array = _data.get("heroBreakdown", []) as Array
	var bar_anims: Array[Dictionary] = []
	if not hb_arr.is_empty():
		var sep: ColorRect = ColorRect.new()
		sep.custom_minimum_size = Vector2(0.0, 1.5)
		sep.color = Color(0.92, 0.76, 0.40, 0.35)
		svb.add_child(sep)

		var top_d: float = maxf(1.0, float((hb_arr[0] as Dictionary).get("damage", 1)))
		var hero_bars_vb: VBoxContainer = VBoxContainer.new()
		hero_bars_vb.add_theme_constant_override("separation", 4)
		svb.add_child(hero_bars_vb)

		for hi: int in range(mini(3, hb_arr.size())):
			var hr: Dictionary = hb_arr[hi] as Dictionary
			var h_id: String = str(hr.get("heroId", "solan"))
			var h_dmg: int = int(hr.get("damage", 0))
			var h_st: int = clampi(int(hr.get("star", 1)), 1, 3)
			var h_cfg: Dictionary = GameData.get_hero(h_id) if GameData != null else {}
			var h_nm: String = str(h_cfg.get("name", h_id))
			var r_id: String = str(h_cfg.get("role", "vanguard"))
			var r_col: Color = CcIcons.role_color(r_id)

			var row_hb: HBoxContainer = HBoxContainer.new()
			row_hb.add_theme_constant_override("separation", 6)
			if not is_qa:
				row_hb.modulate.a = 0.0
			hero_bars_vb.add_child(row_hb)

			row_hb.add_child(CcIcons.make_control("role", r_id, Vector2(18.0, 18.0), true))

			var nm_l: Label = Label.new()
			nm_l.text = "%s %s" % [h_nm, "★".repeat(h_st)]
			nm_l.custom_minimum_size = Vector2(106.0, 0.0)
			nm_l.add_theme_font_size_override("font_size", 12)
			nm_l.add_theme_color_override("font_color", Color("#FEF08A") if hi == 0 else Color("#F8FAFC"))
			row_hb.add_child(nm_l)

			var d_bar: ProgressBar = ProgressBar.new()
			d_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			d_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			d_bar.custom_minimum_size = Vector2(0.0, 10.0)
			d_bar.max_value = top_d
			d_bar.value = float(h_dmg) if is_qa else 0.0
			d_bar.show_percentage = false
			d_bar.add_theme_stylebox_override("background", ThemeFactory.pill(Color("#140F24"), Color("#334155")))
			d_bar.add_theme_stylebox_override("fill", ThemeFactory.pill(r_col, r_col.lightened(0.32)))
			row_hb.add_child(d_bar)

			var dmg_l: Label = Label.new()
			dmg_l.text = str(h_dmg if is_qa else 0)
			dmg_l.custom_minimum_size = Vector2(46.0, 0.0)
			dmg_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			dmg_l.add_theme_font_size_override("font_size", 12)
			dmg_l.add_theme_color_override("font_color", Color("#FDE047") if hi == 0 else Color("#E2E8F0"))
			row_hb.add_child(dmg_l)

			bar_anims.append({ "row": row_hb, "bar": d_bar, "lbl": dmg_l, "dmg": h_dmg, "idx": hi })

	var syn_hb: HBoxContainer = HBoxContainer.new()
	syn_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	syn_hb.add_theme_constant_override("separation", 8)
	svb.add_child(syn_hb)
	for t_var: Variant in (_data.get("tiers", []) as Array):
		var td: Dictionary = t_var as Dictionary
		var tid: String = str(td.get("id", ""))
		var is_org: bool = GameData.traits_origins.has(tid)
		var meta: Dictionary = (GameData.traits_origins.get(tid, {}) if is_org else GameData.traits_roles.get(tid, {})) as Dictionary
		var col: Color = Color(str(meta.get("color", "#FACC15")))
		var pill: PanelContainer = PanelContainer.new()
		pill.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#1E1B2EE8"), col))
		syn_hb.add_child(pill)
		var l: Label = Label.new()
		l.text = "%s (%d/%d)" % [str(meta.get("name", tid)), int(td.get("count", 0)), int(td.get("required", 2))]
		l.add_theme_font_size_override("font_size", 12)
		l.add_theme_color_override("font_color", col)
		pill.add_child(l)

	# Bottom CTA Row
	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	right_vb.add_child(btn_row)

	var lobby_btn: CcBevelButton = CcBevelButton.new("OK · VỀ SẢNH", "green", 16.0)
	lobby_btn.set_sparkle(true)
	lobby_btn.custom_minimum_size = Vector2(220.0, 60.0)
	lobby_btn.add_theme_font_size_override("font_size", 23)
	lobby_btn.pressed.connect(func() -> void: Router.go("lobby"))
	btn_row.add_child(lobby_btn)

	var rematch_btn: CcBevelButton = CcBevelButton.new("ĐẤU LẠI", "purple", 16.0)
	rematch_btn.custom_minimum_size = Vector2(200.0, 60.0)
	rematch_btn.add_theme_font_size_override("font_size", 21)
	rematch_btn.pressed.connect(func() -> void:
		if Session != null:
			Session.match_seed = (Session.match_seed + 1) & 0x7FFFFFFF
			Session.active_battle = null
		Router.go("mulligan")
	)
	btn_row.add_child(rematch_btn)

	if not is_qa:
		_animate_result(
			old_lp, new_lp, delta_txt, xp_gain,
			mvp_name, stars_txt, mvp_dmg, mvp_lbl,
			ally_dmg, ally_dmg_lbl, enemy_dmg, enemy_dmg_lbl,
			lp_lbl, xp_lbl, lp_bar, tier_pill, tier_lbl,
			old_tier_idx, new_tier_idx, rank_panel, tier_col, bar_anims,
		)


func _animate_result(
	old_lp: int, new_lp: int, delta_txt: String, xp_gain: int,
	mvp_name: String, stars_txt: String, mvp_dmg: int, mvp_lbl: Label,
	ally_dmg: int, ally_dmg_lbl: Label, enemy_dmg: int, enemy_dmg_lbl: Label,
	lp_lbl: Label, xp_lbl: Label, lp_bar: ProgressBar, tier_pill: PanelContainer, tier_lbl: Label,
	old_tier_idx: int, new_tier_idx: int, rank_panel: PanelContainer, tier_col: Color,
	bar_anims: Array[Dictionary],
) -> void:
	var last_tick_step: Array[int] = [-1]
	var cur_tier_shown: Array[int] = [old_tier_idx]
	var tw: Tween = create_tween()
	tw.tween_method(func(u: float) -> void:
		var step_idx: int = int(floor(u * 8.0))
		if step_idx > last_tick_step[0] and u < 0.99:
			last_tick_step[0] = step_idx
			if AudioBus != null:
				AudioBus.play_archetype_sfx("count_tick", 0.04, -10.0)

		var cur_lp: int = int(round(lerpf(float(old_lp), float(new_lp), u)))
		var cur_xp: int = int(round(lerpf(0.0, float(xp_gain), u)))
		var cur_mvp: int = int(round(lerpf(0.0, float(mvp_dmg), u)))
		var cur_a: int = int(round(lerpf(0.0, float(ally_dmg), u)))
		var cur_e: int = int(round(lerpf(0.0, float(enemy_dmg), u)))

		lp_lbl.text = "%d LP (%s)" % [cur_lp, delta_txt]
		xp_lbl.text = "+%d XP" % cur_xp
		mvp_lbl.text = "MVP: %s %s\n%d Sát thương" % [mvp_name, stars_txt, cur_mvp]
		ally_dmg_lbl.text = str(cur_a)
		enemy_dmg_lbl.text = str(cur_e)
		_apply_tier_bar(lp_bar, cur_lp)

		var t_idx: int = _tier_index_for_lp(cur_lp)
		if t_idx != cur_tier_shown[0]:
			cur_tier_shown[0] = t_idx
			var td: Dictionary = RANK_TIERS[t_idx]
			var tc: Color = Color(str(td["color"]))
			tier_lbl.text = str(td["name"])
			tier_lbl.add_theme_color_override("font_color", tc.lightened(0.25))
			tier_pill.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#120D22"), tc))
	, 0.0, 1.0, 0.62).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if new_tier_idx > old_tier_idx:
		tw.tween_callback(func() -> void:
			if AudioBus != null:
				AudioBus.play_archetype_sfx("rank_up", 0.03, -2.5)
			if is_instance_valid(rank_panel) and is_instance_valid(root_ui):
				UiFx.spawn_shockwave_sparks(root_ui, rank_panel.get_global_rect().get_center(), tier_col, 22)
		)

	for item: Dictionary in bar_anims:
		var row_hb: HBoxContainer = item["row"] as HBoxContainer
		var d_bar: ProgressBar = item["bar"] as ProgressBar
		var dmg_l: Label = item["lbl"] as Label
		var target_dmg: int = int(item["dmg"])
		var idx: int = int(item["idx"])
		var rtw: Tween = row_hb.create_tween()
		rtw.tween_interval(0.10 + float(idx) * 0.09)
		rtw.tween_property(row_hb, "modulate:a", 1.0, 0.16)
		rtw.parallel().tween_method(func(v: float) -> void:
			d_bar.value = float(target_dmg) * v
			dmg_l.text = str(int(round(float(target_dmg) * v)))
		, 0.0, 1.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _compute_lp_info(is_win: bool) -> Dictionary:
	var delta: int = int(_data.get("lpDelta", 28 if is_win else -16))
	var old_lp: int = -1
	var new_lp: int = -1

	if _data.has("oldLp") and _data.has("newLp"):
		old_lp = maxi(0, int(_data["oldLp"]))
		new_lp = maxi(0, int(_data["newLp"]))
		delta = new_lp - old_lp
	elif _data.has("rankPoints"):
		new_lp = maxi(0, int(_data["rankPoints"]))
		old_lp = maxi(0, new_lp - delta)
	elif Session != null and Session.save_data.has("oldLp") and Session.save_data.has("newLp"):
		old_lp = maxi(0, int(Session.save_data["oldLp"]))
		new_lp = maxi(0, int(Session.save_data["newLp"]))
		delta = new_lp - old_lp
	elif Session != null and Session.save_data.has("rankPoints"):
		new_lp = maxi(0, int(Session.save_data["rankPoints"]))
		old_lp = maxi(0, new_lp - delta)
	else:
		var wins: int = int(Session.save_data.get("wins", 0)) if Session != null else 0
		var losses: int = int(Session.save_data.get("losses", 0)) if Session != null else 0
		var base_lp: int = maxi(0, 1212 + wins * 28 - losses * 16)
		if Session != null and not Session.last_result.is_empty():
			new_lp = base_lp
			old_lp = maxi(0, new_lp - delta)
		else:
			old_lp = base_lp
			new_lp = maxi(0, old_lp + delta)

	return { "oldLp": old_lp, "newLp": new_lp, "delta": delta }


static func _tier_index_for_lp(lp: int) -> int:
	for i: int in range(RANK_TIERS.size() - 1, -1, -1):
		if lp >= int(RANK_TIERS[i]["min"]):
			return i
	return 0


static func _apply_tier_bar(bar: ProgressBar, lp: int) -> void:
	var idx: int = _tier_index_for_lp(lp)
	var td: Dictionary = RANK_TIERS[idx]
	var lo: float = float(td["min"])
	var hi: float = float(td["max"])
	bar.min_value = 0.0
	bar.max_value = maxf(1.0, hi - lo)
	bar.value = clampf(float(lp) - lo, 0.0, bar.max_value)


static func _next_tier_text(tier_idx: int) -> String:
	if tier_idx >= RANK_TIERS.size() - 1:
		return "ĐỈNH CAO"
	var nxt: Dictionary = RANK_TIERS[tier_idx + 1]
	return "→ %s (%d)" % [str(nxt["name"]), int(nxt["min"])]


static func _build_soft_beam_mesh(w_top: float, w_bot: float, height: float, peak_col: Color) -> ArrayMesh:
	var cols: int = 12
	var rows: int = 8
	var verts: PackedVector3Array = PackedVector3Array()
	var colors: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()

	for r: int in range(rows + 1):
		var v: float = float(r) / float(rows)
		var y: float = (0.5 - v) * height
		var w_row: float = lerpf(w_top, w_bot, v)
		var v_fade: float = pow(1.0 - v, 1.35) * smoothstep(0.0, 0.10, v)
		for c: int in range(cols + 1):
			var u: float = float(c) / float(cols)
			var x: float = (u - 0.5) * w_row
			var h_bell: float = sin(PI * u)
			var a: float = peak_col.a * (h_bell * h_bell) * v_fade
			verts.append(Vector3(x, y, 0.0))
			colors.append(Color(peak_col.r, peak_col.g, peak_col.b, a))

	var stride: int = cols + 1
	for r: int in range(rows):
		for c: int in range(cols):
			var i0: int = r * stride + c
			var i1: int = i0 + 1
			var i2: int = i0 + stride
			var i3: int = i2 + 1
			indices.append(i0)
			indices.append(i1)
			indices.append(i2)
			indices.append(i1)
			indices.append(i3)
			indices.append(i2)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _add_cell(grid: GridContainer, txt: String, col: Color, align: HorizontalAlignment) -> Label:
	var l: Label = Label.new()
	l.text = txt
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", col)
	grid.add_child(l)
	return l
