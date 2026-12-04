extends Node
## Asynchronous 256x320 SubViewport 3D portrait baker with headless gradient fallback.

signal portrait_ready(hero_id: String, tex: Texture2D)

const WIDTH: int = 256
const HEIGHT: int = 320

var _cache: Dictionary = {}
var _queue: Array[String] = []
var _baking: bool = false


func get_portrait(hero_id: String) -> Texture2D:
	if _cache.has(hero_id):
		return _cache[hero_id] as Texture2D

	var placeholder: Texture2D = _make_gradient_placeholder(hero_id)
	_cache[hero_id] = placeholder

	if OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		return placeholder

	if not _queue.has(hero_id):
		_queue.append(hero_id)
		if not _baking:
			call_deferred("_process_queue")
	return placeholder


func _process_queue() -> void:
	if _baking or _queue.is_empty():
		return
	_baking = true
	while not _queue.is_empty():
		var hid: String = str(_queue.pop_front())
		var baked: Texture2D = await _bake_one(hid)
		if baked != null:
			_cache[hid] = baked
			portrait_ready.emit(hid, baked)
	_baking = false


func _bake_one(hero_id: String) -> Texture2D:
	var vp: SubViewport = SubViewport.new()
	vp.size = Vector2i(WIDTH, HEIGHT)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_2X

	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.0, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#DCE8F8")
	env.ambient_light_energy = 1.15
	env.tonemap_mode = Environment.TONE_MAPPER_AGX

	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)

	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-38.0, 28.0, 0.0)
	light.light_color = Color("#FFF4E0")
	light.light_energy = 1.5
	vp.add_child(light)

	var model: HeroModel = HeroModel.new()
	vp.add_child(model)
	model.setup(hero_id, 0, 1)
	model.play_state("idle")
	# Face +Z toward portrait camera
	if model.has_node("FacingPivot"):
		var fp: Node3D = model.get_node("FacingPivot") as Node3D
		fp.rotation.y = 0.25

	var h: float = maxf(1.2, model.resolved_height)
	var cam: Camera3D = Camera3D.new()
	cam.fov = 34.0
	cam.current = true
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, h * 0.72, 2.05), Vector3(0.0, h * 0.64, 0.0), Vector3.UP)

	add_child(vp)
	await get_tree().process_frame
	await get_tree().process_frame

	var tex: Texture2D = null
	var vtex: ViewportTexture = vp.get_texture()
	if vtex != null:
		var img: Image = vtex.get_image()
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)

	vp.queue_free()
	return tex


func _make_gradient_placeholder(hero_id: String) -> ImageTexture:
	var c1: Color = Color("#1E293B")
	var c2: Color = Color("#38BDF8")
	if GameData != null:
		var hero: Dictionary = GameData.get_hero(hero_id)
		var origin_id: String = str(hero.get("origin", "dawn"))
		var origin_cfg: Dictionary = GameData.traits_origins.get(origin_id, {}) as Dictionary
		c2 = Color(str(origin_cfg.get("color", "#38BDF8")))
		c1 = c2.darkened(0.65)
	var img: Image = Image.create(WIDTH, HEIGHT, false, Image.FORMAT_RGBA8)
	for y: int in range(HEIGHT):
		var t: float = float(y) / float(HEIGHT - 1)
		var col: Color = c1.lerp(c2, 1.0 - t * 0.85)
		for x: int in range(WIDTH):
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

