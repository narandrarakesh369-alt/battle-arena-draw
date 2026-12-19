extends Control
## Complete Army Drawing & Editor Screen (Phases 3 & 4).
## Connects freehand touch drawing, undo/redo, eraser, clear team, brush size,
## unit selection, formation preview, save/load slots, and shareable text codes.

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


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(BattlefieldBackdrop.new())

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var root_col: VBoxContainer = VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 8)
	margin.add_child(root_col)

	root_col.add_child(_build_top_toolbar())
	root_col.add_child(_build_middle_area())
	root_col.add_child(_build_bottom_palette())
	_build_toast_banner()
	_build_save_modal()

	# Load existing draft or appropriate mode starter units
	var initial: Array[Dictionary] = _resolve_initial_units()
	_canvas.load_initial_units(initial)
	if GameState.current_mode == GameState.GameMode.CAMPAIGN:
		GameState.active_team = GameState.Team.RED
	if not SaveManager.is_unit_unlocked(GameState.selected_unit_id):
		GameState.selected_unit_id = &"infantry"
	_refresh_ui()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			var tw: Tween = create_tween()
			tw.tween_property(_toast_panel, "modulate:a", 0.0, 0.2)


func _resolve_initial_units() -> Array[Dictionary]:
	if not GameState.draft_units.is_empty():
		return GameState.draft_units
	if GameState.current_mode == GameState.GameMode.CAMPAIGN:
		return CampaignPresets.get_campaign_enemy_units(GameState.campaign_level_index)
	return []


func _build_top_toolbar() -> PanelContainer:
	var bar: PanelContainer = PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL, UITheme.BORDER_LIGHT, 14, 2, 4))

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	bar.add_child(row)

	var back_btn: Button = Button.new()
	back_btn.text = "← Back"
	UITheme.style_secondary_button(back_btn, 14, 10, Vector2(92, 40))
	UITheme.attach_tap_feedback(back_btn)
	back_btn.pressed.connect(func() -> void: SceneRouter.go_back())
	row.add_child(back_btn)

	var mode_lbl: Label = Label.new()
	if GameState.current_mode == GameState.GameMode.CAMPAIGN:
		mode_lbl.text = CampaignPresets.get_campaign_stage_name(GameState.campaign_level_index)
	else:
		mode_lbl.text = GameState.get_mode_display_name()
	mode_lbl.add_theme_font_size_override("font_size", 18)
	mode_lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	row.add_child(mode_lbl)

	var spacer_l: Control = Control.new()
	spacer_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer_l)

	# Live unit count pills
	var red_pill: PanelContainer = PanelContainer.new()
	red_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.99, 0.90, 0.90, 1.0), UITheme.ACCENT_RED, 12, 2, 0))
	_red_count_lbl = Label.new()
	_red_count_lbl.add_theme_font_size_override("font_size", 14)
	_red_count_lbl.add_theme_color_override("font_color", UITheme.ACCENT_RED_DARK)
	red_pill.add_child(_red_count_lbl)
	row.add_child(red_pill)

	var blue_pill: PanelContainer = PanelContainer.new()
	blue_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.89, 0.94, 1.0, 1.0), UITheme.ACCENT_BLUE, 12, 2, 0))
	_blue_count_lbl = Label.new()
	_blue_count_lbl.add_theme_font_size_override("font_size", 14)
	_blue_count_lbl.add_theme_color_override("font_color", UITheme.ACCENT_BLUE_DARK)
	blue_pill.add_child(_blue_count_lbl)
	row.add_child(blue_pill)

	var spacer_r: Control = Control.new()
	spacer_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer_r)

	_undo_btn = Button.new()
	_undo_btn.text = "Undo"
	UITheme.style_secondary_button(_undo_btn, 14, 10, Vector2(78, 40))
	UITheme.attach_tap_feedback(_undo_btn)
	_undo_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		_canvas.undo()
	)
	row.add_child(_undo_btn)

	_redo_btn = Button.new()
	_redo_btn.text = "Redo"
	UITheme.style_secondary_button(_redo_btn, 14, 10, Vector2(78, 40))
	UITheme.attach_tap_feedback(_redo_btn)
	_redo_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		_canvas.redo()
	)
	row.add_child(_redo_btn)

	var clear_btn: Button = Button.new()
	clear_btn.text = "Clear Team"
	UITheme.style_secondary_button(clear_btn, 14, 10, Vector2(106, 40))
	UITheme.attach_tap_feedback(clear_btn)
	clear_btn.pressed.connect(func() -> void:
		AudioManager.play_back()
		_canvas.clear_team(GameState.active_team)
	)
	row.add_child(clear_btn)

	var save_btn: Button = Button.new()
	save_btn.text = "Save / Load"
	UITheme.style_secondary_button(save_btn, 14, 10, Vector2(114, 40))
	UITheme.attach_tap_feedback(save_btn)
	save_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		_open_save_modal()
	)
	row.add_child(save_btn)

	var start_btn: Button = Button.new()
	start_btn.text = "START ▶"
	UITheme.style_button(start_btn, UITheme.ACCENT_GREEN, Color.WHITE, 16, 12, Vector2(126, 42))
	UITheme.attach_tap_feedback(start_btn)
	start_btn.pressed.connect(_on_start_battle_pressed)
	row.add_child(start_btn)

	return bar


func _build_middle_area() -> HBoxContainer:
	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 10)

	# Left compact vertical tool strip (easy thumb access in landscape)
	var tool_panel: PanelContainer = PanelContainer.new()
	tool_panel.custom_minimum_size = Vector2(138, 0)
	tool_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL, UITheme.BORDER_LIGHT, 16, 2, 6))
	hbox.add_child(tool_panel)

	var tcol: VBoxContainer = VBoxContainer.new()
	tcol.add_theme_constant_override("separation", 8)
	tool_panel.add_child(tcol)

	var team_hdr: Label = Label.new()
	team_hdr.text = "TEAM"
	team_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	team_hdr.add_theme_font_size_override("font_size", 11)
	team_hdr.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	tcol.add_child(team_hdr)

	_red_btn = Button.new()
	_red_btn.text = "RED (Left)"
	UITheme.attach_tap_feedback(_red_btn)
	_red_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		GameState.active_team = GameState.Team.RED
		_canvas.set_tool_mode(BattlefieldCanvas.ToolMode.BRUSH)
		_refresh_ui()
	)
	tcol.add_child(_red_btn)

	_blue_btn = Button.new()
	_blue_btn.text = "BLUE (Right)"
	_blue_btn.disabled = GameState.current_mode == GameState.GameMode.CAMPAIGN
	UITheme.attach_tap_feedback(_blue_btn)
	_blue_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		GameState.active_team = GameState.Team.BLUE
		_canvas.set_tool_mode(BattlefieldCanvas.ToolMode.BRUSH)
		_refresh_ui()
	)
	tcol.add_child(_blue_btn)

	var sep1: HSeparator = HSeparator.new()
	tcol.add_child(sep1)

	var tool_hdr: Label = Label.new()
	tool_hdr.text = "TOOL"
	tool_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tool_hdr.add_theme_font_size_override("font_size", 11)
	tool_hdr.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	tcol.add_child(tool_hdr)

	_brush_btn = Button.new()
	_brush_btn.text = "Brush"
	UITheme.attach_tap_feedback(_brush_btn)
	_brush_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		_canvas.set_tool_mode(BattlefieldCanvas.ToolMode.BRUSH)
		_refresh_ui()
	)
	tcol.add_child(_brush_btn)

	_eraser_btn = Button.new()
	_eraser_btn.text = "Eraser"
	UITheme.attach_tap_feedback(_eraser_btn)
	_eraser_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		_canvas.set_tool_mode(BattlefieldCanvas.ToolMode.ERASER)
		_refresh_ui()
	)
	tcol.add_child(_eraser_btn)

	var sep2: HSeparator = HSeparator.new()
	tcol.add_child(sep2)

	_brush_size_lbl = Label.new()
	_brush_size_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_brush_size_lbl.add_theme_font_size_override("font_size", 12)
	_brush_size_lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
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

	var demo_btn: Button = Button.new()
	demo_btn.text = "Demo Setup"
	UITheme.style_secondary_button(demo_btn, 12, 10, Vector2(0, 36))
	UITheme.attach_tap_feedback(demo_btn)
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

	# Main framed battlefield drawing canvas
	var canvas_frame: PanelContainer = PanelContainer.new()
	canvas_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var frame_style: StyleBoxFlat = UITheme.make_panel_style(Color.WHITE, UITheme.BORDER_LIGHT, 18, 2, 8)
	frame_style.content_margin_left = 4
	frame_style.content_margin_right = 4
	frame_style.content_margin_top = 4
	frame_style.content_margin_bottom = 4
	canvas_frame.add_theme_stylebox_override("panel", frame_style)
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
	var bar_style: StyleBoxFlat = UITheme.make_panel_style(UITheme.BG_PANEL, UITheme.BORDER_LIGHT, 14, 2, 5)
	bar_style.content_margin_top = 8
	bar_style.content_margin_bottom = 8
	bar.add_theme_stylebox_override("panel", bar_style)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(row)

	_unit_buttons.clear()
	for def in UnitCatalog.get_all():
		var portrait: UnitPortrait = UnitPortrait.new()
		portrait.custom_minimum_size = Vector2(92, 66)
		portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		portrait.setup(def, int(GameState.active_team), true, true)
		portrait.clicked.connect(func() -> void:
			if not SaveManager.is_unit_unlocked(def.id):
				AudioManager.play_back()
				_show_toast("Unlock %s in Unit Collection!" % def.display_name)
				return
			AudioManager.play_click()
			GameState.selected_unit_id = def.id
			_canvas.set_tool_mode(BattlefieldCanvas.ToolMode.BRUSH)
			_refresh_ui()
		)
		row.add_child(portrait)
		_unit_buttons[def.id] = portrait

	var col_btn: Button = Button.new()
	col_btn.text = "Units"
	UITheme.style_button(col_btn, UITheme.ACCENT_DARK, Color.WHITE, 13, 12, Vector2(82, 66))
	UITheme.attach_tap_feedback(col_btn)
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
	_toast_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.ACCENT_DARK, UITheme.ACCENT_DARK, 16, 0, 6))
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.offset_left = -210.0
	_toast_panel.offset_right = 210.0
	_toast_panel.offset_top = 66.0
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
	_save_modal.color = Color(0.08, 0.12, 0.20, 0.48)
	_save_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_save_modal.visible = false
	add_child(_save_modal)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_save_modal.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(620, 420)
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL, UITheme.BORDER_LIGHT, 20, 2, 16))
	center.add_child(card)

	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)

	var hdr: HBoxContainer = HBoxContainer.new()
	col.add_child(hdr)
	var title: Label = Label.new()
	title.text = "Save, Load & Share Formations"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	hdr.add_child(title)

	var close_btn: Button = Button.new()
	close_btn.text = "Close"
	UITheme.style_secondary_button(close_btn, 14, 10, Vector2(88, 38))
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_back()
		_save_modal.visible = false
	)
	hdr.add_child(close_btn)

	# Save named slot row
	var save_row: HBoxContainer = HBoxContainer.new()
	save_row.add_theme_constant_override("separation", 8)
	col.add_child(save_row)

	_save_name_edit = LineEdit.new()
	_save_name_edit.placeholder_text = "Formation name (e.g. Shield Wall)"
	_save_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_row.add_child(_save_name_edit)

	var do_save_btn: Button = Button.new()
	do_save_btn.text = "Save Slot"
	UITheme.style_button(do_save_btn, UITheme.ACCENT_BLUE, Color.WHITE, 14, 10, Vector2(118, 40))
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

	# Saved slots list
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_slots_box = VBoxContainer.new()
	_slots_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slots_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_slots_box)

	# Share code row
	var code_lbl: Label = Label.new()
	code_lbl.text = "Shareable Formation Code (BAD1:...)"
	code_lbl.add_theme_font_size_override("font_size", 13)
	code_lbl.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	col.add_child(code_lbl)

	var code_row: HBoxContainer = HBoxContainer.new()
	code_row.add_theme_constant_override("separation", 8)
	col.add_child(code_row)

	_code_edit = LineEdit.new()
	_code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_code_edit.placeholder_text = "Paste BAD1:... code here"
	code_row.add_child(_code_edit)

	var copy_btn: Button = Button.new()
	copy_btn.text = "Copy Code"
	UITheme.style_secondary_button(copy_btn, 13, 10, Vector2(102, 38))
	copy_btn.pressed.connect(func() -> void:
		var code: String = FormationCodec.encode_units(_canvas.get_units())
		_code_edit.text = code
		DisplayServer.clipboard_set(code)
		AudioManager.play_click()
		_show_toast("Formation code copied!")
	)
	code_row.add_child(copy_btn)

	var import_btn: Button = Button.new()
	import_btn.text = "Import"
	UITheme.style_button(import_btn, UITheme.ACCENT_GREEN, Color.WHITE, 13, 10, Vector2(92, 38))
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

	var clear_all_btn: Button = Button.new()
	clear_all_btn.text = "Clear Both Teams"
	UITheme.style_secondary_button(clear_all_btn, 13, 10, Vector2(0, 38))
	clear_all_btn.pressed.connect(func() -> void:
		_canvas.clear_all()
		_save_modal.visible = false
		AudioManager.play_back()
	)
	col.add_child(clear_all_btn)


func on_back_requested() -> bool:
	if _save_modal != null and _save_modal.visible:
		AudioManager.play_back()
		_save_modal.visible = false
		return true
	return false


func _open_save_modal() -> void:
	_code_edit.text = FormationCodec.encode_units(_canvas.get_units())
	_refresh_saved_slots()
	_save_modal.visible = true


func _refresh_saved_slots() -> void:
	for child in _slots_box.get_children():
		child.queue_free()
	var formations: Dictionary = SaveManager.get_formations()
	if formations.is_empty():
		var empty: Label = Label.new()
		empty.text = "No saved formations yet."
		empty.add_theme_font_size_override("font_size", 14)
		empty.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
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
		lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
		row.add_child(lbl)

		var load_btn: Button = Button.new()
		load_btn.text = "Load"
		UITheme.style_button(load_btn, UITheme.ACCENT_BLUE, Color.WHITE, 13, 8, Vector2(74, 34))
		load_btn.pressed.connect(func() -> void:
			var decoded: Array[Dictionary] = FormationCodec.decode_units(String(entry.get("code", "")))
			if not decoded.is_empty():
				_canvas.apply_preset_units(decoded, GameState.current_mode == GameState.GameMode.CAMPAIGN)
				_save_modal.visible = false
				AudioManager.play_confirm()
				_show_toast("Loaded '%s'!" % String(slot_name))
		)
		row.add_child(load_btn)

		var del_btn: Button = Button.new()
		del_btn.text = "Delete"
		UITheme.style_secondary_button(del_btn, 13, 8, Vector2(74, 34))
		del_btn.pressed.connect(func() -> void:
			SaveManager.delete_formation(String(slot_name))
			_refresh_saved_slots()
			AudioManager.play_back()
		)
		row.add_child(del_btn)
		_slots_box.add_child(row)


func _on_start_battle_pressed() -> void:
	var red_c: int = _canvas.count_team(GameState.Team.RED)
	var blue_c: int = _canvas.count_team(GameState.Team.BLUE)
	if red_c == 0 or blue_c == 0:
		AudioManager.play_back()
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
	var max_team: int = ArmyUnitSpawner.get_max_units_per_team(GameState.current_mode, GameState.rules)
	_red_count_lbl.text = "RED: %d/%d" % [_canvas.count_team(GameState.Team.RED), max_team]
	_blue_count_lbl.text = "BLUE: %d/%d" % [_canvas.count_team(GameState.Team.BLUE), max_team]
	_undo_btn.disabled = not _canvas.can_undo()
	_redo_btn.disabled = not _canvas.can_redo()
	_brush_size_lbl.text = "Size: %d px" % int(_canvas.brush_size)

	var is_red: bool = GameState.active_team == GameState.Team.RED
	if is_red:
		UITheme.style_button(_red_btn, UITheme.ACCENT_RED, Color.WHITE, 13, 10, Vector2(0, 42))
		UITheme.style_secondary_button(_blue_btn, 13, 10, Vector2(0, 42))
	else:
		UITheme.style_secondary_button(_red_btn, 13, 10, Vector2(0, 42))
		UITheme.style_button(_blue_btn, UITheme.ACCENT_BLUE, Color.WHITE, 13, 10, Vector2(0, 42))

	var is_brush: bool = _canvas.tool_mode == BattlefieldCanvas.ToolMode.BRUSH
	if is_brush:
		UITheme.style_button(_brush_btn, UITheme.ACCENT_DARK, Color.WHITE, 13, 10, Vector2(0, 40))
		UITheme.style_secondary_button(_eraser_btn, 13, 10, Vector2(0, 40))
	else:
		UITheme.style_secondary_button(_brush_btn, 13, 10, Vector2(0, 40))
		UITheme.style_button(_eraser_btn, UITheme.ACCENT_DARK, Color.WHITE, 13, 10, Vector2(0, 40))

	var active_team_int: int = int(GameState.active_team)
	for uid in _unit_buttons.keys():
		var portrait: UnitPortrait = _unit_buttons[uid] as UnitPortrait
		var unlocked: bool = SaveManager.is_unit_unlocked(uid)
		var selected: bool = (uid == GameState.selected_unit_id) and is_brush
		portrait.set_visual_state(active_team_int, selected, not unlocked)
