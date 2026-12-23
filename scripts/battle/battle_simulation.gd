class_name BattleSimulation
extends RefCounted
## Custom lightweight 2D battle simulation engine for Battle Arena Draw.
## - Deterministic RNG seeded from GameState.battle_seed (replay ready)
## - Team-aware enemy detection, separation steering, melee & pooled ranged combat
## - Commander damage aura, armor mitigation, knockback, hit flashes, ghost fade
## - Object-pooled projectiles and visual effects (zero mid-battle node allocations)
## - Real victory detection and comprehensive statistics report

signal counts_changed(red_alive: int, blue_alive: int)
signal battle_finished(result: Dictionary)
signal sound_event(event_name: StringName)
signal spatial_sound_event(event_name: StringName, pos: Vector2)
signal performance_warning(message: String)

const WINNER_DRAW: int = -1
const RETARGET_INTERVAL: float = 0.22
const MAX_SIM_TIME: float = 120.0
const FIXED_STEP_CAP: float = 0.05
const SPATIAL_CELL_SIZE: float = 56.0

var arena_size: Vector2 = Vector2(1180.0, 600.0)
var rules: GameRules = null
var seed_value: int = 1
var is_running: bool = false
var is_paused: bool = false
var is_finished: bool = false
var is_sandbox: bool = false
var sandbox_difficulty: int = 0
var speed_multiplier: float = 1.0
var elapsed_time: float = 0.0
var _ai_profile: Dictionary = {}
var _perf_warned: bool = false
var _slow_tick_streak: int = 0

var units: Array[BattleUnit] = []
var projectiles: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var replay_events: Array[Dictionary] = []

var red_initial: int = 0
var blue_initial: int = 0
var red_alive: int = 0
var blue_alive: int = 0
var red_hp_sum: float = 0.0
var red_max_hp_sum: float = 0.0
var blue_hp_sum: float = 0.0
var blue_max_hp_sum: float = 0.0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _next_proj_idx: int = 0
var _next_fx_idx: int = 0
var _aura_timer: float = 0.0
var _last_reported_red: int = -1
var _last_reported_blue: int = -1
var _spatial_grid: Dictionary = {}
var _grid_cols: int = 1


func setup(draft_units: Array[Dictionary], p_arena_size: Vector2, p_rules: GameRules, p_seed: int) -> void:
	rules = p_rules if p_rules != null else GameRules.new()
	arena_size = Vector2(maxf(320.0, p_arena_size.x), maxf(240.0, p_arena_size.y))
	seed_value = p_seed if p_seed != 0 else 1
	_rng.seed = seed_value
	_grid_cols = maxi(1, int(ceil(arena_size.x / SPATIAL_CELL_SIZE)) + 2)

	elapsed_time = 0.0
	is_finished = false
	is_paused = false
	is_running = true
	is_sandbox = GameState.current_mode == GameState.GameMode.SANDBOX
	sandbox_difficulty = clampi(GameState.sandbox_difficulty, 0, 3)
	_ai_profile = SandboxAI.get_profile(sandbox_difficulty) if is_sandbox else {}
	_perf_warned = false
	_slow_tick_streak = 0
	_aura_timer = 0.0
	_last_reported_red = -1
	_last_reported_blue = -1
	replay_events.clear()
	units.clear()

	# Count draft size & archers first so object pools scale gracefully for huge Sandbox battles
	var draft_count: int = draft_units.size()
	var archer_count: int = 0
	for entry in draft_units:
		if StringName(entry.get("unit_id", &"")) == &"archer":
			archer_count += 1
	_init_pools(draft_count, archer_count)

	var pad: float = rules.battlefield_padding
	var next_id: int = 0
	red_initial = 0
	blue_initial = 0
	red_max_hp_sum = 0.0
	blue_max_hp_sum = 0.0

	var min_x: float = maxf(pad, arena_size.x * 0.11)
	var max_x: float = maxf(min_x + 1.0, arena_size.x * 0.89)
	var min_y: float = maxf(pad, arena_size.y * 0.19)
	var max_y: float = maxf(min_y + 1.0, arena_size.y * 0.83)
	for entry in draft_units:
		var uid: StringName = StringName(entry.get("unit_id", &"infantry"))
		var def: UnitDefinition = UnitCatalog.get_by_id(uid)
		if def == null:
			continue
		var team: int = clampi(int(entry.get("team", 0)), 0, 1)
		var norm: Vector2 = entry.get("norm_pos", Vector2(0.5, 0.5)) as Vector2
		var pos: Vector2 = Vector2(
			clampf(norm.x * arena_size.x, min_x, max_x),
			clampf(norm.y * arena_size.y, min_y, max_y)
		)
		var bu: BattleUnit = BattleUnit.new()
		bu.setup(next_id, def, team, pos, _rng.randf_range(0.0, TAU))
		units.append(bu)
		next_id += 1
		if team == int(GameState.Team.RED):
			red_initial += 1
			red_max_hp_sum += def.max_health
		else:
			blue_initial += 1
			blue_max_hp_sum += def.max_health

	_recompute_team_totals()
	_update_commander_auras()


func _init_pools(unit_count: int = 100, archer_count: int = 20) -> void:
	projectiles.clear()
	var psize: int = maxi(rules.projectile_pool_size, archer_count * 4)
	for i in psize:
		projectiles.append({
			"active": false,
			"team": 0,
			"pos": Vector2.ZERO,
			"vel": Vector2.ZERO,
			"damage": 0.0,
			"knockback": 0.0,
			"source_id": -1,
			"life": 0.0,
			"max_life": 1.0,
		})
	_next_proj_idx = 0

	effects.clear()
	var esize: int = clampi(maxi(rules.effect_pool_size, unit_count * 2), 96, 360)
	for i in esize:
		effects.append({
			"active": false,
			"kind": 0,  # 0=hit spark, 1=slash arc, 2=death puff
			"pos": Vector2.ZERO,
			"dir": Vector2.RIGHT,
			"color": Color.WHITE,
			"radius": 10.0,
			"life": 0.0,
			"max_life": 0.25,
		})
	_next_fx_idx = 0


func step(raw_delta: float) -> void:
	if is_paused:
		return
	var dt: float = minf(raw_delta, FIXED_STEP_CAP) * speed_multiplier
	if dt <= 0.0:
		return

	if is_finished:
		# Keep fading fallen markers and finishing death puffs smoothly after victory.
		for u in units:
			if not u.alive and u.death_alpha > 0.0:
				u.death_progress = minf(1.0, u.death_progress + dt * 1.45)
				u.death_alpha = maxf(0.0, u.death_alpha - dt * 0.55)
		_tick_effects(dt)
		return

	if not is_running:
		return

	# Sub-step high speeds so arrows & steering stay accurate at 1.25x-3x
	var t_start: int = Time.get_ticks_usec()
	var steps: int = maxi(1, int(ceil(dt / 0.02)))
	var sub_dt: float = dt / float(steps)
	for _s in steps:
		_tick(sub_dt)
		if is_finished:
			break
	# Graceful runtime performance warning if sustained simulation steps get heavy
	var step_ms: float = float(Time.get_ticks_usec() - t_start) / 1000.0
	if step_ms > 15.0:
		_slow_tick_streak += 1
		if _slow_tick_streak >= 10 and not _perf_warned:
			_perf_warned = true
			performance_warning.emit("Heavy battle (%d units): frame rate may dip on mobile." % units.size())
	else:
		_slow_tick_streak = maxi(0, _slow_tick_streak - 1)


func _tick(dt: float) -> void:
	elapsed_time += dt

	# Periodically refresh Commander aura buffs
	_aura_timer -= dt
	if _aura_timer <= 0.0:
		_aura_timer = 0.25
		_update_commander_auras()

	var pad: float = rules.battlefield_padding
	var count: int = units.size()
	_rebuild_spatial_grid()

	# Update units
	for i in count:
		var u: BattleUnit = units[i]
		if not u.alive:
			u.death_progress = minf(1.0, u.death_progress + dt * 1.45)
			u.death_alpha = maxf(0.0, u.death_alpha - dt * 0.52)
			continue

		u.bob_phase += dt * 7.5
		if u.hit_flash > 0.0:
			u.hit_flash = maxf(0.0, u.hit_flash - dt / maxf(0.04, rules.hit_flash_duration))
		if u.attack_swing > 0.0:
			u.attack_swing = maxf(0.0, u.attack_swing - dt * 3.8)
		if u.cooldown_timer > 0.0:
			u.cooldown_timer -= dt

		# Acquire or refresh enemy target (difficulty-aware reaction & intelligence for AI in Sandbox)
		var is_ai_unit: bool = is_sandbox and u.team == int(GameState.Team.BLUE)
		u.retarget_timer -= dt
		var target: BattleUnit = _get_valid_target(u)
		if target == null or u.retarget_timer <= 0.0:
			var interval: float = float(_ai_profile.get("retarget_interval", RETARGET_INTERVAL)) if is_ai_unit else RETARGET_INTERVAL
			u.retarget_timer = interval + _rng.randf_range(0.0, 0.06)
			target = _find_best_enemy(u, is_ai_unit)
			u.target_id = target.id if target != null else -1

		# Steering: pursue target + separation from nearby units
		var move_vec: Vector2 = Vector2.ZERO
		if target != null:
			var to_target: Vector2 = target.pos - u.pos
			var dist: float = to_target.length()
			if dist > 0.01:
				var dir: Vector2 = to_target / dist
				u.facing_x = 1.0 if dir.x >= 0.0 else -1.0
				var desired_range: float = u.def.attack_range
				var spd_factor: float = float(_ai_profile.get("aggression", 1.0)) if is_ai_unit else 1.0
				var kite_factor: float = float(_ai_profile.get("kite_factor", 0.45)) if is_ai_unit else 0.45
				if dist > desired_range:
					move_vec += dir * (u.def.move_speed * spd_factor)
				elif u.def.attack_style == UnitDefinition.AttackStyle.RANGED and dist < desired_range * 0.45:
					# Slight kiting step backward when enemies get too close
					move_vec -= dir * (u.def.move_speed * kite_factor)

				if dist <= desired_range + 4.0 and u.cooldown_timer <= 0.0:
					_perform_attack(u, target, dir)

		# Lightweight spatial-grid separation steering (~O(N) on 100+ units)
		var sep_vec: Vector2 = Vector2.ZERO
		var my_sep: float = u.def.separation_radius
		var cx: int = int(floor(u.pos.x / SPATIAL_CELL_SIZE))
		var cy: int = int(floor(u.pos.y / SPATIAL_CELL_SIZE))
		for oy in range(-1, 2):
			var row_key: int = (cy + oy) * _grid_cols
			for ox in range(-1, 2):
				var bucket_key: int = row_key + (cx + ox)
				if not _spatial_grid.has(bucket_key):
					continue
				var bucket: Array = _spatial_grid[bucket_key] as Array
				for other_idx in bucket:
					var j: int = int(other_idx)
					if j == i:
						continue
					var other: BattleUnit = units[j]
					var diff: Vector2 = u.pos - other.pos
					var min_d: float = (my_sep + other.def.separation_radius) * 0.52
					var d_sq: float = diff.length_squared()
					if d_sq > 0.0001 and d_sq < min_d * min_d:
						var d: float = sqrt(d_sq)
						var push: float = (min_d - d) / min_d
						var mass_ratio: float = clampf(other.def.mass / maxf(0.2, u.def.mass), 0.4, 2.0)
						sep_vec += (diff / d) * (push * 115.0 * mass_ratio)

		u.vel = move_vec + sep_vec
		u.pos += (u.vel + u.knockback_vel) * dt
		u.knockback_vel = u.knockback_vel.move_toward(Vector2.ZERO, 420.0 * dt)

		u.pos.x = clampf(u.pos.x, maxf(pad, arena_size.x * 0.11), arena_size.x * 0.89)
		u.pos.y = clampf(u.pos.y, maxf(pad, arena_size.y * 0.19), arena_size.y * 0.83)

	# Update pooled projectiles
	_tick_projectiles(dt)

	# Update pooled VFX
	_tick_effects(dt)

	# Recompute counts & check victory
	_recompute_team_totals()
	if not is_finished:
		if red_alive == 0 and blue_alive == 0:
			_finish_battle(WINNER_DRAW)
		elif blue_alive == 0:
			_finish_battle(int(GameState.Team.RED))
		elif red_alive == 0:
			_finish_battle(int(GameState.Team.BLUE))
		elif elapsed_time >= MAX_SIM_TIME:
			# Time limit tie-breaker by remaining HP percentage
			var red_pct: float = red_hp_sum / maxf(1.0, red_max_hp_sum)
			var blue_pct: float = blue_hp_sum / maxf(1.0, blue_max_hp_sum)
			if absf(red_pct - blue_pct) < 0.02:
				_finish_battle(WINNER_DRAW)
			else:
				_finish_battle(int(GameState.Team.RED) if red_pct > blue_pct else int(GameState.Team.BLUE))


func _update_commander_auras() -> void:
	for u in units:
		u.damage_multiplier = 1.0
	for cmd in units:
		if not cmd.alive or cmd.def.aura_radius <= 0.0 or cmd.def.aura_damage_bonus <= 0.0:
			continue
		var r_sq: float = cmd.def.aura_radius * cmd.def.aura_radius
		for ally in units:
			if not ally.alive or ally.team != cmd.team:
				continue
			if cmd.pos.distance_squared_to(ally.pos) <= r_sq:
				ally.damage_multiplier = maxf(ally.damage_multiplier, 1.0 + cmd.def.aura_damage_bonus)


func _get_valid_target(u: BattleUnit) -> BattleUnit:
	if u.target_id < 0 or u.target_id >= units.size():
		return null
	var candidate: BattleUnit = units[u.target_id]
	if candidate.alive and candidate.team != u.team:
		return candidate
	return null


func _find_best_enemy(u: BattleUnit, smart_ai: bool) -> BattleUnit:
	var focus_low: float = float(_ai_profile.get("focus_low_hp", 0.0)) if smart_ai else 0.0
	# Fast local spatial-grid search first (keeps large 200-500+ unit battles snappy)
	var cx: int = int(floor(u.pos.x / SPATIAL_CELL_SIZE))
	var cy: int = int(floor(u.pos.y / SPATIAL_CELL_SIZE))
	var best: BattleUnit = null
	var best_score: float = INF
	for ring in range(0, 4):
		var found_in_ring: bool = false
		for oy in range(-ring, ring + 1):
			var row_key: int = (cy + oy) * _grid_cols
			for ox in range(-ring, ring + 1):
				if ring > 0 and absi(ox) != ring and absi(oy) != ring:
					continue
				var bucket_key: int = row_key + (cx + ox)
				if not _spatial_grid.has(bucket_key):
					continue
				var bucket: Array = _spatial_grid[bucket_key] as Array
				for idx in bucket:
					var other: BattleUnit = units[int(idx)]
					if not other.alive or other.team == u.team:
						continue
					found_in_ring = true
					var d_sq: float = u.pos.distance_squared_to(other.pos)
					var score: float = d_sq
					if focus_low > 0.0:
						var hp_pct: float = other.hp / maxf(1.0, other.max_hp)
						score *= lerpf(1.0, 0.55 + hp_pct * 0.65, focus_low)
					if score < best_score:
						best_score = score
						best = other
		if found_in_ring and best != null:
			return best

	# Fallback full scan when enemies are far across the arena
	for other in units:
		if not other.alive or other.team == u.team:
			continue
		var d_sq: float = u.pos.distance_squared_to(other.pos)
		var score: float = d_sq
		if focus_low > 0.0:
			var hp_pct: float = other.hp / maxf(1.0, other.max_hp)
			score *= lerpf(1.0, 0.55 + hp_pct * 0.65, focus_low)
		if score < best_score:
			best_score = score
			best = other
	return best


func _perform_attack(attacker: BattleUnit, target: BattleUnit, dir: Vector2) -> void:
	attacker.cooldown_timer = attacker.def.attack_cooldown
	attacker.attack_swing = 1.0
	var dmg: float = attacker.def.damage * attacker.damage_multiplier

	if attacker.def.attack_style == UnitDefinition.AttackStyle.RANGED:
		_spawn_projectile(attacker, target, dir, dmg)
		_emit_sfx(&"bow_shot", attacker.pos)
	else:
		var is_crit: bool = _rng.randf() < 0.08
		var hit_dmg: float = dmg * (1.45 if is_crit else 1.0)
		_apply_damage(target, attacker.id, hit_dmg, dir * attacker.def.knockback_force)
		_spawn_effect(1, attacker.pos + dir * (attacker.def.radius + 10.0), dir, GameState.get_team_color(attacker.team as GameState.Team), attacker.def.radius * (1.35 if is_crit else 1.15), 0.16)
		if is_crit:
			_emit_sfx(&"critical_hit", target.pos)
		elif target.def.unit_type == UnitDefinition.UnitType.SHIELD_BEARER:
			_emit_sfx(&"shield_block", target.pos)
		elif attacker.def.unit_type == UnitDefinition.UnitType.HEAVY_WARRIOR:
			_emit_sfx(&"heavy_hit", target.pos)
		elif attacker.def.unit_type == UnitDefinition.UnitType.SPEARMAN:
			_emit_sfx(&"spear_thrust", attacker.pos)
		else:
			_emit_sfx(&"melee_hit", target.pos)


func _emit_sfx(ev: StringName, pos: Vector2) -> void:
	sound_event.emit(ev)
	spatial_sound_event.emit(ev, pos)


func _spawn_projectile(attacker: BattleUnit, target: BattleUnit, dir: Vector2, dmg: float) -> void:
	var p: Dictionary = projectiles[_next_proj_idx]
	_next_proj_idx = (_next_proj_idx + 1) % projectiles.size()
	var spd: float = maxf(180.0, attacker.def.projectile_speed)
	var dist: float = attacker.pos.distance_to(target.pos)
	var lead_time: float = clampf(dist / spd, 0.05, 0.75)
	var aim_pos: Vector2 = target.pos + target.vel * (lead_time * 0.35)
	var aim_dir: Vector2 = (aim_pos - attacker.pos).normalized()
	if aim_dir.length_squared() < 0.01:
		aim_dir = dir

	p["active"] = true
	p["team"] = attacker.team
	p["pos"] = attacker.pos + Vector2(0.0, -6.0) + aim_dir * 8.0
	p["vel"] = aim_dir * spd
	p["damage"] = dmg
	p["knockback"] = attacker.def.knockback_force
	p["source_id"] = attacker.id
	p["life"] = 0.0
	p["max_life"] = minf(1.8, (attacker.def.attack_range * 1.45) / spd)


func _rebuild_spatial_grid() -> void:
	_spatial_grid.clear()
	for i in units.size():
		var u: BattleUnit = units[i]
		if not u.alive:
			continue
		var cx: int = int(floor(u.pos.x / SPATIAL_CELL_SIZE))
		var cy: int = int(floor(u.pos.y / SPATIAL_CELL_SIZE))
		var key: int = cy * _grid_cols + cx
		if not _spatial_grid.has(key):
			_spatial_grid[key] = []
		(_spatial_grid[key] as Array).append(i)


func _tick_projectiles(dt: float) -> void:
	for p in projectiles:
		if not bool(p["active"]):
			continue
		p["life"] = float(p["life"]) + dt
		if float(p["life"]) >= float(p["max_life"]):
			p["active"] = false
			continue
		var pos: Vector2 = (p["pos"] as Vector2) + (p["vel"] as Vector2) * dt
		p["pos"] = pos
		var team: int = int(p["team"])

		# Check collision against opposing alive units via spatial grid
		var cx: int = int(floor(pos.x / SPATIAL_CELL_SIZE))
		var cy: int = int(floor(pos.y / SPATIAL_CELL_SIZE))
		var hit: bool = false
		for oy in range(-1, 2):
			if hit:
				break
			var row_key: int = (cy + oy) * _grid_cols
			for ox in range(-1, 2):
				var bucket_key: int = row_key + (cx + ox)
				if not _spatial_grid.has(bucket_key):
					continue
				var bucket: Array = _spatial_grid[bucket_key] as Array
				for u_idx in bucket:
					var u: BattleUnit = units[int(u_idx)]
					if not u.alive or u.team == team:
						continue
					var hit_r: float = u.def.radius + 5.0
					if pos.distance_squared_to(u.pos) <= hit_r * hit_r:
						var dir: Vector2 = (p["vel"] as Vector2).normalized()
						_apply_damage(u, int(p["source_id"]), float(p["damage"]), dir * float(p["knockback"]))
						_emit_sfx(&"arrow_hit", u.pos)
						p["active"] = false
						hit = true
						break


func _apply_damage(victim: BattleUnit, source_id: int, raw_damage: float, kb_impulse: Vector2) -> void:
	if not victim.alive:
		return
	var armor_reduction: float = minf(victim.def.armor, raw_damage * 0.75)
	var final_dmg: float = maxf(1.0, raw_damage - armor_reduction)
	victim.hp -= final_dmg
	victim.damage_taken += final_dmg
	victim.hit_flash = 1.0
	victim.knockback_vel += kb_impulse / maxf(0.4, victim.def.mass)

	var attacker: BattleUnit = units[source_id] if (source_id >= 0 and source_id < units.size()) else null
	if attacker != null:
		attacker.damage_dealt += final_dmg

	_spawn_effect(0, victim.pos + Vector2(0.0, -4.0), kb_impulse.normalized(), Color(1.0, 0.85, 0.35, 1.0), 8.0, 0.16)

	if victim.hp <= 0.0:
		victim.hp = 0.0
		victim.alive = false
		victim.death_alpha = 0.72
		if attacker != null:
			attacker.kills += 1
		sound_event.emit(&"defeat")
		spatial_sound_event.emit(&"defeat", victim.pos)
		replay_events.append({
			"t": snappedf(elapsed_time, 0.01),
			"kind": "kill",
			"team": victim.team,
			"unit_id": String(victim.unit_id),
		})
		_spawn_effect(2, victim.pos, Vector2.UP, GameState.get_team_color(victim.team as GameState.Team), victim.def.radius * 1.6, 0.32)


func _spawn_effect(kind: int, pos: Vector2, dir: Vector2, color: Color, radius: float, max_life: float) -> void:
	var fx: Dictionary = effects[_next_fx_idx]
	_next_fx_idx = (_next_fx_idx + 1) % effects.size()
	fx["active"] = true
	fx["kind"] = kind
	fx["pos"] = pos
	fx["dir"] = dir if dir.length_squared() > 0.001 else Vector2.RIGHT
	fx["color"] = color
	fx["radius"] = radius
	fx["life"] = 0.0
	fx["max_life"] = max_life


func _tick_effects(dt: float) -> void:
	for fx in effects:
		if not bool(fx["active"]):
			continue
		fx["life"] = float(fx["life"]) + dt
		if float(fx["life"]) >= float(fx["max_life"]):
			fx["active"] = false


func _recompute_team_totals() -> void:
	red_alive = 0
	blue_alive = 0
	red_hp_sum = 0.0
	blue_hp_sum = 0.0
	for u in units:
		if not u.alive:
			continue
		if u.team == int(GameState.Team.RED):
			red_alive += 1
			red_hp_sum += u.hp
		else:
			blue_alive += 1
			blue_hp_sum += u.hp
	if red_alive != _last_reported_red or blue_alive != _last_reported_blue:
		_last_reported_red = red_alive
		_last_reported_blue = blue_alive
		counts_changed.emit(red_alive, blue_alive)


func _finish_battle(winner: int) -> void:
	is_finished = true
	is_running = false

	var red_dmg: float = 0.0
	var blue_dmg: float = 0.0
	var red_kills: int = 0
	var blue_kills: int = 0
	var mvp_name: String = "—"
	var mvp_id: StringName = &"infantry"
	var mvp_dmg: float = -1.0
	var mvp_team: int = 0
	var class_stats: Dictionary = {}

	for u in units:
		var cname: String = u.def.display_name
		if not class_stats.has(cname):
			class_stats[cname] = {"damage": 0.0, "kills": 0, "count": 0}
		var bucket: Dictionary = class_stats[cname] as Dictionary
		bucket["damage"] = float(bucket["damage"]) + u.damage_dealt
		bucket["kills"] = int(bucket["kills"]) + u.kills
		bucket["count"] = int(bucket["count"]) + 1

		if u.team == int(GameState.Team.RED):
			red_dmg += u.damage_dealt
			red_kills += u.kills
		else:
			blue_dmg += u.damage_dealt
			blue_kills += u.kills

		if u.damage_dealt > mvp_dmg:
			mvp_dmg = u.damage_dealt
			mvp_name = u.def.display_name
			mvp_id = u.def.id
			mvp_team = u.team

	var is_campaign: bool = GameState.current_mode == GameState.GameMode.CAMPAIGN
	var coins_earned: int = 0
	if not GameState.is_replay and not is_sandbox:
		if is_campaign and winner == int(GameState.Team.RED):
			coins_earned = 60 + GameState.campaign_level_index * 25
		elif winner != WINNER_DRAW:
			coins_earned = 20 + mini(30, red_kills + blue_kills)
		else:
			coins_earned = 10

	var headline: String
	if is_sandbox:
		if winner == int(GameState.Team.RED):
			headline = "Player Army Wins!"
		elif winner == int(GameState.Team.BLUE):
			headline = "Computer Army Wins!"
		else:
			headline = "Draw!"
	elif winner == int(GameState.Team.RED):
		headline = "Red Team Wins!"
	elif winner == int(GameState.Team.BLUE):
		headline = "Blue Team Wins!"
	else:
		headline = "Draw!"

	var summary: String = "%s • %.1fs • %s %d/%d alive • %s %d/%d alive" % [
		("%s (%s)" % [GameState.get_mode_display_name(), SandboxAI.get_difficulty_name(sandbox_difficulty)]) if is_sandbox else GameState.get_mode_display_name(),
		elapsed_time,
		"Player" if is_sandbox else "Red",
		red_alive, red_initial,
		"Computer" if is_sandbox else "Blue",
		blue_alive, blue_initial,
	]

	var result: Dictionary = {
		"winner": winner,
		"headline": headline,
		"summary": summary,
		"duration": elapsed_time,
		"seed": seed_value,
		"mode": GameState.get_mode_display_name(),
		"is_campaign": is_campaign,
		"is_sandbox": is_sandbox,
		"sandbox_difficulty": sandbox_difficulty,
		"sandbox_speed": SandboxAI.get_speed_multiplier(sandbox_difficulty) if is_sandbox else speed_multiplier,
		"campaign_stage": GameState.campaign_level_index,
		"red_total": red_initial,
		"blue_total": blue_initial,
		"red_alive": red_alive,
		"blue_alive": blue_alive,
		"red_kills": red_kills,
		"blue_kills": blue_kills,
		"red_damage": int(round(red_dmg)),
		"blue_damage": int(round(blue_dmg)),
		"mvp_unit": mvp_name,
		"mvp_unit_id": String(mvp_id),
		"mvp_damage": int(round(maxf(0.0, mvp_dmg))),
		"mvp_team": mvp_team,
		"class_stats": class_stats,
		"coins_earned": coins_earned,
		"is_replay": GameState.is_replay,
		"event_count": replay_events.size(),
	}

	if not GameState.is_replay:
		result["achievements_unlocked"] = SaveManager.record_battle_result(result)
	else:
		result["achievements_unlocked"] = []

	GameState.last_battle_result = result
	battle_finished.emit(result)
