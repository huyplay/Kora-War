class_name CardView
extends PanelContainer
## Mobile hero/spell card widget (116x152 standard, 64x84 mini).

const ICON_MANA := "res://assets/ui/icons/mana.svg"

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
var _affordable: bool = true
var _cost_badge_ok: StyleBoxFlat
var _cost_badge_bad: StyleBoxFlat


func _ready() -> void:
	if Portraits != null and not Portraits.portrait_ready.is_connected(_on_portrait_ready):
		Portraits.portrait_ready.connect(_on_portrait_ready)


func setup(p_card_id: String, p_uid: int = -1, p_mini: bool = false) -> void:
	card_id = p_card_id
	card_uid = p_uid
	is_mini = p_mini
	is_spell = DrawDeck.is_spell_id(card_id)

	custom_minimum_size = Vector2(64.0, 84.0) if is_mini else Vector2(116.0, 152.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	pivot_offset = custom_minimum_size * 0.5

	for ch: Node in get_children():
		ch.queue_free()

	var border_col: Color = Color("#D4AF37")
	var bg_col: Color = Color("#111827E8")
	var display_name: String = card_id
	var trait_col: Color = Color("#CBD5E1")

	if is_spell:
		var sp: Dictionary = GameData.get_spell(card_id) if GameData != null else {}
		cost = int(sp.get("cost", 2))
		display_name = str(sp.get("name", card_id))
		var sc: Color = Color(str(sp.get("color", "#38BDF8")))
		bg_col = sc.darkened(0.62)
		bg_col.a = 0.94
		border_col = Color("#D4AF37")
		trait_col = sc
	else:
		var h: Dictionary = GameData.get_hero(card_id) if GameData != null else {}
		cost = int(h.get("cost", 2))
		display_name = str(h.get("name", card_id))
		border_col = _border_for_cost(cost)
		var org: Dictionary = GameData.traits_origins.get(str(h.get("origin", "")), {}) as Dictionary
		trait_col = Color(str(org.get("color", "#38BDF8")))

	add_theme_stylebox_override("panel", ThemeFactory.card_style(border_col, bg_col))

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
		_portrait_rect.offset_bottom = -28.0 if not is_mini else -16.0
		_portrait_rect.modulate = trait_col.lightened(0.25)
	else:
		_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_portrait_rect.offset_bottom = -24.0 if not is_mini else -14.0
		if Portraits != null:
			_portrait_rect.texture = Portraits.get_portrait(card_id)
	root_box.add_child(_portrait_rect)

	# Cost pill top-left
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
	_cost_label.add_theme_font_size_override("font_size", 13 if is_mini else 15)
	if ThemeFactory.font_bold() != null:
		_cost_label.add_theme_font_override("font", ThemeFactory.font_bold())
	cost_hbox.add_child(_cost_label)

	# Origin / trait dot top-right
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

	# Bottom name plate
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
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_name_label.add_theme_font_size_override("font_size", 11 if is_mini else 16)
	if ThemeFactory.font_bold() != null:
		_name_label.add_theme_font_override("font", ThemeFactory.font_bold())
	name_bg.add_child(_name_label)

	# Cooldown dark mask
	_cooldown_mask = ColorRect.new()
	_cooldown_mask.color = Color(0.03, 0.05, 0.1, 0.72)
	_cooldown_mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cooldown_mask.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_cooldown_mask.anchor_bottom = 0.0
	_cooldown_mask.visible = false
	root_box.add_child(_cooldown_mask)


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

