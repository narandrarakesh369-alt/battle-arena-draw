extends Control
## Real Results, Statistics & Achievements screen (Phase 6).
## Shows the latest completed battle breakdown (never fabricated) plus
## persistent lifetime stats and unlocked achievements.


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(BattlefieldBackdrop.new())

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	margin.add_child(col)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	col.add_child(header)

	var back_btn: Button = Button.new()
	back_btn.text = "← Back"
	UITheme.style_secondary_button(back_btn, 16, 12, Vector2(110, 44))
	UITheme.attach_tap_feedback(back_btn)
	back_btn.pressed.connect(func() -> void: SceneRouter.go_back())
	header.add_child(back_btn)

	var title: Label = Label.new()
	title.text = "Battle Results & Statistics"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	header.add_child(title)

	var coins_pill: PanelContainer = PanelContainer.new()
	coins_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(1.0, 0.97, 0.88, 1.0), UITheme.ACCENT_GOLD, 16, 2, 0))
	var clbl: Label = Label.new()
	clbl.text = "Coins: %d" % SaveManager.get_coins()
	clbl.add_theme_font_size_override("font_size", 15)
	clbl.add_theme_color_override("font_color", Color(0.55, 0.34, 0.02, 1.0))
	coins_pill.add_child(clbl)
	header.add_child(coins_pill)

	var split: HBoxContainer = HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 16)
	col.add_child(split)

	split.add_child(_build_latest_battle_card())
	split.add_child(_build_lifetime_card())
	col.add_child(_build_action_row())


func _build_latest_battle_card() -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL, UITheme.BORDER_LIGHT, 20, 2, 8))

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)

	var r: Dictionary = GameState.last_battle_result
	if r.is_empty():
		var empty_h: Label = Label.new()
		empty_h.text = "No Completed Battle Yet"
		empty_h.add_theme_font_size_override("font_size", 24)
		empty_h.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
		box.add_child(empty_h)
		var empty_p: Label = Label.new()
		empty_p.text = "Draw Red and Blue armies and finish a real battle to inspect damage, kills, survivors, MVP, and replay data here."
		empty_p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_p.add_theme_font_size_override("font_size", 15)
		empty_p.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
		box.add_child(empty_p)
		return card

	var winner: int = int(r.get("winner", -1))
	var headline: Label = Label.new()
	headline.text = String(r.get("headline", "Battle Finished"))
	headline.add_theme_font_size_override("font_size", 28)
	if winner == int(GameState.Team.RED):
		headline.add_theme_color_override("font_color", UITheme.ACCENT_RED_DARK)
	elif winner == int(GameState.Team.BLUE):
		headline.add_theme_color_override("font_color", UITheme.ACCENT_BLUE_DARK)
	else:
		headline.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	box.add_child(headline)

	var sub: Label = Label.new()
	sub.text = "%s • %.1fs • Seed #%d" % [String(r.get("mode", "")), float(r.get("duration", 0.0)), int(r.get("seed", 0))]
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	box.add_child(sub)

	var cmp: GridContainer = GridContainer.new()
	cmp.columns = 3
	cmp.add_theme_constant_override("h_separation", 10)
	cmp.add_theme_constant_override("v_separation", 8)
	box.add_child(cmp)

	cmp.add_child(_cell("METRIC", UITheme.TEXT_SECONDARY, HORIZONTAL_ALIGNMENT_LEFT))
	cmp.add_child(_cell("RED TEAM", UITheme.ACCENT_RED_DARK, HORIZONTAL_ALIGNMENT_CENTER))
	cmp.add_child(_cell("BLUE TEAM", UITheme.ACCENT_BLUE_DARK, HORIZONTAL_ALIGNMENT_CENTER))

	cmp.add_child(_cell("Survivors", UITheme.TEXT_PRIMARY, HORIZONTAL_ALIGNMENT_LEFT))
	cmp.add_child(_cell("%d / %d" % [int(r.get("red_alive", 0)), int(r.get("red_total", 0))], UITheme.ACCENT_RED, HORIZONTAL_ALIGNMENT_CENTER))
	cmp.add_child(_cell("%d / %d" % [int(r.get("blue_alive", 0)), int(r.get("blue_total", 0))], UITheme.ACCENT_BLUE, HORIZONTAL_ALIGNMENT_CENTER))

	cmp.add_child(_cell("Kills", UITheme.TEXT_PRIMARY, HORIZONTAL_ALIGNMENT_LEFT))
	cmp.add_child(_cell(str(int(r.get("red_kills", 0))), UITheme.ACCENT_RED, HORIZONTAL_ALIGNMENT_CENTER))
	cmp.add_child(_cell(str(int(r.get("blue_kills", 0))), UITheme.ACCENT_BLUE, HORIZONTAL_ALIGNMENT_CENTER))

	cmp.add_child(_cell("Damage Dealt", UITheme.TEXT_PRIMARY, HORIZONTAL_ALIGNMENT_LEFT))
	cmp.add_child(_cell(str(int(r.get("red_damage", 0))), UITheme.ACCENT_RED, HORIZONTAL_ALIGNMENT_CENTER))
	cmp.add_child(_cell(str(int(r.get("blue_damage", 0))), UITheme.ACCENT_BLUE, HORIZONTAL_ALIGNMENT_CENTER))

	var mvp_panel: PanelContainer = PanelContainer.new()
	mvp_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_SUBTLE, UITheme.BORDER_LIGHT, 12, 1, 0))
	var mvp_lbl: Label = Label.new()
	var mvp_team_name: String = GameState.get_team_name(int(r.get("mvp_team", 0)) as GameState.Team)
	mvp_lbl.text = "MVP: %s (%s) — %d Damage  •  Coins +%d" % [
		String(r.get("mvp_unit", "—")),
		mvp_team_name,
		int(r.get("mvp_damage", 0)),
		0 if bool(r.get("is_replay", false)) else int(r.get("coins_earned", 0)),
	]
	mvp_lbl.add_theme_font_size_override("font_size", 14)
	mvp_lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	mvp_panel.add_child(mvp_lbl)
	box.add_child(mvp_panel)

	var class_stats: Dictionary = r.get("class_stats", {}) as Dictionary
	if not class_stats.is_empty():
		var c_hdr: Label = Label.new()
		c_hdr.text = "Unit Class Breakdown"
		c_hdr.add_theme_font_size_override("font_size", 14)
		c_hdr.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
		box.add_child(c_hdr)
		for cname in class_stats.keys():
			var b: Dictionary = class_stats[cname] as Dictionary
			var line: Label = Label.new()
			line.text = "• %s (×%d): %d DMG, %d Kills" % [String(cname), int(b["count"]), int(round(float(b["damage"]))), int(b["kills"])]
			line.add_theme_font_size_override("font_size", 13)
			line.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
			box.add_child(line)

	return card


func _build_lifetime_card() -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(400, 0)
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL, UITheme.BORDER_LIGHT, 20, 2, 8))

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)

	var hdr: Label = Label.new()
	hdr.text = "Lifetime Record"
	hdr.add_theme_font_size_override("font_size", 22)
	hdr.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	box.add_child(hdr)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	box.add_child(grid)

	grid.add_child(_stat_tile("Battles", str(SaveManager.get_stat("battles_played")), UITheme.TEXT_PRIMARY))
	grid.add_child(_stat_tile("Defeated", str(SaveManager.get_stat("total_units_defeated")), UITheme.ACCENT_DARK))
	grid.add_child(_stat_tile("Red Wins", str(SaveManager.get_stat("red_wins")), UITheme.ACCENT_RED))
	grid.add_child(_stat_tile("Blue Wins", str(SaveManager.get_stat("blue_wins")), UITheme.ACCENT_BLUE))
	grid.add_child(_stat_tile("Draws", str(SaveManager.get_stat("draws")), UITheme.TEXT_SECONDARY))
	grid.add_child(_stat_tile("Deployed", str(SaveManager.get_stat("total_units_deployed")), UITheme.ACCENT_GREEN))

	var ach_hdr: Label = Label.new()
	var achs: Array = SaveManager.get_achievements()
	ach_hdr.text = "Achievements (%d / 5)" % achs.size()
	ach_hdr.add_theme_font_size_override("font_size", 15)
	ach_hdr.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	box.add_child(ach_hdr)

	var ach_defs: Array[Array] = [
		["first_battle", "First Clash — Finish any battle"],
		["big_army", "Grand Army — Deploy 50+ units"],
		["speed_win", "Swift Victory — Win in under 12s"],
		["veteran", "Veteran Tactician — Complete 5 battles"],
		["campaign_clear", "Campaign Champion — Clear Stage 5"],
	]
	for item in ach_defs:
		var done: bool = achs.has(item[0])
		var lbl: Label = Label.new()
		lbl.text = ("%s %s" % ["★" if done else "○", item[1]])
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", UITheme.ACCENT_GOLD.darkened(0.15) if done else UITheme.TEXT_SECONDARY)
		box.add_child(lbl)

	return card


func _build_action_row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)

	if not GameState.last_battle_result.is_empty():
		var replay_btn: Button = Button.new()
		replay_btn.text = "Replay Last Battle"
		UITheme.style_secondary_button(replay_btn, 16, 12, Vector2(190, 48))
		UITheme.attach_tap_feedback(replay_btn)
		replay_btn.pressed.connect(func() -> void:
			AudioManager.play_click()
			GameState.battle_seed = int(GameState.last_battle_result.get("seed", 1))
			GameState.is_replay = true
			SceneRouter.go_to(SceneRouter.Screen.BATTLE_ARENA, false)
		)
		row.add_child(replay_btn)

	var edit_btn: Button = Button.new()
	edit_btn.text = "Army Editor"
	UITheme.style_button(edit_btn, UITheme.ACCENT_BLUE, Color.WHITE, 16, 12, Vector2(170, 48))
	UITheme.attach_tap_feedback(edit_btn)
	edit_btn.pressed.connect(func() -> void:
		AudioManager.play_confirm()
		SceneRouter.go_to(SceneRouter.Screen.ARMY_EDITOR, false)
	)
	row.add_child(edit_btn)

	var menu_btn: Button = Button.new()
	menu_btn.text = "Main Menu"
	UITheme.style_secondary_button(menu_btn, 16, 12, Vector2(150, 48))
	UITheme.attach_tap_feedback(menu_btn)
	menu_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		SceneRouter.replace_with(SceneRouter.Screen.MAIN_MENU)
	)
	row.add_child(menu_btn)

	return row


func _cell(text: String, col: Color, align: HorizontalAlignment) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.horizontal_alignment = align
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", col)
	return lbl


func _stat_tile(title_text: String, value_text: String, accent: Color) -> PanelContainer:
	var tile: PanelContainer = PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_SUBTLE, UITheme.BORDER_LIGHT, 12, 1, 0))
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	tile.add_child(box)
	var val: Label = Label.new()
	val.text = value_text
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val.add_theme_font_size_override("font_size", 22)
	val.add_theme_color_override("font_color", accent)
	box.add_child(val)
	var lbl: Label = Label.new()
	lbl.text = title_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	box.add_child(lbl)
	return tile
