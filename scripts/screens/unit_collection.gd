extends Control
## Unit Collection screen backed by real UnitDefinition resources in data/units/.
## Displays stats for all 6 unit archetypes and supports local coin unlocking.

var _coins_label: Label
var _grid: GridContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(BattlefieldBackdrop.new())
	SaveManager.economy_changed.connect(func(_c: int) -> void: _rebuild())
	SaveManager.unit_unlocked.connect(func(_id: StringName) -> void: _rebuild())

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)

	var root_col: VBoxContainer = VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 16)
	margin.add_child(root_col)

	root_col.add_child(_build_header())

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_col.add_child(scroll)

	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 16)
	_grid.add_theme_constant_override("v_separation", 16)
	scroll.add_child(_grid)

	_rebuild()


func _build_header() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)

	var back_btn: Button = Button.new()
	back_btn.text = "← Back"
	UITheme.style_secondary_button(back_btn, 18, 12, Vector2(120, 48))
	UITheme.attach_tap_feedback(back_btn)
	back_btn.pressed.connect(func() -> void: SceneRouter.go_back())
	row.add_child(back_btn)

	var title_box: VBoxContainer = VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	row.add_child(title_box)

	var title: Label = Label.new()
	title.text = "Unit Collection"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	title_box.add_child(title)

	var sub: Label = Label.new()
	sub.text = "Inspect unit roles, combat stats, and unlock specialist units with coins."
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	title_box.add_child(sub)

	var coins_pill: PanelContainer = PanelContainer.new()
	coins_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(1.0, 0.97, 0.88, 1.0), UITheme.ACCENT_GOLD, 18, 2, 4))
	_coins_label = Label.new()
	_coins_label.add_theme_font_size_override("font_size", 16)
	_coins_label.add_theme_color_override("font_color", Color(0.55, 0.34, 0.02, 1.0))
	coins_pill.add_child(_coins_label)
	row.add_child(coins_pill)

	return row


func _rebuild() -> void:
	_coins_label.text = "Coins: %d" % SaveManager.get_coins()
	for child in _grid.get_children():
		child.queue_free()
	for def in UnitCatalog.get_all():
		_grid.add_child(_build_unit_card(def))


func _build_unit_card(def: UnitDefinition) -> PanelContainer:
	var unlocked: bool = SaveManager.is_unit_unlocked(def.id)
	var border: Color = def.accent_tint if unlocked else UITheme.BORDER_LIGHT
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL, border, 18, 2, 8))

	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)

	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	col.add_child(head)

	var portrait: UnitPortrait = UnitPortrait.new()
	portrait.custom_minimum_size = Vector2(68, 68)
	portrait.setup(def, int(GameState.Team.RED), false, false)
	portrait.set_visual_state(int(GameState.Team.RED), false, not unlocked)
	head.add_child(portrait)

	var name_col: VBoxContainer = VBoxContainer.new()
	name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_col)

	var name_lbl: Label = Label.new()
	name_lbl.text = def.display_name
	name_lbl.add_theme_font_size_override("font_size", 20)
	name_lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	name_col.add_child(name_lbl)

	var role_lbl: Label = Label.new()
	role_lbl.text = "%s • %d pts" % [def.role_label, def.cost_points]
	role_lbl.add_theme_font_size_override("font_size", 13)
	role_lbl.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	name_col.add_child(role_lbl)

	var desc: Label = Label.new()
	desc.text = def.description
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(0, 44)
	desc.add_theme_font_size_override("font_size", 13)
	desc.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	col.add_child(desc)

	var stats: GridContainer = GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 10)
	stats.add_theme_constant_override("v_separation", 4)
	col.add_child(stats)
	stats.add_child(_stat_label("HP: %d" % int(def.max_health)))
	stats.add_child(_stat_label("DMG: %d" % int(def.damage)))
	stats.add_child(_stat_label("RNG: %d" % int(def.attack_range)))
	stats.add_child(_stat_label("SPD: %d" % int(def.move_speed)))
	stats.add_child(_stat_label("CD: %.2fs" % def.attack_cooldown))
	stats.add_child(_stat_label("ARM: %d" % int(def.armor)))

	var btn: Button = Button.new()
	if unlocked:
		btn.text = "EQUIP FOR EDITOR"
		UITheme.style_button(btn, UITheme.ACCENT_BLUE, Color.WHITE, 14, 10, Vector2(0, 42))
		btn.pressed.connect(func() -> void:
			AudioManager.play_confirm()
			GameState.selected_unit_id = def.id
			SceneRouter.go_to(SceneRouter.Screen.ARMY_EDITOR)
		)
	else:
		var can_afford: bool = SaveManager.get_coins() >= def.unlock_coin_cost
		btn.text = "UNLOCK (%d Coins)" % def.unlock_coin_cost
		btn.disabled = not can_afford
		UITheme.style_button(btn, UITheme.ACCENT_GOLD, Color.WHITE, 14, 10, Vector2(0, 42))
		btn.pressed.connect(func() -> void:
			if SaveManager.try_unlock_unit(def):
				AudioManager.play_unlock()
		)
	UITheme.attach_tap_feedback(btn)
	col.add_child(btn)

	return card


func _stat_label(text: String) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	return lbl
