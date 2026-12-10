class_name BattleState
extends RefCounted
## Pure simulation state container (no Node/SceneTree dependencies).

const HERO_COST_PLACEHOLDER: int = 0

var phase: String = "ready"
var time: float = 0.0
var tick: int = 0
var seed_val: int = 20261013
var rng: Prng
var next_id: int = 1
var event_id: int = 1
var units: Array[Dictionary] = []
var towers: Array[Dictionary] = []
var events: Array[Dictionary] = []
var mana: Array[float] = [4.0, 4.0]
var cores: Array[float] = [1500.0, 1500.0]
var max_core: float = 1500.0
var resonance: Array[float] = [0.0, 0.0]
var decks: Array[Array] = [[], []]
var synergies: Array[Dictionary] = [{}, {}]
var cooldowns: Array[Dictionary] = [{}, {}]
var stats: Array[Dictionary] = []
var winner: Variant = null
var difficulty: String = "normal"
var ai_enabled: bool = true
var ai_at: float = 2.5
var max_units: int = 100
var debug_used: bool = false

var content: Dictionary = {}
var rules: Dictionary = {}
var heroes: Dictionary = {}
var abilities: Dictionary = {}
var levels: Dictionary = {}
var tactical: bool = true
var cycling: bool = true
var gameplay: Dictionary = {}
var arena: Dictionary = {}
var has_arena: bool = false
var step_dt: float = 0.05
var lanes: Array[float] = [-4.8, 0.0, 4.8]

var draw_decks: Array[DrawDeck] = []
var hands: Array[Array] = [[], []]
var card_draw_info: Array[Dictionary] = []
var mulligan_done: Array[bool] = [false, false]
var spell_decks: Array[Array] = [[], []]
var spell_zones: Array[Dictionary] = []


static func fresh_stats() -> Dictionary:
	return {
		"deployed": 0,
		"kills": 0,
		"damage": 0.0,
		"healed": 0.0,
		"skills": 0,
		"towers": 0,
		"spent": 0,
	}


func random() -> float:
	return rng.next_float()


func emit(ev: Dictionary) -> void:
	var out: Dictionary = ev.duplicate()
	out["id"] = event_id
	event_id += 1
	out["time"] = time
	events.append(out)
	var limit: int = int(rules.get("eventLimit", 200))
	if events.size() > limit:
		events = events.slice(events.size() - limit, events.size())


func refresh_draw_info() -> void:
	card_draw_info.clear()
	for dd: DrawDeck in draw_decks:
		card_draw_info.append(dd.info())


func held(side: int, card_id: String, uid: int = -1) -> bool:
	if not cycling:
		return true
	if side < 0 or side >= hands.size():
		return false
	for card_var: Variant in hands[side]:
		var card: Dictionary = card_var as Dictionary
		if str(card.get("id", "")) == card_id and (uid < 0 or int(card.get("uid", -1)) == uid):
			return true
	return false


func consume_card(side: int, card_id: String, uid: int = -1) -> void:
	if cycling and side >= 0 and side < draw_decks.size():
		draw_decks[side].use(card_id, uid)
		refresh_draw_info()


func has_trait(side: int, trait_id: String) -> bool:
	var counts: Dictionary = synergies[side]
	var c: int = int(counts.get(trait_id, 0))
	if has_arena:
		var tiers_map: Dictionary = arena.get("tiers", {})
		var tiers: Array = tiers_map.get(trait_id, [])
		if tiers.is_empty():
			return false
		var first_tier: Dictionary = tiers[0] as Dictionary
		return c >= int(first_tier.get("required", 999))
	var syn_map: Dictionary = gameplay.get("synergies", {})
	if not syn_map.has(trait_id):
		return false
	var rule: Dictionary = syn_map[trait_id] as Dictionary
	return c >= int(rule.get("required", 999))


func active_buffs(side: int, hero_id: String = "") -> Array[Dictionary]:
	var hero: Dictionary = heroes.get(hero_id, {}) as Dictionary if hero_id != "" else {}
	var has_hero: bool = not hero.is_empty()
	var hero_origin: String = str(hero.get("origin", ""))
	var hero_role: String = str(hero.get("role", ""))
	var syn_map: Dictionary = gameplay.get("synergies", {})
	var out: Array[Dictionary] = []

	if has_arena:
		var counts: Dictionary = synergies[side]
		var tiers_map: Dictionary = arena.get("tiers", {})
		for trait_key: Variant in tiers_map.keys():
			var tid: String = str(trait_key)
			var rule: Dictionary = syn_map.get(tid, {}) as Dictionary
			var scope: String = str(rule.get("scope", "members"))
			if scope != "team" and not (has_hero and (hero_origin == tid or hero_role == tid)):
				continue
			var count: int = int(counts.get(tid, 0))
			var matched_effects: Array = []
			var tiers: Array = tiers_map[trait_key] as Array
			for t_var: Variant in tiers:
				var tier: Dictionary = t_var as Dictionary
				if count >= int(tier.get("required", 999)):
					matched_effects = tier.get("effects", []) as Array
			for eff_var: Variant in matched_effects:
				out.append(eff_var as Dictionary)
		return out

	for trait_key: Variant in syn_map.keys():
		var tid: String = str(trait_key)
		var rule: Dictionary = syn_map[trait_key] as Dictionary
		var scope: String = str(rule.get("scope", "members"))
		if has_trait(side, tid) and (scope == "team" or (has_hero and (hero_origin == tid or hero_role == tid))):
			for eff_var: Variant in (rule.get("effects", []) as Array):
				out.append(eff_var as Dictionary)
	return out


func buff(side: int, hero_id: String, kind: String, initial: float) -> float:
	var val: float = initial
	var is_additive: bool = (kind == "shield" or kind == "regeneration")
	for eff: Dictionary in active_buffs(side, hero_id):
		if str(eff.get("kind", "")) == kind:
			var amount: float = float(eff.get("amount", 0.0))
			if is_additive:
				val += amount
			else:
				val *= amount
	return val

