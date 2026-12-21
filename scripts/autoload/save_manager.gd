extends Node
## Local JSON persistence manager (autoload: SaveManager).
## Stores settings, coins, unlocked units, formations, battle stats, and achievements.

signal settings_changed()
signal economy_changed(coins: int)
signal unit_unlocked(unit_id: StringName)

const SAVE_PATH: String = "user://battle_arena_draw_save.json"
const SAVE_VERSION: int = 1

var data: Dictionary = {}


func _ready() -> void:
	data = _default_save_data()
	load_data()


func _default_save_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"coins": 1000,
		"gems": 50,
		"last_daily_claim_day": "",
		"unlocked_units": ["infantry", "archer", "spearman", "shield_bearer"],
		"campaign_unlocked_level": 1,
		"settings": {
			"sfx_enabled": true,
			"music_enabled": true,
			"master_volume": 1.0,
			"music_volume": 0.65,
			"ui_volume": 0.90,
			"combat_volume": 0.90,
			"haptics_enabled": true,
			"show_grid": false,
			"show_health_bars": true,
			"max_units_per_team": 50,
			"default_battle_speed": 1.0,
		},
		"stats": {
			"battles_played": 0,
			"red_wins": 0,
			"blue_wins": 0,
			"draws": 0,
			"total_units_deployed": 0,
			"total_units_defeated": 0,
			"sandbox_battles": 0,
			"sandbox_player_wins": 0,
			"sandbox_ai_wins": 0,
			"sandbox_draws": 0,
			"sandbox_total_kills": 0,
			"sandbox_largest_army": 0,
			"sandbox_wins_easy": 0,
			"sandbox_wins_moderate": 0,
			"sandbox_wins_hard": 0,
			"sandbox_wins_insane": 0,
		},
		"achievements": [],
		"formations": {},
	}


func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		save_data()
		return
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_warning("SaveManager: unable to read %s" % SAVE_PATH)
		return
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("SaveManager: invalid JSON in save file, restoring defaults.")
		data = _default_save_data()
		save_data()
		return
	var merged: Dictionary = _default_save_data()
	_deep_merge(merged, parsed as Dictionary)
	data = merged


func save_data() -> void:
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("SaveManager: unable to write %s" % SAVE_PATH)
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()


func get_setting(key: String, fallback: Variant = null) -> Variant:
	var settings: Dictionary = data.get("settings", {})
	return settings.get(key, fallback)


func set_setting(key: String, value: Variant) -> void:
	var settings: Dictionary = data.get("settings", {})
	settings[key] = value
	data["settings"] = settings
	save_data()
	settings_changed.emit()


func reset_settings() -> void:
	data["settings"] = _default_save_data()["settings"]
	save_data()
	settings_changed.emit()


func get_coins() -> int:
	return int(data.get("coins", 0))


func get_gems() -> int:
	return int(data.get("gems", 50))


func add_gems(amount: int) -> void:
	data["gems"] = maxi(0, get_gems() + amount)
	save_data()
	economy_changed.emit(get_coins())


func get_player_level() -> int:
	var battles: int = get_stat("battles_played", 0)
	return 1 + int(floor(float(battles) / 3.0))


func get_player_xp_ratio() -> float:
	var battles: int = get_stat("battles_played", 0)
	return float(battles % 3) / 3.0


func can_claim_daily_reward() -> bool:
	var today: String = Time.get_date_string_from_system()
	return String(data.get("last_daily_claim_day", "")) != today


func claim_daily_reward() -> Dictionary:
	if not can_claim_daily_reward():
		return {"claimed": false, "coins": 0, "gems": 0}
	data["last_daily_claim_day"] = Time.get_date_string_from_system()
	var coin_gift: int = 100
	var gem_gift: int = 10
	data["coins"] = get_coins() + coin_gift
	data["gems"] = get_gems() + gem_gift
	save_data()
	economy_changed.emit(get_coins())
	return {"claimed": true, "coins": coin_gift, "gems": gem_gift}


func add_coins(amount: int) -> void:
	data["coins"] = maxi(0, get_coins() + amount)
	save_data()
	economy_changed.emit(get_coins())


func is_unit_unlocked(unit_id: StringName) -> bool:
	var unlocked: Array = data.get("unlocked_units", [])
	return unlocked.has(String(unit_id))


func try_unlock_unit(def: UnitDefinition) -> bool:
	if def == null:
		return false
	if is_unit_unlocked(def.id):
		return true
	if get_coins() < def.unlock_coin_cost:
		return false
	data["coins"] = get_coins() - def.unlock_coin_cost
	var unlocked: Array = data.get("unlocked_units", [])
	unlocked.append(String(def.id))
	data["unlocked_units"] = unlocked
	save_data()
	economy_changed.emit(get_coins())
	unit_unlocked.emit(def.id)
	return true


func get_stat(key: String, fallback: int = 0) -> int:
	var stats: Dictionary = data.get("stats", {})
	return int(stats.get(key, fallback))


func get_formations() -> Dictionary:
	return data.get("formations", {}) as Dictionary


func save_formation(slot_name: String, encoded_data: String) -> void:
	var clean_name: String = slot_name.strip_edges()
	if clean_name.is_empty():
		return
	var formations: Dictionary = get_formations().duplicate(true)
	formations[clean_name] = {
		"code": encoded_data,
		"updated_at": int(Time.get_unix_time_from_system()),
	}
	data["formations"] = formations
	save_data()


func delete_formation(slot_name: String) -> void:
	var formations: Dictionary = get_formations().duplicate(true)
	if formations.erase(slot_name):
		data["formations"] = formations
		save_data()


func get_achievements() -> Array:
	return data.get("achievements", []) as Array


func unlock_achievement(ach_id: String) -> bool:
	var list: Array = data.get("achievements", [])
	if list.has(ach_id):
		return false
	list.append(ach_id)
	data["achievements"] = list
	return true


func record_battle_result(result: Dictionary) -> Array[String]:
	var newly_unlocked: Array[String] = []
	var stats: Dictionary = data.get("stats", {})
	stats["battles_played"] = int(stats.get("battles_played", 0)) + 1

	var winner: int = int(result.get("winner", -1))
	if winner == int(GameState.Team.RED):
		stats["red_wins"] = int(stats.get("red_wins", 0)) + 1
	elif winner == int(GameState.Team.BLUE):
		stats["blue_wins"] = int(stats.get("blue_wins", 0)) + 1
	else:
		stats["draws"] = int(stats.get("draws", 0)) + 1

	var red_total: int = int(result.get("red_total", 0))
	var blue_total: int = int(result.get("blue_total", 0))
	var total_kills: int = int(result.get("red_kills", 0)) + int(result.get("blue_kills", 0))
	stats["total_units_deployed"] = int(stats.get("total_units_deployed", 0)) + red_total + blue_total
	stats["total_units_defeated"] = int(stats.get("total_units_defeated", 0)) + total_kills
	var is_sandbox: bool = bool(result.get("is_sandbox", false))
	if is_sandbox:
		stats["sandbox_battles"] = int(stats.get("sandbox_battles", 0)) + 1
		stats["sandbox_total_kills"] = int(stats.get("sandbox_total_kills", 0)) + total_kills
		stats["sandbox_largest_army"] = maxi(int(stats.get("sandbox_largest_army", 0)), red_total + blue_total)
		if winner == int(GameState.Team.RED):
			stats["sandbox_player_wins"] = int(stats.get("sandbox_player_wins", 0)) + 1
			var diff_keys: Array[String] = ["sandbox_wins_easy", "sandbox_wins_moderate", "sandbox_wins_hard", "sandbox_wins_insane"]
			var d_idx: int = clampi(int(result.get("sandbox_difficulty", 0)), 0, 3)
			var dk: String = diff_keys[d_idx]
			stats[dk] = int(stats.get(dk, 0)) + 1
		elif winner == int(GameState.Team.BLUE):
			stats["sandbox_ai_wins"] = int(stats.get("sandbox_ai_wins", 0)) + 1
		else:
			stats["sandbox_draws"] = int(stats.get("sandbox_draws", 0)) + 1
	data["stats"] = stats

	# Sandbox never grants campaign progression, coins, or campaign achievements
	if is_sandbox:
		save_data()
		return newly_unlocked

	var coins_earned: int = int(result.get("coins_earned", 0))
	if coins_earned > 0:
		data["coins"] = get_coins() + coins_earned

	# Campaign progression when player (Red) wins
	if bool(result.get("is_campaign", false)) and winner == int(GameState.Team.RED):
		var stage_idx: int = int(result.get("campaign_stage", 0))
		var unlocked_lvl: int = int(data.get("campaign_unlocked_level", 1))
		var next_lvl: int = clampi(stage_idx + 2, 1, CampaignPresets.get_campaign_stage_count())
		if next_lvl > unlocked_lvl:
			data["campaign_unlocked_level"] = next_lvl
		if stage_idx >= CampaignPresets.get_campaign_stage_count() - 1:
			if unlock_achievement("campaign_clear"):
				newly_unlocked.append("Campaign Champion")

	# Achievement checks
	if unlock_achievement("first_battle"):
		newly_unlocked.append("First Clash")
	if (red_total + blue_total) >= 50 and unlock_achievement("big_army"):
		newly_unlocked.append("Grand Army (50+ Units)")
	if float(result.get("duration", 999.0)) <= 12.0 and winner != -1 and unlock_achievement("speed_win"):
		newly_unlocked.append("Swift Victory (<12s)")
	if int(stats.get("battles_played", 0)) >= 5 and unlock_achievement("veteran"):
		newly_unlocked.append("Veteran Tactician (5 Battles)")

	save_data()
	economy_changed.emit(get_coins())
	return newly_unlocked


func _deep_merge(target: Dictionary, source: Dictionary) -> void:
	for k in source.keys():
		if target.has(k) and typeof(target[k]) == TYPE_DICTIONARY and typeof(source[k]) == TYPE_DICTIONARY:
			_deep_merge(target[k], source[k])
		else:
			target[k] = source[k]
