extends Node3D
## 100% UI-baseline (Castle Crush) 3-Column Mobile Fantasy Lobby + 3D Hero Crest Pedestal,
## Stone Chest Rack, Store/Chest/Clan/News Overlays, and Golden Trapezoid Dock.

const STONE_DIFF := "res://assets/textures/arena/arena-stone-diffuse.webp"
const STONE_NORM := "res://assets/textures/arena/arena-stone-normal.webp"
const STONE_ROUGH := "res://assets/textures/arena/arena-stone-roughness.webp"

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var sun: DirectionalLight3D = $Sun
@onready var cam: Camera3D = $Camera3D
@onready var stage: Node3D = $Stage
@onready var root_ui: Control = $UILayer/RootUI

var btn_draft: Button
var btn_quick: Button
var btn_deck: Button
var btn_settings: Button

var _header: CcHeaderBar
var _rank_lbl: Label
var _vic_chest_btn: CcBevelButton
var _modal_layer: Control
var _torch_lights: Array[OmniLight3D] = []
var _time_acc: float = 0.0


func _ready() -> void:
	_setup_env()
	_build_3d_stage()
	_build_ui()
	_refresh_data()
	if AudioBus != null:
		AudioBus.play_bgm("lobby")
	if Session != null:
		if not Session.deck_changed.is_connected(_refresh_data):
			Session.deck_changed.connect(_refresh_data)
		if not Session.settings_changed.is_connected(_refresh_data):
			Session.settings_changed.connect(_refresh_data)
		if not Session.stats_changed.is_connected(_refresh_data):
			Session.stats_changed.connect(_refresh_data)

	if QA != null and QA.active:
		if QA.scenario == "settings":
			call_deferred("_open_settings")
		elif QA.scenario == "chest":
			call_deferred("_open_chest_reward")
		elif QA.scenario == "store":
			call_deferred("_open_store_modal")
		elif QA.scenario == "clan":
			call_deferred("_open_clan_drawer")
		elif QA.scenario == "event":
			call_deferred("_open_event_drawer")


func _process(delta: float) -> void:
	_time_acc += delta
	if cam != null:
		var sway_x: float = sin(_time_acc * TAU / 10.0) * 0.28
		cam.look_at_from_position(Vector3(sway_x, 2.95, 7.8), Vector3(0.0, 1.15, 0.0), Vector3.UP)
	for i: int in range(_torch_lights.size()):
		var tl: OmniLight3D = _torch_lights[i]
		if is_instance_valid(tl):
			tl.light_energy = 1.85 + sin(_time_acc * 9.5 + float(i) * 2.1) * 0.28 + sin(_time_acc * 17.0) * 0.10
	if btn_quick != null and not btn_quick.button_pressed:
		var pulse: float = 1.0 + sin(_time_acc * 3.4) * 0.022
		btn_quick.scale = Vector2(pulse, pulse)


func _setup_env() -> void:
	if world_env != null and world_env.environment != null:
		var env: Environment = world_env.environment
		# Moody dark gothic castle midnight backdrop matching UI-baseline Lobby!
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color("#120E1D")
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color("#8B7EC8")
		env.ambient_light_energy = 0.85
		env.tonemap_mode = Environment.TONE_MAPPER_AGX
	if sun != null:
		sun.light_color = Color("#FFE8C2")
		sun.light_energy = 1.45
	if cam != null:
		cam.look_at_from_position(Vector3(0.0, 2.95, 7.8), Vector3(0.0, 1.15, 0.0), Vector3.UP)


func _build_3d_stage() -> void:
	for ch: Node in stage.get_children():
		ch.queue_free()
	_torch_lights.clear()

	# Dark volcanic stone floor
	var floor_mi: MeshInstance3D = MeshInstance3D.new()
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(28.0, 20.0)
	floor_mi.mesh = pm
	var fmat: StandardMaterial3D = StandardMaterial3D.new()
	if ResourceLoader.exists(STONE_DIFF):
		fmat.albedo_texture = load(STONE_DIFF) as Texture2D
	if ResourceLoader.exists(STONE_ROUGH):
		fmat.roughness_texture = load(STONE_ROUGH) as Texture2D
	if ResourceLoader.exists(STONE_NORM):
		fmat.normal_enabled = true
		fmat.normal_texture = load(STONE_NORM) as Texture2D
	fmat.albedo_color = Color("#3D354B")
	fmat.uv1_scale = Vector3(6.0, 4.0, 1.0)
	floor_mi.material_override = fmat
	stage.add_child(floor_mi)

	# Gothic castle silhouette towers, central archway & flaming iron braziers in background
	var sil_mat: StandardMaterial3D = StandardMaterial3D.new()
	sil_mat.albedo_color = Color("#241C38")
	sil_mat.roughness = 0.88
	for tx: float in [-4.8, -2.1, 2.1, 4.8]:
		var tw_mi: MeshInstance3D = MeshInstance3D.new()
		var cyl: CylinderMesh = CylinderMesh.new()
		var r: float = 0.95 if absf(tx) < 2.6 else 1.32
		cyl.top_radius = r
		cyl.bottom_radius = r * 1.14
		cyl.height = 6.8 if absf(tx) < 2.6 else 5.5
		tw_mi.mesh = cyl
		tw_mi.position = Vector3(tx, cyl.height * 0.5 - 0.5, -5.8)
		tw_mi.material_override = sil_mat
		stage.add_child(tw_mi)

	# Gothic castle gate lintel + glowing sapphire rune crest behind pedestal
	var arch_lintel: MeshInstance3D = MeshInstance3D.new()
	var abm: BoxMesh = BoxMesh.new()
	abm.size = Vector3(5.2, 0.9, 0.9)
	arch_lintel.mesh = abm
	arch_lintel.position = Vector3(0.0, 4.2, -5.6)
	arch_lintel.material_override = sil_mat
	stage.add_child(arch_lintel)

	var crest_shield: MeshInstance3D = MeshInstance3D.new()
	var cpm: PrismMesh = PrismMesh.new()
	cpm.size = Vector3(2.8, 2.5, 0.35)
	crest_shield.mesh = cpm
	crest_shield.rotation_degrees = Vector3(0.0, 0.0, 180.0)
	crest_shield.position = Vector3(0.0, 2.35, -1.85)
	var cmat: StandardMaterial3D = StandardMaterial3D.new()
	cmat.albedo_color = Color("#3B2F54")
	cmat.metallic = 0.55
	cmat.roughness = 0.42
	crest_shield.material_override = cmat
	stage.add_child(crest_shield)

	var crest_gem: MeshInstance3D = MeshInstance3D.new()
	var gsm: SphereMesh = SphereMesh.new()
	gsm.radius = 0.28
	gsm.height = 0.56
	crest_gem.mesh = gsm
	crest_gem.scale = Vector3(0.75, 1.05, 0.35)
	crest_gem.position = Vector3(0.0, 2.52, -1.65)
	var gmat: StandardMaterial3D = StandardMaterial3D.new()
	gmat.albedo_color = Color("#1D4ED8")
	gmat.emission_enabled = true
	gmat.emission = Color("#2563EB")
	gmat.emission_energy_multiplier = 1.15
	crest_gem.material_override = gmat
	stage.add_child(crest_gem)

	# Flanking Flaming Castle Braziers casting warm firelight onto stone & heroes
	var flame_mat: StandardMaterial3D = StandardMaterial3D.new()
	flame_mat.albedo_color = Color("#FACC15")
	flame_mat.emission_enabled = true
	flame_mat.emission = Color("#F97316")
	flame_mat.emission_energy_multiplier = 3.2
	for bx: float in [-3.15, 3.15]:
		var stand: MeshInstance3D = MeshInstance3D.new()
		var scm: CylinderMesh = CylinderMesh.new()
		scm.top_radius = 0.46
		scm.bottom_radius = 0.32
		scm.height = 1.45
		stand.mesh = scm
		stand.position = Vector3(bx, 0.72, -1.5)
		stand.material_override = sil_mat
		stage.add_child(stand)

		var flame: MeshInstance3D = MeshInstance3D.new()
		var fcm: CylinderMesh = CylinderMesh.new()
		fcm.top_radius = 0.04
		fcm.bottom_radius = 0.34
		fcm.height = 0.78
		flame.mesh = fcm
		flame.position = Vector3(bx, 1.75, -1.5)
		flame.material_override = flame_mat
		stage.add_child(flame)

		var t_light: OmniLight3D = OmniLight3D.new()
		t_light.position = Vector3(bx, 2.2, -1.1)
		t_light.light_color = Color("#FB923C")
		t_light.light_energy = 1.85
		t_light.omni_range = 6.2
		stage.add_child(t_light)
		_torch_lights.append(t_light)

	# Floating castle embers rising gently around pedestal
	var embers: CPUParticles3D = CPUParticles3D.new()
	embers.position = Vector3(0.0, 0.4, 0.2)
	embers.amount = 26
	embers.lifetime = 3.2
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(3.2, 0.3, 2.0)
	embers.direction = Vector3(0.0, 1.0, 0.0)
	embers.spread = 22.0
	embers.initial_velocity_min = 0.55
	embers.initial_velocity_max = 1.15
	embers.gravity = Vector3(0.0, 0.15, 0.0)
	embers.color = Color("#FDBA74")
	var e_sph: SphereMesh = SphereMesh.new()
	e_sph.radius = 0.035
	e_sph.height = 0.07
	var e_mat: StandardMaterial3D = StandardMaterial3D.new()
	e_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	e_mat.vertex_color_use_as_albedo = true
	e_sph.material = e_mat
	embers.mesh = e_sph
	stage.add_child(embers)
	embers.emitting = true

	# Central Stone & Molten Lava League Crest Pedestal (inspired by Master I crest in UI-baseline!)
	var base_ped: MeshInstance3D = MeshInstance3D.new()
	var base_cm: CylinderMesh = CylinderMesh.new()
	base_cm.top_radius = 2.05
	base_cm.bottom_radius = 2.35
	base_cm.height = 0.58
	base_ped.mesh = base_cm
	base_ped.position = Vector3(0.0, 0.29, 0.2)
	var pmat: StandardMaterial3D = StandardMaterial3D.new()
	pmat.albedo_color = Color("#3F3A4A")
	pmat.roughness = 0.55
	base_ped.material_override = pmat
	stage.add_child(base_ped)

	var lava_rim: MeshInstance3D = MeshInstance3D.new()
	var ltm: TorusMesh = TorusMesh.new()
	ltm.inner_radius = 1.72
	ltm.outer_radius = 1.98
	lava_rim.mesh = ltm
	lava_rim.scale = Vector3(1.0, 0.32, 1.0)
	lava_rim.position = Vector3(0.0, 0.59, 0.2)
	var lmat: StandardMaterial3D = StandardMaterial3D.new()
	lmat.albedo_color = Color("#F97316")
	lmat.emission_enabled = true
	lmat.emission = Color("#FB923C")
	lmat.emission_energy_multiplier = 2.2
	lava_rim.material_override = lmat
	stage.add_child(lava_rim)

	var lava_light: OmniLight3D = OmniLight3D.new()
	lava_light.position = Vector3(0.0, 1.2, 1.4)
	lava_light.light_color = Color("#FDBA74")
	lava_light.light_energy = 2.4
	lava_light.omni_range = 6.5
	stage.add_child(lava_light)

	# 3 Deck Showcase Heroes standing in V-formation on the League Pedestal
	var hero_slots: Array[Vector3] = [
		Vector3(0.0, 0.58, 0.65),
		Vector3(-1.25, 0.58, -0.05),
		Vector3(1.25, 0.58, -0.05),
	]
	var unique_heroes: Array[String] = _unique_deck_heroes()
	for i: int in range(mini(hero_slots.size(), unique_heroes.size())):
		var hm: HeroModel = HeroModel.new()
		hm.position = hero_slots[i]
		stage.add_child(hm)
		hm.setup(unique_heroes[i], 0, 2 if i == 0 else 1)
		if hm.has_node("FacingPivot"):
			var yaw: float = 0.0 if i == 0 else (0.28 if i == 1 else -0.28)
			(hm.get_node("FacingPivot") as Node3D).rotation.y = yaw
		hm.play_state("idle")


func _unique_deck_heroes() -> Array[String]:
	var deck: Array[String] = Session.get_deck() if Session != null else GameData.default_arena_deck
	var out: Array[String] = []
	for cid: String in deck:
		if not DrawDeck.is_spell_id(cid) and not out.has(cid):
			out.append(cid)
	return out


func _build_ui() -> void:
	root_ui.theme = ThemeFactory.build()
	root_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# 1. Flanking Castle Stone Pillars & Royal Blue Banners
	var pillars: CcSidePillars = CcSidePillars.new(0, 0, 58.0)
	root_ui.add_child(pillars)

	# 2. Top Bronze-and-Gold Header Beam
	_header = CcHeaderBar.new(false, "Chiến Tướng")
	_header.left_pressed.connect(_open_settings)
	_header.gems_pressed.connect(_open_store_modal)
	_header.gold_pressed.connect(_open_store_modal)
	root_ui.add_child(_header)
	btn_settings = _header.left_btn

	# Main safe area between side pillars and below header
	var body: MarginContainer = MarginContainer.new()
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override("margin_left", 68)
	body.add_theme_constant_override("margin_right", 68)
	body.add_theme_constant_override("margin_top", 72)
	body.add_theme_constant_override("margin_bottom", 8)
	root_ui.add_child(body)

	var main_vb: VBoxContainer = VBoxContainer.new()
	main_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vb.add_theme_constant_override("separation", 6)
	body.add_child(main_vb)

	# 3-Column Hub Row (Left Chest Rack | Center Crest & BATTLE | Right Feature Plaques)
	var cols_hb: HBoxContainer = HBoxContainer.new()
	cols_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cols_hb.add_theme_constant_override("separation", 12)
	main_vb.add_child(cols_hb)

	# LEFT COLUMN: Beveled Stone 4-Slot Chest Rack
	var chest_rack: PanelContainer = PanelContainer.new()
	chest_rack.custom_minimum_size = Vector2(226.0, 0.0)
	chest_rack.add_theme_stylebox_override("panel", ThemeFactory.stone_rack_style())
	cols_hb.add_child(chest_rack)

	var chest_vb: VBoxContainer = VBoxContainer.new()
	chest_vb.add_theme_constant_override("separation", 8)
	chest_rack.add_child(chest_vb)

	for slot_idx: int in range(3):
		var locked_btn: CcBevelButton = CcBevelButton.new("      Đã Khóa\n      3h · Thành 9", "stone", 10.0)
		locked_btn.draw_chest_tier = "silver"
		locked_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		locked_btn.custom_minimum_size = Vector2(200.0, 88.0)
		locked_btn.add_theme_font_size_override("font_size", 15)
		locked_btn.pressed.connect(func() -> void: _open_chest_reward())
		chest_vb.add_child(locked_btn)

	var open_chest_btn: CcBevelButton = CcBevelButton.new("MỞ NGAY\n24 NGỌC · THÀNH 9", "green", 10.0)
	open_chest_btn.draw_chest_tier = "ready"
	open_chest_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	open_chest_btn.custom_minimum_size = Vector2(200.0, 98.0)
	open_chest_btn.add_theme_font_size_override("font_size", 15)
	open_chest_btn.pressed.connect(_open_chest_reward)
	chest_vb.add_child(open_chest_btn)

	# CENTER COLUMN: Showcase Window + League Rank Plaque + Giant Octagonal Purple BATTLE Button
	var center_vb: VBoxContainer = VBoxContainer.new()
	center_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_vb.alignment = BoxContainer.ALIGNMENT_END
	center_vb.add_theme_constant_override("separation", 10)
	cols_hb.add_child(center_vb)

	var stage_window: Control = Control.new()
	stage_window.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_vb.add_child(stage_window)

	# Stone League Rank Banner ("Cao Thủ I")
	var rank_plaque: PanelContainer = PanelContainer.new()
	rank_plaque.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rank_plaque.custom_minimum_size = Vector2(230.0, 38.0)
	rank_plaque.add_theme_stylebox_override("panel", ThemeFactory.card_style(Color("#94A3B8"), Color("#292536E8")))
	center_vb.add_child(rank_plaque)

	_rank_lbl = Label.new()
	_rank_lbl.text = "Cao Thủ I · Thường"
	_rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rank_lbl.add_theme_font_size_override("font_size", 17)
	_rank_lbl.add_theme_color_override("font_color", Color("#F8FAFC"))
	rank_plaque.add_child(_rank_lbl)

	# Giant Chamfered Octagonal Royal Purple "CHIẾN ĐẤU" Button!
	var battle_btn: CcBevelButton = CcBevelButton.new("CHIẾN ĐẤU", "purple", 22.0)
	battle_btn.rim_width = 4.2
	battle_btn.custom_minimum_size = Vector2(286.0, 96.0)
	battle_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	battle_btn.add_theme_font_size_override("font_size", 32)
	battle_btn.pressed.connect(_on_quick_pressed)
	center_vb.add_child(battle_btn)
	btn_quick = battle_btn

	# RIGHT COLUMN: 4 Stacked Illustrated Beveled Plaques matching UI-baseline Lobby 100%!
	var right_vb: VBoxContainer = VBoxContainer.new()
	right_vb.custom_minimum_size = Vector2(232.0, 0.0)
	right_vb.add_theme_constant_override("separation", 10)
	cols_hb.add_child(right_vb)

	_vic_chest_btn = CcBevelButton.new("RƯƠNG THẮNG\nMở tại: V 1/8", "stone", 12.0)
	_vic_chest_btn.draw_chest_tier = "wood"
	_vic_chest_btn.emblem_align = "right"
	_vic_chest_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_vic_chest_btn.custom_minimum_size = Vector2(226.0, 86.0)
	_vic_chest_btn.add_theme_font_size_override("font_size", 15)
	_vic_chest_btn.pressed.connect(_open_chest_reward)
	right_vb.add_child(_vic_chest_btn)

	var draft_plaque: CcBevelButton = CcBevelButton.new("ĐẤU DRAFT\nMỞ CẤM CHỌN", "amber", 12.0)
	draft_plaque.draw_emblem_kind = "twin_chests"
	draft_plaque.emblem_align = "right"
	draft_plaque.size_flags_vertical = Control.SIZE_EXPAND_FILL
	draft_plaque.custom_minimum_size = Vector2(226.0, 90.0)
	draft_plaque.add_theme_font_size_override("font_size", 16)
	draft_plaque.pressed.connect(_on_draft_pressed)
	right_vb.add_child(draft_plaque)
	btn_draft = draft_plaque

	var store_plaque: CcBevelButton = CcBevelButton.new("CỬA HÀNG", "magenta", 16.0)
	store_plaque.draw_emblem_kind = "treasure_pile"
	store_plaque.emblem_align = "top"
	store_plaque.set_badge("!", Color("#DC2626"))
	store_plaque.size_flags_vertical = Control.SIZE_EXPAND_FILL
	store_plaque.custom_minimum_size = Vector2(226.0, 94.0)
	store_plaque.add_theme_font_size_override("font_size", 17)
	store_plaque.pressed.connect(_open_store_modal)
	right_vb.add_child(store_plaque)

	var deck_plaque: CcBevelButton = CcBevelButton.new("BỘ BÀI & LÒ RÈN", "magenta", 16.0)
	deck_plaque.draw_emblem_kind = "deck_anvil"
	deck_plaque.emblem_align = "top"
	deck_plaque.set_badge("20", Color("#16A34A"))
	deck_plaque.size_flags_vertical = Control.SIZE_EXPAND_FILL
	deck_plaque.custom_minimum_size = Vector2(226.0, 96.0)
	deck_plaque.add_theme_font_size_override("font_size", 16)
	deck_plaque.pressed.connect(_on_deck_pressed)
	right_vb.add_child(deck_plaque)
	btn_deck = deck_plaque

	# Side Drawer Pull Tabs (`>` Clan left, `<` Event right)
	var clan_tab: CcBevelButton = CcBevelButton.new(">", "blue", 8.0)
	clan_tab.custom_minimum_size = Vector2(28.0, 88.0)
	clan_tab.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	clan_tab.offset_left = 58.0
	clan_tab.offset_right = 86.0
	clan_tab.offset_top = -44.0
	clan_tab.offset_bottom = 44.0
	clan_tab.pressed.connect(_open_clan_drawer)
	root_ui.add_child(clan_tab)

	var event_tab: CcBevelButton = CcBevelButton.new("<", "purple", 8.0)
	event_tab.set_badge("!", Color("#DC2626"))
	event_tab.custom_minimum_size = Vector2(28.0, 88.0)
	event_tab.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	event_tab.offset_left = -86.0
	event_tab.offset_right = -58.0
	event_tab.offset_top = -44.0
	event_tab.offset_bottom = 44.0
	event_tab.pressed.connect(_open_event_drawer)
	root_ui.add_child(event_tab)

	# BOTTOM DOCK: Raised Bronze-and-Gold Trapezoid Pedestal + 6 Illustrated 3D Emblem Buttons!
	var dock_center: HBoxContainer = HBoxContainer.new()
	dock_center.alignment = BoxContainer.ALIGNMENT_CENTER
	dock_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vb.add_child(dock_center)

	var dock_wrap: Control = Control.new()
	dock_wrap.custom_minimum_size = Vector2(496.0, 66.0)
	dock_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock_wrap.draw.connect(func() -> void:
		var ds: Vector2 = dock_wrap.size
		var trap: PackedVector2Array = PackedVector2Array([
			Vector2(22.0, 2.0),
			Vector2(ds.x - 22.0, 2.0),
			Vector2(ds.x + 10.0, ds.y + 8.0),
			Vector2(-10.0, ds.y + 8.0),
		])
		dock_wrap.draw_colored_polygon(CcDraw.shift_poly(trap, Vector2(0, 3)), Color(0, 0, 0, 0.65))
		CcDraw.draw_grad_poly(dock_wrap, trap, Color("#8C6A43"), Color("#3D2B1C"))
		dock_wrap.draw_polyline(CcDraw.close_polyline(trap), Color("#EAC165"), 2.4, true)
		# Royal purple magic base glow line (exact UI-baseline bottom border!)
		dock_wrap.draw_line(Vector2(-140.0, ds.y + 6.0), Vector2(ds.x + 140.0, ds.y + 6.0), Color("#7C3AED"), 3.5)
	)
	dock_center.add_child(dock_wrap)

	var dock_hb: HBoxContainer = HBoxContainer.new()
	dock_hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dock_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	dock_hb.add_theme_constant_override("separation", 8)
	dock_wrap.add_child(dock_hb)

	var dock_items: Array[Array] = [
		["dock_mail", "THƯ", Callable(self, "_open_news_modal")],
		["dock_target", "SỰ KIỆN", Callable(self, "_open_event_drawer")],
		["dock_clan", "BANG", Callable(self, "_open_clan_drawer")],
		["dock_scroll", "BÀI", Callable(self, "_on_deck_pressed")],
		["dock_shop", "SHOP", Callable(self, "_open_store_modal")],
		["dock_trophy", "CÀI ĐẶT", Callable(self, "_open_settings")],
	]
	for item: Array in dock_items:
		var db: CcBevelButton = CcBevelButton.new(str(item[1]), "amber", 8.0)
		db.draw_emblem_kind = str(item[0])
		db.emblem_align = "center"
		db.custom_minimum_size = Vector2(68.0, 56.0)
		db.add_theme_font_size_override("font_size", 11)
		db.pressed.connect(item[2] as Callable)
		dock_hb.add_child(db)

	_modal_layer = Control.new()
	_modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ui.add_child(_modal_layer)


func _refresh_data() -> void:
	if _header != null:
		_header.refresh_from_session()
	if Session == null:
		return
	var data: Dictionary = Session.save_data
	var wins: int = int(data.get("wins", 0))
	var diff_val: String = str((data.get("settings", {}) as Dictionary).get("difficulty", "normal"))
	var diff_vi: String = "Dễ" if diff_val == "story" else ("Khó" if diff_val == "hard" else "Thường")
	if _rank_lbl != null:
		_rank_lbl.text = "Cao Thủ I · AI %s" % diff_vi
	if _vic_chest_btn != null:
		_vic_chest_btn.text = "RƯƠNG THẮNG\nMở tại: V %d/8" % (wins % 8)


func _clear_modals() -> void:
	for ch: Node in _modal_layer.get_children():
		ch.queue_free()


func _make_modal_shell(title_txt: String, box_size: Vector2 = Vector2(760.0, 480.0)) -> VBoxContainer:
	_clear_modals()
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.07, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			_clear_modals()
	)
	_modal_layer.add_child(dim)

	var cc: CenterContainer = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_layer.add_child(cc)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = box_size
	panel.add_theme_stylebox_override("panel", ThemeFactory.violet_modal_style())
	cc.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var top_hb: HBoxContainer = HBoxContainer.new()
	vb.add_child(top_hb)
	var rib: CcRibbonHeader = CcRibbonHeader.new(title_txt, "gold")
	rib.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(rib)
	var xb: Button = Button.new()
	xb.text = "✕"
	xb.custom_minimum_size = Vector2(40.0, 40.0)
	xb.pressed.connect(_clear_modals)
	top_hb.add_child(xb)

	panel.pivot_offset = box_size * 0.5
	panel.scale = Vector2(0.86, 0.86)
	panel.create_tween().tween_property(panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return vb


func _open_chest_reward() -> void:
	# Cinematic Castle Crush Chest Reveal (`2aOboRH7DkinKEU0tGNJCUOvvOd4xarqmueX6xkG.jpg`)!
	_clear_modals()
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.11, 0.94)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			_clear_modals()
	)
	_modal_layer.add_child(dim)

	var stage_ctrl: Control = Control.new()
	stage_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_ctrl.offset_left = 68.0
	stage_ctrl.offset_right = -68.0
	stage_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_layer.add_child(stage_ctrl)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_ctrl.add_child(vb)

	var top_rib: CcRibbonHeader = CcRibbonHeader.new("MỞ RƯƠNG BÁU VẬT THÀNH ELYNDRA", "gold")
	top_rib.custom_minimum_size = Vector2(520.0, 44.0)
	top_rib.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(top_rib)

	# Upper Row: 3D Blue Shield Card Back (remaining cards) + Radiant Rarity-Halo Revealed Hero Card!
	var cards_row: HBoxContainer = HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.add_theme_constant_override("separation", 96)
	cards_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(cards_row)

	var back_ctrl: Control = Control.new()
	back_ctrl.custom_minimum_size = Vector2(148.0, 198.0)
	back_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back_ctrl.draw.connect(func() -> void:
		back_ctrl.draw_circle(back_ctrl.size * 0.5, 96.0, Color(0.18, 0.58, 0.98, 0.24))
		CcDraw.draw_card_back(back_ctrl, Rect2(Vector2(6, 6), back_ctrl.size - Vector2(12, 12)), false)
	)
	cards_row.add_child(back_ctrl)

	var heroes: Array[String] = _unique_deck_heroes()
	var reward_id: String = heroes[0] if not heroes.is_empty() else "solan"
	var h_data: Dictionary = GameData.get_hero(reward_id) if GameData != null else {}
	var r_tier: int = CardView.rarity_for_cost(int(h_data.get("cost", 3)))
	var halo_col: Color = CardView.border_for_rarity(r_tier)

	var rev_vb: VBoxContainer = VBoxContainer.new()
	rev_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	rev_vb.add_theme_constant_override("separation", 4)
	cards_row.add_child(rev_vb)

	var r_title: Label = Label.new()
	r_title.text = str(h_data.get("name", "Solan"))
	r_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_title.add_theme_font_size_override("font_size", 24)
	rev_vb.add_child(r_title)

	var r_sub: Label = Label.new()
	r_sub.text = CardView.rarity_name_vi(r_tier)
	r_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_sub.add_theme_font_size_override("font_size", 16)
	r_sub.add_theme_color_override("font_color", halo_col.lightened(0.22))
	rev_vb.add_child(r_sub)

	var card_halo: Control = Control.new()
	card_halo.custom_minimum_size = Vector2(166.0, 214.0)
	card_halo.draw.connect(func() -> void:
		card_halo.draw_circle(card_halo.size * 0.5, 108.0, Color(halo_col.r, halo_col.g, halo_col.b, 0.30))
	)
	rev_vb.add_child(card_halo)

	var cv: CardView = CardView.new()
	cv.position = Vector2(9.0, 7.0)
	card_halo.add_child(cv)
	cv.setup(reward_id, -1, false, Vector2(148.0, 198.0))
	cv.set_marker("count:2")

	# Lower Row: 3D Gold Coin Stack (+120) | Open Glowing Treasure Chest w/ Rays | Emerald NHẬN THƯỞNG CTA
	var bot_row: HBoxContainer = HBoxContainer.new()
	bot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_row.add_theme_constant_override("separation", 64)
	vb.add_child(bot_row)

	var gold_vb: VBoxContainer = VBoxContainer.new()
	gold_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_row.add_child(gold_vb)
	var coin_art: Control = Control.new()
	coin_art.custom_minimum_size = Vector2(110.0, 96.0)
	coin_art.draw.connect(func() -> void:
		coin_art.draw_circle(coin_art.size * 0.5, 48.0, Color(0.98, 0.88, 0.22, 0.22))
		CcDraw.draw_emblem(coin_art, Rect2(Vector2.ZERO, coin_art.size), "coin_stack")
	)
	gold_vb.add_child(coin_art)
	var g_lbl: Label = Label.new()
	g_lbl.text = "+120 Vàng · +15 Ngọc"
	g_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g_lbl.add_theme_font_size_override("font_size", 20)
	g_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
	gold_vb.add_child(g_lbl)

	var open_ch: Control = Control.new()
	open_ch.custom_minimum_size = Vector2(210.0, 176.0)
	open_ch.draw.connect(func() -> void:
		CcDraw.draw_open_chest_rays(open_ch, Rect2(Vector2.ZERO, open_ch.size))
	)
	bot_row.add_child(open_ch)

	var ok_btn: CcBevelButton = CcBevelButton.new("NHẬN THƯỞNG", "green", 16.0)
	ok_btn.custom_minimum_size = Vector2(220.0, 68.0)
	ok_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ok_btn.add_theme_font_size_override("font_size", 21)
	ok_btn.pressed.connect(_clear_modals)
	bot_row.add_child(ok_btn)


func _open_store_modal() -> void:
	# Matches UI-baseline Store ("Piggy Bank" glowing cyan vault + 3 Silver-Gold Deal Pillars)
	var vb: VBoxContainer = _make_modal_shell("CỬA HÀNG & ƯU ĐÃI TRONG NGÀY", Vector2(920.0, 540.0))
	var hb: HBoxContainer = HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 18)
	vb.add_child(hb)

	# Left Column: Glowing Cyan-Ice Kho Tinh Hoa (Piggy Bank)
	var left_col: VBoxContainer = VBoxContainer.new()
	left_col.custom_minimum_size = Vector2(276.0, 0.0)
	left_col.add_theme_constant_override("separation", 8)
	hb.add_child(left_col)
	left_col.add_child(CcRibbonHeader.new("Kho Tinh Hoa", "crimson"))

	var piggy: PanelContainer = PanelContainer.new()
	piggy.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pig_sb: StyleBoxFlat = ThemeFactory._bevel_box(Color("#4B7C88"), Color("#A5F3FC"), Color("#164E63"), 4, 10, 14, 12)
	pig_sb.shadow_color = Color(0.40, 0.92, 0.98, 0.35)
	pig_sb.shadow_size = 12
	piggy.add_theme_stylebox_override("panel", pig_sb)
	left_col.add_child(piggy)

	var pvb: VBoxContainer = VBoxContainer.new()
	pvb.alignment = BoxContainer.ALIGNMENT_CENTER
	pvb.add_theme_constant_override("separation", 8)
	piggy.add_child(pvb)

	var top_pig_hb: HBoxContainer = HBoxContainer.new()
	top_pig_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_pig_hb.add_theme_constant_override("separation", 10)
	pvb.add_child(top_pig_hb)

	var lv_vb: VBoxContainer = VBoxContainer.new()
	lv_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_pig_hb.add_child(lv_vb)
	var lv_lbl: Label = Label.new()
	lv_lbl.text = "Cấp 5"
	lv_lbl.add_theme_font_size_override("font_size", 22)
	lv_vb.add_child(lv_lbl)
	var lv_bar: ProgressBar = ProgressBar.new()
	lv_bar.custom_minimum_size = Vector2(110.0, 16.0)
	lv_bar.value = 62.0
	lv_bar.show_percentage = false
	lv_bar.add_theme_stylebox_override("fill", ThemeFactory.pill(Color("#FACC15"), Color("#FEF08A")))
	lv_vb.add_child(lv_bar)

	var pig_art: Control = Control.new()
	pig_art.custom_minimum_size = Vector2(96.0, 92.0)
	pig_art.draw.connect(func() -> void:
		CcDraw.draw_emblem(pig_art, Rect2(Vector2.ZERO, pig_art.size), "arcane_piggy")
	)
	top_pig_hb.add_child(pig_art)

	var bonus_lbl: Label = Label.new()
	bonus_lbl.text = "Thẻ tích luỹ: 114 Thường · 34 Hiếm · 2 Sử Thi\n+1 950 Ngọc · +3 033 Vàng"
	bonus_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bonus_lbl.add_theme_font_size_override("font_size", 13)
	bonus_lbl.add_theme_color_override("font_color", Color("#ECFEFF"))
	pvb.add_child(bonus_lbl)

	var pbtn: CcBevelButton = CcBevelButton.new("MỞ KHO · 1 950 NGỌC", "green", 12.0)
	pbtn.custom_minimum_size = Vector2(216.0, 50.0)
	pbtn.add_theme_font_size_override("font_size", 16)
	pbtn.pressed.connect(_clear_modals)
	pvb.add_child(pbtn)

	# Right Column: Deals of the Day (3 Metallic Stone-Gold Pillars)
	var deals_vb: VBoxContainer = VBoxContainer.new()
	deals_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deals_vb.add_theme_constant_override("separation", 8)
	hb.add_child(deals_vb)
	deals_vb.add_child(CcRibbonHeader.new("Tướng Tinh Tuyển Hôm Nay · Làm mới sau 14g 30p", "crimson"))

	var cards_hb: HBoxContainer = HBoxContainer.new()
	cards_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_hb.add_theme_constant_override("separation", 12)
	deals_vb.add_child(cards_hb)

	var pillar_sb: StyleBoxFlat = ThemeFactory._bevel_box(Color("#646A73"), Color("#D4AF37"), Color("#2E3238"), 3, 8, 10, 10)
	for deal_item: Array in [["lyra", "200 VÀNG"], ["solan", "600 VÀNG"], ["vesper", "1 200 VÀNG"]]:
		var hid: String = str(deal_item[0])
		var hd: Dictionary = GameData.get_hero(hid) if GameData != null else {}
		var rtier: int = CardView.rarity_for_cost(int(hd.get("cost", 3)))

		var slot_p: PanelContainer = PanelContainer.new()
		slot_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_p.add_theme_stylebox_override("panel", pillar_sb)
		cards_hb.add_child(slot_p)

		var svb: VBoxContainer = VBoxContainer.new()
		svb.alignment = BoxContainer.ALIGNMENT_CENTER
		svb.add_theme_constant_override("separation", 5)
		slot_p.add_child(svb)

		var nm_l: Label = Label.new()
		nm_l.text = str(hd.get("name", hid))
		nm_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm_l.add_theme_font_size_override("font_size", 17)
		svb.add_child(nm_l)

		var rar_l: Label = Label.new()
		rar_l.text = CardView.rarity_name_vi(rtier)
		rar_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rar_l.add_theme_font_size_override("font_size", 14)
		rar_l.add_theme_color_override("font_color", CardView.border_for_rarity(rtier).lightened(0.22))
		svb.add_child(rar_l)

		var cv_wrap: CenterContainer = CenterContainer.new()
		svb.add_child(cv_wrap)
		var cv: CardView = CardView.new()
		cv_wrap.add_child(cv)
		cv.setup(hid, -1, false, Vector2(118.0, 154.0), true)
		cv.set_marker("count:2")

		var buy_b: CcBevelButton = CcBevelButton.new(str(deal_item[1]), "amber", 8.0)
		buy_b.custom_minimum_size = Vector2(142.0, 42.0)
		buy_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		buy_b.add_theme_font_size_override("font_size", 15)
		buy_b.pressed.connect(_clear_modals)
		svb.add_child(buy_b)


func _open_event_drawer() -> void:
	# Exact Castle Crush Right-Sliding "PRIZES OF THE WEEK + GAME OF THE DAY" Drawer!
	_clear_modals()
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.07, 0.65)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			_clear_modals()
	)
	_modal_layer.add_child(dim)

	var drawer: PanelContainer = PanelContainer.new()
	drawer.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	drawer.offset_left = -740.0
	drawer.offset_right = -58.0
	drawer.offset_top = 8.0
	drawer.offset_bottom = -8.0
	var d_sb: StyleBoxFlat = ThemeFactory._bevel_box(Color("#475159"), Color("#D4AF37"), Color("#1E242B"), 4, 12, 20, 16)
	drawer.add_theme_stylebox_override("panel", d_sb)
	_modal_layer.add_child(drawer)
	if QA == null or not QA.active:
		drawer.offset_left = 40.0
		drawer.offset_right = 722.0
		var dtw: Tween = drawer.create_tween().set_parallel(true)
		dtw.tween_property(drawer, "offset_left", -740.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		dtw.tween_property(drawer, "offset_right", -58.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	drawer.add_child(vb)

	var hdr_hb: HBoxContainer = HBoxContainer.new()
	vb.add_child(hdr_hb)
	var p_title: Label = Label.new()
	p_title.text = "PHẦN THƯỞNG TUẦN · ĐẤU TRƯỜNG ELYNDRA"
	p_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_title.add_theme_font_size_override("font_size", 18)
	hdr_hb.add_child(p_title)
	var xb: Button = Button.new()
	xb.text = "✕"
	xb.custom_minimum_size = Vector2(36.0, 34.0)
	xb.pressed.connect(_clear_modals)
	hdr_hb.add_child(xb)

	# 7-Step Weekly Reward Track
	var track_hb: HBoxContainer = HBoxContainer.new()
	track_hb.add_theme_constant_override("separation", 8)
	vb.add_child(track_hb)
	var prizes: Array[Array] = [
		["silver", "1x", true],
		["gold", "1x", false],
		["card", "86x", false],
		["card_gold", "11x", false],
		["coin", "550x", false],
		["card_epic", "2x", false],
		["magic", "Chọn", false],
	]
	for pr: Array in prizes:
		var sp: PanelContainer = PanelContainer.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sp.custom_minimum_size = Vector2(74.0, 108.0)
		var active_s: bool = bool(pr[2])
		sp.add_theme_stylebox_override("panel", ThemeFactory.card_style(Color("#FACC15") if active_s else Color("#64748B"), Color("#64748BE8") if active_s else Color("#334155B8")))
		track_hb.add_child(sp)
		var svb: VBoxContainer = VBoxContainer.new()
		svb.alignment = BoxContainer.ALIGNMENT_CENTER
		sp.add_child(svb)
		var ic_c: Control = Control.new()
		ic_c.custom_minimum_size = Vector2(52.0, 52.0)
		var pkind: String = str(pr[0])
		ic_c.draw.connect(func() -> void:
			if pkind == "silver" or pkind == "gold" or pkind == "magic":
				CcDraw.draw_chest(ic_c, Rect2(4, 6, 44, 40), pkind)
			elif pkind == "coin":
				CcDraw.draw_coin_3d(ic_c, ic_c.size * 0.5, 19.0)
			else:
				CcDraw.draw_card_back(ic_c, Rect2(10, 4, 32, 44), pkind == "card_epic")
		)
		svb.add_child(ic_c)
		var ql: Label = Label.new()
		ql.text = str(pr[1])
		ql.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ql.add_theme_font_size_override("font_size", 15)
		ql.add_theme_color_override("font_color", Color("#FEF08A"))
		svb.add_child(ql)

	# Game of the Day Section: Giant Gold-Rimmed Mana Hexagon + Mode Title + 2 Big Beveled CTAs
	var gotd_lbl: Label = Label.new()
	gotd_lbl.text = "CHẾ ĐỘ HÔM NAY · Đổi mới sau: 04g 33p"
	gotd_lbl.add_theme_font_size_override("font_size", 16)
	gotd_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
	vb.add_child(gotd_lbl)

	var mid_hb: HBoxContainer = HBoxContainer.new()
	mid_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	mid_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_theme_constant_override("separation", 24)
	vb.add_child(mid_hb)

	var big_hex: Control = Control.new()
	big_hex.custom_minimum_size = Vector2(138.0, 138.0)
	big_hex.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	big_hex.draw.connect(func() -> void:
		var hc: Vector2 = big_hex.size * 0.5
		CcDraw.draw_mana_hex(big_hex, hc, 54.0, true, false, true)
		var f: Font = ThemeFactory.font_bold()
		if f != null:
			big_hex.draw_string_outline(f, Vector2(0.0, hc.y + 13.0), "5★", HORIZONTAL_ALIGNMENT_CENTER, big_hex.size.x, 36, 7, Color("#09070F"))
			big_hex.draw_string(f, Vector2(0.0, hc.y + 13.0), "5★", HORIZONTAL_ALIGNMENT_CENTER, big_hex.size.x, 36, Color("#FFFFFF"))
	)
	mid_hb.add_child(big_hex)

	var mode_vb: VBoxContainer = VBoxContainer.new()
	mode_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	mid_hb.add_child(mode_vb)
	var m_h: Label = Label.new()
	m_h.text = "Đấu Trường Cấm & Chọn"
	m_h.add_theme_font_size_override("font_size", 26)
	mode_vb.add_child(m_h)
	var m_d: Label = Label.new()
	m_d.text = "Cấm 2 tướng khắc chế · Chọn Snake 5 tướng chủ lực · Ghép sao 3★!"
	m_d.add_theme_font_size_override("font_size", 16)
	m_d.add_theme_color_override("font_color", Color("#CBD5E1"))
	mode_vb.add_child(m_d)

	var cta_row: HBoxContainer = HBoxContainer.new()
	cta_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cta_row.add_theme_constant_override("separation", 22)
	vb.add_child(cta_row)

	var b_deck: CcBevelButton = CcBevelButton.new("XEM BỘ BÀI", "blue", 18.0)
	b_deck.custom_minimum_size = Vector2(240.0, 74.0)
	b_deck.add_theme_font_size_override("font_size", 20)
	b_deck.pressed.connect(_on_deck_pressed)
	cta_row.add_child(b_deck)

	var b_go: CcBevelButton = CcBevelButton.new("CHIẾN ĐẤU", "purple", 18.0)
	b_go.custom_minimum_size = Vector2(260.0, 74.0)
	b_go.add_theme_font_size_override("font_size", 24)
	b_go.pressed.connect(_on_draft_pressed)
	cta_row.add_child(b_go)


func _open_clan_drawer() -> void:
	# Exact Castle Crush Left-Sliding Stone & Gold Clan Drawer (`Viet Nam No.1`)!
	_clear_modals()
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.07, 0.60)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			_clear_modals()
	)
	_modal_layer.add_child(dim)

	var drawer: PanelContainer = PanelContainer.new()
	drawer.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	drawer.offset_left = 58.0
	drawer.offset_right = 568.0
	drawer.offset_top = 8.0
	drawer.offset_bottom = -8.0
	drawer.add_theme_stylebox_override("panel", ThemeFactory._bevel_box(Color("#525B65"), Color("#D4AF37"), Color("#1E242B"), 4, 12, 16, 14))
	_modal_layer.add_child(drawer)
	if QA == null or not QA.active:
		drawer.offset_left = -520.0
		drawer.offset_right = -10.0
		var ctw: Tween = drawer.create_tween().set_parallel(true)
		ctw.tween_property(drawer, "offset_left", 58.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		ctw.tween_property(drawer, "offset_right", 568.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	drawer.add_child(vb)

	# Clan Top Header: [i] Viet Nam No.1 [Xin Thẻ]
	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 10)
	vb.add_child(top_hb)

	var info_b: CcBevelButton = CcBevelButton.new("i", "blue", 8.0)
	info_b.custom_minimum_size = Vector2(46.0, 48.0)
	info_b.add_theme_font_size_override("font_size", 24)
	top_hb.add_child(info_b)

	var cname: Label = Label.new()
	cname.text = "Viet Nam No.1"
	cname.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cname.add_theme_font_size_override("font_size", 25)
	cname.add_theme_color_override("font_color", Color("#FEF08A"))
	top_hb.add_child(cname)

	var req_b: CcBevelButton = CcBevelButton.new("Xin Thẻ\nBang Hội", "green", 8.0)
	req_b.custom_minimum_size = Vector2(112.0, 48.0)
	req_b.add_theme_font_size_override("font_size", 14)
	req_b.pressed.connect(_clear_modals)
	top_hb.add_child(req_b)

	# Friendly Battle + Chat Input Row
	var chat_hb: HBoxContainer = HBoxContainer.new()
	chat_hb.add_theme_constant_override("separation", 8)
	vb.add_child(chat_hb)

	var fb_btn: CcBevelButton = CcBevelButton.new("Giao Hữu\nNhanh", "amber", 8.0)
	fb_btn.custom_minimum_size = Vector2(106.0, 46.0)
	fb_btn.add_theme_font_size_override("font_size", 14)
	fb_btn.pressed.connect(_on_quick_pressed)
	chat_hb.add_child(fb_btn)

	var chat_in: LineEdit = LineEdit.new()
	chat_in.placeholder_text = "Nhập tin nhắn bang hội..."
	chat_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_in.custom_minimum_size = Vector2(160.0, 44.0)
	chat_hb.add_child(chat_in)

	var send_b: CcBevelButton = CcBevelButton.new("•••", "blue", 8.0)
	send_b.custom_minimum_size = Vector2(72.0, 46.0)
	chat_hb.add_child(send_b)

	# Member Feed List
	var feed_vb: VBoxContainer = VBoxContainer.new()
	feed_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	feed_vb.add_theme_constant_override("separation", 8)
	vb.add_child(feed_vb)

	var entries: Array[Array] = [
		["Chiến Tướng", "Trưởng Lão", "Vừa ghép Solan 3★ chiến thắng hoàn hảo!", "#4ADE80", "2 phút"],
		["ToBi MG", "Phó Bang", "Có anh em nào test đội hình Bình Minh 6 không?", "#FFFFFF", "15 phút"],
		["LyraMain", "Thành Viên", "Đã hiến tặng 3 thẻ Lyra cho kho bang hội", "#FACC15", "1 giờ"],
		["Nami369", "Thành Viên", "Đã gia nhập bang hội Viet Nam No.1", "#4ADE80", "3 giờ"],
	]
	for e: Array in entries:
		var ep: PanelContainer = PanelContainer.new()
		ep.add_theme_stylebox_override("panel", ThemeFactory._flat(Color("#3E4650"), Color("#64748B"), 1, 6, 10, 8))
		feed_vb.add_child(ep)
		var evb: VBoxContainer = VBoxContainer.new()
		evb.add_theme_constant_override("separation", 2)
		ep.add_child(evb)
		var eh: HBoxContainer = HBoxContainer.new()
		evb.add_child(eh)
		var nl: Label = Label.new()
		nl.text = "%s · %s" % [str(e[0]), str(e[1])]
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.add_theme_font_size_override("font_size", 15)
		nl.add_theme_color_override("font_color", Color("#FEF08A"))
		eh.add_child(nl)
		var tl: Label = Label.new()
		tl.text = str(e[4])
		tl.add_theme_font_size_override("font_size", 12)
		tl.add_theme_color_override("font_color", Color("#94A3B8"))
		eh.add_child(tl)
		var ml: Label = Label.new()
		ml.text = str(e[2])
		ml.add_theme_font_size_override("font_size", 15)
		ml.add_theme_color_override("font_color", Color(str(e[3])))
		evb.add_child(ml)


func _open_news_modal() -> void:
	var vb: VBoxContainer = _make_modal_shell("TIN MỚI · HỘP THƯ · CẬP NHẬT", Vector2(720.0, 450.0))
	for item: Array in [
		["RA MẮT ĐẤU TRƯỜNG 3D MỚI", "Nâng cấp toàn diện giao diện Castle Crush & hiệu ứng kỹ năng 20 tướng!"],
		["CHẾ ĐỘ CẤM CHỌN (BAN/PICK)", "Cấm 2 tướng, chọn 5 tướng đối kháng trực tiếp cùng AI Chiến Thuật."],
		["GHÉP SAO 1★ → 2★ → 3★", "Triển khai 3 bản cùng tướng trên sân để hợp thể bùng nổ sức mạnh!"],
	]:
		var card_p: PanelContainer = PanelContainer.new()
		card_p.add_theme_stylebox_override("panel", ThemeFactory.card_style(Color("#A855F7"), Color("#5B21B6CC")))
		vb.add_child(card_p)
		var ivb: VBoxContainer = VBoxContainer.new()
		card_p.add_child(ivb)
		var h_l: Label = Label.new()
		h_l.text = str(item[0])
		h_l.add_theme_color_override("font_color", Color("#FEF08A"))
		ivb.add_child(h_l)
		var b_l: Label = Label.new()
		b_l.text = str(item[1])
		b_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ivb.add_child(b_l)


func _next_seed() -> int:
	if QA != null and QA.active:
		return 2026
	return int(Time.get_unix_time_from_system()) & 0x7FFFFFFF


func _on_draft_pressed() -> void:
	if Session != null:
		Session.match_seed = _next_seed()
		Session.active_battle = null
	Router.go("draft")


func _on_quick_pressed() -> void:
	if Session != null:
		Session.pending_player_deck = Session.get_deck()
		Session.pending_enemy_deck = GameData.enemy_arena_deck.duplicate()
		Session.match_seed = _next_seed()
		Session.active_battle = null
	Router.go("mulligan")


func _on_deck_pressed() -> void:
	Router.go("deck")


func _open_settings() -> void:
	Router.push_overlay(str(Router.SCENES["settings"]))
