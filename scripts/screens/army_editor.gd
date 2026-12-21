extends Control
## Gold-framed parchment Army Drawing & Editor Screen matching the comic arena mockup.
## Features warm sandy walled canvas, Undo/Redo, Eraser, Clear Team, Brush Size slider,
## chibi warrior portrait cards with labels & costs, Save/Load slots, and BAD1: share codes.

var _canvas: BattlefieldCanvas
var _red_count_lbl: Label
var _blue_count_lbl: Label
var _red_btn: Button
var _blue_btn: Button
var _brush_btn: Button
var _eraser_btn: Button
var _undo_btn: Button
var _redo_btn: Button
var _brush_size_lbl: Label
var _brush_slider: HSlider
var _toast_lbl: Label
var _toast_panel: PanelContainer
var _toast_timer: float = 0.0
var _unit_buttons: Dictionary = {}
var _save_modal: Control
var _save_name_edit: LineEdit
var _code_edit: LineEdit
var _slots_box: VBoxContainer
var _sandbox_diff_btns: Dictionary = {}
var _sandbox_status_lbl: Label
var _start_btn: Button
var _ai_last_matched_player_count: int = -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ComicUI.add_valley_backdrop(self, 0.06)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	add_child(margin)

	var root_col: VBoxContainer = VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 6)
	margin.add_child(root_col)

	root_col.add_child(_build_top_toolbar())
	if GameState.current_mode == GameState.GameMode.SANDBOX:
		root_col.add_child(_build_sandbox_setup_bar())
	root_col.add_child(_build_middle_area())
	root_col.add_child(_build_bottom_palette())
	_build_toast_banner()
	_build_save_modal()

	_canvas.load_initial_units(_resolve_initial_units())
	if GameState.current_mode == GameState.GameMode.CAMPAIGN:
		GameState.active_team = GameState.Team.RED
	elif GameState.current_mode == GameState.GameMode.SANDBOX:
		# Always auto-prepare AI opponent before starting; NEVER auto-start battle!
		if _canvas.count_team(GameState.Team.BLUE) == 0:
			_regenerate_sandbox_ai(false)
		else:
			_ai_last_matched_player_count = _canvas.count_team(GameState.Team.RED)
	if not SaveManager.is_unit_unlocked(GameState.selected_unit_id):
		GameState.selected_unit_id = &"infantry"
	AudioManager.stop_ambience()
	AudioManager.play_music(&"campaign" if GameState.current_mode == GameState.GameMode.CAMPAIGN else &"main_menu")
	_refresh_ui()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			var tw: Tween = create_tween()
			tw.tween_property(_toast_panel, "modulate:a", 0.0, 0.2)


func on_back_requested() -> bool:
	if _save_modal != null and _save_modal.visible:
		AudioManager.play_back()
		_save_modal.visible = false
		return true
	return false


func _resolve_initial_units() -> Array[Dictionary]:
	if not GameState.draft_units.is_empty():
		return GameState.draft_units
	if GameState.current_mode == GameState.GameMode.CAMPAIGN:
		return CampaignPresets.get_campaign_enemy_units(GameState.campaign_level_index)
	return []


func _build_top_toolbar() -> PanelContainer:
	var bar: PanelContainer = PanelContainer.new()
	bar.add_theme_stylebox_override("panel", ComicUI.make_style(ComicUI.PARCHMENT, ComicUI.GOLD_BORDER, 16, 3, 5, 10, 6))

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	bar.add_child(row)

	var back_btn: Button = ComicUI.make_back_button(func() -> void: SceneRouter.go_back())
	back_btn.custom_minimum_size = Vector2(96, 40)
	row.add_child(back_btn)

	var mode_text: String = CampaignPresets.get_campaign_stage_name(GameState.campaign_level_index) if GameState.current_mode == GameState.GameMode.CAMPAIGN else GameState.get_mode_display_name()
	var mode_rib: PanelContainer = ComicUI.make_ribbon_banner(mode_text, Color(0.76, 0.42, 0.10), 178.0, 17)
	row.add_child(mode_rib)

	var sp_l: Control = Control.new()
	sp_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp_l)

	# Red / Blue count pills
	var red_pill: PanelContainer = PanelContainer.new()
	red_pill.add_theme_stylebox_override("panel", ComicUI.make_style(Color(0.84, 0.18, 0.14), ComicUI.INK, 14, 2, 2, 12, 4))
	_red_count_lbl = Label.new()
	_red_count_lbl.add_theme_font_size_override("font_size", 14)
	_red_count_lbl.add_theme_color_override("font_color", Color.WHITE)
	red_pill.add_child(_red_count_lbl)
	row.add_child(red_pill)

	var blue_pill: PanelContainer = PanelContainer.new()
	blue_pill.add_theme_stylebox_override("panel", ComicUI.make_style(Color(0.14, 0.44, 0.88), ComicUI.INK, 14, 2, 2, 12, 4))
	_blue_count_lbl = Label.new()
	_blue_count_lbl.add_theme_font_size_override("font_size", 14)
	_blue_count_lbl.add_theme_color_override("font_color", Color.WHITE)
	blue_pill.add_child(_blue_count_lbl)
	row.add_child(blue_pill)

	var sp_r: Control = Control.new()
	sp_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp_r)

	_undo_btn = ComicUI.make_glossy_button("↩ Undo", ComicUI.PARCHMENT_DARK, ComicUI.BROWN_TEXT, 13, 12, Vector2(82, 40))
	_undo_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		_canvas.undo()
	)
	row.add_child(_undo_btn)

	_redo_btn = ComicUI.make_glossy_button("↪ Redo", ComicUI.PARCHMENT_DARK, ComicUI.BROWN_TEXT, 13, 12, Vector2(82, 40))
	_redo_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		_canvas.redo()
	)
	row.add_child(_redo_btn)

	var clear_btn: Button = ComicUI.make_glossy_button("Clear Team", ComicUI.PARCHMENT_DARK, ComicUI.BROWN_TEXT, 13, 12, Vector2(102, 40))
	clear_btn.pressed.connect(func() -> void:
		AudioManager.play_back()
		_canvas.clear_team(GameState.active_team)
	)
	row.add_child(clear_btn)

	var save_btn: Button = ComicUI.make_glossy_button("Save / Load", ComicUI.PARCHMENT_DARK, ComicUI.BROWN_TEXT, 13, 12, Vector2(108, 40))
	save_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		_open_save_modal()
	)
	row.add_child(save_btn)

	_start_btn = ComicUI.make_glossy_button("START BATTLE ▶" if GameState.current_mode == GameState.GameMode.SANDBOX else "START ▶", Color(0.16, 0.68, 0.20), Color.WHITE, 16, 14, Vector2(158 if GameState.current_mode == GameState.GameMode.SANDBOX else 128, 42))
	_start_btn.pressed.connect(_on_start_battle_pressed)
	row.add_child(_start_btn)
	return bar


func _build_sandbox_setup_bar() -> PanelContainer:
	var bar: PanelContainer = PanelContainer.new()
	bar.add_theme_stylebox_override("panel", ComicUI.make_style(Color(0.12, 0.18, 0.29, 0.96), ComicUI.GOLD_BORDER, 14, 3, 4, 12, 5))

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	bar.add_child(row)

	var d_hdr: Label = ComicUI.outlined_label("AI DIFFICULTY:", 12, Color(1.0, 0.88, 0.38), 3)
	row.add_child(d_hdr)

	_sandbox_diff_btns.clear()
	for diff_idx in 4:
		var prof: Dictionary = SandboxAI.get_profile(diff_idx)
		var btn_txt: String = "%s %s" % [String(prof["name"]), SandboxAI.format_speed(float(prof["speed"]))]
		var btn: Button = ComicUI.make_glossy_button(btn_txt, Color(0.22, 0.28, 0.40), Color.WHITE, 12, 10, Vector2(114, 32))
		btn.pressed.connect(func() -> void:
			AudioManager.play_confirm()
			GameState.sandbox_difficulty = diff_idx
			_regenerate_sandbox_ai(true)
			_refresh_ui()
		)
		_sandbox_diff_btns[diff_idx] = btn
		row.add_child(btn)

	_sandbox_status_lbl = Label.new()
	_sandbox_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sandbox_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sandbox_status_lbl.add_theme_font_size_override("font_size", 12)
	_sandbox_status_lbl.add_theme_color_override("font_color", Color(0.88, 0.95, 1.0, 1.0))
	row.add_child(_sandbox_status_lbl)

	var regen_btn: Button = ComicUI.make_glossy_button("↻ Regenerate AI", Color(0.16, 0.48, 0.90), Color.WHITE, 12, 10, Vector2(126, 32))
	regen_btn.pressed.connect(func() -> void:
		AudioManager.play_confirm()
		_regenerate_sandbox_ai(true)
		_refresh_ui()
	)
	row.add_child(regen_btn)

	var reset_btn: Button = ComicUI.make_glossy_button("Reset Army", Color(0.76, 0.22, 0.18), Color.WHITE, 12, 10, Vector2(96, 32))
	reset_btn.pressed.connect(func() -> void:
		AudioManager.play_back()
		_canvas.clear_team(GameState.Team.RED)
		_show_toast("Player Army cleared. Computer AI stands ready!")
		_refresh_ui()
	)
	row.add_child(reset_btn)
	return bar


func _regenerate_sandbox_ai(show_msg: bool) -> void:
	GameState.sandbox_ai_seed = int(Time.get_ticks_usec()) & 0x7FFFFFFF
	var player_units: Array[Dictionary] = []
	for u in _canvas.get_units():
		if int(u.get("team", 0)) == int(GameState.Team.RED):
			player_units.append(u)
	var ai_units: Array[Dictionary] = SandboxAI.generate_opponent_army(
		player_units.size(),
		GameState.sandbox_difficulty,
		GameState.sandbox_ai_seed
	)
	var combined: Array[Dictionary] = []
	combined.append_array(player_units)
	combined.append_array(ai_units)
	_ai_last_matched_player_count = player_units.size()
	_canvas.apply_preset_units(combined, false)
	if show_msg:
		var prof: Dictionary = SandboxAI.get_profile(GameState.sandbox_difficulty)
		_show_toast("AI Ready: %s (%d units • %s • %s)" % [String(prof["name"]), ai_units.size(), String(prof["formation"]), SandboxAI.format_speed(float(prof["speed"]))])


func _build_middle_area() -> HBoxContainer:
	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 10)

	# Left parchment tool panel
	var tool_panel: PanelContainer = PanelContainer.new()
	tool_panel.custom_minimum_size = Vector2(142, 0)
	tool_panel.add_theme_stylebox_override("panel", ComicUI.make_style(ComicUI.PARCHMENT, ComicUI.GOLD_BORDER, 18, 3, 5, 10, 10))
	hbox.add_child(tool_panel)

	var tcol: VBoxContainer = VBoxContainer.new()
	tcol.add_theme_constant_override("separation", 8)
	tool_panel.add_child(tcol)

	var team_hdr: Label = Label.new()
	team_hdr.text = "TEAM"
	team_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	team_hdr.add_theme_font_size_override("font_size", 12)
	team_hdr.add_theme_color_override("font_color", ComicUI.BROWN_SUB)
	tcol.add_child(team_hdr)

	_red_btn = ComicUI.make_glossy_button("PLAYER ARMY" if GameState.current_mode == GameState.GameMode.SANDBOX else "RED (Left)", Color(0.84, 0.18, 0.14), Color.WHITE, 12 if GameState.current_mode == GameState.GameMode.SANDBOX else 13, 12, Vector2(0, 42))
	_red_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		GameState.active_team = GameState.Team.RED
		_canvas.set_tool_mode(BattlefieldCanvas.ToolMode.BRUSH)
		_refresh_ui()
	)
	tcol.add_child(_red_btn)

	_blue_btn = ComicUI.make_glossy_button("COMPUTER (AI)" if GameState.current_mode == GameState.GameMode.SANDBOX else "BLUE (Right)", Color(0.14, 0.44, 0.88), Color.WHITE, 12 if GameState.current_mode == GameState.GameMode.SANDBOX else 13, 12, Vector2(0, 42))
	_blue_btn.disabled = GameState.current_mode == GameState.GameMode.CAMPAIGN
	_blue_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		GameState.active_team = GameState.Team.BLUE
		_canvas.set_tool_mode(BattlefieldCanvas.ToolMode.BRUSH)
		_refresh_ui()
	)
	tcol.add_child(_blue_btn)

	var sep1: ColorRect = ColorRect.new()
	sep1.color = Color(0.76, 0.66, 0.48, 0.6)
	sep1.custom_minimum_size = Vector2(0, 2)
	tcol.add_child(sep1)

	var tool_hdr: Label = Label.new()
	tool_hdr.text = "TOOL"
	tool_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tool_hdr.add_theme_font_size_override("font_size", 12)
	tool_hdr.add_theme_color_override("font_color", ComicUI.BROWN_SUB)
	tcol.add_child(tool_hdr)

	_brush_btn = ComicUI.make_glossy_button("Brush", Color(0.82, 0.44, 0.08), Color.WHITE, 13, 12, Vector2(0, 40))
	_brush_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		_canvas.set_tool_mode(BattlefieldCanvas.ToolMode.BRUSH)
		_refresh_ui()
	)
	tcol.add_child(_brush_btn)

	_eraser_btn = ComicUI.make_glossy_button("Eraser", ComicUI.PARCHMENT_DARK, ComicUI.BROWN_TEXT, 13, 12, Vector2(0, 40))
	_eraser_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		_canvas.set_tool_mode(BattlefieldCanvas.ToolMode.ERASER)
		_refresh_ui()
	)
	tcol.add_child(_eraser_btn)

	_brush_size_lbl = Label.new()
	_brush_size_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_brush_size_lbl.add_theme_font_size_override("font_size", 12)
	_brush_size_lbl.add_theme_color_override("font_color", ComicUI.BROWN_TEXT)
	tcol.add_child(_brush_size_lbl)

	_brush_slider = HSlider.new()
	_brush_slider.min_value = GameState.rules.min_brush_size
	_brush_slider.max_value = GameState.rules.max_brush_size
	_brush_slider.step = 2.0
	_brush_slider.value = GameState.rules.default_brush_size
	_brush_slider.value_changed.connect(func(v: float) -> void:
		_canvas.set_brush_size(v)
		_brush_size_lbl.text = "Size: %d px" % int(v)
	)
	tcol.add_child(_brush_slider)

	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tcol.add_child(spacer)

	var demo_btn: Button = ComicUI.make_glossy_button("Demo Setup", ComicUI.PARCHMENT_DARK, ComicUI.BROWN_TEXT, 13, 12, Vector2(0, 38))
	demo_btn.pressed.connect(func() -> void:
		AudioManager.play_confirm()
		if GameState.current_mode == GameState.GameMode.CAMPAIGN:
			var red_only: Array[Dictionary] = []
			for u in CampaignPresets.get_demo_clash():
				if int(u.get("team", 0)) == int(GameState.Team.RED):
					red_only.append(u)
			_canvas.apply_preset_units(red_only, true)
		else:
			_canvas.apply_preset_units(CampaignPresets.get_balanced_skirmish(), false)
		_show_toast("Loaded starter formation!")
	)
	tcol.add_child(demo_btn)

	# Gold-framed sandy battlefield canvas
	var canvas_frame: PanelContainer = PanelContainer.new()
	canvas_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas_frame.add_theme_stylebox_override("panel", ComicUI.make_style(Color(0.55, 0.48, 0.38, 1.0), ComicUI.GOLD_BORDER, 18, 4, 8, 4, 4))
	hbox.add_child(canvas_frame)

	_canvas = BattlefieldCanvas.new()
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.state_changed.connect(_refresh_ui)
	_canvas.feedback_message.connect(_show_toast)
	canvas_frame.add_child(_canvas)
	return hbox


func _build_bottom_palette() -> PanelContainer:
	var bar: PanelContainer = PanelContainer.new()
	bar.add_theme_stylebox_override("panel", ComicUI.make_style(ComicUI.PARCHMENT, ComicUI.GOLD_BORDER, 16, 3, 5, 10, 6))

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(row)

	_unit_buttons.clear()
	for def in UnitCatalog.get_all():
		var portrait: UnitPortrait = UnitPortrait.new()
		portrait.custom_minimum_size = Vector2(102, 74)
		portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		portrait.setup(def, int(GameState.active_team), true, true)
		portrait.clicked.connect(func() -> void:
			if not SaveManager.is_unit_unlocked(def.id):
				AudioManager.play_error()
				_show_toast("Unlock %s in Unit Collection!" % def.display_name)
				return
			AudioManager.play_unit_select()
			GameState.selected_unit_id = def.id
			_canvas.set_tool_mode(BattlefieldCanvas.ToolMode.BRUSH)
			_refresh_ui()
		)
		row.add_child(portrait)
		_unit_buttons[def.id] = portrait

	var col_btn: Button = ComicUI.make_glossy_button("Units", ComicUI.NAVY_DARK, Color.WHITE, 14, 14, Vector2(88, 74))
	col_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		SceneRouter.go_to(SceneRouter.Screen.UNIT_COLLECTION)
	)
	row.add_child(col_btn)
	return bar


func _build_toast_banner() -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.modulate.a = 0.0
	_toast_panel.add_theme_stylebox_override("panel", ComicUI.make_style(ComicUI.NAVY_DARK, ComicUI.GOLD_BORDER, 16, 2, 6, 16, 8))
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.offset_left = -210.0
	_toast_panel.offset_right = 210.0
	_toast_panel.offset_top = 64.0
	_toast_panel.offset_bottom = 104.0
	_toast_panel.custom_minimum_size = Vector2(420, 0)
	_toast_lbl = Label.new()
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 14)
	_toast_lbl.add_theme_color_override("font_color", Color.WHITE)
	_toast_panel.add_child(_toast_lbl)
	add_child(_toast_panel)


func _build_save_modal() -> void:
	_save_modal = ColorRect.new()
	_save_modal.color = Color(0.08, 0.12, 0.20, 0.52)
	_save_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_save_modal.visible = false
	add_child(_save_modal)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_save_modal.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(620, 420)
	card.add_theme_stylebox_override("panel", ComicUI.make_style(ComicUI.PARCHMENT, ComicUI.GOLD_BORDER, 22, 4, 14, 18, 14))
	center.add_child(card)

	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)

	var hdr: HBoxContainer = HBoxContainer.new()
	col.add_child(hdr)
	var title: Label = ComicUI.outlined_label("Save, Load & Share Formations", 22, Color(1.0, 0.88, 0.24), 4)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hdr.add_child(title)
	var close_btn: Button = ComicUI.make_glossy_button("Close", ComicUI.PARCHMENT_DARK, ComicUI.BROWN_TEXT, 14, 12, Vector2(88, 38))
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_back()
		_save_modal.visible = false
	)
	hdr.add_child(close_btn)

	var save_row: HBoxContainer = HBoxContainer.new()
	save_row.add_theme_constant_override("separation", 8)
	col.add_child(save_row)
	_save_name_edit = LineEdit.new()
	_save_name_edit.placeholder_text = "Formation name (e.g. Shield Wall)"
	_save_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_row.add_child(_save_name_edit)
	var do_save_btn: Button = ComicUI.make_glossy_button("Save Slot", Color(0.14, 0.48, 0.90), Color.WHITE, 14, 12, Vector2(118, 40))
	do_save_btn.pressed.connect(func() -> void:
		var slot: String = _save_name_edit.text.strip_edges()
		if slot.is_empty():
			_show_toast("Enter a formation name first.")
			return
		var code: String = FormationCodec.encode_units(_canvas.get_units())
		SaveManager.save_formation(slot, code)
		_code_edit.text = code
		_save_name_edit.text = ""
		AudioManager.play_confirm()
		_refresh_saved_slots()
		_show_toast("Saved formation '%s'!" % slot)
	)
	save_row.add_child(do_save_btn)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_slots_box = VBoxContainer.new()
	_slots_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slots_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_slots_box)

	var code_lbl: Label = Label.new()
	code_lbl.text = "Shareable Formation Code (BAD1:...)"
	code_lbl.add_theme_font_size_override("font_size", 13)
	code_lbl.add_theme_color_override("font_color", ComicUI.BROWN_SUB)
	col.add_child(code_lbl)

	var code_row: HBoxContainer = HBoxContainer.new()
	code_row.add_theme_constant_override("separation", 8)
	col.add_child(code_row)
	_code_edit = LineEdit.new()
	_code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_code_edit.placeholder_text = "Paste BAD1:... code here"
	code_row.add_child(_code_edit)
	var copy_btn: Button = ComicUI.make_glossy_button("Copy", ComicUI.PARCHMENT_DARK, ComicUI.BROWN_TEXT, 13, 10, Vector2(78, 38))
	copy_btn.pressed.connect(func() -> void:
		var code: String = FormationCodec.encode_units(_canvas.get_units())
		_code_edit.text = code
		DisplayServer.clipboard_set(code)
		AudioManager.play_click()
		_show_toast("Formation code copied!")
	)
	code_row.add_child(copy_btn)
	var import_btn: Button = ComicUI.make_glossy_button("Import", Color(0.16, 0.68, 0.20), Color.WHITE, 13, 10, Vector2(92, 38))
	import_btn.pressed.connect(func() -> void:
		var decoded: Array[Dictionary] = FormationCodec.decode_units(_code_edit.text)
		if decoded.is_empty():
			_show_toast("Invalid or empty formation code.")
			return
		_canvas.apply_preset_units(decoded, GameState.current_mode == GameState.GameMode.CAMPAIGN)
		_save_modal.visible = false
		AudioManager.play_confirm()
		_show_toast("Imported %d units!" % decoded.size())
	)
	code_row.add_child(import_btn)

	var clear_all_btn: Button = ComicUI.make_glossy_button("Clear Both Teams", Color(0.84, 0.16, 0.14), Color.WHITE, 13, 12, Vector2(0, 38))
	clear_all_btn.pressed.connect(func() -> void:
		_canvas.clear_all()
		_save_modal.visible = false
		AudioManager.play_back()
	)
	col.add_child(clear_all_btn)


func _open_save_modal() -> void:
	_code_edit.text = FormationCodec.encode_units(_canvas.get_units())
	_refresh_saved_slots()
	_save_modal.visible = true
	AudioManager.play_popup_open()


func _refresh_saved_slots() -> void:
	for child in _slots_box.get_children():
		child.queue_free()
	var formations: Dictionary = SaveManager.get_formations()
	if formations.is_empty():
		var empty: Label = Label.new()
		empty.text = "No saved formations yet."
		empty.add_theme_font_size_override("font_size", 14)
		empty.add_theme_color_override("font_color", ComicUI.BROWN_SUB)
		_slots_box.add_child(empty)
		return
	for slot_name in formations.keys():
		var entry: Dictionary = formations[slot_name] as Dictionary
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var lbl: Label = Label.new()
		lbl.text = String(slot_name)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.add_theme_color_override("font_color", ComicUI.BROWN_TEXT)
		row.add_child(lbl)
		var load_btn: Button = ComicUI.make_glossy_button("Load", Color(0.14, 0.48, 0.90), Color.WHITE, 13, 10, Vector2(74, 34))
		load_btn.pressed.connect(func() -> void:
			var decoded: Array[Dictionary] = FormationCodec.decode_units(String(entry.get("code", "")))
			if not decoded.is_empty():
				_canvas.apply_preset_units(decoded, GameState.current_mode == GameState.GameMode.CAMPAIGN)
				_save_modal.visible = false
				AudioManager.play_confirm()
				_show_toast("Loaded '%s'!" % String(slot_name))
		)
		row.add_child(load_btn)
		var del_btn: Button = ComicUI.make_glossy_button("Delete", ComicUI.PARCHMENT_DARK, ComicUI.BROWN_TEXT, 13, 10, Vector2(74, 34))
		del_btn.pressed.connect(func() -> void:
			SaveManager.delete_formation(String(slot_name))
			_refresh_saved_slots()
			AudioManager.play_back()
		)
		row.add_child(del_btn)
		_slots_box.add_child(row)


func _on_start_battle_pressed() -> void:
	if GameState.current_mode == GameState.GameMode.SANDBOX:
		if _canvas.count_team(GameState.Team.RED) == 0:
			AudioManager.play_error()
			_show_toast("Draw at least 1 unit for your PLAYER ARMY first!")
			return
		if _canvas.count_team(GameState.Team.BLUE) == 0:
			_regenerate_sandbox_ai(false)
	elif _canvas.count_team(GameState.Team.RED) == 0 or _canvas.count_team(GameState.Team.BLUE) == 0:
		AudioManager.play_error()
		_show_toast("Place at least 1 unit on BOTH Red and Blue teams!")
		return
	GameState.battle_seed = int(Time.get_unix_time_from_system()) & 0x7FFFFFFF
	GameState.is_replay = false
	GameState.draft_units = _canvas.get_units()
	AudioManager.play_confirm()
	SceneRouter.go_to(SceneRouter.Screen.BATTLE_ARENA)


func _show_toast(msg: String) -> void:
	_toast_lbl.text = msg
	_toast_panel.modulate.a = 1.0
	_toast_timer = 2.4


func _refresh_ui() -> void:
	var red_n: int = _canvas.count_team(GameState.Team.RED)
	var blue_n: int = _canvas.count_team(GameState.Team.BLUE)
	if ArmyUnitSpawner.is_unlimited_mode(GameState.current_mode):
		_red_count_lbl.text = "PLAYER: %d (∞)" % red_n
		_blue_count_lbl.text = "AI: %d (∞)" % blue_n
		var prof: Dictionary = SandboxAI.get_profile(GameState.sandbox_difficulty)
		if _sandbox_status_lbl != null:
			var drift: String = " • Tap Regenerate to match" if (red_n > 0 and absi(red_n - _ai_last_matched_player_count) >= 6) else ""
			_sandbox_status_lbl.text = "AI Ready • %s • %s%s" % [String(prof["formation"]), SandboxAI.format_speed(float(prof["speed"])), drift]
		for diff_idx in _sandbox_diff_btns.keys():
			var d_btn: Button = _sandbox_diff_btns[diff_idx] as Button
			var active_d: bool = (int(diff_idx) == GameState.sandbox_difficulty)
			var d_col: Color = SandboxAI.get_accent_color(int(diff_idx)) if active_d else Color(0.20, 0.26, 0.36, 0.95)
			d_btn.add_theme_stylebox_override("normal", ComicUI.make_style(d_col, ComicUI.GOLD_BORDER if active_d else ComicUI.INK, 10, 3 if active_d else 2, 2, 8, 4))
	else:
		var max_team: int = ArmyUnitSpawner.get_max_units_per_team(GameState.current_mode, GameState.rules)
		_red_count_lbl.text = "RED: %d/%d" % [red_n, max_team]
		_blue_count_lbl.text = "BLUE: %d/%d" % [blue_n, max_team]
	_undo_btn.disabled = not _canvas.can_undo()
	_redo_btn.disabled = not _canvas.can_redo()
	_brush_size_lbl.text = "Size: %d px" % int(_canvas.brush_size)

	var is_red: bool = GameState.active_team == GameState.Team.RED
	var r_bg: Color = Color(0.84, 0.18, 0.14) if is_red else ComicUI.PARCHMENT_DARK
	var b_bg: Color = Color(0.14, 0.44, 0.88) if not is_red else ComicUI.PARCHMENT_DARK
	_red_btn.add_theme_stylebox_override("normal", ComicUI.make_style(r_bg, ComicUI.GOLD_BORDER if is_red else ComicUI.INK, 12, 3 if is_red else 2, 2, 10, 6))
	_red_btn.add_theme_color_override("font_color", Color.WHITE if is_red else ComicUI.BROWN_TEXT)
	_blue_btn.add_theme_stylebox_override("normal", ComicUI.make_style(b_bg, ComicUI.GOLD_BORDER if not is_red else ComicUI.INK, 12, 3 if not is_red else 2, 2, 10, 6))
	_blue_btn.add_theme_color_override("font_color", Color.WHITE if not is_red else ComicUI.BROWN_TEXT)

	var is_brush: bool = _canvas.tool_mode == BattlefieldCanvas.ToolMode.BRUSH
	var br_bg: Color = Color(0.84, 0.46, 0.08) if is_brush else ComicUI.PARCHMENT_DARK
	var er_bg: Color = Color(0.46, 0.34, 0.24) if not is_brush else ComicUI.PARCHMENT_DARK
	_brush_btn.add_theme_stylebox_override("normal", ComicUI.make_style(br_bg, ComicUI.GOLD_BORDER if is_brush else ComicUI.INK, 12, 3 if is_brush else 2, 2, 10, 6))
	_brush_btn.add_theme_color_override("font_color", Color.WHITE if is_brush else ComicUI.BROWN_TEXT)
	_eraser_btn.add_theme_stylebox_override("normal", ComicUI.make_style(er_bg, ComicUI.GOLD_BORDER if not is_brush else ComicUI.INK, 12, 3 if not is_brush else 2, 2, 10, 6))
	_eraser_btn.add_theme_color_override("font_color", Color.WHITE if not is_brush else ComicUI.BROWN_TEXT)

	var active_team_int: int = int(GameState.active_team)
	for uid in _unit_buttons.keys():
		var portrait: UnitPortrait = _unit_buttons[uid] as UnitPortrait
		var unlocked: bool = SaveManager.is_unit_unlocked(uid)
		var selected: bool = (uid == GameState.selected_unit_id) and is_brush
		portrait.set_visual_state(active_team_int, selected, not unlocked)
