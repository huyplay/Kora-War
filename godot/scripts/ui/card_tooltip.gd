class_name CardTooltip
extends PanelContainer
## Floating hero/spell stat & ability detail popup shown on card long-press.

var _vbox: VBoxContainer


func _ready() -> void:
	visible = false
	z_index = 80
	custom_minimum_size = Vector2(310.0, 180.0)
	add_theme_stylebox_override("panel", ThemeFactory.card_style(Color("#D4AF37"), Color("#0F172AF2")))
	_vbox = VBoxContainer.new()
	_vbox.add_theme_constant_override("separation", 6)
	add_child(_vbox)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		visible = false


func show_for(card_id: String, anchor_rect: Rect2) -> void:
	for ch: Node in _vbox.get_children():
		ch.queue_free()

	if DrawDeck.is_spell_id(card_id):
		var sp: Dictionary = GameData.get_spell(card_id)
		_add_title(str(sp.get("name", card_id)))
		_add_line("Phép · Chi phí: %s Mana · Hồi: %ss · Bán kính: %sm" % [
			str(sp.get("cost", 0)), str(sp.get("cooldown", 0)), str(sp.get("radius", 0))
		], Color("#7DD3FC"))
		_add_desc(str(sp.get("description", "")))
	else:
		var h: Dictionary = GameData.get_hero(card_id)
		_add_title("%s (%s Mana)" % [str(h.get("name", card_id)), str(h.get("cost", 0))])
		var org_id: String = str(h.get("origin", ""))
		var role_id: String = str(h.get("role", ""))
		var org_meta: Dictionary = GameData.traits_origins.get(org_id, {}) as Dictionary
		var role_meta: Dictionary = GameData.traits_roles.get(role_id, {}) as Dictionary
		var org_col: Color = Color(str(org_meta.get("color", "#7DD3FC")))
		_add_line("Tộc: %s · Hệ: %s" % [str(org_meta.get("name", org_id)), str(role_meta.get("name", role_id))], org_col)
		_add_line("Máu: %s · Công: %s · Tầm: %s · Tốc chạy: %s" % [
			str(h.get("hp", 0)), str(h.get("attack", 0)), str(h.get("range", 0)), str(h.get("speed", 0))
		], Color("#E2E8F0"))
		_add_line("Tốc đánh: %ss/đòn · Hồi chiêu: %ss" % [
			str(h.get("interval", 1.0)), str(h.get("skillCooldown", 8.0))
		], Color("#CBD5E1"))
		_add_line("Kỹ năng: %s" % str(h.get("ability", "")), Color("#FACC15"))
		_add_desc(str(h.get("description", "")))

	visible = true
	reset_size()
	var vp_size: Vector2 = get_viewport_rect().size
	var w: float = maxf(size.x, 320.0)
	var h_px: float = maxf(size.y, 190.0)
	var x: float = anchor_rect.end.x + 12.0
	if x + w > vp_size.x - 16.0:
		x = maxf(16.0, anchor_rect.position.x - w - 12.0)
	var y: float = clampf(anchor_rect.position.y, 16.0, maxf(16.0, vp_size.y - h_px - 16.0))
	position = Vector2(x, y)


func _add_title(t: String) -> void:
	var l: Label = Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", Color("#FACC15"))
	if ThemeFactory.font_bold() != null:
		l.add_theme_font_override("font", ThemeFactory.font_bold())
	_vbox.add_child(l)


func _add_line(t: String, col: Color) -> void:
	var l: Label = Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", col)
	_vbox.add_child(l)


func _add_desc(t: String) -> void:
	var l: Label = Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(290.0, 0.0)
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", Color("#F8FAFC"))
	_vbox.add_child(l)

