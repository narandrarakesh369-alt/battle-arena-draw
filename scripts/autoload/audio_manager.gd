extends Node
## Lightweight pooled procedural SFX manager (autoload: AudioManager).
## Generates tactile UI tones AND dynamic battle sound effects in memory
## with zero external copyrighted audio files.
## Uses per-sound rate-limiting so 100-unit clashes stay crisp and balanced.

const POOL_SIZE: int = 14
const SAMPLE_RATE: int = 22050

var _players: Array[AudioStreamPlayer] = []
var _next_index: int = 0
var _last_play_ms: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

# UI tones
var _click_stream: AudioStreamWAV
var _confirm_stream: AudioStreamWAV
var _back_stream: AudioStreamWAV
var _unlock_stream: AudioStreamWAV

# Battle SFX
var _battle_start_stream: AudioStreamWAV
var _melee_hit_stream: AudioStreamWAV
var _heavy_hit_stream: AudioStreamWAV
var _shield_block_stream: AudioStreamWAV
var _bow_shot_stream: AudioStreamWAV
var _unit_defeat_stream: AudioStreamWAV
var _victory_stream: AudioStreamWAV
var _defeat_stream: AudioStreamWAV


func _ready() -> void:
	_rng.randomize()
	for i in POOL_SIZE:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_players.append(p)

	# UI feedback
	_click_stream = _make_tone(540.0, 680.0, 0.045, 0.14)
	_confirm_stream = _make_tone(480.0, 760.0, 0.085, 0.18)
	_back_stream = _make_tone(420.0, 300.0, 0.06, 0.14)
	_unlock_stream = _make_chord([523.25, 659.25, 783.99], 0.22, 0.20)

	# Battle SFX (all original synthesized waveforms)
	_battle_start_stream = _make_sequence([
		[293.66, 392.0, 0.14, 0.22],
		[392.0, 523.25, 0.22, 0.24],
	])
	_melee_hit_stream = _make_impact(920.0, 260.0, 0.075, 0.18, 0.45)
	_heavy_hit_stream = _make_impact(220.0, 68.0, 0.14, 0.26, 0.55)
	_shield_block_stream = _make_impact(1280.0, 820.0, 0.09, 0.16, 0.18)
	_bow_shot_stream = _make_twang(340.0, 740.0, 0.095, 0.14)
	_unit_defeat_stream = _make_tone(320.0, 110.0, 0.11, 0.15)
	_victory_stream = _make_sequence([
		[392.0, 392.0, 0.11, 0.20],
		[523.25, 523.25, 0.11, 0.22],
		[659.25, 659.25, 0.28, 0.24],
	])
	_defeat_stream = _make_sequence([
		[329.63, 293.66, 0.16, 0.18],
		[246.94, 220.0, 0.26, 0.18],
	])


func play_click() -> void:
	_play(_click_stream, &"click", 35, 0.96, 1.05, 0.0)
	_vibrate(10)


func play_confirm() -> void:
	_play(_confirm_stream, &"confirm", 50, 0.98, 1.03, 0.0)
	_vibrate(18)


func play_back() -> void:
	_play(_back_stream, &"back", 45, 0.97, 1.03, 0.0)
	_vibrate(8)


func play_unlock() -> void:
	_play(_unlock_stream, &"unlock", 80, 1.0, 1.0, 0.0)
	_vibrate(28)


func play_battle_event(event_name: StringName) -> void:
	match event_name:
		&"start":
			_play(_battle_start_stream, &"start", 200, 1.0, 1.0, 0.0)
		&"melee_hit":
			_play(_melee_hit_stream, &"melee_hit", 70, 0.88, 1.18, -3.5)
		&"heavy_hit":
			_play(_heavy_hit_stream, &"heavy_hit", 115, 0.90, 1.08, -1.5)
			_vibrate(14)
		&"shield_block":
			_play(_shield_block_stream, &"shield_block", 90, 0.92, 1.12, -3.0)
		&"bow_shot":
			_play(_bow_shot_stream, &"bow_shot", 80, 0.90, 1.16, -4.0)
		&"defeat":
			_play(_unit_defeat_stream, &"defeat", 85, 0.86, 1.14, -3.5)
		&"victory":
			_play(_victory_stream, &"victory", 300, 1.0, 1.0, 0.0)
			_vibrate(35)
		&"loss":
			_play(_defeat_stream, &"loss", 300, 1.0, 1.0, 0.0)


func _play(
	stream: AudioStreamWAV,
	key: StringName,
	cooldown_ms: int,
	pitch_min: float,
	pitch_max: float,
	volume_db: float
) -> void:
	if stream == null:
		return
	if not bool(SaveManager.get_setting("sfx_enabled", true)):
		return
	var now_ms: int = Time.get_ticks_msec()
	var last_ms: int = int(_last_play_ms.get(key, -99999))
	if now_ms - last_ms < cooldown_ms:
		return
	_last_play_ms[key] = now_ms

	var player: AudioStreamPlayer = _players[_next_index]
	_next_index = (_next_index + 1) % POOL_SIZE
	player.stream = stream
	player.pitch_scale = _rng.randf_range(pitch_min, pitch_max)
	player.volume_db = volume_db
	player.play()


func _vibrate(duration_ms: int) -> void:
	if not bool(SaveManager.get_setting("haptics_enabled", true)):
		return
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(duration_ms)


func _make_tone(freq_start: float, freq_end: float, duration: float, volume: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(SAMPLE_RATE * duration))
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0
	for i in count:
		var t: float = float(i) / float(count)
		var freq: float = lerpf(freq_start, freq_end, t)
		var env: float = sin(t * PI) * (1.0 - t * 0.35)
		phase += TAU * freq / float(SAMPLE_RATE)
		var sample: float = sin(phase) * volume * env
		bytes.encode_s16(i * 2, clampi(int(sample * 32767.0), -32768, 32767))
	return _wrap_wav(bytes)


func _make_impact(freq_start: float, freq_end: float, duration: float, volume: float, noise_mix: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(SAMPLE_RATE * duration))
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(freq_start * 13.0)
	for i in count:
		var t: float = float(i) / float(count)
		var env: float = pow(1.0 - t, 1.8)
		var freq: float = lerpf(freq_start, freq_end, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var tone: float = sin(phase)
		var noise: float = rng.randf_range(-1.0, 1.0)
		var sample: float = lerpf(tone, noise, noise_mix) * volume * env
		bytes.encode_s16(i * 2, clampi(int(sample * 32767.0), -32768, 32767))
	return _wrap_wav(bytes)


func _make_twang(freq_start: float, freq_end: float, duration: float, volume: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(SAMPLE_RATE * duration))
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 404
	for i in count:
		var t: float = float(i) / float(count)
		var env: float = pow(1.0 - t, 1.35) * minf(1.0, t * 14.0)
		var freq: float = lerpf(freq_start, freq_end, pow(t, 0.45))
		phase += TAU * freq / float(SAMPLE_RATE)
		var pluck: float = sin(phase) * 0.72 + sin(phase * 2.0) * 0.18 + rng.randf_range(-0.18, 0.18)
		var sample: float = pluck * volume * env
		bytes.encode_s16(i * 2, clampi(int(sample * 32767.0), -32768, 32767))
	return _wrap_wav(bytes)


func _make_chord(freqs: Array, duration: float, volume: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(SAMPLE_RATE * duration))
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var inv: float = 1.0 / maxf(1.0, float(freqs.size()))
	for i in count:
		var t: float = float(i) / float(count)
		var env: float = sin(t * PI) * (1.0 - t * 0.25)
		var acc: float = 0.0
		for f in freqs:
			acc += sin(TAU * float(f) * (float(i) / float(SAMPLE_RATE)))
		var sample: float = acc * inv * volume * env
		bytes.encode_s16(i * 2, clampi(int(sample * 32767.0), -32768, 32767))
	return _wrap_wav(bytes)


func _make_sequence(notes: Array) -> AudioStreamWAV:
	var bytes: PackedByteArray = PackedByteArray()
	var total_samples: int = 0
	for n in notes:
		total_samples += maxi(1, int(SAMPLE_RATE * float(n[2])))
	bytes.resize(total_samples * 2)
	var cursor: int = 0
	var phase: float = 0.0
	for n in notes:
		var f0: float = float(n[0])
		var f1: float = float(n[1])
		var dur: float = float(n[2])
		var vol: float = float(n[3])
		var count: int = maxi(1, int(SAMPLE_RATE * dur))
		for i in count:
			var t: float = float(i) / float(count)
			var freq: float = lerpf(f0, f1, t)
			var env: float = minf(1.0, t * 18.0) * pow(1.0 - t, 0.7)
			phase += TAU * freq / float(SAMPLE_RATE)
			var sample: float = (sin(phase) * 0.8 + sin(phase * 2.0) * 0.2) * vol * env
			bytes.encode_s16((cursor + i) * 2, clampi(int(sample * 32767.0), -32768, 32767))
		cursor += count
	return _wrap_wav(bytes)


func _wrap_wav(bytes: PackedByteArray) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	return wav
