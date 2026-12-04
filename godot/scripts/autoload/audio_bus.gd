extends Node
## Audio bus setup (Master, SFX, BGM, Voice) and pooled sound playback.

const BUS_SFX := &"SFX"
const BUS_BGM := &"BGM"
const BUS_VOICE := &"Voice"

var _sfx_cache: Dictionary = {}
var _bgm_cache: Dictionary = {}
var _current_bgm: String = ""
var _bgm_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0


func _ready() -> void:
	_ensure_buses()
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BGMPlayer"
	_bgm_player.bus = BUS_BGM
	add_child(_bgm_player)

	for i: int in range(12):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.name = "SFX_%d" % i
		p.bus = BUS_SFX
		add_child(p)
		_sfx_pool.append(p)

	if Session != null:
		Session.settings_changed.connect(_apply_volumes)
	_apply_volumes()


func _ensure_buses() -> void:
	for bus_name: StringName in [BUS_SFX, BUS_BGM, BUS_VOICE]:
		if AudioServer.get_bus_index(bus_name) < 0:
			var idx: int = AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, &"Master")


func _apply_volumes() -> void:
	if Session == null:
		return
	var s: Dictionary = Session.get_settings()
	_set_bus_linear(&"Master", float(s.get("masterVolume", 0.9)))
	_set_bus_linear(BUS_SFX, float(s.get("sfxVolume", 0.9)))
	_set_bus_linear(BUS_BGM, float(s.get("bgmVolume", 0.7)))
	_set_bus_linear(BUS_VOICE, float(s.get("voiceVolume", 0.85)))


func _set_bus_linear(bus_name: StringName, linear: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(clampf(linear, 0.0001, 1.0)))
		AudioServer.set_bus_mute(idx, linear <= 0.001)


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
	var player: AudioStreamPlayer = _sfx_pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _sfx_pool.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	player.play()


func play_bgm(track: String, volume_db: float = -10.0) -> void:
	if OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		return
	if QA != null and QA.active:
		return
	if _bgm_player == null or track == "":
		return
	if _current_bgm == track and _bgm_player.playing:
		return
	var stream: AudioStream = _bgm_cache.get(track, null) as AudioStream
	if stream == null:
		if track.begins_with("res://") and ResourceLoader.exists(track):
			stream = load(track) as AudioStream
		else:
			stream = _build_procedural_bgm(track == "battle")
		if stream != null:
			_bgm_cache[track] = stream
	if stream == null:
		return
	_current_bgm = track
	_bgm_player.stream = stream
	_bgm_player.volume_db = volume_db
	_bgm_player.play()


static func _build_procedural_bgm(combat: bool) -> AudioStreamWAV:
	var mix_rate: int = 11025
	var duration_s: int = 4
	var total_samples: int = mix_rate * duration_s
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(total_samples * 2)
	var freqs: Array[float] = [146.83, 220.0, 293.66, 349.23] if combat else [130.81, 196.0, 246.94, 329.63]
	for i: int in range(total_samples):
		var t: float = float(i) / float(mix_rate)
		# Exact integer cycles over 4.0s for click-free loop
		var lfo: float = 0.72 + 0.28 * sin(TAU * (2.0 if combat else 0.5) * t / float(duration_s))
		var pulse: float = (0.65 + 0.35 * maxf(0.0, sin(TAU * 8.0 * t / float(duration_s)))) if combat else 1.0
		var s: float = 0.0
		for fi: int in range(freqs.size()):
			var cyc: float = round(freqs[fi] * float(duration_s))
			var w: float = 0.36 / float(fi + 1)
			s += sin(TAU * cyc * (float(i) / float(total_samples))) * w
		var val: int = clampi(int(round(s * lfo * pulse * 9500.0)), -32767, 32767)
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

