class_name CameraRig
extends Node3D
## Responsive tactical battlefield camera rig with auto aspect-fit, touch pan/pinch and trauma shake.

@export var base_distance: float = 24.0
@export var pitch_deg: float = 52.0
@export var fov_deg: float = 40.0

var cam: Camera3D
var drag_blocked: bool = false

var _target_pan_x: float = 0.0
var _pan_x: float = 0.0
var _combat_focus_x: float = 0.0
var _auto_focus_x: float = 0.0
var _target_zoom: float = 1.0
var _zoom: float = 1.0
var _base_fit_dist: float = 26.0
var _cine_active: bool = false
var _cine_target: Vector3 = Vector3(0.0, 0.0, 1.2)
var _cine_cur_target: Vector3 = Vector3(0.0, 0.0, 1.2)
var _cur_pitch_deg: float = 52.0
var _cur_fov_kick: float = 0.0
var _target_fov_kick: float = 0.0

var _zoom_min: float = 0.8
var _zoom_max: float = 1.2
var _pan_limit_x: float = 5.0
var _auto_focus_weight: float = 0.22
var _shake_scale: float = 1.0
var _punch_fov_kick_deg: float = 1.8
var _victory_zoom: float = 0.80
var _victory_pitch_deg: float = 45.0

var _trauma: float = 0.0
var _shake_t: float = 0.0

var _punch_timer: float = 0.0
var _punch_zoom_mult: float = 1.0
var _punch_target_zoom_mult: float = 1.0
var _punch_offset: Vector3 = Vector3.ZERO
var _punch_target_offset: Vector3 = Vector3.ZERO

var _touches: Dictionary = {}
var _prev_pinch_dist: float = 0.0
var _last_tap_msec: int = 0


func _ready() -> void:
	cam = get_node_or_null("Camera3D") as Camera3D
	if cam == null:
		cam = Camera3D.new()
		cam.name = "Camera3D"
		add_child(cam)
	cam.current = true
	apply_config()
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	var vp: Viewport = get_viewport()
	if vp != null and not vp.size_changed.is_connected(_fit):
		vp.size_changed.connect(_fit)
	_fit()
	_apply_transform()


func apply_config() -> void:
	var cfg: Dictionary = {}
	if GameData != null:
		var pres: Dictionary = GameData.content.get("presentation", {}) as Dictionary
		cfg = pres.get("camera", {}) as Dictionary
	base_distance = float(cfg.get("baseDistance", 24.0))
	pitch_deg = float(cfg.get("pitchDeg", 52.0))
	fov_deg = float(cfg.get("fovDeg", 40.0))
	_zoom_min = float(cfg.get("zoomMin", 0.8))
	_zoom_max = float(cfg.get("zoomMax", 1.2))
	_pan_limit_x = float(cfg.get("panLimitX", 5.0))
	_auto_focus_weight = float(cfg.get("autoFocusWeight", 0.22))
	_shake_scale = float(cfg.get("shakeScale", 1.0))
	_punch_fov_kick_deg = float(cfg.get("punchFovKickDeg", 1.8))
	_victory_zoom = float(cfg.get("victoryZoom", 0.80))
	_victory_pitch_deg = float(cfg.get("victoryPitchDeg", 45.0))
	if not _cine_active:
		_cur_pitch_deg = pitch_deg
	if cam != null:
		cam.fov = fov_deg - _cur_fov_kick
	_fit()
	_apply_transform()


func _fit() -> void:
	if cam == null:
		return
	var vp: Viewport = get_viewport()
	var vp_size: Vector2 = vp.get_visible_rect().size if vp != null else Vector2(1280.0, 720.0)
	var aspect: float = maxf(0.5, vp_size.x / maxf(1.0, vp_size.y))
	var v_half: float = deg_to_rad(cam.fov * 0.5)
	var h_half: float = atan(tan(v_half) * aspect)
	_base_fit_dist = maxf(base_distance, 19.2 / maxf(0.2, tan(h_half)))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				_target_zoom = clampf(_target_zoom - 0.08, _zoom_min, _zoom_max)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_target_zoom = clampf(_target_zoom + 0.08, _zoom_min, _zoom_max)
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if drag_blocked:
			_touches.erase(st.index)
			return
		if st.pressed:
			_touches[st.index] = st.position
			if _touches.size() == 2:
				var pts: Array = _touches.values()
				_prev_pinch_dist = (pts[0] as Vector2).distance_to(pts[1] as Vector2)
			elif _touches.size() == 1:
				var now_ms: int = Time.get_ticks_msec()
				if now_ms - _last_tap_msec < 260:
					reset_view()
					_last_tap_msec = 0
				else:
					_last_tap_msec = now_ms
		else:
			_touches.erase(st.index)
			_prev_pinch_dist = 0.0
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if drag_blocked or not _touches.has(sd.index):
			return
		_touches[sd.index] = sd.position
		if _touches.size() == 1:
			_target_pan_x = clampf(_target_pan_x - sd.relative.x * 0.025, -_pan_limit_x, _pan_limit_x)
		elif _touches.size() == 2:
			var pts: Array = _touches.values()
			var d: float = (pts[0] as Vector2).distance_to(pts[1] as Vector2)
			if _prev_pinch_dist > 10.0 and d > 10.0:
				var ratio: float = _prev_pinch_dist / d
				_target_zoom = clampf(_target_zoom * ratio, _zoom_min, _zoom_max)
			_prev_pinch_dist = d


func reset_view() -> void:
	_cine_active = false
	_target_pan_x = 0.0
	_target_zoom = 1.0
	_punch_timer = 0.0
	_punch_zoom_mult = 1.0
	_punch_target_zoom_mult = 1.0
	_punch_offset = Vector3.ZERO
	_punch_target_offset = Vector3.ZERO
	_cur_fov_kick = 0.0
	_target_fov_kick = 0.0
	_cur_pitch_deg = pitch_deg


func is_view_modified() -> bool:
	return absf(_target_zoom - 1.0) > 0.03 or absf(_target_pan_x) > 0.35


func step_zoom() -> void:
	if absf(_target_pan_x) > 0.35:
		reset_view()
		return
	_cine_active = false
	if absf(_target_zoom - 1.0) <= 0.03:
		_target_zoom = clampf(0.86, _zoom_min, _zoom_max)
	elif _target_zoom < 1.0:
		_target_zoom = clampf(1.14, _zoom_min, _zoom_max)
	else:
		_target_zoom = 1.0


func set_combat_focus_x(fx: float, active: bool) -> void:
	if _cine_active or (QA != null and QA.active):
		_combat_focus_x = 0.0
		return
	_combat_focus_x = clampf(fx * _auto_focus_weight, -1.35, 1.35) if active else 0.0


func play_victory_focus(world_target: Vector3) -> void:
	if QA != null and QA.active:
		return
	_cine_active = true
	_cine_cur_target = Vector3(_pan_x + _auto_focus_x, 0.0, 1.2)
	_cine_target = Vector3(clampf(world_target.x * 0.52, -7.8, 7.8), 0.55, 0.6)
	_target_zoom = clampf(_victory_zoom, _zoom_min * 0.75, _zoom_max)


func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func punch_in(world_pos: Vector3, dip_ratio: float = 0.94, hold_sec: float = 0.25) -> void:
	var strength: float = 1.0
	if Session != null:
		strength = float(Session.get_settings().get("shakeStrength", 1.0))
	if strength <= 0.01:
		return
	var use_hold: float = hold_sec * 0.001 if hold_sec > 5.0 else hold_sec
	use_hold = clampf(use_hold, 0.05, 1.5)
	var eff_strength: float = clampf(strength, 0.0, 1.25)
	_punch_target_zoom_mult = lerpf(1.0, clampf(dip_ratio, 0.80, 1.0), eff_strength)
	var base_x: float = _pan_x + _auto_focus_x
	_punch_target_offset = Vector3(
		clampf((world_pos.x - base_x) * 0.22, -2.4, 2.4),
		0.0,
		clampf((world_pos.z - 1.2) * 0.22, -1.2, 1.2),
	) * clampf(strength, 0.0, 1.0)
	_target_fov_kick = _punch_fov_kick_deg * clampf(strength, 0.0, 1.0)
	_punch_timer = 0.08 + use_hold + 0.22


func _process(delta: float) -> void:
	var real_dt: float = delta / maxf(Engine.time_scale, 0.0001)
	var t: float = 1.0 - exp(-10.0 * real_dt)
	var tf: float = 1.0 - exp(-3.2 * real_dt)
	_pan_x = lerpf(_pan_x, _target_pan_x, t)
	var want_auto: float = _combat_focus_x if absf(_target_pan_x) < 0.08 else 0.0
	_auto_focus_x = lerpf(_auto_focus_x, want_auto, tf)
	_zoom = lerpf(_zoom, _target_zoom, t if not _cine_active else (1.0 - exp(-4.2 * real_dt)))
	_cur_pitch_deg = lerpf(_cur_pitch_deg, _victory_pitch_deg if _cine_active else pitch_deg, 1.0 - exp(-3.6 * real_dt))
	if _cine_active:
		_cine_cur_target = _cine_cur_target.lerp(_cine_target, 1.0 - exp(-4.0 * real_dt))
	if _punch_timer > 0.0:
		_punch_timer = maxf(0.0, _punch_timer - real_dt)
		if _punch_timer > 0.22:
			_punch_zoom_mult = lerpf(_punch_zoom_mult, _punch_target_zoom_mult, 1.0 - exp(-28.0 * real_dt))
			_punch_offset = _punch_offset.lerp(_punch_target_offset, 1.0 - exp(-24.0 * real_dt))
			_cur_fov_kick = lerpf(_cur_fov_kick, _target_fov_kick, 1.0 - exp(-24.0 * real_dt))
		else:
			_punch_zoom_mult = lerpf(_punch_zoom_mult, 1.0, 1.0 - exp(-14.0 * real_dt))
			_punch_offset = _punch_offset.lerp(Vector3.ZERO, 1.0 - exp(-14.0 * real_dt))
			_cur_fov_kick = lerpf(_cur_fov_kick, 0.0, 1.0 - exp(-14.0 * real_dt))
	else:
		_punch_zoom_mult = lerpf(_punch_zoom_mult, 1.0, 1.0 - exp(-16.0 * real_dt))
		_punch_offset = _punch_offset.lerp(Vector3.ZERO, 1.0 - exp(-16.0 * real_dt))
		_cur_fov_kick = lerpf(_cur_fov_kick, 0.0, 1.0 - exp(-16.0 * real_dt))
	if cam != null:
		cam.fov = fov_deg - _cur_fov_kick
	_apply_transform()
	_update_shake(real_dt)


func _apply_transform() -> void:
	if cam == null:
		return
	var target: Vector3 = (_cine_cur_target if _cine_active else Vector3(_pan_x + _auto_focus_x, 0.0, 1.2)) + _punch_offset
	var dist: float = _base_fit_dist * _zoom * _punch_zoom_mult
	var pitch_rad: float = deg_to_rad(_cur_pitch_deg)
	var offset: Vector3 = Vector3(0.0, sin(pitch_rad), cos(pitch_rad)) * dist
	cam.look_at_from_position(target + offset, target, Vector3.UP)


func _update_shake(real_dt: float) -> void:
	if cam == null:
		return
	if _trauma <= 0.0:
		cam.h_offset = 0.0
		cam.v_offset = 0.0
		return
	var strength: float = 1.0
	if Session != null:
		strength = float(Session.get_settings().get("shakeStrength", 1.0))
	_trauma = maxf(_trauma - 1.5 * real_dt, 0.0)
	_shake_t += real_dt * 32.0
	var s: float = _trauma * _trauma * strength * _shake_scale * 0.45
	cam.h_offset = sin(_shake_t * 1.7) * s
	cam.v_offset = sin(_shake_t * 2.3) * s * 0.75


func screen_to_ground(screen_pos: Vector2) -> Variant:
	if cam == null:
		return null
	var origin: Vector3 = cam.project_ray_origin(screen_pos)
	var dir: Vector3 = cam.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.001:
		return null
	var t: float = -origin.y / dir.y
	if t <= 0.0:
		return null
	return origin + dir * t

