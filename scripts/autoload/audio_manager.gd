extends Node
## Pooled Shuffle-Bag SFX Manager (autoload: AudioManager).
## Uses real CC0-1.0 Kenney.nl OGG sound effects from res://assets/audio/sfx/
## (indexed via Mcamento8/open-game-sfx-index) with graceful procedural WAV fallback.
##
## Features (inspired by MIT godot-shuffle-sfx):
## - Shuffled multi-variant playback that never repeats the same clip back-to-back
## - Reserved voices for UI & victory/start cues so combat never steals them
## - Per-event cooldowns & subtle pitch variation for crisp 100-unit clashes

const COMBAT_POOL_SIZE: int = 12
const RESERVED_POOL_SIZE: int = 3
const SAMPLE_RATE: int = 22050

const SFX_FILES: Dictionary = {
	&"melee_hit": [
		"res://assets/audio/sfx/melee_hit_0.ogg",
		"res://assets/audio/sfx/melee_hit_1.ogg",
		"res://assets/audio/sfx/melee_hit_2.ogg",
		"res://assets/audio/sfx/melee_hit_3.ogg",
	],
	&"heavy_hit": [
		"res://assets/audio/sfx/heavy_hit_0.ogg",
		"res://assets/audio/sfx/heavy_hit_1.ogg",
		"res://assets/audio/sfx/heavy_hit_2.ogg",
	],
	&"shield_block": [
		"res://assets/audio/sfx/shield_block_0.ogg",
		"res://assets/audio/sfx/shield_block_1.ogg",
		"res://assets/audio/sfx/shield_block_2.ogg",
	],
	&"bow_shot": [
		"res://assets/audio/sfx/bow_shot_0.ogg",
		"res://assets/audio/sfx/bow_shot_1.ogg",
		"res://assets/audio/sfx/bow_shot_2.ogg",
	],
	&"defeat": [
		"res://assets/audio/sfx/defeat_0.ogg",
		"res://assets/audio/sfx/defeat_1.ogg",
		"res://assets/audio/sfx/defeat_2.ogg",
	],
	&"click": [
		"res://assets/audio/sfx/click_0.ogg",
		"res://assets/audio/sfx/click_1.ogg",
	],
	&"confirm": [
		"res://assets/audio/sfx/confirm_0.ogg",
		"res://assets/audio/sfx/confirm_1.ogg",
	],
	&"back": [
		"res://assets/audio/sfx/back_0.ogg",
		"res://assets/audio/sfx/back_1.ogg",
	],
	&"start": [
		"res://assets/audio/sfx/start_0.ogg",
	],
	&"unlock": [
		"res://assets/audio/sfx/unlock_0.ogg",
	],
	&"victory": [
		"res://assets/audio/sfx/victory_0.ogg",
	],
}

var _combat_players: Array[AudioStreamPlayer] = []
var _reserved_players: Array[AudioStreamPlayer] = []
var _next_combat_idx: int = 0
var _next_reserved_idx: int = 0

var _banks: Dictionary = {}          # StringName -> Array[AudioStream]
var _shuffle_bags: Dictionary = {}   # StringName -> Array[int]
var _last_variant: Dictionary = {}   # StringName -> int
var _last_play_ms: Dictionary = {}   # StringName -> int
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

# Procedural fallback only for events missing an OGG clip (e.g. loss chord)
var _loss_fallback: AudioStreamWAV


func _ready() -> void:
	_rng.randomize()
	for i in COMBAT_POOL_SIZE:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_combat_players.append(p)
	for i in RESERVED_POOL_SIZE:
		var rp: AudioStreamPlayer = AudioStreamPlayer.new()
		rp.bus = &"Master"
		add_child(rp)
		_reserved_players.append(rp)

	_load_banks()
	_loss_fallback = _make_sequence([
		[329.63, 293.66, 0.16, 0.18],
		[246.94, 220.0, 0.26, 0.18],
	])
	_banks[&"loss"] = [_loss_fallback]


func _load_banks() -> void:
	for event_key in SFX_FILES.keys():
		var paths: Array = SFX_FILES[event_key] as Array
		var loaded: Array[AudioStream] = []
		for path in paths:
			if ResourceLoader.exists(String(path)):
				var s: AudioStream = load(String(path)) as AudioStream
				if s != null:
					loaded.append(s)
		if loaded.is_empty():
			# Fallback procedural tone keeps audio alive if files are removed
			loaded.append(_make_tone(480.0, 360.0, 0.08, 0.14))
		_banks[event_key] = loaded
		_last_variant[event_key] = -1
		_shuffle_bags[event_key] = []


func get_loaded_clip_count() -> int:
	var total: int = 0
	for k in _banks.keys():
		total += (_banks[k] as Array).size()
	return total


func play_click() -> void:
	_play_event(&"click", true, 35, 0.96, 1.05, -2.5)
	_vibrate(10)


func play_confirm() -> void:
	_play_event(&"confirm", true, 50, 0.98, 1.03, -2.0)
	_vibrate(18)


func play_back() -> void:
	_play_event(&"back", true, 45, 0.97, 1.03, -2.5)
	_vibrate(8)


func play_unlock() -> void:
	_play_event(&"unlock", true, 80, 1.0, 1.0, -1.0)
	_vibrate(28)


func play_battle_event(event_name: StringName) -> void:
	match event_name:
		&"start":
			_play_event(&"start", true, 220, 0.98, 1.02, -1.5)
		&"melee_hit":
			_play_event(&"melee_hit", false, 72, 0.88, 1.16, -6.5)
		&"heavy_hit":
			_play_event(&"heavy_hit", false, 115, 0.90, 1.08, -3.5)
			_vibrate(14)
		&"shield_block":
			_play_event(&"shield_block", false, 95, 0.90, 1.14, -6.0)
		&"bow_shot":
			_play_event(&"bow_shot", false, 85, 0.90, 1.16, -7.0)
		&"defeat":
			_play_event(&"defeat", false, 90, 0.86, 1.14, -6.0)
		&"victory":
			_play_event(&"victory", true, 300, 1.0, 1.0, -1.0)
			_vibrate(35)
		&"loss":
			_play_event(&"loss", true, 300, 1.0, 1.0, -2.0)


func _pick_shuffled_stream(event_key: StringName) -> AudioStream:
	if not _banks.has(event_key):
		return null
	var clips: Array = _banks[event_key] as Array
	if clips.is_empty():
		return null
	if clips.size() == 1:
		return clips[0] as AudioStream

	var bag: Array = _shuffle_bags.get(event_key, []) as Array
	if bag.is_empty():
		for i in clips.size():
			bag.append(i)
		bag.shuffle()
		# Prevent immediate back-to-back repeat across reshuffle boundary
		var prev: int = int(_last_variant.get(event_key, -1))
		if bag.size() >= 2 and int(bag[0]) == prev:
			var swap_idx: int = _rng.randi_range(1, bag.size() - 1)
			var tmp: Variant = bag[0]
			bag[0] = bag[swap_idx]
			bag[swap_idx] = tmp
		_shuffle_bags[event_key] = bag

	var chosen: int = int(bag.pop_front())
	_last_variant[event_key] = chosen
	return clips[chosen] as AudioStream


func _play_event(
	event_key: StringName,
	reserved: bool,
	cooldown_ms: int,
	pitch_min: float,
	pitch_max: float,
	volume_db: float
) -> void:
	if not bool(SaveManager.get_setting("sfx_enabled", true)):
		return
	var now_ms: int = Time.get_ticks_msec()
	var last_ms: int = int(_last_play_ms.get(event_key, -99999))
	if now_ms - last_ms < cooldown_ms:
		return
	var stream: AudioStream = _pick_shuffled_stream(event_key)
	if stream == null:
		return
	_last_play_ms[event_key] = now_ms

	var player: AudioStreamPlayer
	if reserved:
		player = _reserved_players[_next_reserved_idx]
		_next_reserved_idx = (_next_reserved_idx + 1) % RESERVED_POOL_SIZE
	else:
		player = _combat_players[_next_combat_idx]
		_next_combat_idx = (_next_combat_idx + 1) % COMBAT_POOL_SIZE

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
		bytes.encode_s16(i * 2, clampi(int(sin(phase) * volume * env * 32767.0), -32768, 32767))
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
