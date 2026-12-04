class_name CardView
extends PanelContainer
## Mobile hero/spell card widget supporting custom sizes, status markers and tap/long-press gestures.

signal tapped(cv: CardView)
signal long_pressed(cv: CardView)

const ICON_MANA := "res://assets/ui/icons/mana.svg"
const ICON_SWAP := "res://assets/ui/icons/swap.svg"

var card_id: String = ""
var card_uid: int = -1
var cost: int = 0
var is_spell: bool = false
var is_mini: bool = false

var _portrait_rect: TextureRect
var _name_label: Label
var _cost_label: Label
var _cost_badge: PanelContainer
var _cooldown_mask: ColorRect
var _trait_dot: Panel
var _marker_layer: Control
var _border_col: Color = Color("#D4AF37")
var _bg_col: Color = Color("#111827E8")
var _affordable: bool = true
var _cost_badge_ok: StyleBoxFlat
var _cost_badge_bad: StyleBoxFlat

var _interactive: bool = false
var _pressing: bool = false
var _hold_sec: float = 0.0
var _long_fired: bool = false
var _press_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	if Portraits != null and not Portraits.portrait_ready.is_connected(_on_portrait_ready):
		Portraits.portrait_ready.connect(_on_portrait_ready)


func setup(p_card_id: String, p_uid: int = -1, p_mini: bool = false, p_size: Vector2 = Vector2.ZERO, p_hide_name: bool = false) -> void:
	card_id = p_card_id
	card_uid = p_uid
	var target_size: Vector2 = p_size if p_size != Vector2.ZERO else (Vector2(64.0, 84.0) if p_mini else Vector2(116.0, 152.0))
	is_mini = p_mini or target_size.x < 96.0
	var hide_name: bool = p_hide_name or target_size.y <= 64.0
	is_spell = DrawDeck.is_spell_id(card_id)

	custom_minimum_size = target_size
	if not _interactive:
		mouse_filter = Control.MOUSE_FILTER_STOP
	pivot_offset = custom_minimum_size * 0.5

	for ch: Node in get_children():
		ch.queue_free()

	_border_col = Color("#D4AF37")
	_bg_col = Color("#111827E8")
	var display_name: String = card_id
	var trait_col: Color = Color("#CBD5E1")

	if is_spell:
		var sp: Dictionary = GameData.get_spell(card_id) if GameData != null else {}
		cost = int(sp.get("cost", 2))
		display_name = str(sp.get("name", card_id))
		var sc: Color = Color(str(sp.get("color", "#38BDF8")))
		_bg_col = sc.darkened(0.62)
		_bg_col.a = 0.94
		_border_col = Color("#D4AF37")
		trait_col = sc
	else:
		var h: Dictionary = GameData.get_hero(card_id) if GameData != null else {}
		cost = int(h.get("cost", 2))
		display_name = str(h.get("name", card_id))
		_border_col = _border_for_cost(cost)
		var org: Dictionary = GameData.traits_origins.get(str(h.get("origin", "")), {}) as Dictionary
		trait_col = Color(str(org.get("color", "#38BDF8")))

	add_theme_stylebox_override("panel", ThemeFactory.card_style(_border_col, _bg_col))

	var root_box: Control = Control.new()
	root_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_box)

	_portrait_rect = TextureRect.new()
	_portrait_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_spell:
		var sp_icon_path: String = "res://assets/ui/icons/spells/%s.svg" % card_id
		if ResourceLoader.exists(sp_icon_path):
			_portrait_rect.texture = load(sp_icon_path) as Texture2D
		_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_portrait_rect.offset_left = 12.0 if not is_mini else 6.0
		_portrait_rect.offset_right = -12.0 if not is_mini else -6.0
		_portrait_rect.offset_top = 18.0 if not is_mini else 8.0
		_portrait_rect.offset_bottom = -28.0 if not is_mini else (-6.0 if hide_name else -16.0)
		_portrait_rect.modulate = trait_col.lightened(0.25)
	else:
		_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_portrait_rect.offset_bottom = -24.0 if not is_mini else (-4.0 if hide_name else -14.0)
		if Portraits != null:
			_portrait_rect.texture = Portraits.get_portrait(card_id)
	root_box.add_child(_portrait_rect)

	_cost_badge_ok = ThemeFactory.pill(Color("#0284C7"), Color("#7DD3FC"))
	_cost_badge_ok.content_margin_left = 6.0
	_cost_badge_ok.content_margin_right = 6.0
	_cost_badge_ok.content_margin_top = 2.0
	_cost_badge_ok.content_margin_bottom = 2.0
	_cost_badge_bad = ThemeFactory.pill(Color("#B91C1C"), Color("#FCA5A5"))
	_cost_badge_bad.content_margin_left = 6.0
	_cost_badge_bad.content_margin_right = 6.0
	_cost_badge_bad.content_margin_top = 2.0
	_cost_badge_bad.content_margin_bottom = 2.0

	_cost_badge = PanelContainer.new()
	_cost_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cost_badge.position = Vector2(3.0, 3.0)
	_cost_badge.add_theme_stylebox_override("panel", _cost_badge_ok)
	root_box.add_child(_cost_badge)

	var cost_hbox: HBoxContainer = HBoxContainer.new()
	cost_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_hbox.add_theme_constant_override("separation", 2)
	_cost_badge.add_child(cost_hbox)

	if not is_mini and ResourceLoader.exists(ICON_MANA):
		var icon_rect: TextureRect = TextureRect.new()
		icon_rect.texture = load(ICON_MANA) as Texture2D
		icon_rect.custom_minimum_size = Vector2(12.0, 12.0)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cost_hbox.add_child(icon_rect)

	_cost_label = Label.new()
	_cost_label.text = str(cost)
	_cost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cost_label.add_theme_font_size_override("font_size", 12 if is_mini else 15)
	if ThemeFactory.font_bold() != null:
		_cost_label.add_theme_font_override("font", ThemeFactory.font_bold())
	cost_hbox.add_child(_cost_label)

	_trait_dot = Panel.new()
	_trait_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dot_size: float = 8.0 if is_mini else 12.0
	_trait_dot.custom_minimum_size = Vector2(dot_size, dot_size)
	_trait_dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_trait_dot.offset_left = -(dot_size + 4.0)
	_trait_dot.offset_right = -4.0
	_trait_dot.offset_top = 5.0
	_trait_dot.offset_bottom = 5.0 + dot_size
	_trait_dot.add_theme_stylebox_override("panel", ThemeFactory.pill(trait_col, Color("#0F172A")))
	root_box.add_child(_trait_dot)

	if not hide_name:
		var name_bg: ColorRect = ColorRect.new()
		name_bg.color = Color("#0F172AD8")
		name_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_bg.anchor_top = 1.0
		name_bg.anchor_right = 1.0
		name_bg.anchor_bottom = 1.0
		name_bg.offset_top = -18.0 if is_mini else -28.0
		root_box.add_child(name_bg)

		_name_label = Label.new()
		_name_label.text = display_name
		_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_name_label.clip_text = true
		_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_name_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_name_label.offset_left = 2.0
		_name_label.offset_right = -2.0
		var name_fs: int = 15
		if is_mini:
			name_fs = 9 if target_size.x < 68.0 else 11
		_name_label.add_theme_font_size_override("font_size", name_fs)
		if ThemeFactory.font_bold() != null:
			_name_label.add_theme_font_override("font", ThemeFactory.font_bold())
		name_bg.add_child(_name_label)

	_cooldown_mask = ColorRect.new()
	_cooldown_mask.color = Color(0.03, 0.05, 0.1, 0.72)
	_cooldown_mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cooldown_mask.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_cooldown_mask.anchor_bottom = 0.0
	_cooldown_mask.visible = false
	root_box.add_child(_cooldown_mask)

	_marker_layer = Control.new()
	_marker_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_marker_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_box.add_child(_marker_layer)


func set_interactive(on: bool) -> void:
	_interactive = on
	mouse_filter = Control.MOUSE_FILTER_PASS if on else Control.MOUSE_FILTER_STOP
	_pressing = false


func _process(delta: float) -> void:
	if _interactive and _pressing and not _long_fired:
		_hold_sec += delta
		if _hold_sec >= 0.35:
			_long_fired = true
			long_pressed.emit(self)


func _gui_input(event: InputEvent) -> void:
	if not _interactive:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_pressing = true
				_hold_sec = 0.0
				_long_fired = false
				_press_pos = mb.position
			elif _pressing:
				_pressing = false
				if not _long_fired and mb.position.distance_to(_press_pos) < 12.0:
					tapped.emit(self)


func set_marker(kind: String) -> void:
	if _marker_layer == null:
		return
	for ch: Node in _marker_layer.get_children():
		ch.queue_free()
	modulate = Color.WHITE
	add_theme_stylebox_override("panel", ThemeFactory.card_style(_border_col, _bg_col))
	offset_transform_enabled = false
	offset_transform_position = Vector2.ZERO

	if kind == "":
		return
	if kind == "ban":
		modulate = Color(0.55, 0.55, 0.6, 1.0)
		var x_lbl: Label = Label.new()
		x_lbl.text = "✕"
		x_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		x_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		x_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		x_lbl.add_theme_color_override("font_color", Color("#EF4444"))
		x_lbl.add_theme_font_size_override("font_size", 42)
		x_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_marker_layer.add_child(x_lbl)
	elif kind == "pick_ally" or kind == "pick_enemy":
		var tint: Color = Color("#38BDF855") if kind == "pick_ally" else Color("#FB718555")
		var ov: ColorRect = ColorRect.new()
		ov.color = tint
		ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_marker_layer.add_child(ov)
		var badge: Label = Label.new()
		badge.text = "✓ TA" if kind == "pick_ally" else "ĐỊCH"
		badge.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		badge.add_theme_font_size_override("font_size", 18)
		badge.add_theme_color_override("font_color", Color("#FFFFFF"))
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_marker_layer.add_child(badge)
	elif kind == "selected":
		var sb: StyleBoxFlat = ThemeFactory.card_style(Color("#FACC15"), _bg_col)
		sb.set_border_width_all(5)
		add_theme_stylebox_override("panel", sb)
	elif kind == "swap":
		offset_transform_enabled = true
		offset_transform_position = Vector2(0.0, -12.0)
		var rib: PanelContainer = PanelContainer.new()
		rib.add_theme_stylebox_override("panel", ThemeFactory.pill(Color("#DC2626"), Color("#FCA5A5")))
		rib.set_anchors_preset(Control.PRESET_CENTER_TOP)
		rib.offset_top = 28.0
		rib.offset_left = -38.0
		rib.offset_right = 38.0
		rib.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_marker_layer.add_child(rib)
		var hb: HBoxContainer = HBoxContainer.new()
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 4)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rib.add_child(hb)
		if ResourceLoader.exists(ICON_SWAP):
			var ic: TextureRect = TextureRect.new()
			ic.texture = load(ICON_SWAP) as Texture2D
			ic.custom_minimum_size = Vector2(14.0, 14.0)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.add_child(ic)
		var lbl: Label = Label.new()
		lbl.text = "ĐỔI"
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(lbl)
	elif kind.begins_with("count:"):
		var n_str: String = kind.substr(6)
		var cbadge: PanelContainer = PanelContainer.new()
		var pst: StyleBoxFlat = ThemeFactory.pill(Color("#D4AF37"), Color("#FEF08A"))
		if is_mini:
			pst.content_margin_left = 4.0
			pst.content_margin_right = 4.0
			pst.content_margin_top = 0.0
			pst.content_margin_bottom = 0.0
		cbadge.add_theme_stylebox_override("panel", pst)
		cbadge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		cbadge.offset_left = -28.0 if is_mini else -38.0
		cbadge.offset_right = -2.0 if is_mini else -3.0
		cbadge.offset_top = -35.0 if is_mini else -46.0
		cbadge.offset_bottom = -18.0 if is_mini else -22.0
		cbadge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_marker_layer.add_child(cbadge)
		var clbl: Label = Label.new()
		clbl.text = "×%s" % n_str
		clbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		clbl.add_theme_font_size_override("font_size", 10 if is_mini else 13)
		clbl.add_theme_color_override("font_color", Color("#1C1917"))
		clbl.add_theme_constant_override("outline_size", 0)
		if ThemeFactory.font_bold() != null:
			clbl.add_theme_font_override("font", ThemeFactory.font_bold())
		clbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cbadge.add_child(clbl)


func set_affordable(ok: bool) -> void:
	_affordable = ok
	modulate = Color(1.0, 1.0, 1.0, 1.0) if ok else Color(0.55, 0.55, 0.62, 1.0)
	if _cost_badge != null:
		_cost_badge.add_theme_stylebox_override("panel", _cost_badge_ok if ok else _cost_badge_bad)


func set_cooldown(ratio: float) -> void:
	if _cooldown_mask == null:
		return
	var r: float = clampf(ratio, 0.0, 1.0)
	_cooldown_mask.visible = r > 0.01
	_cooldown_mask.anchor_bottom = r


func _on_portrait_ready(p_hero_id: String, tex: Texture2D) -> void:
	if not is_spell and p_hero_id == card_id and _portrait_rect != null and is_instance_valid(_portrait_rect):
		_portrait_rect.texture = tex


static func _border_for_cost(c: int) -> Color:
	if c <= 1:
		return Color("#94A3B8")
	if c == 2:
		return Color("#22C55E")
	if c == 3:
		return Color("#3B82F6")
	if c == 4:
		return Color("#A855F7")
	return Color("#D4AF37")
