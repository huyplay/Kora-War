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
var _twilight_veil: ColorRect = null
var _left_door: Control = null
var _right_door: Control = null
var _seam_flash: Control = null
var _seam_flash_tw: Tween = null
var _transitioning: bool = false
var _pending_route: String = ""


func _ready() -> void:
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.layer = 50
	add_child(_overlay_layer)
	_build_gate_overlay()


func _exit_tree() -> void:
	if _seam_flash_tw != null and _seam_flash_tw.is_valid():
		_seam_flash_tw.kill()
	_seam_flash_tw = null


func _build_gate_overlay() -> void:
	_gate_layer = CanvasLayer.new()
	_gate_layer.layer = 120
	_gate_layer.visible = false
	add_child(_gate_layer)

	_gate_root = Control.new()
	_gate_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gate_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_gate_layer.add_child(_gate_root)

	# Dark-fantasy twilight veil behind the portcullis doors
	_twilight_veil = ColorRect.new()
	_twilight_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_twilight_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_twilight_veil.color = Color("#070510")
	_twilight_veil.modulate.a = 0.0
	_gate_root.add_child(_twilight_veil)

	_left_door = Control.new()
	_left_door.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_door.clip_contents = true
	_left_door.draw.connect(_draw_left_gate)
	_gate_root.add_child(_left_door)

	_right_door = Control.new()
	_right_door.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_door.clip_contents = true
	_right_door.draw.connect(_draw_right_gate)
	_gate_root.add_child(_right_door)

	# Brief golden seam flash at the door-clash line (skipped if reduceFlash)
	_seam_flash = Control.new()
	_seam_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_seam_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seam_flash.visible = false
	_seam_flash.modulate.a = 0.0
	_seam_flash.draw.connect(_draw_seam_flash)
	_gate_root.add_child(_seam_flash)


func _transition_duration_sec() -> float:
	var raw: float = 0.18
	if GameData != null and GameData.has_method("combat_ui"):
		var cui: Dictionary = GameData.combat_ui()
		raw = float(cui.get("sceneTransitionSec", 0.18))
	return clampf(raw, 0.0, 0.35)


func _is_reduce_flash() -> bool:
	if Session != null:
		return bool(Session.get_settings().get("reduceFlash", false))
	return false


func _reset_audio_muffle() -> void:
	if AudioBus != null and AudioBus.has_method("set_bgm_muffled"):
		AudioBus.set_bgm_muffled(false)


func go(route_name: String) -> Error:
	Engine.time_scale = 1.0
	clear_overlays()
	last_requested_route = route_name
	if suppress_navigation:
		_pending_route = ""
		_reset_audio_muffle()
		current_route = route_name
		return OK
	var path: String = str(SCENES.get(route_name, route_name))
	if not ResourceLoader.exists(path):
		push_error("Router: missing scene %s" % path)
		return ERR_FILE_NOT_FOUND

	var total_sec: float = _transition_duration_sec()
	var skip_gate: bool = (
		total_sec <= 0.01
		or (QA != null and QA.active)
		or OS.has_feature("headless")
		or DisplayServer.get_name() == "headless"
	)
	if skip_gate:
		_pending_route = ""
		_reset_audio_muffle()
		current_route = route_name
		var err: Error = get_tree().change_scene_to_file(path)
		if err == OK:
			route_changed.emit(path)
		return err

	if _transitioning:
		_pending_route = route_name
		return OK
	_transitioning = true
	_run_gate_transition(route_name, path, total_sec)
	return OK


func _run_gate_transition(route_name: String, path: String, total_sec: float) -> void:
	if _gate_layer == null or not is_inside_tree():
		_transitioning = false
		_pending_route = ""
		return
	var vp_sz: Vector2 = get_viewport().get_visible_rect().size
	if vp_sz.x < 100.0 or vp_sz.y < 100.0:
		vp_sz = Vector2(1280.0, 720.0)
	var half_w: float = ceilf(vp_sz.x * 0.5)
	var half_sec: float = clampf(total_sec * 0.5, 0.01, 0.175)

	_left_door.size = Vector2(half_w, vp_sz.y)
	_right_door.size = Vector2(half_w, vp_sz.y)
	_left_door.position = Vector2(-half_w, 0.0)
	_right_door.position = Vector2(vp_sz.x, 0.0)
	_left_door.queue_redraw()
	_right_door.queue_redraw()
	if _twilight_veil != null:
		_twilight_veil.modulate.a = 0.0
	if _seam_flash_tw != null and _seam_flash_tw.is_valid():
		_seam_flash_tw.kill()
	_seam_flash_tw = null
	if _seam_flash != null:
		_seam_flash.visible = false
		_seam_flash.modulate.a = 0.0
	_gate_layer.visible = true

	var tw_close: Tween = create_tween()
	tw_close.set_parallel(true)
	tw_close.tween_property(_left_door, "position:x", 0.0, half_sec).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw_close.tween_property(_right_door, "position:x", half_w, half_sec).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	if _twilight_veil != null:
		tw_close.tween_property(_twilight_veil, "modulate:a", 0.88, half_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw_close.finished

	if not is_inside_tree():
		_transitioning = false
		_pending_route = ""
		return

	_reset_audio_muffle()
	if AudioBus != null:
		AudioBus.play_archetype_sfx("gate_close", 0.04, -3.0)

	if _seam_flash != null and not _is_reduce_flash():
		_seam_flash.visible = true
		_seam_flash.modulate.a = 1.0
		_seam_flash.queue_redraw()
		_seam_flash_tw = create_tween()
		_seam_flash_tw.tween_property(_seam_flash, "modulate:a", 0.0, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_seam_flash_tw.tween_callback(func() -> void:
			if _seam_flash != null and is_instance_valid(_seam_flash):
				_seam_flash.visible = false
		)

	current_route = route_name
	var err: Error = get_tree().change_scene_to_file(path)
	if err == OK:
		route_changed.emit(path)
	await get_tree().process_frame

	if not is_inside_tree():
		_transitioning = false
		_pending_route = ""
		return

	var tw_open: Tween = create_tween()
	tw_open.set_parallel(true)
	tw_open.tween_property(_left_door, "position:x", -half_w, half_sec).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_open.tween_property(_right_door, "position:x", vp_sz.x, half_sec).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _twilight_veil != null:
		tw_open.tween_property(_twilight_veil, "modulate:a", 0.0, half_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tw_open.finished

	if _seam_flash_tw != null and _seam_flash_tw.is_valid():
		_seam_flash_tw.kill()
	_seam_flash_tw = null
	if _seam_flash != null:
		_seam_flash.visible = false
		_seam_flash.modulate.a = 0.0
	if _twilight_veil != null:
		_twilight_veil.modulate.a = 0.0
	_gate_layer.visible = false
	_transitioning = false

	if _pending_route != "":
		var queued: String = _pending_route
		_pending_route = ""
		if queued != current_route:
			call_deferred("go", queued)


func _draw_seam_flash() -> void:
	if _seam_flash == null:
		return
	var s: Vector2 = _seam_flash.size
	if s.x <= 1.0 or s.y <= 1.0:
		return
	var cx: float = ceilf(s.x * 0.5)
	var cy: float = s.y * 0.5
	# Vertical molten gold seam glow + radiant crest flash
	_seam_flash.draw_rect(Rect2(cx - 26.0, 0.0, 52.0, s.y), Color(0.98, 0.78, 0.16, 0.22))
	_seam_flash.draw_rect(Rect2(cx - 9.0, 0.0, 18.0, s.y), Color(0.99, 0.88, 0.34, 0.58))
	_seam_flash.draw_line(Vector2(cx, 0.0), Vector2(cx, s.y), Color("#FEF9C3"), 3.2, true)
	_seam_flash.draw_circle(Vector2(cx, cy), 96.0, Color(0.98, 0.82, 0.22, 0.28))
	_seam_flash.draw_arc(Vector2(cx, cy), 72.0, 0.0, TAU, 36, Color("#FEF9C3"), 3.5, true)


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

	# Inner meeting seam & half of center Royal Crest (clipped cleanly by leaf clip_contents)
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
