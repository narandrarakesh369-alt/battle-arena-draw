extends Control
## Gold-framed parchment Battle Results & Statistics screen matching the comic mockup.
## Shows real battle results (winner banner, flanking Red & Blue Commanders, comparison
## table, MVP chibi portrait, class breakdown), Lifetime Record tiles, Achievements, and actions.


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ComicUI.add_valley_backdrop(self, 0.08)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	margin.add_child(col)

	col.add_child(_build_header())

	var split: HBoxContainer = HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 14)
	col.add_child(split)

	split.add_child(_build_latest_battle_card())
	split.add_child(_build_lifetime_card())
	col.add_child(_build_action_row())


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

	var ribbon: PanelContainer = ComicUI.make_ribbon_banner("🏆  Battle Results & Statistics", ComicUI.CRIMSON, 420.0, 24)
	ribbon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ribbon)

	var sp_r: Control = Control.new()
	sp_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp_r)

	var cp: PanelContainer = ComicUI.make_coin_pill(SaveManager.get_coins())
	cp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(cp)
	return row


func _build_latest_battle_card() -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", ComicUI.make_style(ComicUI.PARCHMENT, ComicUI.GOLD_BORDER, 22, 4, 8, 16, 12))

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)

	var r: Dictionary = GameState.last_battle_result
	if r.is_empty():
		var empty_h: Label = ComicUI.outlined_label("No Completed Battle Yet", 26, Color(0.95, 0.72, 0.16), 4)
		box.add_child(empty_h)
		var empty_p: Label = Label.new()
		empty_p.text = "Draw Red and Blue armies and finish a real battle to inspect damage, kills, survivors, MVP, and replay data here."
		empty_p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_p.add_theme_font_size_override("font_size", 16)
		empty_p.add_theme_color_override("font_color", ComicUI.BROWN_SUB)
		box.add_child(empty_p)
		return card

	var winner: int = int(r.get("winner", -1))
	var win_col: Color = Color(0.14, 0.44, 0.86) if winner == int(GameState.Team.BLUE) else (Color(0.80, 0.14, 0.14) if winner == int(GameState.Team.RED) else Color(0.42, 0.36, 0.28))

	# Winner banner flanked by real chibi Red & Blue Commanders!
	var hero_row: HBoxContainer = HBoxContainer.new()
	hero_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_row.add_theme_constant_override("separation", 8)
	box.add_child(hero_row)

	var r_cmd: TextureRect = TextureRect.new()
	r_cmd.texture = UnitRenderer.get_unit_texture(&"commander", 0)
	r_cmd.custom_minimum_size = Vector2(96, 96)
	r_cmd.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r_cmd.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero_row.add_child(r_cmd)

	var mid_banner: VBoxContainer = VBoxContainer.new()
	mid_banner.alignment = BoxContainer.ALIGNMENT_CENTER
	mid_banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_banner.add_theme_constant_override("separation", 4)
	hero_row.add_child(mid_banner)

	var win_ribbon: PanelContainer = ComicUI.make_ribbon_banner(String(r.get("headline", "Battle Finished")), win_col, 260.0, 26)
	mid_banner.add_child(win_ribbon)

	var sub_pill: PanelContainer = PanelContainer.new()
	sub_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sub_pill.add_theme_stylebox_override("panel", ComicUI.make_style(ComicUI.PARCHMENT_DARK, ComicUI.INK, 10, 2, 0, 14, 3))
	var sub: Label = Label.new()
	var mode_tag: String = String(r.get("mode", ""))
	if bool(r.get("is_sandbox", false)):
		mode_tag = "Sandbox • %s (%s)" % [SandboxAI.get_difficulty_name(int(r.get("sandbox_difficulty", 0))), SandboxAI.format_speed(float(r.get("sandbox_speed", 1.0)))]
	sub.text = "%s • %.1fs • Seed #%d" % [mode_tag, float(r.get("duration", 0.0)), int(r.get("seed", 0))]
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", ComicUI.BROWN_TEXT)
	sub_pill.add_child(sub)
	mid_banner.add_child(sub_pill)

	var b_cmd: TextureRect = TextureRect.new()
	b_cmd.texture = UnitRenderer.get_unit_texture(&"commander", 1)
	b_cmd.flip_h = true
	b_cmd.custom_minimum_size = Vector2(96, 96)
	b_cmd.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	b_cmd.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero_row.add_child(b_cmd)

	# Comparison table
	var tbl_bg: PanelContainer = PanelContainer.new()
	tbl_bg.add_theme_stylebox_override("panel", ComicUI.make_style(ComicUI.PARCHMENT_ROW, Color(0.70, 0.56, 0.34, 1.0), 14, 2, 0, 12, 8))
	box.add_child(tbl_bg)

	var cmp: GridContainer = GridContainer.new()
	cmp.columns = 3
	cmp.add_theme_constant_override("h_separation", 10)
	cmp.add_theme_constant_override("v_separation", 6)
	tbl_bg.add_child(cmp)

	cmp.add_child(_cell("METRIC", ComicUI.BROWN_SUB, HORIZONTAL_ALIGNMENT_LEFT, 13))
	cmp.add_child(_cell("RED TEAM", UITheme.ACCENT_RED_DARK, HORIZONTAL_ALIGNMENT_CENTER, 14))
	cmp.add_child(_cell("BLUE TEAM", UITheme.ACCENT_BLUE_DARK, HORIZONTAL_ALIGNMENT_CENTER, 14))

	cmp.add_child(_cell("Survivors", ComicUI.BROWN_TEXT, HORIZONTAL_ALIGNMENT_LEFT, 15))
	cmp.add_child(_cell("%d / %d" % [int(r.get("red_alive", 0)), int(r.get("red_total", 0))], UITheme.ACCENT_RED, HORIZONTAL_ALIGNMENT_CENTER, 15))
	cmp.add_child(_cell("%d / %d" % [int(r.get("blue_alive", 0)), int(r.get("blue_total", 0))], UITheme.ACCENT_BLUE, HORIZONTAL_ALIGNMENT_CENTER, 15))

	cmp.add_child(_cell("Kills", ComicUI.BROWN_TEXT, HORIZONTAL_ALIGNMENT_LEFT, 15))
	cmp.add_child(_cell(str(int(r.get("red_kills", 0))), UITheme.ACCENT_RED, HORIZONTAL_ALIGNMENT_CENTER, 15))
	cmp.add_child(_cell(str(int(r.get("blue_kills", 0))), UITheme.ACCENT_BLUE, HORIZONTAL_ALIGNMENT_CENTER, 15))

	cmp.add_child(_cell("Damage Dealt", ComicUI.BROWN_TEXT, HORIZONTAL_ALIGNMENT_LEFT, 15))
	cmp.add_child(_cell(str(int(r.get("red_damage", 0))), UITheme.ACCENT_RED, HORIZONTAL_ALIGNMENT_CENTER, 15))
	cmp.add_child(_cell(str(int(r.get("blue_damage", 0))), UITheme.ACCENT_BLUE, HORIZONTAL_ALIGNMENT_CENTER, 15))

	# MVP banner with actual chibi MVP portrait
	var mvp_panel: PanelContainer = PanelContainer.new()
	mvp_panel.add_theme_stylebox_override("panel", ComicUI.make_style(Color(0.92, 0.95, 1.0, 1.0), ComicUI.GOLD_BORDER, 14, 2, 0, 12, 6))
	var mvp_row: HBoxContainer = HBoxContainer.new()
	mvp_row.add_theme_constant_override("separation", 10)
	mvp_panel.add_child(mvp_row)
	var mvp_tag: Label = ComicUI.outlined_label("MVP", 18, Color(1.0, 0.80, 0.14), 4)
	mvp_row.add_child(mvp_tag)
	var mvp_team: int = int(r.get("mvp_team", 0))
	var mvp_name: String = String(r.get("mvp_unit", "Infantry"))
	var mvp_uid: StringName = StringName(mvp_name.to_lower().replace(" ", "_"))
	var mvp_ico: TextureRect = TextureRect.new()
	mvp_ico.texture = UnitRenderer.get_unit_texture(mvp_uid, mvp_team)
	mvp_ico.custom_minimum_size = Vector2(44, 44)
	mvp_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mvp_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mvp_row.add_child(mvp_ico)
	var mvp_lbl: Label = Label.new()
	var reward_txt: String = "No Coins (Sandbox)" if bool(r.get("is_sandbox", false)) else ("Coins +%d" % (0 if bool(r.get("is_replay", false)) else int(r.get("coins_earned", 0))))
	mvp_lbl.text = "%s (%s) — %d Damage  •  %s" % [
		mvp_name,
		GameState.get_team_name(mvp_team as GameState.Team),
		int(r.get("mvp_damage", 0)),
		reward_txt,
	]
	mvp_lbl.add_theme_font_size_override("font_size", 14)
	mvp_lbl.add_theme_color_override("font_color", ComicUI.BROWN_TEXT)
	mvp_row.add_child(mvp_lbl)
	box.add_child(mvp_panel)

	var class_stats: Dictionary = r.get("class_stats", {}) as Dictionary
	if not class_stats.is_empty():
		var c_hdr: Label = Label.new()
		c_hdr.text = "Unit Class Breakdown"
		c_hdr.add_theme_font_size_override("font_size", 13)
		c_hdr.add_theme_color_override("font_color", ComicUI.BROWN_SUB)
		box.add_child(c_hdr)
		for cname in class_stats.keys():
			var b: Dictionary = class_stats[cname] as Dictionary
			var line: Label = Label.new()
			line.text = "• %s (×%d): %d DMG, %d Kills" % [String(cname), int(b["count"]), int(round(float(b["damage"]))), int(b["kills"])]
			line.add_theme_font_size_override("font_size", 13)
			line.add_theme_color_override("font_color", ComicUI.BROWN_TEXT)
			box.add_child(line)

	return card


func _build_lifetime_card() -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(360, 0)
	card.add_theme_stylebox_override("panel", ComicUI.make_style(ComicUI.PARCHMENT, ComicUI.GOLD_BORDER, 22, 4, 8, 14, 12))

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)

	var hdr_rib: PanelContainer = ComicUI.make_ribbon_banner("Lifetime Record", Color(0.14, 0.44, 0.86), 240.0, 18)
	hdr_rib.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(hdr_rib)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)

	grid.add_child(_stat_tile("Battles", str(SaveManager.get_stat("battles_played")), ComicUI.BROWN_TEXT))
	grid.add_child(_stat_tile("Defeated", str(SaveManager.get_stat("total_units_defeated")), ComicUI.BROWN_TEXT))
	grid.add_child(_stat_tile("Red Wins", str(SaveManager.get_stat("red_wins")), UITheme.ACCENT_RED))
	grid.add_child(_stat_tile("Blue Wins", str(SaveManager.get_stat("blue_wins")), UITheme.ACCENT_BLUE))
	grid.add_child(_stat_tile("Draws", str(SaveManager.get_stat("draws")), ComicUI.BROWN_SUB))
	grid.add_child(_stat_tile("Deployed", str(SaveManager.get_stat("total_units_deployed")), Color(0.14, 0.58, 0.24)))
	grid.add_child(_stat_tile("Sandbox Wins", "%d / %d" % [SaveManager.get_stat("sandbox_player_wins"), SaveManager.get_stat("sandbox_battles")], Color(0.12, 0.44, 0.88)))
	grid.add_child(_stat_tile("Largest Army", str(SaveManager.get_stat("sandbox_largest_army")), Color(0.76, 0.44, 0.08)))

	var achs: Array = SaveManager.get_achievements()
	var ach_rib: PanelContainer = ComicUI.make_ribbon_banner("Achievements (%d / 5)" % achs.size(), Color(0.46, 0.26, 0.14), 240.0, 15)
	ach_rib.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(ach_rib)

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
		lbl.text = "%s  %s" % ["✔ ★" if done else "○ ☆", item[1]]
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", Color(0.14, 0.52, 0.18) if done else ComicUI.BROWN_SUB)
		box.add_child(lbl)

	return card


func _build_action_row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)

	if not GameState.last_battle_result.is_empty():
		var replay_btn: Button = ComicUI.make_glossy_button("▶  Replay Last Battle", Color(0.14, 0.48, 0.90), Color.WHITE, 16, 20, Vector2(220, 48))
		replay_btn.pressed.connect(func() -> void:
			AudioManager.play_click()
			GameState.battle_seed = int(GameState.last_battle_result.get("seed", 1))
			GameState.is_replay = true
			SceneRouter.go_to(SceneRouter.Screen.BATTLE_ARENA, false)
		)
		row.add_child(replay_btn)

	var edit_btn: Button = ComicUI.make_glossy_button("⚔  Army Editor", Color(0.18, 0.66, 0.20), Color.WHITE, 16, 20, Vector2(190, 48))
	edit_btn.pressed.connect(func() -> void:
		AudioManager.play_confirm()
		SceneRouter.go_to(SceneRouter.Screen.ARMY_EDITOR, false)
	)
	row.add_child(edit_btn)

	var menu_btn: Button = ComicUI.make_glossy_button("⌂  Main Menu", Color(0.56, 0.18, 0.78), Color.WHITE, 16, 20, Vector2(190, 48))
	menu_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		SceneRouter.replace_with(SceneRouter.Screen.MAIN_MENU)
	)
	row.add_child(menu_btn)
	return row


func _cell(text: String, col: Color, align: HorizontalAlignment, fsz: int) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.horizontal_alignment = align
	lbl.add_theme_font_size_override("font_size", fsz)
	lbl.add_theme_color_override("font_color", col)
	return lbl


func _stat_tile(title_text: String, value_text: String, accent: Color) -> PanelContainer:
	var tile: PanelContainer = PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.add_theme_stylebox_override("panel", ComicUI.make_style(ComicUI.PARCHMENT_ROW, Color(0.76, 0.62, 0.40, 1.0), 12, 2, 0, 8, 6))
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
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
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", ComicUI.BROWN_SUB)
	box.add_child(lbl)
	return tile
