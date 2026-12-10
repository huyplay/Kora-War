extends Control
## Animated Boot splash + background threaded GLB preloader routing cleanly to Lobby or QA scenes.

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
var _crest_ctrl: Control = null
var _bar_sheen: Control = null


func _ready() -> void:
	theme = ThemeFactory.build()
	if QA != null and QA.active and QA.scenario != "boot":
		call_deferred("_route_qa")
		return
	_decorate_castle_boot()
	_start_preload()


func _decorate_castle_boot() -> void:
	if bg_rect != null:
		bg_rect.visible = false
	var backdrop: Control = Control.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.draw.connect(func() -> void:
		var s: Vector2 = backdrop.size
		CcDraw.draw_grad_poly(
			backdrop,
			PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0.0), s, Vector2(0.0, s.y)]),
			Color("#1D1432"),
			Color("#090710"),
		)
		var c: Vector2 = s * 0.5
		backdrop.draw_circle(c + Vector2(0.0, -34.0), 220.0, Color(0.48, 0.24, 0.88, 0.14))
		backdrop.draw_arc(c + Vector2(0.0, -34.0), 245.0, 0.0, TAU, 64, Color(0.98, 0.80, 0.22, 0.12), 2.0, true)
	)
	add_child(backdrop)
	move_child(backdrop, 0)

	var pillars: CcSidePillars = CcSidePillars.new(0, 1, 58.0)
	add_child(pillars)
	move_child(pillars, 1)

	if center_panel != null:
		center_panel.custom_minimum_size = Vector2(640.0, 390.0)
		center_panel.add_theme_stylebox_override("panel", ThemeFactory.violet_modal_style())

	if center_vbox != null:
		_crest_ctrl = Control.new()
		_crest_ctrl.custom_minimum_size = Vector2(180.0, 112.0)
		_crest_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_crest_ctrl.draw.connect(func() -> void:
			var c: Vector2 = _crest_ctrl.size * 0.5 + Vector2(0.0, 6.0)
			# Crossed Royal Greatswords + Crowned Sapphire Shield + 3D Emerald Gem
			for sx: float in [-1.0, 1.0]:
				_crest_ctrl.draw_line(c + Vector2(-sx * 54.0, 34.0), c + Vector2(sx * 58.0, -44.0), Color("#09070F"), 9.0, true)
				_crest_ctrl.draw_line(c + Vector2(-sx * 54.0, 34.0), c + Vector2(sx * 58.0, -44.0), Color("#E2E8F0"), 5.0, true)
				_crest_ctrl.draw_circle(c + Vector2(-sx * 56.0, 36.0), 6.5, Color("#FACC15"))
			CcDraw.draw_crown_shield(_crest_ctrl, c, 44.0, Color("#2563EB"), Color("#FACC15"))
			CcDraw.draw_gem_3d(_crest_ctrl, c + Vector2(0.0, 8.0), 15.0, Color("#38BDF8"))
		)
		center_vbox.add_child(_crest_ctrl)
		center_vbox.move_child(_crest_ctrl, 0)

	if progress_bar != null:
		progress_bar.custom_minimum_size = Vector2(480.0, 26.0)
		progress_bar.add_theme_stylebox_override("background", ThemeFactory.pill(Color("#09070FE8"), Color("#D97706")))
		progress_bar.add_theme_stylebox_override("fill", ThemeFactory.pill(Color("#F59E0B"), Color("#FEF9C3")))
		progress_bar.clip_contents = true
		_bar_sheen = Control.new()
		_bar_sheen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_bar_sheen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bar_sheen.draw.connect(_draw_bar_sheen)
		progress_bar.add_child(_bar_sheen)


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
		return

	var heroes_map: Dictionary = GameData.model_bindings.get("heroes", {}) as Dictionary
	var structs_map: Dictionary = GameData.model_bindings.get("structures", {}) as Dictionary
	for map_dict: Dictionary in [heroes_map, structs_map]:
		for k: Variant in map_dict.keys():
			var p: String = str((map_dict[k] as Dictionary).get("path", ""))
			if p != "" and ResourceLoader.exists(p) and not GameData.preloaded.has(p):
				if ResourceLoader.load_threaded_request(p) == OK:
					_pending_paths.append(p)


func _process(delta: float) -> void:
	if _routed or (QA != null and QA.active):
		return
	_elapsed += delta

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
	if _bar_sheen != null:
		_bar_sheen.queue_redraw()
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
	var cycle: float = fposmod(_elapsed * 1.15, 1.35)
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
