extends Control
## Animated Boot splash + background threaded GLB preloader routing cleanly to Lobby or QA scenes.

const QA_BOOT_PHASE: float = 0.45

const QA_ROUTES: Dictionary = {
	"models": "res://scenes/qa/model_gallery.tscn",
	"battle": "res://scenes/battle.tscn",
	"battle-spell": "res://scenes/battle.tscn",
	"battle-spells": "res://scenes/battle.tscn",
	"battle-spells-support": "res://scenes/battle.tscn",
	"battle-spells-tactical": "res://scenes/battle.tscn",
	"battle-x2": "res://scenes/battle.tscn",
	"battle-emote": "res://scenes/battle.tscn",
	"battle-vfx": "res://scenes/battle.tscn",
	"battle-perf": "res://scenes/battle.tscn",
	"battle-cancel": "res://scenes/battle.tscn",
	"lobby": "res://scenes/lobby.tscn",
	"chest": "res://scenes/lobby.tscn",
	"chest-summary": "res://scenes/lobby.tscn",
	"chest-flip-mid": "res://scenes/lobby.tscn",
	"store": "res://scenes/lobby.tscn",
	"store-flip-mid": "res://scenes/lobby.tscn",
	"clan": "res://scenes/lobby.tscn",
	"event": "res://scenes/lobby.tscn",
	"codex": "res://scenes/lobby.tscn",
	"ranking": "res://scenes/lobby.tscn",
	"pvp": "res://scenes/lobby.tscn",
	"history": "res://scenes/lobby.tscn",
	"quests": "res://scenes/lobby.tscn",
	"deck": "res://scenes/deck_builder.tscn",
	"deck-clean": "res://scenes/deck_builder.tscn",
	"deck-card-action": "res://scenes/deck_builder.tscn",
	"deck-slots": "res://scenes/deck_builder.tscn",
	"card-detail": "res://scenes/deck_builder.tscn",
	"card-detail-back": "res://scenes/deck_builder.tscn",
	"forge-upgrade": "res://scenes/deck_builder.tscn",
	"sandbox": "res://scenes/battle.tscn",
	"draft-ban": "res://scenes/draft.tscn",
	"draft-pick": "res://scenes/draft.tscn",
	"draft-flip-mid": "res://scenes/draft.tscn",
	"campaign": "res://scenes/campaign.tscn",
	"campaign-ch2": "res://scenes/campaign.tscn",
	"campaign-stage": "res://scenes/campaign.tscn",
	"campaign-nightmare": "res://scenes/campaign.tscn",
	"campaign-daily": "res://scenes/campaign.tscn",
	"mulligan": "res://scenes/mulligan.tscn",
	"mulligan-flip": "res://scenes/mulligan.tscn",
	"vs-intro": "res://scenes/mulligan.tscn",
	"result": "res://scenes/result.tscn",
	"result-defeat": "res://scenes/result.tscn",
	"result-campaign": "res://scenes/result.tscn",
	"result-nightmare": "res://scenes/result.tscn",
	"settings": "res://scenes/lobby.tscn",
}

@onready var bg_rect: TextureRect = $Background
@onready var center_panel: PanelContainer = $CenterBox/Panel
@onready var center_vbox: VBoxContainer = $CenterBox/Panel/VBox
@onready var progress_bar: ProgressBar = $CenterBox/Panel/VBox/ProgressBar
@onready var status_lbl: Label = $CenterBox/Panel/VBox/StatusLabel

var _pending_paths: Array[String] = []
var _elapsed: float = 0.0
var _routed: bool = false
var _backdrop: Control = null
var _panel_rivets: Control = null
var _panel_pop_tw: Tween = null
var _crest_ctrl: Control = null
var _bar_sheen: Control = null


func _ready() -> void:
	theme = ThemeFactory.build()
	if QA != null and QA.active and QA.scenario != "boot":
		call_deferred("_route_qa")
		return
	if QA != null and QA.active:
		_elapsed = QA_BOOT_PHASE
	_decorate_castle_boot()
	_start_preload()


func _exit_tree() -> void:
	if _panel_pop_tw != null and _panel_pop_tw.is_valid():
		_panel_pop_tw.kill()
	_panel_pop_tw = null


func _anim_phase() -> float:
	if QA != null and QA.active:
		return QA_BOOT_PHASE
	return _elapsed


func _decorate_castle_boot() -> void:
	if bg_rect != null:
		bg_rect.visible = false
	_backdrop = Control.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.draw.connect(_draw_backdrop)
	add_child(_backdrop)
	move_child(_backdrop, 0)

	var pillars: CcSidePillars = CcSidePillars.new(0, 1, 58.0)
	add_child(pillars)
	move_child(pillars, 1)

	if center_panel != null:
		center_panel.custom_minimum_size = Vector2(640.0, 390.0)
		center_panel.add_theme_stylebox_override("panel", ThemeFactory.violet_modal_style())
		center_panel.pivot_offset = center_panel.custom_minimum_size * 0.5
		center_panel.resized.connect(func() -> void:
			if center_panel != null and is_instance_valid(center_panel):
				center_panel.pivot_offset = center_panel.size * 0.5
		)

		_panel_rivets = Control.new()
		_panel_rivets.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_panel_rivets.z_index = 4
		_panel_rivets.draw.connect(_draw_panel_rivets)
		center_panel.add_child(_panel_rivets)

		var instant_pop: bool = (QA != null and QA.active) or OS.has_feature("headless") or DisplayServer.get_name() == "headless"
		if instant_pop:
			center_panel.scale = Vector2.ONE
			center_panel.modulate.a = 1.0
		else:
			center_panel.scale = Vector2(0.90, 0.90)
			center_panel.modulate.a = 0.0
			_panel_pop_tw = create_tween().set_parallel(true)
			_panel_pop_tw.tween_property(center_panel, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_panel_pop_tw.tween_property(center_panel, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	if center_vbox != null:
		_crest_ctrl = Control.new()
		_crest_ctrl.custom_minimum_size = Vector2(200.0, 126.0)
		_crest_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_crest_ctrl.draw.connect(_draw_crest)
		center_vbox.add_child(_crest_ctrl)
		center_vbox.move_child(_crest_ctrl, 0)

	if progress_bar != null:
		progress_bar.custom_minimum_size = Vector2(480.0, 26.0)
		progress_bar.add_theme_stylebox_override("background", ThemeFactory.pill(Color("#09070FE8"), Color("#D97706")))
		progress_bar.add_theme_stylebox_override("fill", ThemeFactory.pill(Color("#F59E0B"), Color("#FEF9C3")))
		progress_bar.clip_contents = true
		if QA != null and QA.active:
			progress_bar.value = 64.0
		_bar_sheen = Control.new()
		_bar_sheen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_bar_sheen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bar_sheen.draw.connect(_draw_bar_sheen)
		progress_bar.add_child(_bar_sheen)


func _draw_backdrop() -> void:
	if _backdrop == null:
		return
	var s: Vector2 = _backdrop.size
	if s.x <= 1.0 or s.y <= 1.0:
		return
	var phase: float = _anim_phase()

	CcDraw.draw_grad_poly(
		_backdrop,
		PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0.0), s, Vector2(0.0, s.y)]),
		Color("#1D1432"),
		Color("#090710"),
	)

	var c: Vector2 = s * 0.5 + Vector2(0.0, -24.0)
	_backdrop.draw_circle(c, 260.0, Color(0.42, 0.20, 0.84, 0.13))
	_backdrop.draw_circle(c, 168.0, Color(0.22, 0.62, 0.96, 0.08))

	# Dual counter-rotating engraved gold astrolabe rings
	var r_out: float = minf(s.x, s.y) * 0.44
	var r_in: float = r_out * 0.72
	var ang_cw: float = phase * 0.22
	var ang_ccw: float = -phase * 0.34
	var gold_outer: Color = Color(0.98, 0.82, 0.26, 0.26)
	var gold_fine: Color = Color(0.99, 0.90, 0.48, 0.18)
	var cyan_arc: Color = Color(0.38, 0.80, 0.98, 0.18)

	# Outer clockwise astrolabe ring + 24 engraved degree ticks + 4 ornate arc brackets
	_backdrop.draw_arc(c, r_out, 0.0, TAU, 72, gold_outer, 2.2, true)
	_backdrop.draw_arc(c, r_out - 12.0, 0.0, TAU, 64, gold_fine, 1.2, true)
	for ti: int in range(24):
		var tang: float = ang_cw + float(ti) * (TAU / 24.0)
		var dir_t: Vector2 = Vector2(cos(tang), sin(tang))
		var is_card: bool = (ti % 6 == 0)
		var r0: float = r_out - (20.0 if is_card else 12.0)
		var r1: float = r_out + (14.0 if is_card else 4.0)
		_backdrop.draw_line(
			c + dir_t * r0,
			c + dir_t * r1,
			Color(0.99, 0.88, 0.36, 0.34) if is_card else gold_fine,
			2.4 if is_card else 1.2,
			true,
		)
		if is_card:
			var tip: Vector2 = c + dir_t * (r_out + 18.0)
			var perp: Vector2 = Vector2(-dir_t.y, dir_t.x)
			var dia: PackedVector2Array = PackedVector2Array([
				tip + dir_t * 6.0,
				tip + perp * 4.2,
				tip - dir_t * 6.0,
				tip - perp * 4.2,
			])
			_backdrop.draw_colored_polygon(dia, Color(0.99, 0.88, 0.36, 0.38))

	for qi: int in range(4):
		var a_start: float = ang_cw + float(qi) * (PI * 0.5) + 0.16
		var a_end: float = a_start + 0.92
		_backdrop.draw_arc(c, r_out + 6.0, a_start, a_end, 20, Color(0.98, 0.82, 0.24, 0.24), 2.4, true)

	# Inner counter-clockwise astrolabe ring + 16 rune ticks + 8 compass spokes + orbital gems
	_backdrop.draw_arc(c, r_in, 0.0, TAU, 64, gold_outer, 1.8, true)
	_backdrop.draw_arc(c, r_in - 9.0, 0.0, TAU, 56, cyan_arc, 1.2, true)
	for ri: int in range(16):
		var rang: float = ang_ccw + float(ri) * (TAU / 16.0)
		var rdir: Vector2 = Vector2(cos(rang), sin(rang))
		var is_major: bool = (ri % 2 == 0)
		_backdrop.draw_line(
			c + rdir * (r_in - 10.0),
			c + rdir * (r_in + (7.0 if is_major else 3.0)),
			gold_outer if is_major else gold_fine,
			1.8 if is_major else 1.1,
			true,
		)
		if ri % 4 == 0:
			var node_p: Vector2 = c + rdir * r_in
			_backdrop.draw_circle(node_p, 5.5, Color(0.98, 0.82, 0.24, 0.20))
			_backdrop.draw_circle(node_p, 2.6, Color(0.99, 0.95, 0.68, 0.52))
	for si: int in range(8):
		var sang: float = ang_ccw + float(si) * (TAU / 8.0) + 0.2
		var sdir: Vector2 = Vector2(cos(sang), sin(sang))
		_backdrop.draw_line(c + sdir * (r_in * 0.45), c + sdir * (r_in - 12.0), Color(0.98, 0.82, 0.26, 0.08), 1.1, true)

	# Gentle drifting golden ember motes
	for mi: int in range(24):
		var seed_x: float = float((mi * 47 + 13) % 92) * 0.01 + 0.04
		var seed_y: float = float((mi * 61 + 29) % 100) * 0.01
		var rise_spd: float = 0.045 + float(mi % 5) * 0.014
		var sway_f: float = 0.9 + float(mi % 4) * 0.35
		var y_u: float = fposmod(seed_y - phase * rise_spd, 1.0)
		var x_px: float = seed_x * s.x + sin(phase * sway_f + float(mi) * 1.7) * 16.0
		var y_px: float = y_u * s.y
		var edge_fade: float = sin(PI * y_u)
		var pulse_m: float = 0.65 + 0.35 * sin(phase * 3.1 + float(mi) * 2.3)
		var alpha_m: float = clampf(edge_fade * pulse_m * 0.78, 0.0, 0.85)
		if alpha_m <= 0.02:
			continue
		var rad_m: float = 2.0 + float(mi % 3) * 0.85
		var mp: Vector2 = Vector2(x_px, y_px)
		var halo_c: Color = Color(0.98, 0.72, 0.14, alpha_m * 0.34) if mi % 3 != 0 else Color(0.99, 0.88, 0.38, alpha_m * 0.34)
		var core_c: Color = Color(1.0, 0.96, 0.72, alpha_m) if mi % 2 == 0 else Color(0.98, 0.78, 0.22, alpha_m)
		_backdrop.draw_circle(mp, rad_m * 2.3, halo_c)
		var spark: PackedVector2Array = PackedVector2Array([
			mp + Vector2(0.0, -rad_m * 1.35),
			mp + Vector2(rad_m * 0.85, 0.0),
			mp + Vector2(0.0, rad_m * 1.35),
			mp + Vector2(-rad_m * 0.85, 0.0),
		])
		_backdrop.draw_colored_polygon(spark, core_c)


func _draw_panel_rivets() -> void:
	if _panel_rivets == null:
		return
	var ms: Vector2 = _panel_rivets.size
	if ms.x <= 8.0 or ms.y <= 8.0:
		return
	# Chamfered gold corner brackets + forged gold rivets at all 4 panel corners
	var arm: float = 20.0
	var thick: float = 5.5
	var corners: Array[Array] = [
		[Vector2(-8.0, -6.0), Vector2(1.0, 1.0)],
		[Vector2(ms.x + 8.0, -6.0), Vector2(-1.0, 1.0)],
		[Vector2(-8.0, ms.y + 8.0), Vector2(1.0, -1.0)],
		[Vector2(ms.x + 8.0, ms.y + 8.0), Vector2(-1.0, -1.0)],
	]
	for entry: Array in corners:
		var corner_p: Vector2 = entry[0] as Vector2
		var d: Vector2 = entry[1] as Vector2
		var gusset: PackedVector2Array = PackedVector2Array([
			corner_p + Vector2(d.x * 4.0, 0.0),
			corner_p + Vector2(d.x * arm, 0.0),
			corner_p + Vector2(d.x * (arm - 3.0), d.y * thick),
			corner_p + Vector2(d.x * thick, d.y * thick),
			corner_p + Vector2(d.x * thick, d.y * (arm - 3.0)),
			corner_p + Vector2(0.0, d.y * arm),
			corner_p + Vector2(0.0, d.y * 4.0),
		])
		_panel_rivets.draw_colored_polygon(CcDraw.shift_poly(gusset, Vector2(0.0, 1.5)), Color(0.0, 0.0, 0.0, 0.52))
		CcDraw.draw_grad_poly(_panel_rivets, gusset, Color("#FEF08A"), Color("#92400E"))
		_panel_rivets.draw_polyline(CcDraw.close_polyline(gusset), Color("#09070F"), 1.3, true)
		CcDraw.draw_rivet(_panel_rivets, corner_p + Vector2(d.x * 5.2, d.y * 5.2), 4.2, true)


func _draw_crest() -> void:
	if _crest_ctrl == null:
		return
	var phase: float = _anim_phase()
	var bob_y: float = sin(phase * 2.1) * 4.5
	var breath: float = 0.5 + 0.5 * sin(phase * 2.4)
	var c: Vector2 = _crest_ctrl.size * 0.5 + Vector2(0.0, 6.0 + bob_y)

	# Rotating radiant halo + breathing royal aura behind crest
	_crest_ctrl.draw_circle(c, 58.0 + breath * 5.0, Color(0.98, 0.80, 0.22, 0.10 + breath * 0.06))
	_crest_ctrl.draw_circle(c, 42.0 + breath * 3.0, Color(0.22, 0.74, 0.97, 0.12 + breath * 0.06))
	var ray_rot: float = phase * 0.52
	for ri: int in range(12):
		var a: float = ray_rot + float(ri) * (TAU / 12.0)
		var ray_len: float = (62.0 if ri % 2 == 0 else 48.0) + breath * 3.5
		var half_a: float = 0.095 if ri % 2 == 0 else 0.068
		var r_col: Color = Color(0.99, 0.90, 0.38, 0.22) if ri % 2 == 0 else Color(0.38, 0.80, 0.98, 0.16)
		var wedge: PackedVector2Array = PackedVector2Array([
			c,
			c + Vector2(cos(a - half_a), sin(a - half_a)) * ray_len,
			c + Vector2(cos(a + half_a), sin(a + half_a)) * ray_len,
		])
		_crest_ctrl.draw_colored_polygon(wedge, r_col)
	_crest_ctrl.draw_arc(c, 52.0, 0.0, TAU, 40, Color(0.99, 0.88, 0.34, 0.30), 1.6, true)
	for ni: int in range(4):
		var na: float = -ray_rot * 1.4 + float(ni) * (PI * 0.5)
		_crest_ctrl.draw_circle(c + Vector2(cos(na), sin(na)) * 52.0, 2.6, Color("#FEF9C3"))

	# Crossed Royal Greatswords + Crowned Sapphire Shield + 3D Sapphire Gem
	for sx: float in [-1.0, 1.0]:
		_crest_ctrl.draw_line(c + Vector2(-sx * 54.0, 34.0), c + Vector2(sx * 58.0, -44.0), Color("#09070F"), 9.0, true)
		_crest_ctrl.draw_line(c + Vector2(-sx * 54.0, 34.0), c + Vector2(sx * 58.0, -44.0), Color("#E2E8F0"), 5.0, true)
		_crest_ctrl.draw_circle(c + Vector2(-sx * 56.0, 36.0), 6.5, Color("#FACC15"))
	CcDraw.draw_crown_shield(_crest_ctrl, c, 44.0, Color("#2563EB"), Color("#FACC15"))
	CcDraw.draw_gem_3d(_crest_ctrl, c + Vector2(0.0, 8.0), 15.0, Color("#38BDF8"))


func _route_qa() -> void:
	var target: String = str(QA_ROUTES.get(QA.scenario, ""))
	if target == "" and QA.scenario.begins_with("battle"):
		target = "res://scenes/battle.tscn"
	if target != "" and ResourceLoader.exists(target):
		Router.go(target)
	elif ResourceLoader.exists(str(Router.SCENES.get("lobby", ""))):
		Router.go("lobby")


func _start_preload() -> void:
	if GameData == null or DisplayServer.get_name() == "headless":
		_pending_paths.clear()
		if progress_bar != null:
			progress_bar.value = 100.0
		if status_lbl != null:
			status_lbl.text = "Sẵn sàng!"
		return

	var heroes_map: Dictionary = GameData.model_bindings.get("heroes", {}) as Dictionary
	var structs_map: Dictionary = GameData.model_bindings.get("structures", {}) as Dictionary
	var is_qa: bool = QA != null and QA.active
	var qa_total: int = 0
	for map_dict: Dictionary in [heroes_map, structs_map]:
		for k: Variant in map_dict.keys():
			var p: String = str((map_dict[k] as Dictionary).get("path", ""))
			if p != "" and ResourceLoader.exists(p):
				qa_total += 1
				if not is_qa and not GameData.preloaded.has(p):
					if ResourceLoader.load_threaded_request(p) == OK:
						_pending_paths.append(p)
	if is_qa:
		var qa_tot: int = maxi(1, qa_total)
		var qa_done: int = clampi(int(round(float(qa_tot) * 0.64)), 1, qa_tot)
		if status_lbl != null:
			status_lbl.text = "Đang nạp tài nguyên 3D… %d/%d" % [qa_done, qa_tot]
		return
	var done_count: int = GameData.preloaded.size()
	var total_count: int = maxi(1, done_count + _pending_paths.size())
	if status_lbl != null:
		status_lbl.text = "Đang nạp tài nguyên 3D… %d/%d" % [done_count, total_count]


func _process(delta: float) -> void:
	if QA != null and QA.active:
		return
	_elapsed += delta
	if DisplayServer.get_name() != "headless":
		if _backdrop != null:
			_backdrop.queue_redraw()
		if _crest_ctrl != null:
			_crest_ctrl.queue_redraw()
		if _bar_sheen != null:
			_bar_sheen.queue_redraw()
	if _routed:
		return

	var still_waiting: Array[String] = []
	for p: String in _pending_paths:
		var st: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(p)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			still_waiting.append(p)
		elif st == ResourceLoader.THREAD_LOAD_LOADED:
			GameData.preloaded[p] = ResourceLoader.load_threaded_get(p)

	var done_count: int = GameData.preloaded.size()
	var total_count: int = maxi(1, done_count + still_waiting.size())
	if progress_bar != null:
		progress_bar.value = clampf((float(done_count) / float(total_count)) * 100.0, 15.0, 100.0)
	if status_lbl != null:
		status_lbl.text = "Đang nạp tài nguyên 3D… %d/%d" % [done_count, total_count]
	_pending_paths = still_waiting

	var timed_out: bool = _elapsed >= 6.0
	var all_done: bool = _pending_paths.is_empty()
	if (all_done or timed_out) and _elapsed >= 0.8:
		_routed = true
		_finish_boot()


func _finish_boot() -> void:
	var skip_remote: bool = OS.has_feature("headless") or DisplayServer.get_name() == "headless" or (QA != null and QA.active) or GameData == null
	if not skip_remote:
		var base_url: String = ""
		if PvpClient != null and str(PvpClient.base_url).strip_edges() != "":
			base_url = str(PvpClient.base_url).strip_edges()
		elif Session != null:
			base_url = str(Session.get_settings().get("serverUrl", "http://127.0.0.1:8787")).strip_edges()
		if base_url != "":
			if status_lbl != null:
				status_lbl.text = "Đồng bộ cấu hình…"
			await GameData.sync_remote(base_url, 2.5)
			if not is_inside_tree():
				return

	if progress_bar != null:
		progress_bar.value = 100.0
	if _bar_sheen != null:
		_bar_sheen.queue_redraw()
	if status_lbl != null:
		status_lbl.text = "Sẵn sàng!"
	if ResourceLoader.exists(str(Router.SCENES.get("lobby", ""))):
		Router.go("lobby")


func _draw_bar_sheen() -> void:
	if progress_bar == null or _bar_sheen == null:
		return
	var s: Vector2 = _bar_sheen.size
	var ratio: float = clampf(progress_bar.value / maxf(1.0, progress_bar.max_value), 0.0, 1.0)
	var fill_w: float = (s.x - 6.0) * ratio
	if fill_w <= 12.0:
		return
	# Upper metallic specular bevel strip along filled progress
	_bar_sheen.draw_rect(Rect2(4.0, 3.0, fill_w - 2.0, 5.0), Color(1.0, 0.98, 0.82, 0.34))
	# Sweeping warm gold-white sheen ribbon
	var cycle: float = fposmod(_anim_phase() * 1.15, 1.35)
	var sx: float = lerpf(-48.0, fill_w + 36.0, clampf(cycle / 1.35, 0.0, 1.0))
	var x0: float = clampf(sx - 24.0, 3.0, fill_w)
	var x1: float = clampf(sx + 16.0, 3.0, fill_w)
	var x2: float = clampf(sx + 34.0, 3.0, fill_w)
	var x3: float = clampf(sx - 6.0, 3.0, fill_w)
	if x1 > x0 + 2.0:
		var sheen_poly: PackedVector2Array = PackedVector2Array([
			Vector2(x3, 2.0),
			Vector2(x2, 2.0),
			Vector2(x1, s.y - 2.0),
			Vector2(x0, s.y - 2.0),
		])
		_bar_sheen.draw_colored_polygon(sheen_poly, Color(1.0, 0.96, 0.72, 0.45))
