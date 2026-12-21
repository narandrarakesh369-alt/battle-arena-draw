extends Node
## Earshot-powered Spatial & Pooled Audio Manager (autoload: AudioManager).
##
## Features:
## - Separate audio buses: Master, Music, UI, Combat (res://default_bus_layout.tres)
## - Music AudioStreamPlayer with smooth looping & crossfades + Ambience bed player
## - Dedicated UI AudioStreamPlayer pool (4 voices) never stolen by combat
## - Pooled AudioStreamPlayer2D combat voices (12 voices) for stereo battlefield panning
## - Lazy per-event caching + shuffled non-repeating variation bags
## - Per-event cooldowns, pitch jitter, saved volume sliders & mute controls
## - Preserves graceful fallback to res://assets/audio/sfx/ if any clip is absent

const UI_POOL_SIZE: int = 4
const COMBAT_2D_POOL_SIZE: int = 12
const COMBAT_FLAT_POOL_SIZE: int = 4
const MAX_SIMULTANEOUS_COMBAT: int = 10

const SFX_BANKS: Dictionary = {
	# --- UI ---
	&"click": [
		"res://assets/audio/ui/btn_click_0.ogg",
		"res://assets/audio/ui/btn_click_1.ogg",
		"res://assets/audio/ui/btn_click_2.ogg",
	],
	&"confirm": [
		"res://assets/audio/ui/menu_heavy_0.ogg",
		"res://assets/audio/ui/menu_heavy_1.ogg",
	],
	&"start": [
		"res://assets/audio/ui/start_battle_whoosh_0.ogg",
		"res://assets/audio/ui/start_battle_whoosh_1.ogg",
	],
	&"back": [
		"res://assets/audio/ui/back_0.ogg",
		"res://assets/audio/ui/back_1.ogg",
	],
	&"popup_open": [
		"res://assets/audio/ui/popup_open_0.ogg",
	],
	&"popup_close": [
		"res://assets/audio/ui/popup_close_0.ogg",
	],
	&"unit_select": [
		"res://assets/audio/ui/unit_select_0.ogg",
		"res://assets/audio/ui/unit_select_1.ogg",
	],
	&"error": [
		"res://assets/audio/ui/error_0.ogg",
	],
	# --- REWARDS ---
	&"unlock": [
		"res://assets/audio/rewards/unit_unlock_0.ogg",
	],
	&"coin": [
		"res://assets/audio/rewards/coin_collect_0.ogg",
		"res://assets/audio/rewards/coin_collect_1.ogg",
	],
	&"coins_big": [
		"res://assets/audio/rewards/coins_handful_0.ogg",
	],
	&"achievement": [
		"res://assets/audio/rewards/achievement_0.ogg",
	],
	# --- COMBAT ---
	&"sword_swing": [
		"res://assets/audio/combat/sword/sword_swing_0.ogg",
		"res://assets/audio/combat/sword/sword_swing_1.ogg",
		"res://assets/audio/combat/sword/sword_swing_2.ogg",
	],
	&"melee_hit": [
		"res://assets/audio/combat/sword/sword_clash_0.ogg",
		"res://assets/audio/combat/sword/sword_clash_1.ogg",
		"res://assets/audio/combat/sword/sword_clash_2.ogg",
	],
	&"heavy_hit": [
		"res://assets/audio/combat/sword/heavy_sword_hit_0.ogg",
		"res://assets/audio/combat/sword/heavy_sword_hit_1.ogg",
		"res://assets/audio/combat/impacts/hammer_hit_1.ogg",
	],
	&"spear_thrust": [
		"res://assets/audio/combat/sword/spear_thrust_0.ogg",
		"res://assets/audio/combat/sword/spear_thrust_1.ogg",
	],
	&"bow_shot": [
		"res://assets/audio/combat/arrows/arrow_release_0.ogg",
		"res://assets/audio/combat/arrows/arrow_release_1.ogg",
		"res://assets/audio/combat/arrows/arrow_release_2.ogg",
	],
	&"arrow_fly": [
		"res://assets/audio/combat/arrows/arrow_fly_0.ogg",
		"res://assets/audio/combat/arrows/arrow_fly_1.ogg",
	],
	&"arrow_hit": [
		"res://assets/audio/combat/arrows/arrow_hit_armor_0.ogg",
		"res://assets/audio/combat/arrows/arrow_hit_armor_1.ogg",
	],
	&"shield_block": [
		"res://assets/audio/combat/shields/shield_block_0.ogg",
		"res://assets/audio/combat/shields/shield_block_1.ogg",
		"res://assets/audio/combat/shields/shield_block_2.ogg",
	],
	&"shield_break": [
		"res://assets/audio/combat/shields/shield_break_0.ogg",
		"res://assets/audio/combat/shields/shield_break_1.ogg",
	],
	&"hammer_swing": [
		"res://assets/audio/combat/impacts/hammer_hit_0.ogg",
	],
	&"ground_impact": [
		"res://assets/audio/combat/impacts/ground_impact_0.ogg",
		"res://assets/audio/combat/impacts/ground_impact_1.ogg",
	],
	&"critical_hit": [
		"res://assets/audio/combat/impacts/critical_hit_0.ogg",
		"res://assets/audio/combat/impacts/critical_hit_1.ogg",
	],
	&"magic_attack": [
		"res://assets/audio/combat/impacts/magic_attack_0.ogg",
		"res://assets/audio/combat/impacts/magic_attack_1.ogg",
	],
	&"explosion": [
		"res://assets/audio/combat/explosions/explosion_0.ogg",
		"res://assets/audio/combat/explosions/explosion_1.ogg",
		"res://assets/audio/combat/explosions/explosion_2.ogg",
	],
	# --- SOLDIERS ---
	&"footstep_light": [
		"res://assets/audio/soldiers/footsteps/footstep_light_0.ogg",
		"res://assets/audio/soldiers/footsteps/footstep_light_1.ogg",
		"res://assets/audio/soldiers/footsteps/footstep_light_2.ogg",
	],
	&"footstep_heavy": [
		"res://assets/audio/soldiers/footsteps/footstep_heavy_0.ogg",
		"res://assets/audio/soldiers/footsteps/footstep_heavy_1.ogg",
	],
	&"march_step": [
		"res://assets/audio/soldiers/footsteps/infantry_march_0.ogg",
	],
	&"battle_command": [
		"res://assets/audio/soldiers/attack/battle_shout_0.ogg",
		"res://assets/audio/soldiers/attack/battle_shout_1.ogg",
	],
	&"soldier_damage": [
		"res://assets/audio/soldiers/damage/soldier_damage_0.ogg",
		"res://assets/audio/soldiers/damage/soldier_damage_1.ogg",
		"res://assets/audio/soldiers/damage/soldier_damage_2.ogg",
	],
	&"defeat": [
		"res://assets/audio/soldiers/death/soldier_defeat_0.ogg",
		"res://assets/audio/soldiers/death/soldier_defeat_1.ogg",
		"res://assets/audio/soldiers/death/soldier_defeat_2.ogg",
	],
	# --- ENVIRONMENT ---
	&"victory_cheer": [
		"res://assets/audio/environment/victory_cheer_0.ogg",
	],
	&"defeat_crowd": [
		"res://assets/audio/environment/defeat_crowd_0.ogg",
	],
	&"battle_horn": [
		"res://assets/audio/environment/battle_horn_0.ogg",
	],
	&"chest_open": [
		"res://assets/audio/environment/chest_open_0.ogg",
	],
	# --- MUSIC FANFARES ---
	&"victory": [
		"res://assets/audio/music/victory_music_0.ogg",
	],
	&"loss": [
		"res://assets/audio/music/defeat_music_0.ogg",
	],
}

const MUSIC_TRACKS: Dictionary = {
	&"main_menu": "res://assets/audio/music/main_menu_music_0.ogg",
	&"campaign": "res://assets/audio/music/campaign_music_0.ogg",
	&"battle": "res://assets/audio/music/battle_music_0.ogg",
}

const AMBIENCE_TRACKS: Dictionary = {
	&"battlefield": "res://assets/audio/ambience/battlefield_ambience_0.ogg",
	&"wind": "res://assets/audio/ambience/wind_loop_0.ogg",
	&"castle": "res://assets/audio/ambience/castle_ambience_0.ogg",
	&"campfire": "res://assets/audio/ambience/campfire_0.ogg",
	&"distant_battle": "res://assets/audio/ambience/distant_battle_0.ogg",
}

# Fallback paths from existing CC0 Kenney pack (never overwritten)
const FALLBACK_SFX: Dictionary = {
	&"click": "res://assets/audio/sfx/click_0.ogg",
	&"confirm": "res://assets/audio/sfx/confirm_0.ogg",
	&"back": "res://assets/audio/sfx/back_0.ogg",
	&"start": "res://assets/audio/sfx/start_0.ogg",
	&"unlock": "res://assets/audio/sfx/unlock_0.ogg",
	&"melee_hit": "res://assets/audio/sfx/melee_hit_0.ogg",
	&"heavy_hit": "res://assets/audio/sfx/heavy_hit_0.ogg",
	&"shield_block": "res://assets/audio/sfx/shield_block_0.ogg",
	&"bow_shot": "res://assets/audio/sfx/bow_shot_0.ogg",
	&"defeat": "res://assets/audio/sfx/defeat_0.ogg",
	&"victory": "res://assets/audio/sfx/victory_0.ogg",
}

var _music_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _ui_players: Array[AudioStreamPlayer] = []
var _combat_2d_players: Array[AudioStreamPlayer2D] = []
var _combat_flat_players: Array[AudioStreamPlayer] = []
var _next_ui_idx: int = 0
var _next_2d_idx: int = 0
var _next_flat_idx: int = 0

var _stream_cache: Dictionary = {}   # path -> AudioStream (lazy loaded)
var _shuffle_bags: Dictionary = {}   # StringName -> Array[int]
var _last_variant: Dictionary = {}   # StringName -> int
var _last_play_ms: Dictionary = {}   # StringName -> int
var _current_music: StringName = &""
var _current_ambience: StringName = &""
var _music_tween: Tween = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_ensure_buses()

	_music_player = AudioStreamPlayer.new()
	_music_player.bus = &"Music"
	_music_player.volume_db = -6.0
	add_child(_music_player)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.bus = &"Music"
	_ambience_player.volume_db = -14.0
	add_child(_ambience_player)

	for i in UI_POOL_SIZE:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = &"UI"
		add_child(p)
		_ui_players.append(p)

	for i in COMBAT_2D_POOL_SIZE:
		var p2d: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
		p2d.bus = &"Combat"
		p2d.max_distance = 1800.0
		p2d.attenuation = 0.65
		add_child(p2d)
		_combat_2d_players.append(p2d)

	for i in COMBAT_FLAT_POOL_SIZE:
		var pf: AudioStreamPlayer = AudioStreamPlayer.new()
		pf.bus = &"Combat"
		add_child(pf)
		_combat_flat_players.append(pf)

	SaveManager.settings_changed.connect(apply_bus_settings)
	apply_bus_settings()


func _ensure_buses() -> void:
	# Guarantee Music / UI / Combat buses exist even if layout is reset
	for bname in [&"Music", &"UI", &"Combat"]:
		if AudioServer.get_bus_index(String(bname)) == -1:
			var idx: int = AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, String(bname))
			AudioServer.set_bus_send(idx, &"Master")


func apply_bus_settings() -> void:
	var sfx_on: bool = bool(SaveManager.get_setting("sfx_enabled", true))
	var music_on: bool = bool(SaveManager.get_setting("music_enabled", true))
	_set_bus_linear(&"Master", float(SaveManager.get_setting("master_volume", 1.0)), false)
	_set_bus_linear(&"Music", float(SaveManager.get_setting("music_volume", 0.65)), not music_on)
	_set_bus_linear(&"UI", float(SaveManager.get_setting("ui_volume", 0.90)), not sfx_on)
	_set_bus_linear(&"Combat", float(SaveManager.get_setting("combat_volume", 0.90)), not sfx_on)
	if not music_on:
		if _music_player.playing:
			_music_player.stream_paused = true
		if _ambience_player.playing:
			_ambience_player.stream_paused = true
	else:
		_music_player.stream_paused = false
		_ambience_player.stream_paused = false


func _set_bus_linear(bus_name: StringName, linear: float, muted: bool) -> void:
	var idx: int = AudioServer.get_bus_index(String(bus_name))
	if idx == -1:
		return
	var clamped: float = clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, muted or clamped <= 0.005)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(0.001, clamped)))


func set_bus_volume(bus_name: StringName, linear: float) -> void:
	match bus_name:
		&"Master": SaveManager.set_setting("master_volume", clampf(linear, 0.0, 1.0))
		&"Music": SaveManager.set_setting("music_volume", clampf(linear, 0.0, 1.0))
		&"UI": SaveManager.set_setting("ui_volume", clampf(linear, 0.0, 1.0))
		&"Combat": SaveManager.set_setting("combat_volume", clampf(linear, 0.0, 1.0))


func get_bus_names() -> Array[String]:
	var names: Array[String] = []
	for i in AudioServer.bus_count:
		names.append(AudioServer.get_bus_name(i))
	return names


func get_loaded_clip_count() -> int:
	var total: int = 0
	for k in SFX_BANKS.keys():
		for path in (SFX_BANKS[k] as Array):
			if ResourceLoader.exists(String(path)):
				total += 1
	for p in MUSIC_TRACKS.values():
		if ResourceLoader.exists(String(p)):
			total += 1
	for p in AMBIENCE_TRACKS.values():
		if ResourceLoader.exists(String(p)):
			total += 1
	return total


func get_missing_paths() -> Array[String]:
	var missing: Array[String] = []
	for k in SFX_BANKS.keys():
		for path in (SFX_BANKS[k] as Array):
			if not ResourceLoader.exists(String(path)):
				missing.append(String(path))
	for p in MUSIC_TRACKS.values():
		if not ResourceLoader.exists(String(p)):
			missing.append(String(p))
	for p in AMBIENCE_TRACKS.values():
		if not ResourceLoader.exists(String(p)):
			missing.append(String(p))
	return missing


# --- UI API ---
func play_click() -> void:
	_play_ui(&"click", 32, 0.94, 1.06, -3.5)
	_vibrate(10)


func play_confirm() -> void:
	_play_ui(&"confirm", 45, 0.96, 1.04, -2.5)
	_vibrate(16)


func play_back() -> void:
	_play_ui(&"back", 45, 0.95, 1.04, -3.0)
	_vibrate(8)


func play_popup_open() -> void:
	_play_ui(&"popup_open", 70, 0.98, 1.04, -4.0)


func play_popup_close() -> void:
	_play_ui(&"popup_close", 70, 0.96, 1.02, -4.0)


func play_unit_select() -> void:
	_play_ui(&"unit_select", 38, 0.94, 1.08, -3.0)
	_vibrate(10)


func play_error() -> void:
	_play_ui(&"error", 110, 0.96, 1.02, -2.0)
	_vibrate(24)


# --- REWARDS API ---
func play_unlock() -> void:
	_play_ui(&"unlock", 120, 1.0, 1.0, -1.5)
	_vibrate(28)


func play_coin() -> void:
	_play_ui(&"coin", 55, 0.97, 1.07, -2.5)
	_vibrate(12)


func play_coins_big() -> void:
	_play_ui(&"coins_big", 140, 0.98, 1.04, -2.0)
	_vibrate(22)


func play_achievement() -> void:
	_play_ui(&"achievement", 240, 1.0, 1.0, -1.0)
	_vibrate(32)


# --- COMBAT & SPATIAL API ---
func play_battle_event(event_name: StringName, world_pos: Vector2 = Vector2(-1.0, -1.0)) -> void:
	match event_name:
		&"start":
			_play_ui(&"start", 220, 0.98, 1.04, -1.5)
			_play_combat(&"battle_horn", Vector2(-1.0, -1.0), 400, 0.98, 1.02, -4.0)
		&"sword_swing":
			_play_combat(&"sword_swing", world_pos, 95, 0.90, 1.16, -7.5)
		&"melee_hit":
			_play_combat(&"melee_hit", world_pos, 72, 0.88, 1.16, -6.5)
		&"heavy_hit":
			_play_combat(&"heavy_hit", world_pos, 110, 0.88, 1.08, -3.5)
			_vibrate(14)
		&"spear_thrust":
			_play_combat(&"spear_thrust", world_pos, 105, 0.92, 1.14, -7.0)
		&"bow_shot":
			_play_combat(&"bow_shot", world_pos, 85, 0.90, 1.15, -6.5)
		&"arrow_fly":
			_play_combat(&"arrow_fly", world_pos, 140, 0.92, 1.12, -11.0)
		&"arrow_hit":
			_play_combat(&"arrow_hit", world_pos, 90, 0.90, 1.14, -7.5)
		&"shield_block":
			_play_combat(&"shield_block", world_pos, 95, 0.90, 1.14, -5.5)
		&"shield_break":
			_play_combat(&"shield_break", world_pos, 180, 0.92, 1.08, -3.5)
		&"hammer_swing":
			_play_combat(&"hammer_swing", world_pos, 130, 0.88, 1.06, -5.0)
		&"ground_impact":
			_play_combat(&"ground_impact", world_pos, 180, 0.90, 1.08, -3.5)
		&"critical_hit":
			_play_combat(&"critical_hit", world_pos, 160, 0.95, 1.08, -2.5)
			_vibrate(18)
		&"magic_attack":
			_play_combat(&"magic_attack", world_pos, 180, 0.94, 1.08, -4.5)
		&"explosion":
			_play_combat(&"explosion", world_pos, 220, 0.90, 1.08, -2.5)
			_vibrate(26)
		&"footstep_light":
			_play_combat(&"footstep_light", world_pos, 160, 0.90, 1.14, -14.0)
		&"footstep_heavy":
			_play_combat(&"footstep_heavy", world_pos, 210, 0.86, 1.06, -11.0)
		&"soldier_damage":
			_play_combat(&"soldier_damage", world_pos, 125, 0.88, 1.14, -9.0)
		&"battle_command":
			_play_combat(&"battle_command", Vector2(-1.0, -1.0), 1200, 0.96, 1.04, -5.5)
		&"defeat":
			_play_combat(&"defeat", world_pos, 95, 0.88, 1.12, -5.5)
		&"victory":
			stop_ambience()
			_play_ui(&"victory", 300, 1.0, 1.0, -1.5)
			_play_combat(&"victory_cheer", Vector2(-1.0, -1.0), 400, 1.0, 1.0, -5.0)
			_vibrate(35)
		&"loss":
			stop_ambience()
			_play_ui(&"loss", 300, 1.0, 1.0, -1.5)
			_play_combat(&"defeat_crowd", Vector2(-1.0, -1.0), 400, 1.0, 1.0, -6.5)


# --- MUSIC & AMBIENCE API ---
func play_music(track_key: StringName) -> void:
	if _current_music == track_key and _music_player.playing:
		return
	if not MUSIC_TRACKS.has(track_key):
		return
	var stream: AudioStream = _load_stream(String(MUSIC_TRACKS[track_key]))
	if stream == null:
		return
	_current_music = track_key
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_player.stream = stream
	_music_player.volume_db = -18.0
	_music_player.play()
	_music_player.stream_paused = not bool(SaveManager.get_setting("music_enabled", true))
	_music_tween = create_tween()
	_music_tween.tween_property(_music_player, "volume_db", -5.5, 0.65)


func stop_music() -> void:
	_current_music = &""
	if _music_player != null:
		_music_player.stop()


func play_ambience(amb_key: StringName) -> void:
	if _current_ambience == amb_key and _ambience_player.playing:
		return
	if not AMBIENCE_TRACKS.has(amb_key):
		return
	var stream: AudioStream = _load_stream(String(AMBIENCE_TRACKS[amb_key]))
	if stream == null:
		return
	_current_ambience = amb_key
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_ambience_player.stream = stream
	_ambience_player.volume_db = -15.0
	_ambience_player.play()
	_ambience_player.stream_paused = not bool(SaveManager.get_setting("music_enabled", true))


func stop_ambience() -> void:
	_current_ambience = &""
	if _ambience_player != null:
		_ambience_player.stop()


# --- INTERNALS ---
func _load_stream(path: String) -> AudioStream:
	if _stream_cache.has(path):
		return _stream_cache[path] as AudioStream
	if not ResourceLoader.exists(path):
		return null
	var s: AudioStream = load(path) as AudioStream
	_stream_cache[path] = s
	return s


func _pick_shuffled_stream(event_key: StringName) -> AudioStream:
	var paths: Array = SFX_BANKS.get(event_key, []) as Array
	var available: Array[String] = []
	for p in paths:
		var ps: String = String(p)
		if ResourceLoader.exists(ps):
			available.append(ps)
	if available.is_empty():
		if FALLBACK_SFX.has(event_key):
			return _load_stream(String(FALLBACK_SFX[event_key]))
		return null
	if available.size() == 1:
		return _load_stream(available[0])

	var bag: Array = _shuffle_bags.get(event_key, []) as Array
	if bag.is_empty():
		for i in available.size():
			bag.append(i)
		bag.shuffle()
		var prev: int = int(_last_variant.get(event_key, -1))
		if bag.size() >= 2 and int(bag[0]) == prev:
			var swap_idx: int = _rng.randi_range(1, bag.size() - 1)
			var tmp: Variant = bag[0]
			bag[0] = bag[swap_idx]
			bag[swap_idx] = tmp
		_shuffle_bags[event_key] = bag

	var chosen: int = clampi(int(bag.pop_front()), 0, available.size() - 1)
	_last_variant[event_key] = chosen
	return _load_stream(available[chosen])


func _play_ui(event_key: StringName, cooldown_ms: int, pitch_min: float, pitch_max: float, volume_db: float) -> void:
	if not bool(SaveManager.get_setting("sfx_enabled", true)):
		return
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - int(_last_play_ms.get(event_key, -99999)) < cooldown_ms:
		return
	var stream: AudioStream = _pick_shuffled_stream(event_key)
	if stream == null:
		return
	_last_play_ms[event_key] = now_ms
	var p: AudioStreamPlayer = _ui_players[_next_ui_idx]
	_next_ui_idx = (_next_ui_idx + 1) % UI_POOL_SIZE
	p.stream = stream
	p.pitch_scale = _rng.randf_range(pitch_min, pitch_max)
	p.volume_db = volume_db
	p.play()


func _active_combat_voices() -> int:
	var n: int = 0
	for p2d in _combat_2d_players:
		if p2d.playing:
			n += 1
	for pf in _combat_flat_players:
		if pf.playing:
			n += 1
	return n


func _play_combat(
	event_key: StringName,
	world_pos: Vector2,
	cooldown_ms: int,
	pitch_min: float,
	pitch_max: float,
	volume_db: float
) -> void:
	if not bool(SaveManager.get_setting("sfx_enabled", true)):
		return
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - int(_last_play_ms.get(event_key, -99999)) < cooldown_ms:
		return
	if _active_combat_voices() >= MAX_SIMULTANEOUS_COMBAT and event_key != &"defeat" and event_key != &"critical_hit":
		return
	var stream: AudioStream = _pick_shuffled_stream(event_key)
	if stream == null:
		return
	_last_play_ms[event_key] = now_ms

	if world_pos.x >= 0.0:
		var p2d: AudioStreamPlayer2D = _combat_2d_players[_next_2d_idx]
		_next_2d_idx = (_next_2d_idx + 1) % COMBAT_2D_POOL_SIZE
		p2d.global_position = world_pos
		p2d.stream = stream
		p2d.pitch_scale = _rng.randf_range(pitch_min, pitch_max)
		p2d.volume_db = volume_db
		p2d.play()
	else:
		var pf: AudioStreamPlayer = _combat_flat_players[_next_flat_idx]
		_next_flat_idx = (_next_flat_idx + 1) % COMBAT_FLAT_POOL_SIZE
		pf.stream = stream
		pf.pitch_scale = _rng.randf_range(pitch_min, pitch_max)
		pf.volume_db = volume_db
		pf.play()


func _vibrate(duration_ms: int) -> void:
	if not bool(SaveManager.get_setting("haptics_enabled", true)):
		return
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(duration_ms)
