class_name HpBar3D
extends Node3D
## Billboarded 3D Castle Crush circular Team/Archetype Medallion + Side-by-Side Health/Shield Bar + Live Skill Gauge + Status Badge Row.

var bar_width: float = 1.1
var bar_height: float = 0.13
var role_id: String = ""
var _side: int = 0
var _star_count: int = 0

var _gold_frame_mesh: MeshInstance3D
var _bg_mesh: MeshInstance3D
var _trail_pivot: Node3D
var _trail_mesh: MeshInstance3D
var _fill_pivot: Node3D
var _fill_mesh: MeshInstance3D
var _shield_pivot: Node3D
var _shield_mesh: MeshInstance3D
var _shield_mat: StandardMaterial3D
var _notch_ticks: Array[MeshInstance3D] = []
var _minor_tick_mat: StandardMaterial3D
var _major_tick_mat: StandardMaterial3D
var _skill_pivot: Node3D
var _skill_mesh: MeshInstance3D
var _skill_mat: StandardMaterial3D
var _medallion_ring: MeshInstance3D
var _medallion_disc: MeshInstance3D
var _star_label: Label3D
var _fill_mat: StandardMaterial3D
var _medallion_mat: StandardMaterial3D

var _status_row: Node3D
var _status_pills: Array[Node3D] = []
var _status_labels: Array[Label3D] = []
var _status_bg_meshes: Array[MeshInstance3D] = []
var _status_border_meshes: Array[MeshInstance3D] = []
var _status_border_mats: Array[StandardMaterial3D] = []
var _last_status_mask: int = -1
var _last_show_status_icons: bool = true

var _trail_tw: Tween = null
var _last_hp_ratio: float = 1.0
var _last_raw_hp: float = -1.0
var _last_in_hp: float = -1.0
var _last_in_max_hp: float = -1.0
var _last_in_shield: float = -1.0
var _trail_target: float = 1.0
var _trail_waiting: bool = false
var _last_max_hp: float = -1.0
var _last_tick_step: float = -1.0
var _skill_ratio: float = 0.0
var _last_skill_ratio_in: float = -1.0
var _last_show_skill: bool = false
var _was_skill_pulsing: bool = false
var _pulse_t: float = 0.0

var _cfg_loaded: bool = false
var _cfg_ally_col: Color = Color("#2563EB")
var _cfg_enemy_col: Color = Color("#DC2626")
var _cfg_shield_col: Color = Color("#F8FAFC")
var _cfg_hp_tick_step: float = 250.0
var _cfg_show_skill_bars: bool = true
var _cfg_show_status_icons: bool = true

const COLOR_SKILL_READY := Color("#FACC15")
const COLOR_SKILL_CHARGE := Color("#F59E0B")
const COLOR_SKILL_WHITE := Color("#FFFFFF")

static var _badge_font: Font = null
static var _has_fire_emoji: bool = false
static var _font_checked: bool = false
static var _shared_quad_mesh: QuadMesh = null
static var _shared_ring_sphere: SphereMesh = null
static var _shared_disc_sphere: SphereMesh = null
static var _shared_gold_mat: StandardMaterial3D = null
static var _shared_bg_mat: StandardMaterial3D = null
static var _shared_trail_mat: StandardMaterial3D = null
static var _shared_minor_tick_mat: StandardMaterial3D = null
static var _shared_major_tick_mat: StandardMaterial3D = null
static var _shared_status_bg_mat: StandardMaterial3D = null


static func _get_shared_quad_mesh() -> QuadMesh:
	if _shared_quad_mesh == null:
		_shared_quad_mesh = QuadMesh.new()
		_shared_quad_mesh.size = Vector2(1.0, 1.0)
	return _shared_quad_mesh


static func _get_shared_ring_sphere() -> SphereMesh:
	if _shared_ring_sphere == null:
		_shared_ring_sphere = SphereMesh.new()
		_shared_ring_sphere.radius = 0.20
		_shared_ring_sphere.height = 0.40
	return _shared_ring_sphere


static func _get_shared_disc_sphere() -> SphereMesh:
	if _shared_disc_sphere == null:
		_shared_disc_sphere = SphereMesh.new()
		_shared_disc_sphere.radius = 0.15
		_shared_disc_sphere.height = 0.30
	return _shared_disc_sphere


static func _get_shared_gold_mat() -> StandardMaterial3D:
	if _shared_gold_mat == null:
		_shared_gold_mat = _unshaded_mat(Color("#FACC15"), 7)
	return _shared_gold_mat


static func _get_shared_bg_mat() -> StandardMaterial3D:
	if _shared_bg_mat == null:
		_shared_bg_mat = _unshaded_mat(Color("#09070F"), 8)
	return _shared_bg_mat


static func _get_shared_trail_mat() -> StandardMaterial3D:
	if _shared_trail_mat == null:
		_shared_trail_mat = _unshaded_mat(Color("#FEF9C3"), 9)
	return _shared_trail_mat


static func _get_shared_minor_tick_mat() -> StandardMaterial3D:
	if _shared_minor_tick_mat == null:
		_shared_minor_tick_mat = _unshaded_mat(Color(0.02, 0.015, 0.04, 0.86), 12)
		_shared_minor_tick_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return _shared_minor_tick_mat


static func _get_shared_major_tick_mat() -> StandardMaterial3D:
	if _shared_major_tick_mat == null:
		_shared_major_tick_mat = _unshaded_mat(Color(0.01, 0.008, 0.02, 0.98), 12)
		_shared_major_tick_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return _shared_major_tick_mat


static func _get_shared_status_bg_mat() -> StandardMaterial3D:
	if _shared_status_bg_mat == null:
		_shared_status_bg_mat = _unshaded_mat(Color(0.025, 0.018, 0.048, 0.97), 15)
		_shared_status_bg_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return _shared_status_bg_mat


func _ready() -> void:
	_refresh_theme_cache()
	if GameData != null and not GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.connect(_on_content_reloaded)


func _exit_tree() -> void:
	if _trail_tw != null and _trail_tw.is_valid():
		_trail_tw.kill()
	if GameData != null and GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.disconnect(_on_content_reloaded)


func _on_content_reloaded(_revision: int = -1) -> void:
	_refresh_theme_cache()
	_apply_cached_theme()


func _refresh_theme_cache() -> void:
	var cui: Dictionary = _combat_ui_cfg()
	_cfg_ally_col = Color(str(cui.get("allyHpColor", "#2563EB")))
	_cfg_enemy_col = Color(str(cui.get("enemyHpColor", "#DC2626")))
	_cfg_shield_col = Color(str(cui.get("shieldBarColor", "#F8FAFC")))
	_cfg_hp_tick_step = maxf(50.0, float(cui.get("hpTickStep", 250.0)))
	_cfg_show_skill_bars = bool(cui.get("showSkillBars", true))
	_cfg_show_status_icons = bool(cui.get("showStatusIcons", true))
	_cfg_loaded = true


func _apply_cached_theme() -> void:
	var c: Color = _cfg_ally_col if _side == 0 else _cfg_enemy_col
	if _fill_mat != null:
		_fill_mat.albedo_color = c
	if _medallion_mat != null:
		_medallion_mat.albedo_color = c.darkened(0.18)
	if _shield_mat != null:
		_shield_mat.albedo_color = _cfg_shield_col
	if _last_max_hp > 0.0 and absf(_cfg_hp_tick_step - _last_tick_step) > 0.5:
		_update_notch_ticks(_last_max_hp, _cfg_hp_tick_step)
	if _skill_pivot != null:
		var show_sk: bool = _cfg_show_skill_bars and (_star_count > 0)
		_skill_pivot.visible = show_sk
		_last_show_skill = show_sk
	if _status_row != null and _cfg_show_status_icons != _last_show_status_icons:
		_last_show_status_icons = _cfg_show_status_icons
		if not _cfg_show_status_icons:
			_status_row.visible = false
		else:
			_last_status_mask = -1


static func _combat_ui_cfg() -> Dictionary:
	if GameData == null:
		return {}
	var pres: Dictionary = GameData.presentation()
	var cui: Variant = pres.get("combatUi", {})
	return cui as Dictionary if cui is Dictionary else {}


static func _get_badge_font() -> Font:
	if not _font_checked:
		_font_checked = true
		var base_bold: Font = ThemeFactory.font_bold()
		if base_bold != null:
			var fv: FontVariation = FontVariation.new()
			fv.base_font = base_bold
			var sys_fb: SystemFont = SystemFont.new()
			sys_fb.allow_system_fallback = true
			fv.fallbacks = [sys_fb]
			_badge_font = fv
			_has_fire_emoji = _badge_font.has_char(0x1F525)
	return _badge_font


func setup(width: float = 1.1, height: float = 0.13, side: int = 0, show_stars: int = 0, p_role: String = "") -> void:
	bar_width = width
	bar_height = height
	role_id = p_role
	_side = side
	_star_count = show_stars
	if _trail_tw != null and _trail_tw.is_valid():
		_trail_tw.kill()
	_trail_tw = null
	_notch_ticks.clear()
	_status_pills.clear()
	_status_labels.clear()
	_status_bg_meshes.clear()
	_status_border_meshes.clear()
	_status_border_mats.clear()
	_last_status_mask = -1
	_last_max_hp = -1.0
	_last_tick_step = -1.0
	_last_hp_ratio = 1.0
	_last_raw_hp = -1.0
	_last_in_hp = -1.0
	_last_in_max_hp = -1.0
	_last_in_shield = -1.0
	_last_skill_ratio_in = -1.0
	_last_show_skill = false
	_was_skill_pulsing = false
	_trail_target = 1.0
	_trail_waiting = false
	for ch: Node in get_children():
		ch.queue_free()

	_refresh_theme_cache()
	var ally_col: Color = _cfg_ally_col
	var enemy_col: Color = _cfg_enemy_col
	var shield_col: Color = _cfg_shield_col
	var show_skill_cfg: bool = _cfg_show_skill_bars
	var unit_quad: QuadMesh = _get_shared_quad_mesh()

	var has_medallion: bool = (show_stars > 0)
	var has_skill_bar: bool = has_medallion and show_skill_cfg
	var total_bg_h: float = (bar_height + 0.095) if has_skill_bar else (bar_height + 0.05)
	var bg_y: float = -0.022 if has_skill_bar else 0.0

	# Metallic gold outer frame on 3-star sovereign units
	_gold_frame_mesh = MeshInstance3D.new()
	_gold_frame_mesh.name = "Star3GoldFrame"
	_gold_frame_mesh.mesh = unit_quad
	_gold_frame_mesh.scale = Vector3(bar_width + 0.12, total_bg_h + 0.055, 1.0)
	_gold_frame_mesh.position = Vector3(0.0, bg_y, -0.001)
	_gold_frame_mesh.visible = (show_stars >= 3)
	_gold_frame_mesh.material_override = _get_shared_gold_mat()
	add_child(_gold_frame_mesh)

	_bg_mesh = MeshInstance3D.new()
	_bg_mesh.mesh = unit_quad
	_bg_mesh.scale = Vector3(bar_width + 0.06, total_bg_h, 1.0)
	_bg_mesh.position = Vector3(0.0, bg_y, 0.0)
	_bg_mesh.material_override = _get_shared_bg_mat()
	add_child(_bg_mesh)

	_trail_pivot = Node3D.new()
	_trail_pivot.position = Vector3(-bar_width * 0.5, 0.0, 0.001)
	add_child(_trail_pivot)

	_trail_mesh = MeshInstance3D.new()
	_trail_mesh.mesh = unit_quad
	_trail_mesh.scale = Vector3(bar_width, bar_height, 1.0)
	_trail_mesh.position = Vector3(bar_width * 0.5, 0.0, 0.0)
	_trail_mesh.material_override = _get_shared_trail_mat()
	_trail_pivot.add_child(_trail_mesh)

	_fill_pivot = Node3D.new()
	_fill_pivot.position = Vector3(-bar_width * 0.5, 0.0, 0.002)
	add_child(_fill_pivot)

	_fill_mesh = MeshInstance3D.new()
	_fill_mesh.mesh = unit_quad
	_fill_mesh.scale = Vector3(bar_width, bar_height, 1.0)
	_fill_mesh.position = Vector3(bar_width * 0.5, 0.0, 0.0)
	_fill_mat = _unshaded_mat(ally_col if side == 0 else enemy_col, 10)
	_fill_mesh.material_override = _fill_mat
	_fill_pivot.add_child(_fill_mesh)

	_shield_pivot = Node3D.new()
	_shield_pivot.position = Vector3(-bar_width * 0.5, 0.0, 0.004)
	_shield_pivot.visible = false
	add_child(_shield_pivot)

	_shield_mesh = MeshInstance3D.new()
	_shield_mesh.mesh = unit_quad
	_shield_mesh.scale = Vector3(bar_width, bar_height * 0.92, 1.0)
	_shield_mesh.position = Vector3(bar_width * 0.5, 0.0, 0.0)
	_shield_mat = _unshaded_mat(shield_col, 11)
	_shield_mesh.material_override = _shield_mat
	_shield_pivot.add_child(_shield_mesh)

	# High-contrast minor half-ticks (0.62 * bar_height) & major full-height 1000-HP ticks
	_minor_tick_mat = _get_shared_minor_tick_mat()
	_major_tick_mat = _get_shared_major_tick_mat()
	for _ti: int in range(20):
		var tm: MeshInstance3D = MeshInstance3D.new()
		tm.mesh = unit_quad
		tm.visible = false
		tm.material_override = _minor_tick_mat
		add_child(tm)
		_notch_ticks.append(tm)

	if has_skill_bar:
		var sk_y: float = -bar_height * 0.5 - 0.032
		_skill_pivot = Node3D.new()
		_skill_pivot.position = Vector3(-bar_width * 0.5, sk_y, 0.003)
		add_child(_skill_pivot)

		_skill_mesh = MeshInstance3D.new()
		_skill_mesh.mesh = unit_quad
		_skill_mesh.scale = Vector3(bar_width, 0.038, 1.0)
		_skill_mesh.position = Vector3(bar_width * 0.5, 0.0, 0.0)
		_skill_mat = _unshaded_mat(COLOR_SKILL_CHARGE, 10)
		_skill_mesh.material_override = _skill_mat
		_skill_pivot.add_child(_skill_mesh)
	else:
		_skill_pivot = null
		_skill_mesh = null
		_skill_mat = null

	if has_medallion:
		var m_pos: Vector3 = Vector3(-bar_width * 0.5 - 0.15, 0.0, 0.006)
		_medallion_ring = MeshInstance3D.new()
		_medallion_ring.mesh = _get_shared_ring_sphere()
		_medallion_ring.scale = Vector3(1.0, 1.0, 0.08)
		_medallion_ring.position = m_pos
		var r_col: Color = CcIcons.role_color(role_id) if role_id != "" else Color("#FDE047")
		_medallion_ring.material_override = _unshaded_mat(Color("#FDE047") if show_stars >= 2 else r_col, 12)
		add_child(_medallion_ring)

		_medallion_disc = MeshInstance3D.new()
		_medallion_disc.mesh = _get_shared_disc_sphere()
		_medallion_disc.scale = Vector3(1.0, 1.0, 0.09)
		_medallion_disc.position = m_pos + Vector3(0.0, 0.0, 0.003)
		_medallion_mat = _unshaded_mat(ally_col.darkened(0.18) if side == 0 else enemy_col.darkened(0.18), 13)
		_medallion_disc.material_override = _medallion_mat
		add_child(_medallion_disc)

		_star_label = Label3D.new()
		_star_label.position = m_pos + Vector3(0.0, 0.0, 0.01)
		_star_label.font_size = 42
		_star_label.pixel_size = 0.0044
		_star_label.outline_size = 9
		_star_label.outline_modulate = Color("#09070F")
		_star_label.no_depth_test = true
		_star_label.render_priority = 14
		var bold_font: Font = ThemeFactory.font_bold()
		if bold_font != null:
			_star_label.font = bold_font
		add_child(_star_label)
		set_stars(show_stars)

		_build_status_badge_row()


func _build_status_badge_row() -> void:
	_status_row = Node3D.new()
	_status_row.name = "StatusBadgeRow"
	_status_row.position = Vector3(0.0, bar_height * 0.5 + 0.205, 0.008)
	add_child(_status_row)

	var use_font: Font = _get_badge_font()
	var unit_quad: QuadMesh = _get_shared_quad_mesh()
	var dark_bg_mat: StandardMaterial3D = _get_shared_status_bg_mat()

	for i: int in range(3):
		var slot: Node3D = Node3D.new()
		slot.visible = false
		_status_row.add_child(slot)
		_status_pills.append(slot)

		var border_mi: MeshInstance3D = MeshInstance3D.new()
		border_mi.mesh = unit_quad
		border_mi.scale = Vector3(0.82, 0.27, 1.0)
		var bmat: StandardMaterial3D = _unshaded_mat(Color("#38BDF8"), 14)
		bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		border_mi.material_override = bmat
		slot.add_child(border_mi)
		_status_border_meshes.append(border_mi)
		_status_border_mats.append(bmat)

		var bg_mi: MeshInstance3D = MeshInstance3D.new()
		bg_mi.mesh = unit_quad
		bg_mi.scale = Vector3(0.76, 0.22, 1.0)
		bg_mi.position = Vector3(0.0, 0.0, 0.001)
		bg_mi.material_override = dark_bg_mat
		slot.add_child(bg_mi)
		_status_bg_meshes.append(bg_mi)

		var lbl: Label3D = Label3D.new()
		lbl.position = Vector3(0.0, 0.0, 0.003)
		lbl.font_size = 36
		lbl.pixel_size = 0.0044
		lbl.outline_size = 10
		lbl.outline_modulate = Color("#05030A")
		lbl.no_depth_test = true
		lbl.render_priority = 16
		lbl.outline_render_priority = 15
		if use_font != null:
			lbl.font = use_font
		slot.add_child(lbl)
		_status_labels.append(lbl)


func update_statuses(
	is_frozen: bool,
	is_stunned: bool,
	is_burning: bool,
	is_weakened: bool,
	is_hasted: bool,
	has_shield: bool,
) -> void:
	if _status_row == null or _status_pills.is_empty():
		return
	if not _cfg_loaded:
		_refresh_theme_cache()
	var show_icons: bool = _cfg_show_status_icons
	var mask: int = (
		(1 if is_frozen else 0)
		| (2 if is_stunned else 0)
		| (4 if is_burning else 0)
		| (8 if is_weakened else 0)
		| (16 if is_hasted else 0)
		| (32 if has_shield else 0)
	)
	if mask == _last_status_mask and show_icons == _last_show_status_icons:
		return
	_last_status_mask = mask
	_last_show_status_icons = show_icons

	if not show_icons or mask == 0:
		_status_row.visible = false
		return

	_status_row.visible = true
	var entries: Array[Array] = []
	if is_frozen:
		entries.append(["❄ BĂNG", Color("#7DD3FC")])
	if is_stunned:
		entries.append(["⚡ CHOÁNG", Color("#FDE047")])
	if is_burning:
		entries.append(["🔥 CHÁY" if _has_fire_emoji else "✦ CHÁY", Color("#FB923C")])
	if is_weakened:
		entries.append(["⬇ SUY YẾU", Color("#C084FC")])
	if is_hasted:
		entries.append(["➤ TỐC", Color("#38BDF8")])
	if has_shield:
		entries.append(["⬡ KHIÊN", Color("#FDE68A")])

	var count: int = mini(entries.size(), _status_pills.size())
	var widths: Array[float] = []
	var total_w: float = 0.0
	var gap: float = 0.06
	for i: int in range(count):
		var txt: String = entries[i][0] as String
		var pw: float = clampf(float(txt.length()) * 0.092 + 0.18, 0.72, 1.06)
		widths.append(pw)
		total_w += pw
	if count > 1:
		total_w += gap * float(count - 1)

	var cursor_x: float = -total_w * 0.5
	for i: int in range(_status_pills.size()):
		if i < count:
			var pw: float = widths[i]
			var txt: String = entries[i][0] as String
			var col: Color = entries[i][1] as Color
			var slot: Node3D = _status_pills[i]
			slot.visible = true
			slot.position.x = cursor_x + pw * 0.5
			cursor_x += pw + gap
			_status_border_meshes[i].scale = Vector3(pw + 0.06, 0.27, 1.0)
			_status_bg_meshes[i].scale = Vector3(pw, 0.22, 1.0)
			_status_border_mats[i].albedo_color = Color(col.r, col.g, col.b, 0.96)
			_status_labels[i].text = txt
			_status_labels[i].modulate = col.lightened(0.28)
		else:
			_status_pills[i].visible = false


func _process(delta: float) -> void:
	var vp: Viewport = get_viewport()
	if vp != null:
		var cam: Camera3D = vp.get_camera_3d()
		if cam != null:
			global_basis = cam.global_basis
	if _skill_mesh != null and _skill_mat != null:
		if _skill_ratio >= 0.95:
			_was_skill_pulsing = true
			_pulse_t += delta * 8.5
			var p: float = 0.5 + 0.5 * sin(_pulse_t)
			_skill_mat.albedo_color = COLOR_SKILL_READY.lerp(COLOR_SKILL_WHITE, p * 0.65)
			_skill_mesh.scale.y = 0.038 * (1.0 + p * 0.35)
		elif _was_skill_pulsing:
			_was_skill_pulsing = false
			_skill_mat.albedo_color = COLOR_SKILL_CHARGE
			_skill_mesh.scale.y = 0.038


func set_team(side: int) -> void:
	_side = side
	if not _cfg_loaded:
		_refresh_theme_cache()
	var c: Color = _cfg_ally_col if side == 0 else _cfg_enemy_col
	if _fill_mat != null:
		_fill_mat.albedo_color = c
	if _medallion_mat != null:
		_medallion_mat.albedo_color = c.darkened(0.18)


func set_stars(star_count: int) -> void:
	_star_count = star_count
	if _gold_frame_mesh != null:
		_gold_frame_mesh.visible = (star_count >= 3)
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
	if not _cfg_loaded:
		_refresh_theme_cache()
	var show_sk: bool = _cfg_show_skill_bars and (_star_count > 0)
	var clamped_r: float = clampf(ratio, 0.0, 1.0)
	if show_sk == _last_show_skill and absf(clamped_r - _last_skill_ratio_in) <= 0.002:
		return
	_last_show_skill = show_sk
	_last_skill_ratio_in = clamped_r
	_skill_pivot.visible = show_sk
	if not show_sk:
		return
	_skill_ratio = clamped_r
	_skill_pivot.scale.x = maxf(0.02, _skill_ratio)
	if _skill_mat != null and _skill_ratio < 0.95 and _was_skill_pulsing:
		_was_skill_pulsing = false
		_skill_mat.albedo_color = COLOR_SKILL_CHARGE
		if _skill_mesh != null:
			_skill_mesh.scale.y = 0.038


func set_values(hp: float, max_hp: float, shield: float = 0.0) -> void:
	if _fill_pivot == null:
		return
	if absf(hp - _last_in_hp) <= 0.01 and absf(max_hp - _last_in_max_hp) <= 0.01 and absf(shield - _last_in_shield) <= 0.01:
		return
	_last_in_hp = hp
	_last_in_max_hp = max_hp
	_last_in_shield = shield
	if not _cfg_loaded:
		_refresh_theme_cache()

	var denom: float = maxf(1.0, max_hp)
	var clean_hp: float = maxf(0.0, hp)
	var clean_sh: float = maxf(0.0, shield)
	var eff_max: float = maxf(denom, clean_hp + clean_sh)

	var cfg_step: float = _cfg_hp_tick_step
	if absf(eff_max - _last_max_hp) > 1.0 or absf(cfg_step - _last_tick_step) > 0.5:
		_update_notch_ticks(eff_max, cfg_step)

	var hp_ratio: float = clampf(clean_hp / eff_max, 0.0, 1.0)
	_fill_pivot.scale.x = maxf(0.001, hp_ratio)
	_fill_pivot.visible = hp_ratio > 0.001

	var took_raw_dmg: bool = (_last_raw_hp > 0.0 and clean_hp < _last_raw_hp - 0.5)
	_last_raw_hp = clean_hp

	if _trail_pivot != null:
		if not took_raw_dmg or hp_ratio >= _last_hp_ratio or not is_inside_tree():
			if _trail_tw != null and _trail_tw.is_valid():
				_trail_tw.kill()
			_trail_tw = null
			_trail_waiting = false
			_trail_target = hp_ratio
			_trail_pivot.scale.x = maxf(0.001, hp_ratio)
			_trail_pivot.visible = hp_ratio > 0.001
		else:
			_trail_pivot.visible = true
			_trail_target = hp_ratio
			if _trail_tw == null or not _trail_tw.is_valid():
				_start_trail_tween(true)
			elif not _trail_waiting:
				_start_trail_tween(false)
	_last_hp_ratio = hp_ratio

	# Side-by-side Shield segment sitting cleanly right after HP without eating into full HP!
	if _shield_pivot != null:
		var sh_ratio: float = clampf(clean_sh / eff_max, 0.0, maxf(0.0, 1.0 - hp_ratio))
		if sh_ratio > 0.004:
			_shield_pivot.visible = true
			_shield_pivot.position.x = -bar_width * 0.5 + bar_width * hp_ratio
			_shield_pivot.scale.x = clampf(sh_ratio, 0.008, 1.0)
		else:
			_shield_pivot.visible = false


func _start_trail_tween(with_delay: bool) -> void:
	if _trail_tw != null and _trail_tw.is_valid():
		_trail_tw.kill()
	_trail_tw = create_tween()
	if with_delay:
		_trail_waiting = true
		_trail_tw.tween_interval(0.10)
		_trail_tw.tween_callback(func() -> void: _trail_waiting = false)
	_trail_tw.tween_property(_trail_pivot, "scale:x", maxf(0.001, _trail_target), 0.28).set_ease(Tween.EASE_OUT)
	_trail_tw.tween_callback(func() -> void:
		if _trail_pivot != null:
			_trail_pivot.visible = _trail_target > 0.001
	)


func _update_notch_ticks(eff_max: float, base_step: float) -> void:
	_last_max_hp = eff_max
	_last_tick_step = base_step
	if _notch_ticks.is_empty():
		return
	var major_step: float = base_step * 4.0
	var step_hp: float = major_step if (eff_max / base_step > float(_notch_ticks.size() + 1)) else base_step
	var idx: int = 0
	var mark: float = step_hp
	while mark < eff_max - 1.0 and idx < _notch_ticks.size():
		var frac: float = mark / eff_max
		var tick: MeshInstance3D = _notch_ticks[idx]
		tick.visible = true
		var is_major: bool = is_zero_approx(fmod(round(mark), round(major_step)))
		if is_major:
			tick.position = Vector3(-bar_width * 0.5 + frac * bar_width, 0.0, 0.005)
			tick.scale = Vector3(0.018 * 1.55, bar_height * 1.04, 1.0)
			tick.material_override = _major_tick_mat
		else:
			# Minor half-ticks (0.62 * bar_height) aligned from top edge
			tick.position = Vector3(-bar_width * 0.5 + frac * bar_width, bar_height * 0.19, 0.005)
			tick.scale = Vector3(0.018 * 0.95, bar_height * 0.62, 1.0)
			tick.material_override = _minor_tick_mat
		idx += 1
		mark += step_hp
	while idx < _notch_ticks.size():
		_notch_ticks[idx].visible = false
		idx += 1


static func _unshaded_mat(col: Color, prio: int) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mat.no_depth_test = true
	mat.render_priority = prio
	return mat
