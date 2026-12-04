class_name CardDrag
extends Node
## ScreenTouch / ScreenDrag card deployment & spell targeting handler with 3D ground previews.

signal pulse_requested(world: Vector3)

var controller: BattleController
var camera_rig: CameraRig
var arena: ArenaBuilder
var hud_toast: Callable
var hand_cards: Array[CardView] = []
var hand_area: Control = null
var pulse_button: Control = null
var ghost_layer: Control = null

var _dragging_card: CardView = null
var _dragging_pulse: bool = false
var _ghost: CardView = null
var _finger_index: int = -1
var _origin_pos: Vector2 = Vector2.ZERO


func bind(
	p_controller: BattleController,
	p_cam: CameraRig,
	p_arena: ArenaBuilder,
	p_hand_area: Control,
	p_ghost_layer: Control,
	p_toast: Callable,
	p_pulse_btn: Control,
) -> void:
	controller = p_controller
	camera_rig = p_cam
	arena = p_arena
	hand_area = p_hand_area
	ghost_layer = p_ghost_layer
	hud_toast = p_toast
	pulse_button = p_pulse_btn


func register_hand_cards(cards: Array[CardView]) -> void:
	hand_cards = cards


func _input(event: InputEvent) -> void:
	if controller == null or controller.sim == null or controller.sim.phase != "playing":
		return
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed and _finger_index < 0:
			_try_begin_drag(st.index, st.position)
		elif not st.pressed and st.index == _finger_index:
			_finish_drag(st.position)
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == _finger_index:
			_update_drag(sd.position)


func _try_begin_drag(index: int, pos: Vector2) -> void:
	if pulse_button != null and pulse_button.visible and pulse_button.get_global_rect().has_point(pos):
		_finger_index = index
		_dragging_pulse = true
		if camera_rig != null:
			camera_rig.drag_blocked = true
		return

	for cv: CardView in hand_cards:
		if cv.visible and cv.get_global_rect().has_point(pos):
			_finger_index = index
			_dragging_card = cv
			_origin_pos = cv.get_global_rect().get_center()
			cv.set_selected_lift(true)
			cv.modulate.a = 0.35
			if camera_rig != null:
				camera_rig.drag_blocked = true
			_spawn_ghost(cv, pos)
			return


func _spawn_ghost(src: CardView, pos: Vector2) -> void:
	_clear_ghost()
	if ghost_layer == null:
		return
	_ghost = CardView.new()
	ghost_layer.add_child(_ghost)
	_ghost.setup(src.card_id, src.card_uid, false)
	_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost.scale = Vector2(1.08, 1.08)
	_ghost.position = pos - _ghost.custom_minimum_size * 0.5


func _update_drag(pos: Vector2) -> void:
	var hand_top: float = hand_area.get_global_rect().position.y if hand_area != null else 540.0
	var over_field: bool = pos.y < hand_top

	if _dragging_pulse:
		if over_field and camera_rig != null and arena != null:
			var world: Variant = camera_rig.screen_to_ground(pos)
			if world is Vector3:
				var wv: Vector3 = world as Vector3
				arena.highlight_lane(LaneSpace.nearest_lane(wv.z))
		elif arena != null:
			arena.highlight_lane(-1)
		return

	if _ghost != null:
		if over_field:
			_ghost.scale = Vector2(0.36, 0.36)
			_ghost.modulate.a = 0.42
			_ghost.position = pos - _ghost.custom_minimum_size * 0.18 + Vector2(0.0, 26.0)
		else:
			_ghost.scale = Vector2(1.08, 1.08)
			_ghost.modulate.a = 1.0
			_ghost.position = pos - _ghost.custom_minimum_size * 0.5

	if arena == null or camera_rig == null:
		return
	if over_field:
		var world: Variant = camera_rig.screen_to_ground(pos)
		if world is Vector3:
			_apply_preview(_dragging_card.card_uid, world as Vector3)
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
	else:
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
	var hand_top: float = hand_area.get_global_rect().position.y if hand_area != null else 540.0
	var over_field: bool = pos.y < hand_top
	var world: Variant = camera_rig.screen_to_ground(pos) if (over_field and camera_rig != null) else null

	if _dragging_pulse:
		_dragging_pulse = false
		_finger_index = -1
		if camera_rig != null:
			camera_rig.drag_blocked = false
		_hide_previews()
		if world is Vector3:
			var err: String = controller.command_pulse(world as Vector3)
			if err != "" and hud_toast.is_valid():
				hud_toast.call(err)
			else:
				pulse_requested.emit(world as Vector3)
		return

	var cv: CardView = _dragging_card
	var uid: int = cv.card_uid if cv != null else -1
	_dragging_card = null
	_finger_index = -1
	if camera_rig != null:
		camera_rig.drag_blocked = false
	_hide_previews()

	if cv != null and is_instance_valid(cv):
		cv.set_selected_lift(false)
		cv.modulate.a = 1.0

	if over_field and world is Vector3 and uid >= 0:
		var err: String = controller.command_play_card(uid, world as Vector3)
		if err == "":
			_animate_valid_drop_ghost(pos, cv)
			return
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
		_ghost.modulate.a = 0.5
		_ghost.position = screen_pos - _ghost.custom_minimum_size * 0.22
	if arena != null:
		_apply_preview(cv.card_uid, world)


func _hide_previews() -> void:
	if arena != null:
		arena.show_deploy_zones(false)
		arena.highlight_lane(-1)
		arena.hide_spell_preview()
		arena.hide_hero_preview()


func _animate_valid_drop_ghost(drop_pos: Vector2, src_cv: CardView) -> void:
	var accent_col: Color = Color("#38BDF8")
	if src_cv != null and is_instance_valid(src_cv) and GameData != null:
		if src_cv.is_spell:
			var sp: Dictionary = GameData.get_spell(src_cv.card_id)
			accent_col = Color(str(sp.get("color", "#38BDF8")))
		else:
			var h: Dictionary = GameData.get_hero(src_cv.card_id)
			var org: Dictionary = GameData.traits_origins.get(str(h.get("origin", "")), {}) as Dictionary
			accent_col = Color(str(org.get("color", "#38BDF8")))
	if ghost_layer != null and is_instance_valid(ghost_layer):
		UiFx.spawn_shockwave_sparks(ghost_layer, drop_pos, accent_col, 16)
	if _ghost != null and is_instance_valid(_ghost):
		var g: CardView = _ghost
		_ghost = null
		g.pivot_offset = g.custom_minimum_size * 0.5
		var tw: Tween = g.create_tween().set_parallel(true)
		tw.tween_property(g, "position", drop_pos - g.custom_minimum_size * 0.5, 0.13).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(g, "scale", Vector2(0.08, 0.08), 0.13).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_property(g, "modulate:a", 0.0, 0.13)
		tw.chain().tween_callback(g.queue_free)


func _clear_ghost() -> void:
	if _ghost != null and is_instance_valid(_ghost):
		_ghost.queue_free()
	_ghost = null

