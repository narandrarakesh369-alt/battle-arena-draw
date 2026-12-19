class_name UnitPortrait
extends Control
## Crisp visual portrait control rendering an actual warrior silhouette via UnitRenderer.
## Replaces text-only warrior buttons in the Army Editor and Unit Collection cards.

signal clicked()

var unit_def: UnitDefinition = null
var display_team: int = 0
var is_selected: bool = false
var is_locked: bool = false
var interactive: bool = true
var show_cost_chip: bool = true
var _hovered: bool = false
var _pressed: bool = false


func setup(p_def: UnitDefinition, p_team: int = 0, p_interactive: bool = true, p_show_cost: bool = true) -> void:
	unit_def = p_def
	display_team = p_team
	interactive = p_interactive
	show_cost_chip = p_show_cost
	if unit_def != null:
		tooltip_text = "%s (%s) — %d pts" % [unit_def.display_name, unit_def.role_label, unit_def.cost_points]
	mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if interactive else Control.CURSOR_ARROW
	queue_redraw()


func set_visual_state(p_team: int, p_selected: bool, p_locked: bool) -> void:
	display_team = p_team
	is_selected = p_selected
	is_locked = p_locked
	queue_redraw()


func _ready() -> void:
	mouse_entered.connect(func() -> void:
		_hovered = true
		if interactive:
			queue_redraw()
	)
	mouse_exited.connect(func() -> void:
		_hovered = false
		_pressed = false
		if interactive:
			queue_redraw()
	)


func _gui_input(event: InputEvent) -> void:
	if not interactive:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_pressed = true
				queue_redraw()
			elif _pressed:
				_pressed = false
				queue_redraw()
				clicked.emit()
			accept_event()
	elif event is InputEventScreenTouch:
		var te: InputEventScreenTouch = event as InputEventScreenTouch
		if te.pressed:
			_pressed = true
			queue_redraw()
		elif _pressed:
			_pressed = false
			queue_redraw()
			clicked.emit()
		accept_event()


func _draw() -> void:
	if size.x <= 2.0 or size.y <= 2.0:
		return

	var rect: Rect2 = Rect2(Vector2(2.0, 2.0), size - Vector2(4.0, 4.0))
	var team_col: Color = UITheme.ACCENT_RED if display_team == int(GameState.Team.RED) else UITheme.ACCENT_BLUE
	var accent: Color = unit_def.accent_tint if unit_def != null else team_col

	# Rounded card background
	var bg_col: Color = UITheme.BG_PANEL
	if is_locked:
		bg_col = Color(0.92, 0.94, 0.96, 1.0)
	elif is_selected:
		bg_col = Color(team_col.r, team_col.g, team_col.b, 0.14)
	elif _pressed:
		bg_col = UITheme.BG_SUBTLE
	elif _hovered and interactive:
		bg_col = Color(0.96, 0.97, 0.99, 1.0)

	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = team_col if is_selected else (accent.darkened(0.1) if (_hovered and interactive and not is_locked) else UITheme.BORDER_LIGHT)
	sb.set_border_width_all(3 if is_selected else 2)
	sb.set_corner_radius_all(12)
	if is_selected:
		sb.shadow_color = Color(team_col.r, team_col.g, team_col.b, 0.25)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(0, 2)
	draw_style_box(sb, rect)

	# Subtle circular pedestal behind warrior
	var center: Vector2 = size * 0.5
	var ped_r: float = minf(size.x, size.y) * 0.34
	var ped_col: Color = Color(0.65, 0.69, 0.76, 0.16) if is_locked else Color(accent.r, accent.g, accent.b, 0.14)
	draw_circle(center + Vector2(0.0, 2.0), ped_r, ped_col)

	# Render the actual high-detail chibi armored warrior portrait
	if unit_def != null:
		var tex: Texture2D = UnitRenderer.get_unit_texture(unit_def.id, display_team)
		if tex != null:
			var pad: float = 5.0 if show_cost_chip else 4.0
			var box_sz: float = minf(size.x, size.y) - pad * 2.0
			if _pressed:
				box_sz *= 0.92
			var dst: Rect2 = Rect2(center.x - box_sz * 0.5, center.y - box_sz * 0.5, box_sz, box_sz)
			var tint: Color = Color(0.65, 0.68, 0.74, 0.55) if is_locked else Color.WHITE
			draw_texture_rect(tex, dst, false, tint)
		else:
			var scale_factor: float = clampf(minf(size.x, size.y) / 52.0, 0.85, 1.48)
			var origin: Vector2 = center + Vector2(-2.0, 6.0 * scale_factor)
			draw_set_transform(origin, 0.0, Vector2(scale_factor, scale_factor))
			UnitRenderer.draw_unit(self, Vector2.ZERO, unit_def, display_team, 1.0, 0.0, 0.0, 1.0, false, false, 0.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Minimal numeric point-cost badge (bottom-right)
	if show_cost_chip and unit_def != null and not is_locked:
		var badge_w: float = 24.0
		var badge_h: float = 16.0
		var b_rect: Rect2 = Rect2(size.x - badge_w - 5.0, size.y - badge_h - 5.0, badge_w, badge_h)
		var bsb: StyleBoxFlat = StyleBoxFlat.new()
		bsb.bg_color = team_col if is_selected else Color(0.16, 0.20, 0.28, 0.82)
		bsb.set_corner_radius_all(6)
		draw_style_box(bsb, b_rect)
		var font: Font = ThemeDB.fallback_font
		var txt: String = str(unit_def.cost_points)
		var ts: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
		draw_string(font, b_rect.position + Vector2((badge_w - ts.x) * 0.5, 12.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)

	# Crisp padlock icon overlay when locked (no ugly "Locked" text!)
	if is_locked:
		var lock_bg: Color = Color(0.15, 0.19, 0.26, 0.72)
		draw_rect(rect, Color(0.95, 0.96, 0.98, 0.42), true)
		var lc: Vector2 = Vector2(size.x - 16.0, size.y - 16.0)
		draw_circle(lc, 10.0, lock_bg)
		draw_arc(lc + Vector2(0.0, -2.0), 3.4, PI, TAU, 8, Color.WHITE, 1.8)
		draw_rect(Rect2(lc + Vector2(-4.5, -1.5), Vector2(9.0, 6.5)), Color.WHITE, true)
