extends Node
## Screen router with modal overlay stack (settings, confirm, tooltips).

signal route_changed(scene_path: String)

const SCENES: Dictionary = {
	"boot": "res://scenes/boot.tscn",
	"lobby": "res://scenes/lobby.tscn",
	"deck": "res://scenes/deck_builder.tscn",
	"draft": "res://scenes/draft.tscn",
	"mulligan": "res://scenes/mulligan.tscn",
	"battle": "res://scenes/battle.tscn",
	"result": "res://scenes/result.tscn",
	"settings": "res://scenes/settings_popup.tscn",
}

var current_route: String = "boot"
var last_requested_route: String = ""
var suppress_navigation: bool = false
var _overlay_stack: Array[Control] = []
var _overlay_layer: CanvasLayer = null


func _ready() -> void:
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.layer = 50
	add_child(_overlay_layer)


func go(route_name: String) -> Error:
	clear_overlays()
	last_requested_route = route_name
	if suppress_navigation:
		current_route = route_name
		return OK
	var path: String = str(SCENES.get(route_name, route_name))
	if not ResourceLoader.exists(path):
		push_error("Router: missing scene %s" % path)
		return ERR_FILE_NOT_FOUND
	current_route = route_name
	var err: Error = get_tree().change_scene_to_file(path)
	if err == OK:
		route_changed.emit(path)
	return err


func push_overlay(scene_path: String) -> Control:
	if not ResourceLoader.exists(scene_path):
		push_error("Router: missing overlay %s" % scene_path)
		return null
	var packed: PackedScene = load(scene_path) as PackedScene
	if packed == null:
		return null
	var ctrl: Control = packed.instantiate() as Control
	if ctrl == null:
		return null
	_overlay_layer.add_child(ctrl)
	_overlay_stack.append(ctrl)
	return ctrl


func pop_overlay() -> void:
	if _overlay_stack.is_empty():
		return
	var top: Control = _overlay_stack.pop_back() as Control
	if is_instance_valid(top):
		top.queue_free()


func clear_overlays() -> void:
	for ctrl: Control in _overlay_stack:
		if is_instance_valid(ctrl):
			ctrl.queue_free()
	_overlay_stack.clear()

