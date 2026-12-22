extends Node

const SAMPLE_RATE: int = 22050
const POOL_SIZE: int = 8

var _clips: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _skid_player: AudioStreamPlayer = null
var _next_player_idx: int = 0
var _ad_muted: bool = false
var _warmup_queue: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL_SIZE:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	_skid_player = AudioStreamPlayer.new()
	_skid_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_skid_player)
	_warmup_queue = [
		"ui_click", "coin", "pickup", "explosion", "combo_kill",
		"warning", "shield_break", "emp", "purchase", "denied",
		"player_crash", "__skid__",
	]
	set_process(true)


func _process(_delta: float) -> void:
	if _warmup_queue.is_empty():
		set_process(false)
		return
	var next_id: String = _warmup_queue.pop_front()
	if next_id == "__skid__":
		_ensure_skid_stream()
	else:
		_ensure_clip(next_id)
	if _warmup_queue.is_empty():
		set_process(false)


func set_ad_muted(muted: bool) -> void:
	_ad_muted = muted
	AudioServer.set_bus_mute(0, muted)
	if muted and _skid_player != null and _skid_player.playing:
		_skid_player.stop()


func play(sound_name: String, pitch_scale: float = 1.0, volume_db_offset: float = 0.0) -> void:
	if _ad_muted or not SaveManager.sfx_enabled or SaveManager.sfx_volume <= 0.001:
		return
	var stream: AudioStreamWAV = _ensure_clip(sound_name)
	if stream == null:
		return
	var player: AudioStreamPlayer = _pick_player()
	player.stream = stream
	player.pitch_scale = maxf(pitch_scale, 0.25)
	var base_db: float = linear_to_db(maxf(SaveManager.sfx_volume, 0.001))
	player.volume_db = base_db + volume_db_offset
	player.play()


func _pick_player() -> AudioStreamPlayer:
	for p in _players:
		if not p.playing:
			return p
	var player: AudioStreamPlayer = _players[_next_player_idx]
	_next_player_idx = (_next_player_idx + 1) % POOL_SIZE
	return player


func set_skid_active(active: bool, is_boosting: bool = false) -> void:
	if _skid_player == null:
		return
	if _ad_muted or not active or not SaveManager.sfx_enabled or SaveManager.sfx_volume <= 0.001:
		if _skid_player.playing:
			_skid_player.stop()
		return
	_ensure_skid_stream()
	_skid_player.pitch_scale = 1.25 if is_boosting else 1.0
	_skid_player.volume_db = linear_to_db(maxf(SaveManager.sfx_volume, 0.001)) - 13.0
	if not _skid_player.playing:
		_skid_player.play()


func vibrate(duration_ms: int) -> void:
	if not SaveManager.haptics_enabled:
		return
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(maxi(duration_ms, 10))


func _ensure_skid_stream() -> void:
	if _skid_player != null and _skid_player.stream == null:
		_skid_player.stream = _make_skid_loop(0.32)


func _ensure_clip(sound_name: String) -> AudioStreamWAV:
	if _clips.has(sound_name):
		return _clips[sound_name] as AudioStreamWAV
	var stream: AudioStreamWAV = null
	match sound_name:
		"explosion": stream = _make_lfsr_explosion(0.32, 160.0, 38.0, 6, 0.50)
		"player_crash": stream = _make_lfsr_explosion(0.52, 130.0, 28.0, 9, 0.62)
		"combo_kill": stream = _make_square_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.20, 0.25, 0.30)
		"pickup": stream = _make_square_arpeggio([587.33, 880.0, 1174.66], 0.24, 0.25, 0.32)
		"coin": stream = _make_square_arpeggio([987.77, 1318.51], 0.13, 0.25, 0.24)
		"purchase": stream = _make_square_arpeggio([523.25, 659.25, 783.99, 1046.5, 1318.51], 0.34, 0.25, 0.34)
		"denied": stream = _make_square_arpeggio([220.0, 164.81], 0.16, 0.5, 0.26)
		"emp": stream = _make_emp_sweep(0.46)
		"shield_break": stream = _make_shield_break(0.28)
		"warning": stream = _make_double_beep(880.0, 0.19)
		"ui_click": stream = _make_click(0.045)
	if stream != null:
		_clips[sound_name] = stream
	return stream


func _build_clips() -> void:
	for sound_name in ["explosion", "player_crash", "combo_kill", "pickup", "coin", "purchase", "denied", "emp", "shield_break", "warning", "ui_click"]:
		_ensure_clip(sound_name)


func _wrap_wav(samples: PackedByteArray) -> AudioStreamWAV:
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = samples
	return stream


func _encode_quantized(bytes: PackedByteArray, index: int, value: float) -> void:
	# Subtle 4-bit-ish stair-stepped DAC quantization for authentic coin-op grit
	var clamped: float = clampf(value, -1.0, 1.0)
	var stepped: float = round(clamped * 12.0) / 12.0
	bytes.encode_s16(index * 2, int(round(stepped * 32767.0)))


func _pulse(phase: float, duty: float) -> float:
	var p: float = fposmod(phase, 1.0)
	return 1.0 if p < duty else -1.0


func _triangle(phase: float) -> float:
	var p: float = fposmod(phase, 1.0)
	return 4.0 * p - 1.0 if p < 0.5 else 3.0 - 4.0 * p


func _make_lfsr_explosion(duration: float, start_freq: float, end_freq: float, hold_base: int, gain: float) -> AudioStreamWAV:
	var count: int = int(duration * SAMPLE_RATE)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var lfsr: int = 0x7ACE1
	var noise_val: float = 1.0
	var phase: float = 0.0
	for i in count:
		var t: float = float(i) / float(count)
		var hold: int = maxi(1, hold_base + int(t * float(hold_base * 2)))
		if i % hold == 0:
			var bit: int = ((lfsr >> 0) ^ (lfsr >> 1)) & 1
			lfsr = (lfsr >> 1) | (bit << 14)
			noise_val = 1.0 if (lfsr & 1) == 1 else -1.0
		var env: float = pow(1.0 - t, 1.85)
		var freq: float = lerpf(start_freq, end_freq, pow(t, 0.65))
		phase += freq / float(SAMPLE_RATE)
		var sample: float = (noise_val * 0.72 + _triangle(phase) * 0.45) * env * gain
		_encode_quantized(bytes, i, sample)
	return _wrap_wav(bytes)


func _make_square_arpeggio(freqs: Array, duration: float, duty: float, gain: float) -> AudioStreamWAV:
	var count: int = int(duration * SAMPLE_RATE)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var seg: int = maxi(count / maxi(freqs.size(), 1), 1)
	var phase: float = 0.0
	for i in count:
		var idx: int = mini(i / seg, freqs.size() - 1)
		var local_t: float = float(i % seg) / float(seg)
		var freq: float = float(freqs[idx])
		phase += freq / float(SAMPLE_RATE)
		var env: float = 1.0 if local_t < 0.78 else 0.35
		env *= (1.0 - float(i) / float(count) * 0.25)
		_encode_quantized(bytes, i, _pulse(phase, duty) * env * gain)
	return _wrap_wav(bytes)


func _make_emp_sweep(duration: float) -> AudioStreamWAV:
	var count: int = int(duration * SAMPLE_RATE)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0
	for i in count:
		var t: float = float(i) / float(count)
		# Stepped descending square zap
		var step_t: float = floor(t * 14.0) / 14.0
		var freq: float = lerpf(640.0, 58.0, pow(step_t, 0.58))
		var flutter: float = 1.0 if (i / 280) % 2 == 0 else 0.65
		phase += freq / float(SAMPLE_RATE)
		var env: float = pow(1.0 - t, 1.3)
		_encode_quantized(bytes, i, (_pulse(phase, 0.25) * 0.65 + _triangle(phase * 0.5) * 0.35) * flutter * env * 0.42)
	return _wrap_wav(bytes)


func _make_shield_break(duration: float) -> AudioStreamWAV:
	var count: int = int(duration * SAMPLE_RATE)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0
	var lfsr: int = 0x51A7
	var noise_val: float = 1.0
	for i in count:
		var t: float = float(i) / float(count)
		if i % 4 == 0:
			var bit: int = ((lfsr >> 0) ^ (lfsr >> 1)) & 1
			lfsr = (lfsr >> 1) | (bit << 14)
			noise_val = 1.0 if (lfsr & 1) == 1 else -1.0
		var freq: float = lerpf(1100.0, 180.0, floor(t * 10.0) / 10.0)
		phase += freq / float(SAMPLE_RATE)
		var env: float = pow(1.0 - t, 1.7)
		_encode_quantized(bytes, i, (_pulse(phase, 0.5) * 0.55 + noise_val * 0.35) * env * 0.38)
	return _wrap_wav(bytes)


func _make_double_beep(freq: float, duration: float) -> AudioStreamWAV:
	var count: int = int(duration * SAMPLE_RATE)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0
	for i in count:
		var t: float = float(i) / float(count)
		var on_pulse: bool = (t < 0.34) or (t > 0.54 and t < 0.90)
		phase += freq / float(SAMPLE_RATE)
		_encode_quantized(bytes, i, (_pulse(phase, 0.5) if on_pulse else 0.0) * 0.28)
	return _wrap_wav(bytes)


func _make_click(duration: float) -> AudioStreamWAV:
	var count: int = int(duration * SAMPLE_RATE)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0
	for i in count:
		var t: float = float(i) / float(count)
		var freq: float = 760.0 if t < 0.45 else 420.0
		phase += freq / float(SAMPLE_RATE)
		var env: float = 1.0 - t
		_encode_quantized(bytes, i, _pulse(phase, 0.5) * env * 0.26)
	return _wrap_wav(bytes)


func _make_skid_loop(duration: float) -> AudioStreamWAV:
	var count: int = int(duration * SAMPLE_RATE)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var lfsr: int = 0x3C9A
	var noise_val: float = 1.0
	var smooth: float = 0.0
	for i in count:
		if i % 5 == 0:
			var bit: int = ((lfsr >> 0) ^ (lfsr >> 1)) & 1
			lfsr = (lfsr >> 1) | (bit << 14)
			noise_val = 1.0 if (lfsr & 1) == 1 else -1.0
		smooth = lerpf(smooth, noise_val, 0.35)
		var grit: float = 0.8 + 0.2 * sin(TAU * float(i) / float(count) * 4.0)
		_encode_quantized(bytes, i, smooth * grit * 0.22)
	var stream: AudioStreamWAV = _wrap_wav(bytes)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = count
	return stream
