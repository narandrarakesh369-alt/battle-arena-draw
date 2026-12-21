class_name BattleView
extends Control
## Visual renderer for BattleSimulation.
## Draws battlefield background, fallen ghost units, depth-sorted active units,
## pooled projectiles with trails, and pooled combat VFX at 60 FPS.

var simulation: BattleSimulation = null
var show_grid: bool = true
var show_health_bars: bool = true
var _draw_order: Array[BattleUnit] = []
var _hit_spark_tex: Texture2D = null
const SPARK_COLS: int = 8
const SPARK_ROWS: int = 2
const SPARK_FRAME_COUNT: int = 16
const SPARK_FRAME_W: float = 136.0
const SPARK_FRAME_H: float = 80.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	show_grid = bool(SaveManager.get_setting("show_grid", true))
	show_health_bars = bool(SaveManager.get_setting("show_health_bars", true))
	if ResourceLoader.exists("res://assets/vfx/impacts-hit-spark/impacts-hit-spark.png"):
		_hit_spark_tex = load("res://assets/vfx/impacts-hit-spark/impacts-hit-spark.png") as Texture2D
	SaveManager.settings_changed.connect(func() -> void:
		show_grid = bool(SaveManager.get_setting("show_grid", true))
		show_health_bars = bool(SaveManager.get_setting("show_health_bars", true))
	)


func _draw() -> void:
	var s: Vector2 = size
	if s.x <= 2.0 or s.y <= 2.0:
		return

	ComicUI.draw_arena_floor(self, s, show_grid, 0.40)

	if simulation == null:
		return

	# Draw defeated units tumbling flat & fading out (Die animation state)
	for u in simulation.units:
		if u.alive or u.death_alpha <= 0.02:
			continue
		UnitRenderer.draw_fallen_unit(self, u.pos, u.def, u.team, u.facing_x, u.death_alpha)

	# Depth-sort alive units
	_draw_order.clear()
	for u in simulation.units:
		if u.alive:
			_draw_order.append(u)
	_draw_order.sort_custom(func(a: BattleUnit, b: BattleUnit) -> bool:
		return a.pos.y < b.pos.y
	)

	for u in _draw_order:
		var moving: bool = u.vel.length_squared() > 25.0
		var bob: float = -absf(sin(u.bob_phase)) * 3.8 if moving else sin(u.bob_phase * 0.35) * 1.4
		var walk_tilt: float = sin(u.bob_phase) * 0.11 if moving else sin(u.bob_phase * 0.35) * 0.02
		UnitRenderer.draw_unit(
			self,
			u.pos,
			u.def,
			u.team,
			u.facing_x,
			u.hit_flash,
			bob,
			u.hp / maxf(1.0, u.max_hp),
			show_health_bars,
			u.def.unit_type == UnitDefinition.UnitType.COMMANDER,
			u.attack_swing,
			walk_tilt,
			moving
		)

	# Draw pooled projectiles (arrows)
	for p in simulation.projectiles:
		if not bool(p["active"]):
			continue
		var pos: Vector2 = p["pos"] as Vector2
		var vel: Vector2 = p["vel"] as Vector2
		var dir: Vector2 = vel.normalized()
		var t: float = clampf(float(p["life"]) / maxf(0.05, float(p["max_life"])), 0.0, 1.0)
		var arc_lift: float = sin(t * PI) * 16.0
		var draw_p: Vector2 = pos + Vector2(0.0, -arc_lift)
		var tail_p: Vector2 = draw_p - dir * 13.0
		var col: Color = GameState.get_team_color(int(p["team"]) as GameState.Team)
		draw_line(tail_p, draw_p, Color(0.32, 0.24, 0.16, 0.92), 2.2)
		draw_line(draw_p - dir * 4.0, draw_p + dir * 2.0, col, 3.0)

	# Draw pooled combat effects
	for fx in simulation.effects:
		if not bool(fx["active"]):
			continue
		var progress: float = clampf(float(fx["life"]) / maxf(0.05, float(fx["max_life"])), 0.0, 1.0)
		var alpha: float = 1.0 - progress
		var pos: Vector2 = fx["pos"] as Vector2
		var col: Color = fx["color"] as Color
		var base_r: float = float(fx["radius"])
		var kind: int = int(fx["kind"])

		if kind == 0:  # Hit spark (MIT-licensed SpriteVFX 8x2 animated atlas, 16 frames)
			if _hit_spark_tex != null:
				var fidx: int = clampi(int(floor(progress * float(SPARK_FRAME_COUNT))), 0, SPARK_FRAME_COUNT - 1)
				var fc: int = fidx % SPARK_COLS
				var fr: int = fidx / SPARK_COLS
				var draw_w: float = base_r * 5.2
				var draw_h: float = draw_w * (SPARK_FRAME_H / SPARK_FRAME_W)
				var src: Rect2 = Rect2(float(fc) * SPARK_FRAME_W, float(fr) * SPARK_FRAME_H, SPARK_FRAME_W, SPARK_FRAME_H)
				var dst: Rect2 = Rect2(pos.x - draw_w * 0.5, pos.y - draw_h * 0.5, draw_w, draw_h)
				draw_texture_rect_region(_hit_spark_tex, dst, src, Color(1.0, 1.0, 1.0, alpha))
			else:
				draw_circle(pos, base_r * (0.4 + progress * 0.7), Color(col.r, col.g, col.b, alpha * 0.85))
		elif kind == 1:  # Melee slash arc
			var dir: Vector2 = fx["dir"] as Vector2
			var ang: float = dir.angle()
			draw_arc(pos, base_r * (0.8 + progress * 0.4), ang - 0.85, ang + 0.85, 8, Color(col.r, col.g, col.b, alpha * 0.85), 3.0)
		else:  # Death ring puff
			draw_arc(pos, base_r * (0.4 + progress * 1.15), 0.0, TAU, 18, Color(col.r, col.g, col.b, alpha * 0.75), 3.0)
