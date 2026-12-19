extends Control
## Live Battle Arena Screen (Phase 5).
## Hosts BattleSimulation + BattleView with live team HP bars, unit counters,
## pause/resume, speed controls, restart, deterministic replay, and victory overlay.

var _sim: BattleSimulation = null
var _view: BattleView = null
var _speed_index: int = 1
var _started: bool = false

var _red_count_lbl: Label
var _blue_count_lbl: Label
var _red_hp_fill: ColorRect
var _blue_hp_fill: ColorRect
var _timer_lbl: Label
var _pause_btn: Button
var _speed_btn: Button
var _sound_btn: Button
var _results_btn: Button
var _overlay: Control
var _overlay_title: Label
var _overlay_sub: Label
var _overlay_next_btn: Button
var _seed_lbl: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(BattlefieldBackdrop.new())

	# Resolve default speed from settings
	var default_spd: float = float(SaveManager.get_setting("default_battle_speed", 1.0))
	var opts: PackedFloat32Array = GameState.rules.default_speed_options
	for i in opts.size():
		if is_equal_approx(opts[i], default_spd):
			_speed_index = i
			break

	# Safety fallback if opened directly with empty draft
	if GameState.draft_units.is_empty():
		GameState.draft_units = CampaignPresets.get_balanced_skirmish()

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	margin.add_child(col)

	col.add_child(_build_top_hud())
	col.add_child(_build_arena_frame())
	col.add_child(_build_bottom_bar())
	_build_victory_overlay()

	# Wait one layout frame so _view.size reflects real screen dimensions
	await get_tree().process_frame
	_start_simulation(GameState.battle_seed, GameState.is_replay)


func _process(delta: float) -> void:
	if not _started or _sim == null:
		return
	_sim.step(delta)
	_view.queue_redraw()
	_refresh_live_hud()


func _start_simulation(seed_val: int, replay_flag: bool) -> void:
	GameState.battle_seed = seed_val if seed_val != 0 else (int(Time.get_unix_time_from_system()) & 0x7FFFFFFF)
	GameState.is_replay = replay_flag
	_overlay.visible = false

	_sim = BattleSimulation.new()
	_sim.speed_multiplier = GameState.rules.default_speed_options[_speed_index]
	_sim.counts_changed.connect(_on_counts_changed)
	_sim.battle_finished.connect(_on_battle_finished)
	_sim.sound_event.connect(func(ev: StringName) -> void: AudioManager.play_battle_event(ev))
	_sim.setup(GameState.draft_units, _view.size, GameState.rules, GameState.battle_seed)
	AudioManager.play_battle_event(&"start")

	_view.simulation = _sim
	_started = true
	_results_btn.text = "Results →"
	_seed_lbl.text = "%s • Seed #%d%s" % [
		GameState.get_mode_display_name(),
		GameState.battle_seed,
		" • REPLAY" if GameState.is_replay else "",
	]
	_refresh_live_hud()
	_view.queue_redraw()


func _build_top_hud() -> PanelContainer:
	var bar: PanelContainer = PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL, UITheme.BORDER_LIGHT, 14, 2, 4))

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	bar.add_child(row)

	var edit_btn: Button = Button.new()
	edit_btn.text = "← Back"
	UITheme.style_secondary_button(edit_btn, 14, 10, Vector2(92, 40))
	UITheme.attach_tap_feedback(edit_btn)
	edit_btn.pressed.connect(func() -> void: SceneRouter.go_back())
	row.add_child(edit_btn)

	# Red team counter + HP bar
	var red_box: VBoxContainer = VBoxContainer.new()
	red_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	red_box.add_theme_constant_override("separation", 3)
	row.add_child(red_box)

	_red_count_lbl = Label.new()
	_red_count_lbl.text = "RED: 0/0"
	_red_count_lbl.add_theme_font_size_override("font_size", 14)
	_red_count_lbl.add_theme_color_override("font_color", UITheme.ACCENT_RED_DARK)
	red_box.add_child(_red_count_lbl)

	var red_track: Panel = Panel.new()
	red_track.custom_minimum_size = Vector2(0, 8)
	var rts: StyleBoxFlat = StyleBoxFlat.new()
	rts.bg_color = Color(0.95, 0.87, 0.87, 1.0)
	rts.set_corner_radius_all(4)
	red_track.add_theme_stylebox_override("panel", rts)
	red_box.add_child(red_track)

	_red_hp_fill = ColorRect.new()
	_red_hp_fill.color = UITheme.ACCENT_RED
	_red_hp_fill.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_red_hp_fill.anchor_right = 1.0
	_red_hp_fill.offset_right = 0.0
	_red_hp_fill.offset_bottom = 0.0
	red_track.add_child(_red_hp_fill)

	# Timer center pill
	var timer_pill: PanelContainer = PanelContainer.new()
	timer_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_SUBTLE, UITheme.BORDER_LIGHT, 12, 1, 0))
	_timer_lbl = Label.new()
	_timer_lbl.text = "00.0s"
	_timer_lbl.custom_minimum_size = Vector2(64, 0)
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_lbl.add_theme_font_size_override("font_size", 16)
	_timer_lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	timer_pill.add_child(_timer_lbl)
	row.add_child(timer_pill)

	# Blue team counter + HP bar
	var blue_box: VBoxContainer = VBoxContainer.new()
	blue_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	blue_box.add_theme_constant_override("separation", 3)
	row.add_child(blue_box)

	_blue_count_lbl = Label.new()
	_blue_count_lbl.text = "BLUE: 0/0"
	_blue_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_blue_count_lbl.add_theme_font_size_override("font_size", 14)
	_blue_count_lbl.add_theme_color_override("font_color", UITheme.ACCENT_BLUE_DARK)
	blue_box.add_child(_blue_count_lbl)

	var blue_track: Panel = Panel.new()
	blue_track.custom_minimum_size = Vector2(0, 8)
	var bts: StyleBoxFlat = StyleBoxFlat.new()
	bts.bg_color = Color(0.86, 0.91, 0.98, 1.0)
	bts.set_corner_radius_all(4)
	blue_track.add_theme_stylebox_override("panel", bts)
	blue_box.add_child(blue_track)

	_blue_hp_fill = ColorRect.new()
	_blue_hp_fill.color = UITheme.ACCENT_BLUE
	_blue_hp_fill.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_blue_hp_fill.anchor_left = 0.0
	_blue_hp_fill.offset_left = 0.0
	_blue_hp_fill.offset_bottom = 0.0
	blue_track.add_child(_blue_hp_fill)

	# Controls
	_pause_btn = Button.new()
	_pause_btn.text = "Pause"
	UITheme.style_secondary_button(_pause_btn, 14, 10, Vector2(88, 40))
	UITheme.attach_tap_feedback(_pause_btn)
	_pause_btn.pressed.connect(func() -> void:
		if _sim == null:
			return
		AudioManager.play_click()
		_sim.is_paused = not _sim.is_paused
		_pause_btn.text = "Resume" if _sim.is_paused else "Pause"
	)
	row.add_child(_pause_btn)

	_speed_btn = Button.new()
	_speed_btn.text = "%.1fx" % GameState.rules.default_speed_options[_speed_index]
	UITheme.style_secondary_button(_speed_btn, 14, 10, Vector2(68, 40))
	UITheme.attach_tap_feedback(_speed_btn)
	_speed_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		_speed_index = (_speed_index + 1) % GameState.rules.default_speed_options.size()
		var spd: float = GameState.rules.default_speed_options[_speed_index]
		_speed_btn.text = "%.1fx" % spd
		if _sim != null:
			_sim.speed_multiplier = spd
	)
	row.add_child(_speed_btn)

	_sound_btn = Button.new()
	_update_sound_btn()
	UITheme.style_secondary_button(_sound_btn, 13, 10, Vector2(66, 40))
	UITheme.attach_tap_feedback(_sound_btn)
	_sound_btn.pressed.connect(func() -> void:
		var enabled: bool = bool(SaveManager.get_setting("sfx_enabled", true))
		SaveManager.set_setting("sfx_enabled", not enabled)
		_update_sound_btn()
		if not enabled:
			AudioManager.play_click()
	)
	row.add_child(_sound_btn)

	var restart_btn: Button = Button.new()
	restart_btn.text = "Restart"
	UITheme.style_secondary_button(restart_btn, 14, 10, Vector2(84, 40))
	UITheme.attach_tap_feedback(restart_btn)
	restart_btn.pressed.connect(func() -> void:
		AudioManager.play_confirm()
		_pause_btn.text = "Pause"
		_start_simulation(GameState.battle_seed, true)
	)
	row.add_child(restart_btn)

	_results_btn = Button.new()
	_results_btn.text = "Results →"
	UITheme.style_button(_results_btn, UITheme.ACCENT_DARK, Color.WHITE, 14, 10, Vector2(104, 40))
	UITheme.attach_tap_feedback(_results_btn)
	_results_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		SceneRouter.go_to(SceneRouter.Screen.RESULTS)
	)
	row.add_child(_results_btn)

	return bar


func _build_arena_frame() -> PanelContainer:
	var frame: PanelContainer = PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var fs: StyleBoxFlat = UITheme.make_panel_style(Color.WHITE, UITheme.BORDER_LIGHT, 18, 2, 8)
	fs.content_margin_left = 4
	fs.content_margin_right = 4
	fs.content_margin_top = 4
	fs.content_margin_bottom = 4
	frame.add_theme_stylebox_override("panel", fs)

	_view = BattleView.new()
	_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(_view)
	return frame


func _build_bottom_bar() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	_seed_lbl = Label.new()
	_seed_lbl.add_theme_font_size_override("font_size", 13)
	_seed_lbl.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	row.add_child(_seed_lbl)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	var menu_btn: Button = Button.new()
	menu_btn.text = "Main Menu"
	UITheme.style_secondary_button(menu_btn, 13, 10, Vector2(114, 34))
	UITheme.attach_tap_feedback(menu_btn)
	menu_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		SceneRouter.replace_with(SceneRouter.Screen.MAIN_MENU)
	)
	row.add_child(menu_btn)
	return row


func _build_victory_overlay() -> void:
	_overlay = ColorRect.new()
	_overlay.color = Color(0.08, 0.12, 0.20, 0.36)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.visible = false
	add_child(_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.name = "VictoryCard"
	card.custom_minimum_size = Vector2(520, 0)
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL, UITheme.BORDER_LIGHT, 24, 2, 16))
	center.add_child(card)

	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(col)

	_overlay_title = Label.new()
	_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_title.add_theme_font_size_override("font_size", 34)
	_overlay_title.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	col.add_child(_overlay_title)

	_overlay_sub = Label.new()
	_overlay_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay_sub.add_theme_font_size_override("font_size", 16)
	_overlay_sub.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	col.add_child(_overlay_sub)

	var row1: HBoxContainer = HBoxContainer.new()
	row1.alignment = BoxContainer.ALIGNMENT_CENTER
	row1.add_theme_constant_override("separation", 12)
	col.add_child(row1)

	var stats_btn: Button = Button.new()
	stats_btn.text = "View Stats"
	UITheme.style_button(stats_btn, UITheme.ACCENT_BLUE, Color.WHITE, 16, 12, Vector2(150, 48))
	UITheme.attach_tap_feedback(stats_btn)
	stats_btn.pressed.connect(func() -> void:
		AudioManager.play_confirm()
		SceneRouter.go_to(SceneRouter.Screen.RESULTS)
	)
	row1.add_child(stats_btn)

	var replay_btn: Button = Button.new()
	replay_btn.text = "Replay"
	UITheme.style_secondary_button(replay_btn, 16, 12, Vector2(124, 48))
	UITheme.attach_tap_feedback(replay_btn)
	replay_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		_pause_btn.text = "Pause"
		_start_simulation(GameState.battle_seed, true)
	)
	row1.add_child(replay_btn)

	var edit_btn: Button = Button.new()
	edit_btn.text = "Edit Armies"
	UITheme.style_secondary_button(edit_btn, 16, 12, Vector2(140, 48))
	UITheme.attach_tap_feedback(edit_btn)
	edit_btn.pressed.connect(func() -> void:
		AudioManager.play_back()
		SceneRouter.go_to(SceneRouter.Screen.ARMY_EDITOR, false)
	)
	row1.add_child(edit_btn)

	_overlay_next_btn = Button.new()
	_overlay_next_btn.text = "Next Campaign Stage ▶"
	UITheme.style_button(_overlay_next_btn, UITheme.ACCENT_GREEN, Color.WHITE, 16, 12, Vector2(0, 48))
	UITheme.attach_tap_feedback(_overlay_next_btn)
	_overlay_next_btn.pressed.connect(func() -> void:
		AudioManager.play_confirm()
		var next_stage: int = mini(CampaignPresets.get_campaign_stage_count() - 1, GameState.campaign_level_index + 1)
		GameState.campaign_level_index = next_stage
		GameState.draft_units = CampaignPresets.get_campaign_enemy_units(next_stage)
		GameState.active_team = GameState.Team.RED
		SceneRouter.go_to(SceneRouter.Screen.ARMY_EDITOR, false)
	)
	col.add_child(_overlay_next_btn)


func _on_counts_changed(_red_alive: int, _blue_alive: int) -> void:
	_refresh_live_hud()


func _refresh_live_hud() -> void:
	if _sim == null:
		return
	_red_count_lbl.text = "RED: %d/%d" % [_sim.red_alive, _sim.red_initial]
	_blue_count_lbl.text = "BLUE: %d/%d" % [_sim.blue_alive, _sim.blue_initial]
	_timer_lbl.text = "%.1fs" % _sim.elapsed_time
	var red_pct: float = clampf(_sim.red_hp_sum / maxf(1.0, _sim.red_max_hp_sum), 0.0, 1.0)
	var blue_pct: float = clampf(_sim.blue_hp_sum / maxf(1.0, _sim.blue_max_hp_sum), 0.0, 1.0)
	_red_hp_fill.anchor_right = red_pct
	_blue_hp_fill.anchor_left = 1.0 - blue_pct


func _update_sound_btn() -> void:
	var enabled: bool = bool(SaveManager.get_setting("sfx_enabled", true))
	_sound_btn.text = "SFX ON" if enabled else "MUTE"


func _on_battle_finished(result: Dictionary) -> void:
	var winner: int = int(result.get("winner", -1))
	if winner == int(GameState.Team.BLUE) and bool(result.get("is_campaign", false)):
		AudioManager.play_battle_event(&"loss")
	else:
		AudioManager.play_battle_event(&"victory")
	_overlay_title.text = String(result.get("headline", "Battle Complete"))
	if winner == int(GameState.Team.RED):
		_overlay_title.add_theme_color_override("font_color", UITheme.ACCENT_RED_DARK)
	elif winner == int(GameState.Team.BLUE):
		_overlay_title.add_theme_color_override("font_color", UITheme.ACCENT_BLUE_DARK)
	else:
		_overlay_title.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)

	var coins: int = int(result.get("coins_earned", 0))
	var mvp: String = String(result.get("mvp_unit", "—"))
	var ach_list: Array = result.get("achievements_unlocked", []) as Array
	var extra: String = "\n+%d Coins Earned • MVP: %s (%d DMG)" % [coins, mvp, int(result.get("mvp_damage", 0))]
	if bool(result.get("is_replay", false)):
		extra = "\nReplay complete • MVP: %s (%d DMG)" % [mvp, int(result.get("mvp_damage", 0))]
	elif not ach_list.is_empty():
		extra += "\nAchievement: %s!" % ", ".join(PackedStringArray(ach_list))

	_overlay_sub.text = String(result.get("summary", "")) + extra

	var can_next: bool = (
		bool(result.get("is_campaign", false))
		and winner == int(GameState.Team.RED)
		and GameState.campaign_level_index < CampaignPresets.get_campaign_stage_count() - 1
	)
	_overlay_next_btn.visible = can_next
	_overlay.visible = true
	var vcard: Control = _overlay.find_child("VictoryCard", true, false) as Control
	if vcard != null:
		vcard.pivot_offset = vcard.size * 0.5
		Tweens2D.add_appear(create_tween(), vcard, {"default_scale": Vector2.ONE, "duration": 0.55})
	if _view != null:
		Tweens2D.add_shake(create_tween(), _view, {"range": 6.0, "duration": 0.28, "intval": 0.03, "decay": 0.85})
