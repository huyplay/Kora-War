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
		},
	}


func load_save(path: String = SAVE_PATH) -> void:
	var base: Dictionary = default_save()
	if FileAccess.file_exists(path):
		var raw: String = FileAccess.get_file_as_string(path)
		var parsed: Variant = JSON.parse_string(raw)
		if parsed is Dictionary:
			base = _migrate_save(parsed as Dictionary, base)
	save_data = base
	match_difficulty = str((save_data.get("settings", {}) as Dictionary).get("difficulty", "normal"))


func save_to_disk(path: String = SAVE_PATH) -> bool:
	var dir_path: String = path.get_base_dir()
	if dir_path.begins_with("user://"):
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_path))
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(save_data, "\t") + "\n")
	f.flush()
	return true


func _migrate_save(raw: Dictionary, defaults: Dictionary) -> Dictionary:
	var out: Dictionary = defaults.duplicate(true)
	out["playerName"] = str(raw.get("playerName", out["playerName"]))
	out["wins"] = int(raw.get("wins", 0))
	out["losses"] = int(raw.get("losses", 0))
	out["highestStar"] = int(raw.get("highestStar", 1))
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
	else:
		save_data["losses"] = int(save_data.get("losses", 0)) + 1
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

