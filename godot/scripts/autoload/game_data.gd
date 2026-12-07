extends Node
## Autoload singleton loading res://data/content.json, cached/remote updates, and model_bindings.json.

const CONTENT_PATH := "res://data/content.json"
const BINDINGS_PATH := "res://data/model_bindings.json"
const CACHE_PATH := "user://content_cache.json"
const ALLOWED_REMOTE_KEYS: Array[String] = [
	"rules",
	"heroes",
	"abilities",
	"gameplay",
	"economy",
	"items",
	"meta",
	"communication",
	"presentation",
	"vfx",
	"map",
	"audio",
]

signal content_reloaded(revision: int)

var _bundled_content: Dictionary = {}
var content: Dictionary = {}
var content_revision: int = -1
var content_source: String = "bundled"
var heroes_list: Array[Dictionary] = []
var heroes_by_id: Dictionary = {}
var abilities_by_id: Dictionary = {}
var traits_origins: Dictionary = {}
var traits_roles: Dictionary = {}
var default_arena_deck: Array[String] = []
var enemy_arena_deck: Array[String] = []
var default_card_deck: Array[String] = []
var enemy_card_deck: Array[String] = []
var model_bindings: Dictionary = {}
var preloaded: Dictionary = {}
var loaded: bool = false


func _ready() -> void:
	reload()


func reload() -> void:
	loaded = false
	_bundled_content = {}
	content_revision = -1
	content_source = "bundled"
	if FileAccess.file_exists(CONTENT_PATH):
		var raw: String = FileAccess.get_file_as_string(CONTENT_PATH)
		var parsed: Variant = JSON.parse_string(raw)
		if parsed is Dictionary:
			_bundled_content = parsed as Dictionary
			_apply_content(_bundled_content)
	else:
		push_error("GameData: missing %s" % CONTENT_PATH)

	if FileAccess.file_exists(BINDINGS_PATH):
		var b_raw: String = FileAccess.get_file_as_string(BINDINGS_PATH)
		var b_parsed: Variant = JSON.parse_string(b_raw)
		if b_parsed is Dictionary:
			model_bindings = b_parsed as Dictionary

	load_cache(CACHE_PATH)


func _apply_content(dict: Dictionary) -> void:
	content = dict.duplicate(true)
	loaded = not content.is_empty()

	heroes_list.clear()
	heroes_by_id.clear()
	var heroes_var: Variant = content.get("heroes", [])
	if heroes_var is Array:
		for h_var: Variant in (heroes_var as Array):
			if h_var is Dictionary:
				var h: Dictionary = h_var as Dictionary
				heroes_list.append(h)
				heroes_by_id[str(h.get("id", ""))] = h

	var ab_var: Variant = content.get("abilities", {})
	abilities_by_id = (ab_var as Dictionary).duplicate(true) if ab_var is Dictionary else {}
	var traits_cfg: Dictionary = content.get("traits", {}) as Dictionary if content.get("traits", null) is Dictionary else {}
	traits_origins = (traits_cfg.get("origins", {}) as Dictionary).duplicate(true) if traits_cfg.get("origins", null) is Dictionary else {}
	traits_roles = (traits_cfg.get("roles", {}) as Dictionary).duplicate(true) if traits_cfg.get("roles", null) is Dictionary else {}

	var decks_cfg: Dictionary = content.get("decks", {}) as Dictionary if content.get("decks", null) is Dictionary else {}
	default_arena_deck = _to_str_array(decks_cfg.get("defaultArena", []))
	enemy_arena_deck = _to_str_array(decks_cfg.get("enemyArena", []))
	default_card_deck = _to_str_array(decks_cfg.get("defaultCard", []))
	enemy_card_deck = _to_str_array(decks_cfg.get("enemyCard", []))


func load_cache(path: String = CACHE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var raw: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return false
	var cached: Dictionary = parsed as Dictionary
	var remote_var: Variant = cached.get("content", null)
	if not (remote_var is Dictionary):
		return false
	var merged: Dictionary = merge_remote_content(_bundled_content, remote_var as Dictionary)
	if merged.is_empty():
		return false
	_apply_content(merged)
	content_revision = int(cached.get("revision", -1))
	content_source = "cache"
	return true


func save_cache(revision: int, remote_content: Dictionary, path: String = CACHE_PATH) -> bool:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	var payload: Dictionary = {
		"revision": revision,
		"content": remote_content,
	}
	var ok: bool = f.store_string(JSON.stringify(payload))
	f.flush()
	f.close()
	return ok


func sync_remote(base_url: String, timeout_sec: float = 2.5, allow_interactive: bool = false) -> bool:
	var qa_node: Node = get_node_or_null("/root/QA")
	if qa_node != null and bool(qa_node.get("active")):
		return false
	if not allow_interactive and (DisplayServer.get_name() == "headless" or OS.has_feature("headless")):
		return false
	var clean_url: String = base_url.strip_edges().trim_suffix("/")
	if clean_url == "":
		return false

	var req: HTTPRequest = HTTPRequest.new()
	req.timeout = maxf(0.2, timeout_sec)
	add_child(req)
	var headers: PackedStringArray = PackedStringArray(["x-kora-request: 1"])
	var err: Error = req.request(clean_url + "/api/content", headers, HTTPClient.METHOD_GET)
	if err != OK:
		req.queue_free()
		return false
	var res: Array = await req.request_completed
	req.queue_free()

	if res.size() < 4 or int(res[0]) != HTTPRequest.RESULT_SUCCESS or int(res[1]) != 200:
		return false
	var body_bytes: PackedByteArray = res[3] as PackedByteArray
	var parsed: Variant = JSON.parse_string(body_bytes.get_string_from_utf8())
	if not (parsed is Dictionary):
		return false
	var packet: Dictionary = parsed as Dictionary
	var remote_var: Variant = packet.get("content", null)
	if not (remote_var is Dictionary):
		return false
	var remote_dict: Dictionary = remote_var as Dictionary
	var merged: Dictionary = merge_remote_content(_bundled_content, remote_dict)
	if merged.is_empty():
		return false
	var rev: int = int(packet.get("revision", -1))
	_apply_content(merged)
	content_revision = rev
	content_source = "remote"
	save_cache(rev, remote_dict, CACHE_PATH)
	content_reloaded.emit(rev)
	return true


static func merge_remote_content(base: Dictionary, remote: Dictionary) -> Dictionary:
	if remote.is_empty():
		return {}
	if remote.has("heroes"):
		var rh: Variant = remote["heroes"]
		if not (rh is Array) or (rh as Array).is_empty():
			return {}
	if remote.has("gameplay"):
		var rg: Variant = remote["gameplay"]
		if not (rg is Dictionary):
			return {}
		var rg_d: Dictionary = rg as Dictionary
		if not (rg_d.get("deck", null) is Dictionary) or (rg_d["deck"] as Dictionary).is_empty():
			return {}
		if not (rg_d.get("spells", null) is Dictionary) or (rg_d["spells"] as Dictionary).is_empty():
			return {}
	if remote.has("rules") and not (remote["rules"] is Dictionary):
		return {}
	if remote.has("abilities") and not (remote["abilities"] is Dictionary):
		return {}
	if remote.has("economy") and not (remote["economy"] is Dictionary):
		return {}
	if remote.has("items") and not (remote["items"] is Array):
		return {}
	if remote.has("meta") and not (remote["meta"] is Dictionary):
		return {}
	if remote.has("communication") and not (remote["communication"] is Dictionary):
		return {}
	if remote.has("presentation") and not (remote["presentation"] is Dictionary):
		return {}
	if remote.has("vfx") and not (remote["vfx"] is Dictionary):
		return {}
	if remote.has("map") and not (remote["map"] is Dictionary):
		return {}
	if remote.has("audio") and not (remote["audio"] is Dictionary):
		return {}

	var out: Dictionary = base.duplicate(true)
	for key: String in ALLOWED_REMOTE_KEYS:
		if not remote.has(key):
			continue
		var val: Variant = remote[key]
		if val is Dictionary:
			out[key] = (val as Dictionary).duplicate(true)
		elif val is Array:
			out[key] = (val as Array).duplicate(true)

	var out_heroes: Variant = out.get("heroes", null)
	if not (out_heroes is Array) or (out_heroes as Array).is_empty():
		return {}
	var out_gp: Variant = out.get("gameplay", null)
	if not (out_gp is Dictionary):
		return {}
	var out_gp_d: Dictionary = out_gp as Dictionary
	if not (out_gp_d.get("deck", null) is Dictionary) or (out_gp_d["deck"] as Dictionary).is_empty():
		return {}
	if not (out_gp_d.get("spells", null) is Dictionary) or (out_gp_d["spells"] as Dictionary).is_empty():
		return {}
	return out


func meta() -> Dictionary:
	var cur_meta: Variant = content.get("meta", null)
	if cur_meta is Dictionary and not (cur_meta as Dictionary).is_empty():
		return cur_meta as Dictionary
	var bnd_meta: Variant = _bundled_content.get("meta", null)
	if bnd_meta is Dictionary:
		return bnd_meta as Dictionary
	return {}


func communication() -> Dictionary:
	var cur_comm: Variant = content.get("communication", null)
	if cur_comm is Dictionary and not (cur_comm as Dictionary).is_empty():
		return cur_comm as Dictionary
	var bnd_comm: Variant = _bundled_content.get("communication", null)
	if bnd_comm is Dictionary:
		return bnd_comm as Dictionary
	return {}


func items() -> Array:
	var cur_items: Variant = content.get("items", null)
	if cur_items is Array and not (cur_items as Array).is_empty():
		return cur_items as Array
	var bnd_items: Variant = _bundled_content.get("items", null)
	if bnd_items is Array:
		return bnd_items as Array
	return []


func economy() -> Dictionary:
	var cur_econ: Variant = content.get("economy", null)
	if cur_econ is Dictionary and not (cur_econ as Dictionary).is_empty():
		return cur_econ as Dictionary
	var bnd_econ: Variant = _bundled_content.get("economy", null)
	if bnd_econ is Dictionary:
		return bnd_econ as Dictionary
	return {}


func presentation() -> Dictionary:
	var cur_pres: Variant = content.get("presentation", null)
	if cur_pres is Dictionary and not (cur_pres as Dictionary).is_empty():
		return cur_pres as Dictionary
	var bnd_pres: Variant = _bundled_content.get("presentation", null)
	if bnd_pres is Dictionary:
		return bnd_pres as Dictionary
	return {}


func map_cfg() -> Dictionary:
	var cur_map: Variant = content.get("map", null)
	if cur_map is Dictionary and not (cur_map as Dictionary).is_empty():
		return cur_map as Dictionary
	var bnd_map: Variant = _bundled_content.get("map", null)
	if bnd_map is Dictionary:
		return bnd_map as Dictionary
	return {}


func vfx_cfg() -> Dictionary:
	var cur_vfx: Variant = content.get("vfx", null)
	if cur_vfx is Dictionary and not (cur_vfx as Dictionary).is_empty():
		return cur_vfx as Dictionary
	var bnd_vfx: Variant = _bundled_content.get("vfx", null)
	if bnd_vfx is Dictionary:
		return bnd_vfx as Dictionary
	return {}


func audio_cfg() -> Dictionary:
	var cur_audio: Variant = content.get("audio", null)
	if cur_audio is Dictionary and not (cur_audio as Dictionary).is_empty():
		return cur_audio as Dictionary
	var bnd_audio: Variant = _bundled_content.get("audio", null)
	if bnd_audio is Dictionary:
		return bnd_audio as Dictionary
	return {}


static func _to_str_array(arr_var: Variant) -> Array[String]:
	var out: Array[String] = []
	if arr_var is Array:
		for item: Variant in (arr_var as Array):
			out.append(str(item))
	return out


func get_hero(hero_id: String) -> Dictionary:
	return heroes_by_id.get(hero_id, {}) as Dictionary


func get_spell(spell_id: String) -> Dictionary:
	var gp: Dictionary = content.get("gameplay", {}) as Dictionary
	var spells: Dictionary = gp.get("spells", {}) as Dictionary
	return spells.get(spell_id, {}) as Dictionary


func arena_spell(spell_id: String) -> Dictionary:
	var base: Dictionary = get_spell(spell_id).duplicate(true)
	if base.is_empty():
		return {}
	var gp: Dictionary = content.get("gameplay", {}) as Dictionary
	var arena_cfg: Dictionary = gp.get("arena", {}) as Dictionary
	var overrides: Dictionary = arena_cfg.get("spells", {}) as Dictionary
	if overrides.has(spell_id) and overrides[spell_id] is Dictionary:
		var ov: Dictionary = (overrides[spell_id] as Dictionary).duplicate(true)
		for k: Variant in ov.keys():
			base[k] = ov[k]
	return base


func get_model_binding(hero_id: String) -> Dictionary:
	var heroes_map: Dictionary = model_bindings.get("heroes", {}) as Dictionary
	return heroes_map.get(hero_id, {}) as Dictionary
