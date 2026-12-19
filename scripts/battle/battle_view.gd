class_name BattleView
extends Control
## Visual renderer for BattleSimulation.
## Draws battlefield background, fallen ghost units, depth-sorted active units,
## pooled projectiles with trails, and pooled combat VFX at 60 FPS.

var simulation: BattleSimulation = null
var show_grid: bool = true
var show_health_bars: bool = true
var _draw_order: Array[BattleUnit] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	show_grid = bool(SaveManager.get_setting("show_grid", true))
	show_health_bars = bool(SaveManager.get_setting("show_health_bars", true))
	SaveManager.settings_changed.connect(func() -> void:
		show_grid = bool(SaveManager.get_setting("show_grid", true))
		show_health_bars = bool(SaveManager.get_setting("show_health_bars", true))
	)


func _draw() -> void:
	var s: Vector2 = size
	if s.x <= 2.0 or s.y <= 2.0:
		return

	# Clean bright battlefield canvas
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.985, 0.990, 0.998, 1.0), true)
	draw_rect(Rect2(0.0, 0.0, s.x * 0.5, s.y), Color(0.96, 0.30, 0.30, 0.025), true)
	draw_rect(Rect2(s.x * 0.5, 0.0, s.x * 0.5, s.y), Color(0.18, 0.48, 0.95, 0.025), true)

	if show_grid:
		var step: float = 48.0
		var gcol: Color = Color(0.84, 0.87, 0.92, 0.45)
		var x: float = step
		while x < s.x:
			draw_line(Vector2(x, 0.0), Vector2(x, s.y), gcol, 1.0)
			x += step
		var y: float = step
		while y < s.y:
			draw_line(Vector2(0.0, y), Vector2(s.x, y), gcol, 1.0)
			y += step

	# Soft center divider
	var cx: float = s.x * 0.5
	var dy: float = 12.0
	while dy < s.y - 12.0:
		draw_line(Vector2(cx, dy), Vector2(cx, minf(dy + 14.0, s.y - 12.0)), Color(0.70, 0.76, 0.85, 0.50), 2.5)
		dy += 26.0

	if simulation == null:
		return

	# Draw fading defeated unit markers beneath active soldiers
	for u in simulation.units:
		if u.alive or u.death_alpha <= 0.02:
			continue
		var col: Color = GameState.get_team_color(u.team as GameState.Team)
		draw_circle(u.pos, u.def.radius * 0.72, Color(col.r, col.g, col.b, u.death_alpha * 0.35))
		var r: float = u.def.radius * 0.42
		draw_line(u.pos + Vector2(-r, -r), u.pos + Vector2(r, r), Color(col.r, col.g, col.b, u.death_alpha * 0.7), 2.0)
		draw_line(u.pos + Vector2(r, -r), u.pos + Vector2(-r, r), Color(col.r, col.g, col.b, u.death_alpha * 0.7), 2.0)

	# Depth-sort alive units
	_draw_order.clear()
	for u in simulation.units:
		if u.alive:
			_draw_order.append(u)
	_draw_order.sort_custom(func(a: BattleUnit, b: BattleUnit) -> bool:
		return a.pos.y < b.pos.y
	)

	for u in _draw_order:
		var bob: float = sin(u.bob_phase) * 1.4 if u.vel.length_squared() > 25.0 else sin(u.bob_phase * 0.35) * 0.6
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
			u.attack_swing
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

		if kind == 0:  # Hit spark
			draw_circle(pos, base_r * (0.4 + progress * 0.7), Color(col.r, col.g, col.b, alpha * 0.85))
		elif kind == 1:  # Melee slash arc
			var dir: Vector2 = fx["dir"] as Vector2
			var ang: float = dir.angle()
			draw_arc(pos, base_r * (0.8 + progress * 0.4), ang - 0.85, ang + 0.85, 8, Color(col.r, col.g, col.b, alpha * 0.85), 3.0)
		else:  # Death ring puff
			draw_arc(pos, base_r * (0.4 + progress * 1.15), 0.0, TAU, 18, Color(col.r, col.g, col.b, alpha * 0.75), 3.0)
