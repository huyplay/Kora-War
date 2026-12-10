class_name PvpClientNode
extends Node
## Real-time authoritative Online PvP client speaking the exact Kora War REST/JSON protocol
## (/api/player, /api/pvp/create, /api/pvp/join, /api/pvp/state, /api/pvp/command, /api/pvp/reaction, /api/pvp/leave).

signal health_checked(online: bool)
signal room_updated(packet: Dictionary)
signal state_received(state: Dictionary, packet: Dictionary)
signal reaction_received(side: int, reaction_id: String)
signal pvp_error(msg: String)
signal room_closed

var persist_to_session: bool = true
var base_url: String = "http://127.0.0.1:8787"
var token: String = ""
var server_online: bool = false

var room_code: String = ""
var packet: Dictionary = {}
var latest_state: Dictionary = {}
var _version: int = -1
var _last_reaction_id: int = 0
var _poll_accum: float = 0.0
var _polling_inflight: bool = false
var _cmd_seq: int = 0

var _poll_http: HTTPRequest = null


func _ready() -> void:
	var sess: Node = get_node_or_null("/root/Session")
	if persist_to_session and sess != null:
		var sd: Dictionary = sess.get("save_data") as Dictionary
		token = str(sd.get("pvpToken", ""))
		var cfg_url: String = str((sess.call("get_settings") as Dictionary).get("serverUrl", "http://127.0.0.1:8787")).strip_edges()
		if cfg_url != "":
			base_url = cfg_url.trim_suffix("/")
	_poll_http = HTTPRequest.new()
	_poll_http.name = "PollHTTP"
	_poll_http.timeout = 6.0
	add_child(_poll_http)
	_poll_http.request_completed.connect(_on_poll_completed)


func _process(delta: float) -> void:
	if room_code == "" or _polling_inflight:
		return
	var qa_node: Node = get_node_or_null("/root/QA")
	if qa_node != null and bool(qa_node.get("active")):
		return
	_poll_accum += delta
	var interval: float = 0.12 if server_online else 1.0
	if _poll_accum >= interval:
		_poll_accum = 0.0
		_trigger_poll()


func is_room_active() -> bool:
	return room_code != "" and not packet.is_empty()


func is_waiting_for_opponent() -> bool:
	return is_room_active() and bool(packet.get("waiting", true))


func _next_cmd_id() -> String:
	_cmd_seq += 1
	return "gd-%d-%d-%d" % [Time.get_ticks_usec(), randi() & 0xFFFFF, _cmd_seq]


func _headers() -> PackedStringArray:
	var h: PackedStringArray = PackedStringArray([
		"Content-Type: application/json",
		"X-Kora-Request: 1",
	])
	if token != "":
		h.append("Cookie: kw_player=%s" % token)
	return h


func _extract_cookie(resp_headers: PackedStringArray) -> void:
	for hdr: String in resp_headers:
		if hdr.to_lower().begins_with("set-cookie:"):
			var raw: String = hdr.substr(11).strip_edges()
			for part: String in raw.split(";"):
				var kv: PackedStringArray = part.strip_edges().split("=", false, 1)
				if kv.size() == 2 and kv[0] == "kw_player" and kv[1] != "":
					token = kv[1]
					var sess2: Node = get_node_or_null("/root/Session")
					if persist_to_session and sess2 != null:
						(sess2.get("save_data") as Dictionary)["pvpToken"] = token
						sess2.call("save_to_disk")


func _request_json(path: String, method: HTTPClient.Method = HTTPClient.METHOD_GET, payload: Variant = null) -> Dictionary:
	var req: HTTPRequest = HTTPRequest.new()
	req.timeout = 8.0
	add_child(req)
	var body_str: String = "" if payload == null else JSON.stringify(payload)
	var err: Error = req.request(base_url + path, _headers(), method, body_str)
	if err != OK:
		req.queue_free()
		return { "_http_error": "Không thể khởi tạo kết nối HTTP (%d)." % int(err), "_status": 0 }
	var res: Array = await req.request_completed
	req.queue_free()
	var result_code: int = int(res[0])
	var status: int = int(res[1])
	var r_headers: PackedStringArray = res[2] as PackedStringArray
	var r_body: PackedByteArray = res[3] as PackedByteArray
	_extract_cookie(r_headers)
	if result_code != HTTPRequest.RESULT_SUCCESS:
		server_online = false
		return { "_http_error": "Không kết nối được máy chủ PvP (%s)." % base_url, "_status": status }
	server_online = true
	var parsed: Variant = JSON.parse_string(r_body.get_string_from_utf8())
	if parsed is Dictionary:
		var d: Dictionary = (parsed as Dictionary).duplicate(true)
		d["_status"] = status
		return d
	return { "_status": status }


func check_health() -> bool:
	var d: Dictionary = await _request_json("/api/health", HTTPClient.METHOD_GET)
	var ok: bool = int(d.get("_status", 0)) == 200 and bool(d.get("ok", false))
	server_online = ok
	health_checked.emit(ok)
	return ok


func ensure_player() -> bool:
	var d: Dictionary = await _request_json("/api/player", HTTPClient.METHOD_POST, {})
	var st: int = int(d.get("_status", 0))
	return st == 200 and token != ""


static func build_loadout_payload(cards: Array, code_opt: String = "", room_mode: String = "custom") -> Dictionary:
	var clean_cards: Array[String] = []
	var heroes: Array[String] = []
	var spells: Array[String] = []
	for c_var: Variant in cards:
		var cid: String = str(c_var)
		clean_cards.append(cid)
		if DrawDeck.is_spell_id(cid):
			if not spells.has(cid):
				spells.append(cid)
		else:
			if not heroes.has(cid):
				heroes.append(cid)
	var use_mode: String = "draft" if room_mode == "draft" else "custom"
	var out: Dictionary = {
		"deck": [] if use_mode == "draft" else heroes,
		"spells": spells,
		"mode": use_mode,
		"ruleset": "arena-v2",
	}
	if use_mode != "draft":
		out["cards"] = clean_cards
	if code_opt != "":
		out["code"] = code_opt.strip_edges().to_upper()
	return out


func create_room(cards: Array, room_mode: String = "custom") -> Dictionary:
	if not await ensure_player():
		var msg: String = "Không kết nối được máy chủ PvP (%s)." % base_url
		pvp_error.emit(msg)
		return { "error": msg }
	# Leave any stale previous room cleanly first
	var cur: Dictionary = await _request_json("/api/pvp/current", HTTPClient.METHOD_GET)
	if cur.has("code") and str(cur.get("code", "")) != "":
		await _request_json("/api/pvp/leave", HTTPClient.METHOD_POST, { "code": str(cur["code"]) })
	_reset_local_room()
	var res: Dictionary = await _request_json("/api/pvp/create", HTTPClient.METHOD_POST, build_loadout_payload(cards, "", room_mode))
	if int(res.get("_status", 0)) >= 400 or res.has("_http_error"):
		var err_s: String = str(res.get("error", res.get("_http_error", "Tạo phòng thất bại.")))
		pvp_error.emit(err_s)
		return { "error": err_s }
	_accept_packet(res)
	return res


func join_room(code_in: String, cards: Array, room_mode: String = "custom") -> Dictionary:
	var clean_code: String = code_in.strip_edges().to_upper()
	if clean_code == "":
		return { "error": "Vui lòng nhập mã phòng." }
	if not await ensure_player():
		var msg: String = "Không kết nối được máy chủ PvP (%s)." % base_url
		pvp_error.emit(msg)
		return { "error": msg }
	_reset_local_room()
	var res: Dictionary = await _request_json("/api/pvp/join", HTTPClient.METHOD_POST, build_loadout_payload(cards, clean_code, room_mode))
	if int(res.get("_status", 0)) >= 400 or res.has("_http_error"):
		var err_s: String = str(res.get("error", res.get("_http_error", "Vào phòng thất bại.")))
		pvp_error.emit(err_s)
		return { "error": err_s }
	_accept_packet(res)
	return res


func send_draft_bans(hero_ids: Array) -> String:
	if room_code == "":
		return "Chưa có phòng PvP."
	var clean_h: Array[String] = []
	for h: Variant in hero_ids:
		clean_h.append(str(h))
	var body: Dictionary = {
		"code": room_code,
		"action": "ban",
		"heroes": clean_h,
	}
	var res: Dictionary = await _request_json("/api/pvp/draft", HTTPClient.METHOD_POST, body)
	if int(res.get("_status", 0)) >= 400 or res.has("_http_error"):
		return str(res.get("error", res.get("_http_error", "Lỗi gửi lượt cấm.")))
	_accept_packet(res)
	return str(res.get("error", "")) if res.get("error", null) != null else ""


func send_draft_pick(hero_id: String) -> String:
	if room_code == "":
		return "Chưa có phòng PvP."
	var body: Dictionary = {
		"code": room_code,
		"action": "pick",
		"hero": hero_id,
	}
	var res: Dictionary = await _request_json("/api/pvp/draft", HTTPClient.METHOD_POST, body)
	if int(res.get("_status", 0)) >= 400 or res.has("_http_error"):
		return str(res.get("error", res.get("_http_error", "Lỗi gửi lượt chọn.")))
	_accept_packet(res)
	return str(res.get("error", "")) if res.get("error", null) != null else ""


func poll_once() -> Dictionary:
	if room_code == "":
		return {}
	var res: Dictionary = await _request_json("/api/pvp/state?code=%s" % room_code.uri_encode(), HTTPClient.METHOD_GET)
	if int(res.get("_status", 0)) == 200:
		_accept_packet(res)
	return res


func send_mulligan(swapped_uids: Array) -> String:
	if room_code == "":
		return "Chưa có phòng PvP."
	var clean_uids: Array[int] = []
	for u: Variant in swapped_uids:
		clean_uids.append(int(u))
	var body: Dictionary = {
		"code": room_code,
		"command": {
			"id": _next_cmd_id(),
			"type": "mulligan",
			"cards": clean_uids,
			"lane": 0,
			"x": 0,
		},
	}
	var res: Dictionary = await _request_json("/api/pvp/command", HTTPClient.METHOD_POST, body)
	if int(res.get("_status", 0)) >= 400 or res.has("_http_error"):
		return str(res.get("error", res.get("_http_error", "Lỗi gửi lệnh đổi bài.")))
	_accept_packet(res)
	return str(res.get("error", "")) if res.get("error", null) != null else ""


func send_play(card_id: String, uid: int, lane: int, x: float) -> String:
	if room_code == "":
		return "Chưa có phòng PvP."
	var cmd_type: String = "spell" if DrawDeck.is_spell_id(card_id) else "play"
	var body: Dictionary = {
		"code": room_code,
		"command": {
			"id": _next_cmd_id(),
			"type": cmd_type,
			"card": card_id,
			"cardUid": int(uid),
			"lane": int(lane),
			"x": x,
		},
	}
	var res: Dictionary = await _request_json("/api/pvp/command", HTTPClient.METHOD_POST, body)
	if int(res.get("_status", 0)) >= 400 or res.has("_http_error"):
		return str(res.get("error", res.get("_http_error", "Lỗi gửi lệnh triển khai.")))
	_accept_packet(res)
	return str(res.get("error", "")) if res.get("error", null) != null else ""


func send_pulse(lane: int) -> String:
	if room_code == "":
		return "Chưa có phòng PvP."
	var body: Dictionary = {
		"code": room_code,
		"command": {
			"id": _next_cmd_id(),
			"type": "pulse",
			"lane": int(lane),
			"x": 0,
		},
	}
	var res: Dictionary = await _request_json("/api/pvp/command", HTTPClient.METHOD_POST, body)
	if int(res.get("_status", 0)) >= 400 or res.has("_http_error"):
		return str(res.get("error", res.get("_http_error", "Lỗi gửi lệnh xung kích.")))
	_accept_packet(res)
	return str(res.get("error", "")) if res.get("error", null) != null else ""


func send_reaction(reaction_id: String) -> String:
	if room_code == "":
		return ""
	var body: Dictionary = {
		"code": room_code,
		"command": {
			"id": _next_cmd_id(),
			"reactionId": reaction_id,
		},
	}
	var res: Dictionary = await _request_json("/api/pvp/reaction", HTTPClient.METHOD_POST, body)
	if int(res.get("_status", 0)) == 200:
		_accept_packet(res)
	return str(res.get("error", "")) if res.get("error", null) != null else ""


func leave_room() -> void:
	var old_code: String = room_code
	_reset_local_room()
	if old_code != "":
		await _request_json("/api/pvp/leave", HTTPClient.METHOD_POST, { "code": old_code })
	room_closed.emit()


func _reset_local_room() -> void:
	room_code = ""
	packet = {}
	latest_state = {}
	_version = -1
	_last_reaction_id = 0
	_polling_inflight = false


func _trigger_poll() -> void:
	if room_code == "" or _poll_http == null or _polling_inflight:
		return
	_polling_inflight = true
	var err: Error = _poll_http.request(base_url + "/api/pvp/state?code=" + room_code.uri_encode(), _headers(), HTTPClient.METHOD_GET)
	if err != OK:
		_polling_inflight = false


func _on_poll_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	_polling_inflight = false
	_extract_cookie(headers)
	if result != HTTPRequest.RESULT_SUCCESS:
		server_online = false
		return
	server_online = true
	if response_code == 400 or response_code == 401 or response_code == 404:
		_reset_local_room()
		room_closed.emit()
		return
	if response_code != 200:
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if parsed is Dictionary:
		_accept_packet(parsed as Dictionary)


func _accept_packet(pkt: Dictionary) -> void:
	var c: String = str(pkt.get("code", room_code))
	var v: int = int(pkt.get("version", 0))
	if room_code != "" and c == room_code and v < _version:
		return
	room_code = c
	_version = v
	packet = pkt.duplicate(true)
	room_updated.emit(packet)

	if pkt.get("reactions", null) is Array:
		for r_var: Variant in (pkt["reactions"] as Array):
			var rd: Dictionary = r_var as Dictionary
			var rid: int = int(rd.get("id", 0))
			if rid > _last_reaction_id:
				_last_reaction_id = rid
				reaction_received.emit(int(rd.get("side", 0)), str(rd.get("reactionId", "")))

	if pkt.get("state", null) is Dictionary:
		latest_state = (pkt["state"] as Dictionary).duplicate(true)
		state_received.emit(latest_state, packet)
