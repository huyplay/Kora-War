extends Node
## Persistent player profile, decks, draft/mulligan match state, and settings.

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 1

signal deck_changed
signal settings_changed
signal stats_changed

var save_data: Dictionary = {}
var active_battle: BattleSim = null
var active_draft: DraftState = null
var last_result: Dictionary = {}
var match_seed: int = 20261013
var match_difficulty: String = "normal"
var pending_player_deck: Array[String] = []
var pending_enemy_deck: Array[String] = []
var last_match_meta: Dictionary = {}
var active_replay: Dictionary = {}
var tutorial_step: int = 0


func _ready() -> void:
	load_save()


func default_save() -> Dictionary:
	var fallback_deck: Array = GameData.default_arena_deck.duplicate()
	return {
		"version": SAVE_VERSION,
		"playerName": "Chiến Tướng",
		"deck": fallback_deck,
		"wins": 0,
		"losses": 0,
		"highestStar": 1,
		"gold": 7320,
		"gems": 455,
		"xp": 2040,
		"cardLevels": {},
		"matchHistory": [],
		"pvpToken": "",
		"tutorialSeen": false,
		"settings": {
			"masterVolume": 0.9,
			"sfxVolume": 0.9,
			"bgmVolume": 0.7,
			"voiceVolume": 0.85,
			"quality": "high",
			"shakeStrength": 1.0,
			"reduceFlash": false,
			"difficulty": "normal",
			"serverUrl": "http://127.0.0.1:8787",
		},
	}


func load_save(path: String = SAVE_PATH) -> void:
	var base: Dictionary = default_save()
	var loaded_dict: Variant = null
	for candidate: String in [path, path + ".bak"]:
		if FileAccess.file_exists(candidate):
			var raw: String = FileAccess.get_file_as_string(candidate)
			var j: JSON = JSON.new()
			if j.parse(raw) == OK and j.data is Dictionary:
				loaded_dict = j.data
				break
	if loaded_dict is Dictionary:
		base = _migrate_save(loaded_dict as Dictionary, base)
	save_data = base
	match_difficulty = str((save_data.get("settings", {}) as Dictionary).get("difficulty", "normal"))


func save_to_disk(path: String = SAVE_PATH) -> bool:
	var abs_path: String = ProjectSettings.globalize_path(path) if path.begins_with("user://") else path
	var dir_path: String = abs_path.get_base_dir()
	DirAccess.make_dir_recursive_absolute(dir_path)
	var tmp_path: String = path + ".tmp"
	var abs_tmp: String = abs_path + ".tmp"
	var abs_bak: String = abs_path + ".bak"
	var f: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return false
	var payload: String = JSON.stringify(save_data, "\t") + "\n"
	if not f.store_string(payload):
		f.close()
		return false
	f.flush()
	f.close()
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".bak"):
			DirAccess.remove_absolute(abs_bak)
		DirAccess.rename_absolute(abs_path, abs_bak)
	return DirAccess.rename_absolute(abs_tmp, abs_path) == OK


func _migrate_save(raw: Dictionary, defaults: Dictionary) -> Dictionary:
	var out: Dictionary = defaults.duplicate(true)
	out["playerName"] = str(raw.get("playerName", out["playerName"]))
	out["wins"] = int(raw.get("wins", 0))
	out["losses"] = int(raw.get("losses", 0))
	out["highestStar"] = int(raw.get("highestStar", 1))
	out["gold"] = maxi(0, int(raw.get("gold", out["gold"])))
	out["gems"] = maxi(0, int(raw.get("gems", out["gems"])))
	out["xp"] = maxi(0, int(raw.get("xp", out["xp"])))
	out["pvpToken"] = str(raw.get("pvpToken", ""))
	if raw.get("cardLevels", null) is Dictionary:
		var clean_lv: Dictionary = {}
		var raw_lv: Dictionary = raw["cardLevels"] as Dictionary
		for ck: Variant in raw_lv.keys():
			clean_lv[str(ck)] = clampi(int(raw_lv[ck]), 0, 20)
		out["cardLevels"] = clean_lv
	if raw.get("matchHistory", null) is Array:
		var clean_hist: Array = []
		for h_item: Variant in (raw["matchHistory"] as Array):
			if h_item is Dictionary and clean_hist.size() < 8:
				clean_hist.append((h_item as Dictionary).duplicate(true))
		out["matchHistory"] = clean_hist
	out["tutorialSeen"] = bool(raw.get("tutorialSeen", false))
	var raw_deck: Variant = raw.get("deck", [])
	if raw_deck is Array and not (raw_deck as Array).is_empty():
		var gp: Dictionary = GameData.content.get("gameplay", {}) as Dictionary
		if not gp.is_empty() and DrawDeck.deck_error(raw_deck, gp, GameData.heroes_by_id, true) == "":
			out["deck"] = (raw_deck as Array).duplicate()
	var raw_settings: Dictionary = raw.get("settings", {}) as Dictionary
	var out_settings: Dictionary = out["settings"] as Dictionary
	for key: Variant in out_settings.keys():
		if raw_settings.has(key):
			out_settings[key] = raw_settings[key]
	out["version"] = SAVE_VERSION
	return out


func get_deck() -> Array[String]:
	var out: Array[String] = []
	for item: Variant in (save_data.get("deck", []) as Array):
		out.append(str(item))
	if out.is_empty():
		out = GameData.default_arena_deck.duplicate()
	return out


func set_deck(cards: Array) -> void:
	save_data["deck"] = cards.duplicate()
	save_to_disk()
	deck_changed.emit()


func get_settings() -> Dictionary:
	return save_data.get("settings", {}) as Dictionary


func update_settings(patch: Dictionary) -> void:
	var s: Dictionary = get_settings()
	for k: Variant in patch.keys():
		s[k] = patch[k]
	match_difficulty = str(s.get("difficulty", "normal"))
	save_to_disk()
	settings_changed.emit()


func record_match_result(
	winner_side: int,
	stats_arr: Array,
	highest_star: int,
	mvp_hero: String,
	mvp_dmg: float,
	unlocked_tiers: Array,
	hero_breakdown: Array = [],
) -> void:
	if winner_side == 0:
		save_data["wins"] = int(save_data.get("wins", 0)) + 1
		save_data["gold"] = int(save_data.get("gold", 7320)) + 150
		save_data["gems"] = int(save_data.get("gems", 455)) + 15
		save_data["xp"] = int(save_data.get("xp", 2040)) + 120
	else:
		save_data["losses"] = int(save_data.get("losses", 0)) + 1
		save_data["gold"] = int(save_data.get("gold", 7320)) + 45
		save_data["xp"] = int(save_data.get("xp", 2040)) + 40
	save_data["highestStar"] = maxi(int(save_data.get("highestStar", 1)), highest_star)
	last_result = {
		"winner": winner_side,
		"stats": stats_arr.duplicate(true),
		"highestStar": highest_star,
		"mvpHero": mvp_hero,
		"mvpDamage": mvp_dmg,
		"tiers": unlocked_tiers.duplicate(true),
		"heroBreakdown": hero_breakdown.duplicate(true),
	}
	save_to_disk()
	stats_changed.emit()


func add_currency(gold_delta: int, gems_delta: int = 0, xp_delta: int = 0) -> void:
	save_data["gold"] = maxi(0, int(save_data.get("gold", 7320)) + gold_delta)
	save_data["gems"] = maxi(0, int(save_data.get("gems", 455)) + gems_delta)
	save_data["xp"] = maxi(0, int(save_data.get("xp", 2040)) + xp_delta)
	save_to_disk()
	stats_changed.emit()


func spend_gold(cost: int) -> bool:
	var cur: int = int(save_data.get("gold", 7320))
	if cost < 0 or cur < cost:
		return false
	save_data["gold"] = cur - cost
	save_to_disk()
	stats_changed.emit()
	return true


func spend_gems(cost: int) -> bool:
	var cur: int = int(save_data.get("gems", 455))
	if cost < 0 or cur < cost:
		return false
	save_data["gems"] = cur - cost
	save_to_disk()
	stats_changed.emit()
	return true


func get_card_level(card_id: String) -> int:
	var lv_map: Dictionary = save_data.get("cardLevels", {}) as Dictionary
	return int(lv_map.get(card_id, 1))


func set_player_name(new_name: String) -> void:
	var clean: String = new_name.strip_edges().substr(0, 22)
	if clean == "":
		return
	save_data["playerName"] = clean
	save_to_disk()
	stats_changed.emit()


func add_replay_history(entry: Dictionary) -> void:
	var hist: Array = (save_data.get("matchHistory", []) as Array).duplicate(true)
	hist.push_front(entry.duplicate(true))
	while hist.size() > 8:
		hist.pop_back()
	save_data["matchHistory"] = hist
	save_to_disk()


func get_replay_history() -> Array:
	return save_data.get("matchHistory", []) as Array


func forge_card(card_id: String, gold_cost: int, xp_gain: int) -> bool:
	var cur_gold: int = int(save_data.get("gold", 7320))
	if cur_gold < gold_cost:
		return false
	save_data["gold"] = cur_gold - gold_cost
	save_data["xp"] = int(save_data.get("xp", 2040)) + xp_gain
	var lv_map: Dictionary = save_data.get("cardLevels", {}) as Dictionary
	lv_map[card_id] = mini(20, int(lv_map.get(card_id, 1)) + 1)
	save_data["cardLevels"] = lv_map
	save_to_disk()
	stats_changed.emit()
	return true

