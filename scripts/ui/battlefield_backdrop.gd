class_name BattlefieldBackdrop
extends Control
## Lightweight procedural light-theme battlefield background used on menu screens.
## Draws a subtle tactical dot/grid pattern, dashed center divider, and drifting
## painted brush strokes representing Red vs Blue armies.

var _time: float = 0.0
var _red_nodes: Array[Dictionary] = []
var _blue_nodes: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_seed_formations()


func _seed_formations() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42024
	for i in 12:
		_red_nodes.append({
			"nx": rng.randf_range(0.06, 0.34),
			"ny": rng.randf_range(0.16, 0.84),
			"r": rng.randf_range(7.0, 13.0),
			"phase": rng.randf_range(0.0, TAU),
			"amp": rng.randf_range(4.0, 10.0),
		})
	for i in 12:
		_blue_nodes.append({
			"nx": rng.randf_range(0.66, 0.94),
			"ny": rng.randf_range(0.16, 0.84),
			"r": rng.randf_range(7.0, 13.0),
			"phase": rng.randf_range(0.0, TAU),
			"amp": rng.randf_range(4.0, 10.0),
		})


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var s: Vector2 = size
	draw_rect(Rect2(Vector2.ZERO, s), UITheme.BG_CANVAS, true)

	# Subtle tactical grid lines
	var grid_step: float = 48.0
	var grid_col: Color = Color(0.84, 0.87, 0.92, 0.45)
	var x: float = grid_step
	while x < s.x:
		draw_line(Vector2(x, 0.0), Vector2(x, s.y), grid_col, 1.0)
		x += grid_step
	var y: float = grid_step
	while y < s.y:
		draw_line(Vector2(0.0, y), Vector2(s.x, y), grid_col, 1.0)
		y += grid_step

	# Soft team territory tints on left & right edges
	draw_rect(Rect2(0.0, 0.0, s.x * 0.5, s.y), Color(0.95, 0.28, 0.28, 0.035), true)
	draw_rect(Rect2(s.x * 0.5, 0.0, s.x * 0.5, s.y), Color(0.20, 0.50, 0.95, 0.035), true)

	# Dashed center line
	var cx: float = s.x * 0.5
	var dash_len: float = 16.0
	var gap_len: float = 12.0
	var dy: float = 18.0
	while dy < s.y - 18.0:
		draw_line(Vector2(cx, dy), Vector2(cx, minf(dy + dash_len, s.y - 18.0)), Color(0.70, 0.75, 0.84, 0.75), 3.0)
		dy += dash_len + gap_len

	# Subtle painted arcs behind dots
	var red_pts: PackedVector2Array = PackedVector2Array()
	for i in 5:
		var node: Dictionary = _red_nodes[i]
		red_pts.append(Vector2(
			node["nx"] * s.x + sin(_time * 0.7 + node["phase"]) * node["amp"],
			node["ny"] * s.y + cos(_time * 0.6 + node["phase"]) * node["amp"]
		))
	if red_pts.size() >= 2:
		draw_polyline(red_pts, Color(0.88, 0.24, 0.24, 0.14), 16.0, true)

	var blue_pts: PackedVector2Array = PackedVector2Array()
	for i in 5:
		var node: Dictionary = _blue_nodes[i]
		blue_pts.append(Vector2(
			node["nx"] * s.x + sin(_time * 0.7 + node["phase"]) * node["amp"],
			node["ny"] * s.y + cos(_time * 0.6 + node["phase"]) * node["amp"]
		))
	if blue_pts.size() >= 2:
		draw_polyline(blue_pts, Color(0.18, 0.48, 0.90, 0.14), 16.0, true)

	# Animated ambient army dots
	for node in _red_nodes:
		var pos: Vector2 = Vector2(
			node["nx"] * s.x + sin(_time * 0.8 + node["phase"]) * node["amp"],
			node["ny"] * s.y + cos(_time * 0.65 + node["phase"]) * node["amp"]
		)
		draw_circle(pos + Vector2(0, 2), node["r"], Color(0.1, 0.12, 0.18, 0.08))
		draw_circle(pos, node["r"], Color(0.88, 0.24, 0.24, 0.22))
		draw_circle(pos, node["r"] * 0.45, Color(1.0, 1.0, 1.0, 0.35))

	for node in _blue_nodes:
		var pos: Vector2 = Vector2(
			node["nx"] * s.x + sin(_time * 0.8 + node["phase"]) * node["amp"],
			node["ny"] * s.y + cos(_time * 0.65 + node["phase"]) * node["amp"]
		)
		draw_circle(pos + Vector2(0, 2), node["r"], Color(0.1, 0.12, 0.18, 0.08))
		draw_circle(pos, node["r"], Color(0.18, 0.48, 0.90, 0.22))
		draw_circle(pos, node["r"] * 0.45, Color(1.0, 1.0, 1.0, 0.35))
