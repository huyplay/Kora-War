extends Node
## Audio bus setup (Master, SFX, BGM, Voice) and pooled sound playback.

const BUS_SFX := &"SFX"
const BUS_BGM := &"BGM"
const BUS_VOICE := &"Voice"

var _sfx_cache: Dictionary = {}
var _synth_cache: Dictionary = {}
var _bgm_cache: Dictionary = {}
var _current_bgm: String = ""
var _bgm_base_db: float = -10.0
var _bgm_duck_tw: Tween = null
var _bgm_xfade_tw: Tween = null
var _bgm_intensity: int = 0
var _bgm_player: AudioStreamPlayer
var _bgm_player_alt: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var _max_voices: int = 12
var _last_announce_ms: int = -10000

const ANNOUNCE_MAP := {
	"first_blood": ["Chiến công đầu!", "kill_stinger"],
	"double_kill": ["Hạ gục liên tiếp!", "multikill_rise"],
	"triple_kill": ["Tam sát!", "multikill_rise"],
	"quadra_kill": ["Tứ sát!", "multikill_rise"],
	"penta_kill": ["Huyền thoại!", "star_up_3"],
	"tower_down": ["Đã phá hủy trụ địch!", "banner_horn"],
	"ally_tower_down": ["Trụ đồng minh đã sụp đổ!", "core_hit"],
	"victory": ["Chiến thắng!", "hero_ascend"],
	"defeat": ["Thất bại!", "gate_close"],
	"boss_appear": ["Thủ lĩnh đã xuất hiện!", "vs_slam"],
	"boss_enrage": ["Cảnh báo! Thủ lĩnh cuồng nộ!", "banner_horn"],
	"boss_down": ["Thủ lĩnh đã bị hạ gục!", "rank_up"],
	"mana_double": ["Năng lượng gấp đôi!", "rank_up"],
}


func _ready() -> void:
	_ensure_buses()
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BGMPlayer"
	_bgm_player.bus = BUS_BGM
	add_child(_bgm_player)

	_bgm_player_alt = AudioStreamPlayer.new()
	_bgm_player_alt.name = "BGMPlayerAlt"
	_bgm_player_alt.bus = BUS_BGM
	add_child(_bgm_player_alt)

	_sync_audio_profile()

	if Session != null:
		Session.settings_changed.connect(_apply_volumes)
	if GameData != null and GameData.has_signal("content_reloaded"):
		GameData.content_reloaded.connect(_on_content_reloaded)
	_apply_volumes()


func _exit_tree() -> void:
	shutdown_audio()


func shutdown_audio() -> void:
	if _bgm_duck_tw != null and _bgm_duck_tw.is_valid():
		_bgm_duck_tw.kill()
	_bgm_duck_tw = null
	if _bgm_xfade_tw != null and _bgm_xfade_tw.is_valid():
		_bgm_xfade_tw.kill()
	_bgm_xfade_tw = null
	if _bgm_player != null and is_instance_valid(_bgm_player):
		_bgm_player.stop()
		_bgm_player.stream = null
	if _bgm_player_alt != null and is_instance_valid(_bgm_player_alt):
		_bgm_player_alt.stop()
		_bgm_player_alt.stream = null
	for p: AudioStreamPlayer in _sfx_pool:
		if p != null and is_instance_valid(p):
			p.stop()
			p.stream = null
	if (
		DisplayServer.get_name() != "headless"
		and bool(ProjectSettings.get_setting("audio/general/text_to_speech", false))
		and DisplayServer.tts_is_speaking()
	):
		DisplayServer.tts_stop()
	_current_bgm = ""
	_sfx_cache.clear()
	_synth_cache.clear()
	_bgm_cache.clear()


func _audio_cfg() -> Dictionary:
	if GameData != null and GameData.has_method("audio_cfg"):
		return GameData.call("audio_cfg") as Dictionary
	return {}


func _sync_audio_profile() -> void:
	var cfg: Dictionary = _audio_cfg()
	_max_voices = clampi(int(cfg.get("maxVoices", 12)), 4, 32)
	while _sfx_pool.size() < _max_voices:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.name = "SFX_%d" % _sfx_pool.size()
		p.bus = BUS_SFX
		add_child(p)
		_sfx_pool.append(p)


func _on_content_reloaded(_revision: int) -> void:
	var was_playing: bool = (_bgm_player != null and is_instance_valid(_bgm_player) and _bgm_player.playing and not _current_bgm.is_empty())
	var active_track: String = _current_bgm
	var cur_pos: float = _bgm_player.get_playback_position() if was_playing else 0.0
	_bgm_cache.clear()
	_sync_audio_profile()
	_apply_volumes()
	if was_playing:
		if _bgm_xfade_tw != null and _bgm_xfade_tw.is_valid():
			_bgm_xfade_tw.kill()
		if _bgm_duck_tw != null and _bgm_duck_tw.is_valid():
			_bgm_duck_tw.kill()
		if _bgm_player_alt != null and is_instance_valid(_bgm_player_alt) and _bgm_player_alt.playing:
			_bgm_player_alt.stop()
		var stream: AudioStream = null
		if active_track.begins_with("res://") and ResourceLoader.exists(active_track):
			stream = load(active_track) as AudioStream
		else:
			var tempo_mult: float = clampf(float(_audio_cfg().get("x2TempoMult", 1.25)), 1.0, 1.75)
			stream = _build_procedural_bgm(active_track.begins_with("battle"), _bgm_intensity, tempo_mult)
		if stream != null:
			_bgm_cache[active_track] = stream
			_bgm_player.stream = stream
			_bgm_player.volume_db = _bgm_base_db
			_bgm_player.play()
			var new_len: float = stream.get_length()
			if new_len > 0.05:
				_bgm_player.seek(fmod(cur_pos, new_len))


func _ensure_buses() -> void:
	for bus_name: StringName in [BUS_SFX, BUS_BGM, BUS_VOICE]:
		if AudioServer.get_bus_index(bus_name) < 0:
			var idx: int = AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, &"Master")


func _apply_volumes() -> void:
	var cfg: Dictionary = _audio_cfg()
	var s: Dictionary = Session.get_settings() if Session != null else {}
	var master_scale: float = clampf(float(cfg.get("master", 0.7)) / 0.7, 0.0, 2.0)
	var sfx_scale: float = clampf(float(cfg.get("effects", 0.8)) / 0.8, 0.0, 2.0)
	var bgm_scale: float = clampf(float(cfg.get("bgmVolume", 0.7)) / 0.7, 0.0, 2.0)
	var voice_scale: float = clampf(float(cfg.get("voiceVolume", 0.85)) / 0.85, 0.0, 2.0)
	_set_bus_linear(&"Master", float(s.get("masterVolume", cfg.get("master", 0.9))) * master_scale)
	_set_bus_linear(BUS_SFX, float(s.get("sfxVolume", cfg.get("effects", 0.9))) * sfx_scale)
	_set_bus_linear(BUS_BGM, float(s.get("bgmVolume", cfg.get("bgmVolume", 0.7))) * bgm_scale)
	_set_bus_linear(BUS_VOICE, float(s.get("voiceVolume", cfg.get("voiceVolume", 0.85))) * voice_scale)


func _set_bus_linear(bus_name: StringName, linear: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		var g: float = clampf(linear, 0.0, 1.0)
		AudioServer.set_bus_mute(idx, g <= 0.001)
		if g > 0.001:
			AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(0.0001, g * g)))


func play_sfx(res_path: String, pitch_jitter: float = 0.06, volume_db: float = -4.0) -> void:
	if OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		return
	if res_path == "" or not ResourceLoader.exists(res_path):
		return
	var stream: AudioStream = _sfx_cache.get(res_path, null) as AudioStream
	if stream == null:
		stream = load(res_path) as AudioStream
		if stream == null:
			return
		_sfx_cache[res_path] = stream
	_play_pooled_stream(stream, pitch_jitter, volume_db)


func play_archetype_sfx(kind: String, pitch_jitter: float = 0.07, volume_db: float = -4.5) -> void:
	if OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		return
	var stream: AudioStream = _synth_cache.get(kind, null) as AudioStream
	if stream == null:
		stream = _build_archetype_wav(kind)
		if stream == null:
			return
		_synth_cache[kind] = stream
	_play_pooled_stream(stream, pitch_jitter, volume_db)


## Plays the corresponding synthesized stinger and optionally speaks Vietnamese TTS.
func announce(key: String) -> void:
	if not ANNOUNCE_MAP.has(key):
		return
	var entry: Array = ANNOUNCE_MAP[key] as Array
	var text_vi: String = str(entry[0])
	var sfx_key: String = str(entry[1])
	play_archetype_sfx(sfx_key, 0.02, -3.5)

	if Session == null or not bool(Session.get_settings().get("voiceAnnouncer", true)):
		return
	if OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		return
	if QA != null and QA.active:
		return
	if not bool(ProjectSettings.get_setting("audio/general/text_to_speech", false)):
		return

	var cfg: Dictionary = _audio_cfg()
	var now_ms: int = Time.get_ticks_msec()
	var urgent: bool = (key == "victory" or key == "defeat")
	var cooldown_ms: int = clampi(int(cfg.get("announcerCooldownMs", 800)), 100, 5000)
	if not urgent and now_ms - _last_announce_ms < cooldown_ms:
		return
	_last_announce_ms = now_ms

	var voices: PackedStringArray = DisplayServer.tts_get_voices_for_language("vi")
	if voices.is_empty():
		return
	var v_idx: int = AudioServer.get_bus_index(BUS_VOICE)
	var vol: int = 85
	if v_idx >= 0:
		if AudioServer.is_bus_mute(v_idx):
			vol = 0
		else:
			var lin: float = db_to_linear(AudioServer.get_bus_volume_db(v_idx))
			vol = clampi(int(round(lin * 100.0)), 0, 100)
	var pitch: float = clampf(float(cfg.get("ttsPitch", 1.0)), 0.5, 2.0)
	var rate: float = clampf(float(cfg.get("ttsRate", 1.05)), 0.5, 2.0)
	DisplayServer.tts_stop()
	DisplayServer.tts_speak(text_vi, voices[0], vol, pitch, rate)


func _play_pooled_stream(stream: AudioStream, pitch_jitter: float, volume_db: float) -> void:
	if _sfx_pool.is_empty():
		return
	var active_cap: int = mini(_max_voices, _sfx_pool.size())
	if active_cap <= 0:
		return
	var player: AudioStreamPlayer = _sfx_pool[_pool_idx % active_cap]
	_pool_idx = (_pool_idx + 1) % active_cap
	var ui_scale_db: float = 0.0
	if stream.resource_path != "" and stream.resource_path.get_file().begins_with("ui_"):
		var ui_lin: float = clampf(float(_audio_cfg().get("ui", 0.6)) / 0.6, 0.01, 2.0)
		ui_scale_db = linear_to_db(ui_lin)
	player.stream = stream
	player.volume_db = volume_db + ui_scale_db
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	player.play()


func duck_bgm(dip_db: float = INF, hold_sec: float = INF) -> void:
	if OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		return
	if _bgm_player == null or not _bgm_player.playing:
		return
	var cfg: Dictionary = _audio_cfg()
	var eff_dip: float = float(cfg.get("duckDipDb", -6.5)) if is_inf(dip_db) else dip_db
	var eff_hold: float = float(cfg.get("duckHoldSec", 0.32)) if is_inf(hold_sec) else hold_sec
	if _bgm_duck_tw != null and _bgm_duck_tw.is_valid():
		_bgm_duck_tw.kill()
	var target_low: float = _bgm_base_db + eff_dip
	_bgm_duck_tw = create_tween()
	_bgm_duck_tw.tween_property(_bgm_player, "volume_db", target_low, 0.04)
	_bgm_duck_tw.tween_interval(eff_hold)
	_bgm_duck_tw.tween_property(_bgm_player, "volume_db", _bgm_base_db, 0.38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func play_bgm(track: String, volume_db: float = -10.0) -> void:
	if OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		return
	if QA != null and QA.active:
		return
	if _bgm_player == null or track == "":
		return
	_bgm_base_db = volume_db
	if _current_bgm == track and _bgm_player.playing:
		return
	if _bgm_xfade_tw != null and _bgm_xfade_tw.is_valid():
		_bgm_xfade_tw.kill()
	if _bgm_player_alt != null and _bgm_player_alt.playing:
		_bgm_player_alt.stop()
	var intensity_val: int = 0
	if track == "battle_x2":
		intensity_val = 1
	elif track == "battle_overtime":
		intensity_val = 2
	_bgm_intensity = intensity_val
	var stream: AudioStream = _bgm_cache.get(track, null) as AudioStream
	if stream == null:
		if track.begins_with("res://") and ResourceLoader.exists(track):
			stream = load(track) as AudioStream
		else:
			var tempo_mult: float = clampf(float(_audio_cfg().get("x2TempoMult", 1.25)), 1.0, 1.75)
			stream = _build_procedural_bgm(track.begins_with("battle"), intensity_val, tempo_mult)
		if stream != null:
			_bgm_cache[track] = stream
	if stream == null:
		return
	_current_bgm = track
	_bgm_player.stream = stream
	_bgm_player.volume_db = volume_db
	_bgm_player.play()


## Crossfades battle BGM smoothly between normal (0), MANA X2 (1), and overtime (2).
func set_bgm_intensity(level: int) -> void:
	if OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		return
	if QA != null and QA.active:
		return
	if _bgm_player == null or _bgm_player_alt == null:
		return
	var lvl: int = clampi(level, 0, 2)
	var target_track: String = "battle" if lvl == 0 else ("battle_x2" if lvl == 1 else "battle_overtime")
	if _current_bgm == target_track and _bgm_player.playing:
		return

	var stream: AudioStream = _bgm_cache.get(target_track, null) as AudioStream
	if stream == null:
		var tempo_mult: float = clampf(float(_audio_cfg().get("x2TempoMult", 1.25)), 1.0, 1.75)
		stream = _build_procedural_bgm(true, lvl, tempo_mult)
		if stream != null:
			_bgm_cache[target_track] = stream
	if stream == null:
		return

	if _bgm_xfade_tw != null and _bgm_xfade_tw.is_valid():
		_bgm_xfade_tw.kill()

	var cur_pos: float = _bgm_player.get_playback_position() if _bgm_player.playing else 0.0
	var was_playing: bool = _bgm_player.playing
	var old_player: AudioStreamPlayer = _bgm_player
	var new_player: AudioStreamPlayer = _bgm_player_alt
	_bgm_player = new_player
	_bgm_player_alt = old_player

	_current_bgm = target_track
	_bgm_intensity = lvl
	new_player.stream = stream
	if not was_playing:
		new_player.volume_db = _bgm_base_db
		new_player.play()
		return

	new_player.volume_db = -40.0
	new_player.play()
	var new_len: float = stream.get_length()
	if new_len > 0.05:
		new_player.seek(fmod(cur_pos, new_len))

	_bgm_xfade_tw = create_tween().set_parallel(true)
	_bgm_xfade_tw.tween_property(old_player, "volume_db", -40.0, 0.80).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_bgm_xfade_tw.tween_property(new_player, "volume_db", _bgm_base_db, 0.80).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_bgm_xfade_tw.chain().tween_callback(func() -> void:
		if is_instance_valid(old_player):
			old_player.stop()
	)


static func build_bgm_preview(intensity: int) -> AudioStream:
	return _build_procedural_bgm(true, intensity)


static func synthesize_sfx_preview(kind: String) -> AudioStreamWAV:
	return _build_archetype_wav(kind)


static func _build_archetype_wav(kind: String) -> AudioStreamWAV:
	var mix_rate: int = 22050
	var dur: float = 0.28
	match kind:
		"guardian":
			dur = 0.30
		"vanguard":
			dur = 0.20
		"ranger":
			dur = 0.22
		"mage":
			dur = 0.34
		"support":
			dur = 0.36
		"tower_shot":
			dur = 0.38
		"core_hit":
			dur = 0.42
		"banner_horn":
			dur = 0.52
		"chest_rumble":
			dur = 0.38
		"chest_burst":
			dur = 0.68
		"card_flip":
			dur = 0.22
		"card_reveal_common":
			dur = 0.30
		"card_reveal_rare":
			dur = 0.42
		"card_reveal_epic":
			dur = 0.54
		"card_reveal_legendary":
			dur = 0.74
		"anvil_strike":
			dur = 0.46
		"hero_ascend":
			dur = 0.76
		"coin_fly":
			dur = 0.18
		"quest_claim":
			dur = 0.54
		"ult_cast":
			dur = 0.55
		"kill_stinger":
			dur = 0.35
		"multikill_rise":
			dur = 0.70
		"star_up_3":
			dur = 0.90
		"vs_slam":
			dur = 0.60
		"gate_close":
			dur = 0.45
		"count_tick":
			dur = 0.06
		"rank_up":
			dur = 0.80
		"deploy_drop":
			dur = 0.30
	var n: int = int(round(float(mix_rate) * dur))
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(n * 2)
	var noise_seed: int = kind.hash()
	for i: int in range(n):
		var t: float = float(i) / float(mix_rate)
		var env: float = exp(-t * 9.5)
		noise_seed = int((noise_seed * 1103515245 + 12345) & 0x7fffffff)
		var wn: float = (float(noise_seed % 65536) / 32768.0) - 1.0
		var s: float = 0.0
		match kind:
			"guardian":
				# Deep metallic tower-shield ring + sub-bass ground thud
				s = sin(TAU * (78.0 - 26.0 * t) * t) * exp(-t * 11.0) * 0.62
				s += (sin(TAU * 196.0 * t) + 0.5 * sin(TAU * 392.0 * t) + 0.28 * sin(TAU * 588.0 * t)) * exp(-t * 14.0) * 0.42
				s += wn * exp(-t * 36.0) * 0.22
			"vanguard":
				# Twin steel blade whoosh + crisp edge bite
				var sweep_f: float = lerpf(1180.0, 340.0, clampf(t / 0.18, 0.0, 1.0))
				s = sin(TAU * sweep_f * t) * exp(-t * 16.0) * 0.45
				s += wn * sin(TAU * 620.0 * t) * exp(-t * 18.0) * 0.55
			"ranger":
				# Taut bowstring pluck + fletched arrow whistle
				s = (sin(TAU * 285.0 * t) + 0.45 * sin(TAU * 570.0 * t)) * exp(-t * 22.0) * 0.52
				var wh_f: float = lerpf(1680.0, 1020.0, clampf(t / 0.20, 0.0, 1.0))
				s += (sin(TAU * wh_f * t) * 0.34 + wn * 0.20) * exp(-t * 13.0)
			"mage":
				# Crystalline FM harmonic bell + arcane shimmer
				var mod: float = sin(TAU * 784.0 * t) * 1.4 * exp(-t * 8.0)
				s = (sin(TAU * 523.25 * t + mod) * 0.42 + sin(TAU * 659.25 * t) * 0.30 + sin(TAU * 1046.5 * t) * 0.24) * exp(-t * 7.2)
			"support":
				# Warm celestial harp triad arpeggio
				var f_arp: float = 440.0 if t < 0.08 else (554.37 if t < 0.16 else (659.25 if t < 0.24 else 880.0))
				s = (sin(TAU * f_arp * t) * 0.52 + sin(TAU * f_arp * 2.0 * t) * 0.24) * exp(-t * 5.8)
			"tower_shot":
				# Heavy stone-arcane cannon mortar boom
				var boom_f: float = lerpf(118.0, 42.0, clampf(t / 0.34, 0.0, 1.0))
				s = sin(TAU * boom_f * t) * exp(-t * 7.5) * 0.72 + wn * exp(-t * 20.0) * 0.34
			"core_hit":
				# Resonant crystal forcefield alarm + deep sub impact
				s = sin(TAU * 64.0 * t) * exp(-t * 6.5) * 0.55
				s += (sin(TAU * 880.0 * t) + sin(TAU * 932.33 * t)) * exp(-t * 8.5) * 0.28
			"banner_horn":
				# Medieval royal brass fifth swell (A3 -> E4)
				var f_h: float = 220.0 if t < 0.18 else 329.63
				var swell: float = clampf(t / 0.05, 0.0, 1.0) * exp(-maxf(0.0, t - 0.18) * 5.2)
				s = (sin(TAU * f_h * t) * 0.50 + sin(TAU * f_h * 2.0 * t) * 0.28 + sin(TAU * f_h * 3.0 * t) * 0.16) * swell
			"chest_rumble":
				# Wooden chest iron latch rattle + rising sub-bass anticipation
				var rf: float = lerpf(62.0, 138.0, clampf(t / 0.36, 0.0, 1.0))
				var rattle: float = 1.0 if fmod(t, 0.075) < 0.022 else 0.15
				s = sin(TAU * rf * t) * 0.54 * (0.4 + 0.6 * t / 0.38)
				s += (wn * 0.38 + sin(TAU * 420.0 * t) * 0.26) * rattle * exp(-fmod(t, 0.075) * 45.0)
			"chest_burst":
				# Brass lock pop + cascading 5-note golden major9 crystal fanfare
				var pop: float = (sin(TAU * 110.0 * t) * 0.65 + wn * 0.45) * exp(-t * 24.0)
				var notes_c: Array[float] = [523.25, 659.25, 783.99, 987.77, 1174.66]
				var idx_c: int = clampi(int(floor(t / 0.085)), 0, notes_c.size() - 1)
				var nt_c: float = t - float(idx_c) * 0.085
				var fn_c: float = notes_c[idx_c]
				var chime: float = (sin(TAU * fn_c * t) * 0.46 + sin(TAU * fn_c * 2.0 * t) * 0.24) * exp(-maxf(0.0, nt_c) * 5.5)
				s = pop + chime * exp(-t * 1.8)
			"card_flip":
				# Crisp parchment air-swipe + subtle crystal harmonic
				var sw_f: float = lerpf(420.0, 1480.0, clampf(t / 0.16, 0.0, 1.0))
				s = wn * 0.36 * sin(PI * clampf(t / 0.18, 0.0, 1.0))
				s += sin(TAU * sw_f * t) * exp(-t * 14.0) * 0.34
			"card_reveal_common":
				s = (sin(TAU * 587.33 * t) * 0.50 + sin(TAU * 880.0 * t) * 0.28) * exp(-t * 9.5)
			"card_reveal_rare":
				var fr: float = 523.25 if t < 0.11 else (659.25 if t < 0.22 else 783.99)
				s = (sin(TAU * fr * t) * 0.48 + sin(TAU * fr * 2.0 * t) * 0.25) * exp(-t * 5.2)
			"card_reveal_epic":
				var fe: float = 440.0 if t < 0.10 else (554.37 if t < 0.20 else (659.25 if t < 0.30 else 880.0))
				var fm_e: float = sin(TAU * fe * 1.5 * t) * 0.9 * exp(-t * 6.0)
				s = (sin(TAU * fe * t + fm_e) * 0.48 + sin(TAU * fe * 2.0 * t) * 0.24) * exp(-t * 4.2)
			"card_reveal_legendary":
				# Thunderous sub-drop + soaring celestial royal chord
				var sub_l: float = sin(TAU * lerpf(96.0, 44.0, clampf(t / 0.35, 0.0, 1.0)) * t) * exp(-t * 5.5) * 0.56
				var fl: float = 523.25 if t < 0.10 else (659.25 if t < 0.20 else (783.99 if t < 0.32 else (1046.5 if t < 0.46 else 1318.5)))
				var bell_l: float = (sin(TAU * fl * t) * 0.44 + sin(TAU * fl * 2.0 * t) * 0.24 + sin(TAU * fl * 0.5 * t) * 0.20) * exp(-t * 2.8)
				s = sub_l + bell_l
			"anvil_strike":
				# Heavy steel hammer clanging against forged iron anvil + hot ember sizzle
				var clang: float = (
					sin(TAU * 880.0 * t) * 0.48
					+ sin(TAU * 1342.0 * t) * 0.36
					+ sin(TAU * 2185.0 * t) * 0.24
				) * exp(-t * 10.5)
				var thud_a: float = sin(TAU * 115.0 * t) * exp(-t * 22.0) * 0.58
				var sizzle: float = wn * exp(-maxf(0.0, t - 0.04) * 8.5) * 0.24
				s = clang + thud_a + sizzle
			"hero_ascend":
				# 5-note royal brass & bell level-up fanfare (C4 -> G4 -> C5 -> E5 -> G5)
				var notes_a: Array[float] = [261.63, 392.00, 523.25, 659.25, 783.99]
				var idx_a: int = clampi(int(floor(t / 0.11)), 0, notes_a.size() - 1)
				var fa: float = notes_a[idx_a]
				var env_a: float = exp(-maxf(0.0, t - 0.44) * 4.5)
				s = (sin(TAU * fa * t) * 0.46 + sin(TAU * fa * 2.0 * t) * 0.28 + sin(TAU * fa * 3.0 * t) * 0.14) * env_a
			"coin_fly":
				# High metallic gold coin/gem clink
				var fc: float = 1760.0 if t < 0.05 else 2349.32
				s = (sin(TAU * fc * t) * 0.52 + sin(TAU * fc * 1.5 * t) * 0.26) * exp(-t * 18.0)
			"quest_claim":
				# Joyful 4-step emerald reward arpeggio (D5 -> F#5 -> A5 -> D6)
				var notes_q: Array[float] = [587.33, 739.99, 880.00, 1174.66]
				var idx_q: int = clampi(int(floor(t / 0.095)), 0, notes_q.size() - 1)
				var fq: float = notes_q[idx_q]
				s = (sin(TAU * fq * t) * 0.48 + sin(TAU * fq * 2.0 * t) * 0.24) * exp(-maxf(0.0, t - 0.28) * 5.8)
			"ult_cast":
				# Dramatic Liên Quân-style sweeping whoosh + sub-bass drop
				var w_f: float = lerpf(1600.0, 260.0, clampf(t / 0.38, 0.0, 1.0))
				var sub_u: float = sin(TAU * lerpf(120.0, 38.0, clampf(t / 0.50, 0.0, 1.0)) * t) * exp(-t * 4.5) * 0.62
				s = sub_u + (wn * 0.35 + sin(TAU * w_f * t) * 0.42) * exp(-t * 5.2)
			"kill_stinger":
				# Sharp crimson elimination sting (metallic slash + low punch)
				s = sin(TAU * 92.0 * t) * exp(-t * 14.0) * 0.55
				s += (sin(TAU * 659.25 * t) * 0.44 + sin(TAU * 987.77 * t) * 0.32) * exp(-t * 9.0)
			"multikill_rise":
				# Rising heroic 4-note multikill brass-bell escalation
				var notes_mk: Array[float] = [440.0, 554.37, 659.25, 880.0, 1108.73]
				var idx_mk: int = clampi(int(floor(t / 0.12)), 0, notes_mk.size() - 1)
				var fmk: float = notes_mk[idx_mk]
				s = (sin(TAU * fmk * t) * 0.48 + sin(TAU * fmk * 2.0 * t) * 0.28) * exp(-maxf(0.0, t - 0.48) * 5.5)
			"star_up_3":
				# Radiant TFT 3-star golden choir / bell chord shimmer
				var notes_s3: Array[float] = [523.25, 659.25, 783.99, 1046.50]
				var s_ch: float = 0.0
				for si: int in range(notes_s3.size()):
					var st_on: float = maxf(0.0, t - float(si) * 0.07)
					if t >= float(si) * 0.07:
						s_ch += (sin(TAU * notes_s3[si] * t) + 0.35 * sin(TAU * notes_s3[si] * 2.0 * t)) * exp(-st_on * 2.4) * 0.24
				s = s_ch
			"vs_slam":
				# Heavy arena VS plaque collision + metallic sword ring
				var thump_vs: float = sin(TAU * lerpf(130.0, 40.0, clampf(t / 0.25, 0.0, 1.0)) * t) * exp(-t * 8.0) * 0.72
				var ring_vs: float = (sin(TAU * 740.0 * t) * 0.36 + sin(TAU * 1108.7 * t) * 0.24 + wn * 0.25 * exp(-t * 16.0)) * exp(-t * 4.5)
				s = thump_vs + ring_vs
			"gate_close":
				# Heavy oak-and-iron castle gate thud + chain clank
				var thud_g: float = sin(TAU * lerpf(92.0, 32.0, clampf(t / 0.22, 0.0, 1.0)) * t) * exp(-t * 9.0) * 0.70
				var clank_g: float = (wn * 0.42 + sin(TAU * 310.0 * t) * 0.28) * exp(-t * 15.0)
				s = thud_g + clank_g
			"count_tick":
				# Crisp short numeric counter tick (0.06s)
				s = (sin(TAU * 1480.0 * t) * 0.55 + wn * 0.18) * exp(-t * 55.0)
			"rank_up":
				# Royal trumpet ascending fanfare (G4 -> B4 -> D5 -> G5)
				var notes_rk: Array[float] = [392.00, 493.88, 587.33, 783.99]
				var idx_rk: int = clampi(int(floor(t / 0.14)), 0, notes_rk.size() - 1)
				var frk: float = notes_rk[idx_rk]
				var sw_rk: float = clampf(fmod(t, 0.14) / 0.025, 0.0, 1.0)
				s = (sin(TAU * frk * t) * 0.46 + sin(TAU * frk * 2.0 * t) * 0.30 + sin(TAU * frk * 3.0 * t) * 0.16) * sw_rk * exp(-maxf(0.0, t - 0.50) * 4.0)
			"deploy_drop":
				# Castle Crush card drop thump + dust puff
				var drop_f: float = lerpf(150.0, 48.0, clampf(t / 0.16, 0.0, 1.0))
				s = sin(TAU * drop_f * t) * exp(-t * 14.0) * 0.65 + wn * exp(-t * 22.0) * 0.36
			_:
				s = sin(TAU * 440.0 * t) * env * 0.4
		var val: int = clampi(int(round(s * 18500.0)), -32767, 32767)
		bytes.encode_s16(i * 2, val)
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.data = bytes
	return wav


static func _build_procedural_bgm(combat: bool, intensity: int = 0, x2_tempo_mult: float = 1.25) -> AudioStreamWAV:
	var mix_rate: int = 11025
	var duration_s: int = 4
	var total_samples: int = mix_rate * duration_s
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(total_samples * 2)
	var lvl: int = clampi(intensity, 0, 2) if combat else 0
	var freqs: Array[float] = []
	if combat:
		freqs = [146.83, 220.0, 293.66, 349.23]
	else:
		freqs = [130.81, 196.0, 246.94, 329.63]
	var arp_x2: Array[float] = [293.66, 349.23, 440.0, 587.33]
	var tense_a: Array[float] = [146.83, 174.61, 207.65, 277.18]
	var tense_b: Array[float] = [138.59, 164.81, 220.0, 261.63]
	var noise_seed: int = 135791
	for i: int in range(total_samples):
		var t: float = float(i) / float(mix_rate)
		var norm_t: float = float(i) / float(total_samples)
		noise_seed = int((noise_seed * 1103515245 + 12345) & 0x7fffffff)
		var wn: float = (float(noise_seed % 65536) / 32768.0) - 1.0
		var s: float = 0.0
		if not combat or lvl == 0:
			# Exact integer cycles over 4.0s for click-free loop
			var lfo: float = 0.72 + 0.28 * sin(TAU * (2.0 if combat else 0.5) * norm_t)
			var pulse: float = (0.65 + 0.35 * maxf(0.0, sin(TAU * 8.0 * norm_t))) if combat else 1.0
			for fi: int in range(freqs.size()):
				var cyc: float = round(freqs[fi] * float(duration_s))
				var w: float = 0.36 / float(fi + 1)
				s += sin(TAU * cyc * norm_t) * w
			s *= lfo * pulse
		elif lvl == 1:
			# MANA X2: ~1.25x tempo (scaled by x2TempoMult), energetic arpeggio + driving percussion layer
			var tempo_scale: float = clampf(x2_tempo_mult / 1.25, 0.5, 2.0)
			var lfo1: float = 0.76 + 0.24 * sin(TAU * 2.5 * tempo_scale * norm_t)
			var pulse1: float = 0.68 + 0.32 * maxf(0.0, sin(TAU * 10.0 * tempo_scale * norm_t))
			for fi: int in range(freqs.size()):
				var cyc1: float = round(freqs[fi] * float(duration_s))
				s += sin(TAU * cyc1 * norm_t) * (0.30 / float(fi + 1))
			var step_idx: int = int(floor(norm_t * 20.0 * tempo_scale)) % arp_x2.size()
			var step_t: float = fmod(t * tempo_scale, 0.20)
			var arp_cyc: float = round(arp_x2[step_idx] * float(duration_s))
			s += sin(TAU * arp_cyc * norm_t) * exp(-step_t * 14.0) * 0.28
			var beat_t1: float = fmod(t * tempo_scale, 0.40)
			var kick1: float = sin(TAU * lerpf(110.0, 46.0, clampf(beat_t1 / 0.14, 0.0, 1.0)) * beat_t1) * exp(-beat_t1 * 18.0) * 0.42
			var hat_t1: float = fmod(t * tempo_scale + 0.20, 0.40)
			var hat1: float = wn * exp(-hat_t1 * 48.0) * 0.22
			s = s * lfo1 * pulse1 + kick1 + hat1
		else:
			# Overtime: darker minor/tense harmonic progression + unmistakable low heartbeat pulse
			var bar_b: bool = fmod(t, 2.0) >= 1.0
			var chord: Array[float] = tense_b if bar_b else tense_a
			var lfo2: float = 0.74 + 0.26 * sin(TAU * 3.0 * norm_t)
			for fi: int in range(chord.size()):
				var cyc2: float = round(chord[fi] * float(duration_s))
				s += sin(TAU * cyc2 * norm_t) * (0.28 / float(fi + 1))
			s *= lfo2
			var hb_t: float = fmod(t, 1.0)
			var lub: float = sin(TAU * 52.0 * hb_t) * exp(-pow((hb_t - 0.08) / 0.045, 2.0)) * 0.62
			var dub: float = sin(TAU * 42.0 * hb_t) * exp(-pow((hb_t - 0.26) / 0.055, 2.0)) * 0.48
			s += lub + dub
		var val: int = clampi(int(round(s * 9500.0)), -32767, 32767)
		bytes.encode_s16(i * 2, val)
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total_samples
	wav.data = bytes
	return wav

