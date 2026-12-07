extends Node
## Persistent player profile, decks, draft/mulligan match state, and settings.

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 1

const DAILY_MODIFIERS: Array[Dictionary] = [
	{ "id": "iron_towers", "label": "Tháp Sắt", "desc": "Máu trụ địch tăng 35%" },
	{ "id": "berserk_boss", "label": "Trùm Cuồng Nộ", "desc": "Công Boss tăng 30% từ đầu trận" },
	{ "id": "swift_foes", "label": "Tốc Hành Địch", "desc": "Tốc chạy quân địch tăng 15%" },
	{ "id": "mana_surge", "label": "Trào Dâng Mana", "desc": "Hai bên khởi đầu tối đa 10 Mana" },
	{ "id": "fragile_core", "label": "Lõi Mong Manh", "desc": "Lõi chính phe ta khởi đầu với 85% máu" },
	{ "id": "twin_boss", "label": "Song Trùng Boss", "desc": "Xuất hiện thêm bản sao Boss ở làn trên" },
]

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
var campaign_mode: String = "normal"
var daily_day_override: int = -1


func _ready() -> void:
	load_save()
	if GameData != null and GameData.has_signal("content_reloaded") and not GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.connect(_on_content_reloaded)


func _exit_tree() -> void:
	if GameData != null and GameData.has_signal("content_reloaded") and GameData.content_reloaded.is_connected(_on_content_reloaded):
		GameData.content_reloaded.disconnect(_on_content_reloaded)


func _on_content_reloaded(_revision: int = -1) -> void:
	_resanitize_deck_slots_from_config()
	stats_changed.emit()


func get_default_player_name() -> String:
	var copy_raw: Variant = _meta_dict().get("copy", null)
	var copy_d: Dictionary = (copy_raw as Dictionary) if copy_raw is Dictionary else {}
	var nm: String = str(copy_d.get("playerDefaultName", "Chiến Tướng")).strip_edges()
	return nm if nm != "" else "Chiến Tướng"


func _gameplay_dict() -> Dictionary:
	if GameData == null:
		return {}
	if GameData.has_method("gameplay"):
		return GameData.call("gameplay") as Dictionary
	var gp_v: Variant = GameData.content.get("gameplay", null)
	return (gp_v as Dictionary) if gp_v is Dictionary else {}


func sanitize_deck_cards(raw_cards: Array) -> Array[String]:
	var gp: Dictionary = _gameplay_dict()
	var out: Array[String] = []
	for item_v: Variant in raw_cards:
		out.append(str(item_v))
	if GameData == null or gp.is_empty():
		return out if not out.is_empty() else (GameData.default_arena_deck.duplicate() if GameData != null else out)
	if not out.is_empty() and DrawDeck.deck_error(out, gp, GameData.heroes_by_id, true) == "":
		return out

	var deck_cfg: Dictionary = gp.get("deck", {}) as Dictionary
	var arena_cfg: Dictionary = gp.get("arena", {}) as Dictionary
	var spells_cfg: Dictionary = gp.get("spells", {}) as Dictionary
	var req_size: int = maxi(1, int(deck_cfg.get("size", 14)))
	var min_heroes: int = clampi(int(deck_cfg.get("minHeroes", 4)), 0, req_size)
	var min_spells: int = clampi(int(deck_cfg.get("minSpells", 1)), 0, maxi(0, req_size - min_heroes))
	var hero_limit: int = maxi(1, int(arena_cfg.get("heroCopies", deck_cfg.get("maxCopies", 3))))
	var spell_limit: int = maxi(1, int(arena_cfg.get("spellCopies", deck_cfg.get("maxCopies", 1))))

	var repaired: Array[String] = []
	var counts: Dictionary = {}
	var hero_cnt: int = 0
	var spell_cnt: int = 0

	var pool_candidates: Array[String] = []
	for c_existing: String in out:
		pool_candidates.append(c_existing)
	for c_def: String in GameData.default_arena_deck:
		pool_candidates.append(c_def)
	for sp_id: String in DrawDeck.SPELL_IDS:
		for _sc_i: int in range(spell_limit):
			pool_candidates.append(sp_id)
	for h_dict: Dictionary in GameData.heroes_list:
		var hid_cand: String = str(h_dict.get("id", ""))
		if hid_cand != "":
			for _hc_i: int in range(hero_limit):
				pool_candidates.append(hid_cand)

	for cand_id: String in pool_candidates:
		if repaired.size() >= req_size:
			break
		var is_sp: bool = DrawDeck.is_spell_id(cand_id)
		if is_sp:
			var sc_d: Dictionary = spells_cfg.get(cand_id, {}) as Dictionary
			if not bool(sc_d.get("enabled", false)):
				continue
		elif not GameData.heroes_by_id.has(cand_id):
			continue
		var cur_c: int = int(counts.get(cand_id, 0))
		var lim: int = spell_limit if is_sp else hero_limit
		if cur_c >= lim:
			continue
		var rem_slots_after: int = req_size - (repaired.size() + 1)
		var next_heroes: int = hero_cnt + (0 if is_sp else 1)
		var next_spells: int = spell_cnt + (1 if is_sp else 0)
		var need_h: int = maxi(0, min_heroes - next_heroes)
		var need_s: int = maxi(0, min_spells - next_spells)
		if need_h + need_s > rem_slots_after:
			continue
		repaired.append(cand_id)
		counts[cand_id] = cur_c + 1
		if is_sp:
			spell_cnt += 1
		else:
			hero_cnt += 1

	if DrawDeck.deck_error(repaired, gp, GameData.heroes_by_id, true) == "":
		return repaired
	if DrawDeck.deck_error(GameData.default_arena_deck, gp, GameData.heroes_by_id, true) == "":
		return GameData.default_arena_deck.duplicate()
	return repaired if not repaired.is_empty() else GameData.default_arena_deck.duplicate()


func _resanitize_deck_slots_from_config() -> void:
	var slots: Array = _ensure_deck_slots()
	var changed: bool = false
	for si: int in range(slots.size()):
		var cur_arr: Array = (slots[si] as Array) if (slots[si] is Array) else []
		var clean_arr: Array[String] = sanitize_deck_cards(cur_arr)
		if clean_arr.size() != cur_arr.size():
			changed = true
		else:
			for ci: int in range(clean_arr.size()):
				if str(cur_arr[ci]) != clean_arr[ci]:
					changed = true
					break
		slots[si] = clean_arr.duplicate()
	save_data["deckSlots"] = slots
	var active_idx: int = get_active_deck_slot()
	save_data["deck"] = (slots[active_idx] as Array).duplicate()
	if changed:
		deck_changed.emit()


func default_save() -> Dictionary:
	var fallback_deck: Array = GameData.default_arena_deck.duplicate()
	var presets: Array[Dictionary] = get_meta_presets()
	var slot_1: Array = (presets[1]["cards"] as Array).duplicate() if presets.size() > 1 else fallback_deck.duplicate()
	var slot_2: Array = (presets[2]["cards"] as Array).duplicate() if presets.size() > 2 else fallback_deck.duplicate()
	var chest_cfg: Dictionary = get_chests_config()
	var init_chests: Array = (chest_cfg.get("initialUnlockSeconds", [6852, 10800, 14400]) as Array).duplicate()
	var sp: Dictionary = get_starter_profile()
	var ev_cfg: Dictionary = get_events_config()
	return {
		"version": SAVE_VERSION,
		"playerName": get_default_player_name(),
		"deck": fallback_deck.duplicate(),
		"deckSlots": [fallback_deck.duplicate(), slot_1, slot_2],
		"activeDeckSlot": 0,
		"rankPoints": int(sp["rankPoints"]),
		"chestUnlockRemainingSec": init_chests,
		"victoryCrowns": 1,
		"wins": 0,
		"losses": 0,
		"highestStar": 1,
		"gold": int(sp["gold"]),
		"gems": int(sp["gems"]),
		"xp": int(sp["xp"]),
		"cardLevels": {},
		"cardCopies": {},
		"vault": {
			"tier": 1,
			"gold": 480,
			"xp": 160,
			"fillPoints": 40,
			"crackedCount": 0,
		},
		"clan": {
			"messages": [],
			"lastRequestUnix": 0,
			"lastDonateUnix": 0,
		},
		"eventProgress": {
			"seasonId": str(ev_cfg.get("seasonId", "elyndra-w1")),
			"wins": 1,
			"claimed": {},
		},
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
			"nightmareStars": [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
			"nightmareCleared": [false, false, false, false, false, false, false, false, false, false],
			"dailyClaimedDay": -1,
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
		out["rankPoints"] = maxi(0, int(raw.get("rankPoints", out["rankPoints"])))
	else:
		var mr_mig: Dictionary = get_match_rewards_config()
		var win_rp_mig: int = int((mr_mig["win"] as Dictionary).get("rankPoints", 28))
		var loss_rp_mig: int = int((mr_mig["loss"] as Dictionary).get("rankPoints", 16))
		out["rankPoints"] = maxi(0, int(out["rankPoints"]) + int(out["wins"]) * win_rp_mig - int(out["losses"]) * loss_rp_mig)
	if raw.get("chestUnlockRemainingSec", null) is Array:
		var raw_ch: Array = raw["chestUnlockRemainingSec"] as Array
		var def_ch: Array = out["chestUnlockRemainingSec"] as Array
		for ci: int in range(mini(3, raw_ch.size())):
			def_ch[ci] = maxi(0, int(raw_ch[ci]))
	out["highestStar"] = int(raw.get("highestStar", 1))
	out["victoryCrowns"] = maxi(0, int(raw.get("victoryCrowns", out["victoryCrowns"])))
	out["gold"] = maxi(0, int(raw.get("gold", out["gold"])))
	out["gems"] = maxi(0, int(raw.get("gems", out["gems"])))
	out["xp"] = maxi(0, int(raw.get("xp", out["xp"])))
	out["pvpToken"] = str(raw.get("pvpToken", ""))
	if raw.get("cardLevels", null) is Dictionary:
		var max_lv_mig: int = int(get_forge_config().get("maxLevel", 20))
		var clean_lv: Dictionary = {}
		var raw_lv: Dictionary = raw["cardLevels"] as Dictionary
		for ck: Variant in raw_lv.keys():
			clean_lv[str(ck)] = clampi(int(raw_lv[ck]), 0, max_lv_mig)
		out["cardLevels"] = clean_lv
	if raw.get("cardCopies", null) is Dictionary:
		var clean_cp: Dictionary = {}
		var raw_cp: Dictionary = raw["cardCopies"] as Dictionary
		for cpk: Variant in raw_cp.keys():
			clean_cp[str(cpk)] = maxi(0, int(raw_cp[cpk]))
		out["cardCopies"] = clean_cp
	if raw.get("vault", null) is Dictionary:
		var v_cfg_m: Dictionary = get_vault_config()
		var v_raw: Dictionary = raw["vault"] as Dictionary
		var v_out: Dictionary = out["vault"] as Dictionary
		v_out["tier"] = clampi(int(v_raw.get("tier", 1)), 1, int(v_cfg_m["maxTier"]))
		v_out["gold"] = maxi(0, int(v_raw.get("gold", v_out["gold"])))
		v_out["xp"] = maxi(0, int(v_raw.get("xp", v_out["xp"])))
		v_out["fillPoints"] = clampi(int(v_raw.get("fillPoints", v_out["fillPoints"])), 0, 100)
		v_out["crackedCount"] = maxi(0, int(v_raw.get("crackedCount", 0)))
	if raw.get("clan", null) is Dictionary:
		var cl_raw_d: Dictionary = raw["clan"] as Dictionary
		var cl_out_d: Dictionary = out["clan"] as Dictionary
		cl_out_d["lastRequestUnix"] = maxi(0, int(cl_raw_d.get("lastRequestUnix", 0)))
		cl_out_d["lastDonateUnix"] = maxi(0, int(cl_raw_d.get("lastDonateUnix", 0)))
		var clean_msgs: Array = []
		if cl_raw_d.get("messages", null) is Array:
			for msg_v: Variant in (cl_raw_d["messages"] as Array):
				if msg_v is Dictionary and clean_msgs.size() < 16:
					clean_msgs.append((msg_v as Dictionary).duplicate(true))
		cl_out_d["messages"] = clean_msgs
	var ev_cfg_m: Dictionary = get_events_config()
	var ev_season_m: String = str(ev_cfg_m.get("seasonId", "elyndra-w1"))
	var ev_out_m: Dictionary = out["eventProgress"] as Dictionary
	if raw.get("eventProgress", null) is Dictionary:
		var ev_raw_m: Dictionary = raw["eventProgress"] as Dictionary
		var raw_sid: String = str(ev_raw_m.get("seasonId", ""))
		if raw_sid == ev_season_m:
			ev_out_m["seasonId"] = ev_season_m
			ev_out_m["wins"] = maxi(0, int(ev_raw_m.get("wins", 0)))
			var ev_cl_clean: Dictionary = {}
			if ev_raw_m.get("claimed", null) is Dictionary:
				var ev_cl_raw: Dictionary = ev_raw_m["claimed"] as Dictionary
				for ek: Variant in ev_cl_raw.keys():
					if bool(ev_cl_raw[ek]):
						ev_cl_clean[str(ek)] = true
			ev_out_m["claimed"] = ev_cl_clean
		else:
			ev_out_m["seasonId"] = ev_season_m
			ev_out_m["wins"] = 0
			ev_out_m["claimed"] = {}
	else:
		ev_out_m["seasonId"] = ev_season_m
		ev_out_m["wins"] = mini(int(out.get("wins", 0)), 2)
		ev_out_m["claimed"] = {}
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
	var c_nstars: Array = c_out["nightmareStars"] as Array
	var c_ncleared: Array = c_out["nightmareCleared"] as Array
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
		var raw_nstars: Variant = c_raw.get("nightmareStars", null)
		if raw_nstars is Array:
			var rns_arr: Array = raw_nstars as Array
			for nsi_c: int in range(mini(10, rns_arr.size())):
				c_nstars[nsi_c] = clampi(int(rns_arr[nsi_c]), 0, 3)
		var raw_nclr: Variant = c_raw.get("nightmareCleared", null)
		if raw_nclr is Array:
			var rnc_arr: Array = raw_nclr as Array
			for nci_c: int in range(mini(10, rnc_arr.size())):
				c_ncleared[nci_c] = bool(rnc_arr[nci_c])
		c_out["dailyClaimedDay"] = int(c_raw.get("dailyClaimedDay", -1))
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


func _meta_dict() -> Dictionary:
	return GameData.meta() if GameData != null else {}


func get_starter_profile() -> Dictionary:
	var raw_sp: Variant = _meta_dict().get("starterProfile", null)
	var sp: Dictionary = (raw_sp as Dictionary) if raw_sp is Dictionary else {}
	return {
		"gold": maxi(0, int(sp.get("gold", 7320))),
		"gems": maxi(0, int(sp.get("gems", 455))),
		"xp": maxi(0, int(sp.get("xp", 2040))),
		"rankPoints": maxi(0, int(sp.get("rankPoints", 1212))),
	}


func get_castle_level_config() -> Dictionary:
	var raw_cl: Variant = _meta_dict().get("castleLevel", null)
	var cl: Dictionary = (raw_cl as Dictionary) if raw_cl is Dictionary else {}
	return {
		"baseLevel": maxi(1, int(cl.get("baseLevel", 5))),
		"xpPerLevel": maxi(1, int(cl.get("xpPerLevel", 3000))),
		"maxLevel": maxi(1, int(cl.get("maxLevel", 15))),
	}


func get_castle_level(xp_val: int = -1) -> int:
	var cfg: Dictionary = get_castle_level_config()
	var total_xp: int = xp_val if xp_val >= 0 else maxi(0, int(save_data.get("xp", get_starter_profile()["xp"])))
	return clampi(int(cfg["baseLevel"]) + total_xp / maxi(1, int(cfg["xpPerLevel"])), 1, int(cfg["maxLevel"]))


func get_rank_tiers() -> Array:
	var raw_rt: Variant = _meta_dict().get("rankTiers", null)
	var src: Array = (raw_rt as Array) if (raw_rt is Array and not (raw_rt as Array).is_empty()) else [
		{ "id": "bronze", "name": "Đồng", "minPoints": 0, "color": "#B45309" },
		{ "id": "silver", "name": "Bạc", "minPoints": 200, "color": "#94A3B8" },
		{ "id": "gold", "name": "Vàng", "minPoints": 400, "color": "#FACC15" },
		{ "id": "platinum", "name": "Bạch Kim", "minPoints": 600, "color": "#2DD4BF" },
		{ "id": "diamond", "name": "Kim Cương", "minPoints": 800, "color": "#38BDF8" },
		{ "id": "master", "name": "Tinh Anh", "minPoints": 1000, "color": "#C084FC" },
		{ "id": "grandmaster", "name": "Cao Thủ", "minPoints": 1200, "color": "#A855F7" },
		{ "id": "challenger", "name": "Thách Đấu", "minPoints": 1500, "color": "#F43F5E" },
	]
	var items: Array[Dictionary] = []
	for t_var: Variant in src:
		if t_var is Dictionary:
			var td: Dictionary = t_var as Dictionary
			items.append({
				"id": str(td.get("id", "")),
				"name": str(td.get("name", "")),
				"minPoints": int(td.get("minPoints", td.get("min", 0))),
				"maxPoints": int(td.get("maxPoints", td.get("max", -1))),
				"color": str(td.get("color", "#A855F7")),
			})
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["minPoints"]) < int(b["minPoints"])
	)
	var out: Array = []
	for i: int in range(items.size()):
		var entry: Dictionary = items[i]
		if int(entry["maxPoints"]) <= int(entry["minPoints"]):
			if i + 1 < items.size():
				entry["maxPoints"] = int(items[i + 1]["minPoints"])
			else:
				entry["maxPoints"] = maxi(2000, int(entry["minPoints"]) + 500)
		out.append(entry)
	return out


func get_rank_tier_for_points(pts: int = -1) -> Dictionary:
	var tiers: Array = get_rank_tiers()
	if tiers.is_empty():
		return { "id": "grandmaster", "name": "Cao Thủ", "minPoints": 1200, "maxPoints": 1500, "color": "#A855F7" }
	var p: int = pts if pts >= 0 else maxi(0, int(save_data.get("rankPoints", get_starter_profile()["rankPoints"])))
	var chosen: Dictionary = tiers[0] as Dictionary
	for t_var: Variant in tiers:
		var td: Dictionary = t_var as Dictionary
		if p >= int(td.get("minPoints", 0)):
			chosen = td
	return chosen.duplicate(true)


func get_match_rewards_config() -> Dictionary:
	var raw_mr: Variant = _meta_dict().get("matchRewards", null)
	var mr: Dictionary = (raw_mr as Dictionary) if raw_mr is Dictionary else {}
	var w_raw: Variant = mr.get("win", null)
	var w: Dictionary = (w_raw as Dictionary) if w_raw is Dictionary else {}
	var l_raw: Variant = mr.get("loss", null)
	var l: Dictionary = (l_raw as Dictionary) if l_raw is Dictionary else {}
	return {
		"win": {
			"gold": maxi(0, int(w.get("gold", 150))),
			"gems": maxi(0, int(w.get("gems", 15))),
			"xp": maxi(0, int(w.get("xp", 120))),
			"rankPoints": maxi(0, int(w.get("rankPoints", 28))),
		},
		"loss": {
			"gold": maxi(0, int(l.get("gold", 45))),
			"gems": maxi(0, int(l.get("gems", 0))),
			"xp": maxi(0, int(l.get("xp", 40))),
			"rankPoints": maxi(0, int(l.get("rankPoints", 16))),
		},
	}


func get_events_config() -> Dictionary:
	var raw_ev: Variant = _meta_dict().get("events", null)
	var ev: Dictionary = (raw_ev as Dictionary) if raw_ev is Dictionary else {}
	var milestones: Array = []
	var raw_ms: Variant = ev.get("milestones", null)
	if raw_ms is Array and not (raw_ms as Array).is_empty():
		for m_idx: int in range((raw_ms as Array).size()):
			var m_var: Variant = (raw_ms as Array)[m_idx]
			if m_var is Dictionary:
				var md: Dictionary = m_var as Dictionary
				var rw_raw: Variant = md.get("reward", null)
				var rw: Dictionary = (rw_raw as Dictionary) if rw_raw is Dictionary else {}
				milestones.append({
					"id": str(md.get("id", "ev_m%d" % (m_idx + 1))),
					"iconKey": str(md.get("iconKey", "silver")),
					"label": str(md.get("label", "1x")),
					"highlight": bool(md.get("highlight", false)),
					"requiredWins": maxi(1, int(md.get("requiredWins", (m_idx + 1) * 2))),
					"reward": {
						"gold": maxi(0, int(rw.get("gold", 150))),
						"gems": maxi(0, int(rw.get("gems", 10))),
						"xp": maxi(0, int(rw.get("xp", 80))),
						"cardCopies": maxi(0, int(rw.get("cardCopies", 1))),
					},
				})
	if milestones.is_empty():
		milestones = [
			{ "id": "ev_m1", "iconKey": "silver", "label": "1x", "highlight": true, "requiredWins": 1, "reward": { "gold": 150, "gems": 10, "xp": 80, "cardCopies": 1 } },
			{ "id": "ev_m2", "iconKey": "gold", "label": "1x", "highlight": false, "requiredWins": 2, "reward": { "gold": 250, "gems": 20, "xp": 120, "cardCopies": 2 } },
			{ "id": "ev_m3", "iconKey": "card", "label": "86x", "highlight": false, "requiredWins": 4, "reward": { "gold": 100, "gems": 0, "xp": 100, "cardCopies": 3 } },
			{ "id": "ev_m4", "iconKey": "card_gold", "label": "11x", "highlight": false, "requiredWins": 6, "reward": { "gold": 200, "gems": 10, "xp": 140, "cardCopies": 4 } },
			{ "id": "ev_m5", "iconKey": "coin", "label": "550x", "highlight": false, "requiredWins": 8, "reward": { "gold": 550, "gems": 0, "xp": 80, "cardCopies": 0 } },
			{ "id": "ev_m6", "iconKey": "card_epic", "label": "2x", "highlight": false, "requiredWins": 10, "reward": { "gold": 300, "gems": 25, "xp": 180, "cardCopies": 5 } },
			{ "id": "ev_m7", "iconKey": "magic", "label": "Chọn", "highlight": false, "requiredWins": 14, "reward": { "gold": 500, "gems": 50, "xp": 250, "cardCopies": 6 } },
		]
	return {
		"seasonId": str(ev.get("seasonId", "elyndra-w1")),
		"title": str(ev.get("title", "PHẦN THƯỞNG TUẦN · ĐẤU TRƯỜNG ELYNDRA")),
		"subtitle": str(ev.get("subtitle", "Cấm 2 tướng khắc chế · Chọn Snake 5 tướng chủ lực · Ghép sao 3★!")),
		"resetLabel": str(ev.get("resetLabel", "CHẾ ĐỘ HÔM NAY · Đổi mới sau: 04g 33p")),
		"modeBadge": str(ev.get("modeBadge", "5★")),
		"modeTitle": str(ev.get("modeTitle", "Đấu Trường Cấm & Chọn")),
		"milestones": milestones,
	}


func get_vault_config() -> Dictionary:
	var raw_v: Variant = _meta_dict().get("vault", null)
	var v: Dictionary = (raw_v as Dictionary) if raw_v is Dictionary else {}
	var bw_raw: Variant = v.get("bankPerWin", null)
	var bw: Dictionary = (bw_raw as Dictionary) if bw_raw is Dictionary else {}
	var bl_raw: Variant = v.get("bankPerLoss", null)
	var bl: Dictionary = (bl_raw as Dictionary) if bl_raw is Dictionary else {}
	return {
		"enabled": bool(v.get("enabled", true)),
		"title": str(v.get("title", "Kho Tinh Hoa")),
		"maxTier": maxi(1, int(v.get("maxTier", 10))),
		"baseCapacityGold": maxi(100, int(v.get("baseCapacityGold", 1500))),
		"goldCapacityPerTier": maxi(0, int(v.get("goldCapacityPerTier", 500))),
		"baseCapacityXp": maxi(50, int(v.get("baseCapacityXp", 400))),
		"xpCapacityPerTier": maxi(0, int(v.get("xpCapacityPerTier", 150))),
		"baseGemCost": maxi(1, int(v.get("baseGemCost", 120))),
		"gemCostPerTier": maxi(0, int(v.get("gemCostPerTier", 30))),
		"bonusCardCopies": maxi(0, int(v.get("bonusCardCopies", 3))),
		"minCrackRatio": clampf(float(v.get("minCrackRatio", 0.25)), 0.0, 1.0),
		"bankPerWin": {
			"gold": maxi(0, int(bw.get("gold", 180))),
			"xp": maxi(0, int(bw.get("xp", 60))),
			"fillPoints": maxi(0, int(bw.get("fillPoints", 25))),
		},
		"bankPerLoss": {
			"gold": maxi(0, int(bl.get("gold", 60))),
			"xp": maxi(0, int(bl.get("xp", 20))),
			"fillPoints": maxi(0, int(bl.get("fillPoints", 10))),
		},
	}


func get_clan_config() -> Dictionary:
	var raw_c: Variant = _meta_dict().get("clan", null)
	var c: Dictionary = (raw_c as Dictionary) if raw_c is Dictionary else {}
	var seeds: Array = []
	var raw_s: Variant = c.get("seedMessages", null)
	if raw_s is Array and not (raw_s as Array).is_empty():
		for sv: Variant in (raw_s as Array):
			if sv is Dictionary:
				seeds.append((sv as Dictionary).duplicate(true))
	if seeds.is_empty():
		seeds = [
			{ "sender": "Chiến Tướng", "role": "Trưởng Lão", "text": "Vừa ghép Solan 3★ chiến thắng hoàn hảo!", "color": "#4ADE80", "timeLabel": "2 phút" },
			{ "sender": "ToBi MG", "role": "Phó Bang", "text": "Có anh em nào test đội hình Bình Minh 6 không?", "color": "#FFFFFF", "timeLabel": "15 phút" },
			{ "sender": "LyraMain", "role": "Thành Viên", "text": "Đã hiến tặng 3 thẻ Lyra cho kho bang hội", "color": "#FACC15", "timeLabel": "1 giờ" },
			{ "sender": "Nami369", "role": "Thành Viên", "text": "Đã gia nhập bang hội Viet Nam No.1", "color": "#4ADE80", "timeLabel": "3 giờ" },
		]
	return {
		"defaultName": str(c.get("defaultName", "Viet Nam No.1")),
		"tag": str(c.get("tag", "VN1")),
		"description": str(c.get("description", "Bang hội Chiến Tướng Elyndra · Hỗ trợ mảnh tướng mỗi ngày!")),
		"memberCount": maxi(1, int(c.get("memberCount", 38))),
		"maxMembers": maxi(1, int(c.get("maxMembers", 50))),
		"minRankPoints": maxi(0, int(c.get("minRankPoints", 800))),
		"requestCooldownSec": maxi(1, int(c.get("requestCooldownSec", 14400))),
		"requestCardCopies": maxi(1, int(c.get("requestCardCopies", 2))),
		"requestXpBonus": maxi(0, int(c.get("requestXpBonus", 35))),
		"donateGoldReward": maxi(0, int(c.get("donateGoldReward", 25))),
		"donateXpReward": maxi(0, int(c.get("donateXpReward", 15))),
		"seedMessages": seeds,
	}


func get_news_items() -> Array:
	var raw_n: Variant = _meta_dict().get("news", null)
	var out: Array = []
	if raw_n is Array and not (raw_n as Array).is_empty():
		for nv: Variant in (raw_n as Array):
			if nv is Dictionary:
				var nd: Dictionary = nv as Dictionary
				out.append({
					"title": str(nd.get("title", "")),
					"body": str(nd.get("body", "")),
				})
	if out.is_empty():
		out = [
			{ "title": "ĐẤU ONLINE PvP & CẤM CHỌN 1v1", "body": "Tạo mã phòng trực tuyến 12 ký tự, hỗ trợ cả Bộ bài 14 lá & Cấm Chọn Snake 1v1!" },
			{ "title": "RẠP PHÁT LẠI REPLAY 3D", "body": "Tự động lưu 8 trận gần nhất và phát lại chính xác 100% ở tốc độ 1×/2×/4×." },
			{ "title": "LÒ RÈN & LƯU TRỮ NGUYÊN TỬ", "body": "Rèn nâng cấp thẻ bằng Vàng thật, bảo vệ dữ liệu chống hỏng tệp lưu." },
		]
	return out


func get_chests_config() -> Dictionary:
	var raw_ch: Variant = _meta_dict().get("chests", null)
	var ch: Dictionary = (raw_ch as Dictionary) if raw_ch is Dictionary else {}
	var init_arr: Array = [6852, 10800, 14400]
	if ch.get("initialUnlockSeconds", null) is Array and (ch["initialUnlockSeconds"] as Array).size() >= 3:
		init_arr = (ch["initialUnlockSeconds"] as Array).duplicate()
	var reset_arr: Array = [7200, 10800, 14400]
	if ch.get("resetUnlockSeconds", null) is Array and (ch["resetUnlockSeconds"] as Array).size() >= 3:
		reset_arr = (ch["resetUnlockSeconds"] as Array).duplicate()
	var copies_arr: Array = [2, 3, 1]
	if ch.get("cardBonusCopies", null) is Array and not (ch["cardBonusCopies"] as Array).is_empty():
		copies_arr = (ch["cardBonusCopies"] as Array).duplicate()
	var sp_raw: Variant = ch.get("speedup", null)
	var sp: Dictionary = (sp_raw as Dictionary) if sp_raw is Dictionary else {}
	var rew_raw: Variant = ch.get("openReward", null)
	var rew: Dictionary = (rew_raw as Dictionary) if rew_raw is Dictionary else {}
	var open_rwd: Dictionary = {
		"gold": maxi(0, int(rew.get("gold", 120))),
		"gems": maxi(0, int(rew.get("gems", 15))),
		"xp": maxi(0, int(rew.get("xp", 80))),
	}
	var tr_raw: Variant = ch.get("tierRewards", null)
	var tr_d: Dictionary = (tr_raw as Dictionary) if tr_raw is Dictionary else {}
	var tier_rewards: Dictionary = {}
	for tk: String in ["silver", "gold", "magic"]:
		var tk_raw: Variant = tr_d.get(tk, null)
		if tk_raw is Dictionary:
			var tk_d: Dictionary = tk_raw as Dictionary
			tier_rewards[tk] = {
				"gold": maxi(0, int(tk_d.get("gold", open_rwd["gold"]))),
				"gems": maxi(0, int(tk_d.get("gems", open_rwd["gems"]))),
				"xp": maxi(0, int(tk_d.get("xp", open_rwd["xp"]))),
			}
		else:
			tier_rewards[tk] = open_rwd.duplicate()
	return {
		"initialUnlockSeconds": init_arr,
		"resetUnlockSeconds": reset_arr,
		"readyOpenGems": maxi(0, int(ch.get("readyOpenGems", 24))),
		"victoryCrowns": maxi(1, int(ch.get("victoryCrowns", 8))),
		"cardBonusCopies": copies_arr,
		"speedup": {
			"secondsPerGem": maxi(1, int(sp.get("secondsPerGem", 600))),
			"minGems": maxi(1, int(sp.get("minGems", 1))),
			"maxGems": maxi(1, int(sp.get("maxGems", 24))),
		},
		"openReward": open_rwd,
		"tierRewards": tier_rewards,
	}


func get_chest_reward_for_tier(tier_key: String) -> Dictionary:
	var cfg: Dictionary = get_chests_config()
	var tr: Dictionary = cfg.get("tierRewards", {}) as Dictionary
	if tr.get(tier_key, null) is Dictionary:
		return (tr[tier_key] as Dictionary).duplicate()
	return (cfg.get("openReward", { "gold": 120, "gems": 15, "xp": 80 }) as Dictionary).duplicate()


func get_ai_opponent_name() -> String:
	var nm: String = str(_meta_dict().get("aiOpponentName", "Azael · AI Cao Thủ")).strip_edges()
	return nm if nm != "" else "Azael · AI Cao Thủ"


func get_leaderboard_bots() -> Array:
	var raw_lb: Variant = _meta_dict().get("leaderboardBots", null)
	var src: Array = (raw_lb as Array) if (raw_lb is Array and not (raw_lb as Array).is_empty()) else [
		{ "name": "DragonKing VN", "clan": "Viet Nam No.1", "points": 1840, "color": "#FACC15", "role": "vanguard" },
		{ "name": "AetherQueen", "clan": "Thánh Điện Elyndra", "points": 1715, "color": "#C084FC", "role": "mage" },
		{ "name": "ToBi MG", "clan": "Viet Nam No.1", "points": 1590, "color": "#38BDF8", "role": "guardian" },
		{ "name": "KaelFrost99", "clan": "Băng Tộc Hội", "points": 1420, "color": "#60A5FA", "role": "ranger" },
		{ "name": "LyraMain", "clan": "Viet Nam No.1", "points": 1185, "color": "#4ADE80", "role": "support" },
	]
	var default_roles: Array[String] = ["vanguard", "mage", "guardian", "ranger", "support"]
	var out: Array = []
	for idx: int in range(src.size()):
		var item_v: Variant = src[idx]
		if item_v is Dictionary:
			var d: Dictionary = item_v as Dictionary
			out.append({
				"name": str(d.get("name", "Chiến Tướng %d" % (idx + 1))),
				"clan": str(d.get("clan", "Viet Nam No.1")),
				"points": maxi(0, int(d.get("points", 1200))),
				"color": str(d.get("color", "#FACC15")),
				"role": str(d.get("role", default_roles[idx % default_roles.size()])),
			})
	return out


func get_tutorial_config() -> Dictionary:
	var raw_t: Variant = _meta_dict().get("tutorial", null)
	var td: Dictionary = (raw_t as Dictionary) if raw_t is Dictionary else {}
	var rw_raw: Variant = td.get("reward", null)
	var rw: Dictionary = (rw_raw as Dictionary) if rw_raw is Dictionary else {}
	var steps_out: Array[String] = []
	var raw_st: Variant = td.get("steps", null)
	if raw_st is Array and not (raw_st as Array).is_empty():
		for sv: Variant in (raw_st as Array):
			steps_out.append(str(sv))
	if steps_out.is_empty():
		steps_out = [
			"Kéo thẻ tướng Đỡ Đòn (🛡) hoặc Cận Chiến (⚔) thả vào vùng sáng xanh bên trái để chắn đạn Trụ!",
			"Tuyệt vời! Giờ thả thêm tướng Đánh Xa (➤) hoặc Pháp Sư (✦) phía sau để bắn hạ Trụ địch!",
			"Mẹo Đấu Trường: Thả cùng 1 tướng lên cùng làn để Hợp Nhất 2★ → 3★ bùng nổ sức mạnh!",
			"Khi Lõi Cộng Hưởng góc phải đạt 100%, nhấn chồng bài xanh để phóng Sóng Xung Kích toàn làn!",
		]
	return {
		"enabled": bool(td.get("enabled", true)),
		"reward": {
			"gold": maxi(0, int(rw.get("gold", 200))),
			"gems": maxi(0, int(rw.get("gems", 10))),
			"xp": maxi(0, int(rw.get("xp", 100))),
		},
		"steps": steps_out,
	}


func get_forge_config() -> Dictionary:
	var raw_f: Variant = _meta_dict().get("forge", null)
	var fg: Dictionary = (raw_f as Dictionary) if raw_f is Dictionary else {}
	var deals: Array = []
	if fg.get("dailyDeals", null) is Array and not (fg["dailyDeals"] as Array).is_empty():
		deals = (fg["dailyDeals"] as Array).duplicate(true)
	else:
		deals = [
			{ "heroId": "lyra", "goldCost": 200, "xpGain": 60 },
			{ "heroId": "solan", "goldCost": 600, "xpGain": 60 },
			{ "heroId": "vesper", "goldCost": 1200, "xpGain": 60 },
		]
	return {
		"maxLevel": maxi(1, int(fg.get("maxLevel", 20))),
		"levelStatGrowth": maxf(0.0, float(fg.get("levelStatGrowth", 0.05))),
		"costPerMana": maxi(0, int(fg.get("costPerMana", 300))),
		"costPerLevel": maxi(0, int(fg.get("costPerLevel", 150))),
		"xpPerMana": maxi(0, int(fg.get("xpPerMana", 50))),
		"dailyDeals": deals,
	}


func get_meta_presets() -> Array[Dictionary]:
	var meta_presets: Variant = _meta_dict().get("deckPresets", null)
	if meta_presets is Array and not (meta_presets as Array).is_empty():
		var out: Array[Dictionary] = []
		for item: Variant in (meta_presets as Array):
			if item is Dictionary:
				out.append((item as Dictionary).duplicate(true))
		if not out.is_empty():
			return out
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
	var init_arr: Array = get_chests_config().get("initialUnlockSeconds", [6852, 10800, 14400]) as Array
	if not (save_data.get("chestUnlockRemainingSec", null) is Array):
		save_data["chestUnlockRemainingSec"] = init_arr.duplicate()
	var arr: Array = save_data["chestUnlockRemainingSec"] as Array
	while arr.size() < 3:
		arr.append(int(init_arr[mini(arr.size(), init_arr.size() - 1)]))
	return maxi(0, int(arr[clampi(slot_idx, 0, 2)]))


func set_chest_remaining(slot_idx: int, seconds: int, persist: bool = false) -> void:
	var init_arr: Array = get_chests_config().get("initialUnlockSeconds", [6852, 10800, 14400]) as Array
	if not (save_data.get("chestUnlockRemainingSec", null) is Array):
		save_data["chestUnlockRemainingSec"] = init_arr.duplicate()
	var arr: Array = save_data["chestUnlockRemainingSec"] as Array
	while arr.size() < 3:
		arr.append(int(init_arr[mini(arr.size(), init_arr.size() - 1)]))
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
	var mr: Dictionary = get_match_rewards_config()
	var sp: Dictionary = get_starter_profile()
	if winner_side == 0:
		var win_r: Dictionary = mr["win"] as Dictionary
		save_data["wins"] = int(save_data.get("wins", 0)) + 1
		save_data["victoryCrowns"] = maxi(0, int(save_data.get("victoryCrowns", 1)) + 1)
		save_data["rankPoints"] = maxi(0, int(save_data.get("rankPoints", int(sp["rankPoints"]))) + int(win_r.get("rankPoints", 28)))
		save_data["gold"] = int(save_data.get("gold", int(sp["gold"]))) + int(win_r.get("gold", 150))
		save_data["gems"] = int(save_data.get("gems", int(sp["gems"]))) + int(win_r.get("gems", 15))
		save_data["xp"] = int(save_data.get("xp", int(sp["xp"]))) + int(win_r.get("xp", 120))
		var ev_m: Dictionary = _ensure_event_progress()
		ev_m["wins"] = int(ev_m.get("wins", 0)) + 1
	else:
		var loss_r: Dictionary = mr["loss"] as Dictionary
		save_data["losses"] = int(save_data.get("losses", 0)) + 1
		save_data["rankPoints"] = maxi(0, int(save_data.get("rankPoints", int(sp["rankPoints"]))) - int(loss_r.get("rankPoints", 16)))
		save_data["gold"] = int(save_data.get("gold", int(sp["gold"]))) + int(loss_r.get("gold", 45))
		save_data["gems"] = int(save_data.get("gems", int(sp["gems"]))) + int(loss_r.get("gems", 0))
		save_data["xp"] = int(save_data.get("xp", int(sp["xp"]))) + int(loss_r.get("xp", 40))
	_bank_vault_from_match(winner_side == 0)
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


func get_card_copies(hero_id: String) -> int:
	var cp_map: Dictionary = save_data.get("cardCopies", {}) as Dictionary
	return maxi(0, int(cp_map.get(hero_id, 0)))


func add_card_copies(copies_by_hero: Dictionary) -> void:
	if not (save_data.get("cardCopies", null) is Dictionary):
		save_data["cardCopies"] = {}
	var cp_map: Dictionary = save_data["cardCopies"] as Dictionary
	var any_added: bool = false
	for k_var: Variant in copies_by_hero.keys():
		var hid: String = str(k_var)
		var delta: int = int(copies_by_hero[k_var])
		if hid != "" and delta > 0:
			cp_map[hid] = maxi(0, int(cp_map.get(hid, 0))) + delta
			any_added = true
	if any_added:
		save_to_disk()
		stats_changed.emit()


func _distribute_card_copies(total_copies: int, single_hero: bool = false) -> Dictionary:
	var awarded: Dictionary = {}
	if total_copies <= 0:
		return awarded
	var pool: Array[String] = []
	for cid: String in get_deck():
		if not DrawDeck.is_spell_id(cid) and not pool.has(cid):
			pool.append(cid)
	for fb_id: String in ["solan", "lyra", "seren"]:
		if pool.size() < 3 and not pool.has(fb_id):
			pool.append(fb_id)
	if pool.is_empty():
		return awarded
	if single_hero:
		var chosen: String = pool[randi() % pool.size()]
		awarded[chosen] = total_copies
	else:
		for i: int in range(total_copies):
			var hid: String = pool[i % pool.size()]
			awarded[hid] = int(awarded.get(hid, 0)) + 1
	add_card_copies(awarded)
	return awarded


func get_victory_crown_progress() -> Dictionary:
	var crowns: int = maxi(0, int(save_data.get("victoryCrowns", 1)))
	var target: int = maxi(1, int(get_chests_config().get("victoryCrowns", 8)))
	return {
		"crowns": crowns,
		"target": target,
		"ready": crowns >= target,
	}


func consume_victory_chest() -> bool:
	var prog: Dictionary = get_victory_crown_progress()
	if not bool(prog.get("ready", false)):
		return false
	save_data["victoryCrowns"] = maxi(0, int(prog["crowns"]) - int(prog["target"]))
	save_to_disk()
	stats_changed.emit()
	return true


func _ensure_vault_save() -> Dictionary:
	if not (save_data.get("vault", null) is Dictionary):
		save_data["vault"] = {
			"tier": 1,
			"gold": 480,
			"xp": 160,
			"fillPoints": 40,
			"crackedCount": 0,
		}
	return save_data["vault"] as Dictionary


func _bank_vault_from_match(won: bool) -> void:
	var cfg: Dictionary = get_vault_config()
	if not bool(cfg.get("enabled", true)):
		return
	var v: Dictionary = _ensure_vault_save()
	var tier: int = clampi(int(v.get("tier", 1)), 1, int(cfg["maxTier"]))
	var cap_gold: int = int(cfg["baseCapacityGold"]) + (tier - 1) * int(cfg["goldCapacityPerTier"])
	var cap_xp: int = int(cfg["baseCapacityXp"]) + (tier - 1) * int(cfg["xpCapacityPerTier"])
	var bank: Dictionary = (cfg["bankPerWin"] if won else cfg["bankPerLoss"]) as Dictionary
	v["gold"] = mini(cap_gold, maxi(0, int(v.get("gold", 0))) + int(bank.get("gold", 0)))
	v["xp"] = mini(cap_xp, maxi(0, int(v.get("xp", 0))) + int(bank.get("xp", 0)))
	v["fillPoints"] = clampi(int(v.get("fillPoints", 0)) + int(bank.get("fillPoints", 0)), 0, 100)


func get_vault_state() -> Dictionary:
	var cfg: Dictionary = get_vault_config()
	var v: Dictionary = _ensure_vault_save()
	var tier: int = clampi(int(v.get("tier", 1)), 1, int(cfg["maxTier"]))
	var cap_gold: int = int(cfg["baseCapacityGold"]) + (tier - 1) * int(cfg["goldCapacityPerTier"])
	var cap_xp: int = int(cfg["baseCapacityXp"]) + (tier - 1) * int(cfg["xpCapacityPerTier"])
	var banked_gold: int = clampi(int(v.get("gold", 0)), 0, cap_gold)
	var banked_xp: int = clampi(int(v.get("xp", 0)), 0, cap_xp)
	var fill_pts: int = clampi(int(v.get("fillPoints", 0)), 0, 100)
	var fill_ratio: float = clampf(float(fill_pts) / 100.0, 0.0, 1.0)
	var gem_cost: int = int(cfg["baseGemCost"]) + (tier - 1) * int(cfg["gemCostPerTier"])
	var min_ratio: float = float(cfg["minCrackRatio"])
	var crackable: bool = bool(cfg["enabled"]) and fill_ratio >= min_ratio and (banked_gold > 0 or banked_xp > 0)
	return {
		"enabled": bool(cfg["enabled"]),
		"title": str(cfg["title"]),
		"tier": tier,
		"maxTier": int(cfg["maxTier"]),
		"gold": banked_gold,
		"xp": banked_xp,
		"fillPoints": fill_pts,
		"capacityGold": cap_gold,
		"capacityXp": cap_xp,
		"fillRatio": fill_ratio,
		"fillPercent": int(round(fill_ratio * 100.0)),
		"gemCost": gem_cost,
		"bonusCardCopies": int(cfg["bonusCardCopies"]),
		"minCrackRatio": min_ratio,
		"crackable": crackable,
		"canCrack": crackable,
		"crackedCount": maxi(0, int(v.get("crackedCount", 0))),
	}


func crack_vault() -> Dictionary:
	var vst: Dictionary = get_vault_state()
	if not bool(vst.get("crackable", false)):
		return {}
	var gem_cost: int = int(vst.get("gemCost", 120))
	var cur_gems: int = int(save_data.get("gems", 0))
	if cur_gems < gem_cost:
		return {}
	var cfg: Dictionary = get_vault_config()
	var v: Dictionary = _ensure_vault_save()
	var banked_gold: int = int(vst["gold"])
	var banked_xp: int = int(vst["xp"])
	var bonus_copies: int = int(vst["bonusCardCopies"])
	var new_tier: int = mini(int(cfg["maxTier"]), int(vst["tier"]) + 1)
	save_data["gems"] = cur_gems - gem_cost
	save_data["gold"] = maxi(0, int(save_data.get("gold", 0)) + banked_gold)
	save_data["xp"] = maxi(0, int(save_data.get("xp", 0)) + banked_xp)
	v["tier"] = new_tier
	v["gold"] = 0
	v["xp"] = 0
	v["fillPoints"] = 0
	v["crackedCount"] = maxi(0, int(v.get("crackedCount", 0))) + 1
	var awarded_copies: Dictionary = _distribute_card_copies(bonus_copies, false)
	save_to_disk()
	stats_changed.emit()
	return {
		"gold": banked_gold,
		"xp": banked_xp,
		"gemCost": gem_cost,
		"copies": awarded_copies,
		"totalCopies": bonus_copies,
		"newTier": new_tier,
	}


func _ensure_clan_save() -> Dictionary:
	if not (save_data.get("clan", null) is Dictionary):
		save_data["clan"] = {
			"messages": [],
			"lastRequestUnix": 0,
			"lastDonateUnix": 0,
		}
	var c: Dictionary = save_data["clan"] as Dictionary
	if not (c.get("messages", null) is Array):
		c["messages"] = []
	if not c.has("lastDonateUnix"):
		c["lastDonateUnix"] = 0
	return c


func _count_total_spare_copies() -> int:
	var cp_map: Dictionary = save_data.get("cardCopies", {}) as Dictionary
	var total: int = 0
	for k_var: Variant in cp_map.keys():
		var hid: String = str(k_var)
		if hid != "" and not DrawDeck.is_spell_id(hid):
			total += maxi(0, int(cp_map[k_var]))
	return total


func get_clan_state() -> Dictionary:
	var cfg: Dictionary = get_clan_config()
	var c: Dictionary = _ensure_clan_save()
	var now_u: int = int(Time.get_unix_time_from_system())
	var last_u: int = maxi(0, int(c.get("lastRequestUnix", 0)))
	var cd_sec: int = maxi(1, int(cfg["requestCooldownSec"]))
	var rem_sec: int = 0
	if last_u > 0:
		rem_sec = maxi(0, cd_sec - maxi(0, now_u - last_u))
	var last_donate_u: int = maxi(0, int(c.get("lastDonateUnix", 0)))
	var donate_cd_sec: int = mini(3600, cd_sec)
	var donate_rem_sec: int = 0
	if last_donate_u > 0:
		donate_rem_sec = maxi(0, donate_cd_sec - maxi(0, now_u - last_donate_u))
	var spare_total: int = _count_total_spare_copies()
	var merged: Array = []
	for mv: Variant in (c["messages"] as Array):
		if mv is Dictionary:
			merged.append((mv as Dictionary).duplicate(true))
	for sv: Variant in (cfg["seedMessages"] as Array):
		if sv is Dictionary:
			merged.append((sv as Dictionary).duplicate(true))
	return {
		"name": str(cfg["defaultName"]),
		"tag": str(cfg["tag"]),
		"description": str(cfg["description"]),
		"memberCount": int(cfg["memberCount"]),
		"maxMembers": int(cfg["maxMembers"]),
		"minRankPoints": int(cfg["minRankPoints"]),
		"requestCooldownSec": cd_sec,
		"requestCardCopies": int(cfg["requestCardCopies"]),
		"requestXpBonus": int(cfg["requestXpBonus"]),
		"donateGoldReward": int(cfg["donateGoldReward"]),
		"donateXpReward": int(cfg["donateXpReward"]),
		"lastRequestUnix": last_u,
		"cooldownRemainingSec": rem_sec,
		"canRequest": rem_sec == 0,
		"spareCopiesTotal": spare_total,
		"donateCooldownRemainingSec": donate_rem_sec,
		"canDonate": spare_total > 0 or donate_rem_sec == 0,
		"messages": merged,
	}


func post_clan_chat(text: String) -> bool:
	var clean: String = text.strip_edges().substr(0, 140)
	if clean == "":
		return false
	var c: Dictionary = _ensure_clan_save()
	var msgs: Array = c["messages"] as Array
	msgs.push_front({
		"sender": str(save_data.get("playerName", get_default_player_name())),
		"role": "Thành Viên",
		"text": clean,
		"color": "#FFFFFF",
		"timeLabel": "Vừa xong",
	})
	while msgs.size() > 12:
		msgs.pop_back()
	save_to_disk()
	return true


func request_clan_card(hero_id: String) -> Dictionary:
	if hero_id == "":
		return {}
	var st: Dictionary = get_clan_state()
	if not bool(st.get("canRequest", false)):
		return {}
	var cfg: Dictionary = get_clan_config()
	var copies: int = int(cfg["requestCardCopies"])
	var xp_bonus: int = int(cfg["requestXpBonus"])
	var cd_sec: int = int(cfg["requestCooldownSec"])
	var c: Dictionary = _ensure_clan_save()
	c["lastRequestUnix"] = int(Time.get_unix_time_from_system())
	var h_info: Dictionary = GameData.get_hero(hero_id) if GameData != null else {}
	var h_name: String = str(h_info.get("name", hero_id))
	var msgs: Array = c["messages"] as Array
	msgs.push_front({
		"sender": str(save_data.get("playerName", get_default_player_name())),
		"role": "Thành Viên",
		"text": "Đã xin & nhận +%d mảnh %s từ kho bang hội!" % [copies, h_name],
		"color": "#4ADE80",
		"timeLabel": "Vừa xong",
	})
	while msgs.size() > 12:
		msgs.pop_back()
	save_data["xp"] = maxi(0, int(save_data.get("xp", 0)) + xp_bonus)
	add_card_copies({ hero_id: copies })
	save_to_disk()
	stats_changed.emit()
	return {
		"heroId": hero_id,
		"copies": copies,
		"xp": xp_bonus,
		"cooldownSec": cd_sec,
	}


func donate_clan_card() -> Dictionary:
	var cfg: Dictionary = get_clan_config()
	var gold_rwd: int = maxi(0, int(cfg.get("donateGoldReward", 25)))
	var xp_rwd: int = maxi(0, int(cfg.get("donateXpReward", 15)))
	var c: Dictionary = _ensure_clan_save()
	if not (save_data.get("cardCopies", null) is Dictionary):
		save_data["cardCopies"] = {}
	var cp_map: Dictionary = save_data["cardCopies"] as Dictionary
	var active_deck: Array[String] = get_deck()

	# Prefer spare hero copies not in active deck first, else highest owned spare copy count
	var chosen_hid: String = ""
	var best_score: int = -1
	for k_var: Variant in cp_map.keys():
		var hid: String = str(k_var)
		var cnt: int = int(cp_map[k_var])
		if hid == "" or DrawDeck.is_spell_id(hid) or cnt <= 0:
			continue
		var non_deck_bonus: int = 0 if active_deck.has(hid) else 10000
		var score: int = non_deck_bonus + cnt
		if score > best_score:
			best_score = score
			chosen_hid = hid

	var msg_text: String = ""
	var kind: String = "card"
	var now_u: int = int(Time.get_unix_time_from_system())
	if chosen_hid != "":
		cp_map[chosen_hid] = maxi(0, int(cp_map.get(chosen_hid, 0)) - 1)
		var h_info: Dictionary = GameData.get_hero(chosen_hid) if GameData != null else {}
		var h_name: String = str(h_info.get("name", chosen_hid))
		msg_text = "Đã quyên góp 1 mảnh %s cho kho bang hội (+%d Vàng, +%d XP)!" % [h_name, gold_rwd, xp_rwd]
	else:
		var cd_sec: int = mini(3600, maxi(1, int(cfg.get("requestCooldownSec", 14400))))
		var last_d: int = maxi(0, int(c.get("lastDonateUnix", 0)))
		if last_d > 0 and maxi(0, now_u - last_d) < cd_sec:
			return {}
		c["lastDonateUnix"] = now_u
		kind = "goodwill"
		msg_text = "Đã quyên góp Tinh Hoa hỗ trợ bang hội (+%d Vàng, +%d XP)!" % [gold_rwd, xp_rwd]

	var msgs: Array = c["messages"] as Array
	msgs.push_front({
		"sender": str(save_data.get("playerName", get_default_player_name())),
		"role": "Thành Viên",
		"text": msg_text,
		"color": "#FACC15",
		"timeLabel": "Vừa xong",
	})
	while msgs.size() > 12:
		msgs.pop_back()
	save_data["gold"] = maxi(0, int(save_data.get("gold", 0)) + gold_rwd)
	save_data["xp"] = maxi(0, int(save_data.get("xp", 0)) + xp_rwd)
	save_to_disk()
	stats_changed.emit()
	return {
		"kind": kind,
		"heroId": chosen_hid,
		"gold": gold_rwd,
		"xp": xp_rwd,
	}


func buy_store_item(item_dict: Dictionary) -> Dictionary:
	var hid: String = str(item_dict.get("heroId", "")).strip_edges()
	var price: int = maxi(0, int(item_dict.get("price", item_dict.get("goldCost", 40))))
	var copies: int = maxi(1, int(item_dict.get("copies", 2)))
	var xp_gain: int = maxi(0, int(item_dict.get("xpGain", copies * 15)))
	var cur_gold: int = int(save_data.get("gold", 0))
	if cur_gold < price:
		return {}
	save_data["gold"] = cur_gold - price
	save_data["xp"] = maxi(0, int(save_data.get("xp", 0)) + xp_gain)
	if hid != "" and not DrawDeck.is_spell_id(hid):
		if not (save_data.get("cardCopies", null) is Dictionary):
			save_data["cardCopies"] = {}
		var cp_map: Dictionary = save_data["cardCopies"] as Dictionary
		cp_map[hid] = maxi(0, int(cp_map.get(hid, 0))) + copies
	save_to_disk()
	stats_changed.emit()
	return {
		"heroId": hid,
		"price": price,
		"copies": copies,
		"xp": xp_gain,
	}


func _ensure_event_progress() -> Dictionary:
	var cfg: Dictionary = get_events_config()
	var cur_sid: String = str(cfg.get("seasonId", "elyndra-w1"))
	if not (save_data.get("eventProgress", null) is Dictionary):
		save_data["eventProgress"] = {
			"seasonId": cur_sid,
			"wins": mini(int(save_data.get("wins", 0)), 2),
			"claimed": {},
		}
	var ep: Dictionary = save_data["eventProgress"] as Dictionary
	if str(ep.get("seasonId", "")) != cur_sid:
		ep["seasonId"] = cur_sid
		ep["wins"] = 0
		ep["claimed"] = {}
	if not (ep.get("claimed", null) is Dictionary):
		ep["claimed"] = {}
	return ep


func get_event_progress() -> Dictionary:
	var cfg: Dictionary = get_events_config()
	var ep: Dictionary = _ensure_event_progress()
	var cur_wins: int = maxi(0, int(ep.get("wins", 0)))
	var claimed_map: Dictionary = ep["claimed"] as Dictionary
	var ms_out: Array = []
	for mv: Variant in (cfg["milestones"] as Array):
		var md: Dictionary = (mv as Dictionary).duplicate(true)
		var ms_id: String = str(md.get("id", ""))
		var req_w: int = maxi(1, int(md.get("requiredWins", 1)))
		var is_cl: bool = bool(claimed_map.get(ms_id, false))
		var is_un: bool = cur_wins >= req_w
		md["claimed"] = is_cl
		md["unlocked"] = is_un
		md["claimable"] = is_un and not is_cl
		ms_out.append(md)
	return {
		"seasonId": str(ep.get("seasonId", "")),
		"wins": cur_wins,
		"claimed": claimed_map.duplicate(true),
		"milestones": ms_out,
	}


func claimable_event_count() -> int:
	var ep: Dictionary = get_event_progress()
	var cnt: int = 0
	for mv: Variant in (ep["milestones"] as Array):
		if bool((mv as Dictionary).get("claimable", false)):
			cnt += 1
	return cnt


func claim_event_milestone(ms_id: String) -> Dictionary:
	var prog: Dictionary = get_event_progress()
	var ep: Dictionary = _ensure_event_progress()
	for mv: Variant in (prog["milestones"] as Array):
		var md: Dictionary = mv as Dictionary
		if str(md.get("id", "")) == ms_id:
			if not bool(md.get("claimable", false)):
				return {}
			(ep["claimed"] as Dictionary)[ms_id] = true
			var rw: Dictionary = md.get("reward", {}) as Dictionary
			var g: int = maxi(0, int(rw.get("gold", 0)))
			var gm: int = maxi(0, int(rw.get("gems", 0)))
			var xp_v: int = maxi(0, int(rw.get("xp", 0)))
			var cp: int = maxi(0, int(rw.get("cardCopies", 0)))
			var awarded_h: Dictionary = _distribute_card_copies(cp, true)
			add_currency(g, gm, xp_v)
			return {
				"id": ms_id,
				"gold": g,
				"gems": gm,
				"xp": xp_v,
				"cardCopies": cp,
				"awardedHeroes": awarded_h,
			}
	return {}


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
	var max_lv: int = int(get_forge_config().get("maxLevel", 20))
	save_data["gold"] = cur_gold - gold_cost
	save_data["xp"] = int(save_data.get("xp", 2040)) + xp_gain
	var lv_map: Dictionary = save_data.get("cardLevels", {}) as Dictionary
	lv_map[card_id] = mini(max_lv, int(lv_map.get(card_id, 1)) + 1)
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
	var defs: Array[Dictionary] = []
	var meta_quests: Variant = _meta_dict().get("quests", null)
	if meta_quests is Array and not (meta_quests as Array).is_empty():
		for mq_var: Variant in (meta_quests as Array):
			if mq_var is Dictionary:
				defs.append((mq_var as Dictionary).duplicate(true))
	if defs.is_empty():
		defs = [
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
		var q_cat_raw: String = str(q.get("category", "daily"))
		if q_cat_raw == "achievement":
			q["category"] = "achieve"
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


func _campaign_meta() -> Dictionary:
	var c_raw: Variant = _meta_dict().get("campaign", null)
	return (c_raw as Dictionary) if c_raw is Dictionary else {}


func get_campaign_stages() -> Array[Dictionary]:
	var meta_stages: Variant = _campaign_meta().get("stages", null)
	if meta_stages is Array and not (meta_stages as Array).is_empty():
		var out_m: Array[Dictionary] = []
		for st_var: Variant in (meta_stages as Array):
			if st_var is Dictionary:
				out_m.append((st_var as Dictionary).duplicate(true))
		if not out_m.is_empty():
			return out_m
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
			"nightmareStars": [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
			"nightmareCleared": [false, false, false, false, false, false, false, false, false, false],
			"dailyClaimedDay": -1,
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
	if not (prog.get("nightmareStars", null) is Array):
		prog["nightmareStars"] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	var nstars_arr: Array = prog["nightmareStars"] as Array
	while nstars_arr.size() < 10:
		nstars_arr.append(0)
	if not (prog.get("nightmareCleared", null) is Array):
		prog["nightmareCleared"] = [false, false, false, false, false, false, false, false, false, false]
	var ncleared_arr: Array = prog["nightmareCleared"] as Array
	while ncleared_arr.size() < 10:
		ncleared_arr.append(false)
	if not prog.has("dailyClaimedDay"):
		prog["dailyClaimedDay"] = -1
	return prog


func current_day_key() -> int:
	if daily_day_override >= 0:
		return daily_day_override
	return int(Time.get_unix_time_from_system() / 86400.0)


func get_daily_challenge(day_key: int = -1) -> Dictionary:
	var eff_day: int = day_key if day_key >= 0 else current_day_key()
	var prog: Dictionary = campaign_progress()
	var c_meta: Dictionary = _campaign_meta()
	var daily_raw: Variant = c_meta.get("daily", null)
	var daily_cfg: Dictionary = (daily_raw as Dictionary) if daily_raw is Dictionary else {}
	var mods_pool: Array[Dictionary] = []
	var raw_mods: Variant = daily_cfg.get("modifiers", null)
	if raw_mods is Array and (raw_mods as Array).size() >= 2:
		for mv: Variant in (raw_mods as Array):
			if mv is Dictionary:
				mods_pool.append((mv as Dictionary).duplicate(true))
	if mods_pool.size() < 2:
		mods_pool = DAILY_MODIFIERS.duplicate(true)
	var rwd_raw: Variant = daily_cfg.get("rewards", null)
	var d_rwd_cfg: Dictionary = (rwd_raw as Dictionary) if rwd_raw is Dictionary else {}
	var d_rwd: Dictionary = {
		"gold": int(d_rwd_cfg.get("gold", 300)),
		"gems": int(d_rwd_cfg.get("gems", 40)),
		"xp": int(d_rwd_cfg.get("xp", 150)),
	}
	var stages_cnt: int = maxi(1, get_campaign_stages().size())
	var unlocked_cnt: int = clampi(int(prog.get("unlocked", 1)), 1, stages_cnt)
	var st_idx: int = eff_day % mini(stages_cnt, unlocked_cnt)
	var mod_cnt: int = mods_pool.size()
	var idx1: int = (eff_day * 7) % mod_cnt
	var idx2: int = (eff_day * 7 + 1 + (eff_day % 5)) % mod_cnt
	if idx2 == idx1:
		idx2 = (idx2 + 1) % mod_cnt
	var mods: Array[Dictionary] = [mods_pool[idx1].duplicate(), mods_pool[idx2].duplicate()]
	var claimed: bool = (int(prog.get("dailyClaimedDay", -1)) == eff_day)
	return {
		"dayKey": eff_day,
		"stage": st_idx,
		"modifiers": mods,
		"rewards": d_rwd,
		"claimed": claimed,
	}


func daily_available() -> bool:
	return not bool(get_daily_challenge().get("claimed", false))


func _transform_campaign_stage(base: Dictionary, mode: String) -> Dictionary:
	if base.is_empty():
		return {}
	var out: Dictionary = base.duplicate(true)
	out["mode"] = mode
	out["modifiers"] = []
	out["isNightmare"] = false
	if mode == "nightmare":
		var nm_raw: Variant = _campaign_meta().get("nightmare", null)
		var nm: Dictionary = (nm_raw as Dictionary) if nm_raw is Dictionary else {}
		out["bossHpMult"] = float(out.get("bossHpMult", 2.5)) * float(nm.get("bossHpMult", 1.6))
		out["bossAtkMult"] = float(out.get("bossAtkMult", 1.2)) * float(nm.get("bossAtkMult", 1.35))
		out["towerHpMult"] = float(out.get("towerHpMult", 1.0)) * float(nm.get("towerHpMult", 1.25))
		out["difficulty"] = str(nm.get("difficulty", "hard"))
		out["bossStar"] = int(nm.get("bossStar", 3))
		out["isNightmare"] = true
		var ph: Array = (out.get("phases", []) as Array).duplicate(true)
		var ep_raw: Variant = nm.get("extraPhase", null)
		var ep: Dictionary = (ep_raw as Dictionary).duplicate(true) if ep_raw is Dictionary else { "atHpRatio": 0.15, "kind": "shockwave", "label": "Ác Mộng Bùng Phát" }
		ph.append(ep)
		out["phases"] = ph
		var rm_raw: Variant = nm.get("rewardMult", null)
		var rm: Dictionary = (rm_raw as Dictionary) if rm_raw is Dictionary else {}
		var rwd_n: Dictionary = (out.get("rewards", {}) as Dictionary).duplicate()
		rwd_n["gold"] = int(round(float(rwd_n.get("gold", 0)) * float(rm.get("gold", 1.0))))
		rwd_n["gems"] = int(round(float(rwd_n.get("gems", 0)) * float(rm.get("gems", 1.5))))
		rwd_n["xp"] = int(round(float(rwd_n.get("xp", 0)) * float(rm.get("xp", 1.2))))
		out["rewards"] = rwd_n
	elif mode == "daily":
		var dc: Dictionary = get_daily_challenge()
		out["modifiers"] = (dc.get("modifiers", []) as Array).duplicate(true)
		out["rewards"] = (dc.get("rewards", { "gold": 300, "gems": 40, "xp": 150 }) as Dictionary).duplicate(true)
	return out


func get_active_campaign_stage() -> Dictionary:
	return _transform_campaign_stage(get_campaign_stage(campaign_stage), campaign_mode)


func start_campaign_stage(idx: int, mode: String = "normal") -> bool:
	if idx < 0 or idx >= 10:
		return false
	var prog: Dictionary = campaign_progress()
	match mode:
		"normal":
			if idx >= int(prog.get("unlocked", 1)):
				return false
		"nightmare":
			var clr_arr: Array = prog.get("cleared", []) as Array
			if idx >= clr_arr.size() or not bool(clr_arr[idx]):
				return false
		"daily":
			var dc: Dictionary = get_daily_challenge()
			if idx != int(dc.get("stage", -1)):
				return false
		_:
			return false
	var base: Dictionary = get_campaign_stage(idx)
	if base.is_empty():
		return false
	campaign_stage = idx
	campaign_mode = mode
	var active_st: Dictionary = get_active_campaign_stage()
	sandbox_mode = false
	pending_player_deck = get_deck()
	var e_deck: Array[String] = []
	for c_var: Variant in (active_st.get("enemyDeck", []) as Array):
		e_deck.append(str(c_var))
	pending_enemy_deck = e_deck
	match_seed = (maxi(1, match_seed) + 1 + idx * 97) & 0x7FFFFFFF
	active_battle = null
	return true


func end_campaign_run() -> void:
	if active_battle != null and campaign_stage >= 0:
		active_battle = null
	campaign_stage = -1
	campaign_mode = "normal"


func effective_difficulty() -> String:
	if campaign_stage >= 0:
		var stage: Dictionary = get_active_campaign_stage()
		if not stage.is_empty():
			return str(stage.get("difficulty", match_difficulty))
	return match_difficulty


func record_campaign_result(idx: int, won: bool, core_ratio: float) -> Dictionary:
	var active_stage: Dictionary = _transform_campaign_stage(get_campaign_stage(idx), campaign_mode)
	var prog: Dictionary = campaign_progress()
	var c_meta: Dictionary = _campaign_meta()
	var th_raw: Variant = c_meta.get("starThresholds", null)
	var star_thresholds: Array = (th_raw as Array) if (th_raw is Array and not (th_raw as Array).is_empty()) else [0.5, 0.9]
	var repeat_ratio: float = clampf(float(c_meta.get("repeatRewardRatio", 0.3)), 0.0, 1.0)
	var stars: int = 0
	if won:
		stars = 1
		for th_v: Variant in star_thresholds:
			if core_ratio >= float(th_v):
				stars += 1
		stars = clampi(stars, 1, 3)
	var cur_unlocked: int = clampi(int(prog.get("unlocked", 1)), 1, 10)
	var next_unlocked: int = cur_unlocked
	var best: int = 0
	var first_clear: bool = false
	var base_rwd: Dictionary = active_stage.get("rewards", { "gold": 0, "gems": 0, "xp": 0 }) as Dictionary
	var rwd: Dictionary = { "gold": 0, "gems": 0, "xp": 0 }

	if campaign_mode == "nightmare":
		var n_stars: Array = prog["nightmareStars"] as Array
		var n_cleared: Array = prog["nightmareCleared"] as Array
		var prev_best_n: int = int(n_stars[idx]) if (idx >= 0 and idx < n_stars.size()) else 0
		best = maxi(prev_best_n, stars)
		var prev_clr_n: bool = bool(n_cleared[idx]) if (idx >= 0 and idx < n_cleared.size()) else false
		first_clear = won and not prev_clr_n
		if idx >= 0 and idx < 10:
			n_stars[idx] = best
			if won:
				n_cleared[idx] = true
		if won:
			var mult_n: float = 1.0 if first_clear else repeat_ratio
			rwd = {
				"gold": int(round(float(base_rwd.get("gold", 0)) * mult_n)),
				"gems": int(round(float(base_rwd.get("gems", 0)) * mult_n)),
				"xp": int(round(float(base_rwd.get("xp", 0)) * mult_n)),
			}
			add_currency(int(rwd["gold"]), int(rwd["gems"]), int(rwd["xp"]))
	elif campaign_mode == "daily":
		var cur_day: int = current_day_key()
		var already_claimed: bool = (int(prog.get("dailyClaimedDay", -1)) == cur_day)
		best = stars
		if won and not already_claimed:
			first_clear = true
			prog["dailyClaimedDay"] = cur_day
			rwd = {
				"gold": int(base_rwd.get("gold", 300)),
				"gems": int(base_rwd.get("gems", 40)),
				"xp": int(base_rwd.get("xp", 150)),
			}
			add_currency(int(rwd["gold"]), int(rwd["gems"]), int(rwd["xp"]))
	else:
		var stars_arr: Array = prog["stars"] as Array
		var cleared_arr: Array = prog["cleared"] as Array
		var prev_best: int = int(stars_arr[idx]) if (idx >= 0 and idx < stars_arr.size()) else 0
		best = maxi(prev_best, stars)
		var prev_cleared: bool = bool(cleared_arr[idx]) if (idx >= 0 and idx < cleared_arr.size()) else false
		first_clear = won and not prev_cleared
		if idx >= 0 and idx < 10:
			stars_arr[idx] = best
			if won:
				cleared_arr[idx] = true
		next_unlocked = maxi(cur_unlocked, mini(10, idx + 2)) if won else cur_unlocked
		prog["unlocked"] = next_unlocked
		if won:
			var mult: float = 1.0 if first_clear else repeat_ratio
			rwd = {
				"gold": int(round(float(base_rwd.get("gold", 0)) * mult)),
				"gems": int(round(float(base_rwd.get("gems", 0)) * mult)),
				"xp": int(round(float(base_rwd.get("xp", 0)) * mult)),
			}
			add_currency(int(rwd["gold"]), int(rwd["gems"]), int(rwd["xp"]))

	if won:
		save_data["victoryCrowns"] = maxi(0, int(save_data.get("victoryCrowns", 1)) + 1)
		var ev_c: Dictionary = _ensure_event_progress()
		ev_c["wins"] = int(ev_c.get("wins", 0)) + 1
	_bank_vault_from_match(won)
	var res: Dictionary = {
		"stage": idx,
		"mode": campaign_mode,
		"modifiers": (active_stage.get("modifiers", []) as Array).duplicate(true),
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
	daily_day_override = 20426
	save_data["campaign"] = {
		"unlocked": 6,
		"stars": [3, 3, 2, 3, 1, 0, 0, 0, 0, 0],
		"cleared": [true, true, true, true, true, false, false, false, false, false],
		"nightmareStars": [2, 1, 0, 0, 0, 0, 0, 0, 0, 0],
		"nightmareCleared": [true, true, false, false, false, false, false, false, false, false],
		"dailyClaimedDay": -1,
	}


