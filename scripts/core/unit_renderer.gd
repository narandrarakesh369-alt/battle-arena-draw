class_name UnitRenderer
extends RefCounted
## High-detail 2D chibi armored warrior renderer shared across:
## - Army Editor formation preview
## - Battle Arena live combat (Idle, Walk, Attack, Hit, Die states!)
## - UnitPortrait icons in Army Editor & Unit Collection
## Loads & caches all 12 transparent PNG sprites from assets/sprites/army/.

static var _tex_cache: Dictionary = {}


static func get_unit_texture(unit_id: StringName, team: int) -> Texture2D:
	var team_str: String = "red" if team == int(GameState.Team.RED) else "blue"
	var key: String = "%s_%s" % [team_str, String(unit_id)]
	if _tex_cache.has(key):
		return _tex_cache[key] as Texture2D
	var path: String = "res://assets/sprites/army/%s.png" % key
	var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_tex_cache[key] = tex
	return tex


static func draw_unit(
	canvas: CanvasItem,
	pos: Vector2,
	def: UnitDefinition,
	team: int,
	facing_x: float = 1.0,
	hit_flash: float = 0.0,
	bob_offset: float = 0.0,
	hp_ratio: float = 1.0,
	show_hp_bar: bool = false,
	show_aura: bool = false,
	attack_swing: float = 0.0,
	walk_tilt: float = 0.0,
	is_moving: bool = false
) -> void:
	if def == null:
		return

	var base_color: Color = UITheme.ACCENT_RED if team == int(GameState.Team.RED) else UITheme.ACCENT_BLUE
	var dir: float = 1.0 if facing_x >= 0.0 else -1.0
	var r: float = def.radius

	# Commander golden aura ring
	if show_aura and def.aura_radius > 0.0:
		canvas.draw_circle(pos, def.aura_radius, Color(UITheme.ACCENT_GOLD.r, UITheme.ACCENT_GOLD.g, UITheme.ACCENT_GOLD.b, 0.07))
		canvas.draw_arc(pos, def.aura_radius, 0.0, TAU, 36, Color(UITheme.ACCENT_GOLD.r, UITheme.ACCENT_GOLD.g, UITheme.ACCENT_GOLD.b, 0.34), 2.0)

	# Ground contact shadow & crisp team foot ring
	canvas.draw_circle(pos + Vector2(0.0, r * 0.45), r * 0.92, Color(0.08, 0.12, 0.20, 0.16))
	canvas.draw_arc(pos + Vector2(0.0, r * 0.38), r * 1.02, 0.0, TAU, 18, Color(base_color.r, base_color.g, base_color.b, 0.56), 2.0)

	var tex: Texture2D = get_unit_texture(def.id, team)
	if tex != null:
		# Visual scale tuned per archetype so Heavy & Commander loom grandly
		var draw_size: float = r * 4.25
		if def.unit_type == UnitDefinition.UnitType.HEAVY_WARRIOR or def.unit_type == UnitDefinition.UnitType.COMMANDER:
			draw_size = r * 4.45
		elif def.unit_type == UnitDefinition.UnitType.ARCHER:
			draw_size = r * 4.35

		# Animation state transforms (Idle / Walk / Attack / Hit)
		var lunge_x: float = sin(attack_swing * PI) * (r * 0.65) * dir
		var recoil_x: float = -hit_flash * 4.0 * dir
		var sx: float = dir * (1.0 + (sin(attack_swing * PI) * 0.08) + (0.04 if not is_moving else 0.0) - hit_flash * 0.06)
		var sy: float = 1.0 - (sin(attack_swing * PI) * 0.06) + hit_flash * 0.06
		var rot: float = walk_tilt * dir + sin(attack_swing * PI) * 0.18 * dir - hit_flash * 0.20 * dir

		var feet_pos: Vector2 = pos + Vector2(lunge_x + recoil_x, r * 0.62 + bob_offset)
		var modulate_col: Color = Color.WHITE.lerp(Color(2.2, 1.85, 1.65, 1.0), clampf(hit_flash, 0.0, 1.0))

		canvas.draw_set_transform(feet_pos, rot, Vector2(sx, sy))
		var dst: Rect2 = Rect2(-draw_size * 0.5, -draw_size * 0.94, draw_size, draw_size)
		canvas.draw_texture_rect(tex, dst, false, modulate_col)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Gleaming melee attack slash arc during Attack state
		if attack_swing > 0.15 and def.attack_style == UnitDefinition.AttackStyle.MELEE:
			var slash_alpha: float = sin(attack_swing * PI) * 0.85
			var slash_c: Vector2 = pos + Vector2(dir * r * 1.1, -r * 0.55)
			var a0: float = -0.95 if dir > 0.0 else (PI - 0.95)
			var a1: float = 0.85 if dir > 0.0 else (PI + 0.85)
			canvas.draw_arc(slash_c, r * 1.25, a0, a1, 10, Color(1.0, 1.0, 1.0, slash_alpha), 3.4)
			canvas.draw_arc(slash_c, r * 1.12, a0, a1, 10, Color(base_color.r, base_color.g, base_color.b, slash_alpha * 0.7), 2.2)
	else:
		# Minimal fallback dot if sprite texture missing
		canvas.draw_circle(pos + Vector2(0.0, bob_offset), r * 0.8, base_color)

	# Compact health bar (shown when damaged in combat)
	if show_hp_bar and hp_ratio < 0.995:
		var bar_w: float = r * 2.2
		var bar_h: float = 4.5
		var bx: float = pos.x - bar_w * 0.5
		var by: float = pos.y - r * 3.15
		canvas.draw_rect(Rect2(bx, by, bar_w, bar_h), Color(0.10, 0.12, 0.16, 0.70), true)
		var fill_col: Color = Color(0.22, 0.82, 0.36, 1.0) if hp_ratio > 0.45 else Color(0.96, 0.30, 0.24, 1.0)
		canvas.draw_rect(Rect2(bx + 1.0, by + 1.0, maxf(0.0, (bar_w - 2.0) * clampf(hp_ratio, 0.0, 1.0)), bar_h - 2.0), fill_col, true)


## Renders a defeated unit lying fallen on the ground (Die animation state).
static func draw_fallen_unit(
	canvas: CanvasItem,
	pos: Vector2,
	def: UnitDefinition,
	team: int,
	facing_x: float,
	alpha: float
) -> void:
	if def == null or alpha <= 0.02:
		return
	var tex: Texture2D = get_unit_texture(def.id, team)
	var dir: float = 1.0 if facing_x >= 0.0 else -1.0
	if tex != null:
		var draw_size: float = def.radius * 4.0
		var fall_progress: float = clampf((0.72 - alpha) / 0.35, 0.0, 1.0)
		var fall_angle: float = lerpf(0.0, -PI * 0.48 * dir, fall_progress)
		canvas.draw_set_transform(pos + Vector2(0.0, def.radius * 0.65), fall_angle, Vector2(dir, 1.0))
		var dst: Rect2 = Rect2(-draw_size * 0.5, -draw_size * 0.94, draw_size, draw_size)
		canvas.draw_texture_rect(tex, dst, false, Color(0.85, 0.85, 0.85, alpha))
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		var col: Color = GameState.get_team_color(team as GameState.Team)
		canvas.draw_circle(pos, def.radius * 0.72, Color(col.r, col.g, col.b, alpha * 0.4))
