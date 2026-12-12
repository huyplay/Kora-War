class_name CardDrag
extends Node
## ScreenTouch / ScreenDrag card deployment & spell targeting handler with 3D ground previews.

signal pulse_requested(world: Vector3)

const MOUSE_FALLBACK_INDEX: int = 99
const SFX_UI_ERROR := "res://assets/audio/sfx/ui_error.wav"

var controller: BattleController
var camera_rig: CameraRig
var arena: ArenaBuilder
var hud_toast: Callable
var hand_cards: Array[CardView] = []
var hand_area: Control = null
var pulse_button: Control = null
var ghost_layer: Control = null
var _hud: BattleHud = null

var _dragging_card: CardView = null
var _dragging_pulse: bool = false
var _ghost: CardView = null
var _ghost_over_field: bool = false
var _ghost_fade_tw: Tween = null
var _spell_chip: PanelContainer = null
var _spell_chip_lbl: Label = null
var _finger_index: int = -1
var _using_mouse_fallback: bool = false
var _origin_pos: Vector2 = Vector2.ZERO
var _press_start_pos: Vector2 = Vector2.ZERO
var _press_hold_sec: float = 0.0
var _hold_locked_out: bool = false
var _last_drag_pos: Vector2 = Vector2.ZERO
var _last_drag_usec: int = 0
var _drag_vel: Vector2 = Vector2.ZERO
var _ghost_tilt_x: float = 0.0
var _ghost_tilt_y: float = 0.0


func bind(
	p_controller: BattleController,
	p_cam: CameraRig,
	p_arena: ArenaBuilder,
	p_hand_area: Control,
	p_ghost_layer: Control,
	p_toast: Callable,
	p_pulse_btn: Control,
	p_hud: BattleHud = null,
) -> void:
	controller = p_controller
	camera_rig = p_cam
	arena = p_arena
	hand_area = p_hand_area
	ghost_layer = p_ghost_layer
	hud_toast = p_toast
	pulse_button = p_pulse_btn
	_hud = p_hud


static func _get_touch_scale() -> float:
	if GameData != null and GameData.has_method("combat_ui"):
		return clampf(float(GameData.combat_ui().get("mobileTouchScale", 1.0)), 0.85, 1.35)
	return 1.0


static func _get_long_press_preview_sec() -> float:
	if GameData != null and GameData.has_method("combat_ui"):
		return maxf(0.0, float(GameData.combat_ui().get("longPressPreviewSec", 0.42)))
	return 0.42


static func _get_card_tilt_strength() -> float:
	if GameData != null:
		var pres: Dictionary = GameData.presentation()
		var j_var: Variant = pres.get("juice", {})
		if j_var is Dictionary:
			return clampf(float((j_var as Dictionary).get("cardTiltStrength", 0.20)), 0.0, 0.55)
	return 0.20


func _get_hand_top_y() -> float:
	if _hud != null and is_instance_valid(_hud):
		return _hud.get_hand_top_y()
	if hand_area != null and is_instance_valid(hand_area):
		return hand_area.get_global_rect().position.y
	return 540.0


func register_hand_cards(cards: Array[CardView]) -> void:
	hand_cards = cards


func _process(delta: float) -> void:
	if _dragging_card != null and is_instance_valid(_dragging_card) and not _hold_locked_out and not _ghost_over_field:
		var lp_sec: float = _get_long_press_preview_sec()
		if lp_sec > 0.0:
			var move_thresh: float = 12.0 * _get_touch_scale()
			if _last_drag_pos.distance_to(_press_start_pos) <= move_thresh:
				_press_hold_sec += delta
				if _press_hold_sec >= lp_sec:
					var preview_cid: String = _dragging_card.card_id
					cancel_active_drag()
					if _hud != null and is_instance_valid(_hud):
						_hud.show_battle_card_preview(preview_cid)
					return
			else:
				_hold_locked_out = true

	if _ghost == null or not is_instance_valid(_ghost) or _dragging_card == null or _ghost_over_field:
		return
	var idle_sec: float = float(Time.get_ticks_usec() - _last_drag_usec) / 1000000.0
	if idle_sec > 0.018:
		_drag_vel = _drag_vel.lerp(Vector2.ZERO, minf(1.0, delta * 14.0))
		_ghost_tilt_x = lerpf(_ghost_tilt_x, 0.0, minf(1.0, delta * 12.0))
		_ghost_tilt_y = lerpf(_ghost_tilt_y, 0.0, minf(1.0, delta * 12.0))
		if absf(_ghost_tilt_x) + absf(_ghost_tilt_y) > 0.002:
			_ghost.set_flip_3d(1.0, _ghost_tilt_x, _ghost_tilt_y)
		else:
			_ghost_tilt_x = 0.0
			_ghost_tilt_y = 0.0
			_ghost.reset_flip_3d()


func _input(event: InputEvent) -> void:
	if controller == null or controller.sim == null or controller.sim.phase != "playing":
		return
	if _hud != null and is_instance_valid(_hud) and _hud.is_modal_blocking_drag():
		return
	if event is InputEventScreenTouch:
		if _using_mouse_fallback:
			return
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed and _finger_index < 0:
			_try_begin_drag(st.index, st.position)
		elif not st.pressed and st.index == _finger_index:
			_finish_drag(st.position)
	elif event is InputEventScreenDrag:
		if _using_mouse_fallback:
			return
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == _finger_index:
			_update_drag(sd.position)
	elif not OS.has_feature("mobile"):
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed and _finger_index < 0:
					_try_begin_drag(MOUSE_FALLBACK_INDEX, mb.position)
					if _finger_index == MOUSE_FALLBACK_INDEX:
						_using_mouse_fallback = true
				elif not mb.pressed and _using_mouse_fallback and _finger_index == MOUSE_FALLBACK_INDEX:
					_using_mouse_fallback = false
					_finish_drag(mb.position)
		elif event is InputEventMouseMotion and _using_mouse_fallback and _finger_index == MOUSE_FALLBACK_INDEX:
			var mm: InputEventMouseMotion = event as InputEventMouseMotion
			_update_drag(mm.position)


func cancel_active_drag() -> void:
	var cv: CardView = _dragging_card
	_dragging_card = null
	_dragging_pulse = false
	_finger_index = -1
	_using_mouse_fallback = false
	_press_hold_sec = 0.0
	_hold_locked_out = false
	_drag_vel = Vector2.ZERO
	_ghost_tilt_x = 0.0
	_ghost_tilt_y = 0.0
	if camera_rig != null:
		camera_rig.drag_blocked = false
	if cv != null and is_instance_valid(cv):
		cv.set_selected_lift(false)
		cv.modulate.a = 1.0
		cv.reset_flip_3d()
	_hide_previews()
	_clear_ghost()
	if _hud != null and is_instance_valid(_hud):
		_hud.set_drag_cancel_state(false, false, false)


func _try_begin_drag(index: int, pos: Vector2) -> void:
	if pulse_button != null and pulse_button.visible and pulse_button.get_global_rect().has_point(pos):
		_finger_index = index
		_dragging_pulse = true
		_last_drag_pos = pos
		if camera_rig != null:
			camera_rig.drag_blocked = true
		return

	for cv: CardView in hand_cards:
		if cv.visible and cv.get_global_rect().has_point(pos):
			_finger_index = index
			_dragging_card = cv
			_origin_pos = cv.get_global_rect().get_center()
			_press_start_pos = pos
			_last_drag_pos = pos
			_press_hold_sec = 0.0
			_hold_locked_out = false
			cv.set_selected_lift(true)
			cv.modulate.a = 0.35
			if camera_rig != null:
				camera_rig.drag_blocked = true
			if AudioBus != null:
				AudioBus.play_archetype_sfx("card_pickup", 0.05, -6.0)
			_spawn_ghost(cv, pos)
			if _hud != null and is_instance_valid(_hud):
				_hud.set_drag_cancel_state(true, false, cv.is_spell)
			return


func _spawn_ghost(src: CardView, pos: Vector2) -> void:
	_clear_ghost()
	if ghost_layer == null:
		return
	_ghost_over_field = false
	_last_drag_pos = pos
	_last_drag_usec = Time.get_ticks_usec()
	_drag_vel = Vector2.ZERO
	_ghost_tilt_x = 0.0
	_ghost_tilt_y = 0.0
	_ghost = CardView.new()
	ghost_layer.add_child(_ghost)
	_ghost.setup(src.card_id, src.card_uid, false)
	_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost.scale = Vector2(1.08, 1.08)
	_ghost.modulate.a = 0.92
	_ghost.position = pos - _ghost.custom_minimum_size * 0.5


func _update_drag(pos: Vector2) -> void:
	var hand_top: float = _get_hand_top_y()
	var over_field: bool = pos.y < hand_top
	var in_cancel_zone: bool = pos.y >= hand_top
	var now_usec: int = Time.get_ticks_usec()
	var dt: float = clampf(float(now_usec - _last_drag_usec) / 1000000.0, 0.001, 0.12)
	var inst_vel: Vector2 = (pos - _last_drag_pos) / dt
	_drag_vel = _drag_vel.lerp(inst_vel, 0.38)
	_last_drag_pos = pos
	_last_drag_usec = now_usec

	if _dragging_pulse:
		_hide_spell_chip()
		if over_field and camera_rig != null and arena != null:
			var world: Variant = camera_rig.screen_to_ground(pos)
			if world is Vector3:
				var wv: Vector3 = world as Vector3
				arena.highlight_lane(LaneSpace.nearest_lane(wv.z))
		elif arena != null:
			arena.highlight_lane(-1)
		return

	if _dragging_card != null:
		if pos.distance_to(_press_start_pos) > 12.0 * _get_touch_scale() or over_field:
			_hold_locked_out = true
		if _hud != null and is_instance_valid(_hud):
			_hud.set_drag_cancel_state(true, in_cancel_zone, _dragging_card.is_spell)

	if _ghost != null:
		if over_field:
			_ghost.scale = Vector2(0.36, 0.36)
			_ghost.position = pos - _ghost.custom_minimum_size * 0.18 + Vector2(0.0, 26.0)
			_drag_vel = Vector2.ZERO
			_ghost_tilt_x = 0.0
			_ghost_tilt_y = 0.0
			_ghost.reset_flip_3d()
		else:
			_ghost.scale = Vector2(1.08, 1.08)
			_ghost.position = pos - _ghost.custom_minimum_size * 0.5
			var tilt_scale: float = _get_card_tilt_strength() / 0.20
			var max_tx: float = 0.18 * tilt_scale
			var max_ty: float = 0.22 * tilt_scale
			var target_tilt_x: float = clampf((-_drag_vel.y / 1450.0) * tilt_scale, -max_tx, max_tx)
			var target_tilt_y: float = clampf((_drag_vel.x / 1450.0) * tilt_scale, -max_ty, max_ty)
			_ghost_tilt_x = lerpf(_ghost_tilt_x, target_tilt_x, 0.45)
			_ghost_tilt_y = lerpf(_ghost_tilt_y, target_tilt_y, 0.45)
			if absf(_ghost_tilt_x) + absf(_ghost_tilt_y) > 0.0005:
				_ghost.set_flip_3d(1.0, _ghost_tilt_x, _ghost_tilt_y)
			else:
				_ghost.reset_flip_3d()
		if over_field != _ghost_over_field:
			_ghost_over_field = over_field
			if _ghost_fade_tw != null and _ghost_fade_tw.is_valid():
				_ghost_fade_tw.kill()
			var target_a: float = 0.04 if over_field else 0.92
			_ghost_fade_tw = _ghost.create_tween()
			_ghost_fade_tw.tween_property(_ghost, "modulate:a", target_a, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	if arena == null or camera_rig == null:
		_hide_spell_chip()
		return
	if over_field:
		var world: Variant = camera_rig.screen_to_ground(pos)
		if world is Vector3:
			_apply_preview(_dragging_card.card_uid, world as Vector3)
		else:
			_hide_spell_chip()
	else:
		_hide_previews()


func _apply_preview(uid: int, world: Vector3) -> void:
	var res: Dictionary = controller.preview_card(uid, world)
	var valid: bool = bool(res.get("valid", false))
	var lane: int = int(res.get("lane", -1))
	arena.highlight_lane(lane)
	if bool(res.get("is_spell", false)):
		arena.show_deploy_zones(false)
		arena.show_spell_preview(
			Vector3(float(res.get("x", world.x)), 0.0, LaneSpace.LANES[clampi(lane, 0, 2)]),
			float(res.get("radius", 2.5)),
			res.get("color", Color("#38BDF8")) as Color,
			valid,
			res.get("targets", []) as Array,
		)
		_show_spell_chip(res)
	else:
		_hide_spell_chip()
		arena.hide_spell_preview()
		arena.show_deploy_zones(true, valid)
		var snapped_z: float = LaneSpace.LANES[clampi(lane, 0, 2)]
		arena.show_hero_preview(
			str(res.get("hero_id", "")),
			Vector3(float(res.get("x", world.x)), 0.0, snapped_z),
			float(res.get("range", 1.5)),
			valid,
			bool(res.get("has_merge", false)),
			res.get("merge_pos", Vector3.ZERO) as Vector3,
			int(res.get("merge_star", 2)),
		)


func _finish_drag(pos: Vector2) -> void:
	var hand_top: float = _get_hand_top_y()
	var over_field: bool = pos.y < hand_top
	var world: Variant = camera_rig.screen_to_ground(pos) if (over_field and camera_rig != null) else null

	if _dragging_pulse:
		_dragging_pulse = false
		_finger_index = -1
		_using_mouse_fallback = false
		if camera_rig != null:
			camera_rig.drag_blocked = false
		_hide_previews()
		if world is Vector3:
			var err: String = controller.command_pulse(world as Vector3)
			if err != "":
				if AudioBus != null:
					AudioBus.play_sfx(SFX_UI_ERROR, 0.03, -4.0)
				if hud_toast.is_valid():
					hud_toast.call(err)
			else:
				pulse_requested.emit(world as Vector3)
		elif not over_field:
			if AudioBus != null:
				AudioBus.play_archetype_sfx("card_cancel", 0.05, -6.0)
		return

	var cv: CardView = _dragging_card
	var uid: int = cv.card_uid if cv != null else -1
	_dragging_card = null
	_finger_index = -1
	_using_mouse_fallback = false
	_press_hold_sec = 0.0
	_hold_locked_out = false
	_drag_vel = Vector2.ZERO
	_ghost_tilt_x = 0.0
	_ghost_tilt_y = 0.0
	if _hud != null and is_instance_valid(_hud):
		_hud.set_drag_cancel_state(false, false, false)
	if _ghost != null and is_instance_valid(_ghost):
		_ghost.reset_flip_3d()
	if camera_rig != null:
		camera_rig.drag_blocked = false
	_hide_previews()

	if cv != null and is_instance_valid(cv):
		cv.set_selected_lift(false)
		cv.modulate.a = 1.0

	if over_field and world is Vector3 and uid >= 0:
		var err: String = controller.command_play_card(uid, world as Vector3)
		if err == "":
			_animate_valid_drop_ghost(pos, cv, world as Vector3)
			return
		if AudioBus != null:
			AudioBus.play_sfx(SFX_UI_ERROR, 0.03, -4.0)
		if hud_toast.is_valid():
			hud_toast.call(err)
		if _ghost != null:
			var g: CardView = _ghost
			_ghost = null
			var tw: Tween = g.create_tween().set_parallel(true)
			tw.tween_property(g, "position", _origin_pos - g.custom_minimum_size * 0.5, 0.18).set_ease(Tween.EASE_OUT)
			tw.tween_property(g, "modulate:a", 0.0, 0.18)
			tw.chain().tween_callback(g.queue_free)
			return
	elif not over_field and cv != null:
		if AudioBus != null:
			AudioBus.play_archetype_sfx("card_cancel", 0.05, -6.0)
	_clear_ghost()


func debug_preview(hand_index: int, world: Vector3) -> void:
	if hand_index < 0 or hand_index >= hand_cards.size():
		return
	var cv: CardView = hand_cards[hand_index]
	var screen_pos: Vector2 = Vector2(640.0, 320.0)
	if camera_rig != null and camera_rig.cam != null:
		screen_pos = camera_rig.cam.unproject_position(world)
	_spawn_ghost(cv, screen_pos)
	if _ghost != null:
		_ghost.scale = Vector2(0.45, 0.45)
		var is_drag_qa: bool = (QA != null and QA.active and QA.scenario == "battle-drag")
		_ghost.modulate.a = 0.42 if is_drag_qa else 0.08
		_ghost.position = screen_pos - _ghost.custom_minimum_size * 0.22
	if arena != null:
		_apply_preview(cv.card_uid, world)


func _hide_previews() -> void:
	_hide_spell_chip()
	if arena != null:
		arena.show_deploy_zones(false)
		arena.highlight_lane(-1)
		arena.hide_spell_preview()
		arena.hide_hero_preview()


func _show_spell_chip(res: Dictionary) -> void:
	if ghost_layer == null or not is_instance_valid(ghost_layer):
		return
	if _spell_chip == null or not is_instance_valid(_spell_chip):
		var built: Dictionary = BattleHud.create_spell_summary_chip()
		_spell_chip = built["panel"] as PanelContainer
		_spell_chip_lbl = built["label"] as Label
		ghost_layer.add_child(_spell_chip)
	BattleHud.update_spell_summary_chip(_spell_chip, _spell_chip_lbl, res)
	_spell_chip.visible = true
	_spell_chip.reset_size()
	var chip_sz: Vector2 = _spell_chip.get_combined_minimum_size()
	var anchor_pt: Vector2 = Vector2(640.0, 260.0)
	if _ghost != null and is_instance_valid(_ghost):
		var top_inset: float = _ghost.custom_minimum_size.y * 0.5 * (1.0 - _ghost.scale.y)
		anchor_pt = Vector2(_ghost.position.x + _ghost.custom_minimum_size.x * 0.5, _ghost.position.y + top_inset - 8.0)
	var vp_sz: Vector2 = ghost_layer.get_viewport_rect().size
	var cx: float = clampf(anchor_pt.x - chip_sz.x * 0.5, 10.0, maxf(10.0, vp_sz.x - chip_sz.x - 10.0))
	var cy: float = clampf(anchor_pt.y - chip_sz.y, 10.0, maxf(10.0, vp_sz.y - chip_sz.y - 10.0))
	_spell_chip.position = Vector2(cx, cy)


func _hide_spell_chip() -> void:
	if _spell_chip != null and is_instance_valid(_spell_chip):
		_spell_chip.visible = false


func _animate_valid_drop_ghost(drop_pos: Vector2, src_cv: CardView, world_pos: Vector3 = Vector3.ZERO) -> void:
	var accent_col: Color = Color("#38BDF8")
	var is_sp: bool = false
	if src_cv != null and is_instance_valid(src_cv):
		is_sp = src_cv.is_spell
		if GameData != null:
			if is_sp:
				var sp: Dictionary = GameData.get_spell(src_cv.card_id)
				accent_col = Color(str(sp.get("color", "#38BDF8")))
			else:
				var h: Dictionary = GameData.get_hero(src_cv.card_id)
				var org: Dictionary = GameData.traits_origins.get(str(h.get("origin", "")), {}) as Dictionary
				accent_col = Color(str(org.get("color", "#38BDF8")))

	var target_screen: Vector2 = drop_pos
	if is_sp and camera_rig != null and camera_rig.cam != null and not camera_rig.cam.is_position_behind(world_pos):
		target_screen = camera_rig.cam.unproject_position(world_pos)

	if is_sp and ghost_layer != null and is_instance_valid(ghost_layer):
		_spawn_spell_throw_flight(_origin_pos, target_screen, accent_col)
	elif ghost_layer != null and is_instance_valid(ghost_layer):
		UiFx.spawn_shockwave_sparks(ghost_layer, target_screen, accent_col, 16)

	if _ghost != null and is_instance_valid(_ghost):
		var g: CardView = _ghost
		_ghost = null
		g.pivot_offset = g.custom_minimum_size * 0.5
		var shrink_dur: float = 0.09 if is_sp else 0.13
		var tw: Tween = g.create_tween().set_parallel(true)
		tw.tween_property(g, "position", drop_pos - g.custom_minimum_size * 0.5, shrink_dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(g, "scale", Vector2(0.08, 0.08), shrink_dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_property(g, "modulate:a", 0.0, shrink_dur)
		tw.chain().tween_callback(g.queue_free)


func _spawn_spell_throw_flight(from_pos: Vector2, to_pos: Vector2, accent_col: Color) -> void:
	if ghost_layer == null or not is_instance_valid(ghost_layer):
		return
	var proj: Control = Control.new()
	proj.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	proj.mouse_filter = Control.MOUSE_FILTER_IGNORE
	proj.z_index = 96
	ghost_layer.add_child(proj)

	var start_pt: Vector2 = from_pos if from_pos.length_squared() > 1.0 else to_pos + Vector2(0.0, 180.0)
	var ctrl_pt: Vector2 = (start_pt + to_pos) * 0.5 + Vector2(0.0, -58.0)
	var prog: Array[float] = [0.0]
	var col_cap: Color = accent_col
	proj.draw.connect(func() -> void:
		var u: float = clampf(prog[0], 0.0, 1.0)
		var pos_now: Vector2 = start_pt.lerp(ctrl_pt, u).lerp(ctrl_pt.lerp(to_pos, u), u)
		var prev_u: float = maxf(0.0, u - 0.18)
		var pos_prev: Vector2 = start_pt.lerp(ctrl_pt, prev_u).lerp(ctrl_pt.lerp(to_pos, prev_u), prev_u)
		var fade: float = 1.0 - maxf(0.0, (u - 0.80) / 0.20) * 0.35
		# Glowing trail ribbon
		proj.draw_line(pos_prev, pos_now, Color(col_cap.r, col_cap.g, col_cap.b, 0.52 * fade), 11.0, true)
		proj.draw_line(pos_prev, pos_now, Color(1.0, 0.98, 0.88, 0.78 * fade), 4.5, true)
		# Mini arcane card-orb core
		var r_orb: float = lerpf(16.0, 10.0, u)
		proj.draw_circle(pos_now, r_orb * 1.45, Color(col_cap.r, col_cap.g, col_cap.b, 0.32 * fade))
		proj.draw_circle(pos_now, r_orb, Color(col_cap.r, col_cap.g, col_cap.b, 0.92 * fade))
		proj.draw_arc(pos_now, r_orb, 0.0, TAU, 24, Color("#FEF9C3"), 2.2, true)
		proj.draw_circle(pos_now, r_orb * 0.45, Color(1.0, 1.0, 1.0, 0.96 * fade))
	)
	var tw: Tween = proj.create_tween()
	tw.tween_method(func(v: float) -> void:
		prog[0] = v
		proj.queue_redraw()
	, 0.0, 1.0, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		if is_instance_valid(ghost_layer):
			UiFx.spawn_shockwave_sparks(ghost_layer, to_pos, col_cap, 18)
		proj.queue_free()
	)


func _clear_ghost() -> void:
	_hide_spell_chip()
	_ghost_over_field = false
	_drag_vel = Vector2.ZERO
	_ghost_tilt_x = 0.0
	_ghost_tilt_y = 0.0
	if _ghost_fade_tw != null and _ghost_fade_tw.is_valid():
		_ghost_fade_tw.kill()
	_ghost_fade_tw = null
	if _ghost != null and is_instance_valid(_ghost):
		_ghost.reset_flip_3d()
		_ghost.queue_free()
	_ghost = null

