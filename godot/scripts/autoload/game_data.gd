extends Node
## Autoload singleton loading res://data/content.json and optional model_bindings.json.

const CONTENT_PATH := "res://data/content.json"
const BINDINGS_PATH := "res://data/model_bindings.json"

var content: Dictionary = {}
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
	if FileAccess.file_exists(CONTENT_PATH):
		var raw: String = FileAccess.get_file_as_string(CONTENT_PATH)
		var parsed: Variant = JSON.parse_string(raw)
		if parsed is Dictionary:
			content = parsed as Dictionary
			loaded = true
	else:
		push_error("GameData: missing %s" % CONTENT_PATH)

	heroes_list.clear()
	heroes_by_id.clear()
	for h_var: Variant in (content.get("heroes", []) as Array):
		var h: Dictionary = h_var as Dictionary
		heroes_list.append(h)
		heroes_by_id[str(h.get("id", ""))] = h

	abilities_by_id = (content.get("abilities", {}) as Dictionary).duplicate(true)
	var traits_cfg: Dictionary = content.get("traits", {}) as Dictionary
	traits_origins = (traits_cfg.get("origins", {}) as Dictionary).duplicate(true)
	traits_roles = (traits_cfg.get("roles", {}) as Dictionary).duplicate(true)

	var decks_cfg: Dictionary = content.get("decks", {}) as Dictionary
	default_arena_deck = _to_str_array(decks_cfg.get("defaultArena", []))
	enemy_arena_deck = _to_str_array(decks_cfg.get("enemyArena", []))
	default_card_deck = _to_str_array(decks_cfg.get("defaultCard", []))
	enemy_card_deck = _to_str_array(decks_cfg.get("enemyCard", []))

	if FileAccess.file_exists(BINDINGS_PATH):
		var b_raw: String = FileAccess.get_file_as_string(BINDINGS_PATH)
		var b_parsed: Variant = JSON.parse_string(b_raw)
		if b_parsed is Dictionary:
			model_bindings = b_parsed as Dictionary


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

