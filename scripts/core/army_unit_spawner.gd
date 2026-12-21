class_name ArmyUnitSpawner
extends RefCounted
## Converts freehand touch/mouse strokes into tactical unit placements using GameRules.
## Keeps spawn density, brush spread, team divider enforcement, and unit caps configurable.


const UNLIMITED: int = -1


static func get_max_units_per_team(mode: GameState.GameMode, rules: GameRules) -> int:
	if mode == GameState.GameMode.SANDBOX:
		return UNLIMITED
	return clampi(int(SaveManager.get_setting("max_units_per_team", rules.default_max_units_per_team)), 10, 60)


static func is_unlimited_mode(mode: GameState.GameMode) -> bool:
	return mode == GameState.GameMode.SANDBOX


static func is_divider_enforced(mode: GameState.GameMode, rules: GameRules) -> bool:
	if mode == GameState.GameMode.SANDBOX:
		return false
	return rules.enforce_side_divider_in_duel


static func clamp_point_to_battlefield(
	pt: Vector2,
	canvas_size: Vector2,
	team: int,
	mode: GameState.GameMode,
	rules: GameRules
) -> Vector2:
	# Keep units cleanly inside the open sunlit sandy clearing of the castle arena
	var min_x: float = maxf(rules.battlefield_padding, canvas_size.x * 0.115)
	var max_x: float = maxf(min_x + 1.0, canvas_size.x * 0.885)
	var min_y: float = maxf(rules.battlefield_padding, canvas_size.y * 0.20)
	var max_y: float = maxf(min_y + 1.0, canvas_size.y * 0.82)

	if is_divider_enforced(mode, rules):
		var mid_x: float = canvas_size.x * 0.5
		var half_gap: float = rules.center_divider_gap * 0.5
		if team == int(GameState.Team.RED):
			max_x = maxf(min_x + 1.0, mid_x - half_gap)
		else:
			min_x = minf(max_x - 1.0, mid_x + half_gap)

	return Vector2(clampf(pt.x, min_x, max_x), clampf(pt.y, min_y, max_y))


static func is_point_allowed(
	pt: Vector2,
	canvas_size: Vector2,
	team: int,
	mode: GameState.GameMode,
	rules: GameRules
) -> bool:
	if pt.x < 0.0 or pt.y < 0.0 or pt.x > canvas_size.x or pt.y > canvas_size.y:
		return false
	if not is_divider_enforced(mode, rules):
		return true
	var mid_x: float = canvas_size.x * 0.5
	var half_gap: float = rules.center_divider_gap * 0.5
	if team == int(GameState.Team.RED):
		return pt.x <= mid_x - half_gap * 0.35
	return pt.x >= mid_x + half_gap * 0.35


static func compute_units_per_dab(brush_size: float, rules: GameRules) -> int:
	var t: float = inverse_lerp(rules.min_brush_size, rules.max_brush_size, brush_size)
	t = clampf(t, 0.0, 1.0)
	return clampi(1 + int(round(t * float(rules.max_units_per_dab - 1))), 1, rules.max_units_per_dab)


static func compute_spawn_spacing(unit_def: UnitDefinition, brush_size: float, rules: GameRules) -> float:
	var unit_scale: float = (unit_def.separation_radius / 27.0) if unit_def != null else 1.0
	var t: float = clampf(inverse_lerp(rules.min_brush_size, rules.max_brush_size, brush_size), 0.0, 1.0)
	var brush_factor: float = lerpf(1.05, 0.88, t)
	return maxf(20.0, rules.base_spawn_spacing * unit_scale * brush_factor)


static func expand_dab_positions(
	center: Vector2,
	tangent: Vector2,
	brush_size: float,
	rules: GameRules,
	rng: RandomNumberGenerator
) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	var count: int = compute_units_per_dab(brush_size, rules)
	var dir: Vector2 = tangent.normalized() if tangent.length_squared() > 0.001 else Vector2.RIGHT
	var normal: Vector2 = Vector2(-dir.y, dir.x)
	var max_offset: float = brush_size * rules.brush_spread_ratio

	if count == 1:
		var jitter: Vector2 = normal * rng.randf_range(-max_offset * 0.3, max_offset * 0.3)
		positions.append(center + jitter)
		return positions

	for i in count:
		var slot: float = lerpf(-1.0, 1.0, float(i) / float(count - 1))
		var lateral: float = slot * max_offset + rng.randf_range(-4.0, 4.0)
		var along: float = rng.randf_range(-5.0, 5.0)
		positions.append(center + normal * lateral + dir * along)
	return positions


static func has_overlap(candidate_px: Vector2, existing_units: Array[Dictionary], canvas_size: Vector2, min_dist: float) -> bool:
	var min_sq: float = min_dist * min_dist
	for u in existing_units:
		var npos: Vector2 = u.get("norm_pos", Vector2.ZERO) as Vector2
		var epx: Vector2 = Vector2(npos.x * canvas_size.x, npos.y * canvas_size.y)
		if epx.distance_squared_to(candidate_px) < min_sq:
			return true
	return false
