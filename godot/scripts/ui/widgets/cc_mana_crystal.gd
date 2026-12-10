class_name CcManaCrystal
extends Control
## 6-sided faceted Castle Crush Mana Crystal (supports cost badge, recessed sockets, fractional charging core & MANA X2 overdrive).

var cost_value: int = 3
var active: bool = true
var empty_slot: bool = false
var charge_ratio: float = -1.0
var overdrive: bool = false
var show_number: bool = true
var font_px: int = 18


func _init(p_cost: int = 3, p_show_num: bool = true) -> void:
	cost_value = p_cost
	show_number = p_show_num
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_state(
	p_cost: int,
	p_active: bool = true,
	p_empty: bool = false,
	p_charge: float = -1.0,
	p_overdrive: bool = false,
) -> void:
	cost_value = p_cost
	active = p_active
	empty_slot = p_empty
	charge_ratio = p_charge
	overdrive = p_overdrive
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var rad: float = minf(size.x, size.y) * 0.46
	CcDraw.draw_mana_hex(self, c, rad, active, empty_slot, false, charge_ratio, overdrive)
	if show_number and not empty_slot:
		var f: Font = ThemeFactory.font_bold()
		if f != null:
			var fs: int = maxi(11, int(round(rad * 1.05))) if font_px <= 0 else font_px
			var txt: String = str(cost_value)
			var baseline_y: float = c.y + float(fs) * 0.36
			var num_col: Color = Color("#FFFBEB") if overdrive else Color("#FFFFFF")
			draw_string_outline(f, Vector2(0.0, baseline_y), txt, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, 6, Color("#06101E"))
			draw_string(f, Vector2(0.0, baseline_y), txt, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, num_col)
