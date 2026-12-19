class_name UnitRenderer
extends RefCounted
## Original procedural 2D unit renderer shared between the Army Editor preview
## and the Battle Arena simulation. Zero external copyrighted art required.
## Draws readable silhouettes, weapons, shields, banners, and team rings at 60 FPS.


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
	attack_swing: float = 0.0
) -> void:
	if def == null:
		return

	var base_color: Color = UITheme.ACCENT_RED if team == int(GameState.Team.RED) else UITheme.ACCENT_BLUE
	var dark_color: Color = UITheme.ACCENT_RED_DARK if team == int(GameState.Team.RED) else UITheme.ACCENT_BLUE_DARK
	var body_color: Color = base_color.lerp(Color.WHITE, clampf(hit_flash, 0.0, 1.0))
	var outline_color: Color = dark_color.lerp(Color.WHITE, clampf(hit_flash * 0.8, 0.0, 1.0))
	var dir: float = 1.0 if facing_x >= 0.0 else -1.0
	var r: float = def.radius
	var p: Vector2 = pos + Vector2(0.0, bob_offset)

	# Commander buff aura ring
	if show_aura and def.aura_radius > 0.0:
		canvas.draw_circle(pos, def.aura_radius, Color(UITheme.ACCENT_GOLD.r, UITheme.ACCENT_GOLD.g, UITheme.ACCENT_GOLD.b, 0.08))
		canvas.draw_arc(pos, def.aura_radius, 0.0, TAU, 36, Color(UITheme.ACCENT_GOLD.r, UITheme.ACCENT_GOLD.g, UITheme.ACCENT_GOLD.b, 0.32), 2.0)

	# Ground shadow & team foot ring
	canvas.draw_circle(pos + Vector2(0.0, r * 0.55), r * 0.85, Color(0.08, 0.12, 0.20, 0.15))
	canvas.draw_arc(pos + Vector2(0.0, r * 0.45), r * 0.96, 0.0, TAU, 18, Color(base_color.r, base_color.g, base_color.b, 0.55), 2.2)

	# Class-specific back accessories (banner / quiver)
	match def.unit_type:
		UnitDefinition.UnitType.COMMANDER:
			var pole_top: Vector2 = p + Vector2(-dir * r * 0.55, -r * 2.1)
			canvas.draw_line(p + Vector2(-dir * r * 0.55, r * 0.3), pole_top, Color(0.28, 0.20, 0.14, 1.0), 2.5)
			var pennant: PackedVector2Array = PackedVector2Array([
				pole_top,
				pole_top + Vector2(-dir * r * 1.15, r * 0.35),
				pole_top + Vector2(0.0, r * 0.80),
			])
			canvas.draw_colored_polygon(pennant, base_color)
			canvas.draw_polyline(pennant, UITheme.ACCENT_GOLD, 1.5)
		UnitDefinition.UnitType.ARCHER:
			canvas.draw_line(p + Vector2(-dir * r * 0.55, -r * 0.7), p + Vector2(-dir * r * 0.85, r * 0.1), Color(0.42, 0.28, 0.16, 1.0), 3.0)

	# Torso & head
	canvas.draw_circle(p, r * 0.72, body_color)
	canvas.draw_arc(p, r * 0.72, 0.0, TAU, 16, outline_color, 2.0)

	var head_pos: Vector2 = p + Vector2(0.0, -r * 0.82)
	var skin: Color = Color(0.98, 0.85, 0.72, 1.0).lerp(Color.WHITE, clampf(hit_flash * 0.6, 0.0, 1.0))
	canvas.draw_circle(head_pos, r * 0.44, skin)
	canvas.draw_arc(head_pos, r * 0.44, 0.0, TAU, 12, Color(0.25, 0.22, 0.20, 0.55), 1.3)

	# Helmet / headgear
	var helm_col: Color = Color(0.32, 0.36, 0.44, 1.0)
	match def.unit_type:
		UnitDefinition.UnitType.ARCHER:
			helm_col = Color(0.18, 0.46, 0.30, 1.0)
			canvas.draw_arc(head_pos, r * 0.46, PI * 1.05, PI * 1.95, 10, helm_col, 3.8)
		UnitDefinition.UnitType.HEAVY_WARRIOR:
			helm_col = Color(0.24, 0.26, 0.34, 1.0)
			canvas.draw_arc(head_pos, r * 0.48, PI, TAU, 10, helm_col, 4.6)
			# Small horns
			canvas.draw_line(head_pos + Vector2(-r * 0.42, -r * 0.15), head_pos + Vector2(-r * 0.68, -r * 0.55), Color(0.92, 0.88, 0.76, 1.0), 2.4)
			canvas.draw_line(head_pos + Vector2(r * 0.42, -r * 0.15), head_pos + Vector2(r * 0.68, -r * 0.55), Color(0.92, 0.88, 0.76, 1.0), 2.4)
		UnitDefinition.UnitType.COMMANDER:
			canvas.draw_arc(head_pos, r * 0.46, PI * 1.08, PI * 1.92, 10, UITheme.ACCENT_GOLD, 4.2)
		_:
			canvas.draw_arc(head_pos, r * 0.46, PI * 1.05, PI * 1.95, 10, helm_col, 3.4)

	# Weapon & shield silhouette (with attack lunge/swing)
	var thrust: float = sin(attack_swing * PI) * (r * 0.65)
	match def.unit_type:
		UnitDefinition.UnitType.INFANTRY:
			var hilt: Vector2 = p + Vector2(dir * (r * 0.55 + thrust), -r * 0.1)
			var tip: Vector2 = hilt + Vector2(dir * r * 1.05, -r * 0.75)
			canvas.draw_line(hilt, tip, Color(0.84, 0.88, 0.94, 1.0), 3.0)
			canvas.draw_circle(p + Vector2(dir * r * 0.42, r * 0.22), r * 0.36, dark_color)
		UnitDefinition.UnitType.ARCHER:
			var bow_c: Vector2 = p + Vector2(dir * (r * 0.72), -r * 0.15)
			var start_a: float = -PI * 0.42 if dir > 0.0 else PI * 0.58
			var end_a: float = PI * 0.42 if dir > 0.0 else PI * 1.42
			canvas.draw_arc(bow_c, r * 0.68, start_a, end_a, 10, Color(0.52, 0.31, 0.14, 1.0), 2.6)
			canvas.draw_line(bow_c + Vector2(0.0, -r * 0.65), bow_c + Vector2(0.0, r * 0.65), Color(0.25, 0.25, 0.28, 0.8), 1.0)
		UnitDefinition.UnitType.SPEARMAN:
			var back: Vector2 = p + Vector2(-dir * r * 0.65, r * 0.25)
			var spear_tip: Vector2 = p + Vector2(dir * (r * 2.05 + thrust), -r * 0.25)
			canvas.draw_line(back, spear_tip, Color(0.46, 0.32, 0.18, 1.0), 2.5)
			canvas.draw_line(spear_tip - Vector2(dir * 6.0, 0.0), spear_tip, Color(0.86, 0.90, 0.96, 1.0), 4.0)
		UnitDefinition.UnitType.SHIELD_BEARER:
			var sx: float = p.x + dir * (r * 0.72 + thrust * 0.35)
			var shield_rect: Rect2 = Rect2(sx - 4.0, p.y - r * 0.85, 8.0, r * 1.55)
			canvas.draw_rect(shield_rect, dark_color, true)
			canvas.draw_rect(shield_rect, UITheme.ACCENT_GOLD, false, 1.5)
		UnitDefinition.UnitType.HEAVY_WARRIOR:
			var handle: Vector2 = p + Vector2(dir * (r * 0.45 + thrust), -r * 0.1)
			var head_m: Vector2 = handle + Vector2(dir * r * 0.95, -r * 0.65)
			canvas.draw_line(handle, head_m, Color(0.38, 0.26, 0.16, 1.0), 3.6)
			canvas.draw_rect(Rect2(head_m - Vector2(6.0, 5.0), Vector2(12.0, 10.0)), Color(0.30, 0.33, 0.40, 1.0), true)
		UnitDefinition.UnitType.COMMANDER:
			var chilt: Vector2 = p + Vector2(dir * (r * 0.58 + thrust), -r * 0.08)
			var ctip: Vector2 = chilt + Vector2(dir * r * 1.25, -r * 0.85)
			canvas.draw_line(chilt, ctip, UITheme.ACCENT_GOLD, 3.2)

	# Compact health bar (shown when damaged in combat)
	if show_hp_bar and hp_ratio < 0.995:
		var bar_w: float = r * 2.1
		var bar_h: float = 4.5
		var bx: float = pos.x - bar_w * 0.5
		var by: float = pos.y - r * 2.05
		canvas.draw_rect(Rect2(bx, by, bar_w, bar_h), Color(0.10, 0.12, 0.16, 0.65), true)
		var fill_col: Color = Color(0.22, 0.78, 0.38, 1.0) if hp_ratio > 0.45 else Color(0.95, 0.32, 0.25, 1.0)
		canvas.draw_rect(Rect2(bx + 1.0, by + 1.0, maxf(0.0, (bar_w - 2.0) * clampf(hp_ratio, 0.0, 1.0)), bar_h - 2.0), fill_col, true)
