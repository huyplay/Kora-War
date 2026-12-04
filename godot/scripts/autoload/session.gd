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
var sandbox_mode: bool = false
var campaign_stage: int = -1


func _ready() -> void:
	load_save()


func default_save() -> Dictionary:
	var fallback_deck: Array = GameData.default_arena_deck.duplicate()
	var presets: Array[Dictionary] = get_meta_presets()
	var slot_1: Array = (presets[1]["cards"] as Array).duplicate() if presets.size() > 1 else fallback_deck.duplicate()
	var slot_2: Array = (presets[2]["cards"] as Array).duplicate() if presets.size() > 2 else fallback_deck.duplicate()
	return {
		"version": SAVE_VERSION,
		"playerName": "Chiến Tướng",
		"deck": fallback_deck.duplicate(),
		"deckSlots": [fallback_deck.duplicate(), slot_1, slot_2],
		"activeDeckSlot": 0,
		"rankPoints": 1212,
		"chestUnlockRemainingSec": [6852, 10800, 14400],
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
		"questStats": {
			"matchesPlayed": 1,
			"wins": 1,
			"towersDestroyed": 2,
			"merges2Star": 1,
			"merges3Star": 0,
			"cardsForged": 1,
			"chestsOpened": 1,
			"sandboxTested": 0,
		},
		"claimedQuests": {},
		"campaign": {
			"unlocked": 1,
			"stars": [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
			"cleared": [false, false, false, false, false, false, false, false, false, false],
		},
		"settings": {
			"masterVolume": 0.9,
			"sfxVolume": 0.9,
			"bgmVolume": 0.7,
			"voiceVolume": 0.85,
			"voiceAnnouncer": true,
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
	out["wins"] = maxi(0, int(raw.get("wins", 0)))
	out["losses"] = maxi(0, int(raw.get("losses", 0)))
	if raw.has("rankPoints"):
		out["rankPoints"] = maxi(0, int(raw.get("rankPoints", 1212)))
	else:
		out["rankPoints"] = maxi(0, 1212 + int(out["wins"]) * 28 - int(out["losses"]) * 16)
	if raw.get("chestUnlockRemainingSec", null) is Array:
		var raw_ch: Array = raw["chestUnlockRemainingSec"] as Array
		var def_ch: Array = out["chestUnlockRemainingSec"] as Array
		for ci: int in range(mini(3, raw_ch.size())):
			def_ch[ci] = maxi(0, int(raw_ch[ci]))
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
	if raw.get("questStats", null) is Dictionary:
		var q_def: Dictionary = out["questStats"] as Dictionary
		var q_raw: Dictionary = raw["questStats"] as Dictionary
		for qk: Variant in q_def.keys():
			if q_raw.has(qk):
				q_def[qk] = maxi(0, int(q_raw[qk]))
	if raw.get("claimedQuests", null) is Dictionary:
		var cl_clean: Dictionary = {}
		var cl_raw: Dictionary = raw["claimedQuests"] as Dictionary
		for ck_q: Variant in cl_raw.keys():
			if bool(cl_raw[ck_q]):
				cl_clean[str(ck_q)] = true
		out["claimedQuests"] = cl_clean
	var gp: Dictionary = GameData.content.get("gameplay", {}) as Dictionary
	var fallback: Array = GameData.default_arena_deck.duplicate()
	var slots_out: Array = (out.get("deckSlots", []) as Array).duplicate(true)
	while slots_out.size() < 3:
		slots_out.append(fallback.duplicate())
	var raw_slots: Variant = raw.get("deckSlots", null)
	if raw_slots is Array:
		var r_arr: Array = raw_slots as Array
		for si: int in range(3):
			var cand: Variant = r_arr[si] if si < r_arr.size() else null
			if cand is Array and not (cand as Array).is_empty() and (gp.is_empty() or DrawDeck.deck_error(cand, gp, GameData.heroes_by_id, true) == ""):
				slots_out[si] = (cand as Array).duplicate()
			else:
				slots_out[si] = fallback.duplicate()
	else:
		var raw_deck: Variant = raw.get("deck", [])
		if raw_deck is Array and not (raw_deck as Array).is_empty() and (gp.is_empty() or DrawDeck.deck_error(raw_deck, gp, GameData.heroes_by_id, true) == ""):
			slots_out[0] = (raw_deck as Array).duplicate()
		else:
			slots_out[0] = fallback.duplicate()
	for si2: int in range(3):
		var s_cand: Variant = slots_out[si2]
		if not (s_cand is Array) or (s_cand as Array).is_empty() or (not gp.is_empty() and DrawDeck.deck_error(s_cand, gp, GameData.heroes_by_id, true) != ""):
			slots_out[si2] = fallback.duplicate()
	out["deckSlots"] = slots_out
	var active_slot: int = clampi(int(raw.get("activeDeckSlot", 0)), 0, 2)
	out["activeDeckSlot"] = active_slot
	out["deck"] = (slots_out[active_slot] as Array).duplicate()
	var c_out: Dictionary = out["campaign"] as Dictionary
	var c_stars: Array = c_out["stars"] as Array
	var c_cleared: Array = c_out["cleared"] as Array
	if raw.get("campaign", null) is Dictionary:
		var c_raw: Dictionary = raw["campaign"] as Dictionary
		c_out["unlocked"] = clampi(int(c_raw.get("unlocked", 1)), 1, 10)
		var raw_stars: Variant = c_raw.get("stars", null)
		if raw_stars is Array:
			var rs_arr: Array = raw_stars as Array
			for si_c: int in range(mini(10, rs_arr.size())):
				c_stars[si_c] = clampi(int(rs_arr[si_c]), 0, 3)
		var raw_clr: Variant = c_raw.get("cleared", null)
		if raw_clr is Array:
			var rc_arr: Array = raw_clr as Array
			for ci_c: int in range(mini(10, rc_arr.size())):
				c_cleared[ci_c] = bool(rc_arr[ci_c])
	var raw_settings: Dictionary = raw.get("settings", {}) as Dictionary
	var out_settings: Dictionary = out["settings"] as Dictionary
	for key: Variant in out_settings.keys():
		if raw_settings.has(key):
			out_settings[key] = raw_settings[key]
	out_settings["voiceAnnouncer"] = bool(out_settings.get("voiceAnnouncer", true))
	out["version"] = SAVE_VERSION
	return out


func get_active_deck_slot() -> int:
	return clampi(int(save_data.get("activeDeckSlot", 0)), 0, 2)


func _ensure_deck_slots() -> Array:
	var fallback: Array = GameData.default_arena_deck.duplicate()
	var slots_var: Variant = save_data.get("deckSlots", null)
	if not (slots_var is Array):
		var cur_deck: Array = (save_data.get("deck", []) as Array).duplicate()
		if cur_deck.is_empty():
			cur_deck = fallback.duplicate()
		var presets: Array[Dictionary] = get_meta_presets()
		var s1: Array = (presets[1]["cards"] as Array).duplicate() if presets.size() > 1 else fallback.duplicate()
		var s2: Array = (presets[2]["cards"] as Array).duplicate() if presets.size() > 2 else fallback.duplicate()
		save_data["deckSlots"] = [cur_deck, s1, s2]
	var slots: Array = save_data["deckSlots"] as Array
	while slots.size() < 3:
		slots.append(fallback.duplicate())
	return slots


func get_deck_slot(slot_idx: int) -> Array[String]:
	var idx: int = clampi(slot_idx, 0, 2)
	var slots: Array = _ensure_deck_slots()
	var out: Array[String] = []
	for item: Variant in (slots[idx] as Array):
		out.append(str(item))
	if out.is_empty():
		out = GameData.default_arena_deck.duplicate()
	return out


func get_deck() -> Array[String]:
	return get_deck_slot(get_active_deck_slot())


func set_deck(cards: Array) -> void:
	var idx: int = get_active_deck_slot()
	var slots: Array = _ensure_deck_slots()
	slots[idx] = cards.duplicate()
	save_data["deckSlots"] = slots
	save_data["deck"] = cards.duplicate()
	save_to_disk()
	deck_changed.emit()


func switch_deck_slot(slot_idx: int) -> void:
	var idx: int = clampi(slot_idx, 0, 2)
	var slots: Array = _ensure_deck_slots()
	save_data["activeDeckSlot"] = idx
	save_data["deck"] = (slots[idx] as Array).duplicate()
	save_to_disk()
	deck_changed.emit()


func get_meta_presets() -> Array[Dictionary]:
	return [
		{
			"id": "dawn_vanguard",
			"name": "Bình Minh Tiên Phong",
			"tag": "Bình Minh 4 · Tiên Phong 2",
			"color": "#F59E0B",
			"cards": [
				"solan", "solan", "solan",
				"seren", "seren",
				"ezran", "ezran",
				"aurelia", "aurelia",
				"kira",
				"wind", "fire", "heal", "shield",
			],
		},
		{
			"id": "storm_ranger",
			"name": "Lôi Đình Du Hiệp",
			"tag": "Lôi Đình 4 · Du Hiệp 2",
			"color": "#38BDF8",
			"cards": [
				"raiko", "raiko", "raiko",
				"orin", "orin",
				"zephyr", "zephyr",
				"lumi",
				"lyra", "lyra",
				"lightning", "haste", "wind", "shield",
			],
		},
		{
			"id": "void_mage",
			"name": "Hư Không Thuật Sư",
			"tag": "Hư Không 4 · Thuật Sư 2",
			"color": "#C084FC",
			"cards": [
				"vesper", "vesper",
				"nyx", "nyx", "nyx",
				"zhar", "zhar",
				"vael", "vael",
				"isolde",
				"weaken", "ice", "fire", "wind",
			],
		},
	]


func get_chest_remaining(slot_idx: int) -> int:
	if not (save_data.get("chestUnlockRemainingSec", null) is Array):
		save_data["chestUnlockRemainingSec"] = [6852, 10800, 14400]
	var arr: Array = save_data["chestUnlockRemainingSec"] as Array
	while arr.size() < 3:
		arr.append(10800)
	return maxi(0, int(arr[clampi(slot_idx, 0, 2)]))


func set_chest_remaining(slot_idx: int, seconds: int, persist: bool = false) -> void:
	if not (save_data.get("chestUnlockRemainingSec", null) is Array):
		save_data["chestUnlockRemainingSec"] = [6852, 10800, 14400]
	var arr: Array = save_data["chestUnlockRemainingSec"] as Array
	while arr.size() < 3:
		arr.append(10800)
	arr[clampi(slot_idx, 0, 2)] = maxi(0, seconds)
	if persist:
		save_to_disk()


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
		save_data["rankPoints"] = maxi(0, int(save_data.get("rankPoints", 1212)) + 28)
		save_data["gold"] = int(save_data.get("gold", 7320)) + 150
		save_data["gems"] = int(save_data.get("gems", 455)) + 15
		save_data["xp"] = int(save_data.get("xp", 2040)) + 120
	else:
		save_data["losses"] = int(save_data.get("losses", 0)) + 1
		save_data["rankPoints"] = maxi(0, int(save_data.get("rankPoints", 1212)) - 16)
		save_data["gold"] = int(save_data.get("gold", 7320)) + 45
		save_data["xp"] = int(save_data.get("xp", 2040)) + 40
	save_data["highestStar"] = maxi(int(save_data.get("highestStar", 1)), highest_star)
	var q_st: Dictionary = _ensure_quest_stats()
	q_st["matchesPlayed"] = int(q_st.get("matchesPlayed", 0)) + 1
	if winner_side == 0:
		q_st["wins"] = int(q_st.get("wins", 0)) + 1
	if stats_arr.size() > 0 and stats_arr[0] is Dictionary:
		q_st["towersDestroyed"] = int(q_st.get("towersDestroyed", 0)) + maxi(0, int((stats_arr[0] as Dictionary).get("towers", 0)))
	if highest_star >= 2:
		q_st["merges2Star"] = int(q_st.get("merges2Star", 0)) + 1
	if highest_star >= 3:
		q_st["merges3Star"] = int(q_st.get("merges3Star", 0)) + 1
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
	var q_st_f: Dictionary = _ensure_quest_stats()
	q_st_f["cardsForged"] = int(q_st_f.get("cardsForged", 0)) + 1
	save_to_disk()
	stats_changed.emit()
	return true


func _ensure_quest_stats() -> Dictionary:
	if not (save_data.get("questStats", null) is Dictionary):
		save_data["questStats"] = {
			"matchesPlayed": 0,
			"wins": 0,
			"towersDestroyed": 0,
			"merges2Star": 0,
			"merges3Star": 0,
			"cardsForged": 0,
			"chestsOpened": 0,
			"sandboxTested": 0,
		}
	return save_data["questStats"] as Dictionary


func bump_quest_stat(stat_key: String, delta: int = 1) -> void:
	if delta <= 0:
		return
	var q_st: Dictionary = _ensure_quest_stats()
	q_st[stat_key] = maxi(0, int(q_st.get(stat_key, 0)) + delta)
	save_to_disk()
	stats_changed.emit()


func get_quests_catalog() -> Array[Dictionary]:
	var q_st: Dictionary = _ensure_quest_stats()
	var claimed: Dictionary = save_data.get("claimedQuests", {}) as Dictionary
	var defs: Array[Dictionary] = [
		# 5 Daily Quests ("daily")
		{
			"id": "dq_play_1",
			"category": "daily",
			"title": "Ra Quân Đầu Ngày",
			"desc": "Hoàn thành 1 trận chiến tại Đấu Trường Elyndra",
			"iconGroup": "stat",
			"iconKey": "sword",
			"stat": "matchesPlayed",
			"target": 1,
			"gold": 250,
			"gems": 10,
			"xp": 60,
		},
		{
			"id": "dq_chest_1",
			"category": "daily",
			"title": "Thợ Săn Kho Báu",
			"desc": "Mở 1 Rương Báu Vật tại Sảnh Chính",
			"iconGroup": "stat",
			"iconKey": "star",
			"stat": "chestsOpened",
			"target": 1,
			"gold": 200,
			"gems": 15,
			"xp": 50,
		},
		{
			"id": "dq_towers_3",
			"category": "daily",
			"title": "Công Thành Đại Pháo",
			"desc": "Bắn sập 3 Trụ phòng thủ của đối phương",
			"iconGroup": "role",
			"iconKey": "ranger",
			"stat": "towersDestroyed",
			"target": 3,
			"gold": 350,
			"gems": 15,
			"xp": 80,
		},
		{
			"id": "dq_forge_2",
			"category": "daily",
			"title": "Bậc Thầy Lò Rèn",
			"desc": "Rèn thăng cấp hoặc chiêu mộ 2 thẻ tướng",
			"iconGroup": "role",
			"iconKey": "guardian",
			"stat": "cardsForged",
			"target": 2,
			"gold": 400,
			"gems": 20,
			"xp": 100,
		},
		{
			"id": "dq_sandbox_1",
			"category": "daily",
			"title": "Thử Nghiệm Tuyệt Kỹ 3★",
			"desc": "Triển khai tướng trong Chế độ Tập Luyện Sandbox 3D",
			"iconGroup": "origin",
			"iconKey": "storm",
			"stat": "sandboxTested",
			"target": 1,
			"gold": 300,
			"gems": 20,
			"xp": 75,
		},
		# 5 Battlefield Achievements ("achieve")
		{
			"id": "ac_wins_3",
			"category": "achieve",
			"title": "Chiến Tướng Bất Bại I",
			"desc": "Giành 3 chiến thắng tại Đấu Trường",
			"iconGroup": "origin",
			"iconKey": "dawn",
			"stat": "wins",
			"target": 3,
			"gold": 600,
			"gems": 35,
			"xp": 180,
		},
		{
			"id": "ac_merge2_3",
			"category": "achieve",
			"title": "Cộng Hưởng Tinh Anh",
			"desc": "Đạt Hợp Nhất 2★ trong 3 trận đấu",
			"iconGroup": "stat",
			"iconKey": "star",
			"stat": "merges2Star",
			"target": 3,
			"gold": 550,
			"gems": 30,
			"xp": 150,
		},
		{
			"id": "ac_merge3_1",
			"category": "achieve",
			"title": "Thánh Hoá Hoàng Kim 3★",
			"desc": "Hợp nhất thành công tướng 3★ tối thượng",
			"iconGroup": "role",
			"iconKey": "vanguard",
			"stat": "merges3Star",
			"target": 1,
			"gold": 1000,
			"gems": 60,
			"xp": 300,
		},
		{
			"id": "ac_towers_10",
			"category": "achieve",
			"title": "Kẻ Huỷ Diệt Thành Trì",
			"desc": "Phá huỷ tổng cộng 10 Trụ bảo vệ địch",
			"iconGroup": "origin",
			"iconKey": "void",
			"stat": "towersDestroyed",
			"target": 10,
			"gold": 850,
			"gems": 50,
			"xp": 240,
		},
		{
			"id": "ac_forge_5",
			"category": "achieve",
			"title": "Thần Thợ Rèn Elyndra",
			"desc": "Rèn nâng cấp tổng cộng 5 cấp thẻ tướng",
			"iconGroup": "role",
			"iconKey": "support",
			"stat": "cardsForged",
			"target": 5,
			"gold": 900,
			"gems": 55,
			"xp": 250,
		},
	]
	var out: Array[Dictionary] = []
	for d: Dictionary in defs:
		var q: Dictionary = d.duplicate()
		var qid: String = str(q["id"])
		var cur_v: int = int(q_st.get(str(q["stat"]), 0))
		var tgt_v: int = maxi(1, int(q["target"]))
		var is_cl: bool = bool(claimed.get(qid, false))
		q["current"] = cur_v
		q["claimed"] = is_cl
		q["claimable"] = (cur_v >= tgt_v and not is_cl)
		out.append(q)
	return out


func claim_quest(qid: String) -> Dictionary:
	var catalog: Array[Dictionary] = get_quests_catalog()
	for q: Dictionary in catalog:
		if str(q["id"]) == qid:
			if not bool(q["claimable"]):
				return {}
			if not (save_data.get("claimedQuests", null) is Dictionary):
				save_data["claimedQuests"] = {}
			(save_data["claimedQuests"] as Dictionary)[qid] = true
			var g: int = int(q.get("gold", 0))
			var gm: int = int(q.get("gems", 0))
			var xp_v: int = int(q.get("xp", 0))
			add_currency(g, gm, xp_v)
			return { "gold": g, "gems": gm, "xp": xp_v, "title": str(q.get("title", "")) }
	return {}


func claimable_quest_count() -> int:
	var cnt: int = 0
	for q: Dictionary in get_quests_catalog():
		if bool(q["claimable"]):
			cnt += 1
	return cnt


func get_campaign_stages() -> Array[Dictionary]:
	return [
		{
			"id": "c1",
			"index": 0,
			"chapter": "Chương 1 · Rừng Thì Thầm",
			"name": "Cửa Ngõ Rừng Thì Thầm",
			"bossHero": "lyra",
			"bossName": "Nữ Xạ Thủ Tán Rừng",
			"bossStar": 2,
			"isMajorBoss": false,
			"bossHpMult": 2.5,
			"bossAtkMult": 1.2,
			"towerHpMult": 1.0,
			"difficulty": "story",
			"enemyDeck": [
				"lyra", "lyra", "lyra", "brann", "brann", "kira", "kira", "solan", "solan", "aurelia",
				"wind", "heal", "shield", "haste",
			],
			"phases": [
				{ "atHpRatio": 0.50, "kind": "summon", "label": "Gọi Bầy Thợ Săn" },
			],
			"rewards": { "gold": 250, "gems": 15, "xp": 100 },
		},
		{
			"id": "c2",
			"index": 1,
			"chapter": "Chương 1 · Rừng Thì Thầm",
			"name": "Hẻm Núi Tuyết Lở",
			"bossHero": "bjorn",
			"bossName": "Kỵ Sĩ Băng Tuyết",
			"bossStar": 2,
			"isMajorBoss": false,
			"bossHpMult": 2.8,
			"bossAtkMult": 1.28,
			"towerHpMult": 1.06,
			"difficulty": "story",
			"enemyDeck": [
				"bjorn", "bjorn", "bjorn", "kael", "kael", "mira", "mira", "lyra", "lyra", "solan",
				"ice", "wind", "shield", "heal",
			],
			"phases": [
				{ "atHpRatio": 0.50, "kind": "shockwave", "label": "Sóng Băng Chấn Động" },
			],
			"rewards": { "gold": 300, "gems": 18, "xp": 120 },
		},
		{
			"id": "c3",
			"index": 2,
			"chapter": "Chương 1 · Rừng Thì Thầm",
			"name": "Vườn Hoa Mộng Ảo",
			"bossHero": "faelynn",
			"bossName": "Pháp Sư Hoa Rừng",
			"bossStar": 2,
			"isMajorBoss": false,
			"bossHpMult": 3.1,
			"bossAtkMult": 1.36,
			"towerHpMult": 1.12,
			"difficulty": "story",
			"enemyDeck": [
				"faelynn", "faelynn", "faelynn", "brann", "brann", "lyra", "lyra", "kira", "kira", "mira",
				"ice", "heal", "haste", "wind",
			],
			"phases": [
				{ "atHpRatio": 0.50, "kind": "enrage", "label": "Phấn Hoa Cuồng Nộ" },
			],
			"rewards": { "gold": 350, "gems": 20, "xp": 140 },
		},
		{
			"id": "c4",
			"index": 3,
			"chapter": "Chương 1 · Rừng Thì Thầm",
			"name": "Tiền Đồn Sương Giá",
			"bossHero": "kael",
			"bossName": "Vệ Binh Sương Giá",
			"bossStar": 2,
			"isMajorBoss": false,
			"bossHpMult": 3.5,
			"bossAtkMult": 1.44,
			"towerHpMult": 1.18,
			"difficulty": "normal",
			"enemyDeck": [
				"kael", "kael", "kael", "isolde", "isolde", "bjorn", "bjorn", "mira", "mira", "raiko",
				"ice", "shield", "weaken", "wind",
			],
			"phases": [
				{ "atHpRatio": 0.50, "kind": "shockwave", "label": "Bão Tuyết Ngưng Đọng" },
			],
			"rewards": { "gold": 420, "gems": 25, "xp": 170 },
		},
		{
			"id": "c5",
			"index": 4,
			"chapter": "Chương 1 · Rừng Thì Thầm",
			"name": "Đền Cổ Thụ Ngàn Năm",
			"bossHero": "brann",
			"bossName": "Đại Cổ Thụ Thức Tỉnh",
			"bossStar": 3,
			"isMajorBoss": true,
			"bossHpMult": 4.2,
			"bossAtkMult": 1.58,
			"towerHpMult": 1.28,
			"difficulty": "normal",
			"enemyDeck": [
				"brann", "brann", "brann", "faelynn", "faelynn", "lyra", "lyra", "kira", "kira", "aurelia",
				"heal", "shield", "haste", "fire",
			],
			"phases": [
				{ "atHpRatio": 0.75, "kind": "summon", "label": "Triệu Hồi Tinh Linh Rừng" },
				{ "atHpRatio": 0.50, "kind": "shockwave", "label": "Rễ Cổ Thụ Chấn Động" },
				{ "atHpRatio": 0.25, "kind": "enrage", "label": "Cuồng Nộ Thiên Nhiên" },
			],
			"rewards": { "gold": 750, "gems": 50, "xp": 280 },
		},
		{
			"id": "c6",
			"index": 5,
			"chapter": "Chương 2 · Pháo Đài Hư Không",
			"name": "Bóng Đêm Hư Ảnh",
			"bossHero": "nyx",
			"bossName": "Sát Thủ Hư Ảnh",
			"bossStar": 2,
			"isMajorBoss": false,
			"bossHpMult": 4.4,
			"bossAtkMult": 1.64,
			"towerHpMult": 1.34,
			"difficulty": "normal",
			"enemyDeck": [
				"nyx", "nyx", "nyx", "vael", "vael", "vesper", "vesper", "kira", "kira", "bjorn",
				"weaken", "ice", "wind", "fire",
			],
			"phases": [
				{ "atHpRatio": 0.50, "kind": "summon", "label": "Phân Thân Hư Ảnh" },
			],
			"rewards": { "gold": 550, "gems": 30, "xp": 220 },
		},
		{
			"id": "c7",
			"index": 6,
			"chapter": "Chương 2 · Pháo Đài Hư Không",
			"name": "Tháp Sấm Cuồng Phong",
			"bossHero": "orin",
			"bossName": "Thần Sấm Cuồng Nộ",
			"bossStar": 2,
			"isMajorBoss": false,
			"bossHpMult": 4.7,
			"bossAtkMult": 1.72,
			"towerHpMult": 1.40,
			"difficulty": "normal",
			"enemyDeck": [
				"orin", "orin", "orin", "raiko", "raiko", "zephyr", "zephyr", "lumi", "lumi", "kael",
				"lightning", "haste", "wind", "shield",
			],
			"phases": [
				{ "atHpRatio": 0.50, "kind": "shockwave", "label": "Thiên Lôi Giáng Thế" },
			],
			"rewards": { "gold": 620, "gems": 35, "xp": 250 },
		},
		{
			"id": "c8",
			"index": 7,
			"chapter": "Chương 2 · Pháo Đài Hư Không",
			"name": "Cổng Vàng Thánh Điện",
			"bossHero": "seren",
			"bossName": "Thánh Nữ Khiên Thái Dương",
			"bossStar": 2,
			"isMajorBoss": false,
			"bossHpMult": 5.1,
			"bossAtkMult": 1.80,
			"towerHpMult": 1.46,
			"difficulty": "hard",
			"enemyDeck": [
				"seren", "seren", "seren", "solan", "solan", "ezran", "ezran", "aurelia", "aurelia", "brann",
				"heal", "shield", "fire", "lightning",
			],
			"phases": [
				{ "atHpRatio": 0.50, "kind": "enrage", "label": "Ánh Sáng Phán Quyết" },
			],
			"rewards": { "gold": 720, "gems": 40, "xp": 290 },
		},
		{
			"id": "c9",
			"index": 8,
			"chapter": "Chương 2 · Pháo Đài Hư Không",
			"name": "Hầm Ngục Nuốt Chửng",
			"bossHero": "zhar",
			"bossName": "Ác Quỷ Nuốt Chửng",
			"bossStar": 2,
			"isMajorBoss": false,
			"bossHpMult": 5.5,
			"bossAtkMult": 1.90,
			"towerHpMult": 1.52,
			"difficulty": "hard",
			"enemyDeck": [
				"zhar", "zhar", "zhar", "nyx", "nyx", "vael", "vael", "vesper", "vesper", "kael",
				"weaken", "fire", "ice", "wind",
			],
			"phases": [
				{ "atHpRatio": 0.50, "kind": "enrage", "label": "Cơn Đói Hư Không" },
			],
			"rewards": { "gold": 840, "gems": 45, "xp": 330 },
		},
		{
			"id": "c10",
			"index": 9,
			"chapter": "Chương 2 · Pháo Đài Hư Không",
			"name": "Ngai Vàng Tinh Vân",
			"bossHero": "vesper",
			"bossName": "Chúa Tể Tinh Vân Hư Không",
			"bossStar": 3,
			"isMajorBoss": true,
			"bossHpMult": 6.0,
			"bossAtkMult": 2.0,
			"towerHpMult": 1.6,
			"difficulty": "hard",
			"enemyDeck": [
				"vesper", "vesper", "vesper", "zhar", "zhar", "nyx", "nyx", "vael", "vael", "orin",
				"weaken", "fire", "lightning", "ice",
			],
			"phases": [
				{ "atHpRatio": 0.75, "kind": "shockwave", "label": "Hư Không Bùng Nổ" },
				{ "atHpRatio": 0.50, "kind": "summon", "label": "Khe Nứt Hư Ảnh" },
				{ "atHpRatio": 0.25, "kind": "enrage", "label": "Tinh Vân Tận Diệt" },
			],
			"rewards": { "gold": 1500, "gems": 100, "xp": 550 },
		},
	]


func get_campaign_stage(idx: int) -> Dictionary:
	var stages: Array[Dictionary] = get_campaign_stages()
	if idx < 0 or idx >= stages.size():
		return {}
	return stages[idx]


func campaign_progress() -> Dictionary:
	if not (save_data.get("campaign", null) is Dictionary):
		save_data["campaign"] = {
			"unlocked": 1,
			"stars": [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
			"cleared": [false, false, false, false, false, false, false, false, false, false],
		}
	var prog: Dictionary = save_data["campaign"] as Dictionary
	prog["unlocked"] = clampi(int(prog.get("unlocked", 1)), 1, 10)
	if not (prog.get("stars", null) is Array):
		prog["stars"] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	var stars_arr: Array = prog["stars"] as Array
	while stars_arr.size() < 10:
		stars_arr.append(0)
	if not (prog.get("cleared", null) is Array):
		prog["cleared"] = [false, false, false, false, false, false, false, false, false, false]
	var cleared_arr: Array = prog["cleared"] as Array
	while cleared_arr.size() < 10:
		cleared_arr.append(false)
	return prog


func start_campaign_stage(idx: int) -> bool:
	var prog: Dictionary = campaign_progress()
	if idx < 0 or idx >= 10 or idx >= int(prog.get("unlocked", 1)):
		return false
	var stage: Dictionary = get_campaign_stage(idx)
	if stage.is_empty():
		return false
	campaign_stage = idx
	sandbox_mode = false
	pending_player_deck = get_deck()
	var e_deck: Array[String] = []
	for c_var: Variant in (stage.get("enemyDeck", []) as Array):
		e_deck.append(str(c_var))
	pending_enemy_deck = e_deck
	match_seed = (maxi(1, match_seed) + 1 + idx * 97) & 0x7FFFFFFF
	active_battle = null
	return true


func end_campaign_run() -> void:
	if active_battle != null and campaign_stage >= 0:
		active_battle = null
	campaign_stage = -1


func effective_difficulty() -> String:
	if campaign_stage >= 0:
		var stage: Dictionary = get_campaign_stage(campaign_stage)
		if not stage.is_empty():
			return str(stage.get("difficulty", match_difficulty))
	return match_difficulty


func record_campaign_result(idx: int, won: bool, core_ratio: float) -> Dictionary:
	var stage: Dictionary = get_campaign_stage(idx)
	var prog: Dictionary = campaign_progress()
	var stars_arr: Array = prog["stars"] as Array
	var cleared_arr: Array = prog["cleared"] as Array
	var stars: int = 0
	if won:
		stars = 1
		if core_ratio >= 0.5:
			stars += 1
		if core_ratio >= 0.9:
			stars += 1
	var prev_best: int = int(stars_arr[idx]) if (idx >= 0 and idx < stars_arr.size()) else 0
	var best: int = maxi(prev_best, stars)
	var prev_cleared: bool = bool(cleared_arr[idx]) if (idx >= 0 and idx < cleared_arr.size()) else false
	var first_clear: bool = won and not prev_cleared
	if idx >= 0 and idx < 10:
		stars_arr[idx] = best
		if won:
			cleared_arr[idx] = true
	var cur_unlocked: int = clampi(int(prog.get("unlocked", 1)), 1, 10)
	var next_unlocked: int = maxi(cur_unlocked, mini(10, idx + 2)) if won else cur_unlocked
	prog["unlocked"] = next_unlocked

	var base_rwd: Dictionary = stage.get("rewards", { "gold": 0, "gems": 0, "xp": 0 }) as Dictionary
	var rwd: Dictionary = { "gold": 0, "gems": 0, "xp": 0 }
	if won:
		var mult: float = 1.0 if first_clear else 0.3
		rwd = {
			"gold": int(round(float(base_rwd.get("gold", 0)) * mult)),
			"gems": int(round(float(base_rwd.get("gems", 0)) * mult)),
			"xp": int(round(float(base_rwd.get("xp", 0)) * mult)),
		}
		add_currency(int(rwd["gold"]), int(rwd["gems"]), int(rwd["xp"]))
	var res: Dictionary = {
		"stage": idx,
		"won": won,
		"stars": stars,
		"bestStars": best,
		"firstClear": first_clear,
		"rewards": rwd,
		"nextUnlocked": next_unlocked,
	}
	last_result["campaign"] = res
	save_to_disk()
	stats_changed.emit()
	return res


func qa_seed_campaign_progress() -> void:
	save_data["campaign"] = {
		"unlocked": 6,
		"stars": [3, 3, 2, 3, 1, 0, 0, 0, 0, 0],
		"cleared": [true, true, true, true, true, false, false, false, false, false],
	}


