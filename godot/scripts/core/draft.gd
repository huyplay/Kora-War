class_name DraftState
extends RefCounted
## Deterministic Ban/Pick draft state machine matching TypeScript src/core/draft.ts.

const FALLBACK_SPELLS: PackedStringArray = [
	"wind", "fire", "heal", "shield", "lightning", "ice", "weaken", "haste"
]

var phase: String = "ban"
var bans: Array[Array] = [[], []]
var ban_submitted: Array[bool] = [false, false]
var picks: Array[Array] = [[], []]
var turn: int = 0
var content: Dictionary
var gameplay: Dictionary
var arena: Dictionary
var _rng: Callable


func _init(p_content: Dictionary, p_rng: Callable) -> void:
	content = p_content
	_rng = p_rng
	gameplay = content.get("gameplay", {})
	arena = gameplay.get("arena", {})
	var draft_cfg: Dictionary = arena.get("draft", {})
	phase = "ban" if int(draft_cfg.get("bans", 2)) > 0 else "pick"


static func ai_draft_bans(p_content: Dictionary, count: int, p_rng: Callable) -> Array[String]:
	var heroes: Array = p_content.get("heroes", [])
	var scored: Array = []
	for h_var: Variant in heroes:
		var h: Dictionary = h_var as Dictionary
		var r: float = float(p_rng.call())
		scored.append({
			"id": str(h.get("id", "")),
			"score": float(h.get("cost", 0)) + r * 0.5,
		})
	var sorted: Array = StableSort.sort_cmp(scored, func(a: Dictionary, b: Dictionary) -> float:
		return float(b.get("score", 0.0)) - float(a.get("score", 0.0))
	)
	var out: Array[String] = []
	for i: int in range(mini(count, sorted.size())):
		out.append(str((sorted[i] as Dictionary).get("id", "")))
	return out


static func ai_draft_choice(draft: DraftState, side: int, p_content: Dictionary, p_rng: Callable) -> String:
	var unavailable: Dictionary = {}
	for arr: Array in [draft.bans[0], draft.bans[1], draft.picks[0], draft.picks[1]]:
		for id_var: Variant in arr:
			unavailable[str(id_var)] = true

	var heroes: Array = p_content.get("heroes", [])
	var hero_by_id: Dictionary = {}
	for h_var: Variant in heroes:
		var h: Dictionary = h_var as Dictionary
		hero_by_id[str(h.get("id", ""))] = h

	var owned: Array[Dictionary] = []
	var owned_roles: Dictionary = {}
	for pid_var: Variant in draft.picks[side]:
		var pid: String = str(pid_var)
		if hero_by_id.has(pid):
			var oh: Dictionary = hero_by_id[pid] as Dictionary
			owned.append(oh)
			owned_roles[str(oh.get("role", ""))] = true

	var candidates: Array[Dictionary] = []
	for h_var: Variant in heroes:
		var h: Dictionary = h_var as Dictionary
		if not unavailable.has(str(h.get("id", ""))):
			candidates.append(h)

	if candidates.is_empty():
		push_error("Không còn tướng khả dụng để chọn.")
		return ""

	var scored: Array = []
	for h: Dictionary in candidates:
		var h_origin: String = str(h.get("origin", ""))
		var h_role: String = str(h.get("role", ""))
		var same_origin: int = 0
		var same_role: int = 0
		for o: Dictionary in owned:
			if str(o.get("origin", "")) == h_origin:
				same_origin += 1
			if str(o.get("role", "")) == h_role:
				same_role += 1
		var new_role_bonus: int = 0 if owned_roles.has(h_role) else 1
		var r: float = float(p_rng.call())
		scored.append({
			"id": str(h.get("id", "")),
			"score": float(2 * same_origin + 2 * same_role + new_role_bonus) + r * 0.5,
		})
	var sorted: Array = StableSort.sort_cmp(scored, func(a: Dictionary, b: Dictionary) -> float:
		return float(b.get("score", 0.0)) - float(a.get("score", 0.0))
	)
	return str((sorted[0] as Dictionary).get("id", ""))


func current_side() -> int:
	if phase != "pick":
		return -1
	var draft_cfg: Dictionary = arena.get("draft", {})
	var order: Array = draft_cfg.get("order", [])
	if turn < 0 or turn >= order.size():
		return -1
	var s: int = int(order[turn])
	return s if (s == 0 or s == 1) else -1


func _hero_exists(hero_id: String) -> bool:
	var heroes: Array = content.get("heroes", [])
	for h_var: Variant in heroes:
		if str((h_var as Dictionary).get("id", "")) == hero_id:
			return true
	return false


func submit_bans(side: int, hero_ids: Array) -> String:
	if phase != "ban":
		return "Không phải pha cấm tướng."
	if side != 0 and side != 1:
		return "Phe không hợp lệ."
	if ban_submitted[side]:
		return "Bạn đã khóa lượt cấm."
	var draft_cfg: Dictionary = arena.get("draft", {})
	var max_bans: int = int(draft_cfg.get("bans", 2))
	if hero_ids.size() > max_bans:
		return "Chỉ được cấm tối đa %d tướng." % max_bans
	var seen: Dictionary = {}
	var clean: Array[String] = []
	for id_var: Variant in hero_ids:
		var hid: String = str(id_var)
		if seen.has(hid):
			return "Không được cấm trùng tướng trong cùng lượt."
		if not _hero_exists(hid):
			return "Tướng cấm không hợp lệ."
		seen[hid] = true
		clean.append(hid)
	bans[side] = clean
	ban_submitted[side] = true
	if ban_submitted[0] and ban_submitted[1]:
		phase = "pick"
		turn = 0
	return ""


func pick(side: int, hero_id: String) -> String:
	if phase != "pick":
		return "Không phải pha chọn tướng."
	if current_side() != side:
		return "Chưa tới lượt chọn của bạn."
	if not _hero_exists(hero_id):
		return "Tướng không tồn tại."
	if bans[0].has(hero_id) or bans[1].has(hero_id):
		return "Tướng này đã bị cấm."
	if picks[0].has(hero_id) or picks[1].has(hero_id):
		return "Tướng này đã được chọn."
	picks[side].append(hero_id)
	turn += 1
	var draft_cfg: Dictionary = arena.get("draft", {})
	var order: Array = draft_cfg.get("order", [])
	if turn >= order.size():
		phase = "done"
	return ""


func timeout() -> void:
	if phase == "ban":
		for side: int in [0, 1]:
			if not ban_submitted[side]:
				submit_bans(side, [])
		return
	if phase == "pick":
		var side: int = current_side()
		if side >= 0:
			var choice: String = ai_draft_choice(self, side, content, _rng)
			if choice != "":
				pick(side, choice)


func deck(side: int, preferred_spells: Array = []) -> Array[String]:
	if phase != "done":
		push_error("Draft chưa hoàn tất.")
		return []
	var draft_cfg: Dictionary = arena.get("draft", {})
	var copies_per_pick: int = int(draft_cfg.get("copiesPerPick", 2))
	var hero_cards: Array[String] = []
	for pid_var: Variant in picks[side]:
		var pid: String = str(pid_var)
		for _c: int in range(copies_per_pick):
			hero_cards.append(pid)
	var deck_cfg: Dictionary = gameplay.get("deck", {})
	var deck_size: int = int(deck_cfg.get("size", 14))
	var needed_spells: int = deck_size - hero_cards.size()
	var spells_cfg: Dictionary = gameplay.get("spells", {})
	var chosen_spells: Array[String] = []
	var candidates: Array[String] = []
	for sp_var: Variant in preferred_spells:
		candidates.append(str(sp_var))
	for sp_fb: String in FALLBACK_SPELLS:
		candidates.append(sp_fb)
	for cid: String in candidates:
		if chosen_spells.size() >= needed_spells:
			break
		if DrawDeck.is_spell_id(cid) and not chosen_spells.has(cid):
			var sc: Dictionary = spells_cfg.get(cid, {})
			if bool(sc.get("enabled", false)):
				chosen_spells.append(cid)
	var cards: Array[String] = []
	cards.append_array(hero_cards)
	cards.append_array(chosen_spells)
	return cards


func view(side: int) -> Dictionary:
	return {
		"phase": phase,
		"turn": turn,
		"currentSide": current_side(),
		"bans": [
			bans[0].duplicate() if side == 0 else [],
			bans[1].duplicate() if side == 1 else [],
		] if phase == "ban" else [bans[0].duplicate(), bans[1].duplicate()],
		"banSubmitted": ban_submitted.duplicate(),
		"picks": [picks[0].duplicate(), picks[1].duplicate()],
		"order": (arena.get("draft", {}) as Dictionary).get("order", []).duplicate(),
	}

