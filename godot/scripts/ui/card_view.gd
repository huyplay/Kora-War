class_name CardView
extends PanelContainer
## Castle Crush / UI-baseline Hero & Spell Card with protruding 6-sided Mana Crystal, 4-tier Rarity Frames,
## Legendary Ruby Corner Facets, Grayscale+Sheen shader when unaffordable, and Copy Progress Bar.

signal tapped(cv: CardView)
signal long_pressed(cv: CardView)
signal swiped(card: CardView, dir: Vector2, velocity_px_s: float)

const ICON_SWAP := "res://assets/ui/icons/swap.svg"
const SHADER_PORTRAIT := "res://assets/shaders/ui/card_portrait.gdshader"
const SHADER_SHINE := "res://assets/shaders/ui/shine_sweep.gdshader"

var card_id: String = ""
var card_uid: int = -1
var cost: int = 0
var is_spell: bool = false
var is_mini: bool = false
var battle_hand_mode: bool = false
var enable_touch_tilt: bool = true
var swipe_axes_mask: Vector2 = Vector2.ZERO

var _is_flip_clone: bool = false
var _flip_animator: CardFlipAnimator = null
var _last_hide_name: bool = false
var _current_marker: String = ""
var _cooldown_ratio: float = 0.0

var _portrait_rect: TextureRect
var _portrait_mat: ShaderMaterial
var _spell_art: CcSpellArt
var _root_box: Control
var _shine_rect: ColorRect
var _shine_mat: ShaderMaterial
var _name_bg: ColorRect
var _name_label: Label
var _mana_crystal: CcManaCrystal
var _cooldown_mask: ColorRect
var _frame_overlay: Control
var _sp_badge: Control = null
var _marker_layer: Control
var _merge_hint_layer: Control
var _merge_hint_star: int = 0
var _border_col: Color = Color("#D4AF37")
var _trait_col: Color = Color("#CBD5E1")
var _bg_col: Color = Color("#161321")
var _affordable: bool = true
var _affordable_initialized: bool = false
var _selected_lift: bool = false
var _rarity_tier: int = 1 # 1=Common, 2=Rare, 3=Epic, 4=Legendary
var _showcase_foil: bool = false
var _unlock_pop_tw: Tween = null
var _swap_lift_tw: Tween = null

var _interactive: bool = false
var _pressing: bool = false
var _hold_sec: float = 0.0
var _long_fired: bool = false
var _tap_cancelled: bool = false
var _swipe_fired: bool = false
var _press_pos: Vector2 = Vector2.ZERO
var _press_global_pos: Vector2 = Vector2.ZERO
var _cur_pointer_global_pos: Vector2 = Vector2.ZERO
var _press_viewport_mouse_pos: Vector2 = Vector2.ZERO
var _press_card_global_origin: Vector2 = Vector2.ZERO
var _press_msec: int = 0
var _touch_tilting: bool = false
var _cur_tilt_x: float = 0.0
var _cur_tilt_y: float = 0.0
var _target_tilt_x: float = 0.0
var _target_tilt_y: float = 0.0
var _tilt_release_tw: Tween = null


func _ready() -> void:
	if Portraits != null and not Portraits.portrait_ready.is_connected(_on_portrait_ready):
		Portraits.portrait_ready.connect(_on_portrait_ready)
	if GameData != null and GameData.has_signal("content_reloaded") and not GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.connect(_on_content_reloaded)


func _exit_tree() -> void:
	if _unlock_pop_tw != null and _unlock_pop_tw.is_valid():
		_unlock_pop_tw.kill()
	_unlock_pop_tw = null
	if _swap_lift_tw != null and _swap_lift_tw.is_valid():
		_swap_lift_tw.kill()
	_swap_lift_tw = null
	if _tilt_release_tw != null and _tilt_release_tw.is_valid():
		_tilt_release_tw.kill()
	_tilt_release_tw = null
	if has_meta(&"_uifx_flip_tw"):
		var ext_tw: Variant = get_meta(&"_uifx_flip_tw")
		if ext_tw is Tween and (ext_tw as Tween).is_valid():
			(ext_tw as Tween).kill()
	if Portraits != null and Portraits.portrait_ready.is_connected(_on_portrait_ready):
		Portraits.portrait_ready.disconnect(_on_portrait_ready)
	if GameData != null and GameData.has_signal("content_reloaded") and GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.disconnect(_on_content_reloaded)


static func _resolve_spell_data(p_spell_id: String) -> Dictionary:
	if GameData == null:
		return {}
	var sp: Dictionary = GameData.arena_spell(p_spell_id) if GameData.has_method("arena_spell") else {}
	if sp.is_empty() and GameData.has_method("get_spell"):
		sp = GameData.get_spell(p_spell_id)
	return sp


static func _apply_portrait_shader_params(pmat: ShaderMaterial, hero_id: String, fallback_aura: Color) -> void:
	if pmat == null:
		return
	pmat.set_shader_parameter("aura_color", fallback_aura)
	if Portraits != null and Portraits.has_method("apply_portrait_shader_params"):
		Portraits.call("apply_portrait_shader_params", pmat, hero_id)
	elif GameData != null:
		var juice: Dictionary = GameData.presentation().get("juice", {}) as Dictionary
		var origin_tint: float = clampf(float(juice.get("portraitOriginTintStrength", 0.72)), 0.0, 2.0)
		var vig: float = clampf(float(juice.get("portraitBackdropVignette", 0.48)), 0.0, 1.0)
		pmat.set_shader_parameter("origin_tint_strength", origin_tint)
		pmat.set_shader_parameter("backdrop_vignette", vig)
		pmat.set_shader_parameter("vignette_strength", vig)


func _on_content_reloaded(_revision: int = 0) -> void:
	if card_id == "" or _root_box == null or not is_instance_valid(_root_box):
		return
	var display_name: String = card_id
	if is_spell:
		var sp: Dictionary = _resolve_spell_data(card_id)
		cost = int(sp.get("cost", cost))
		display_name = str(sp.get("name", card_id))
		var sc: Color = CcSpellArt.parse_color_value(sp.get("color", "#38BDF8"), Color("#38BDF8"))
		_trait_col = sc
		_bg_col = sc.darkened(0.66)
		_bg_col.a = 0.98
	else:
		var h: Dictionary = GameData.get_hero(card_id) if GameData != null else {}
		cost = int(h.get("cost", cost))
		display_name = str(h.get("name", card_id))
		var org: Dictionary = (GameData.traits_origins.get(str(h.get("origin", "")), {}) as Dictionary) if GameData != null else {}
		_trait_col = CcSpellArt.parse_color_value(org.get("color", "#38BDF8"), Color("#38BDF8"))
		_bg_col = _trait_col.darkened(0.76)
		_bg_col.a = 0.98
	_rarity_tier = rarity_for_cost(cost)
	_border_col = border_for_rarity(_rarity_tier)

	if _name_label != null and is_instance_valid(_name_label):
		_name_label.text = display_name
	if _mana_crystal != null and is_instance_valid(_mana_crystal):
		_mana_crystal.set_state(cost, _affordable, false)
	if _portrait_mat != null:
		_apply_portrait_shader_params(_portrait_mat, card_id, _trait_col)
		_portrait_mat.set_shader_parameter("desaturate", 0.0 if _affordable else 1.0)
	if not is_spell and _portrait_rect != null and is_instance_valid(_portrait_rect) and Portraits != null:
		_portrait_rect.texture = Portraits.get_portrait(card_id)
	if _spell_art != null and is_instance_valid(_spell_art):
		_spell_art.queue_redraw()
	if _frame_overlay != null and is_instance_valid(_frame_overlay):
		_frame_overlay.queue_redraw()
	if _sp_badge != null and is_instance_valid(_sp_badge):
		_sp_badge.queue_redraw()

	var active_b: Color = Color("#FDE047") if _selected_lift else (_border_col if _affordable else Color("#64748B"))
	var active_bg: Color = _bg_col if _affordable else Color("#1E222D")
	var sb: StyleBoxFlat = _make_panel_style(active_b, active_bg)
	if _selected_lift:
		sb.set_border_width_all(4)
		if not _is_flip_clone:
			sb.shadow_color = Color(0.98, 0.82, 0.18, 0.65)
			sb.shadow_size = 10
	add_theme_stylebox_override("panel", sb)
	_apply_shine_state()
	_notify_flip_front_dirty()
	_set_flip_juice_cache(0.0, 0.0)


func setup(
	p_card_id: String,
	p_uid: int = -1,
	p_mini: bool = false,
	p_size: Vector2 = Vector2.ZERO,
	p_hide_name: bool = false,
) -> void:
	card_id = p_card_id
	card_uid = p_uid
	_last_hide_name = p_hide_name
	var target_size: Vector2 = p_size if p_size != Vector2.ZERO else (Vector2(64.0, 84.0) if p_mini else Vector2(114.0, 148.0))
	is_mini = p_mini or target_size.x < 92.0
	is_spell = DrawDeck.is_spell_id(card_id)
	var hide_name: bool = p_hide_name or battle_hand_mode or target_size.y <= 64.0

	custom_minimum_size = target_size
	if not _interactive:
		mouse_filter = Control.MOUSE_FILTER_IGNORE if _is_flip_clone else Control.MOUSE_FILTER_STOP
	pivot_offset = custom_minimum_size * 0.5

	for ch: Node in get_children():
		if _flip_animator != null and ch == _flip_animator:
			continue
		ch.queue_free()
	_portrait_rect = null
	_portrait_mat = null
	_spell_art = null
	_sp_badge = null
	_root_box = null
	_shine_rect = null
	_shine_mat = null
	_name_bg = null
	_name_label = null
	_mana_crystal = null
	_cooldown_mask = null
	_frame_overlay = null
	_marker_layer = null
	_merge_hint_layer = null
	_merge_hint_star = 0
	_current_marker = ""
	_cooldown_ratio = 0.0
	_affordable = true
	_affordable_initialized = false
	_selected_lift = false
	_showcase_foil = false

	var display_name: String = card_id
	var trait_col: Color = Color("#CBD5E1")
	var role_id: String = ""

	if is_spell:
		var sp: Dictionary = _resolve_spell_data(card_id)
		cost = int(sp.get("cost", 2))
		display_name = str(sp.get("name", card_id))
		var sc: Color = CcSpellArt.parse_color_value(sp.get("color", "#38BDF8"), Color("#38BDF8"))
		_bg_col = sc.darkened(0.66)
		_bg_col.a = 0.98
		trait_col = sc
	else:
		var h: Dictionary = GameData.get_hero(card_id) if GameData != null else {}
		cost = int(h.get("cost", 2))
		display_name = str(h.get("name", card_id))
		role_id = str(h.get("role", "vanguard"))
		var org: Dictionary = (GameData.traits_origins.get(str(h.get("origin", "")), {}) as Dictionary) if GameData != null else {}
		trait_col = CcSpellArt.parse_color_value(org.get("color", "#38BDF8"), Color("#38BDF8"))
		_bg_col = trait_col.darkened(0.76)
		_bg_col.a = 0.98

	_trait_col = trait_col
	_rarity_tier = rarity_for_cost(cost)
	_border_col = border_for_rarity(_rarity_tier)
	add_theme_stylebox_override("panel", _make_panel_style(_border_col, _bg_col))

	var root_box: Control = Control.new()
	_root_box = root_box
	root_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_box)

	# Portrait / Painted Spell Illustration
	if is_spell:
		_spell_art = CcSpellArt.new(card_id)
		_spell_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_spell_art.offset_bottom = (-1.0 if hide_name else -22.0) if not is_mini else (-1.0 if hide_name else -13.0)
		root_box.add_child(_spell_art)
	else:
		_portrait_rect = TextureRect.new()
		_portrait_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_portrait_rect.offset_bottom = (-1.0 if hide_name else -22.0) if not is_mini else (-1.0 if hide_name else -13.0)
		if ResourceLoader.exists(SHADER_PORTRAIT):
			var sh: Shader = load(SHADER_PORTRAIT) as Shader
			if sh != null:
				_portrait_mat = ShaderMaterial.new()
				_portrait_mat.shader = sh
				_portrait_mat.set_shader_parameter("desaturate", 0.0)
				_portrait_mat.set_shader_parameter("sheen_strength", 0.22)
				_apply_portrait_shader_params(_portrait_mat, card_id, trait_col)
				_portrait_rect.material = _portrait_mat
		if Portraits != null:
			_portrait_rect.texture = Portraits.get_portrait(card_id)
		root_box.add_child(_portrait_rect)

	if not hide_name:
		_name_bg = ColorRect.new()
		_name_bg.color = Color("#0E0B16DF")
		_name_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_name_bg.anchor_top = 1.0
		_name_bg.anchor_right = 1.0
		_name_bg.anchor_bottom = 1.0
		_name_bg.offset_top = -17.0 if is_mini else -26.0
		_name_bg.z_index = 2
		root_box.add_child(_name_bg)

		_name_label = Label.new()
		_name_label.text = display_name
		_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_name_label.clip_text = true
		_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_name_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var pad_x: float = 8.0 if (not is_mini and _rarity_tier >= 3) else 3.0
		_name_label.offset_left = pad_x
		_name_label.offset_right = -pad_x
		if not is_mini and _rarity_tier >= 3:
			_name_label.offset_top = 4.0
		var name_fs: int = 13
		if is_mini:
			name_fs = 9 if target_size.x < 68.0 else 10
		_name_label.add_theme_font_size_override("font_size", name_fs)
		if ThemeFactory.font_bold() != null:
			_name_label.add_theme_font_override("font", ThemeFactory.font_bold())
		_name_bg.add_child(_name_label)

	# Custom 3D Prestige Rarity Frame Ornaments (z_index = 4: above _name_bg & _marker_layer, below z_index = 5 top badges!)
	var fo: Control = Control.new()
	_frame_overlay = fo
	fo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fo.z_index = 4
	var spell_cap: bool = is_spell
	var has_name_cap: bool = not hide_name
	var name_h_cap: float = (17.0 if is_mini else 26.0) if not hide_name else 0.0
	var mini_cap: bool = is_mini
	fo.draw.connect(func() -> void:
		var s: Vector2 = fo.size
		if s.x <= 8.0 or s.y <= 8.0:
			return
		var tier_cap: int = _rarity_tier
		var bcol_cap: Color = _border_col
		var trait_cap: Color = _trait_col
		var horizon_y: float = (s.y - name_h_cap) if has_name_cap else (s.y - 4.5)
		# Diagonal upper-left crystal glass sheen across portrait
		if s.x >= 56.0:
			fo.draw_colored_polygon(PackedVector2Array([
				Vector2(3.0, 3.0),
				Vector2(s.x * 0.62, 3.0),
				Vector2(3.0, minf(horizon_y - 2.0, s.y * 0.44)),
			]), Color(1.0, 1.0, 1.0, 0.09))
		# Inner shadow groove + bright metallic inner bevel
		fo.draw_rect(Rect2(Vector2(2.0, 2.0), s - Vector2(4.0, 4.0)), Color(0, 0, 0, 0.55), false, 2.0)
		fo.draw_rect(Rect2(Vector2(0.5, 0.5), s - Vector2(1.0, 1.0)), bcol_cap.lightened(0.32), false, 1.4)
		if spell_cap and s.x >= 56.0:
			# Castle Crush Arcane Scroll / Crest inner filigree
			var arc_col: Color = trait_cap.lightened(0.35)
			arc_col.a = 0.56
			var gold_hair: Color = Color(0.99, 0.90, 0.54, 0.42)
			fo.draw_rect(Rect2(Vector2(4.5, 4.5), Vector2(s.x - 9.0, maxf(12.0, horizon_y - 7.0))), arc_col, false, 1.3)
			fo.draw_rect(Rect2(Vector2(6.5, 6.5), Vector2(s.x - 13.0, maxf(8.0, horizon_y - 11.0))), gold_hair, false, 1.0)
			var cx_sp: float = s.x * 0.5
			fo.draw_arc(Vector2(cx_sp, 10.0), minf(18.0, s.x * 0.22), 0.15, PI - 0.15, 16, gold_hair, 1.4, true)
			fo.draw_arc(Vector2(cx_sp, horizon_y - 8.0), minf(18.0, s.x * 0.22), PI + 0.15, TAU - 0.15, 16, gold_hair, 1.4, true)

		if tier_cap >= 4 and s.x >= 56.0:
			# LEGENDARY (cost >= 5):
			# 1. Shoulder Filigree Wing-Scroll Spurs (y = 30..44, completely clear of top badges!)
			if not mini_cap and s.y >= 82.0:
				for side_s: float in [-1.0, 1.0]:
					var rx: float = 0.0 if side_s < 0.0 else s.x
					var dir_in: float = 1.0 if side_s < 0.0 else -1.0
					var spur: PackedVector2Array = PackedVector2Array([
						Vector2(rx, 30.0),
						Vector2(rx + dir_in * 8.2, 33.5),
						Vector2(rx + dir_in * 5.2, 37.5),
						Vector2(rx + dir_in * 7.0, 40.5),
						Vector2(rx, 44.0),
					])
					fo.draw_colored_polygon(CcDraw.shift_poly(spur, Vector2(0.0, 1.6)), Color(0, 0, 0, 0.58))
					CcDraw.draw_grad_poly(fo, spur, Color("#FEF9C3"), Color("#B45309"))
					fo.draw_line(spur[0], spur[1], Color("#FFFFFF"), 1.3, true)
					fo.draw_polyline(CcDraw.close_polyline(spur), Color("#09070F"), 1.3, true)
					fo.draw_circle(Vector2(rx + dir_in * 3.4, 36.6), 1.4, Color("#EF4444"))

			# 2. Forged Dragon-Gold Nameplate Horizon Bar + 7px 3D Faceted Solar Gem Crown
			var cx_leg: float = s.x * 0.5
			if has_name_cap:
				fo.draw_line(Vector2(3.0, horizon_y + 1.2), Vector2(s.x - 3.0, horizon_y + 1.2), Color(0, 0, 0, 0.65), 2.2)
				fo.draw_line(Vector2(3.0, horizon_y), Vector2(s.x - 3.0, horizon_y), Color("#B45309"), 2.4)
				fo.draw_line(Vector2(4.0, horizon_y - 0.7), Vector2(s.x - 4.0, horizon_y - 0.7), Color("#FEF08A"), 1.2)
			var solar_c: Vector2 = Vector2(cx_leg, (horizon_y - (1.2 if mini_cap else 2.2)) if has_name_cap else (s.y - 5.5))
			var wing_w: float = 10.0 if mini_cap else 14.5
			var bezel_h: float = 4.1 if mini_cap else 5.5
			var collar: PackedVector2Array = PackedVector2Array([
				solar_c + Vector2(-wing_w, 0.0),
				solar_c + Vector2(-bezel_h, -bezel_h * 0.82),
				solar_c + Vector2(0.0, -bezel_h * 1.05),
				solar_c + Vector2(bezel_h, -bezel_h * 0.82),
				solar_c + Vector2(wing_w, 0.0),
				solar_c + Vector2(bezel_h, bezel_h * 0.82),
				solar_c + Vector2(0.0, bezel_h * 1.05),
				solar_c + Vector2(-bezel_h, bezel_h * 0.82),
			])
			fo.draw_colored_polygon(CcDraw.shift_poly(collar, Vector2(0.0, 1.6)), Color(0, 0, 0, 0.58))
			CcDraw.draw_grad_poly(fo, collar, Color("#FEF9C3"), Color("#92400E"))
			fo.draw_polyline(CcDraw.close_polyline(collar), Color("#09070F"), 1.3, true)
			# 3D Faceted Solar Gem perched cleanly above nameplate text
			CcDraw.draw_gem_3d(fo, solar_c, 2.6 if mini_cap else 3.4, Color("#F97316"))
			fo.draw_circle(solar_c + Vector2(-0.6, -0.7), 1.0, Color("#FFFBEB"))

			# 3. Forged Dragon-Gold Bottom Corner Clasps + Faceted Ruby Gems (both bottom corners)
			var cl: float = minf(13.5 if mini_cap else 19.5, s.x * 0.18)
			var arm_t: float = 4.6 if mini_cap else 6.6
			for side_c: float in [-1.0, 1.0]:
				var bx: float = 0.0 if side_c < 0.0 else s.x
				var dx: float = 1.0 if side_c < 0.0 else -1.0
				var clasp: PackedVector2Array = PackedVector2Array([
					Vector2(bx, s.y - cl),
					Vector2(bx + dx * arm_t, s.y - cl + 2.4),
					Vector2(bx + dx * (arm_t + 2.2), s.y - arm_t - 2.2),
					Vector2(bx + dx * (cl - 2.4), s.y - arm_t),
					Vector2(bx + dx * cl, s.y),
					Vector2(bx, s.y),
				])
				fo.draw_colored_polygon(CcDraw.shift_poly(clasp, Vector2(0.0, -0.8)), Color(0, 0, 0, 0.55))
				CcDraw.draw_grad_poly(fo, clasp, Color("#FEF08A"), Color("#92400E"))
				fo.draw_line(clasp[1], clasp[2], Color("#FFFBEB"), 1.2, true)
				fo.draw_line(clasp[2], clasp[3], Color("#FFFBEB"), 1.2, true)
				fo.draw_polyline(CcDraw.close_polyline(clasp), Color("#09070F"), 1.3, true)
				var ruby_pos: Vector2 = Vector2(bx + dx * (4.4 if mini_cap else 6.0), s.y - (4.4 if mini_cap else 6.0))
				CcDraw.draw_gem_3d(fo, ruby_pos, 2.8 if mini_cap else 3.9, Color("#EF4444"))

		elif tier_cap == 3 and s.x >= 56.0:
			# EPIC (cost == 4):
			# 1. Badge-clear Mid-Rail Chevrons on Left & Right vertical rails (y = 33..43)
			if not mini_cap and s.y >= 82.0:
				for side_e: float in [-1.0, 1.0]:
					var ex: float = 0.0 if side_e < 0.0 else s.x
					var edin: float = 1.0 if side_e < 0.0 else -1.0
					var chev: PackedVector2Array = PackedVector2Array([
						Vector2(ex, 33.0),
						Vector2(ex + edin * 6.4, 38.0),
						Vector2(ex, 43.0),
					])
					fo.draw_colored_polygon(CcDraw.shift_poly(chev, Vector2(0.0, 1.4)), Color(0, 0, 0, 0.52))
					CcDraw.draw_grad_poly(fo, chev, Color("#F8FAFC"), Color("#7E22CE"))
					fo.draw_line(chev[0], chev[1], Color("#FAE8FF"), 1.2, true)
					fo.draw_polyline(CcDraw.close_polyline(chev), Color("#09070F"), 1.2, true)

			# 2. Silver-Amethyst Horizon Line + 5px Amethyst Nameplate Diamond
			var cx_ep: float = s.x * 0.5
			if has_name_cap:
				fo.draw_line(Vector2(3.0, horizon_y + 1.0), Vector2(s.x - 3.0, horizon_y + 1.0), Color(0, 0, 0, 0.58), 1.8)
				fo.draw_line(Vector2(3.0, horizon_y), Vector2(s.x - 3.0, horizon_y), Color("#A855F7"), 1.8)
				fo.draw_line(Vector2(6.0, horizon_y - 0.6), Vector2(s.x - 6.0, horizon_y - 0.6), Color("#F5D0FE"), 1.0)
			var dia_c: Vector2 = Vector2(cx_ep, (horizon_y - (1.2 if mini_cap else 2.2)) if has_name_cap else (s.y - 5.0))
			var dr: float = 2.4 if mini_cap else 3.2
			var bezel_d: PackedVector2Array = PackedVector2Array([
				dia_c + Vector2(0.0, -dr - 1.5),
				dia_c + Vector2(dr + 2.2, 0.0),
				dia_c + Vector2(0.0, dr + 1.5),
				dia_c + Vector2(-dr - 2.2, 0.0),
			])
			CcDraw.draw_grad_poly(fo, bezel_d, Color("#F8FAFC"), Color("#64748B"))
			fo.draw_polyline(CcDraw.close_polyline(bezel_d), Color("#09070F"), 1.2, true)
			# 5px Faceted Amethyst Diamond
			var amy_pts: PackedVector2Array = PackedVector2Array([
				dia_c + Vector2(0.0, -dr),
				dia_c + Vector2(dr, 0.0),
				dia_c + Vector2(0.0, dr),
				dia_c + Vector2(-dr, 0.0),
			])
			fo.draw_colored_polygon(PackedVector2Array([dia_c, amy_pts[3], amy_pts[0]]), Color("#FAE8FF"))
			fo.draw_colored_polygon(PackedVector2Array([dia_c, amy_pts[0], amy_pts[1]]), Color("#E879F9"))
			fo.draw_colored_polygon(PackedVector2Array([dia_c, amy_pts[1], amy_pts[2]]), Color("#6B21A8"))
			fo.draw_colored_polygon(PackedVector2Array([dia_c, amy_pts[2], amy_pts[3]]), Color("#9333EA"))
			fo.draw_polyline(CcDraw.close_polyline(amy_pts), Color("#09070F"), 1.1, true)

			# 3. Silver-Amethyst Bottom Corner Clasps
			var ecl: float = minf(11.5 if mini_cap else 15.5, s.x * 0.15)
			var earm: float = 4.0 if mini_cap else 5.2
			for side_ec: float in [-1.0, 1.0]:
				var ebx: float = 0.0 if side_ec < 0.0 else s.x
				var edx: float = 1.0 if side_ec < 0.0 else -1.0
				var eclasp: PackedVector2Array = PackedVector2Array([
					Vector2(ebx, s.y - ecl),
					Vector2(ebx + edx * earm, s.y - ecl + 2.0),
					Vector2(ebx + edx * (earm + 1.6), s.y - earm - 1.6),
					Vector2(ebx + edx * (ecl - 2.0), s.y - earm),
					Vector2(ebx + edx * ecl, s.y),
					Vector2(ebx, s.y),
				])
				CcDraw.draw_grad_poly(fo, eclasp, Color("#F8FAFC"), Color("#64748B"))
				fo.draw_line(eclasp[1], eclasp[2], Color("#FFFFFF"), 1.1, true)
				fo.draw_polyline(CcDraw.close_polyline(eclasp), Color("#09070F"), 1.2, true)
				var amy_pos: Vector2 = Vector2(ebx + edx * (3.8 if mini_cap else 4.9), s.y - (3.8 if mini_cap else 4.9))
				CcDraw.draw_gem_3d(fo, amy_pos, 2.2 if mini_cap else 3.0, Color("#D946EF"))

		elif tier_cap == 2 and s.x >= 56.0:
			# RARE (cost == 3): Burnished Gold Bottom Rivets + Gold Nameplate Hairline
			if has_name_cap:
				fo.draw_line(Vector2(3.0, horizon_y + 1.0), Vector2(s.x - 3.0, horizon_y + 1.0), Color(0, 0, 0, 0.55), 1.6)
				fo.draw_line(Vector2(3.0, horizon_y), Vector2(s.x - 3.0, horizon_y), Color("#D97706"), 1.6)
				fo.draw_line(Vector2(s.x * 0.22, horizon_y - 0.5), Vector2(s.x * 0.78, horizon_y - 0.5), Color("#FEF08A"), 1.0)
			var riv_off: float = 5.2 if mini_cap else 6.4
			var riv_r: float = 2.2 if mini_cap else 2.8
			CcDraw.draw_rivet(fo, Vector2(riv_off, s.y - riv_off), riv_r, true)
			CcDraw.draw_rivet(fo, Vector2(s.x - riv_off, s.y - riv_off), riv_r, true)
	)
	root_box.add_child(fo)

	_apply_shine_state()

	_cooldown_mask = ColorRect.new()
	_cooldown_mask.color = Color(0.04, 0.03, 0.08, 0.74)
	_cooldown_mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cooldown_mask.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_cooldown_mask.anchor_bottom = 0.0
	_cooldown_mask.visible = false
	_cooldown_mask.z_index = 3
	root_box.add_child(_cooldown_mask)

	_marker_layer = Control.new()
	_marker_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_marker_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker_layer.z_index = 3
	root_box.add_child(_marker_layer)

	_merge_hint_layer = Control.new()
	_merge_hint_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_merge_hint_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_merge_hint_layer.z_index = 6
	root_box.add_child(_merge_hint_layer)

	# Protruding Top-Left 6-Sided Mana Crystal Badge (exact UI-baseline anatomy!)
	_mana_crystal = CcManaCrystal.new(cost, true)
	var hex_sz: float = 24.0 if is_mini else 36.0
	_mana_crystal.font_px = 12 if is_mini else 19
	_mana_crystal.size = Vector2(hex_sz, hex_sz)
	_mana_crystal.position = Vector2(-4.0 if is_mini else -7.0, -4.0 if is_mini else -7.0)
	_mana_crystal.z_index = 5
	root_box.add_child(_mana_crystal)

	# Top-Right 3D Combat Archetype Badge or Arcane Spell Emblem Badge
	if is_spell and not is_mini:
		var sp_badge: Control = Control.new()
		_sp_badge = sp_badge
		sp_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		sp_badge.offset_left = -26.0
		sp_badge.offset_right = -2.0
		sp_badge.offset_top = 2.0
		sp_badge.offset_bottom = 26.0
		sp_badge.z_index = 5
		sp_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sp_badge.draw.connect(func() -> void:
			var br: Rect2 = Rect2(Vector2.ZERO, sp_badge.size)
			CcDraw.draw_beveled_octagon(
				sp_badge,
				br,
				5.0,
				Color("#1E1B4B"),
				_trait_col.lightened(0.35),
				Color("#09070F"),
				Color("#FACC15"),
				1.6,
			)
			var sc: Vector2 = br.get_center()
			var star_pts: PackedVector2Array = PackedVector2Array([
				sc + Vector2(0.0, -7.2),
				sc + Vector2(2.1, -2.1),
				sc + Vector2(7.2, 0.0),
				sc + Vector2(2.1, 2.1),
				sc + Vector2(0.0, 7.2),
				sc + Vector2(-2.1, 2.1),
				sc + Vector2(-7.2, 0.0),
				sc + Vector2(-2.1, -2.1),
			])
			sp_badge.draw_colored_polygon(star_pts, Color("#FEF08A"))
			sp_badge.draw_polyline(CcDraw.close_polyline(star_pts), Color("#09070F"), 1.2, true)
			sp_badge.draw_circle(sc, 1.8, Color("#FFFFFF"))
		)
		root_box.add_child(sp_badge)
	elif not is_spell and not is_mini and role_id != "":
		var role_badge: Control = CcIcons.make_control("role", role_id, Vector2(24.0, 24.0), true)
		role_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		role_badge.offset_left = -26.0
		role_badge.offset_right = -2.0
		role_badge.offset_top = 2.0
		role_badge.offset_bottom = 26.0
		role_badge.z_index = 5
		root_box.add_child(role_badge)

	if not _is_flip_clone and _flip_animator != null and is_instance_valid(_flip_animator):
		move_child(_flip_animator, -1)
		_flip_animator.mark_front_dirty()
	_sync_2d_visibility_for_flip()


func set_battle_hand_mode(on: bool) -> void:
	battle_hand_mode = on


func set_showcase_foil(on: bool) -> void:
	if _showcase_foil == on:
		return
	_showcase_foil = on
	_apply_shine_state()
	_notify_flip_front_dirty()


func set_selected_lift(on: bool) -> void:
	if _selected_lift == on:
		return
	_selected_lift = on
	if not _is_flip_clone:
		offset_transform_enabled = true
		offset_transform_position = Vector2(0.0, -18.0 if on else 0.0)
		offset_transform_scale = Vector2(1.06, 1.06) if on else Vector2.ONE
	var active_border: Color = Color("#FDE047") if on else _border_col
	var sb: StyleBoxFlat = _make_panel_style(active_border, _bg_col)
	if on:
		sb.set_border_width_all(4)
		if not _is_flip_clone:
			sb.shadow_color = Color(0.98, 0.82, 0.18, 0.65)
			sb.shadow_size = 10
	add_theme_stylebox_override("panel", sb)
	_notify_flip_front_dirty()


func set_interactive(on: bool) -> void:
	if _is_flip_clone:
		_interactive = false
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return
	_interactive = on
	mouse_filter = Control.MOUSE_FILTER_PASS if on else Control.MOUSE_FILTER_STOP
	if not on and _pressing:
		_pressing = false
		_release_touch_tilt()
	_pressing = false


func set_flip_3d(
	progress: float,
	p_tilt_x: float = 0.0,
	p_tilt_y: float = 0.0,
	dir: float = 1.0,
	axis: float = 0.0,
	red_back: bool = false,
) -> void:
	if _is_flip_clone:
		return
	if _tilt_release_tw != null and _tilt_release_tw.is_valid():
		_tilt_release_tw.kill()
	_tilt_release_tw = null
	_touch_tilting = false
	_cur_tilt_x = 0.0
	_cur_tilt_y = 0.0
	_apply_flip_internal(progress, p_tilt_x, p_tilt_y, dir, axis, red_back)


func reset_flip_3d() -> void:
	if _is_flip_clone:
		return
	if _tilt_release_tw != null and _tilt_release_tw.is_valid():
		_tilt_release_tw.kill()
	_tilt_release_tw = null
	_touch_tilting = false
	_cur_tilt_x = 0.0
	_cur_tilt_y = 0.0
	_target_tilt_x = 0.0
	_target_tilt_y = 0.0
	if _flip_animator != null and is_instance_valid(_flip_animator):
		_flip_animator.reset_flip()
	_sync_2d_visibility_for_flip()


func get_flip_progress() -> float:
	if _flip_animator != null and is_instance_valid(_flip_animator):
		return _flip_animator.get_progress()
	return 1.0


func is_flip_quad_visible() -> bool:
	if _flip_animator != null and is_instance_valid(_flip_animator):
		return _flip_animator.is_quad_visible()
	return false


func _set_flip_juice_cache(_persp: float, _foil: float) -> void:
	if _flip_animator != null and is_instance_valid(_flip_animator) and _flip_animator.is_quad_visible():
		_flip_animator.apply_flip(
			_flip_animator.get_progress(),
			_flip_animator._tilt_x,
			_flip_animator._tilt_y,
			_flip_animator._flip_dir,
			_flip_animator._flip_axis,
			_flip_animator._red_back,
		)


func _ensure_flip_animator() -> CardFlipAnimator:
	if _is_flip_clone:
		return null
	if _flip_animator == null or not is_instance_valid(_flip_animator):
		_flip_animator = CardFlipAnimator.new()
		_flip_animator.setup_host(self)
		add_child(_flip_animator)
	return _flip_animator


func _apply_flip_internal(
	progress: float,
	p_tilt_x: float,
	p_tilt_y: float,
	dir: float,
	axis: float,
	red_back: bool,
) -> void:
	if _is_flip_clone:
		return
	var at_rest: bool = (
		is_equal_approx(progress, 1.0)
		and absf(p_tilt_x) < 0.0005
		and absf(p_tilt_y) < 0.0005
	)
	if at_rest:
		if _flip_animator != null and is_instance_valid(_flip_animator):
			_flip_animator.reset_flip()
		_sync_2d_visibility_for_flip()
		return
	var anim: CardFlipAnimator = _ensure_flip_animator()
	if anim == null:
		return
	anim.apply_flip(progress, p_tilt_x, p_tilt_y, dir, axis, red_back)
	_sync_2d_visibility_for_flip()


func _sync_2d_visibility_for_flip() -> void:
	if _is_flip_clone:
		self_modulate = Color.WHITE
		if _root_box != null and is_instance_valid(_root_box):
			_root_box.visible = true
		return
	var quad_on: bool = is_flip_quad_visible()
	self_modulate = Color(1.0, 1.0, 1.0, 0.0) if quad_on else Color.WHITE
	if _root_box != null and is_instance_valid(_root_box):
		_root_box.visible = not quad_on


func _notify_flip_front_dirty() -> void:
	if not _is_flip_clone and _flip_animator != null and is_instance_valid(_flip_animator):
		_flip_animator.mark_front_dirty()


func _get_touch_scale() -> float:
	if GameData != null:
		return clampf(float(GameData.combat_ui().get("mobileTouchScale", 1.0)), 0.85, 1.35)
	return 1.0


static func _get_card_tilt_strength() -> float:
	if GameData != null:
		var pres: Dictionary = GameData.presentation()
		var j_var: Variant = pres.get("juice", {})
		if j_var is Dictionary:
			return clampf(float((j_var as Dictionary).get("cardTiltStrength", 0.20)), 0.0, 0.55)
	return 0.20


func _event_global_pos(local_pos: Vector2, raw_global_pos: Vector2) -> Vector2:
	if raw_global_pos != Vector2.ZERO:
		return raw_global_pos
	return get_global_transform_with_canvas() * local_pos


func _has_active_external_flip() -> bool:
	if has_meta(&"_uifx_flip_tw"):
		var tw_var: Variant = get_meta(&"_uifx_flip_tw")
		if tw_var is Tween and (tw_var as Tween).is_valid() and (tw_var as Tween).is_running():
			return true
	if not _touch_tilting and is_flip_quad_visible():
		return true
	return false


func _update_touch_tilt_target(local_pos: Vector2) -> void:
	var card_sz: Vector2 = size if (size.x > 8.0 and size.y > 8.0) else custom_minimum_size
	var nx: float = clampf((local_pos.x / maxf(card_sz.x, 1.0) - 0.5) * 2.0, -1.0, 1.0)
	var ny: float = clampf((local_pos.y / maxf(card_sz.y, 1.0) - 0.5) * 2.0, -1.0, 1.0)
	var tilt_str: float = _get_card_tilt_strength()
	var tilt_scale: float = tilt_str / 0.20
	_target_tilt_x = ny * tilt_str + ((0.045 * tilt_scale) if (absf(nx) < 0.15 and absf(ny) < 0.15) else 0.0)
	_target_tilt_y = nx * (0.22 * tilt_scale)


func _cancel_tap_and_hold() -> void:
	_tap_cancelled = true
	_long_fired = true
	if _touch_tilting:
		_release_touch_tilt()


func _release_touch_tilt() -> void:
	if not _touch_tilting:
		return
	_touch_tilting = false
	var start_tx: float = _cur_tilt_x
	var start_ty: float = _cur_tilt_y
	_cur_tilt_x = 0.0
	_cur_tilt_y = 0.0
	_target_tilt_x = 0.0
	_target_tilt_y = 0.0
	if _has_active_external_flip():
		return
	if (QA != null and QA.active) or not is_inside_tree() or (absf(start_tx) < 0.002 and absf(start_ty) < 0.002):
		reset_flip_3d()
		return
	if _tilt_release_tw != null and _tilt_release_tw.is_valid():
		_tilt_release_tw.kill()
	_tilt_release_tw = create_tween()
	_tilt_release_tw.tween_method(func(u: float) -> void:
		if not is_instance_valid(self):
			return
		var tx: float = lerpf(start_tx, 0.0, u)
		var ty: float = lerpf(start_ty, 0.0, u)
		_apply_flip_internal(1.0, tx, ty, 1.0, 0.0, false)
	, 0.0, 1.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tilt_release_tw.tween_callback(func() -> void:
		if is_instance_valid(self) and not _touch_tilting:
			reset_flip_3d()
	)


func _try_emit_swipe(cur_global_pos: Vector2, touch_scale: float) -> void:
	if _swipe_fired or swipe_axes_mask == Vector2.ZERO:
		return
	var elapsed_wall: float = float(Time.get_ticks_msec() - _press_msec) * 0.001
	var elapsed_s: float = maxf(_hold_sec, elapsed_wall)
	if elapsed_s > 0.45:
		return
	var eff_dt: float = maxf(elapsed_s, 0.045)
	var delta_g: Vector2 = cur_global_pos - _press_global_pos
	var card_scroll: Vector2 = global_position - _press_card_global_origin
	var min_dist: float = 32.0 * touch_scale

	var allow_x: bool = absf(swipe_axes_mask.x) > 0.5
	var allow_y: bool = absf(swipe_axes_mask.y) > 0.5
	var valid_x: bool = (
		allow_x
		and absf(delta_g.x) >= min_dist
		and absf(card_scroll.x) <= 4.0
		and (not allow_y or absf(delta_g.x) >= absf(delta_g.y))
		and (absf(delta_g.x) >= absf(delta_g.y) * 0.75)
	)
	var valid_y: bool = (
		allow_y
		and absf(delta_g.y) >= min_dist
		and absf(card_scroll.y) <= 4.0
		and (not allow_x or absf(delta_g.y) > absf(delta_g.x))
		and (absf(delta_g.y) >= absf(delta_g.x) * 0.75)
	)
	if not valid_x and not valid_y:
		return

	var axis_dist: float = absf(delta_g.x) if valid_x else absf(delta_g.y)
	var speed: float = axis_dist / eff_dt
	if speed < 140.0:
		return

	var swipe_dir: Vector2 = (
		Vector2(1.0 if delta_g.x >= 0.0 else -1.0, 0.0)
		if valid_x
		else Vector2(0.0, 1.0 if delta_g.y >= 0.0 else -1.0)
	)
	_swipe_fired = true
	_cancel_tap_and_hold()
	swiped.emit(self, swipe_dir, speed)


func _process(delta: float) -> void:
	if not _interactive or not _pressing or _is_flip_clone:
		return
	_hold_sec += delta
	var touch_scale: float = _get_touch_scale()
	var scrolled_dist: float = global_position.distance_to(_press_card_global_origin)
	var vp_mouse_moved: float = get_global_mouse_position().distance_to(_press_viewport_mouse_pos)
	var ptr_moved: float = _cur_pointer_global_pos.distance_to(_press_global_pos)
	var cancel_thresh: float = 15.0 * touch_scale

	if scrolled_dist > 4.0 or ptr_moved > cancel_thresh or vp_mouse_moved > cancel_thresh:
		if vp_mouse_moved > cancel_thresh and ptr_moved <= cancel_thresh:
			_cur_pointer_global_pos = _press_global_pos + (get_global_mouse_position() - _press_viewport_mouse_pos)
		_cancel_tap_and_hold()
		_try_emit_swipe(_cur_pointer_global_pos, touch_scale)
		return

	if not _long_fired and not _tap_cancelled and _hold_sec >= 0.35:
		_long_fired = true
		_release_touch_tilt()
		long_pressed.emit(self)
		return

	if enable_touch_tilt and _touch_tilting and not _tap_cancelled and not _has_active_external_flip():
		var k: float = clampf(delta * 20.0, 0.0, 1.0)
		_cur_tilt_x = lerpf(_cur_tilt_x, _target_tilt_x, k)
		_cur_tilt_y = lerpf(_cur_tilt_y, _target_tilt_y, k)
		_apply_flip_internal(1.0, _cur_tilt_x, _cur_tilt_y, 1.0, 0.0, false)


func _gui_input(event: InputEvent) -> void:
	if not _interactive or _is_flip_clone:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_pressing = true
				_hold_sec = 0.0
				_long_fired = false
				_tap_cancelled = false
				_swipe_fired = false
				_press_pos = mb.position
				_press_global_pos = _event_global_pos(mb.position, mb.global_position)
				_cur_pointer_global_pos = _press_global_pos
				_press_viewport_mouse_pos = get_global_mouse_position()
				_press_card_global_origin = global_position
				_press_msec = Time.get_ticks_msec()
				if enable_touch_tilt and not _has_active_external_flip():
					if _tilt_release_tw != null and _tilt_release_tw.is_valid():
						_tilt_release_tw.kill()
					_tilt_release_tw = null
					_touch_tilting = true
					_update_touch_tilt_target(mb.position)
					_cur_tilt_x = _target_tilt_x * 0.55
					_cur_tilt_y = _target_tilt_y * 0.55
					_apply_flip_internal(1.0, _cur_tilt_x, _cur_tilt_y, 1.0, 0.0, false)
			else:
				var was_pressing: bool = _pressing
				_pressing = false
				if not was_pressing:
					return
				var rel_global: Vector2 = _event_global_pos(mb.position, mb.global_position)
				_cur_pointer_global_pos = rel_global
				var touch_scale: float = _get_touch_scale()
				if (
					global_position.distance_to(_press_card_global_origin) > 4.0
					or rel_global.distance_to(_press_global_pos) > 15.0 * touch_scale
				):
					_tap_cancelled = true
				_try_emit_swipe(rel_global, touch_scale)
				_release_touch_tilt()
				if not _tap_cancelled and not _long_fired and not _swipe_fired:
					if not _selected_lift:
						offset_transform_enabled = true
						offset_transform_scale = Vector2(0.92, 0.92)
						var tap_tw: Tween = create_tween()
						tap_tw.tween_property(self, "offset_transform_scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					tapped.emit(self)
	elif event is InputEventMouseMotion and _pressing:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var cur_global: Vector2 = _event_global_pos(mm.position, mm.global_position)
		_cur_pointer_global_pos = cur_global
		_press_viewport_mouse_pos = get_global_mouse_position()
		var touch_scale: float = _get_touch_scale()
		if (
			global_position.distance_to(_press_card_global_origin) > 4.0
			or cur_global.distance_to(_press_global_pos) > 15.0 * touch_scale
		):
			_cancel_tap_and_hold()
		_try_emit_swipe(cur_global, touch_scale)
		if not _tap_cancelled and enable_touch_tilt and _touch_tilting and not _has_active_external_flip():
			_update_touch_tilt_target(mm.position)
			_cur_tilt_x = lerpf(_cur_tilt_x, _target_tilt_x, 0.45)
			_cur_tilt_y = lerpf(_cur_tilt_y, _target_tilt_y, 0.45)
			_apply_flip_internal(1.0, _cur_tilt_x, _cur_tilt_y, 1.0, 0.0, false)


func set_marker(kind: String) -> void:
	_current_marker = kind
	if _marker_layer == null:
		return
	for ch: Node in _marker_layer.get_children():
		ch.queue_free()
	add_theme_stylebox_override("panel", _make_panel_style(_border_col, _bg_col))
	if _swap_lift_tw != null and _swap_lift_tw.is_valid():
		_swap_lift_tw.kill()
	if not _selected_lift and not _is_flip_clone:
		offset_transform_enabled = false
		offset_transform_position = Vector2.ZERO

	if _portrait_mat != null and _affordable:
		_portrait_mat.set_shader_parameter("desaturate", 0.0)
	if kind == "":
		_notify_flip_front_dirty()
		return
	if kind == "ban":
		if _portrait_mat != null:
			_portrait_mat.set_shader_parameter("desaturate", 0.92)
		var ban_ctrl: Control = Control.new()
		ban_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ban_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ban_ctrl.draw.connect(func() -> void:
			var s: Vector2 = ban_ctrl.size
			ban_ctrl.draw_rect(Rect2(Vector2.ZERO, s), Color(0.06, 0.02, 0.05, 0.68))
			# Crossed crimson chains / X bars
			ban_ctrl.draw_line(Vector2(10.0, 12.0), Vector2(s.x - 10.0, s.y - 26.0), Color("#09070F"), 7.0, true)
			ban_ctrl.draw_line(Vector2(s.x - 10.0, 12.0), Vector2(10.0, s.y - 26.0), Color("#09070F"), 7.0, true)
			ban_ctrl.draw_line(Vector2(10.0, 12.0), Vector2(s.x - 10.0, s.y - 26.0), Color("#EF4444"), 3.8, true)
			ban_ctrl.draw_line(Vector2(s.x - 10.0, 12.0), Vector2(10.0, s.y - 26.0), Color("#EF4444"), 3.8, true)
			var pl_r: Rect2 = Rect2(Vector2(6.0, s.y * 0.42 - 12.0), Vector2(maxf(40.0, s.x - 12.0), 24.0))
			CcDraw.draw_beveled_octagon(ban_ctrl, pl_r, 5.0, Color("#991B1B"), Color("#FCA5A5"), Color("#450A0A"), Color("#F59E0B"), 1.8)
			var f: Font = ThemeFactory.font_bold()
			if f != null:
				ban_ctrl.draw_string_outline(f, Vector2(pl_r.position.x, pl_r.position.y + 16.5), "ĐÃ CẤM", HORIZONTAL_ALIGNMENT_CENTER, pl_r.size.x, 11, 4, Color("#09070F"))
				ban_ctrl.draw_string(f, Vector2(pl_r.position.x, pl_r.position.y + 16.5), "ĐÃ CẤM", HORIZONTAL_ALIGNMENT_CENTER, pl_r.size.x, 11, Color("#FEF2F2"))
		)
		_marker_layer.add_child(ban_ctrl)
	elif kind == "pick_ally" or kind == "pick_enemy" or kind == "ally" or kind == "enemy":
		var is_ally: bool = (kind == "pick_ally" or kind == "ally")
		var sb_p: StyleBoxFlat = _make_panel_style(Color("#38BDF8") if is_ally else Color("#EF4444"), _bg_col)
		sb_p.set_border_width_all(4)
		add_theme_stylebox_override("panel", sb_p)
		var pk_ctrl: Control = Control.new()
		pk_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pk_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pk_ctrl.draw.connect(func() -> void:
			var s: Vector2 = pk_ctrl.size
			pk_ctrl.draw_rect(Rect2(Vector2.ZERO, s), Color(0.04, 0.24, 0.48, 0.46) if is_ally else Color(0.46, 0.06, 0.14, 0.48))
			var pl_r: Rect2 = Rect2(Vector2(5.0, s.y * 0.42 - 12.0), Vector2(maxf(42.0, s.x - 10.0), 24.0))
			CcDraw.draw_beveled_octagon(
				pk_ctrl,
				pl_r,
				5.0,
				Color("#0284C7") if is_ally else Color("#DC2626"),
				Color("#BAE6FD") if is_ally else Color("#FCA5A5"),
				Color("#0C4A6E") if is_ally else Color("#7F1D1D"),
				Color("#FACC15"),
				1.8,
			)
			var f: Font = ThemeFactory.font_bold()
			if f != null:
				var ptxt: String = "✓ ĐỘI TA" if is_ally else "⚔ ĐỘI ĐỊCH"
				pk_ctrl.draw_string_outline(f, Vector2(pl_r.position.x, pl_r.position.y + 16.5), ptxt, HORIZONTAL_ALIGNMENT_CENTER, pl_r.size.x, 11, 4, Color("#09070F"))
				pk_ctrl.draw_string(f, Vector2(pl_r.position.x, pl_r.position.y + 16.5), ptxt, HORIZONTAL_ALIGNMENT_CENTER, pl_r.size.x, 11, Color("#FFFFFF"))
		)
		_marker_layer.add_child(pk_ctrl)
	elif kind == "selected":
		var sb: StyleBoxFlat = _make_panel_style(Color("#FEF08A"), _bg_col)
		sb.set_border_width_all(4)
		add_theme_stylebox_override("panel", sb)
		var sel_ctrl: Control = Control.new()
		sel_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sel_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sel_ctrl.draw.connect(func() -> void:
			var s: Vector2 = sel_ctrl.size
			sel_ctrl.draw_rect(Rect2(Vector2(2.0, 2.0), s - Vector2(4.0, 4.0)), Color(0.98, 0.22, 0.28, 0.22))
			var pl_r: Rect2 = Rect2(Vector2(6.0, s.y * 0.42 - 11.0), Vector2(maxf(40.0, s.x - 12.0), 22.0))
			CcDraw.draw_beveled_octagon(sel_ctrl, pl_r, 5.0, Color("#D97706"), Color("#FEF08A"), Color("#78350F"), Color("#FEF9C3"), 1.6)
			var f: Font = ThemeFactory.font_bold()
			if f != null:
				sel_ctrl.draw_string_outline(f, Vector2(pl_r.position.x, pl_r.position.y + 15.5), "CHỌN CẤM", HORIZONTAL_ALIGNMENT_CENTER, pl_r.size.x, 10, 4, Color("#09070F"))
				sel_ctrl.draw_string(f, Vector2(pl_r.position.x, pl_r.position.y + 15.5), "CHỌN CẤM", HORIZONTAL_ALIGNMENT_CENTER, pl_r.size.x, 10, Color("#FFFFFF"))
		)
		_marker_layer.add_child(sel_ctrl)
	elif kind == "swap":
		if not _is_flip_clone:
			offset_transform_enabled = true
			if _swap_lift_tw != null and _swap_lift_tw.is_valid():
				_swap_lift_tw.kill()
			if QA != null and QA.active:
				offset_transform_position = Vector2(0.0, -14.0)
			else:
				_swap_lift_tw = create_tween()
				_swap_lift_tw.tween_property(self, "offset_transform_position", Vector2(0.0, -14.0), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var sb_sw: StyleBoxFlat = _make_panel_style(Color("#FACC15"), _bg_col)
		sb_sw.set_border_width_all(4)
		if not _is_flip_clone:
			sb_sw.shadow_color = Color(0.98, 0.75, 0.14, 0.62)
			sb_sw.shadow_size = 9
		add_theme_stylebox_override("panel", sb_sw)
		var sw_ctrl: Control = Control.new()
		sw_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sw_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sw_ctrl.draw.connect(func() -> void:
			var s: Vector2 = sw_ctrl.size
			sw_ctrl.draw_rect(Rect2(Vector2(2.0, 2.0), s - Vector2(4.0, 4.0)), Color(0.98, 0.75, 0.14, 0.22), false, 2.0)
			var pl_r: Rect2 = Rect2(Vector2(6.0, s.y - 56.0), Vector2(maxf(52.0, s.x - 12.0), 22.0))
			CcDraw.draw_beveled_octagon(sw_ctrl, pl_r, 5.0, Color("#DC2626"), Color("#FCA5A5"), Color("#7F1D1D"), Color("#FACC15"), 2.0)
			var f: Font = ThemeFactory.font_bold()
			if f != null:
				sw_ctrl.draw_string_outline(f, Vector2(pl_r.position.x, pl_r.position.y + 15.5), "↻ ĐỔI BÀI", HORIZONTAL_ALIGNMENT_CENTER, pl_r.size.x, 11, 4, Color("#09070F"))
				sw_ctrl.draw_string(f, Vector2(pl_r.position.x, pl_r.position.y + 15.5), "↻ ĐỔI BÀI", HORIZONTAL_ALIGNMENT_CENTER, pl_r.size.x, 11, Color("#FEF9C3"))
		)
		_marker_layer.add_child(sw_ctrl)
	elif kind.begins_with("count:"):
		# Castle Crush Storm-Elemental 3D Copy Progress Bar with Protruding Upgrade Arrow!
		var n_val: int = int(kind.substr(6))
		var gp_cfg: Dictionary = (GameData.call("gameplay") as Dictionary) if (GameData != null and GameData.has_method("gameplay")) else ((GameData.content.get("gameplay", {}) as Dictionary) if GameData != null else {})
		var arena_cfg: Dictionary = gp_cfg.get("arena", {}) as Dictionary
		var max_c: int = maxi(1, int(arena_cfg.get("spellCopies", 1)) if is_spell else int(arena_cfg.get("heroCopies", 3)))
		var bar_ctrl: Control = Control.new()
		bar_ctrl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		var name_h: float = 0.0 if _name_bg == null else (17.0 if is_mini else 26.0)
		var bar_lift: float = 3.0 if is_mini else 5.0
		var bar_h: float = 15.0 if is_mini else 18.0
		bar_ctrl.offset_top = -name_h - bar_lift - bar_h
		bar_ctrl.offset_bottom = -name_h - bar_lift
		bar_ctrl.offset_left = 1.0
		bar_ctrl.offset_right = -1.0
		bar_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var is_full: bool = n_val >= max_c
		var txt_cap: String = "%d/%d" % [n_val, max_c]
		var mini_cap: bool = is_mini
		var ratio_cap: float = clampf(float(n_val) / float(maxi(1, max_c)), 0.0, 1.0)
		bar_ctrl.draw.connect(func() -> void:
			var s: Vector2 = bar_ctrl.size
			bar_ctrl.draw_rect(Rect2(Vector2.ZERO, s), Color("#07060CE8"))
			var f_top: Color = Color("#4ADE80") if is_full else Color("#7DD3FC")
			var f_bot: Color = Color("#15803D") if is_full else Color("#0284C7")
			var fw: float = maxf(0.0, (s.x - 2.0) * ratio_cap)
			if fw > 1.0:
				CcDraw.draw_grad_poly(bar_ctrl, PackedVector2Array([
					Vector2(1.0, 1.0), Vector2(1.0 + fw, 1.0), Vector2(1.0 + fw, s.y - 1.0), Vector2(1.0, s.y - 1.0)
				]), f_top, f_bot)
				bar_ctrl.draw_rect(Rect2(1.0, 1.0, fw, 3.0), Color(1, 1, 1, 0.30))
			bar_ctrl.draw_rect(Rect2(Vector2.ZERO, s), Color("#09070F"), false, 1.5)
			# Chunky protruding 3D Upgrade Arrow on bottom-left (exact Storm Elemental style!)
			if not mini_cap:
				var ac: Vector2 = Vector2(10.0, s.y * 0.42)
				var arr: PackedVector2Array = PackedVector2Array([
					ac + Vector2(0.0, -11.0),
					ac + Vector2(10.0, 0.0),
					ac + Vector2(4.5, 0.0),
					ac + Vector2(4.5, 10.0),
					ac + Vector2(-4.5, 10.0),
					ac + Vector2(-4.5, 0.0),
					ac + Vector2(-10.0, 0.0),
				])
				bar_ctrl.draw_colored_polygon(CcDraw.shift_poly(arr, Vector2(0, 2)), Color(0, 0, 0, 0.6))
				CcDraw.draw_grad_poly(bar_ctrl, arr, f_top.lightened(0.22), f_bot)
				bar_ctrl.draw_polyline(CcDraw.close_polyline(arr), Color("#09070F"), 1.8, true)
			var f: Font = ThemeFactory.font_bold()
			if f != null:
				var fs: int = 9 if mini_cap else 12
				bar_ctrl.draw_string_outline(f, Vector2(8.0, s.y - 4.0), txt_cap, HORIZONTAL_ALIGNMENT_CENTER, s.x - 8.0, fs, 4, Color("#000000"))
				bar_ctrl.draw_string(f, Vector2(8.0, s.y - 4.0), txt_cap, HORIZONTAL_ALIGNMENT_CENTER, s.x - 8.0, fs, Color("#FFFFFF"))
		)
		_marker_layer.add_child(bar_ctrl)
	elif kind.begins_with("equipped:"):
		# Decluttered Mobile Deck Builder Collection Marker: "equipped:CNT/LIM:LV"
		var payload_eq: String = kind.substr(9)
		var colon_parts: PackedStringArray = payload_eq.split(":")
		var ratio_part: String = colon_parts[0] if colon_parts.size() >= 1 else "0/3"
		var lv_val: int = maxi(1, int(colon_parts[1])) if colon_parts.size() >= 2 else 1
		var slash_parts: PackedStringArray = ratio_part.split("/")
		var cnt_val: int = maxi(0, int(slash_parts[0])) if slash_parts.size() >= 1 else 0
		var lim_val: int = maxi(1, int(slash_parts[1])) if slash_parts.size() >= 2 else 3

		if cnt_val > 0:
			var is_max_eq: bool = cnt_val >= lim_val
			var eq_col: Color = Color("#FACC15") if is_max_eq else Color("#38BDF8")
			var sb_eq: StyleBoxFlat = _make_panel_style(eq_col, _bg_col)
			sb_eq.set_border_width_all(3 if is_mini else 4)
			if not _is_flip_clone:
				sb_eq.shadow_color = Color(eq_col.r, eq_col.g, eq_col.b, 0.52)
				sb_eq.shadow_size = 7
			add_theme_stylebox_override("panel", sb_eq)

			var eq_ctrl: Control = Control.new()
			eq_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			eq_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var mini_eq: bool = is_mini
			var tier_eq: int = _rarity_tier
			var has_name_eq: bool = (_name_bg != null)
			var cnt_cap: int = cnt_val
			var lim_cap: int = clampi(lim_val, 1, 5)
			var badge_txt: String = "✓ ×%d" % cnt_cap
			eq_ctrl.draw.connect(func() -> void:
				var s: Vector2 = eq_ctrl.size
				if s.x <= 12.0 or s.y <= 12.0:
					return
				# Subtle glowing equipped inner rim
				eq_ctrl.draw_rect(
					Rect2(Vector2(1.5, 1.5), s - Vector2(3.0, 3.0)),
					Color(eq_col.r, eq_col.g, eq_col.b, 0.34),
					false,
					1.8,
				)
				var name_h_eq: float = (17.0 if mini_eq else 26.0) if has_name_eq else 0.0
				var horizon_eq: float = s.y - name_h_eq
				# Clear Epic/Legendary nameplate crown gem (which extends ~8px above horizon_y)
				var crown_clear: float = (6.0 if mini_eq else 9.0) if (has_name_eq and tier_eq >= 3) else (3.5 if mini_eq else 5.0)
				var pill_h: float = 15.0 if mini_eq else 18.0
				var show_pips: bool = lim_cap >= 2 and s.x >= 58.0
				var pip_pitch: float = 5.4 if mini_eq else 6.8
				var pips_span: float = (float(lim_cap - 1) * pip_pitch + 6.0) if show_pips else 0.0
				var fs_eq: int = 9 if mini_eq else 11
				var f: Font = ThemeFactory.font_bold()
				var txt_w: float = 28.0 if not mini_eq else 22.0
				if f != null:
					txt_w = maxf(20.0, f.get_string_size(badge_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_eq).x)
				var pad_side: float = 5.5 if mini_eq else 7.0
				var gap_mid: float = (4.5 if mini_eq else 6.0) if show_pips else 0.0
				var pill_w: float = minf(s.x - 8.0, pad_side * 2.0 + txt_w + gap_mid + pips_span)
				var pill_x: float = (s.x - pill_w) * 0.5
				var pill_y: float = maxf(4.0, horizon_eq - crown_clear - pill_h)
				var pr: Rect2 = Rect2(Vector2(pill_x, pill_y), Vector2(pill_w, pill_h))

				var bg_top: Color = Color("#1E293B") if not is_max_eq else Color("#422006")
				var bg_bot: Color = Color("#090D16") if not is_max_eq else Color("#1C0F03")
				var pill_pts: PackedVector2Array = CcDraw.chamfer_poly(pr, 4.5 if mini_eq else 5.5)
				eq_ctrl.draw_colored_polygon(CcDraw.shift_poly(pill_pts, Vector2(0.0, 1.8)), Color(0.0, 0.0, 0.0, 0.62))
				CcDraw.draw_grad_poly(eq_ctrl, pill_pts, bg_top, bg_bot)
				eq_ctrl.draw_polyline(CcDraw.close_polyline(pill_pts), Color("#09070F"), 2.4, true)
				eq_ctrl.draw_polyline(CcDraw.close_polyline(pill_pts), eq_col, 1.4, true)

				if f != null:
					var ty: float = pr.position.y + pr.size.y * 0.5 + float(fs_eq) * 0.36
					var tx: float = pr.position.x + pad_side
					var txt_col: Color = Color("#FEF08A") if is_max_eq else Color("#E0F2FE")
					eq_ctrl.draw_string_outline(f, Vector2(tx, ty), badge_txt, HORIZONTAL_ALIGNMENT_LEFT, txt_w + 4.0, fs_eq, 3, Color("#09070F"))
					eq_ctrl.draw_string(f, Vector2(tx, ty), badge_txt, HORIZONTAL_ALIGNMENT_LEFT, txt_w + 4.0, fs_eq, txt_col)

				if show_pips:
					var pip_r: float = 2.0 if mini_eq else 2.5
					var pip_start_x: float = pr.end.x - pad_side - float(lim_cap - 1) * pip_pitch - pip_r
					var pip_cy: float = pr.position.y + pr.size.y * 0.5
					for p_i: int in range(lim_cap):
						var pc: Vector2 = Vector2(pip_start_x + float(p_i) * pip_pitch, pip_cy)
						eq_ctrl.draw_circle(pc, pip_r + 0.9, Color("#09070F"))
						if p_i < cnt_cap:
							eq_ctrl.draw_circle(pc, pip_r, eq_col)
							eq_ctrl.draw_circle(pc + Vector2(-0.5, -0.5), pip_r * 0.42, Color("#FFFFFF"))
						else:
							eq_ctrl.draw_circle(pc, pip_r, Color("#1E293B"))
							eq_ctrl.draw_arc(pc, pip_r * 0.78, 0.0, TAU, 12, Color("#64748B"), 0.9, true)
			)
			_marker_layer.add_child(eq_ctrl)

		if lv_val > 1:
			var lv_ctrl: Control = Control.new()
			lv_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			lv_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lv_ctrl.z_index = 2
			var mini_lv: bool = is_mini
			var lv_txt: String = "Lv.%d" % lv_val
			var lv_gold: bool = lv_val >= 3
			lv_ctrl.draw.connect(func() -> void:
				var s: Vector2 = lv_ctrl.size
				if s.x <= 12.0 or s.y <= 12.0:
					return
				var f: Font = ThemeFactory.font_bold()
				var fs_lv: int = 8 if mini_lv else 10
				var chip_h: float = 13.5 if mini_lv else 16.5
				var tw_lv: float = 22.0 if mini_lv else 27.0
				if f != null:
					tw_lv = maxf(18.0, f.get_string_size(lv_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_lv).x)
				var chip_w: float = tw_lv + (8.0 if mini_lv else 10.0)
				var chip_pos: Vector2 = Vector2(3.0, 21.0 if mini_lv else 30.0)
				var cr: Rect2 = Rect2(chip_pos, Vector2(chip_w, chip_h))
				var c_pts: PackedVector2Array = CcDraw.chamfer_poly(cr, 3.8)
				lv_ctrl.draw_colored_polygon(CcDraw.shift_poly(c_pts, Vector2(0.0, 1.5)), Color(0.0, 0.0, 0.0, 0.58))
				var top_c: Color = Color("#F59E0B") if lv_gold else Color("#7C3AED")
				var bot_c: Color = Color("#78350F") if lv_gold else Color("#3B0764")
				var rim_c: Color = Color("#FEF08A") if lv_gold else Color("#E9D5FF")
				CcDraw.draw_grad_poly(lv_ctrl, c_pts, top_c, bot_c)
				lv_ctrl.draw_polyline(CcDraw.close_polyline(c_pts), Color("#09070F"), 2.2, true)
				lv_ctrl.draw_polyline(CcDraw.close_polyline(c_pts), rim_c, 1.2, true)
				if f != null:
					var ty_lv: float = cr.position.y + cr.size.y * 0.5 + float(fs_lv) * 0.36
					lv_ctrl.draw_string_outline(f, Vector2(cr.position.x, ty_lv), lv_txt, HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, fs_lv, 3, Color("#09070F"))
					lv_ctrl.draw_string(f, Vector2(cr.position.x, ty_lv), lv_txt, HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, fs_lv, Color("#FFFBEB"))
			)
			_marker_layer.add_child(lv_ctrl)
	elif kind.begins_with("deck_stack:"):
		# Active Deck Tray Mini-Card Stack Pill: "deck_stack:CNT/LIM"
		var payload_ds: String = kind.substr(11)
		var ds_parts: PackedStringArray = payload_ds.split("/")
		var ds_cnt: int = maxi(0, int(ds_parts[0])) if ds_parts.size() >= 1 else 0
		var ds_lim: int = maxi(1, int(ds_parts[1])) if ds_parts.size() >= 2 else 3
		if ds_cnt > 0:
			var ds_max: bool = ds_cnt >= ds_lim
			var ds_ctrl: Control = Control.new()
			ds_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			ds_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ds_ctrl.z_index = 2
			var mini_ds: bool = is_mini
			var tier_ds: int = _rarity_tier
			var has_name_ds: bool = (_name_bg != null)
			var ds_txt: String = "×%d" % ds_cnt
			ds_ctrl.draw.connect(func() -> void:
				var s: Vector2 = ds_ctrl.size
				if s.x <= 12.0 or s.y <= 12.0:
					return
				var f: Font = ThemeFactory.font_bold()
				var fs_ds: int = 10 if mini_ds else 11
				var ph_ds: float = 15.0 if mini_ds else 17.5
				var tw_ds: float = 16.0
				if f != null:
					tw_ds = maxf(14.0, f.get_string_size(ds_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_ds).x)
				var pw_ds: float = minf(s.x - 6.0, tw_ds + (9.0 if mini_ds else 11.0))
				var name_h_ds: float = (17.0 if mini_ds else 26.0) if has_name_ds else 0.0
				var horizon_ds: float = s.y - name_h_ds
				var bot_pad_ds: float = (4.5 if (has_name_ds and tier_ds >= 3) else 2.5) if mini_ds else (6.5 if (has_name_ds and tier_ds >= 3) else 3.5)
				var pr_ds: Rect2 = Rect2(
					Vector2(s.x - pw_ds - (2.5 if mini_ds else 3.5), maxf(3.0, horizon_ds - bot_pad_ds - ph_ds)),
					Vector2(pw_ds, ph_ds),
				)
				var pts_ds: PackedVector2Array = CcDraw.chamfer_poly(pr_ds, 4.2)
				ds_ctrl.draw_colored_polygon(CcDraw.shift_poly(pts_ds, Vector2(0.0, 1.6)), Color(0.0, 0.0, 0.0, 0.62))
				var fill_top_ds: Color = Color("#FACC15") if ds_max else Color("#0284C7")
				var fill_bot_ds: Color = Color("#B45309") if ds_max else Color("#0C4A6E")
				var rim_ds: Color = Color("#FEF08A") if ds_max else Color("#38BDF8")
				CcDraw.draw_grad_poly(ds_ctrl, pts_ds, fill_top_ds, fill_bot_ds)
				ds_ctrl.draw_polyline(CcDraw.close_polyline(pts_ds), Color("#09070F"), 2.3, true)
				ds_ctrl.draw_polyline(CcDraw.close_polyline(pts_ds), rim_ds, 1.4, true)
				if f != null:
					var ty_ds: float = pr_ds.position.y + pr_ds.size.y * 0.5 + float(fs_ds) * 0.36
					ds_ctrl.draw_string_outline(f, Vector2(pr_ds.position.x, ty_ds), ds_txt, HORIZONTAL_ALIGNMENT_CENTER, pr_ds.size.x, fs_ds, 3, Color("#09070F"))
					ds_ctrl.draw_string(f, Vector2(pr_ds.position.x, ty_ds), ds_txt, HORIZONTAL_ALIGNMENT_CENTER, pr_ds.size.x, fs_ds, Color("#FFFBEB") if ds_max else Color("#FFFFFF"))
			)
			_marker_layer.add_child(ds_ctrl)
	_notify_flip_front_dirty()


func set_affordable(ok: bool) -> void:
	var was_initialized: bool = _affordable_initialized
	var was_affordable: bool = _affordable
	_affordable_initialized = true
	_affordable = ok
	if _portrait_mat != null:
		_portrait_mat.set_shader_parameter("desaturate", 0.0 if ok else 1.0)
		_portrait_mat.set_shader_parameter("sheen_strength", 0.18 if ok else 0.78)
	if _spell_art != null:
		_spell_art.set_desaturated(not ok)
	if _mana_crystal != null:
		_mana_crystal.set_state(cost, ok, false)
	var b_col: Color = _border_col if ok else Color("#64748B")
	add_theme_stylebox_override("panel", _make_panel_style(b_col, _bg_col if ok else Color("#1E222D")))
	_notify_flip_front_dirty()
	if not _is_flip_clone and was_initialized and not was_affordable and ok and (QA == null or not QA.active) and is_inside_tree():
		if _unlock_pop_tw != null and _unlock_pop_tw.is_valid():
			_unlock_pop_tw.kill()
		offset_transform_enabled = true
		offset_transform_scale = Vector2.ONE
		_unlock_pop_tw = create_tween()
		_unlock_pop_tw.tween_property(self, "offset_transform_scale", Vector2(1.10, 1.10), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_unlock_pop_tw.tween_property(self, "offset_transform_scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if _mana_crystal != null and is_instance_valid(_mana_crystal):
			_mana_crystal.pivot_offset = _mana_crystal.size * 0.5
			_mana_crystal.scale = Vector2(1.24, 1.24)
			_mana_crystal.modulate = Color("#FEF08A")
			var mc_tw: Tween = _mana_crystal.create_tween().set_parallel(true)
			mc_tw.tween_property(_mana_crystal, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			mc_tw.tween_property(_mana_crystal, "modulate", Color.WHITE, 0.18)


func set_cooldown(ratio: float) -> void:
	_cooldown_ratio = clampf(ratio, 0.0, 1.0)
	if _cooldown_mask == null:
		return
	_cooldown_mask.visible = _cooldown_ratio > 0.01
	_cooldown_mask.anchor_bottom = _cooldown_ratio
	_notify_flip_front_dirty()


## Shows or clears TFT pair/merge-ready glow and badge (0 = none, 2 = 2★ cyan, 3 = 3★ gold).
func set_merge_hint(next_star: int) -> void:
	var star_val: int = next_star if (next_star == 2 or next_star == 3) else 0
	if star_val == _merge_hint_star and _merge_hint_layer != null:
		return
	_merge_hint_star = star_val
	if _merge_hint_layer == null or not is_instance_valid(_merge_hint_layer):
		return
	for ch: Node in _merge_hint_layer.get_children():
		ch.queue_free()
	if star_val == 0:
		_merge_hint_layer.visible = false
		_apply_shine_state()
		_notify_flip_front_dirty()
		return
	_merge_hint_layer.visible = true
	var hint_ctrl: Control = Control.new()
	hint_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hint_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var star_cap: int = star_val
	var mini_cap: bool = is_mini
	var has_name_cap: bool = (_name_bg != null)
	hint_ctrl.draw.connect(func() -> void:
		var s: Vector2 = hint_ctrl.size
		var is_gold: bool = star_cap >= 3
		var glow_col: Color = Color(0.98, 0.80, 0.08, 0.42) if is_gold else Color(0.22, 0.74, 0.97, 0.38)
		var rim_col: Color = Color("#FACC15") if is_gold else Color("#38BDF8")
		var hi_col: Color = Color("#FEF9C3") if is_gold else Color("#E0F2FE")
		var fill_top: Color = Color("#F59E0B") if is_gold else Color("#0EA5E9")
		var fill_bot: Color = Color("#92400E") if is_gold else Color("#0369A1")
		hint_ctrl.draw_rect(Rect2(Vector2(-1.5, -1.5), s + Vector2(3.0, 3.0)), glow_col, false, 6.0)
		hint_ctrl.draw_rect(Rect2(Vector2(1.0, 1.0), s - Vector2(2.0, 2.0)), rim_col, false, 2.6)
		hint_ctrl.draw_rect(Rect2(Vector2(3.0, 3.0), s - Vector2(6.0, 6.0)), Color(hi_col.r, hi_col.g, hi_col.b, 0.45), false, 1.2)
		# Corner glint pips
		for cpt: Vector2 in [Vector2(s.x - 7.0, 7.0), Vector2(7.0, s.y - 7.0), Vector2(s.x - 7.0, s.y - 7.0)]:
			hint_ctrl.draw_circle(cpt, 3.0, hi_col)
		var badge_w: float = minf(s.x - 12.0, 56.0 if not mini_cap else 44.0)
		var badge_h: float = 20.0 if not mini_cap else 16.0
		var bot_off: float = (28.0 if not mini_cap else 16.0) if has_name_cap else 4.0
		var br: Rect2 = Rect2(Vector2((s.x - badge_w) * 0.5, s.y - badge_h - bot_off), Vector2(badge_w, badge_h))
		CcDraw.draw_beveled_octagon(hint_ctrl, br, 5.0, fill_top, hi_col, fill_bot, rim_col, 1.6)
		var f: Font = ThemeFactory.font_bold()
		if f != null:
			var btxt: String = "★3★" if is_gold else "▲2★"
			var fs: int = 12 if not mini_cap else 10
			var ty: float = br.position.y + br.size.y * 0.5 + float(fs) * 0.38
			hint_ctrl.draw_string_outline(f, Vector2(br.position.x, ty), btxt, HORIZONTAL_ALIGNMENT_CENTER, br.size.x, fs, 4, Color("#09070F"))
			hint_ctrl.draw_string(f, Vector2(br.position.x, ty), btxt, HORIZONTAL_ALIGNMENT_CENTER, br.size.x, fs, hi_col)
	)
	_merge_hint_layer.add_child(hint_ctrl)
	_apply_shine_state()
	_notify_flip_front_dirty()


func _ensure_shine_overlay() -> bool:
	if _shine_mat != null and _shine_rect != null and is_instance_valid(_shine_rect):
		return true
	if _root_box == null or not is_instance_valid(_root_box) or not ResourceLoader.exists(SHADER_SHINE):
		return false
	var sh: Shader = load(SHADER_SHINE) as Shader
	if sh == null:
		return false
	_shine_rect = ColorRect.new()
	_shine_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shine_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shine_rect.z_index = 1
	_shine_mat = ShaderMaterial.new()
	_shine_mat.shader = sh
	_shine_rect.material = _shine_mat
	_root_box.add_child(_shine_rect)
	return true


func _apply_shine_state() -> void:
	var juice_cfg: Dictionary = {}
	if GameData != null:
		var pres: Dictionary = GameData.presentation()
		juice_cfg = pres.get("juice", {}) as Dictionary
	var foil_epic_enabled: bool = bool(juice_cfg.get("cardFoilEpicEnabled", true))
	var card_holo: float = clampf(float(juice_cfg.get("cardHoloStrength", 0.65)), 0.0, 1.0)
	var card_speed: float = clampf(float(juice_cfg.get("cardFoilSpeed", 0.45)), 0.1, 3.0)

	var active: bool = false
	var shine_col: Color = Color(1.0, 0.95, 0.72, 0.44)
	var holo_val: float = 0.0
	var spd_val: float = card_speed

	if _merge_hint_star == 3:
		active = true
		shine_col = Color("#FDE047")
		shine_col.a = 0.50
		holo_val = maxf(0.55, card_holo)
		spd_val = clampf(card_speed * 1.4, 0.55, 3.0)
	elif _merge_hint_star == 2:
		active = true
		shine_col = Color("#38BDF8")
		shine_col.a = 0.44
		holo_val = clampf(maxf(0.32, card_holo * 0.60), 0.0, 1.0)
		spd_val = clampf(card_speed * 1.25, 0.45, 3.0)
	elif _showcase_foil:
		active = true
		shine_col = Color(1.0, 0.95, 0.72, 0.48) if _rarity_tier >= 3 else Color(0.86, 0.95, 1.0, 0.42)
		holo_val = maxf(0.54, card_holo)
		spd_val = clampf(card_speed * 1.18, 0.38, 3.0)
	elif _rarity_tier >= 4 and not is_mini:
		active = true
		shine_col = Color(1.0, 0.95, 0.72, 0.44)
		holo_val = card_holo
		spd_val = card_speed
	elif _rarity_tier == 3 and foil_epic_enabled and not is_mini:
		active = true
		shine_col = Color(0.92, 0.80, 1.0, 0.30)
		holo_val = clampf(card_holo * 0.38, 0.0, 1.0)
		spd_val = clampf(card_speed * 0.85, 0.1, 3.0)

	if not active:
		if _shine_rect != null and is_instance_valid(_shine_rect):
			_shine_rect.visible = false
		return
	if not _ensure_shine_overlay():
		return
	_shine_rect.visible = true
	_shine_mat.set_shader_parameter("shine_color", shine_col)
	_shine_mat.set_shader_parameter("holo_strength", holo_val)
	_shine_mat.set_shader_parameter("sweep_speed", spd_val)


func _on_portrait_ready(p_hero_id: String, tex: Texture2D) -> void:
	if not is_spell and p_hero_id == card_id and _portrait_rect != null and is_instance_valid(_portrait_rect):
		_portrait_rect.texture = tex
		_notify_flip_front_dirty()


static func rarity_for_cost(c: int) -> int:
	if c <= 2:
		return 1 # Common
	if c == 3:
		return 2 # Rare
	if c == 4:
		return 3 # Epic
	return 4     # Legendary (5+)


static func border_for_rarity(tier: int) -> Color:
	match tier:
		1: return Color("#64748B") # Forged Iron
		2: return Color("#FACC15") # Rare Gold
		3: return Color("#D946EF") # Epic Amethyst
		_: return Color("#F97316") # Legendary Solar Orange-Gold


static func rarity_name_vi(tier: int) -> String:
	match tier:
		1: return "Thẻ Thường"
		2: return "Thẻ Hiếm"
		3: return "Sử Thi"
		_: return "Huyền Thoại"


func _make_panel_style(border_c: Color, bg_c: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = _build_frame_style(border_c, bg_c)
	if _is_flip_clone:
		sb.shadow_size = 0
		sb.shadow_offset = Vector2.ZERO
	return sb


static func _build_frame_style(border_c: Color, bg_c: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_c
	sb.border_color = border_c
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 3.0
	sb.content_margin_right = 3.0
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	return sb
