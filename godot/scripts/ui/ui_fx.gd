class_name UiFx
extends RefCounted
## Tactile mobile UI animations, primary gold CTA styling, and Vietnamese section titles.

const SFX_CLICK := "res://assets/audio/sfx/ui_click.wav"
const META_FLIP_TWEEN := &"_uifx_flip_tw"


static func wire_button(btn: Button) -> void:
	if btn == null:
		return
	btn.resized.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5
	)
	btn.pivot_offset = btn.custom_minimum_size * 0.5
	btn.button_down.connect(func() -> void:
		if not btn.disabled:
			var tw: Tween = btn.create_tween()
			tw.tween_property(btn, "scale", Vector2(0.94, 0.94), 0.06)
	)
	btn.button_up.connect(func() -> void:
		var tw: Tween = btn.create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	btn.pressed.connect(func() -> void:
		if AudioBus != null:
			AudioBus.play_sfx(SFX_CLICK, 0.05, -6.0)
	)


static func primary(btn: Button) -> void:
	if btn == null:
		return
	var normal: StyleBoxFlat = _gold_box(Color("#D4AF37"), Color("#FDE68A"))
	var hover: StyleBoxFlat = _gold_box(Color("#FACC15"), Color("#FEF08A"))
	var pressed: StyleBoxFlat = _gold_box(Color("#B48A1E"), Color("#FDE68A"))
	var dis: StyleBoxFlat = _gold_box(Color("#475569"), Color("#64748B"))
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", dis)
	btn.add_theme_color_override("font_color", Color("#1C1917"))
	btn.add_theme_color_override("font_hover_color", Color("#1C1917"))
	btn.add_theme_color_override("font_pressed_color", Color("#1C1917"))
	btn.add_theme_color_override("font_disabled_color", Color("#94A3B8"))
	if ThemeFactory.font_bold() != null:
		btn.add_theme_font_override("font", ThemeFactory.font_bold())
	btn.add_theme_font_size_override("font_size", 24)


static func panel_title(text_val: String) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text_val
	lbl.add_theme_color_override("font_color", Color("#FACC15"))
	lbl.add_theme_color_override("font_outline_color", Color("#0F172A"))
	lbl.add_theme_constant_override("outline_size", 6)
	lbl.add_theme_font_size_override("font_size", 30)
	if ThemeFactory.font_bold() != null:
		lbl.add_theme_font_override("font", ThemeFactory.font_bold())
	return lbl


static func _gold_box(bg: Color, border: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 20.0
	sb.content_margin_right = 20.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0
	return sb


static func shake_control(ctrl: Control, intensity_px: float = 9.0, duration: float = 0.34) -> void:
	if ctrl == null or not is_instance_valid(ctrl):
		return
	var shake_mult: float = 1.0
	if Session != null:
		shake_mult = clampf(float(Session.get_settings().get("shakeStrength", 1.0)), 0.0, 1.5)
	if shake_mult <= 0.01:
		return
	ctrl.offset_transform_enabled = true
	var steps: int = 8
	var dt_step: float = duration / float(steps)
	var tw: Tween = ctrl.create_tween()
	for i: int in range(steps):
		var trauma: float = 1.0 - float(i) / float(steps)
		var amp: float = intensity_px * trauma * trauma * shake_mult
		var ang_t: float = float(i) * 2.35
		var off: Vector2 = Vector2(sin(ang_t * 1.7) * amp, cos(ang_t * 2.3) * amp * 0.68)
		tw.tween_property(ctrl, "offset_transform_position", off, dt_step)
	tw.tween_property(ctrl, "offset_transform_position", Vector2.ZERO, 0.04)


static func spawn_shockwave_sparks(parent_layer: Control, center: Vector2, accent_col: Color, spark_count: int = 18) -> Control:
	if parent_layer == null or not is_instance_valid(parent_layer):
		return null
	var reduce_fl: bool = false
	if Session != null:
		reduce_fl = bool(Session.get_settings().get("reduceFlash", false))

	var fx: Control = Control.new()
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.z_index = 95
	parent_layer.add_child(fx)

	var dirs: Array[Vector2] = []
	var speeds: Array[float] = []
	for i: int in range(spark_count):
		var a: float = float(i) * TAU / float(spark_count) + sin(float(i) * 3.1) * 0.16
		dirs.append(Vector2(cos(a), sin(a)))
		speeds.append(115.0 + float((i * 37) % 95))

	var prog: Array[float] = [0.22 if (QA != null and QA.active) else 0.0]
	fx.draw.connect(func() -> void:
		var u: float = clampf(prog[0], 0.0, 1.0)
		var inv: float = 1.0 - u
		if not reduce_fl and u < 0.45:
			var fl_a: float = (1.0 - u / 0.45) * 0.28
			fx.draw_circle(center, lerpf(28.0, 185.0, u / 0.45), Color(accent_col.r, accent_col.g, accent_col.b, fl_a))
		# Dual expanding shockwave rings
		fx.draw_arc(center, lerpf(24.0, 210.0, ease(u, 0.35)), 0.0, TAU, 48, Color(accent_col.r, accent_col.g, accent_col.b, inv * 0.88), 4.0 * inv + 1.0, true)
		fx.draw_arc(center, lerpf(12.0, 145.0, ease(u, 0.5)), 0.0, TAU, 36, Color(1.0, 0.96, 0.78, inv * 0.75), 2.5 * inv + 0.8, true)
		# Flying diamond forge/chest sparks
		for idx: int in range(dirs.size()):
			var dist: float = speeds[idx] * ease(u, 0.42)
			var sp: Vector2 = center + dirs[idx] * dist + Vector2(0.0, u * u * 28.0)
			var r_s: float = (6.5 if idx % 3 == 0 else 4.5) * inv
			if r_s > 0.6:
				var nrm: Vector2 = dirs[idx]
				var perp: Vector2 = Vector2(-nrm.y, nrm.x)
				var d_pts: PackedVector2Array = PackedVector2Array([
					sp + nrm * r_s * 1.8,
					sp + perp * r_s * 0.7,
					sp - nrm * r_s * 1.4,
					sp - perp * r_s * 0.7,
				])
				var sc_col: Color = Color("#FEF9C3") if idx % 2 == 0 else accent_col.lightened(0.25)
				sc_col.a = inv
				fx.draw_colored_polygon(d_pts, sc_col)
	)

	var tw: Tween = fx.create_tween()
	tw.tween_method(func(v: float) -> void:
		prog[0] = v
		fx.queue_redraw()
	, prog[0], 1.0, 0.62)
	tw.tween_callback(fx.queue_free)
	return fx


static func spawn_currency_burst(
	parent_layer: Control,
	from_pos: Vector2,
	header: CcHeaderBar,
	gold_cnt: int = 7,
	gem_cnt: int = 3,
	xp_cnt: int = 2,
) -> void:
	if parent_layer == null or not is_instance_valid(parent_layer):
		return
	var items: Array[Dictionary] = []
	var vp_w: float = parent_layer.get_viewport_rect().size.x
	var gold_dst: Vector2 = header.gold_target_pos() if header != null else Vector2(vp_w - 140.0, 28.0)
	var gem_dst: Vector2 = header.gems_target_pos() if header != null else Vector2(vp_w - 295.0, 28.0)
	var xp_dst: Vector2 = header.xp_target_pos() if header != null else Vector2(180.0, 28.0)

	for i: int in range(gold_cnt):
		items.append({ "kind": "gold", "dst": gold_dst, "delay": float(i) * 0.045, "ang": float(i) * 0.9 + 0.2 })
	for j: int in range(gem_cnt):
		items.append({ "kind": "gem", "dst": gem_dst, "delay": 0.06 + float(j) * 0.06, "ang": float(j) * 1.4 + 1.1 })
	for k: int in range(xp_cnt):
		items.append({ "kind": "xp", "dst": xp_dst, "delay": 0.08 + float(k) * 0.07, "ang": float(k) * 1.8 + 2.4 })

	for idx: int in range(items.size()):
		var it: Dictionary = items[idx]
		var kind_s: String = str(it["kind"])
		var dst: Vector2 = it["dst"] as Vector2
		var delay_s: float = float(it["delay"])
		var scatter_ang: float = float(it["ang"])
		var scatter_pt: Vector2 = from_pos + Vector2(cos(scatter_ang), sin(scatter_ang)) * (36.0 + float((idx * 19) % 34))
		var ctrl_arc: Vector2 = (scatter_pt + dst) * 0.5 + Vector2(0.0, -95.0 - float((idx * 23) % 50))

		var token: Control = Control.new()
		token.custom_minimum_size = Vector2(32.0, 32.0)
		token.size = Vector2(32.0, 32.0)
		token.pivot_offset = Vector2(16.0, 16.0)
		token.position = from_pos - Vector2(16.0, 16.0)
		token.mouse_filter = Control.MOUSE_FILTER_IGNORE
		token.z_index = 98
		token.draw.connect(func() -> void:
			var tc: Vector2 = Vector2(16.0, 16.0)
			if kind_s == "gold":
				CcDraw.draw_coin_3d(token, tc, 12.5)
			elif kind_s == "gem":
				CcDraw.draw_gem_3d(token, tc, 12.0, Color("#22C55E"))
			else:
				CcDraw.draw_crown_shield(token, tc, 12.5, Color("#7C3AED"), Color("#FACC15"))
		)
		parent_layer.add_child(token)

		token.scale = Vector2(0.25, 0.25)
		var tw: Tween = token.create_tween()
		if delay_s > 0.0:
			tw.tween_interval(delay_s)
		tw.tween_property(token, "scale", Vector2(1.12, 1.12), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(token, "position", scatter_pt - Vector2(16.0, 16.0), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(u: float) -> void:
			var p: Vector2 = scatter_pt.lerp(ctrl_arc, u).lerp(ctrl_arc.lerp(dst, u), u)
			token.position = p - Vector2(16.0, 16.0)
			token.scale = Vector2.ONE * lerpf(1.08, 0.78, u)
		, 0.0, 1.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			if AudioBus != null and idx % 2 == 0:
				AudioBus.play_archetype_sfx("coin_fly", 0.09, -7.5)
			if header != null and is_instance_valid(header):
				header.pulse_well(kind_s)
			token.queue_free()
		)


static func spawn_rarity_flip_burst(fx_layer: Control, global_center: Vector2, rarity: String) -> void:
	if fx_layer == null or not is_instance_valid(fx_layer):
		return
	var r_low: String = rarity.strip_edges().to_lower()
	var accent_col: Color = Color("#38BDF8")
	var spark_count: int = 0
	if r_low == "legendary" or r_low == "4" or r_low == "huyền thoại":
		accent_col = Color("#FACC15")
		spark_count = 32
	elif r_low == "epic" or r_low == "3" or r_low == "sử thi":
		accent_col = Color("#D946EF")
		spark_count = 24
	elif r_low == "rare" or r_low == "2" or r_low == "thẻ hiếm" or r_low == "hiếm":
		accent_col = Color("#38BDF8")
		spark_count = 18
	elif r_low == "common" or r_low == "1" or r_low == "thẻ thường" or r_low == "thường":
		accent_col = Color("#94A3B8")
		spark_count = 10
	else:
		return
	var local_center: Vector2 = fx_layer.get_global_transform().affine_inverse() * global_center
	spawn_shockwave_sparks(fx_layer, local_center, accent_col, spark_count)


static func play_card_flip_3d(cv: Control, opts: Dictionary = {}) -> Tween:
	if cv == null or not is_instance_valid(cv):
		return null

	var juice: Dictionary = {}
	if GameData != null:
		var j_var: Variant = GameData.presentation().get("juice", {})
		if j_var is Dictionary:
			juice = j_var as Dictionary

	var flip_speed: float = clampf(float(juice.get("cardFlipSpeed", 1.0)), 0.15, 4.0)
	var flip_persp: float = clampf(float(juice.get("cardFlipPerspective", 0.38)), 0.05, 0.85)
	var flip_foil: float = clampf(float(juice.get("cardFlipFoilIntensity", 0.78)), 0.0, 1.5)
	if cv.has_method("_set_flip_juice_cache"):
		cv.call("_set_flip_juice_cache", flip_persp, flip_foil)

	var from_val: float = float(opts.get("from", 0.0))
	var to_val: float = float(opts.get("to", 1.0))
	var base_dur: float = maxf(0.05, float(opts.get("duration", 0.34)))
	var eff_dur: float = maxf(0.04, base_dur / flip_speed)
	var delay_val: float = maxf(0.0, float(opts.get("delay", 0.0)))
	var raw_dir: float = float(opts.get("dir", 1.0))
	var dir_val: float = 1.0 if is_zero_approx(raw_dir) else (1.0 if raw_dir > 0.0 else -1.0)
	var axis_val: float = clampf(float(opts.get("axis", 0.0)), 0.0, 1.0)
	var red_back_val: bool = bool(opts.get("red_back", false))

	var fx_layer: Control = null
	var fx_var: Variant = opts.get("fx_layer", null)
	if fx_var is Control and is_instance_valid(fx_var as Control):
		fx_layer = fx_var as Control

	var rarity_str: String = str(opts.get("rarity", "")).strip_edges()
	var has_explicit_rarity: bool = opts.has("rarity") and rarity_str != ""
	if rarity_str == "":
		var tier_var: Variant = cv.get("_rarity_tier")
		if tier_var is int:
			var tier_i: int = tier_var as int
			if tier_i >= 4:
				rarity_str = "legendary"
			elif tier_i == 3:
				rarity_str = "epic"
			elif tier_i == 2:
				rarity_str = "rare"

	var on_midpoint: Callable = Callable()
	var mid_var: Variant = opts.get("on_midpoint", null)
	if mid_var is Callable:
		on_midpoint = mid_var as Callable

	var on_done: Callable = Callable()
	var done_var: Variant = opts.get("on_done", null)
	if done_var is Callable:
		on_done = done_var as Callable

	if cv.has_meta(META_FLIP_TWEEN):
		var prev_var: Variant = cv.get_meta(META_FLIP_TWEEN)
		if prev_var is Tween and (prev_var as Tween).is_valid():
			(prev_var as Tween).kill()

	if cv.has_method("set_flip_3d"):
		cv.call("set_flip_3d", from_val, 0.0, 0.0, dir_val, axis_val, red_back_val)

	var tw: Tween = cv.create_tween()
	cv.set_meta(META_FLIP_TWEEN, tw)
	if delay_val > 0.0:
		tw.tween_interval(delay_val)

	var dur_first: float = maxf(0.015, eff_dur * 0.44)
	var dur_second: float = maxf(0.020, eff_dur * 0.56)

	tw.tween_method(func(p: float) -> void:
		if is_instance_valid(cv) and cv.has_method("set_flip_3d"):
			cv.call("set_flip_3d", p, 0.0, 0.0, dir_val, axis_val, red_back_val)
	, from_val, 0.5, dur_first).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)

	tw.tween_callback(func() -> void:
		if on_midpoint.is_valid():
			on_midpoint.call()
		if AudioBus != null:
			AudioBus.play_archetype_sfx("card_flip", 0.08, -5.0)
			if to_val > 0.5:
				var rl: String = rarity_str.to_lower()
				if rl == "legendary" or rl == "4":
					AudioBus.play_archetype_sfx("card_reveal_legendary", 0.04, -6.5)
				elif rl == "epic" or rl == "3":
					AudioBus.play_archetype_sfx("card_reveal_epic", 0.05, -7.0)
				elif rl == "rare" or rl == "2":
					AudioBus.play_archetype_sfx("card_reveal_rare", 0.06, -7.5)
		if fx_layer != null and is_instance_valid(fx_layer) and is_instance_valid(cv):
			var rl_fx: String = rarity_str.to_lower()
			if (
				rl_fx == "rare" or rl_fx == "2"
				or rl_fx == "epic" or rl_fx == "3"
				or rl_fx == "legendary" or rl_fx == "4"
				or (has_explicit_rarity and (rl_fx == "common" or rl_fx == "1"))
			):
				var g_rect: Rect2 = cv.get_global_rect()
				var g_center: Vector2 = g_rect.position + g_rect.size * 0.5
				if g_rect.size.x < 4.0:
					g_center = cv.global_position + cv.custom_minimum_size * 0.5
				spawn_rarity_flip_burst(fx_layer, g_center, rarity_str)
	)

	tw.tween_method(func(p: float) -> void:
		if is_instance_valid(cv) and cv.has_method("set_flip_3d"):
			cv.call("set_flip_3d", p, 0.0, 0.0, dir_val, axis_val, red_back_val)
	, 0.5, to_val, dur_second).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	tw.tween_callback(func() -> void:
		if is_instance_valid(cv):
			if is_equal_approx(to_val, 1.0) and cv.has_method("reset_flip_3d"):
				cv.call("reset_flip_3d")
			elif cv.has_method("set_flip_3d"):
				cv.call("set_flip_3d", to_val, 0.0, 0.0, dir_val, axis_val, red_back_val)
		if on_done.is_valid():
			on_done.call()
	)
	return tw


