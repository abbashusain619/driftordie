extends Node

const SAMPLE_RATE: int = 22050
const POOL_SIZE: int = 8

var _clips: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player_idx: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL_SIZE:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	_build_clips()


func play(sound_name: String, pitch_scale: float = 1.0, volume_db_offset: float = 0.0) -> void:
	if not SaveManager.sfx_enabled:
		return
	if not _clips.has(sound_name):
		return
	var player: AudioStreamPlayer = _players[_next_player_idx]
	_next_player_idx = (_next_player_idx + 1) % POOL_SIZE
	player.stream = _clips[sound_name]
	player.pitch_scale = maxf(pitch_scale, 0.25)
	var base_db: float = linear_to_db(maxf(SaveManager.sfx_volume, 0.001))
	player.volume_db = base_db + volume_db_offset
	player.play()


func vibrate(duration_ms: int) -> void:
	if not SaveManager.haptics_enabled:
		return
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(maxi(duration_ms, 10))


func _build_clips() -> void:
	_clips["explosion"] = _make_explosion(0.32, 150.0, 30.0, 0.22, 0.55)
	_clips["player_crash"] = _make_explosion(0.50, 125.0, 22.0, 0.14, 0.72)
	_clips["combo_kill"] = _make_combo_chime(0.18)
	_clips["pickup"] = _make_arpeggio([523.25, 659.25, 1046.5], 0.24)
	_clips["emp"] = _make_emp_sweep(0.45)
	_clips["shield_break"] = _make_shield_break(0.28)
	_clips["warning"] = _make_double_beep(880.0, 0.18)
	_clips["ui_click"] = _make_click(0.045)


func _wrap_wav(samples: PackedByteArray) -> AudioStreamWAV:
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = samples
	return stream


func _encode_sample(bytes: PackedByteArray, index: int, value: float) -> void:
	var clamped: float = clampf(value, -1.0, 1.0)
	bytes.encode_s16(index * 2, int(round(clamped * 32767.0)))


func _make_explosion(duration: float, start_freq: float, end_freq: float, lp_alpha: float, gain: float) -> AudioStreamWAV:
	var count: int = int(duration * SAMPLE_RATE)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(start_freq * 100.0)
	var phase: float = 0.0
	var filtered: float = 0.0
	for i in count:
		var t: float = float(i) / float(count)
		var env: float = pow(1.0 - t, 2.2)
		var freq: float = lerpf(start_freq, end_freq, pow(t, 0.7))
		phase += TAU * freq / float(SAMPLE_RATE)
		var noise: float = rng.randf_range(-1.0, 1.0)
		filtered = lerpf(filtered, noise, lp_alpha)
		var sample: float = (sin(phase) * 0.65 + filtered * 0.75) * env * gain
		_encode_sample(bytes, i, sample)
	return _wrap_wav(bytes)


func _make_combo_chime(duration: float) -> AudioStreamWAV:
	var count: int = int(duration * SAMPLE_RATE)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0
	for i in count:
		var t: float = float(i) / float(count)
		var freq: float = lerpf(580.0, 1180.0, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = sin(t * PI) * pow(1.0 - t, 0.6)
		var sample: float = (sin(phase) * 0.65 + sin(phase * 2.0) * 0.2) * env * 0.48
		_encode_sample(bytes, i, sample)
	return _wrap_wav(bytes)


func _make_arpeggio(freqs: Array, duration: float) -> AudioStreamWAV:
	var count: int = int(duration * SAMPLE_RATE)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var seg: int = maxi(count / maxi(freqs.size(), 1), 1)
	var phase: float = 0.0
	for i in count:
		var idx: int = mini(i / seg, freqs.size() - 1)
		var local_t: float = float(i % seg) / float(seg)
		var freq: float = float(freqs[idx])
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = (1.0 - local_t * 0.65) * (1.0 - float(i) / float(count) * 0.25)
		var sample: float = (sin(phase) * 0.7 + sin(phase * 2.0) * 0.15) * env * 0.42
		_encode_sample(bytes, i, sample)
	return _wrap_wav(bytes)


func _make_emp_sweep(duration: float) -> AudioStreamWAV:
	var count: int = int(duration * SAMPLE_RATE)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0
	var mod_phase: float = 0.0
	for i in count:
		var t: float = float(i) / float(count)
		var freq: float = lerpf(420.0, 48.0, pow(t, 0.55))
		phase += TAU * freq / float(SAMPLE_RATE)
		mod_phase += TAU * 28.0 / float(SAMPLE_RATE)
		var env: float = pow(1.0 - t, 1.35)
		var shimmer: float = 0.65 + 0.35 * sin(mod_phase)
		var sample: float = (sin(phase) * 0.72 + sin(phase * 1.5) * 0.28) * shimmer * env * 0.6
		_encode_sample(bytes, i, sample)
	return _wrap_wav(bytes)


func _make_shield_break(duration: float) -> AudioStreamWAV:
	var count: int = int(duration * SAMPLE_RATE)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4242
	var phase: float = 0.0
	for i in count:
		var t: float = float(i) / float(count)
		var freq: float = lerpf(1600.0, 260.0, pow(t, 0.65))
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = pow(1.0 - t, 1.8)
		var sparkle: float = rng.randf_range(-1.0, 1.0) * 0.28 * pow(1.0 - t, 2.8)
		var sample: float = (sin(phase) * 0.6 + sin(phase * 2.4) * 0.22 + sparkle) * env * 0.52
		_encode_sample(bytes, i, sample)
	return _wrap_wav(bytes)


func _make_double_beep(freq: float, duration: float) -> AudioStreamWAV:
	var count: int = int(duration * SAMPLE_RATE)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0
	for i in count:
		var t: float = float(i) / float(count)
		var on_pulse: bool = (t < 0.34) or (t > 0.52 and t < 0.88)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = 1.0 if on_pulse else 0.0
		var sample: float = sin(phase) * env * 0.32
		_encode_sample(bytes, i, sample)
	return _wrap_wav(bytes)


func _make_click(duration: float) -> AudioStreamWAV:
	var count: int = int(duration * SAMPLE_RATE)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0
	for i in count:
		var t: float = float(i) / float(count)
		var freq: float = lerpf(980.0, 520.0, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = pow(1.0 - t, 3.0)
		_encode_sample(bytes, i, sin(phase) * env * 0.35)
	return _wrap_wav(bytes)
