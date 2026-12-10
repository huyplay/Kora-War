extends Node3D
## QA Model Gallery rendering all 20 Riot/Khada heroes + Tower + Core in a 5x4 grid.

const FONT_BOLD_PATH := "res://assets/fonts/BeVietnamPro-Bold.ttf"
const HDRI_PATH := "res://assets/hdri/sky_1k.hdr"


func _ready() -> void:
	var cam: Camera3D = get_node_or_null("Camera3D") as Camera3D
	if cam != null:
		cam.look_at(Vector3(0.4, 0.8, 0.0), Vector3.UP)
	_setup_sky_fallback_or_hdri()
	_populate_heroes()
	_populate_structures()


func _setup_sky_fallback_or_hdri() -> void:
	var we: WorldEnvironment = get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we == null or we.environment == null:
		return
	var env: Environment = we.environment
	if ResourceLoader.exists(HDRI_PATH):
		var hdr_tex: Texture2D = load(HDRI_PATH) as Texture2D
		if hdr_tex != null:
			var pano: PanoramaSkyMaterial = PanoramaSkyMaterial.new()
			pano.panorama = hdr_tex
			env.sky.sky_material = pano
			return
	env.sky.sky_material = ProceduralSkyMaterial.new()


func _populate_heroes() -> void:
	if GameData == null:
		return
	var font_res: Font = load(FONT_BOLD_PATH) as Font if ResourceLoader.exists(FONT_BOLD_PATH) else null
	var heroes: Array[Dictionary] = GameData.heroes_list
	var cols: int = 5
	var spacing_x: float = 3.2
	var spacing_z: float = 3.2
	var real_loaded: int = 0
	var fallbacks: Array[String] = []
	var unresolved: Array[String] = []

	for idx: int in range(heroes.size()):
		var h: Dictionary = heroes[idx]
		var hid: String = str(h.get("id", ""))
		var h_name: String = str(h.get("name", hid))
		var row: int = idx / cols
		var col: int = idx % cols
		var px: float = (float(col) - 2.0) * spacing_x - 1.4
		var pz: float = (float(row) - 1.5) * spacing_z

		var model: HeroModel = HeroModel.new()
		model.name = "Hero_%s" % hid
		model.position = Vector3(px, 0.0, pz)
		add_child(model)
		var star: int = (idx % 3) + 1
		var side: int = idx % 2
		model.setup(hid, side, star)
		model.play_state("idle")

		if model.loaded_real_glb:
			real_loaded += 1
		else:
			fallbacks.append(hid)
		unresolved.append_array(model.unresolved_clips)

		var lbl: Label3D = Label3D.new()
		lbl.text = "%s (%d★)" % [h_name, star]
		lbl.position = Vector3(0.0, model.resolved_height + 0.35, 0.0)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.font_size = 48
		lbl.pixel_size = 0.005
		lbl.outline_size = 8
		lbl.outline_modulate = Color("#0F172A")
		lbl.modulate = Color("#F8FAFC") if star < 3 else Color("#FACC15")
		if font_res != null:
			lbl.font = font_res
		model.add_child(lbl)

	print("GALLERY_REPORT loaded_glb=%d/%d fallbacks=%s unresolved_clips=%s" % [
		real_loaded, heroes.size(), str(fallbacks), str(unresolved)
	])


func _populate_structures() -> void:
	var font_res: Font = load(FONT_BOLD_PATH) as Font if ResourceLoader.exists(FONT_BOLD_PATH) else null
	var items: Array[Dictionary] = [
		{ "key": "tower", "label": "Trụ Bảo Vệ", "side": 0, "height": 4.2, "pos": Vector3(8.5, 0.0, -3.5) },
		{ "key": "core", "label": "Nhà Chính", "side": 0, "height": 5.0, "pos": Vector3(8.5, 0.0, 2.5) },
	]
	for item: Dictionary in items:
		var m: HeroModel = HeroModel.new()
		m.name = "Struct_%s" % str(item["key"])
		m.position = item["pos"] as Vector3
		add_child(m)
		m.setup_structure(str(item["key"]), int(item["side"]), float(item["height"]))
		var lbl: Label3D = Label3D.new()
		lbl.text = str(item["label"])
		lbl.position = Vector3(0.0, float(item["height"]) + 0.4, 0.0)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.font_size = 54
		lbl.pixel_size = 0.0055
		lbl.outline_size = 10
		lbl.outline_modulate = Color("#0F172A")
		if font_res != null:
			lbl.font = font_res
		m.add_child(lbl)
