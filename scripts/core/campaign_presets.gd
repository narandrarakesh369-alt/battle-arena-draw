class_name CampaignPresets
extends RefCounted
## Built-in preset armies for Quick Skirmish, starter Custom Battle demos,
## and progressive Campaign stages (Stage 1-5).
## All positions are normalized [0..1] battlefield coordinates.


static func get_campaign_stage_count() -> int:
	return 5


static func get_campaign_stage_name(stage_index: int) -> String:
	match stage_index:
		0:
			return "Stage 1: Outpost Line"
		1:
			return "Stage 2: Archer Ridge"
		2:
			return "Stage 3: Pike Wall"
		3:
			return "Stage 4: Iron Vanguard"
		4:
			return "Stage 5: Captain's Stand"
		_:
			return "Stage %d" % (stage_index + 1)


static func get_campaign_enemy_units(stage_index: int) -> Array[Dictionary]:
	var units: Array[Dictionary] = []
	match stage_index:
		0:
			_add_line(units, &"infantry", GameState.Team.BLUE, 0.72, 0.25, 0.75, 6, true)
			_add_line(units, &"archer", GameState.Team.BLUE, 0.84, 0.35, 0.65, 3, true)
		1:
			_add_line(units, &"shield_bearer", GameState.Team.BLUE, 0.68, 0.28, 0.72, 4, true)
			_add_line(units, &"archer", GameState.Team.BLUE, 0.82, 0.18, 0.82, 7, true)
		2:
			_add_line(units, &"spearman", GameState.Team.BLUE, 0.68, 0.18, 0.82, 8, true)
			_add_line(units, &"infantry", GameState.Team.BLUE, 0.77, 0.25, 0.75, 4, true)
			_add_line(units, &"archer", GameState.Team.BLUE, 0.86, 0.25, 0.75, 4, true)
		3:
			_add_line(units, &"shield_bearer", GameState.Team.BLUE, 0.66, 0.24, 0.76, 5, true)
			_add_line(units, &"heavy_warrior", GameState.Team.BLUE, 0.74, 0.30, 0.70, 3, true)
			_add_line(units, &"spearman", GameState.Team.BLUE, 0.80, 0.22, 0.78, 5, true)
			_add_line(units, &"archer", GameState.Team.BLUE, 0.88, 0.28, 0.72, 5, true)
		_:
			_add_line(units, &"shield_bearer", GameState.Team.BLUE, 0.65, 0.20, 0.80, 6, true)
			_add_line(units, &"heavy_warrior", GameState.Team.BLUE, 0.72, 0.28, 0.72, 4, true)
			units.append(FormationCodec.make_unit_entry(&"commander", GameState.Team.BLUE, Vector2(0.79, 0.50), true))
			_add_line(units, &"spearman", GameState.Team.BLUE, 0.80, 0.18, 0.38, 4, true)
			_add_line(units, &"spearman", GameState.Team.BLUE, 0.80, 0.62, 0.82, 4, true)
			_add_line(units, &"archer", GameState.Team.BLUE, 0.89, 0.20, 0.80, 6, true)
	return units


static func get_balanced_skirmish() -> Array[Dictionary]:
	var units: Array[Dictionary] = []
	# Red army (left)
	_add_line(units, &"shield_bearer", GameState.Team.RED, 0.34, 0.28, 0.72, 4, false)
	_add_line(units, &"infantry", GameState.Team.RED, 0.27, 0.20, 0.80, 6, false)
	_add_line(units, &"spearman", GameState.Team.RED, 0.21, 0.26, 0.74, 4, false)
	_add_line(units, &"archer", GameState.Team.RED, 0.13, 0.22, 0.78, 5, false)
	# Blue army (right)
	_add_line(units, &"shield_bearer", GameState.Team.BLUE, 0.66, 0.28, 0.72, 4, false)
	_add_line(units, &"infantry", GameState.Team.BLUE, 0.73, 0.20, 0.80, 6, false)
	_add_line(units, &"spearman", GameState.Team.BLUE, 0.79, 0.26, 0.74, 4, false)
	_add_line(units, &"archer", GameState.Team.BLUE, 0.87, 0.22, 0.78, 5, false)
	return units


static func get_demo_clash() -> Array[Dictionary]:
	var units: Array[Dictionary] = []
	_add_line(units, &"infantry", GameState.Team.RED, 0.30, 0.26, 0.74, 5, false)
	_add_line(units, &"archer", GameState.Team.RED, 0.18, 0.32, 0.68, 3, false)
	_add_line(units, &"infantry", GameState.Team.BLUE, 0.70, 0.26, 0.74, 5, false)
	_add_line(units, &"archer", GameState.Team.BLUE, 0.82, 0.32, 0.68, 3, false)
	return units


static func _add_line(
	out_units: Array[Dictionary],
	unit_id: StringName,
	team: GameState.Team,
	nx: float,
	ny_start: float,
	ny_end: float,
	count: int,
	locked: bool
) -> void:
	if count <= 0:
		return
	if count == 1:
		out_units.append(FormationCodec.make_unit_entry(unit_id, int(team), Vector2(nx, (ny_start + ny_end) * 0.5), locked))
		return
	for i in count:
		var t: float = float(i) / float(count - 1)
		var ny: float = lerpf(ny_start, ny_end, t)
		out_units.append(FormationCodec.make_unit_entry(unit_id, int(team), Vector2(nx, ny), locked))
