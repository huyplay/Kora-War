class_name DrawDeck
extends RefCounted
## Physical cards: hand + draw pile + discard conserves the configured starting deck.

const SPELL_IDS: PackedStringArray = [
	"wind", "fire", "lightning", "ice", "heal", "shield", "weaken", "haste"
]

var hand: Array[Dictionary] = []
var pile: Array[String] = []
var discard: Array[String] = []
var next_uid: int = 1
var cycle: int = 1
var confirmed: bool = false

var _random: Callable
var _config: Dictionary
var _arena_mode: bool = false


static func is_spell_id(card_id: String) -> bool:
	return SPELL_IDS.has(card_id)


static func deck_error(cards: Variant, config: Dictionary, heroes_map: Dictionary, arena_mode: bool = false) -> String:
	if typeof(cards) != TYPE_ARRAY:
		var deck_cfg_invalid: Dictionary = config.get("deck", {})
		return "Deck cần đúng %d thẻ." % int(deck_cfg_invalid.get("size", 14))
	var arr: Array = cards as Array
	var d: Dictionary = config.get("deck", {})
	var req_size: int = int(d.get("size", 14))
	if arr.size() != req_size:
		return "Deck cần đúng %d thẻ." % req_size
	var spells_cfg: Dictionary = config.get("spells", {})
	var counts: Dictionary = {}
	var arena_cfg: Dictionary = config.get("arena", {})
	var hero_count: int = 0
	var spell_count: int = 0
	for item: Variant in arr:
		if typeof(item) != TYPE_STRING:
			return "Deck chứa thẻ không hợp lệ."
		var id: String = str(item)
		var is_sp: bool = is_spell_id(id)
		if not heroes_map.has(id) and not is_sp:
			return "Deck chứa thẻ không hợp lệ."
		if is_sp:
			var sc: Dictionary = spells_cfg.get(id, {})
			if not bool(sc.get("enabled", false)):
				return "Phép %s đã bị tắt." % str(sc.get("name", id))
			spell_count += 1
		else:
			hero_count += 1
		var c: int = int(counts.get(id, 0)) + 1
		counts[id] = c
		var limit: int = int(d.get("maxCopies", 1))
		if arena_mode and not arena_cfg.is_empty():
			limit = int(arena_cfg.get("spellCopies", 1)) if is_sp else int(arena_cfg.get("heroCopies", 3))
		if c > limit:
			if arena_mode and not arena_cfg.is_empty():
				return "Mỗi %s chỉ được có %d bản trong deck." % ["phép" if is_sp else "tướng", limit]
			return "Mỗi thẻ chỉ được có %d bản trong deck." % limit
	if hero_count < int(d.get("minHeroes", 4)) or spell_count < int(d.get("minSpells", 1)):
		return "Deck cần ít nhất %d tướng và %d phép." % [int(d.get("minHeroes", 4)), int(d.get("minSpells", 1))]
	return ""


func _init(cards: Array, random_fn: Callable, config: Dictionary, heroes_map: Dictionary = {}, arena_mode: bool = false) -> void:
	_random = random_fn
	_config = config
	_arena_mode = arena_mode
	if not heroes_map.is_empty():
		var err: String = deck_error(cards, config, heroes_map, arena_mode)
		if err != "":
			push_error(err)
	for c: Variant in cards:
		pile.append(str(c))
	var deck_cfg: Dictionary = _config.get("deck", {})
	if bool(deck_cfg.get("shuffle", true)):
		_shuffle(pile)
	var hand_size: int = int(deck_cfg.get("handSize", 6))
	var opening: Array[String] = []
	for _i: int in range(mini(hand_size, pile.size())):
		opening.append(str(pile.pop_front()))
	var min_heroes: int = int(deck_cfg.get("minHeroes", 4))
	var min_spells: int = int(deck_cfg.get("minSpells", 1))
	while _count_heroes(opening) < min_heroes:
		_swap_opening(opening, false)
	while _count_spells(opening) < min_spells:
		_swap_opening(opening, true)
	for card_id: String in opening:
		hand.append(_make_card(card_id))


func _count_heroes(arr: Array[String]) -> int:
	var n: int = 0
	for id: String in arr:
		if not is_spell_id(id):
			n += 1
	return n


func _count_spells(arr: Array[String]) -> int:
	var n: int = 0
	for id: String in arr:
		if is_spell_id(id):
			n += 1
	return n


func _swap_opening(opening: Array[String], want_spell: bool) -> void:
	var from_idx: int = -1
	for i: int in range(pile.size()):
		if is_spell_id(pile[i]) == want_spell:
			from_idx = i
			break
	if from_idx < 0:
		return
	var to_idx: int = -1
	for j: int in range(opening.size() - 1, -1, -1):
		if is_spell_id(opening[j]) != want_spell:
			to_idx = j
			break
	if to_idx < 0:
		return
	var tmp: String = opening[to_idx]
	opening[to_idx] = pile[from_idx]
	pile[from_idx] = tmp


func _shuffle(cards: Array[String]) -> void:
	for i: int in range(cards.size() - 1, 0, -1):
		var r: float = float(_random.call())
		var j: int = int(floor(r * float(i + 1)))
		if j < 0:
			j = 0
		elif j > i:
			j = i
		var tmp: String = cards[i]
		cards[i] = cards[j]
		cards[j] = tmp


func _make_card(card_id: String) -> Dictionary:
	var uid: int = next_uid
	next_uid += 1
	return { "id": card_id, "uid": uid }


func held(card_id: String, uid: int = -1) -> Variant:
	for card: Dictionary in hand:
		if str(card.get("id", "")) == card_id and (uid < 0 or int(card.get("uid", -1)) == uid):
			return card
	return null


func use(card_id: String, uid: int = -1) -> bool:
	var index: int = -1
	for i: int in range(hand.size()):
		var card: Dictionary = hand[i]
		if str(card.get("id", "")) == card_id and (uid < 0 or int(card.get("uid", -1)) == uid):
			index = i
			break
	if index < 0:
		return false
	discard.append(str(hand[index].get("id", "")))
	var deck_cfg: Dictionary = _config.get("deck", {})
	if pile.is_empty() and bool(deck_cfg.get("recycle", true)):
		pile.append_array(discard)
		discard.clear()
		_shuffle(pile)
		cycle += 1
	if not pile.is_empty():
		var next_id: String = str(pile.pop_front())
		hand[index] = _make_card(next_id)
	else:
		hand.remove_at(index)
	return true


func mulligan(uids: Array) -> String:
	if confirmed:
		return "Đã chốt bài đầu trận."
	var deck_cfg: Dictionary = _config.get("deck", {})
	var max_mul: int = int(deck_cfg.get("mulligan", 2))
	if uids.size() > max_mul:
		return "Chỉ được đổi tối đa %d thẻ đang cầm." % max_mul
	var seen: Dictionary = {}
	for u: Variant in uids:
		if typeof(u) != TYPE_INT and typeof(u) != TYPE_FLOAT:
			return "Chỉ được đổi tối đa %d thẻ đang cầm." % max_mul
		var uid_int: int = int(u)
		if float(uid_int) != float(u) or seen.has(uid_int) or held_uid_index(uid_int) < 0:
			return "Chỉ được đổi tối đa %d thẻ đang cầm." % max_mul
		seen[uid_int] = true

	var indexes: Array[int] = []
	var kept: Array[String] = []
	for i: int in range(hand.size()):
		var uid_val: int = int(hand[i].get("uid", -1))
		if seen.has(uid_val):
			indexes.append(i)
		else:
			kept.append(str(hand[i].get("id", "")))

	var pile_copy: Array[String] = pile.duplicate()
	var replacements: Array[String] = []
	var min_heroes: int = int(deck_cfg.get("minHeroes", 4))
	var min_spells: int = int(deck_cfg.get("minSpells", 1))
	for i: int in range(indexes.size()):
		var slots: int = indexes.size() - i
		var heroes_needed: int = maxi(0, min_heroes - _count_heroes(kept))
		var spells_needed: int = maxi(0, min_spells - _count_spells(kept))
		var pick_idx: int = -1
		for p_i: int in range(pile_copy.size()):
			var cid: String = pile_copy[p_i]
			var ok: bool = true
			if heroes_needed >= slots:
				ok = not is_spell_id(cid)
			elif spells_needed >= slots:
				ok = is_spell_id(cid)
			if ok:
				pick_idx = p_i
				break
		if pick_idx < 0:
			return "Không thể đổi các thẻ này mà giữ đủ tướng và phép."
		var picked_id: String = pile_copy[pick_idx]
		pile_copy.remove_at(pick_idx)
		replacements.append(picked_id)
		kept.append(picked_id)

	var returned: Array[String] = []
	for idx: int in indexes:
		returned.append(str(hand[idx].get("id", "")))
	for i: int in range(indexes.size()):
		hand[indexes[i]] = _make_card(replacements[i])
	pile.clear()
	pile.append_array(pile_copy)
	pile.append_array(returned)
	confirmed = true
	return ""


func held_uid_index(uid_val: int) -> int:
	for i: int in range(hand.size()):
		if int(hand[i].get("uid", -1)) == uid_val:
			return i
	return -1


func info() -> Dictionary:
	return {
		"remaining": pile.size(),
		"discarded": discard.size(),
		"cycle": cycle,
	}

