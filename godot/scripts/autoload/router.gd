extends Node
## Screen router with modal overlay stack (settings, confirm, tooltips)
## and a persistent Castle Crush iron-and-oak portcullis gate transition.

signal route_changed(scene_path: String)

const SCENES: Dictionary = {
	"boot": "res://scenes/boot.tscn",
	"lobby": "res://scenes/lobby.tscn",
	"deck": "res://scenes/deck_builder.tscn",
	"campaign": "res://scenes/campaign.tscn",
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

var _gate_layer: CanvasLayer = null
var _gate_root: Control = null
var _left_door: Control = null
var _right_door: Control = null
var _transitioning: bool = false


func _ready() -> void:
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.layer = 50
	add_child(_overlay_layer)
	_build_gate_overlay()


func _build_gate_overlay() -> void:
	_gate_layer = CanvasLayer.new()
	_gate_layer.layer = 120
	_gate_layer.visible = false
	add_child(_gate_layer)

	_gate_root = Control.new()
	_gate_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gate_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_gate_layer.add_child(_gate_root)

	_left_door = Control.new()
	_left_door.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_door.draw.connect(_draw_left_gate)
	_gate_root.add_child(_left_door)

	_right_door = Control.new()
	_right_door.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_door.draw.connect(_draw_right_gate)
	_gate_root.add_child(_right_door)


func go(route_name: String) -> Error:
	Engine.time_scale = 1.0
	clear_overlays()
	last_requested_route = route_name
	if suppress_navigation:
		current_route = route_name
		return OK
	var path: String = str(SCENES.get(route_name, route_name))
	if not ResourceLoader.exists(path):
		push_error("Router: missing scene %s" % path)
		return ERR_FILE_NOT_FOUND

	var skip_gate: bool = (QA != null and QA.active) or DisplayServer.get_name() == "headless"
	if skip_gate:
		current_route = route_name
		var err: Error = get_tree().change_scene_to_file(path)
		if err == OK:
			route_changed.emit(path)
		return err

	if _transitioning:
		return ERR_BUSY
	_transitioning = true
	_run_gate_transition(route_name, path)
	return OK


func _run_gate_transition(route_name: String, path: String) -> void:
	if _gate_layer == null or not is_inside_tree():
		_transitioning = false
		return
	var vp_sz: Vector2 = get_viewport().get_visible_rect().size
	if vp_sz.x < 100.0 or vp_sz.y < 100.0:
		vp_sz = Vector2(1280.0, 720.0)
	var half_w: float = ceilf(vp_sz.x * 0.5) + 4.0

	_left_door.size = Vector2(half_w, vp_sz.y)
	_right_door.size = Vector2(half_w, vp_sz.y)
	_left_door.position = Vector2(-half_w, 0.0)
	_right_door.position = Vector2(vp_sz.x, 0.0)
	_left_door.queue_redraw()
	_right_door.queue_redraw()
	_gate_layer.visible = true

	var tw_close: Tween = create_tween()
	tw_close.set_parallel(true)
	tw_close.tween_property(_left_door, "position:x", 0.0, 0.17).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw_close.tween_property(_right_door, "position:x", half_w - 4.0, 0.17).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await tw_close.finished

	if AudioBus != null:
		AudioBus.play_archetype_sfx("gate_close", 0.04, -3.0)

	current_route = route_name
	var err: Error = get_tree().change_scene_to_file(path)
	if err == OK:
		route_changed.emit(path)
	await get_tree().process_frame

	var tw_open: Tween = create_tween()
	tw_open.set_parallel(true)
	tw_open.tween_property(_left_door, "position:x", -half_w, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_open.tween_property(_right_door, "position:x", vp_sz.x, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw_open.finished

	_gate_layer.visible = false
	_transitioning = false


func _draw_left_gate() -> void:
	_draw_gate_leaf(_left_door, true)


func _draw_right_gate() -> void:
	_draw_gate_leaf(_right_door, false)


func _draw_gate_leaf(ci: Control, is_left: bool) -> void:
	var s: Vector2 = ci.size
	if s.x <= 1.0 or s.y <= 1.0:
		return
	# Dark iron-and-oak base
	var base_pts: PackedVector2Array = PackedVector2Array([
		Vector2.ZERO, Vector2(s.x, 0.0), s, Vector2(0.0, s.y)
	])
	CcDraw.draw_grad_poly(ci, base_pts, Color("#29203A"), Color("#1E182B"))

	# Vertical oak planks & portcullis iron bars
	var plank_w: float = 56.0
	var x_pos: float = 0.0
	while x_pos < s.x:
		ci.draw_line(Vector2(x_pos, 0.0), Vector2(x_pos, s.y), Color("#110D1B"), 3.0)
		ci.draw_rect(Rect2(x_pos + 16.0, 0.0, 12.0, s.y), Color("#161124"))
		x_pos += plank_w

	# Horizontal bronze cross-beams with gold rivets (#C89B3C + #FACC15)
	for ry: float in [0.16, 0.50, 0.84]:
		var beam_y: float = s.y * ry - 18.0
		var beam_r: Rect2 = Rect2(0.0, beam_y, s.x, 36.0)
		var beam_pts: PackedVector2Array = PackedVector2Array([
			beam_r.position, Vector2(beam_r.end.x, beam_r.position.y),
			beam_r.end, Vector2(beam_r.position.x, beam_r.end.y),
		])
		CcDraw.draw_grad_poly(ci, beam_pts, Color("#C89B3C"), Color("#6B4E1B"))
		ci.draw_line(Vector2(0.0, beam_y), Vector2(s.x, beam_y), Color("#FEF08A"), 1.6)
		ci.draw_line(Vector2(0.0, beam_y + 36.0), Vector2(s.x, beam_y + 36.0), Color("#09070F"), 2.4)
		var rx: float = 34.0
		while rx < s.x - 18.0:
			CcDraw.draw_rivet(ci, Vector2(rx, beam_y + 18.0), 4.2, true)
			rx += 76.0

	# Inner meeting seam & half of center Royal Crest
	var seam_x: float = s.x - 6.0 if is_left else 6.0
	ci.draw_rect(Rect2(seam_x - 6.0, 0.0, 12.0, s.y), Color("#C89B3C"))
	ci.draw_line(Vector2(seam_x, 0.0), Vector2(seam_x, s.y), Color("#09070F"), 2.5)

	var crest_c: Vector2 = Vector2(s.x, s.y * 0.5) if is_left else Vector2(0.0, s.y * 0.5)
	ci.draw_circle(crest_c, 68.0, Color("#120D1E"))
	ci.draw_arc(crest_c, 68.0, 0.0, TAU, 32, Color("#FACC15"), 4.0, true)
	CcDraw.draw_crown_shield(ci, crest_c, 46.0, Color("#2563EB"), Color("#FACC15"))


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
