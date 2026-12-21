class_name SandboxAI
extends RefCounted
## Difficulty profiles, tactical AI configuration, and dynamic opposing army generator
## for Battle Arena Draw's Sandbox Mode.
##
## Difficulty levels:
## - EASY     : 1.0x speed, basic line formation, simple tactics, slower reaction
## - MODERATE : 1.25x speed, balanced 2-rank formation, mixed units, improved reaction
## - HARD     : 1.5x speed, shield wedge + flanks, aggressive tactics, faster reaction
## - INSANE   : 2.0x speed, pincer phalanx with aura core, fastest AI reaction

enum Difficulty {
	EASY = 0,
	MODERATE = 1,
	HARD = 2,
	INSANE = 3,
}

static func get_speed_options() -> PackedFloat32Array:
	return PackedFloat32Array([0.5, 1.0, 1.25, 1.5, 2.0, 3.0])

const PROFILES: Array[Dictionary] = [
	{
		"id": Difficulty.EASY,
		"name": "EASY",
		"speed": 1.0,
		"formation": "Basic Line",
		"reaction_label": "Slow",
		"retarget_interval": 0.55,
		"focus_low_hp": 0.0,
		"kite_factor": 0.25,
		"aggression": 0.94,
		"min_ai_units": 10,
		"size_ratio": 0.85,
		"color": Color(0.20, 0.68, 0.28, 1.0),
	},
	{
		"id": Difficulty.MODERATE,
		"name": "MODERATE",
		"speed": 1.25,
		"formation": "Balanced Ranks",
		"reaction_label": "Normal",
		"retarget_interval": 0.30,
		"focus_low_hp": 0.25,
		"kite_factor": 0.45,
		"aggression": 1.00,
		"min_ai_units": 16,
		"size_ratio": 1.00,
		"color": Color(0.16, 0.50, 0.90, 1.0),
	},
	{
		"id": Difficulty.HARD,
		"name": "HARD",
		"speed": 1.5,
		"formation": "Shield Wedge",
		"reaction_label": "Fast",
		"retarget_interval": 0.16,
		"focus_low_hp": 0.55,
		"kite_factor": 0.65,
		"aggression": 1.08,
		"min_ai_units": 22,
		"size_ratio": 1.10,
		"color": Color(0.88, 0.48, 0.10, 1.0),
	},
	{
		"id": Difficulty.INSANE,
		"name": "INSANE",
		"speed": 2.0,
		"formation": "Pincer Phalanx",
		"reaction_label": "Fastest",
		"retarget_interval": 0.08,
		"focus_low_hp": 0.85,
		"kite_factor": 0.82,
		"aggression": 1.16,
		"min_ai_units": 28,
		"size_ratio": 1.20,
		"color": Color(0.84, 0.14, 0.16, 1.0),
	},
]


static func get_profile(diff: int) -> Dictionary:
	return PROFILES[clampi(diff, 0, PROFILES.size() - 1)]


static func get_difficulty_name(diff: int) -> String:
	return String(get_profile(diff)["name"])


static func format_speed(spd: float) -> String:
	if is_equal_approx(spd, 1.25):
		return "1.25x"
	if is_equal_approx(spd, round(spd)):
		return "%.1fx" % spd
	return "%.1fx" % spd


static func get_speed_multiplier(diff: int) -> float:
	return float(get_profile(diff)["speed"])


static func get_accent_color(diff: int) -> Color:
	return get_profile(diff)["color"] as Color


## Generates a Blue (COMPUTER ARMY) opposing formation scaled to the player's army size
## with NO fixed 50-unit cap. Uses normalized [0..1] battlefield coordinates.
static func generate_opponent_army(player_count: int, diff: int, seed_val: int) -> Array[Dictionary]:
	var p: Dictionary = get_profile(diff)
	var min_n: int = int(p["min_ai_units"])
	var ratio: float = float(p["size_ratio"])
	var target_count: int = maxi(min_n, int(round(float(maxi(1, player_count)) * ratio)))
	# Ensure even small counts stay lively while scaling smoothly into hundreds
	if player_count <= 0:
		target_count = min_n

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_val if seed_val != 0 else 771234

	var army: Array[Dictionary] = []
	match clampi(diff, 0, 3):
		Difficulty.EASY:
			_build_easy_line(army, target_count, rng)
		Difficulty.MODERATE:
			_build_moderate_ranks(army, target_count, rng)
		Difficulty.HARD:
			_build_hard_wedge(army, target_count, rng)
		Difficulty.INSANE:
			_build_insane_phalanx(army, target_count, rng)
	return army


static func _make_ai_unit(uid: StringName, nx: float, ny: float) -> Dictionary:
	var entry: Dictionary = FormationCodec.make_unit_entry(
		uid,
		int(GameState.Team.BLUE),
		Vector2(clampf(nx, 0.54, 0.85), clampf(ny, 0.22, 0.78)),
		false
	)
	entry["ai_generated"] = true
	return entry


## Easy: simple straight column of Infantry with light Archer support behind.
static func _build_easy_line(out: Array[Dictionary], total: int, rng: RandomNumberGenerator) -> void:
	var front_n: int = maxi(1, int(round(float(total) * 0.72)))
	var back_n: int = maxi(0, total - front_n)
	_place_rows(out, front_n, &"infantry", 0.64, 0.05, 0.14, 0.86, rng)
	_place_rows(out, back_n, &"archer", 0.80, 0.05, 0.18, 0.82, rng)


## Moderate: balanced 2-rank formation mixing Shield Bearers, Infantry, Spearmen, and Archers.
static func _build_moderate_ranks(out: Array[Dictionary], total: int, rng: RandomNumberGenerator) -> void:
	var front_n: int = maxi(1, int(round(float(total) * 0.42)))
	var mid_n: int = maxi(1, int(round(float(total) * 0.30)))
	var back_n: int = maxi(0, total - front_n - mid_n)
	for i in front_n:
		var uid: StringName = &"shield_bearer" if (i % 3 == 0) else &"infantry"
		var row_off: float = float(i / 14) * 0.045
		out.append(_make_ai_unit(uid, 0.62 + row_off + rng.randf_range(-0.01, 0.01), lerpf(0.12, 0.88, fmod(float(i), 14.0) / maxf(1.0, minf(13.0, float(front_n - 1))))))
	_place_rows(out, mid_n, &"spearman", 0.72, 0.045, 0.14, 0.86, rng)
	_place_rows(out, back_n, &"archer", 0.84, 0.045, 0.14, 0.86, rng)


## Hard: armored Shield Wedge spearhead, Heavy Warriors, flanking Spearmen, and Archer battery.
static func _build_hard_wedge(out: Array[Dictionary], total: int, rng: RandomNumberGenerator) -> void:
	var shield_n: int = maxi(1, int(round(float(total) * 0.24)))
	var heavy_n: int = maxi(1, int(round(float(total) * 0.14)))
	var spear_n: int = maxi(1, int(round(float(total) * 0.26)))
	var archer_n: int = maxi(0, total - shield_n - heavy_n - spear_n)

	# Curved shield wedge facing Red
	for i in shield_n:
		var col: int = i / 14
		var idx_in_col: int = i % 14
		var col_sz: int = mini(14, shield_n - col * 14)
		var t: float = (float(idx_in_col) / float(maxi(1, col_sz - 1))) if col_sz > 1 else 0.5
		var ny: float = lerpf(0.14, 0.86, t)
		var curve: float = absf(t - 0.5) * 0.14
		out.append(_make_ai_unit(&"shield_bearer", 0.58 + curve + float(col) * 0.045, ny))

	# Heavy warrior shock center
	_place_rows(out, heavy_n, &"heavy_warrior", 0.65, 0.045, 0.30, 0.70, rng)

	# Flanking spearmen (split top & bottom wings)
	var top_sp: int = spear_n / 2
	var bot_sp: int = spear_n - top_sp
	_place_rows(out, top_sp, &"spearman", 0.71, 0.042, 0.09, 0.38, rng)
	_place_rows(out, bot_sp, &"spearman", 0.71, 0.042, 0.62, 0.91, rng)

	# Wide archer volley line (clear of top-right COMPUTER ARMY label)
	_place_rows(out, archer_n, &"archer", 0.85, 0.042, 0.15, 0.90, rng)


## Insane: complex pincer phalanx with Commanders providing aura coverage, Heavy spearhead,
## dense Shield wall, flanking Spearmen wings, and wide protected Archer battery.
static func _build_insane_phalanx(out: Array[Dictionary], total: int, rng: RandomNumberGenerator) -> void:
	var cmd_n: int = maxi(1, mini(6, int(round(float(total) / 18.0))))
	var heavy_n: int = maxi(2, int(round(float(total) * 0.18)))
	var shield_n: int = maxi(2, int(round(float(total) * 0.24)))
	var spear_n: int = maxi(1, int(round(float(total) * 0.24)))
	var archer_n: int = maxi(0, total - cmd_n - heavy_n - shield_n - spear_n)

	# Deep pincer shield front
	for i in shield_n:
		var col: int = i / 16
		var idx_in_col: int = i % 16
		var col_sz: int = mini(16, shield_n - col * 16)
		var t: float = (float(idx_in_col) / float(maxi(1, col_sz - 1))) if col_sz > 1 else 0.5
		var ny: float = lerpf(0.09, 0.91, t)
		var pincer: float = (1.0 - absf(t - 0.5) * 2.0) * 0.09
		out.append(_make_ai_unit(&"shield_bearer", 0.56 + pincer + float(col) * 0.04, ny))

	# Heavy warrior punch core
	_place_rows(out, heavy_n, &"heavy_warrior", 0.66, 0.04, 0.22, 0.78, rng)

	# Commanders spaced to cover maximum allied aura area
	_place_rows(out, cmd_n, &"commander", 0.74, 0.04, 0.26, 0.74, rng)

	# Aggressive flanking spearmen
	var top_sp: int = spear_n / 2
	var bot_sp: int = spear_n - top_sp
	_place_rows(out, top_sp, &"spearman", 0.61, 0.04, 0.07, 0.30, rng)
	_place_rows(out, bot_sp, &"spearman", 0.61, 0.04, 0.70, 0.93, rng)

	# High-density archer firing line (clear of top-right COMPUTER ARMY label)
	_place_rows(out, archer_n, &"archer", 0.87, 0.038, 0.15, 0.92, rng)


static func _place_rows(
	out: Array[Dictionary],
	count: int,
	uid: StringName,
	base_nx: float,
	col_step_x: float,
	y_min: float,
	y_max: float,
	rng: RandomNumberGenerator
) -> void:
	if count <= 0:
		return
	var per_col: int = 16
	for i in count:
		var col: int = i / per_col
		var idx: int = i % per_col
		var col_sz: int = mini(per_col, count - col * per_col)
		var t: float = (float(idx) / float(maxi(1, col_sz - 1))) if col_sz > 1 else 0.5
		var nx: float = base_nx + float(col) * col_step_x + rng.randf_range(-0.008, 0.008)
		var ny: float = lerpf(y_min, y_max, t) + rng.randf_range(-0.008, 0.008)
		out.append(_make_ai_unit(uid, nx, ny))
