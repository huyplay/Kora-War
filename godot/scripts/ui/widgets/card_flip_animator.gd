class_name CardFlipAnimator
extends Control
## Lazily attached 3D ray-slab perspective flip & touch-tilt quad controller for CardView.
## Uses a 1.35x supersampled SubViewport clone snapshot on GPU (disabled at rest for 0 idle cost)
## and clean uniform-only procedural fallback in headless runs.

const SHADER_FLIP := "res://assets/shaders/ui/card_flip.gdshader"
const PAD_PX: float = 8.0
const SUPERSAMPLE: float = 1.35
const OVERSCAN: float = 1.30

var _host_card: Control = null
var _flip_quad: ColorRect = null
var _flip_mat: ShaderMaterial = null
var _sub_vp: SubViewport = null
var _clone_card: Control = null

var _progress: float = 1.0
var _tilt_x: float = 0.0
var _tilt_y: float = 0.0
var _flip_dir: float = 1.0
var _flip_axis: float = 0.0
var _red_back: bool = false
var _quad_visible: bool = false
var _front_dirty: bool = true
var _capture_frames_left: int = 0
var _last_synced_size: Vector2 = Vector2.ZERO
var _last_synced_card_id: String = ""


func _init() -> void:
	name = "CardFlipAnimator"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 30
	visible = false
	set_process(false)


func setup_host(host: Control) -> void:
	_host_card = host
	_front_dirty = true


func _exit_tree() -> void:
	set_process(false)
	if _sub_vp != null and is_instance_valid(_sub_vp):
		_sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_host_card = null
	_clone_card = null
	_sub_vp = null
	_flip_quad = null
	_flip_mat = null


static func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless" or OS.has_feature("headless")


func mark_front_dirty() -> void:
	_front_dirty = true
	if _quad_visible and not _is_headless():
		var card_sz: Vector2 = _resolve_card_size()
		_ensure_gpu_snapshot(card_sz)


func get_progress() -> float:
	return _progress


func is_quad_visible() -> bool:
	return _quad_visible and _flip_quad != null and is_instance_valid(_flip_quad) and _flip_quad.visible


func apply_flip(
	progress: float,
	p_tilt_x: float = 0.0,
	p_tilt_y: float = 0.0,
	dir: float = 1.0,
	axis: float = 0.0,
	p_red_back: bool = false,
) -> void:
	_progress = progress
	_tilt_x = p_tilt_x
	_tilt_y = p_tilt_y
	_flip_dir = 1.0 if is_zero_approx(dir) else (1.0 if dir > 0.0 else -1.0)
	_flip_axis = clampf(axis, 0.0, 1.0)
	_red_back = p_red_back

	var at_rest: bool = (
		is_equal_approx(_progress, 1.0)
		and absf(_tilt_x) < 0.0005
		and absf(_tilt_y) < 0.0005
	)
	if at_rest:
		reset_flip()
		return

	_ensure_quad()
	if _flip_quad == null or _flip_mat == null:
		return

	var card_sz: Vector2 = _resolve_card_size()
	if not _is_headless():
		_ensure_gpu_snapshot(card_sz)
	else:
		_flip_mat.set_shader_parameter("has_front_tex", 0.0)
		_flip_mat.set_shader_parameter("front_pad_uv", Vector2.ZERO)

	_update_shader_uniforms(card_sz)
	_quad_visible = true
	visible = true
	_flip_quad.visible = true


func reset_flip() -> void:
	_progress = 1.0
	_tilt_x = 0.0
	_tilt_y = 0.0
	_quad_visible = false
	_capture_frames_left = 0
	set_process(false)
	visible = false
	if _flip_quad != null and is_instance_valid(_flip_quad):
		_flip_quad.visible = false
	if _sub_vp != null and is_instance_valid(_sub_vp):
		_sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _flip_mat != null:
		_flip_mat.set_shader_parameter("flip_progress", 1.0)
		_flip_mat.set_shader_parameter("tilt_x", 0.0)
		_flip_mat.set_shader_parameter("tilt_y", 0.0)


func _process(_delta: float) -> void:
	if _capture_frames_left > 0:
		_capture_frames_left -= 1
		if _capture_frames_left <= 0:
			if _sub_vp != null and is_instance_valid(_sub_vp):
				_sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			set_process(false)
	else:
		set_process(false)


func _resolve_card_size() -> Vector2:
	if _host_card != null and is_instance_valid(_host_card):
		var hs: Vector2 = _host_card.size
		if hs.x > 8.0 and hs.y > 8.0:
			return hs
		var cms: Vector2 = _host_card.custom_minimum_size
		if cms.x > 8.0 and cms.y > 8.0:
			return cms
	if size.x > 8.0 and size.y > 8.0:
		return size
	return Vector2(114.0, 148.0)


func _ensure_quad() -> void:
	if _flip_quad != null and is_instance_valid(_flip_quad) and _flip_mat != null:
		return
	if not ResourceLoader.exists(SHADER_FLIP):
		return
	var sh: Shader = load(SHADER_FLIP) as Shader
	if sh == null:
		return
	_flip_mat = ShaderMaterial.new()
	_flip_mat.shader = sh
	_flip_quad = ColorRect.new()
	_flip_quad.name = "FlipQuad"
	_flip_quad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flip_quad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flip_quad.color = Color.WHITE
	_flip_quad.material = _flip_mat
	_flip_quad.visible = false
	add_child(_flip_quad)


func _ensure_gpu_snapshot(card_sz: Vector2) -> void:
	if _host_card == null or not is_instance_valid(_host_card):
		return
	if _sub_vp == null or not is_instance_valid(_sub_vp):
		_sub_vp = SubViewport.new()
		_sub_vp.name = "CardFrontSubViewport"
		_sub_vp.transparent_bg = true
		_sub_vp.gui_disable_input = true
		_sub_vp.handle_input_locally = false
		_sub_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
		_sub_vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
		_sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(_sub_vp)
		_front_dirty = true

	var host_cid: String = str(_host_card.get("card_id"))
	if card_sz.distance_to(_last_synced_size) > 0.5 or host_cid != _last_synced_card_id:
		_front_dirty = true

	if not _front_dirty and _clone_card != null and is_instance_valid(_clone_card):
		if _flip_mat != null:
			_flip_mat.set_shader_parameter("front_tex", _sub_vp.get_texture())
			_flip_mat.set_shader_parameter("has_front_tex", 1.0)
			_flip_mat.set_shader_parameter(
				"front_pad_uv",
				Vector2(PAD_PX / maxf(card_sz.x, 1.0), PAD_PX / maxf(card_sz.y, 1.0)),
			)
		return

	var logical_sz: Vector2 = card_sz + Vector2(PAD_PX * 2.0, PAD_PX * 2.0)
	var vp_px: Vector2i = Vector2i(
		maxi(32, int(round(logical_sz.x * SUPERSAMPLE))),
		maxi(32, int(round(logical_sz.y * SUPERSAMPLE))),
	)
	_sub_vp.size = vp_px
	_sub_vp.size_2d_override = Vector2i(
		maxi(16, int(round(logical_sz.x))),
		maxi(16, int(round(logical_sz.y))),
	)
	_sub_vp.size_2d_override_stretch = true

	if _clone_card == null or not is_instance_valid(_clone_card):
		var host_script: Script = _host_card.get_script() as Script
		if host_script == null:
			return
		var raw_clone: Variant = host_script.call("new")
		if not (raw_clone is Control):
			return
		_clone_card = raw_clone as Control
		_clone_card.name = "FrontCloneCard"
		_clone_card.set("_is_flip_clone", true)
		_clone_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sub_vp.add_child(_clone_card)

	_sync_clone_state(card_sz)
	_last_synced_size = card_sz
	_last_synced_card_id = host_cid
	_front_dirty = false

	if _flip_mat != null:
		_flip_mat.set_shader_parameter("front_tex", _sub_vp.get_texture())
		_flip_mat.set_shader_parameter("has_front_tex", 1.0)
		_flip_mat.set_shader_parameter(
			"front_pad_uv",
			Vector2(PAD_PX / maxf(card_sz.x, 1.0), PAD_PX / maxf(card_sz.y, 1.0)),
		)

	_sub_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_capture_frames_left = 3
	set_process(true)


func _sync_clone_state(card_sz: Vector2) -> void:
	if _clone_card == null or not is_instance_valid(_clone_card) or _host_card == null:
		return
	_clone_card.set("_is_flip_clone", true)
	var cid: String = str(_host_card.get("card_id"))
	var cuid: int = int(_host_card.get("card_uid"))
	var cmini: bool = bool(_host_card.get("is_mini"))
	var bhand: bool = bool(_host_card.get("battle_hand_mode"))
	var hide_nm: bool = bool(_host_card.get("_last_hide_name"))
	var afford: bool = bool(_host_card.get("_affordable"))
	var marker_s: String = str(_host_card.get("_current_marker"))
	var merge_st: int = int(_host_card.get("_merge_hint_star"))
	var foil_on: bool = bool(_host_card.get("_showcase_foil"))
	var cd_ratio: float = float(_host_card.get("_cooldown_ratio"))

	_clone_card.position = Vector2(PAD_PX, PAD_PX)
	_clone_card.size = card_sz
	_clone_card.custom_minimum_size = card_sz
	_clone_card.call("set_battle_hand_mode", bhand)
	if cid != "":
		_clone_card.call("setup", cid, cuid, cmini, card_sz, hide_nm)
	_clone_card.position = Vector2(PAD_PX, PAD_PX)
	_clone_card.size = card_sz
	if not afford:
		_clone_card.call("set_affordable", false)
	if marker_s != "":
		_clone_card.call("set_marker", marker_s)
	if merge_st > 0:
		_clone_card.call("set_merge_hint", merge_st)
	if foil_on:
		_clone_card.call("set_showcase_foil", true)
	if cd_ratio > 0.01:
		_clone_card.call("set_cooldown", cd_ratio)
	_clone_card.offset_transform_enabled = false
	_clone_card.offset_transform_position = Vector2.ZERO
	_clone_card.offset_transform_scale = Vector2.ONE


func _update_shader_uniforms(card_sz: Vector2) -> void:
	if _flip_mat == null:
		return
	var persp: float = 0.38
	var foil_int: float = 0.78
	var edge_thick: float = 0.032
	var base_lift_px: float = 10.0
	if GameData != null:
		var pres: Dictionary = GameData.presentation()
		var juice_var: Variant = pres.get("juice", {})
		if juice_var is Dictionary:
			var juice: Dictionary = juice_var as Dictionary
			persp = clampf(float(juice.get("cardFlipPerspective", 0.38)), 0.05, 0.85)
			foil_int = clampf(float(juice.get("cardFlipFoilIntensity", 0.78)), 0.0, 1.5)
			edge_thick = clampf(float(juice.get("cardFlipEdgeThickness", 0.032)), 0.005, 0.08)
			base_lift_px = clampf(float(juice.get("cardFlipLiftPx", 10.0)), 0.0, 32.0)

	var r_col: Color = Color("#FACC15")
	if _host_card != null and is_instance_valid(_host_card):
		var b_var: Variant = _host_card.get("_border_col")
		if b_var is Color:
			r_col = b_var as Color
		var tier_val: int = int(_host_card.get("_rarity_tier"))
		if tier_val == 2:
			r_col = Color("#38BDF8")
		elif tier_val == 3:
			r_col = Color("#D946EF")
		elif tier_val >= 4:
			r_col = Color("#FACC15")

	var is_mini_card: bool = card_sz.x < 92.0
	var lift_px: float = (base_lift_px * 0.6) if is_mini_card else base_lift_px
	_flip_mat.set_shader_parameter("flip_progress", _progress)
	_flip_mat.set_shader_parameter("flip_dir", _flip_dir)
	_flip_mat.set_shader_parameter("flip_axis", _flip_axis)
	_flip_mat.set_shader_parameter("tilt_x", _tilt_x)
	_flip_mat.set_shader_parameter("tilt_y", _tilt_y)
	_flip_mat.set_shader_parameter("perspective", persp)
	_flip_mat.set_shader_parameter("edge_thickness", edge_thick)
	_flip_mat.set_shader_parameter("foil_intensity", foil_int)
	_flip_mat.set_shader_parameter("red_back", 1.0 if _red_back else 0.0)
	_flip_mat.set_shader_parameter("rarity_color", r_col)
	_flip_mat.set_shader_parameter("rect_size", card_sz)
	_flip_mat.set_shader_parameter("overscan", OVERSCAN)
	_flip_mat.set_shader_parameter("lift_arc_px", lift_px)
