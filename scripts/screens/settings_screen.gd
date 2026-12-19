extends Control
## Persistent Settings screen backed by SaveManager (user://battle_arena_draw_save.json).

var _max_units_label: Label
var _speed_label: Label
var _update_status_label: Label
var _update_dl_btn: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(BattlefieldBackdrop.new())
	UpdateChecker.check_finished.connect(_on_update_check_finished)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 42)
	margin.add_theme_constant_override("margin_right", 42)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var root_col: VBoxContainer = VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 18)
	margin.add_child(root_col)

	root_col.add_child(_build_header())

	var card: PanelContainer = PanelContainer.new()
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL, UITheme.BORDER_LIGHT, 20, 2, 10))
	root_col.add_child(card)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(scroll)

	var list: VBoxContainer = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 14)
	scroll.add_child(list)

	list.add_child(_build_toggle_row("Sound Effects", "Play tactile UI and combat feedback sounds.", "sfx_enabled", true))
	list.add_child(_build_toggle_row("Haptic Feedback", "Vibrate gently on mobile button taps and drawing.", "haptics_enabled", true))
	list.add_child(_build_toggle_row("Show Battlefield Grid", "Display the light tactical alignment grid in the editor.", "show_grid", true))
	list.add_child(_build_toggle_row("Show Unit Health Bars", "Display compact health bars above damaged units.", "show_health_bars", true))
	list.add_child(_build_max_units_row())
	list.add_child(_build_speed_row())
	list.add_child(_build_update_row())

	var footer: HBoxContainer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	list.add_child(footer)

	var reset_btn: Button = Button.new()
	reset_btn.text = "Reset Defaults"
	UITheme.style_secondary_button(reset_btn, 16, 12, Vector2(180, 46))
	UITheme.attach_tap_feedback(reset_btn)
	reset_btn.pressed.connect(func() -> void:
		AudioManager.play_back()
		SaveManager.reset_settings()
		SceneRouter.replace_with(SceneRouter.Screen.SETTINGS)
	)
	footer.add_child(reset_btn)


func _build_header() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)

	var back_btn: Button = Button.new()
	back_btn.text = "← Back"
	UITheme.style_secondary_button(back_btn, 18, 12, Vector2(120, 48))
	UITheme.attach_tap_feedback(back_btn)
	back_btn.pressed.connect(func() -> void: SceneRouter.go_back())
	row.add_child(back_btn)

	var title: Label = Label.new()
	title.text = "Settings"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	row.add_child(title)
	return row


func _build_toggle_row(label_text: String, desc_text: String, key: String, default_val: bool) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)

	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)

	var lbl: Label = Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	info.add_child(lbl)

	var desc: Label = Label.new()
	desc.text = desc_text
	desc.add_theme_font_size_override("font_size", 13)
	desc.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	info.add_child(desc)

	var toggle: CheckButton = CheckButton.new()
	toggle.button_pressed = bool(SaveManager.get_setting(key, default_val))
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.custom_minimum_size = Vector2(72, 44)
	toggle.toggled.connect(func(pressed: bool) -> void:
		SaveManager.set_setting(key, pressed)
		AudioManager.play_click()
	)
	row.add_child(toggle)
	return row


func _build_max_units_row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)

	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)

	var lbl: Label = Label.new()
	lbl.text = "Max Units Per Team"
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	info.add_child(lbl)

	var desc: Label = Label.new()
	desc.text = "50 per team (100 total) is the recommended 60 FPS Android target."
	desc.add_theme_font_size_override("font_size", 13)
	desc.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	info.add_child(desc)

	var current_val: int = int(SaveManager.get_setting("max_units_per_team", 50))
	var slider: HSlider = HSlider.new()
	slider.min_value = 10
	slider.max_value = 60
	slider.step = 5
	slider.value = current_val
	slider.custom_minimum_size = Vector2(220, 32)
	row.add_child(slider)

	_max_units_label = Label.new()
	_max_units_label.text = "%d" % current_val
	_max_units_label.custom_minimum_size = Vector2(44, 0)
	_max_units_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_max_units_label.add_theme_font_size_override("font_size", 18)
	_max_units_label.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	row.add_child(_max_units_label)

	slider.value_changed.connect(func(v: float) -> void:
		var iv: int = int(v)
		_max_units_label.text = "%d" % iv
		SaveManager.set_setting("max_units_per_team", iv)
	)
	return row


func _build_speed_row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)

	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)

	var lbl: Label = Label.new()
	lbl.text = "Default Battle Speed"
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	info.add_child(lbl)

	var desc: Label = Label.new()
	desc.text = "Starting simulation playback multiplier."
	desc.add_theme_font_size_override("font_size", 13)
	desc.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	info.add_child(desc)

	var current_speed: float = float(SaveManager.get_setting("default_battle_speed", 1.0))
	var speeds: Array[float] = [0.5, 1.0, 2.0, 3.0]
	var holder: HBoxContainer = HBoxContainer.new()
	holder.add_theme_constant_override("separation", 8)
	row.add_child(holder)

	_speed_label = Label.new()
	_speed_label.text = "%.1fx" % current_speed
	_speed_label.custom_minimum_size = Vector2(54, 0)
	_speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_speed_label.add_theme_font_size_override("font_size", 18)
	_speed_label.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)

	for s in speeds:
		var b: Button = Button.new()
		b.text = "%.1fx" % s
		UITheme.style_secondary_button(b, 14, 10, Vector2(64, 40))
		b.pressed.connect(func() -> void:
			AudioManager.play_click()
			SaveManager.set_setting("default_battle_speed", s)
			_speed_label.text = "%.1fx" % s
		)
		holder.add_child(b)

	row.add_child(_speed_label)
	return row


func _build_update_row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)

	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)

	var lbl: Label = Label.new()
	lbl.text = "App Version v%s (build %d)" % [UpdateChecker.APP_VERSION_NAME, UpdateChecker.APP_VERSION_CODE]
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	info.add_child(lbl)

	_update_status_label = Label.new()
	_update_status_label.text = "Checks Vercel update manifest for newer APK releases."
	_update_status_label.add_theme_font_size_override("font_size", 13)
	_update_status_label.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	info.add_child(_update_status_label)

	_update_dl_btn = Button.new()
	_update_dl_btn.text = "Download Update"
	_update_dl_btn.visible = UpdateChecker.has_update()
	UITheme.style_button(_update_dl_btn, UITheme.ACCENT_GOLD, Color.WHITE, 14, 10, Vector2(150, 42))
	UITheme.attach_tap_feedback(_update_dl_btn)
	_update_dl_btn.pressed.connect(func() -> void:
		AudioManager.play_confirm()
		UpdateChecker.open_download_url()
	)
	row.add_child(_update_dl_btn)

	var check_btn: Button = Button.new()
	check_btn.text = "Check Updates"
	UITheme.style_secondary_button(check_btn, 14, 10, Vector2(140, 42))
	UITheme.attach_tap_feedback(check_btn)
	check_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		_update_status_label.text = "Checking for updates..."
		UpdateChecker.check_for_updates()
	)
	row.add_child(check_btn)
	return row


func _on_update_check_finished(status: StringName, info: Dictionary) -> void:
	if _update_status_label == null:
		return
	match status:
		&"update_available":
			_update_status_label.text = "Update v%s available! %s" % [String(info.get("version_name", "")), String(info.get("notes", ""))]
			_update_dl_btn.visible = true
		&"up_to_date":
			_update_status_label.text = "You are on the latest version (v%s)." % UpdateChecker.APP_VERSION_NAME
			_update_dl_btn.visible = false
		_:
			_update_status_label.text = "Offline — could not reach update server."
