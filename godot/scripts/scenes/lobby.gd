extends Node3D
## 3D Lobby showcasing top 3 deck heroes on stone pedestals, deck summary, and mode buttons.

const HDRI_PATH := "res://assets/hdri/sky_1k.hdr"
const STONE_DIFF := "res://assets/textures/arena/arena-stone-diffuse.webp"
const STONE_NORM := "res://assets/textures/arena/arena-stone-normal.webp"
const STONE_ROUGH := "res://assets/textures/arena/arena-stone-roughness.webp"
const ICON_SETTINGS := "res://assets/ui/icons/settings.svg"
const ICON_CROWN := "res://assets/ui/icons/crown.svg"

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var sun: DirectionalLight3D = $Sun
@onready var cam: Camera3D = $Camera3D
@onready var stage: Node3D = $Stage
@onready var root_ui: Control = $UILayer/RootUI

var btn_draft: Button
var btn_quick: Button
var btn_deck: Button
var btn_settings: Button

var _safe_margin: MarginContainer
var _player_name_lbl: Label
var _record_lbl: Label
var _star_lbl: Label
var _diff_lbl: Label
var _deck_cards_row: HBoxContainer
var _synergy_row: HBoxContainer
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

	if QA != null and QA.active and QA.scenario == "settings":
		call_deferred("_open_settings")


func _process(delta: float) -> void:
	_time_acc += delta
	if cam != null:
		var sway_x: float = sin(_time_acc * TAU / 9.0) * 0.4
		cam.look_at_from_position(Vector3(sway_x, 3.2, 8.5), Vector3(0.0, 1.4, 0.0), Vector3.UP)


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
		cam.look_at_from_position(Vector3(0.0, 3.2, 8.5), Vector3(0.0, 1.4, 0.0), Vector3.UP)


func _build_3d_stage() -> void:
	for ch: Node in stage.get_children():
		ch.queue_free()

	var floor_mi: MeshInstance3D = MeshInstance3D.new()
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(26.0, 18.0)
	floor_mi.mesh = pm
	var fmat: StandardMaterial3D = StandardMaterial3D.new()
	if ResourceLoader.exists(STONE_DIFF):
		fmat.albedo_texture = load(STONE_DIFF) as Texture2D
	if ResourceLoader.exists(STONE_ROUGH):
		fmat.roughness_texture = load(STONE_ROUGH) as Texture2D
	if ResourceLoader.exists(STONE_NORM):
		fmat.normal_enabled = true
		fmat.normal_texture = load(STONE_NORM) as Texture2D
	fmat.uv1_scale = Vector3(6.0, 4.0, 1.0)
	floor_mi.material_override = fmat
	stage.add_child(floor_mi)

	var positions: Array[Vector3] = [
		Vector3(-2.8, 0.0, 0.0),
		Vector3(0.0, 0.0, -0.8),
		Vector3(2.8, 0.0, 0.0),
	]
	var unique_heroes: Array[String] = _unique_deck_heroes()
	for i: int in range(positions.size()):
		var p: Vector3 = positions[i]
		var ped: MeshInstance3D = MeshInstance3D.new()
		var cm: CylinderMesh = CylinderMesh.new()
		cm.top_radius = 1.05
		cm.bottom_radius = 1.15
		cm.height = 0.5
		ped.mesh = cm
		ped.position = Vector3(p.x, 0.25, p.z)
		var pmat: StandardMaterial3D = StandardMaterial3D.new()
		pmat.albedo_color = Color("#1E293B")
		pmat.roughness = 0.45
		ped.material_override = pmat
		stage.add_child(ped)

		var rim: MeshInstance3D = MeshInstance3D.new()
		var tm: TorusMesh = TorusMesh.new()
		tm.inner_radius = 1.0
		tm.outer_radius = 1.1
		rim.mesh = tm
		rim.scale = Vector3(1.0, 0.35, 1.0)
		rim.position = Vector3(p.x, 0.50, p.z)
		var rmat: StandardMaterial3D = StandardMaterial3D.new()
		rmat.albedo_color = Color("#FACC15")
		rmat.emission_enabled = true
		rmat.emission = Color("#D4AF37")
		rmat.emission_energy_multiplier = 1.3
		rim.material_override = rmat
		stage.add_child(rim)

		if i < unique_heroes.size():
			var hm: HeroModel = HeroModel.new()
			hm.position = Vector3(p.x, 0.5, p.z)
			stage.add_child(hm)
			hm.setup(unique_heroes[i], 0, 1)
			if hm.has_node("FacingPivot"):
				(hm.get_node("FacingPivot") as Node3D).rotation.y = 0.0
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

	_safe_margin = MarginContainer.new()
	_safe_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_margin.add_theme_constant_override("margin_left", 20)
	_safe_margin.add_theme_constant_override("margin_top", 16)
	_safe_margin.add_theme_constant_override("margin_right", 20)
	_safe_margin.add_theme_constant_override("margin_bottom", 16)
	root_ui.add_child(_safe_margin)

	var layout: Control = Control.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_margin.add_child(layout)

	# Top Bar
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 96.0
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_theme_constant_override("separation", 12)
	layout.add_child(top_bar)

	var badge_panel: PanelContainer = PanelContainer.new()
	badge_panel.custom_minimum_size = Vector2(310.0, 82.0)
	top_bar.add_child(badge_panel)
	var badge_hb: HBoxContainer = HBoxContainer.new()
	badge_hb.add_theme_constant_override("separation", 12)
	badge_panel.add_child(badge_hb)

	if ResourceLoader.exists(ICON_CROWN):
		var crown_ic: TextureRect = TextureRect.new()
		crown_ic.texture = load(ICON_CROWN) as Texture2D
		crown_ic.custom_minimum_size = Vector2(40.0, 40.0)
		crown_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		crown_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		crown_ic.modulate = Color("#FACC15")
		badge_hb.add_child(crown_ic)

	var badge_vb: VBoxContainer = VBoxContainer.new()
	badge_vb.add_theme_constant_override("separation", 2)
	badge_hb.add_child(badge_vb)
	_player_name_lbl = Label.new()
	_player_name_lbl.add_theme_font_size_override("font_size", 22)
	_player_name_lbl.add_theme_color_override("font_color", Color("#FACC15"))
	if ThemeFactory.font_bold() != null:
		_player_name_lbl.add_theme_font_override("font", ThemeFactory.font_bold())
	badge_vb.add_child(_player_name_lbl)
	_record_lbl = Label.new()
	_record_lbl.add_theme_font_size_override("font_size", 15)
	badge_vb.add_child(_record_lbl)
	_star_lbl = Label.new()
	_star_lbl.add_theme_font_size_override("font_size", 14)
	_star_lbl.add_theme_color_override("font_color", Color("#FDE047"))
	badge_vb.add_child(_star_lbl)

	var sp: Control = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(sp)

	var right_top: HBoxContainer = HBoxContainer.new()
	right_top.alignment = BoxContainer.ALIGNMENT_END
	right_top.add_theme_constant_override("separation", 12)
	top_bar.add_child(right_top)

	var diff_pill: PanelContainer = PanelContainer.new()
	diff_pill.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#0F172AE0"), Color("#38BDF8")))
	right_top.add_child(diff_pill)
	_diff_lbl = Label.new()
	_diff_lbl.add_theme_font_size_override("font_size", 18)
	diff_pill.add_child(_diff_lbl)

	btn_settings = Button.new()
	btn_settings.custom_minimum_size = Vector2(88.0, 88.0)
	if ResourceLoader.exists(ICON_SETTINGS):
		btn_settings.icon = load(ICON_SETTINGS) as Texture2D
		btn_settings.expand_icon = true
		btn_settings.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiFx.wire_button(btn_settings)
	btn_settings.pressed.connect(_open_settings)
	right_top.add_child(btn_settings)

	# Bottom Row: Deck Summary (left) + 3 Primary Actions (right)
	var bottom_row: HBoxContainer = HBoxContainer.new()
	bottom_row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_row.offset_top = -316.0
	bottom_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_row.add_theme_constant_override("separation", 16)
	layout.add_child(bottom_row)

	var deck_panel: PanelContainer = PanelContainer.new()
	deck_panel.size_flags_vertical = Control.SIZE_SHRINK_END
	deck_panel.custom_minimum_size = Vector2(540.0, 190.0)
	bottom_row.add_child(deck_panel)

	var deck_vb: VBoxContainer = VBoxContainer.new()
	deck_vb.add_theme_constant_override("separation", 8)
	deck_panel.add_child(deck_vb)

	var deck_title: Label = Label.new()
	deck_title.text = "BỘ BÀI HIỆN TẠI"
	deck_title.add_theme_font_size_override("font_size", 18)
	deck_title.add_theme_color_override("font_color", Color("#FACC15"))
	if ThemeFactory.font_bold() != null:
		deck_title.add_theme_font_override("font", ThemeFactory.font_bold())
	deck_vb.add_child(deck_title)

	_deck_cards_row = HBoxContainer.new()
	_deck_cards_row.add_theme_constant_override("separation", 6)
	deck_vb.add_child(_deck_cards_row)

	_synergy_row = HBoxContainer.new()
	_synergy_row.add_theme_constant_override("separation", 6)
	deck_vb.add_child(_synergy_row)

	var sp_b: Control = Control.new()
	sp_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_row.add_child(sp_b)

	var cta_vb: VBoxContainer = VBoxContainer.new()
	cta_vb.alignment = BoxContainer.ALIGNMENT_END
	cta_vb.add_theme_constant_override("separation", 10)
	bottom_row.add_child(cta_vb)

	btn_draft = Button.new()
	btn_draft.text = "ĐẤU DRAFT VS AI"
	btn_draft.custom_minimum_size = Vector2(360.0, 96.0)
	UiFx.primary(btn_draft)
	UiFx.wire_button(btn_draft)
	btn_draft.pressed.connect(_on_draft_pressed)
	cta_vb.add_child(btn_draft)

	btn_quick = Button.new()
	btn_quick.text = "VÀO TRẬN NHANH"
	btn_quick.custom_minimum_size = Vector2(360.0, 96.0)
	UiFx.wire_button(btn_quick)
	btn_quick.pressed.connect(_on_quick_pressed)
	cta_vb.add_child(btn_quick)

	btn_deck = Button.new()
	btn_deck.text = "BỘ BÀI & TƯỚNG"
	btn_deck.custom_minimum_size = Vector2(360.0, 96.0)
	UiFx.wire_button(btn_deck)
	btn_deck.pressed.connect(_on_deck_pressed)
	cta_vb.add_child(btn_deck)


func _refresh_data() -> void:
	if Session == null:
		return
	var data: Dictionary = Session.save_data
	_player_name_lbl.text = str(data.get("playerName", "Chiến Tướng"))
	_record_lbl.text = "Thắng %d · Thua %d" % [int(data.get("wins", 0)), int(data.get("losses", 0))]
	var h_star: int = int(data.get("highestStar", 1))
	var stars_str: String = ""
	for _i: int in range(clampi(h_star, 1, 3)):
		stars_str += "★"
	_star_lbl.text = "Sao cao nhất %s" % stars_str

	var diff_val: String = str((data.get("settings", {}) as Dictionary).get("difficulty", "normal"))
	var diff_vi: String = "Thường"
	if diff_val == "story":
		diff_vi = "Dễ"
	elif diff_val == "hard":
		diff_vi = "Khó"
	_diff_lbl.text = "Độ khó: %s" % diff_vi

	for ch: Node in _deck_cards_row.get_children():
		ch.queue_free()
	var deck: Array[String] = Session.get_deck()
	var counts: Dictionary = {}
	var unique_order: Array[String] = []
	for cid: String in deck:
		if not counts.has(cid):
			unique_order.append(cid)
		counts[cid] = int(counts.get(cid, 0)) + 1

	for cid: String in unique_order:
		var cv: CardView = CardView.new()
		_deck_cards_row.add_child(cv)
		cv.setup(cid, -1, true, Vector2(58.0, 78.0))
		cv.set_marker("count:%d" % int(counts[cid]))

	for ch: Node in _synergy_row.get_children():
		ch.queue_free()
	var unique_heroes: Array[String] = _unique_deck_heroes()
	var traits_map: Dictionary = SynergySystem.deck_traits(unique_heroes, GameData.heroes_by_id)
	var shown: int = 0
	for k_var: Variant in traits_map.keys():
		if shown >= 5:
			break
		var tid: String = str(k_var)
		var cnt: int = int(traits_map[tid])
		if cnt < 2:
			continue
		shown += 1
		var is_org: bool = GameData.traits_origins.has(tid)
		var meta: Dictionary = (GameData.traits_origins.get(tid, {}) if is_org else GameData.traits_roles.get(tid, {})) as Dictionary
		var t_col: Color = Color(str(meta.get("color", "#CBD5E1")))
		var p: PanelContainer = PanelContainer.new()
		p.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#0F172AE0"), t_col))
		_synergy_row.add_child(p)
		var l: Label = Label.new()
		l.text = "%s %d" % [str(meta.get("name", tid)), cnt]
		l.add_theme_font_size_override("font_size", 13)
		l.add_theme_color_override("font_color", t_col)
		p.add_child(l)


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

