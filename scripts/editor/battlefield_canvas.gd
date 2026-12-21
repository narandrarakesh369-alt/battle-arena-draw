class_name BattlefieldCanvas
extends Control
## Interactive touch and mouse battlefield drawing canvas for Battle Arena Draw.
## Features:
## - Freehand multi-stroke drawing converting pointer paths into units in real time
## - Single-tap unit placement
## - Eraser drag tool with visual brush ring
## - Atomic Undo / Redo history for strokes, erase actions, clears, and presets
## - Optional center divider enforcement (Custom Duel / Campaign) vs free placement (Sandbox)
## - Normalized [0..1] unit storage so formations scale cleanly across phone aspect ratios

signal state_changed()
signal feedback_message(text: String)

enum ToolMode {
	BRUSH,
	ERASER,
}

const MAX_UNDO_STEPS: int = 60

var tool_mode: ToolMode = ToolMode.BRUSH
var brush_size: float = 36.0
var show_grid: bool = false

var _units: Array[Dictionary] = []
var _undo_stack: Array = []
var _redo_stack: Array = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

# Pointer tracking (prevents multi-touch palm/second finger conflicts)
var _is_drawing: bool = false
var _active_touch_id: int = -1
var _pointer_pos: Vector2 = Vector2(-999.0, -999.0)
var _pointer_inside: bool = false
var _last_spawn_anchor: Vector2 = Vector2.ZERO
var _stroke_trail: PackedVector2Array = PackedVector2Array()
var _stroke_modified: bool = false
var _stroke_start_snapshot: Array[Dictionary] = []
var _stroke_spawned_count: int = 0
var _cap_warned_this_stroke: bool = false
var _divider_warned_this_stroke: bool = false
var _perf_warned_level: int = 0
var _pulse_time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_rng.randomize()
	brush_size = GameState.rules.default_brush_size
	show_grid = false
	SaveManager.settings_changed.connect(func() -> void:
		show_grid = false
		queue_redraw()
	)
	mouse_exited.connect(func() -> void:
		_pointer_inside = false
		queue_redraw()
	)


func _process(delta: float) -> void:
	_pulse_time += delta
	if _is_drawing or _pointer_inside:
		queue_redraw()


func load_initial_units(units: Array[Dictionary]) -> void:
	_units = FormationCodec.duplicate_units(units)
	_undo_stack.clear()
	_redo_stack.clear()
	_perf_warned_level = 0
	_sync_to_game_state()
	state_changed.emit()
	queue_redraw()


func apply_preset_units(units: Array[Dictionary], keep_locked_enemies: bool = false) -> void:
	_push_undo(_snapshot_units())
	var next: Array[Dictionary] = []
	if keep_locked_enemies:
		for u in _units:
			if bool(u.get("locked", false)):
				next.append(u)
		for u in units:
			if int(u.get("team", 0)) == int(GameState.Team.RED) or not bool(u.get("locked", false)):
				next.append(u)
	else:
		next = FormationCodec.duplicate_units(units)
	_units = next
	_sync_to_game_state()
	state_changed.emit()
	queue_redraw()


func get_units() -> Array[Dictionary]:
	return FormationCodec.duplicate_units(_units)


func can_undo() -> bool:
	return not _undo_stack.is_empty()


func can_redo() -> bool:
	return not _redo_stack.is_empty()


func undo() -> void:
	if _undo_stack.is_empty():
		return
	_redo_stack.append(_snapshot_units())
	_units = _undo_stack.pop_back() as Array[Dictionary]
	_sync_to_game_state()
	state_changed.emit()
	queue_redraw()


func redo() -> void:
	if _redo_stack.is_empty():
		return
	_undo_stack.append(_snapshot_units())
	_units = _redo_stack.pop_back() as Array[Dictionary]
	_sync_to_game_state()
	state_changed.emit()
	queue_redraw()


func clear_team(team: GameState.Team) -> void:
	var kept: Array[Dictionary] = []
	var removed: int = 0
	for u in _units:
		if int(u.get("team", -1)) == int(team) and not bool(u.get("locked", false)):
			removed += 1
		else:
			kept.append(u)
	if removed == 0:
		feedback_message.emit("No editable %s units to clear." % GameState.get_team_name(team))
		return
	_push_undo(_snapshot_units())
	_units = kept
	_sync_to_game_state()
	feedback_message.emit("Cleared %d %s units." % [removed, GameState.get_team_name(team)])
	state_changed.emit()
	queue_redraw()


func clear_all() -> void:
	var kept: Array[Dictionary] = []
	var removed: int = 0
	for u in _units:
		if bool(u.get("locked", false)):
			kept.append(u)
		else:
			removed += 1
	if removed == 0:
		feedback_message.emit("Nothing to clear.")
		return
	_push_undo(_snapshot_units())
	_units = kept
	_sync_to_game_state()
	feedback_message.emit("Cleared %d units." % removed)
	state_changed.emit()
	queue_redraw()


func count_team(team: GameState.Team) -> int:
	var total: int = 0
	for u in _units:
		if int(u.get("team", -1)) == int(team):
			total += 1
	return total


func set_tool_mode(mode: ToolMode) -> void:
	tool_mode = mode
	queue_redraw()


func set_brush_size(val: float) -> void:
	brush_size = clampf(val, GameState.rules.min_brush_size, GameState.rules.max_brush_size)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var te: InputEventScreenTouch = event as InputEventScreenTouch
		if te.pressed:
			if not _is_drawing:
				_active_touch_id = te.index
				_begin_stroke(te.position)
		elif te.index == _active_touch_id:
			_end_stroke()
			_active_touch_id = -1
		accept_event()
	elif event is InputEventScreenDrag:
		var de: InputEventScreenDrag = event as InputEventScreenDrag
		if _is_drawing and de.index == _active_touch_id:
			_continue_stroke(de.position)
		accept_event()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if not _is_drawing:
					_active_touch_id = -100
					_begin_stroke(mb.position)
			elif _active_touch_id == -100:
				_end_stroke()
				_active_touch_id = -1
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			# Convenience right-drag erase on desktop
			if mb.pressed and not _is_drawing:
				_active_touch_id = -101
				var prev_tool: ToolMode = tool_mode
				tool_mode = ToolMode.ERASER
				_begin_stroke(mb.position)
				set_meta("_restore_tool", prev_tool)
			elif not mb.pressed and _active_touch_id == -101:
				_end_stroke()
				_active_touch_id = -1
				if has_meta("_restore_tool"):
					tool_mode = get_meta("_restore_tool") as ToolMode
					remove_meta("_restore_tool")
			accept_event()
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_pointer_inside = true
		_pointer_pos = mm.position
		if _is_drawing and (_active_touch_id == -100 or _active_touch_id == -101):
			_continue_stroke(mm.position)
		queue_redraw()


func _begin_stroke(pos: Vector2) -> void:
	_is_drawing = true
	_pointer_inside = true
	_pointer_pos = pos
	_last_spawn_anchor = pos
	_stroke_trail = PackedVector2Array([pos])
	_stroke_modified = false
	_stroke_spawned_count = 0
	_cap_warned_this_stroke = false
	_divider_warned_this_stroke = false
	_stroke_start_snapshot = _snapshot_units()

	if tool_mode == ToolMode.ERASER:
		_erase_at(pos)
	else:
		if GameState.rules.tap_places_single_unit:
			_place_single_tap(pos)
	queue_redraw()


func _continue_stroke(pos: Vector2) -> void:
	_pointer_pos = pos
	if _stroke_trail.is_empty() or _stroke_trail[_stroke_trail.size() - 1].distance_to(pos) > 5.0:
		_stroke_trail.append(pos)

	if tool_mode == ToolMode.ERASER:
		_erase_at(pos)
		return

	var def: UnitDefinition = UnitCatalog.get_by_id(GameState.selected_unit_id)
	var spacing: float = ArmyUnitSpawner.compute_spawn_spacing(def, brush_size, GameState.rules)
	var dist: float = _last_spawn_anchor.distance_to(pos)
	if dist >= spacing:
		var dir: Vector2 = (pos - _last_spawn_anchor).normalized()
		var steps: int = int(floor(dist / spacing))
		for s_idx in range(1, steps + 1):
			var sample_pt: Vector2 = _last_spawn_anchor + dir * (float(s_idx) * spacing)
			_try_spawn_dab(sample_pt, dir, def)
		_last_spawn_anchor += dir * (float(steps) * spacing)
	queue_redraw()


func _end_stroke() -> void:
	if not _is_drawing:
		return
	_is_drawing = false
	_stroke_trail.clear()
	if _stroke_modified:
		_push_undo(_stroke_start_snapshot)
		_sync_to_game_state()
		state_changed.emit()
	_stroke_start_snapshot = []
	queue_redraw()


func _place_single_tap(pos: Vector2) -> void:
	var def: UnitDefinition = UnitCatalog.get_by_id(GameState.selected_unit_id)
	if def == null or not SaveManager.is_unit_unlocked(def.id):
		return
	_try_spawn_single(pos, def, false)


func _try_spawn_dab(center: Vector2, tangent: Vector2, def: UnitDefinition) -> void:
	if def == null or not SaveManager.is_unit_unlocked(def.id):
		return
	var candidates: Array[Vector2] = ArmyUnitSpawner.expand_dab_positions(center, tangent, brush_size, GameState.rules, _rng)
	for pt in candidates:
		_try_spawn_single(pt, def, true)


func _try_spawn_single(raw_pos: Vector2, def: UnitDefinition, check_overlap: bool) -> void:
	if size.x < 10.0 or size.y < 10.0:
		return
	var team_int: int = int(GameState.active_team)
	if GameState.current_mode == GameState.GameMode.CAMPAIGN and team_int == int(GameState.Team.BLUE):
		if not _divider_warned_this_stroke:
			_divider_warned_this_stroke = true
			feedback_message.emit("Campaign enemy (Blue) is locked. Draw your Red army!")
		return

	if not ArmyUnitSpawner.is_point_allowed(raw_pos, size, team_int, GameState.current_mode, GameState.rules):
		if not _divider_warned_this_stroke:
			_divider_warned_this_stroke = true
			var side_name: String = "left" if team_int == int(GameState.Team.RED) else "right"
			feedback_message.emit("Draw %s units on the %s side of the dashed line." % [GameState.get_team_name(GameState.active_team), side_name])
		return

	var is_unlimited: bool = ArmyUnitSpawner.is_unlimited_mode(GameState.current_mode)
	if not is_unlimited:
		var max_team: int = ArmyUnitSpawner.get_max_units_per_team(GameState.current_mode, GameState.rules)
		if count_team(GameState.active_team) >= max_team:
			if not _cap_warned_this_stroke:
				_cap_warned_this_stroke = true
				feedback_message.emit("%s team limit reached (%d units)." % [GameState.get_team_name(GameState.active_team), max_team])
			return

		if _units.size() >= GameState.rules.hard_max_total_units:
			if not _cap_warned_this_stroke:
				_cap_warned_this_stroke = true
				feedback_message.emit("Arena maximum reached (%d total units)." % GameState.rules.hard_max_total_units)
			return

	var clamped: Vector2 = ArmyUnitSpawner.clamp_point_to_battlefield(raw_pos, size, team_int, GameState.current_mode, GameState.rules)
	var overlap_mult: float = 1.05 if is_unlimited else 1.45
	if check_overlap and ArmyUnitSpawner.has_overlap(clamped, _units, size, def.radius * overlap_mult):
		return

	var norm: Vector2 = Vector2(clamped.x / size.x, clamped.y / size.y)
	_units.append(FormationCodec.make_unit_entry(def.id, team_int, norm, false))
	_stroke_modified = true
	_stroke_spawned_count += 1
	if _stroke_spawned_count % 3 == 1:
		AudioManager.play_click()
	# Graceful performance advisory for very large Sandbox armies (never blocks placement!)
	if is_unlimited:
		var total_n: int = _units.size()
		if total_n >= 400 and _perf_warned_level < 3:
			_perf_warned_level = 3
			feedback_message.emit("Large army (%d units): FPS may drop on lower-end Android devices." % total_n)
		elif total_n >= 250 and _perf_warned_level < 2:
			_perf_warned_level = 2
			feedback_message.emit("Big Sandbox army (%d units) — performance depends on your device." % total_n)
		elif total_n >= 150 and _perf_warned_level < 1:
			_perf_warned_level = 1
			feedback_message.emit("150+ units deployed! Keep an eye on device performance.")
	state_changed.emit()


func _erase_at(pos: Vector2) -> void:
	if size.x < 10.0 or size.y < 10.0:
		return
	var r_sq: float = brush_size * brush_size
	var kept: Array[Dictionary] = []
	var erased_any: bool = false
	for u in _units:
		if bool(u.get("locked", false)):
			kept.append(u)
			continue
		var npos: Vector2 = u.get("norm_pos", Vector2.ZERO) as Vector2
		var px: Vector2 = Vector2(npos.x * size.x, npos.y * size.y)
		if px.distance_squared_to(pos) <= r_sq:
			erased_any = true
		else:
			kept.append(u)
	if erased_any:
		_units = kept
		_stroke_modified = true
		state_changed.emit()
		queue_redraw()


func _snapshot_units() -> Array[Dictionary]:
	return FormationCodec.duplicate_units(_units)


func _push_undo(snapshot: Array[Dictionary]) -> void:
	_undo_stack.append(snapshot)
	if _undo_stack.size() > MAX_UNDO_STEPS:
		_undo_stack.pop_front()
	_redo_stack.clear()


func _sync_to_game_state() -> void:
	GameState.draft_units = FormationCodec.duplicate_units(_units)
	GameState.armies_changed.emit()


func _draw() -> void:
	var s: Vector2 = size
	if s.x <= 2.0 or s.y <= 2.0:
		return

	var divider_alpha: float = 0.88 if ArmyUnitSpawner.is_divider_enforced(GameState.current_mode, GameState.rules) else 0.38
	ComicUI.draw_arena_floor(self, s, false, divider_alpha)

	# Active stroke painted trail preview
	if _is_drawing and _stroke_trail.size() >= 2 and tool_mode == ToolMode.BRUSH:
		var tcol: Color = GameState.get_team_color(GameState.active_team)
		draw_polyline(_stroke_trail, Color(tcol.r, tcol.g, tcol.b, 0.22), brush_size * 0.85, true)

	# Depth-sort placed units by Y for clean 2D formation overlap
	var draw_list: Array[Dictionary] = []
	for u in _units:
		var npos: Vector2 = u.get("norm_pos", Vector2.ZERO) as Vector2
		draw_list.append({
			"unit_id": u.get("unit_id", &"infantry"),
			"team": int(u.get("team", 0)),
			"pos": Vector2(npos.x * s.x, npos.y * s.y),
			"locked": bool(u.get("locked", false)),
		})
	draw_list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a["pos"] as Vector2).y < (b["pos"] as Vector2).y
	)

	var bob: float = sin(_pulse_time * 3.0) * 1.1
	for item in draw_list:
		var def: UnitDefinition = UnitCatalog.get_by_id(item["unit_id"])
		var team: int = item["team"]
		var facing: float = 1.0 if team == int(GameState.Team.RED) else -1.0
		var phase_bob: float = bob if ((int((item["pos"] as Vector2).x) % 2) == 0) else -bob
		UnitRenderer.draw_unit(
			self,
			item["pos"] as Vector2,
			def,
			team,
			facing,
			0.0,
			phase_bob,
			1.0,
			false,
			def != null and def.unit_type == UnitDefinition.UnitType.COMMANDER
		)

	# Sandbox army role pills framed cleanly along the upper sandy clearing
	if GameState.current_mode == GameState.GameMode.SANDBOX:
		var lbl_font: Font = ThemeDB.fallback_font
		var p_txt: String = "PLAYER ARMY"
		var p_w: float = lbl_font.get_string_size(p_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var p_rect: Rect2 = Rect2(s.x * 0.23, s.y * 0.16, p_w + 18.0, 22.0)
		draw_rect(p_rect, Color(0.68, 0.12, 0.10, 0.88), true)
		draw_rect(p_rect, Color(0.98, 0.80, 0.18, 0.95), false, 1.8)
		draw_string(lbl_font, Vector2(p_rect.position.x + 9.0, p_rect.position.y + 15.5), p_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)

		var ai_tag: String = "COMPUTER ARMY (AI)"
		var ai_w: float = lbl_font.get_string_size(ai_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var a_rect: Rect2 = Rect2(s.x * 0.77 - ai_w - 18.0, s.y * 0.16, ai_w + 18.0, 22.0)
		draw_rect(a_rect, Color(0.10, 0.36, 0.80, 0.88), true)
		draw_rect(a_rect, Color(0.98, 0.80, 0.18, 0.95), false, 1.8)
		draw_string(lbl_font, Vector2(a_rect.position.x + 9.0, a_rect.position.y + 15.5), ai_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)

	# Subtle empty hint centered on empty sides
	if _units.is_empty():
		var hint_font: Font = ThemeDB.fallback_font
		var msg: String = "Drag or tap here to draw Red & Blue armies"
		var fsize: int = 20
		var tsize: Vector2 = hint_font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
		draw_string(hint_font, (s - tsize) * 0.5 + Vector2(0, 6), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.50, 0.56, 0.66, 0.72))

	# Live brush outline ring
	if _pointer_inside or _is_drawing:
		var ring_col: Color
		var draw_r: float = brush_size
		if tool_mode == ToolMode.ERASER:
			ring_col = Color(0.32, 0.36, 0.44, 0.85)
		else:
			ring_col = GameState.get_team_color(GameState.active_team)
			draw_r = brush_size * 0.55
		draw_circle(_pointer_pos, draw_r, Color(ring_col.r, ring_col.g, ring_col.b, 0.10))
		draw_arc(_pointer_pos, draw_r, 0.0, TAU, 32, Color(ring_col.r, ring_col.g, ring_col.b, 0.78), 2.2)
