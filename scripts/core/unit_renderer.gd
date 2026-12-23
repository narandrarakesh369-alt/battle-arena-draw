class_name UnitRenderer
extends RefCounted
## High-detail 2D chibi armored warrior renderer shared across:
## - Army Editor formation preview
## - Battle Arena live combat (real 6x5 multi-frame spritesheets: Idle, Walk, Attack, Hit, Die!)
## - Home Screen native AnimatedSprite2D warriors via build_sprite_frames()
## - UnitPortrait icons in Army Editor & Unit Collection
##
## Spritesheet layout (assets/sprites/army/sheets/{red,blue}_{unit}_sheet.png):
##   672x560 RGBA = 6 cols x 5 rows of 112x112 feet-aligned frames
##   Row 0: Idle   (6 frames, 6 FPS, loop)
##   Row 1: Walk   (6 frames, 10 FPS, loop)
##   Row 2: Attack (6 frames, 14 FPS, one-shot)
##   Row 3: Hit    (6 frames, 14 FPS, one-shot)
##   Row 4: Die    (6 frames, 10 FPS, one-shot)

const SHEET_COLS: int = 6
const SHEET_FRAME_W: float = 112.0
const SHEET_FRAME_H: float = 112.0

const ROW_IDLE: int = 0
const ROW_WALK: int = 1
const ROW_ATTACK: int = 2
const ROW_HIT: int = 3
const ROW_DIE: int = 4

static var _tex_cache: Dictionary = {}
static var _sheet_cache: Dictionary = {}
static var _frames_cache: Dictionary = {}


static func get_unit_texture(unit_id: StringName, team: int) -> Texture2D:
	var team_str: String = "red" if team == int(GameState.Team.RED) else "blue"
	var key: String = "%s_%s" % [team_str, String(unit_id)]
	if _tex_cache.has(key):
		return _tex_cache[key] as Texture2D
	var path: String = "res://assets/sprites/army/%s.png" % key
	var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_tex_cache[key] = tex
	return tex


static func get_unit_sheet(unit_id: StringName, team: int) -> Texture2D:
	var team_str: String = "red" if team == int(GameState.Team.RED) else "blue"
	var key: String = "%s_%s" % [team_str, String(unit_id)]
	if _sheet_cache.has(key):
		return _sheet_cache[key] as Texture2D
	var path: String = "res://assets/sprites/army/sheets/%s_sheet.png" % key
	var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_sheet_cache[key] = tex
	return tex


## Builds and caches a native Godot SpriteFrames resource containing all 5 animations
## (idle, walk, attack, hit, die) sliced from the unit's 6x5 spritesheet.
static func build_sprite_frames(unit_id: StringName, team: int) -> SpriteFrames:
	var team_str: String = "red" if team == int(GameState.Team.RED) else "blue"
	var key: String = "%s_%s" % [team_str, String(unit_id)]
	if _frames_cache.has(key):
		return _frames_cache[key] as SpriteFrames
	var sf: SpriteFrames = SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	var sheet: Texture2D = get_unit_sheet(unit_id, team)
	var anim_defs: Array = [
		["idle", ROW_IDLE, 6.0, true],
		["walk", ROW_WALK, 10.0, true],
		["attack", ROW_ATTACK, 14.0, false],
		["hit", ROW_HIT, 14.0, false],
		["die", ROW_DIE, 10.0, false],
	]
	for ad in anim_defs:
		var spec: Array = ad as Array
		var aname: String = String(spec[0])
		var row: int = int(spec[1])
		sf.add_animation(aname)
		sf.set_animation_speed(aname, float(spec[2]))
		sf.set_animation_loop(aname, bool(spec[3]))
		if sheet != null:
			for col in SHEET_COLS:
				var atlas: AtlasTexture = AtlasTexture.new()
				atlas.atlas = sheet
				atlas.region = Rect2(float(col) * SHEET_FRAME_W, float(row) * SHEET_FRAME_H, SHEET_FRAME_W, SHEET_FRAME_H)
				sf.add_frame(aname, atlas)
	_frames_cache[key] = sf
	return sf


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
	_walk_tilt: float = 0.0,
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
	canvas.draw_circle(pos + Vector2(0.0, r * 0.45), r * 0.92, Color(0.08, 0.12, 0.20, 0.18))
	canvas.draw_arc(pos + Vector2(0.0, r * 0.38), r * 1.02, 0.0, TAU, 18, Color(base_color.r, base_color.g, base_color.b, 0.56), 2.0)

	var sheet: Texture2D = get_unit_sheet(def.id, team)
	if sheet != null:
		# Visual scale tuned so character height matches the 112x112 frame padding cleanly
		var draw_size: float = r * 5.95
		if def.unit_type == UnitDefinition.UnitType.HEAVY_WARRIOR or def.unit_type == UnitDefinition.UnitType.COMMANDER:
			draw_size = r * 6.25
		elif def.unit_type == UnitDefinition.UnitType.ARCHER:
			draw_size = r * 6.05

		# Pick exact (row, col) from the 6x5 spritesheet based on live unit state
		var row: int = ROW_IDLE
		var col: int = 0
		if hit_flash > 0.12:
			row = ROW_HIT
			col = clampi(int(floor((1.0 - hit_flash) * float(SHEET_COLS))), 0, SHEET_COLS - 1)
		elif attack_swing > 0.04:
			row = ROW_ATTACK
			col = clampi(int(floor((1.0 - attack_swing) * float(SHEET_COLS))), 0, SHEET_COLS - 1)
		elif is_moving:
			row = ROW_WALK
			col = posmod(int(floor(bob_offset * 0.95)), SHEET_COLS)
		else:
			row = ROW_IDLE
			col = posmod(int(floor(absf(bob_offset) * 1.1)), SHEET_COLS)

		var src: Rect2 = Rect2(float(col) * SHEET_FRAME_W, float(row) * SHEET_FRAME_H, SHEET_FRAME_W, SHEET_FRAME_H)
		var feet_pos: Vector2 = pos + Vector2(0.0, r * 0.60)
		canvas.draw_set_transform(feet_pos, 0.0, Vector2(dir, 1.0))
		var dst: Rect2 = Rect2(-draw_size * 0.5, -draw_size * 0.87, draw_size, draw_size)
		canvas.draw_texture_rect_region(sheet, dst, src, Color.WHITE)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		# Fallback single-frame sprite if sheet missing
		var tex: Texture2D = get_unit_texture(def.id, team)
		if tex != null:
			var draw_size: float = r * 4.25
			canvas.draw_set_transform(pos + Vector2(0.0, r * 0.62), 0.0, Vector2(dir, 1.0))
			canvas.draw_texture_rect(tex, Rect2(-draw_size * 0.5, -draw_size * 0.94, draw_size, draw_size), false)
			canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			canvas.draw_circle(pos, r * 0.8, base_color)

	# Compact health bar (shown when damaged in combat)
	if show_hp_bar and hp_ratio < 0.995:
		var bar_w: float = r * 2.2
		var bar_h: float = 4.5
		var bx: float = pos.x - bar_w * 0.5
		var by: float = pos.y - r * 3.15
		canvas.draw_rect(Rect2(bx, by, bar_w, bar_h), Color(0.10, 0.12, 0.16, 0.72), true)
		var fill_col: Color = Color(0.22, 0.82, 0.36, 1.0) if hp_ratio > 0.45 else Color(0.96, 0.30, 0.24, 1.0)
		canvas.draw_rect(Rect2(bx + 1.0, by + 1.0, maxf(0.0, (bar_w - 2.0) * clampf(hp_ratio, 0.0, 1.0)), bar_h - 2.0), fill_col, true)


## Renders a defeated unit playing the 6-frame Die collapse row from its spritesheet.
static func draw_fallen_unit(
	canvas: CanvasItem,
	pos: Vector2,
	def: UnitDefinition,
	team: int,
	facing_x: float,
	alpha: float,
	death_progress: float = 1.0
) -> void:
	if def == null or alpha <= 0.02:
		return
	var dir: float = 1.0 if facing_x >= 0.0 else -1.0
	var sheet: Texture2D = get_unit_sheet(def.id, team)
	if sheet != null:
		var draw_size: float = def.radius * 5.95
		var col: int = clampi(int(floor(clampf(death_progress, 0.0, 1.0) * float(SHEET_COLS))), 0, SHEET_COLS - 1)
		var src: Rect2 = Rect2(float(col) * SHEET_FRAME_W, float(ROW_DIE) * SHEET_FRAME_H, SHEET_FRAME_W, SHEET_FRAME_H)
		canvas.draw_set_transform(pos + Vector2(0.0, def.radius * 0.60), 0.0, Vector2(dir, 1.0))
		var dst: Rect2 = Rect2(-draw_size * 0.5, -draw_size * 0.87, draw_size, draw_size)
		canvas.draw_texture_rect_region(sheet, dst, src, Color(1.0, 1.0, 1.0, clampf(alpha, 0.0, 1.0)))
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		var col_f: Color = GameState.get_team_color(team as GameState.Team)
		canvas.draw_circle(pos, def.radius * 0.72, Color(col_f.r, col_f.g, col_f.b, alpha * 0.4))
