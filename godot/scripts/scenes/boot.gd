extends Control
## Animated Boot splash + background threaded GLB preloader routing cleanly to Lobby or QA scenes.

const QA_ROUTES: Dictionary = {
	"models": "res://scenes/qa/model_gallery.tscn",
	"battle": "res://scenes/battle.tscn",
	"battle-spell": "res://scenes/battle.tscn",
	"battle-emote": "res://scenes/battle.tscn",
	"battle-vfx": "res://scenes/battle.tscn",
	"battle-perf": "res://scenes/battle.tscn",
	"lobby": "res://scenes/lobby.tscn",
	"chest": "res://scenes/lobby.tscn",
	"store": "res://scenes/lobby.tscn",
	"clan": "res://scenes/lobby.tscn",
	"event": "res://scenes/lobby.tscn",
	"deck": "res://scenes/deck_builder.tscn",
	"card-detail": "res://scenes/deck_builder.tscn",
	"draft-ban": "res://scenes/draft.tscn",
	"draft-pick": "res://scenes/draft.tscn",
	"mulligan": "res://scenes/mulligan.tscn",
	"result": "res://scenes/result.tscn",
	"settings": "res://scenes/lobby.tscn",
}

@onready var progress_bar: ProgressBar = $CenterBox/Panel/VBox/ProgressBar
@onready var status_lbl: Label = $CenterBox/Panel/VBox/StatusLabel

var _pending_paths: Array[String] = []
var _elapsed: float = 0.0
var _routed: bool = false


func _ready() -> void:
	theme = ThemeFactory.build()
	if QA != null and QA.active:
		call_deferred("_route_qa")
		return
	_start_preload()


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
	_pending_paths = still_waiting

	var timed_out: bool = _elapsed >= 6.0
	var all_done: bool = _pending_paths.is_empty()
	if (all_done or timed_out) and _elapsed >= 0.8:
		_routed = true
		if progress_bar != null:
			progress_bar.value = 100.0
		if status_lbl != null:
			status_lbl.text = "Sẵn sàng!"
		if ResourceLoader.exists(str(Router.SCENES.get("lobby", ""))):
			Router.go("lobby")
