extends Control
## Main Menu screen for Battle Arena Draw (landscape mobile layout).
## Provides clear primary actions, coin/stat summary pills, and working navigation to every screen.

var _coins_label: Label
var _battles_label: Label
var _update_btn: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	SaveManager.economy_changed.connect(_on_economy_changed)
	UpdateChecker.update_available.connect(_on_update_available)

	var bg: BattlefieldBackdrop = BattlefieldBackdrop.new()
	add_child(bg)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 42)
	margin.add_theme_constant_override("margin_right", 42)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 26)
	add_child(margin)

	var root_col: VBoxContainer = VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 18)
	margin.add_child(root_col)

	root_col.add_child(_build_top_bar())
	root_col.add_child(_build_center_hero())
	root_col.add_child(_build_bottom_bar())

	_refresh_stats()


func _build_top_bar() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)

	var brand_pill: PanelContainer = PanelContainer.new()
	brand_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL, UITheme.BORDER_LIGHT, 20, 2, 4))
	var brand_lbl: Label = Label.new()
	brand_lbl.text = "RED vs BLUE • MVP v0.2"
	brand_lbl.add_theme_font_size_override("font_size", 13)
	brand_lbl.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	brand_pill.add_child(brand_lbl)
	row.add_child(brand_pill)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	var battles_pill: PanelContainer = PanelContainer.new()
	battles_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL, UITheme.BORDER_LIGHT, 20, 2, 4))
	_battles_label = Label.new()
	_battles_label.add_theme_font_size_override("font_size", 14)
	_battles_label.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	battles_pill.add_child(_battles_label)
	row.add_child(battles_pill)

	var coins_pill: PanelContainer = PanelContainer.new()
	coins_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(1.0, 0.97, 0.88, 1.0), UITheme.ACCENT_GOLD, 20, 2, 4))
	_coins_label = Label.new()
	_coins_label.add_theme_font_size_override("font_size", 15)
	_coins_label.add_theme_color_override("font_color", Color(0.55, 0.34, 0.02, 1.0))
	coins_pill.add_child(_coins_label)
	row.add_child(coins_pill)

	return row


func _build_center_hero() -> Control:
	var split: HBoxContainer = HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 36)
	split.alignment = BoxContainer.ALIGNMENT_CENTER

	# Left column: Title + icon + tagline
	var hero_panel: PanelContainer = PanelContainer.new()
	hero_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hero_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(1.0, 1.0, 1.0, 0.92), UITheme.BORDER_LIGHT, 24, 2, 12))
	split.add_child(hero_panel)

	var hero_col: VBoxContainer = VBoxContainer.new()
	hero_col.add_theme_constant_override("separation", 14)
	hero_panel.add_child(hero_col)

	var badge_row: HBoxContainer = HBoxContainer.new()
	badge_row.add_theme_constant_override("separation", 16)
	badge_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	hero_col.add_child(badge_row)

	var logo: TextureRect = TextureRect.new()
	var tex: Texture2D = load("res://icon.svg")
	if tex != null:
		logo.texture = tex
	logo.custom_minimum_size = Vector2(76, 76)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge_row.add_child(logo)

	var title_stack: VBoxContainer = VBoxContainer.new()
	title_stack.add_theme_constant_override("separation", 2)
	title_stack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge_row.add_child(title_stack)

	var title: Label = Label.new()
	title.text = "Battle Arena Draw"
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	title_stack.add_child(title)

	var sub: Label = Label.new()
	sub.text = "2D Drawing Army Battle Simulator"
	sub.add_theme_font_size_override("font_size", 17)
	sub.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	title_stack.add_child(sub)

	var desc: Label = Label.new()
	desc.text = "Paint freehand formations for Red and Blue armies on a tactile canvas, customize your squad with 6 distinct unit classes, then press START to watch the battle unfold automatically."
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 16)
	desc.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	hero_col.add_child(desc)

	var chips_row: HBoxContainer = HBoxContainer.new()
	chips_row.add_theme_constant_override("separation", 10)
	hero_col.add_child(chips_row)
	chips_row.add_child(_make_team_chip("Red Legion", UITheme.ACCENT_RED))
	chips_row.add_child(_make_team_chip("Blue Vanguard", UITheme.ACCENT_BLUE))
	chips_row.add_child(_make_team_chip("6 Unit Classes", UITheme.ACCENT_DARK))

	# Right column: Primary navigation stack
	var nav_card: PanelContainer = PanelContainer.new()
	nav_card.custom_minimum_size = Vector2(360, 0)
	nav_card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nav_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL, UITheme.BORDER_LIGHT, 24, 2, 12))
	split.add_child(nav_card)

	var nav_col: VBoxContainer = VBoxContainer.new()
	nav_col.add_theme_constant_override("separation", 12)
	nav_card.add_child(nav_col)

	var play_btn: Button = Button.new()
	play_btn.text = "PLAY"
	UITheme.style_button(play_btn, UITheme.ACCENT_RED, Color.WHITE, 26, 16, Vector2(0, 68))
	UITheme.attach_tap_feedback(play_btn)
	play_btn.pressed.connect(func() -> void:
		AudioManager.play_confirm()
		SceneRouter.go_to(SceneRouter.Screen.MODE_SELECT)
	)
	nav_col.add_child(play_btn)

	var editor_btn: Button = Button.new()
	editor_btn.text = "Quick Draw Editor"
	UITheme.style_button(editor_btn, UITheme.ACCENT_BLUE, Color.WHITE, 20, 14, Vector2(0, 56))
	UITheme.attach_tap_feedback(editor_btn)
	editor_btn.pressed.connect(func() -> void:
		AudioManager.play_confirm()
		GameState.set_mode(GameState.GameMode.CUSTOM_DUEL)
		SceneRouter.go_to(SceneRouter.Screen.ARMY_EDITOR)
	)
	nav_col.add_child(editor_btn)

	var units_btn: Button = Button.new()
	units_btn.text = "Unit Collection"
	UITheme.style_secondary_button(units_btn, 18, 14, Vector2(0, 52))
	UITheme.attach_tap_feedback(units_btn)
	units_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		SceneRouter.go_to(SceneRouter.Screen.UNIT_COLLECTION)
	)
	nav_col.add_child(units_btn)

	var settings_btn: Button = Button.new()
	settings_btn.text = "Settings"
	UITheme.style_secondary_button(settings_btn, 18, 14, Vector2(0, 52))
	UITheme.attach_tap_feedback(settings_btn)
	settings_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		SceneRouter.go_to(SceneRouter.Screen.SETTINGS)
	)
	nav_col.add_child(settings_btn)

	return split


func _build_bottom_bar() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)

	var note: Label = Label.new()
	note.text = "Landscape Android • Offline Local Save • Original Artwork"
	note.add_theme_font_size_override("font_size", 13)
	note.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	row.add_child(note)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	_update_btn = Button.new()
	_update_btn.visible = UpdateChecker.has_update()
	UITheme.style_button(_update_btn, UITheme.ACCENT_GOLD, Color.WHITE, 14, 10, Vector2(180, 38))
	UITheme.attach_tap_feedback(_update_btn)
	_update_btn.pressed.connect(func() -> void:
		AudioManager.play_confirm()
		UpdateChecker.open_download_url()
	)
	if UpdateChecker.has_update():
		_update_btn.text = "Update v%s ↓" % String(UpdateChecker.latest_info.get("version_name", ""))
	row.add_child(_update_btn)

	var results_btn: Button = Button.new()
	results_btn.text = "Last Results"
	UITheme.style_secondary_button(results_btn, 14, 10, Vector2(130, 38))
	UITheme.attach_tap_feedback(results_btn)
	results_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		SceneRouter.go_to(SceneRouter.Screen.RESULTS)
	)
	row.add_child(results_btn)

	return row


func _make_team_chip(text: String, color: Color) -> PanelContainer:
	var chip: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(color.r, color.g, color.b, 0.12)
	sb.border_color = Color(color.r, color.g, color.b, 0.35)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	chip.add_theme_stylebox_override("panel", sb)

	var lbl: Label = Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", color.darkened(0.15))
	chip.add_child(lbl)
	return chip


func _refresh_stats() -> void:
	_coins_label.text = "Coins: %d" % SaveManager.get_coins()
	_battles_label.text = "Battles: %d" % SaveManager.get_stat("battles_played", 0)


func _on_economy_changed(_coins: int) -> void:
	_refresh_stats()


func _on_update_available(info: Dictionary) -> void:
	if _update_btn == null:
		return
	_update_btn.text = "Update v%s ↓" % String(info.get("version_name", ""))
	_update_btn.visible = true
