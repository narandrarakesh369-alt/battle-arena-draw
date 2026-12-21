extends Control
## Gold-framed parchment Unit Collection screen matching the Battle Arena Draw mockup.
## Displays all 6 chibi armored warrior classes with colored comic headers, role badges,
## live portraits, combat stats, and local coin unlocking.

var _coins_label: Label
var _grid: GridContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ComicUI.add_valley_backdrop(self, 0.08)
	SaveManager.economy_changed.connect(func(_c: int) -> void: _rebuild())
	SaveManager.unit_unlocked.connect(func(_id: StringName) -> void: _rebuild())

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)

	var root_col: VBoxContainer = VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 8)
	margin.add_child(root_col)

	root_col.add_child(_build_header())

	var sub_bg: PanelContainer = PanelContainer.new()
	sub_bg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sub_bg.add_theme_stylebox_override("panel", ComicUI.make_style(Color(0.96, 0.92, 0.82, 0.96), Color(0.28, 0.22, 0.16, 0.90), 10, 2, 2, 22, 4))
	var sub: Label = Label.new()
	sub.text = "Inspect unit roles, combat stats, and unlock specialist units with coins."
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", ComicUI.BROWN_TEXT)
	sub_bg.add_child(sub)
	root_col.add_child(sub_bg)

	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 12)
	root_col.add_child(_grid)

	_rebuild()


func _build_header() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)

	var back_btn: Button = ComicUI.make_back_button(func() -> void: SceneRouter.go_back())
	back_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(back_btn)

	row.add_child(ComicUI.make_mini_logo())

	var sp_l: Control = Control.new()
	sp_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp_l)

	var ribbon: PanelContainer = ComicUI.make_ribbon_banner("♛  Unit Collection", ComicUI.CRIMSON, 360.0, 26)
	ribbon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ribbon)

	var sp_r: Control = Control.new()
	sp_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp_r)

	var cp: PanelContainer = ComicUI.make_coin_pill(SaveManager.get_coins())
	cp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_coins_label = cp.find_child("CoinLabel", true, false) as Label
	row.add_child(cp)
	return row


func _rebuild() -> void:
	if _coins_label != null:
		_coins_label.text = "Coins: %d" % SaveManager.get_coins()
	for child in _grid.get_children():
		child.queue_free()
	for def in UnitCatalog.get_all():
		_grid.add_child(_build_unit_card(def))


func _class_header_color(ut: UnitDefinition.UnitType) -> Color:
	match ut:
		UnitDefinition.UnitType.INFANTRY: return Color(0.76, 0.14, 0.12, 1.0)
		UnitDefinition.UnitType.ARCHER: return Color(0.16, 0.56, 0.24, 1.0)
		UnitDefinition.UnitType.SPEARMAN: return Color(0.84, 0.44, 0.08, 1.0)
		UnitDefinition.UnitType.SHIELD_BEARER: return Color(0.14, 0.40, 0.80, 1.0)
		UnitDefinition.UnitType.HEAVY_WARRIOR: return Color(0.46, 0.22, 0.68, 1.0)
		_: return Color(0.84, 0.60, 0.08, 1.0)


func _build_unit_card(def: UnitDefinition) -> Control:
	var unlocked: bool = SaveManager.is_unit_unlocked(def.id)
	var hdr_col: Color = _class_header_color(def.unit_type)

	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var cstyle: StyleBoxFlat = ComicUI.make_style(ComicUI.PARCHMENT, ComicUI.GOLD_BORDER if unlocked else Color(0.62, 0.58, 0.50, 1.0), 18, 4, 6, 0, 0)
	card.add_theme_stylebox_override("panel", cstyle)

	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)

	# Colored comic header stripe
	var hdr: PanelContainer = PanelContainer.new()
	var hsb: StyleBoxFlat = StyleBoxFlat.new()
	hsb.bg_color = hdr_col
	hsb.corner_radius_top_left = 14
	hsb.corner_radius_top_right = 14
	hsb.content_margin_left = 14
	hsb.content_margin_right = 12
	hsb.content_margin_top = 6
	hsb.content_margin_bottom = 6
	hdr.add_theme_stylebox_override("panel", hsb)
	col.add_child(hdr)

	var hrow: HBoxContainer = HBoxContainer.new()
	hdr.add_child(hrow)

	var name_lbl: Label = ComicUI.outlined_label(def.display_name, 20, Color.WHITE, 4)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hrow.add_child(name_lbl)

	var role_pill: PanelContainer = PanelContainer.new()
	role_pill.add_theme_stylebox_override("panel", ComicUI.make_style(Color(1.0, 0.94, 0.72, 1.0), ComicUI.INK, 12, 2, 0, 10, 2))
	var rlbl: Label = Label.new()
	rlbl.text = def.role_label
	rlbl.add_theme_font_size_override("font_size", 11)
	rlbl.add_theme_color_override("font_color", ComicUI.INK)
	role_pill.add_child(rlbl)
	hrow.add_child(role_pill)

	# Body: large chibi warrior portrait left + description & stats right
	var body_pad: MarginContainer = MarginContainer.new()
	body_pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_pad.add_theme_constant_override("margin_left", 10)
	body_pad.add_theme_constant_override("margin_right", 10)
	body_pad.add_theme_constant_override("margin_top", 2)
	body_pad.add_theme_constant_override("margin_bottom", 8)
	col.add_child(body_pad)

	var bcol: VBoxContainer = VBoxContainer.new()
	bcol.add_theme_constant_override("separation", 6)
	body_pad.add_child(bcol)

	var mid: HBoxContainer = HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 8)
	bcol.add_child(mid)

	var portrait: UnitPortrait = UnitPortrait.new()
	portrait.custom_minimum_size = Vector2(118, 124)
	portrait.setup(def, int(GameState.Team.RED), false, false)
	portrait.set_visual_state(int(GameState.Team.RED), false, not unlocked)
	mid.add_child(portrait)

	var right_info: VBoxContainer = VBoxContainer.new()
	right_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_info.add_theme_constant_override("separation", 6)
	mid.add_child(right_info)

	var desc: Label = Label.new()
	desc.text = def.description
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 12)
	desc.add_theme_color_override("font_color", ComicUI.BROWN_SUB)
	right_info.add_child(desc)

	var stats: GridContainer = GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 10)
	stats.add_theme_constant_override("v_separation", 3)
	right_info.add_child(stats)
	stats.add_child(_stat_lbl("HP: %d" % int(def.max_health)))
	stats.add_child(_stat_lbl("DMG: %d" % int(def.damage)))
	stats.add_child(_stat_lbl("RNG: %d" % int(def.attack_range)))
	stats.add_child(_stat_lbl("SPD: %d" % int(def.move_speed)))
	stats.add_child(_stat_lbl("CD: %.2fs" % def.attack_cooldown))
	stats.add_child(_stat_lbl("ARM: %d" % int(def.armor)))

	# Action CTA button
	var btn: Button
	if unlocked:
		btn = ComicUI.make_glossy_button("✓  EQUIP FOR EDITOR", Color(0.14, 0.48, 0.90), Color.WHITE, 14, 16, Vector2(0, 38))
		btn.pressed.connect(func() -> void:
			AudioManager.play_confirm()
			GameState.selected_unit_id = def.id
			SceneRouter.go_to(SceneRouter.Screen.ARMY_EDITOR)
		)
	else:
		var afford: bool = SaveManager.get_coins() >= def.unlock_coin_cost
		btn = ComicUI.make_glossy_button("UNLOCK (%d Coins)" % def.unlock_coin_cost, Color(0.92, 0.64, 0.08), Color.WHITE, 14, 16, Vector2(0, 38))
		btn.disabled = not afford
		btn.pressed.connect(func() -> void:
			if SaveManager.try_unlock_unit(def):
				AudioManager.play_unlock()
				AudioManager.play_coin()
			else:
				AudioManager.play_error()
		)
	bcol.add_child(btn)
	return card


func _stat_lbl(text: String) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", ComicUI.BROWN_TEXT)
	return l
