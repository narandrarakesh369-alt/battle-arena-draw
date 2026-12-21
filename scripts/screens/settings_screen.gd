extends Control
## Gold-framed parchment Settings screen matching the Battle Arena Draw comic theme.
## All settings persist to user://battle_arena_draw_save.json via SaveManager.

var _max_units_label: Label
var _speed_buttons: Dictionary = {}
var _update_status_label: Label
var _update_dl_btn: Button
var _update_modal: UpdateModal


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ComicUI.add_valley_backdrop(self, 0.08)
	UpdateChecker.check_finished.connect(_on_update_check_finished)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var root_col: VBoxContainer = VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 10)
	margin.add_child(root_col)

	root_col.add_child(_build_header())

	# Main gold-framed parchment settings panel
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", ComicUI.make_style(ComicUI.PARCHMENT, ComicUI.GOLD_BORDER, 22, 4, 10, 22, 14))
	root_col.add_child(card)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(scroll)

	var list: VBoxContainer = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	list.add_child(_build_toggle_row("🔊", Color(0.84, 0.18, 0.14), "Sound Effects", "Play tactical UI and combat feedback sounds.", "sfx_enabled", true))
	list.add_child(_divider())
	list.add_child(_build_toggle_row("♪", Color(0.14, 0.56, 0.86), "Music & Ambience", "Play background fantasy music and battlefield atmosphere.", "music_enabled", true))
	list.add_child(_divider())
	list.add_child(_build_volume_row("🎚", Color(0.32, 0.36, 0.48), "Master Volume", "Overall game volume across all buses.", "master_volume", 1.0))
	list.add_child(_divider())
	list.add_child(_build_volume_row("🎵", Color(0.12, 0.48, 0.82), "Music Volume", "Background menu, campaign, and battle music.", "music_volume", 0.65))
	list.add_child(_divider())
	list.add_child(_build_volume_row("🖱", Color(0.76, 0.48, 0.10), "UI Volume", "Button taps, popups, and reward chimes.", "ui_volume", 0.90))
	list.add_child(_divider())
	list.add_child(_build_volume_row("⚔", Color(0.80, 0.16, 0.16), "Combat Volume", "Swords, arrows, shields, impacts, and cheers.", "combat_volume", 0.90))
	list.add_child(_divider())
	list.add_child(_build_toggle_row("♫", Color(0.56, 0.18, 0.80), "Haptic Feedback", "Vibrate gently on mobile button taps and drawing.", "haptics_enabled", true))
	list.add_child(_divider())
	list.add_child(_build_toggle_row("♥", Color(0.84, 0.16, 0.24), "Show Unit Health Bars", "Display compact health bars above damaged units.", "show_health_bars", true))
	list.add_child(_divider())
	list.add_child(_build_max_units_row())
	list.add_child(_divider())
	list.add_child(_build_speed_row())
	list.add_child(_divider())
	list.add_child(_build_update_row())

	root_col.add_child(_build_footer())
	_update_modal = UpdateModal.new()
	add_child(_update_modal)


func _build_header() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN

	var back_btn: Button = ComicUI.make_back_button(func() -> void: SceneRouter.go_back())
	back_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(back_btn)

	row.add_child(ComicUI.make_mini_logo())

	var spacer_l: Control = Control.new()
	spacer_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer_l)

	var ribbon: PanelContainer = ComicUI.make_ribbon_banner("⚙  Settings", ComicUI.CRIMSON, 340.0, 28)
	ribbon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ribbon)

	var spacer_r: Control = Control.new()
	spacer_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer_r)
	var bal: Control = Control.new()
	bal.custom_minimum_size = Vector2(200, 0)
	row.add_child(bal)
	return row


func _build_footer() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)

	var ver_pill: PanelContainer = PanelContainer.new()
	ver_pill.add_theme_stylebox_override("panel", ComicUI.make_style(ComicUI.NAVY_DARK, ComicUI.INK, 16, 2, 3, 14, 6))
	var v_lbl: Label = Label.new()
	v_lbl.text = "ℹ  App Version: v%s (build %d)" % [UpdateChecker.APP_VERSION_NAME, UpdateChecker.APP_VERSION_CODE]
	v_lbl.add_theme_font_size_override("font_size", 14)
	v_lbl.add_theme_color_override("font_color", Color.WHITE)
	ver_pill.add_child(v_lbl)
	row.add_child(ver_pill)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	var reset_btn: Button = ComicUI.make_glossy_button("↺  Reset Defaults", Color(0.84, 0.14, 0.14), Color.WHITE, 16, 18, Vector2(200, 44))
	reset_btn.pressed.connect(func() -> void:
		AudioManager.play_back()
		SaveManager.reset_settings()
		SceneRouter.replace_with(SceneRouter.Screen.SETTINGS)
	)
	row.add_child(reset_btn)
	return row


func _make_icon_badge(sym: String, bg: Color) -> PanelContainer:
	var badge: PanelContainer = PanelContainer.new()
	badge.custom_minimum_size = Vector2(46, 46)
	badge.add_theme_stylebox_override("panel", ComicUI.make_style(bg, ComicUI.INK, 12, 2, 2, 0, 0))
	var l: Label = Label.new()
	l.text = sym
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", Color.WHITE)
	badge.add_child(l)
	return badge


func _build_toggle_row(sym: String, badge_col: Color, label_text: String, desc_text: String, key: String, default_val: bool) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.add_child(_make_icon_badge(sym, badge_col))

	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 1)
	row.add_child(info)

	var lbl: Label = Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", 19)
	lbl.add_theme_color_override("font_color", ComicUI.BROWN_TEXT)
	info.add_child(lbl)

	var desc: Label = Label.new()
	desc.text = desc_text
	desc.add_theme_font_size_override("font_size", 13)
	desc.add_theme_color_override("font_color", ComicUI.BROWN_SUB)
	info.add_child(desc)

	var state_holder: Array[bool] = [bool(SaveManager.get_setting(key, default_val))]
	var toggle_btn: Button = Button.new()
	toggle_btn.custom_minimum_size = Vector2(96, 40)
	toggle_btn.focus_mode = Control.FOCUS_NONE
	toggle_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_style_on_off_pill(toggle_btn, state_holder[0])
	UITheme.attach_tap_feedback(toggle_btn)
	toggle_btn.pressed.connect(func() -> void:
		state_holder[0] = not state_holder[0]
		SaveManager.set_setting(key, state_holder[0])
		_style_on_off_pill(toggle_btn, state_holder[0])
		AudioManager.play_click()
	)
	row.add_child(toggle_btn)
	return row


func _style_on_off_pill(btn: Button, is_on: bool) -> void:
	btn.text = "ON  ●" if is_on else "●  OFF"
	var bg: Color = Color(0.14, 0.66, 0.18, 1.0) if is_on else Color(0.56, 0.56, 0.58, 1.0)
	btn.add_theme_font_size_override("font_size", 15)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	var sb: StyleBoxFlat = ComicUI.make_style(bg, ComicUI.INK, 20, 2, 2, 10, 4)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)


func _build_max_units_row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(_make_icon_badge("⚔", Color(0.84, 0.58, 0.10)))

	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)

	var lbl: Label = Label.new()
	lbl.text = "Max Units Per Team"
	lbl.add_theme_font_size_override("font_size", 19)
	lbl.add_theme_color_override("font_color", ComicUI.BROWN_TEXT)
	info.add_child(lbl)

	var desc: Label = Label.new()
	desc.text = "50 per team (100 total) is the recommended 60 FPS Android target."
	desc.add_theme_font_size_override("font_size", 13)
	desc.add_theme_color_override("font_color", ComicUI.BROWN_SUB)
	info.add_child(desc)

	var current_val: int = int(SaveManager.get_setting("max_units_per_team", 50))
	var slider: HSlider = HSlider.new()
	slider.min_value = 10
	slider.max_value = 60
	slider.step = 5
	slider.value = current_val
	slider.custom_minimum_size = Vector2(210, 30)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var minus_btn: Button = ComicUI.make_glossy_button("−", ComicUI.PARCHMENT_DARK, ComicUI.INK, 18, 10, Vector2(38, 36))
	minus_btn.pressed.connect(func() -> void:
		slider.value = maxf(slider.min_value, slider.value - 5.0)
		AudioManager.play_click()
	)
	row.add_child(minus_btn)
	row.add_child(slider)

	var plus_btn: Button = ComicUI.make_glossy_button("+", ComicUI.PARCHMENT_DARK, ComicUI.INK, 18, 10, Vector2(38, 36))
	plus_btn.pressed.connect(func() -> void:
		slider.value = minf(slider.max_value, slider.value + 5.0)
		AudioManager.play_click()
	)
	row.add_child(plus_btn)

	var val_pill: PanelContainer = PanelContainer.new()
	val_pill.add_theme_stylebox_override("panel", ComicUI.make_style(Color(0.24, 0.18, 0.14, 1.0), ComicUI.INK, 10, 2, 0, 12, 4))
	val_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_max_units_label = Label.new()
	_max_units_label.text = "%d" % current_val
	_max_units_label.custom_minimum_size = Vector2(30, 0)
	_max_units_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_max_units_label.add_theme_font_size_override("font_size", 16)
	_max_units_label.add_theme_color_override("font_color", Color.WHITE)
	val_pill.add_child(_max_units_label)
	row.add_child(val_pill)

	slider.value_changed.connect(func(v: float) -> void:
		var iv: int = int(v)
		_max_units_label.text = "%d" % iv
		SaveManager.set_setting("max_units_per_team", iv)
	)
	return row


func _build_speed_row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(_make_icon_badge("⏩", Color(0.18, 0.56, 0.88)))

	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)

	var lbl: Label = Label.new()
	lbl.text = "Default Battle Speed"
	lbl.add_theme_font_size_override("font_size", 19)
	lbl.add_theme_color_override("font_color", ComicUI.BROWN_TEXT)
	info.add_child(lbl)

	var desc: Label = Label.new()
	desc.text = "Starting simulation playback multiplier."
	desc.add_theme_font_size_override("font_size", 13)
	desc.add_theme_color_override("font_color", ComicUI.BROWN_SUB)
	info.add_child(desc)

	var current_speed: float = float(SaveManager.get_setting("default_battle_speed", 1.0))
	var holder: HBoxContainer = HBoxContainer.new()
	holder.add_theme_constant_override("separation", 8)
	row.add_child(holder)

	_speed_buttons.clear()
	for s in [0.5, 1.0, 2.0, 3.0]:
		var b: Button = Button.new()
		b.text = "%.1fx" % s
		b.custom_minimum_size = Vector2(72, 38)
		b.focus_mode = Control.FOCUS_NONE
		UITheme.attach_tap_feedback(b)
		b.pressed.connect(func() -> void:
			AudioManager.play_click()
			SaveManager.set_setting("default_battle_speed", s)
			_refresh_speed_pills(s)
		)
		holder.add_child(b)
		_speed_buttons[s] = b
	_refresh_speed_pills(current_speed)
	return row


func _refresh_speed_pills(active_speed: float) -> void:
	for s in _speed_buttons.keys():
		var b: Button = _speed_buttons[s] as Button
		var selected: bool = is_equal_approx(float(s), active_speed)
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_color_override("font_color", Color.WHITE if selected else ComicUI.BROWN_TEXT)
		var bg: Color = Color(0.14, 0.48, 0.90, 1.0) if selected else Color(0.96, 0.94, 0.88, 1.0)
		var bd: Color = ComicUI.GOLD_BORDER if selected else Color(0.55, 0.48, 0.38, 1.0)
		var sb: StyleBoxFlat = ComicUI.make_style(bg, bd, 14, 3 if selected else 2, 2, 10, 4)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)


func _build_update_row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(_make_icon_badge("↓", Color(0.18, 0.68, 0.24)))

	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)

	var lbl: Label = Label.new()
	lbl.text = "App Version v%s (build %d)" % [UpdateChecker.APP_VERSION_NAME, UpdateChecker.APP_VERSION_CODE]
	lbl.add_theme_font_size_override("font_size", 19)
	lbl.add_theme_color_override("font_color", ComicUI.BROWN_TEXT)
	info.add_child(lbl)

	_update_status_label = Label.new()
	_update_status_label.text = "Checks Vercel update manifest for newer APK releases."
	_update_status_label.add_theme_font_size_override("font_size", 13)
	_update_status_label.add_theme_color_override("font_color", ComicUI.BROWN_SUB)
	info.add_child(_update_status_label)

	_update_dl_btn = ComicUI.make_glossy_button("Download", ComicUI.GOLD_BORDER, ComicUI.INK, 14, 16, Vector2(126, 40))
	_update_dl_btn.visible = UpdateChecker.has_update()
	_update_dl_btn.pressed.connect(func() -> void:
		AudioManager.play_confirm()
		if _update_modal != null and UpdateChecker.has_update():
			_update_modal.show_update(UpdateChecker.latest_info)
		else:
			UpdateChecker.open_download_url()
	)
	row.add_child(_update_dl_btn)

	var check_btn: Button = ComicUI.make_glossy_button("↻  Check Updates", Color(0.14, 0.48, 0.90), Color.WHITE, 14, 18, Vector2(168, 40))
	check_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		_update_status_label.text = "Checking for updates..."
		UpdateChecker.check_for_updates()
	)
	row.add_child(check_btn)
	return row


func _build_volume_row(icon_txt: String, badge_col: Color, title: String, subtitle: String, key: String, default_val: float) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(_make_icon_badge(icon_txt, badge_col))

	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)

	var lbl: Label = Label.new()
	lbl.text = title
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", ComicUI.BROWN_TEXT)
	info.add_child(lbl)

	var desc: Label = Label.new()
	desc.text = subtitle
	desc.add_theme_font_size_override("font_size", 12)
	desc.add_theme_color_override("font_color", ComicUI.BROWN_SUB)
	info.add_child(desc)

	var cur_pct: int = clampi(int(round(float(SaveManager.get_setting(key, default_val)) * 100.0)), 0, 100)
	var slider: HSlider = HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 5
	slider.value = cur_pct
	slider.custom_minimum_size = Vector2(210, 28)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)

	var val_pill: PanelContainer = PanelContainer.new()
	val_pill.add_theme_stylebox_override("panel", ComicUI.make_style(Color(0.24, 0.18, 0.14, 1.0), ComicUI.INK, 10, 2, 0, 10, 4))
	val_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pct_lbl: Label = Label.new()
	pct_lbl.text = "%d%%" % cur_pct
	pct_lbl.custom_minimum_size = Vector2(42, 0)
	pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pct_lbl.add_theme_font_size_override("font_size", 14)
	pct_lbl.add_theme_color_override("font_color", Color.WHITE)
	val_pill.add_child(pct_lbl)
	row.add_child(val_pill)

	slider.value_changed.connect(func(v: float) -> void:
		var iv: int = int(v)
		pct_lbl.text = "%d%%" % iv
		SaveManager.set_setting(key, float(iv) / 100.0)
	)
	return row


func _divider() -> ColorRect:
	var d: ColorRect = ColorRect.new()
	d.color = Color(0.76, 0.66, 0.48, 0.55)
	d.custom_minimum_size = Vector2(0, 2)
	return d


func _exit_tree() -> void:
	if UpdateChecker.check_finished.is_connected(_on_update_check_finished):
		UpdateChecker.check_finished.disconnect(_on_update_check_finished)


func on_back_requested() -> bool:
	if _update_modal != null and _update_modal.visible:
		AudioManager.play_back()
		UpdateChecker.dismiss_popup()
		_update_modal.visible = false
		return true
	return false


func _on_update_check_finished(status: StringName, info: Dictionary) -> void:
	if _update_status_label == null:
		return
	match status:
		&"update_available":
			_update_status_label.text = "Update v%s available! %s" % [String(info.get("version_name", "")), String(info.get("notes", ""))]
			_update_dl_btn.visible = true
			if _update_modal != null:
				_update_modal.show_update(info)
		&"up_to_date":
			_update_status_label.text = "You are on the latest version (v%s)." % UpdateChecker.APP_VERSION_NAME
			_update_dl_btn.visible = false
		_:
			_update_status_label.text = "Offline — could not reach update server."
