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


func _process(delta: float) -> void:
	_time_acc += delta
	if cam != null:
		var sway_x: float = sin(_time_acc * TAU / 10.0) * 0.28
		cam.look_at_from_position(Vector3(sway_x, 2.95, 7.8), Vector3(0.0, 1.15, 0.0), Vector3.UP)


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

	# Gothic castle silhouette towers in far background
	var sil_mat: StandardMaterial3D = StandardMaterial3D.new()
	sil_mat.albedo_color = Color("#1B152B")
	sil_mat.roughness = 0.95
	for tx: float in [-4.5, -1.6, 1.8, 4.8]:
		var tw_mi: MeshInstance3D = MeshInstance3D.new()
		var cyl: CylinderMesh = CylinderMesh.new()
		var r: float = 0.9 if absf(tx) < 2.5 else 1.25
		cyl.top_radius = r
		cyl.bottom_radius = r * 1.12
		cyl.height = 6.5 if absf(tx) < 2.5 else 5.2
		tw_mi.mesh = cyl
		tw_mi.position = Vector3(tx, cyl.height * 0.5 - 0.5, -6.2)
		tw_mi.material_override = sil_mat
		stage.add_child(tw_mi)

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

	var open_chest_btn: CcBevelButton = CcBevelButton.new("      MỞ NGAY\n      Rương Vàng", "green", 10.0)
	open_chest_btn.draw_chest_tier = "gold"
	open_chest_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	open_chest_btn.custom_minimum_size = Vector2(200.0, 96.0)
	open_chest_btn.add_theme_font_size_override("font_size", 16)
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

	# RIGHT COLUMN: 4 Stacked Beveled Feature Plaques (Victory Chest, Draft vs AI, Store, Deck & Forge)
	var right_vb: VBoxContainer = VBoxContainer.new()
	right_vb.custom_minimum_size = Vector2(226.0, 0.0)
	right_vb.add_theme_constant_override("separation", 10)
	cols_hb.add_child(right_vb)

	_vic_chest_btn = CcBevelButton.new("      RƯƠNG THẮNG\n      V 0/8", "stone", 12.0)
	_vic_chest_btn.draw_chest_tier = "wood"
	_vic_chest_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_vic_chest_btn.custom_minimum_size = Vector2(220.0, 86.0)
	_vic_chest_btn.add_theme_font_size_override("font_size", 15)
	_vic_chest_btn.pressed.connect(_open_chest_reward)
	right_vb.add_child(_vic_chest_btn)

	var draft_plaque: CcBevelButton = CcBevelButton.new("      ĐẤU DRAFT\n      CẤM & CHỌN", "amber", 12.0)
	draft_plaque.draw_chest_tier = "gold"
	draft_plaque.size_flags_vertical = Control.SIZE_EXPAND_FILL
	draft_plaque.custom_minimum_size = Vector2(220.0, 90.0)
	draft_plaque.add_theme_font_size_override("font_size", 16)
	draft_plaque.pressed.connect(_on_draft_pressed)
	right_vb.add_child(draft_plaque)
	btn_draft = draft_plaque

	var store_plaque: CcBevelButton = CcBevelButton.new("      CỬA HÀNG\n      TINH HOA", "magenta", 14.0)
	store_plaque.draw_chest_tier = "magic"
	store_plaque.set_badge("!", Color("#DC2626"))
	store_plaque.size_flags_vertical = Control.SIZE_EXPAND_FILL
	store_plaque.custom_minimum_size = Vector2(220.0, 90.0)
	store_plaque.add_theme_font_size_override("font_size", 16)
	store_plaque.pressed.connect(_open_store_modal)
	right_vb.add_child(store_plaque)

	var deck_plaque: CcBevelButton = CcBevelButton.new("BỘ BÀI & RÈN\n14 THẺ · TỘC HỆ", "magenta", 14.0)
	deck_plaque.set_badge("20", Color("#16A34A"))
	deck_plaque.size_flags_vertical = Control.SIZE_EXPAND_FILL
	deck_plaque.custom_minimum_size = Vector2(220.0, 92.0)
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

	# BOTTOM DOCK: Golden Trapezoid Navigation Bar with 6 Square Gold Buttons
	var dock_center: HBoxContainer = HBoxContainer.new()
	dock_center.alignment = BoxContainer.ALIGNMENT_CENTER
	dock_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vb.add_child(dock_center)

	var dock_panel: PanelContainer = PanelContainer.new()
	dock_panel.add_theme_stylebox_override("panel", ThemeFactory.card_style(Color("#D4AF37"), Color("#4A3828F2")))
	dock_center.add_child(dock_panel)

	var dock_hb: HBoxContainer = HBoxContainer.new()
	dock_hb.add_theme_constant_override("separation", 8)
	dock_panel.add_child(dock_hb)

	var dock_items: Array[Array] = [
		["THƯ", "amber", Callable(self, "_open_news_modal")],
		["SỰ KIỆN", "amber", Callable(self, "_open_event_drawer")],
		["BANG", "amber", Callable(self, "_open_clan_drawer")],
		["BỘ BÀI", "amber", Callable(self, "_on_deck_pressed")],
		["CỬA HÀNG", "amber", Callable(self, "_open_store_modal")],
		["CÀI ĐẶT", "amber", Callable(self, "_open_settings")],
	]
	for item: Array in dock_items:
		var db: CcBevelButton = CcBevelButton.new(str(item[0]), str(item[1]), 6.0)
		db.custom_minimum_size = Vector2(62.0, 50.0)
		db.add_theme_font_size_override("font_size", 21)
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
		_vic_chest_btn.text = "      RƯƠNG THẮNG\n      V %d/8" % (wins % 8)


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
	# Matches UI-baseline Chest Opening screen (card-back + revealed Rare/Epic hero + +87 gold + open chest)
	var vb: VBoxContainer = _make_modal_shell("MỞ RƯƠNG BÁU VẬT THÀNH ELYNDRA", Vector2(720.0, 450.0))
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 36)
	vb.add_child(row)

	var gold_vb: VBoxContainer = VBoxContainer.new()
	gold_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(gold_vb)
	var g_lbl: Label = Label.new()
	g_lbl.text = "🪙 +120 VÀNG\n💎 +15 NGỌC"
	g_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g_lbl.add_theme_font_size_override("font_size", 22)
	g_lbl.add_theme_color_override("font_color", Color("#FDE047"))
	gold_vb.add_child(g_lbl)

	var heroes: Array[String] = _unique_deck_heroes()
	var reward_id: String = heroes[0] if not heroes.is_empty() else "solan"
	var cv: CardView = CardView.new()
	row.add_child(cv)
	cv.setup(reward_id, -1, false, Vector2(148.0, 196.0))
	cv.set_marker("count:2")

	var ok_btn: CcBevelButton = CcBevelButton.new("NHẬN THƯỞNG", "green", 14.0)
	ok_btn.custom_minimum_size = Vector2(240.0, 62.0)
	ok_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok_btn.pressed.connect(_clear_modals)
	vb.add_child(ok_btn)


func _open_store_modal() -> void:
	# Matches UI-baseline Store ("Piggy Bank" + "Deals of the day" 3 rarity hero cards)
	var vb: VBoxContainer = _make_modal_shell("CỬA HÀNG & ƯU ĐÃI TRONG NGÀY", Vector2(820.0, 490.0))
	var hb: HBoxContainer = HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 16)
	vb.add_child(hb)

	# Piggy Bank Left Card
	var piggy: PanelContainer = PanelContainer.new()
	piggy.custom_minimum_size = Vector2(240.0, 0.0)
	piggy.add_theme_stylebox_override("panel", ThemeFactory.card_style(Color("#67E8F9"), Color("#164E63E8")))
	hb.add_child(piggy)
	var pvb: VBoxContainer = VBoxContainer.new()
	pvb.alignment = BoxContainer.ALIGNMENT_CENTER
	pvb.add_theme_constant_override("separation", 10)
	piggy.add_child(pvb)
	pvb.add_child(CcRibbonHeader.new("Kho Tinh Hoa", "crimson"))
	var pl: Label = Label.new()
	pl.text = "Cấp 5\n💎 1 950 Ngọc tích luỹ\n🪙 +3 000 Vàng thưởng"
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pvb.add_child(pl)
	var pbtn: CcBevelButton = CcBevelButton.new("MỞ KHO", "green", 10.0)
	pbtn.custom_minimum_size = Vector2(170.0, 48.0)
	pbtn.pressed.connect(_clear_modals)
	pvb.add_child(pbtn)

	# Deals of the Day (3 Rarity Slots)
	var deals_vb: VBoxContainer = VBoxContainer.new()
	deals_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deals_vb.add_theme_constant_override("separation", 8)
	hb.add_child(deals_vb)
	deals_vb.add_child(CcRibbonHeader.new("Tướng Tinh Tuyển Hôm Nay", "crimson"))

	var cards_hb: HBoxContainer = HBoxContainer.new()
	cards_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_hb.add_theme_constant_override("separation", 12)
	deals_vb.add_child(cards_hb)

	for deal_item: Array in [["lyra", "200 🪙"], ["solan", "600 🪙"], ["vesper", "1 200 🪙"]]:
		var slot_p: PanelContainer = PanelContainer.new()
		slot_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_p.add_theme_stylebox_override("panel", ThemeFactory.card_style(Color("#D4AF37"), Color("#3F3A4EE8")))
		cards_hb.add_child(slot_p)
		var svb: VBoxContainer = VBoxContainer.new()
		svb.alignment = BoxContainer.ALIGNMENT_CENTER
		svb.add_theme_constant_override("separation", 6)
		slot_p.add_child(svb)
		var cv: CardView = CardView.new()
		svb.add_child(cv)
		cv.setup(str(deal_item[0]), -1, false, Vector2(110.0, 144.0))
		cv.set_marker("count:1")
		var buy_b: CcBevelButton = CcBevelButton.new(str(deal_item[1]), "amber", 8.0)
		buy_b.custom_minimum_size = Vector2(120.0, 40.0)
		buy_b.add_theme_font_size_override("font_size", 15)
		buy_b.pressed.connect(_clear_modals)
		svb.add_child(buy_b)


func _open_event_drawer() -> void:
	# Matches UI-baseline "GAME OF THE DAY / PRIZES OF THE WEEK" right drawer
	var vb: VBoxContainer = _make_modal_shell("CHẾ ĐỘ ĐẶC BIỆT · ĐẤU TRƯỜNG DRAFT", Vector2(680.0, 430.0))
	var desc: Label = Label.new()
	desc.text = "Cấm 2 tướng khắc chế và chọn luân phiên 5 tướng chủ lực để so tài chiến thuật 3 làn đường cùng AI Cao Thủ!"
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(desc)

	var cta_row: HBoxContainer = HBoxContainer.new()
	cta_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cta_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cta_row.add_theme_constant_override("separation", 20)
	vb.add_child(cta_row)

	var b_deck: CcBevelButton = CcBevelButton.new("XEM BỘ BÀI", "blue", 16.0)
	b_deck.custom_minimum_size = Vector2(230.0, 74.0)
	b_deck.pressed.connect(_on_deck_pressed)
	cta_row.add_child(b_deck)

	var b_go: CcBevelButton = CcBevelButton.new("VÀO DRAFT NGAY", "purple", 16.0)
	b_go.custom_minimum_size = Vector2(250.0, 74.0)
	b_go.pressed.connect(_on_draft_pressed)
	cta_row.add_child(b_go)


func _open_clan_drawer() -> void:
	var vb: VBoxContainer = _make_modal_shell("BANG HỘI · VIỆT NAM NO.1", Vector2(640.0, 440.0))
	for msg: String in [
		"Chiến Tướng [Trưởng Lão]: Đã ghép thành công Solan 3★ tại Đấu Trường!",
		"AetherKnight [Thành Viên]: Ai giao hữu thử đội hình Bình Minh 6 không?",
		"LyraMain [Thành Viên]: Đã tặng 2 thẻ Cung Thủ Lâm Linh cho bang hội.",
	]:
		var p: PanelContainer = PanelContainer.new()
		p.add_theme_stylebox_override("panel", ThemeFactory.stat_row_style())
		vb.add_child(p)
		var l: Label = Label.new()
		l.text = msg
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		p.add_child(l)
	var friendly_btn: CcBevelButton = CcBevelButton.new("GIAO HỮU NHANH", "amber", 12.0)
	friendly_btn.custom_minimum_size = Vector2(220.0, 56.0)
	friendly_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	friendly_btn.pressed.connect(_on_quick_pressed)
	vb.add_child(friendly_btn)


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
