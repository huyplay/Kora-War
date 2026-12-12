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
	"models",
	"traits",
	"decks",
]

signal content_reloaded(revision: int)

var _bundled_content: Dictionary = {}
var content: Dictionary = {}
var content_revision: int = -1
var content_source: String = "bundled"
var heroes_list: Array[Dictionary] = []
var heroes_by_id: Dictionary = {}
var abilities_by_id: Dictionary = {}
var origins_by_id: Dictionary = {}
var roles_by_id: Dictionary = {}
var traits_origins: Dictionary = {}
var traits_roles: Dictionary = {}
var traits_classes: Dictionary = {}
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

	var bnd_traits: Dictionary = _bundled_content.get("traits", {}) as Dictionary if _bundled_content.get("traits", null) is Dictionary else {}
	var traits_cfg: Dictionary = content.get("traits", bnd_traits) as Dictionary if content.get("traits", null) is Dictionary else bnd_traits
	var raw_origins: Dictionary = (traits_cfg.get("origins", {}) as Dictionary).duplicate(true) if traits_cfg.get("origins", null) is Dictionary else {}
	var raw_roles: Dictionary = (traits_cfg.get("roles", {}) as Dictionary).duplicate(true) if traits_cfg.get("roles", null) is Dictionary else {}

	var meta_var: Variant = content.get("meta", null)
	var meta_dict: Dictionary = meta_var as Dictionary if meta_var is Dictionary else {}
	var meta_traits_var: Variant = meta_dict.get("traits", null)
	if meta_traits_var is Dictionary:
		var mt: Dictionary = meta_traits_var as Dictionary
		if mt.get("origins", null) is Dictionary:
			var mt_origins: Dictionary = mt["origins"] as Dictionary
			for oid_var: Variant in mt_origins.keys():
				var oid: String = str(oid_var)
				var ov_var: Variant = mt_origins[oid_var]
				if ov_var is Dictionary:
					var base_o: Dictionary = (raw_origins.get(oid, {}) as Dictionary).duplicate(true) if raw_origins.get(oid, null) is Dictionary else {}
					for k: Variant in (ov_var as Dictionary).keys():
						base_o[k] = (ov_var as Dictionary)[k]
					if (ov_var as Dictionary).has("color") and not (ov_var as Dictionary).has("colorHex"):
						base_o.erase("colorHex")
					raw_origins[oid] = base_o
		if mt.get("roles", null) is Dictionary:
			var mt_roles: Dictionary = mt["roles"] as Dictionary
			for rid_var: Variant in mt_roles.keys():
				var rid: String = str(rid_var)
				var ov_var: Variant = mt_roles[rid_var]
				if ov_var is Dictionary:
					var base_r: Dictionary = (raw_roles.get(rid, {}) as Dictionary).duplicate(true) if raw_roles.get(rid, null) is Dictionary else {}
					for k: Variant in (ov_var as Dictionary).keys():
						base_r[k] = (ov_var as Dictionary)[k]
					if (ov_var as Dictionary).has("color") and not (ov_var as Dictionary).has("colorHex"):
						base_r.erase("colorHex")
					raw_roles[rid] = base_r

	origins_by_id.clear()
	traits_origins.clear()
	for oid_var: Variant in raw_origins.keys():
		var oid: String = str(oid_var)
		var src_var: Variant = raw_origins[oid_var]
		if not (src_var is Dictionary):
			continue
		var norm_o: Dictionary = _normalize_trait_entry(oid, src_var as Dictionary, "#38BDF8")
		origins_by_id[oid] = norm_o["int_entry"] as Dictionary
		traits_origins[oid] = norm_o["hex_entry"] as Dictionary

	roles_by_id.clear()
	traits_roles.clear()
	for rid_var: Variant in raw_roles.keys():
		var rid: String = str(rid_var)
		var src_var: Variant = raw_roles[rid_var]
		if not (src_var is Dictionary):
			continue
		var norm_r: Dictionary = _normalize_trait_entry(rid, src_var as Dictionary, "#60A5FA")
		roles_by_id[rid] = norm_r["int_entry"] as Dictionary
		traits_roles[rid] = norm_r["hex_entry"] as Dictionary
	traits_classes = traits_roles.duplicate(true)

	var bnd_decks: Dictionary = _bundled_content.get("decks", {}) as Dictionary if _bundled_content.get("decks", null) is Dictionary else {}
	var decks_cfg: Dictionary = (content.get("decks", bnd_decks) as Dictionary).duplicate(true) if content.get("decks", null) is Dictionary else bnd_decks.duplicate(true)
	var def_arena_src: Variant = decks_cfg.get("defaultArenaDeck", decks_cfg.get("defaultArena", []))
	var ene_arena_src: Variant = decks_cfg.get("enemyArenaDeck", decks_cfg.get("enemyArena", []))
	default_arena_deck = _to_str_array(def_arena_src)
	enemy_arena_deck = _to_str_array(ene_arena_src)
	default_card_deck = _to_str_array(decks_cfg.get("defaultCard", []))
	enemy_card_deck = _to_str_array(decks_cfg.get("enemyCard", []))

	var arena_decks_var: Variant = meta_dict.get("arenaDecks", null)
	if arena_decks_var is Dictionary:
		var ad: Dictionary = arena_decks_var as Dictionary
		var p_deck_var: Variant = ad.get("defaultPlayerDeck", null)
		if p_deck_var is Array and not (p_deck_var as Array).is_empty():
			default_arena_deck = _to_str_array(p_deck_var)
			decks_cfg["defaultArena"] = default_arena_deck.duplicate()
			decks_cfg["defaultArenaDeck"] = default_arena_deck.duplicate()
		var e_deck_var: Variant = ad.get("defaultEnemyDeck", null)
		if e_deck_var is Array and not (e_deck_var as Array).is_empty():
			enemy_arena_deck = _to_str_array(e_deck_var)
			decks_cfg["enemyArena"] = enemy_arena_deck.duplicate()
			decks_cfg["enemyArenaDeck"] = enemy_arena_deck.duplicate()
		content["decks"] = decks_cfg


static func _parse_trait_color(raw_color: Variant, raw_hex: Variant, fallback_hex: String) -> Dictionary:
	var hex_str: String = ""
	if raw_hex is String:
		var h_trim: String = (raw_hex as String).strip_edges()
		if h_trim.length() == 7 and h_trim.begins_with("#") and h_trim.substr(1).is_valid_hex_number(false):
			hex_str = h_trim.to_upper()
	if hex_str == "" and raw_color is String:
		var c_trim: String = (raw_color as String).strip_edges()
		if c_trim.length() == 7 and c_trim.begins_with("#") and c_trim.substr(1).is_valid_hex_number(false):
			hex_str = c_trim.to_upper()
	if hex_str != "":
		return {
			"int": hex_str.substr(1).hex_to_int(),
			"hex": hex_str,
		}
	if raw_color is int or raw_color is float:
		var c_int: int = clampi(int(raw_color), 0, 0xFFFFFF)
		return {
			"int": c_int,
			"hex": "#%06X" % c_int,
		}
	var fb: String = fallback_hex.to_upper()
	return {
		"int": fb.substr(1).hex_to_int(),
		"hex": fb,
	}


static func _normalize_trait_entry(trait_id: String, src: Dictionary, fallback_hex: String) -> Dictionary:
	var parsed_col: Dictionary = _parse_trait_color(src.get("color", null), src.get("colorHex", null), fallback_hex)
	var col_int: int = int(parsed_col["int"])
	var col_hex: String = str(parsed_col["hex"])
	var t_name: String = str(src.get("name", trait_id))
	var t_title: String = str(src.get("title", t_name))
	var t_summary: String = str(src.get("summary", src.get("effect", "")))
	var t_effect: String = t_summary if t_summary != "" else str(src.get("effect", ""))
	var t_icon: String = str(src.get("icon", ""))

	var int_entry: Dictionary = src.duplicate(true)
	int_entry["id"] = trait_id
	int_entry["icon"] = t_icon
	int_entry["name"] = t_name
	int_entry["title"] = t_title
	int_entry["summary"] = t_summary
	int_entry["effect"] = t_effect
	int_entry["color"] = col_int
	int_entry["colorHex"] = col_hex

	var hex_entry: Dictionary = int_entry.duplicate(true)
	hex_entry["color"] = col_hex
	hex_entry["colorInt"] = col_int

	return {
		"int_entry": int_entry,
		"hex_entry": hex_entry,
	}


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
	if remote.has("models") and not (remote["models"] is Dictionary):
		return {}
	if remote.has("traits") and not (remote["traits"] is Dictionary):
		return {}
	if remote.has("decks") and not (remote["decks"] is Dictionary):
		return {}

	var out: Dictionary = base.duplicate(true)
	for key: String in ALLOWED_REMOTE_KEYS:
		if not remote.has(key):
			continue
		var val: Variant = remote[key]
		if key == "traits" and val is Dictionary:
			var rt: Dictionary = val as Dictionary
			var out_traits: Dictionary = (out.get("traits", {}) as Dictionary).duplicate(true) if out.get("traits", null) is Dictionary else {}
			if rt.get("origins", null) is Dictionary:
				out_traits["origins"] = (rt["origins"] as Dictionary).duplicate(true)
			if rt.get("roles", null) is Dictionary:
				out_traits["roles"] = (rt["roles"] as Dictionary).duplicate(true)
			out["traits"] = out_traits
			continue
		if key == "decks" and val is Dictionary:
			var rd: Dictionary = val as Dictionary
			var out_decks: Dictionary = (out.get("decks", {}) as Dictionary).duplicate(true) if out.get("decks", null) is Dictionary else {}
			for d_key: String in ["defaultArena", "enemyArena", "defaultArenaDeck", "enemyArenaDeck", "defaultCard", "enemyCard"]:
				if rd.get(d_key, null) is Array:
					out_decks[d_key] = (rd[d_key] as Array).duplicate(true)
			out["decks"] = out_decks
			continue
		if key == "presentation" and val is Dictionary:
			var b_pres_var: Variant = out.get("presentation", null)
			var b_pres: Dictionary = b_pres_var as Dictionary if b_pres_var is Dictionary else {}
			out["presentation"] = _merge_presentation(b_pres, val as Dictionary)
			continue
		if key == "audio" and val is Dictionary:
			var b_audio_var: Variant = out.get("audio", null)
			var b_audio: Dictionary = b_audio_var as Dictionary if b_audio_var is Dictionary else {}
			out["audio"] = _merge_flat_dict(b_audio, val as Dictionary)
			continue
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


static func _merge_flat_dict(base_dict: Dictionary, patch_dict: Dictionary) -> Dictionary:
	var merged: Dictionary = base_dict.duplicate(true)
	for k: Variant in patch_dict.keys():
		var v: Variant = patch_dict[k]
		if v == null:
			continue
		if v is Dictionary:
			merged[k] = (v as Dictionary).duplicate(true)
		elif v is Array:
			merged[k] = (v as Array).duplicate(true)
		else:
			merged[k] = v
	return merged


static func default_presentation() -> Dictionary:
	return {
		"formation": {
			"enabled": true,
			"radius": 0.6,
			"laneRows": 3,
			"spacing": 0.12,
			"smoothing": 14,
			"modelScale": 0.88,
		},
		"environment": {
			"themePreset": "volcanic_citadel",
			"sunColor": "#FFF2D6",
			"sunEnergy": 1.38,
			"sunPitchDeg": 50,
			"sunYawDeg": -30,
			"rimColor": "#7DD3FC",
			"rimEnergy": 0.48,
			"ambientColor": "#8B7EC8",
			"ambientEnergy": 0.85,
			"skyEnergy": 0.95,
			"fogEnabled": true,
			"fogColor": "#1A1124",
			"fogDensity": 0.0075,
			"glowEnabled": true,
			"glowIntensity": 0.48,
			"glowBloom": 0.16,
			"glowHdrThreshold": 0.88,
			"abyssBaseColor": "#140D14",
			"abyssFlowColor": "#EA580C",
			"abyssEmission": 1.25,
			"bridgeStoneTint": "#C4AC9A",
			"laneStripTint": "#D4BEA8",
			"cliffTint": "#4A3835",
			"railBronzeColor": "#9A6B3B",
			"railRuneColor": "#38BDF8",
			"railRuneSpeed": 1.2,
			"railRuneIntensity": 1.65,
			"crystalAllyColor": "#38BDF8",
			"crystalEnemyColor": "#FB7185",
			"torchFlameColor": "#FB923C",
			"torchLightEnergy": 2.2,
			"torchEmberCount": 5,
			"sanctumBgColor": "#120E1D",
			"sanctumPillarTint": "#6E5D88",
			"sanctumRimEnergy": 0.68,
			"cliffBasaltColor": "#1C1720",
			"cliffEmberGlow": 1.15,
			"battlementsEnabled": true,
			"sanctumMedallionGlow": 1.25,
			"sanctumCrestGemColor": "#38BDF8",
			"sanctumCrestRimColor": "#F59E0B",
			"sanctumSpotColor": "#FEF08A",
			"sanctumSpotEnergy": 4.6,
			"lavaBounceEnergy": 1.35,
			"spawnPortalGlow": 1.55,
			"vistaRuinsEnabled": true,
			"sanctumWindowGlow": 1.35,
			"sanctumGodRayIntensity": 1.0,
			"sanctumCarpetColor": "#6D1D3A",
			"bastionPortalGlow": 1.45,
			"bastionTurretsEnabled": true,
			"sanctumVaultArchesEnabled": true,
			"chest3dCeremonyEnabled": true,
			"draftTableGlow": 1.15,
			"draftTableSpeed": 1.0,
			"resultPodiumGlow": 1.25,
			"abyssMistIntensity": 1.0,
			"abyssEmberCount": 18,
			"phaseAtmosphereShift": 1.0,
		},
		"camera": {
			"baseDistance": 24.0,
			"pitchDeg": 52.0,
			"fovDeg": 40.0,
			"zoomMin": 0.8,
			"zoomMax": 1.2,
			"panLimitX": 5.0,
			"autoFocusWeight": 0.22,
			"shakeScale": 1.0,
			"punchFovKickDeg": 1.8,
			"victoryZoom": 0.8,
			"victoryPitchDeg": 45.0,
		},
		"juice": {
			"hitStopScale": 1.0,
			"critThreshold": 85,
			"critColor": "#FDE047",
			"floatingTextScale": 1.0,
			"contactShadowEnabled": true,
			"contactShadowAlpha": 0.42,
			"starScales": [1.0, 1.15, 1.32],
			"towerSmokeHpRatio": 0.68,
			"towerCrackHpRatio": 0.5,
			"coreDangerHpRatio": 0.35,
			"spellEdgeTintAlpha": 0.26,
			"towerHaloSpeed": 1.4,
			"crystalFresnelPower": 2.4,
			"crystalPulseSpeed": 2.6,
			"coreGlowEnergy": 2.2,
			"portraitRimIntensity": 3.2,
			"cardFoilEpicEnabled": true,
			"cardHoloStrength": 0.65,
			"cardFoilSpeed": 0.45,
			"star3AuraIntensity": 1.9,
			"towerRuneGlow": 1.75,
			"towerBannersEnabled": true,
			"unitAuraIntensity": 1.28,
			"weaponVfxScale": 1.0,
			"coreAstrolabeSpeed": 1.25,
			"groundScorchIntensity": 1.0,
			"portraitOriginTintStrength": 0.85,
			"portraitBackdropVignette": 0.48,
			"cardFlipSpeed": 1.0,
			"cardFlipPerspective": 0.38,
			"cardFlipFoilIntensity": 0.78,
			"cardFlipEdgeThickness": 0.032,
			"cardFlipLiftPx": 10.0,
			"cardTiltStrength": 0.2,
			"mergeAscensionIntensity": 1.25,
			"overtimeEdgeIntensity": 1.25,
			"unitDissolveDuration": 0.65,
			"unitDissolveEdgeGlow": 2.2,
			"collapseVfxScale": 1.0,
			"vsIntroSlamScale": 1.0,
		},
		"campaign": {
			"chapter1Tint": "#133429",
			"chapter2Tint": "#170B24",
			"leyLineSpeed": 1.2,
			"bossAuraIntensity": 1.0,
			"riverGlow": 1.15,
			"portalVortexSpeed": 1.15,
		},
		"spellVfx": {
			"wind": { "launchArc": true, "arcApex": 2.65, "scale": 1.0, "trauma": 0.18, "hitStopSec": 0.0, "cameraPunch": 1.0, "sfxDb": -2.5, "duckDb": 0.0 },
			"fire": { "launchArc": false, "arcApex": 2.65, "scale": 1.0, "trauma": 0.44, "hitStopSec": 0.05, "cameraPunch": 0.955, "sfxDb": -2.5, "duckDb": -5.5 },
			"lightning": { "launchArc": true, "arcApex": 2.65, "scale": 1.0, "trauma": 0.48, "hitStopSec": 0.06, "cameraPunch": 0.955, "sfxDb": -2.5, "duckDb": -6.0 },
			"ice": { "launchArc": true, "arcApex": 2.65, "scale": 1.0, "trauma": 0.26, "hitStopSec": 0.03, "cameraPunch": 0.975, "sfxDb": -2.5, "duckDb": -3.5 },
			"heal": { "launchArc": true, "arcApex": 2.65, "scale": 1.0, "trauma": 0.08, "hitStopSec": 0.0, "cameraPunch": 1.0, "sfxDb": -2.5, "duckDb": 0.0 },
			"shield": { "launchArc": true, "arcApex": 2.65, "scale": 1.0, "trauma": 0.12, "hitStopSec": 0.0, "cameraPunch": 1.0, "sfxDb": -2.5, "duckDb": 0.0 },
			"weaken": { "launchArc": true, "arcApex": 2.65, "scale": 1.0, "trauma": 0.14, "hitStopSec": 0.0, "cameraPunch": 1.0, "sfxDb": -2.5, "duckDb": 0.0 },
			"haste": { "launchArc": true, "arcApex": 2.65, "scale": 1.0, "trauma": 0.08, "hitStopSec": 0.0, "cameraPunch": 1.0, "sfxDb": -2.5, "duckDb": 0.0 },
		},
		"combatUi": {
			"allyHpColor": "#2563EB",
			"enemyHpColor": "#DC2626",
			"shieldBarColor": "#F8FAFC",
			"hpTickStep": 250,
			"showSkillBars": true,
			"showStatusIcons": true,
			"deployValidColor": "#38BDF8",
			"deployInvalidColor": "#EF4444",
			"laneHighlightColor": "#FACC15",
			"heroCalloutMax": 4,
			"heroCalloutCooldownSec": 2.2,
			"manaBarGlow": 1.15,
			"sidePillarDetail": 1.0,
			"deckGridColumns": 0,
			"mobileTouchScale": 1.0,
			"cancelZoneEnabled": true,
			"longPressPreviewSec": 0.42,
			"ultCutinCooldownSec": 4.5,
			"sceneTransitionSec": 0.18,
		},
	}


static func _overlay_presentation(base_pres: Dictionary, patch_pres: Dictionary) -> Dictionary:
	var out_pres: Dictionary = base_pres.duplicate(true)
	if patch_pres.is_empty():
		return out_pres
	for section_key: String in ["formation", "environment", "camera", "juice", "campaign", "combatUi"]:
		var r_sec: Variant = patch_pres.get(section_key, null)
		if r_sec is Dictionary:
			var b_sec_var: Variant = out_pres.get(section_key, null)
			var b_sec: Dictionary = b_sec_var as Dictionary if b_sec_var is Dictionary else {}
			out_pres[section_key] = _merge_flat_dict(b_sec, r_sec as Dictionary)
	var r_sv_var: Variant = patch_pres.get("spellVfx", null)
	if r_sv_var is Dictionary:
		var r_sv_map: Dictionary = r_sv_var as Dictionary
		var b_sv_var: Variant = out_pres.get("spellVfx", null)
		var out_sv_map: Dictionary = (b_sv_var as Dictionary).duplicate(true) if b_sv_var is Dictionary else {}
		for spell_key_var: Variant in r_sv_map.keys():
			var spell_key: String = str(spell_key_var)
			var r_entry: Variant = r_sv_map[spell_key_var]
			if r_entry is Dictionary:
				var b_entry_var: Variant = out_sv_map.get(spell_key, null)
				var b_entry: Dictionary = b_entry_var as Dictionary if b_entry_var is Dictionary else {}
				out_sv_map[spell_key] = _merge_flat_dict(b_entry, r_entry as Dictionary)
		out_pres["spellVfx"] = out_sv_map
	for extra_key_var: Variant in patch_pres.keys():
		var extra_key: String = str(extra_key_var)
		if extra_key in ["formation", "environment", "camera", "juice", "campaign", "combatUi", "spellVfx"]:
			continue
		var extra_val: Variant = patch_pres[extra_key_var]
		if extra_val is Dictionary:
			out_pres[extra_key] = (extra_val as Dictionary).duplicate(true)
		elif extra_val is Array:
			out_pres[extra_key] = (extra_val as Array).duplicate(true)
		elif extra_val != null:
			out_pres[extra_key] = extra_val
	return out_pres


static func _merge_presentation(base_pres: Dictionary, remote_pres: Dictionary) -> Dictionary:
	var seeded: Dictionary = _overlay_presentation(default_presentation(), base_pres)
	return _overlay_presentation(seeded, remote_pres)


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
	if content.has("items") and content.get("items", null) is Array:
		return content["items"] as Array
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
	if bnd_pres is Dictionary and not (bnd_pres as Dictionary).is_empty():
		return bnd_pres as Dictionary
	return default_presentation()


func spell_vfx(spell_id: String) -> Dictionary:
	var def_sv: Dictionary = default_presentation().get("spellVfx", {}) as Dictionary
	var bnd_entry: Dictionary = (def_sv.get(spell_id, {}) as Dictionary).duplicate(true) if def_sv.get(spell_id, null) is Dictionary else {}
	var bnd_pres: Variant = _bundled_content.get("presentation", null)
	if bnd_pres is Dictionary:
		var bnd_sv: Variant = (bnd_pres as Dictionary).get("spellVfx", null)
		if bnd_sv is Dictionary and (bnd_sv as Dictionary).get(spell_id, null) is Dictionary:
			bnd_entry = _merge_flat_dict(bnd_entry, (bnd_sv as Dictionary)[spell_id] as Dictionary)
	var pres: Dictionary = presentation()
	var sv_map: Variant = pres.get("spellVfx", null)
	if sv_map is Dictionary and (sv_map as Dictionary).get(spell_id, null) is Dictionary:
		return _merge_flat_dict(bnd_entry, (sv_map as Dictionary)[spell_id] as Dictionary)
	return bnd_entry


func combat_ui() -> Dictionary:
	var bnd_cui: Dictionary = (default_presentation().get("combatUi", {}) as Dictionary).duplicate(true)
	var bnd_pres: Variant = _bundled_content.get("presentation", null)
	if bnd_pres is Dictionary and (bnd_pres as Dictionary).get("combatUi", null) is Dictionary:
		bnd_cui = _merge_flat_dict(bnd_cui, (bnd_pres as Dictionary)["combatUi"] as Dictionary)
	var pres: Dictionary = presentation()
	var cui: Variant = pres.get("combatUi", null)
	if cui is Dictionary and not (cui as Dictionary).is_empty():
		return _merge_flat_dict(bnd_cui, cui as Dictionary)
	return bnd_cui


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
	var heroes_map_var: Variant = model_bindings.get("heroes", {})
	var base_var: Variant = (heroes_map_var as Dictionary).get(hero_id, {}) if heroes_map_var is Dictionary else {}
	var out: Dictionary = (base_var as Dictionary).duplicate(true) if base_var is Dictionary else {}
	var models_var: Variant = content.get("models", null)
	if models_var is Dictionary:
		var ov_var: Variant = (models_var as Dictionary).get(hero_id, null)
		if ov_var is Dictionary:
			var ov: Dictionary = ov_var as Dictionary
			if ov.has("height") and (ov["height"] is float or ov["height"] is int):
				out["height"] = float(ov["height"])
			if ov.has("yaw") and (ov["yaw"] is float or ov["yaw"] is int):
				out["yaw"] = float(ov["yaw"])
			if ov.get("clips", null) is Dictionary:
				var merged_clips: Dictionary = (out.get("clips", {}) as Dictionary).duplicate(true) if out.get("clips", null) is Dictionary else {}
				var ov_clips: Dictionary = ov["clips"] as Dictionary
				for k: Variant in ov_clips.keys():
					var clip_val: String = str(ov_clips[k]).strip_edges()
					if clip_val != "":
						merged_clips[str(k)] = clip_val
				out["clips"] = merged_clips
			if ov.has("assetId") and str(ov["assetId"]) != "":
				out["assetId"] = str(ov["assetId"])
			if ov.has("animationAssetId") and str(ov["animationAssetId"]) != "":
				out["animationAssetId"] = str(ov["animationAssetId"])
	return out
