extends Control
## Live Battle Arena Screen (medieval ComicUI parchment & gold theme).
## Hosts BattleSimulation + BattleView with live team HP bars, unit counters,
## pause/resume, speed controls, SFX toggle, restart, deterministic replay,
## subtle heavy-hit micro-shake, and a gold-framed Victory overlay with MVP portrait.

var _sim: BattleSimulation = null
var _view: BattleView = null
var _speed_index: int = 1
var _started: bool = false
var _last_shake_ms: int = -9999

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
var _overlay_banner: PanelContainer
var _overlay_title: Label
var _overlay_sub: Label
var _overlay_mvp_slot: CenterContainer
var _overlay_next_btn: Button
var _seed_lbl: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ComicUI.add_valley_backdrop(self, 0.06)

	var is_sb: bool = GameState.current_mode == GameState.GameMode.SANDBOX
	var opts: PackedFloat32Array = SandboxAI.get_speed_options() if is_sb else GameState.rules.default_speed_options
	var default_spd: float = SandboxAI.get_speed_multiplier(GameState.sandbox_difficulty) if is_sb else float(SaveManager.get_setting("default_battle_speed", 1.0))
	for i in opts.size():
		if is_equal_approx(opts[i], default_spd):
			_speed_index = i
			break

	# Safety fallback if opened directly with empty draft
	if GameState.draft_units.is_empty():
		GameState.draft_units = CampaignPresets.get_balanced_skirmish()

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	add_child(margin)

	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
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
	var is_sb: bool = GameState.current_mode == GameState.GameMode.SANDBOX
	var opts: PackedFloat32Array = SandboxAI.get_speed_options() if is_sb else GameState.rules.default_speed_options
	_sim.speed_multiplier = opts[clampi(_speed_index, 0, opts.size() - 1)]
	_speed_btn.text = SandboxAI.format_speed(_sim.speed_multiplier)
	_sim.counts_changed.connect(_on_counts_changed)
	_sim.battle_finished.connect(_on_battle_finished)
	_sim.spatial_sound_event.connect(_on_sim_sound_event)
	_sim.performance_warning.connect(func(msg: String) -> void:
		if _seed_lbl != null:
			_seed_lbl.text = "⚠ " + msg
	)
	_sim.setup(GameState.draft_units, _view.size, GameState.rules, GameState.battle_seed)
	AudioManager.play_music(&"battle")
	AudioManager.play_ambience(&"battlefield")
	AudioManager.play_battle_event(&"start")

	_view.simulation = _sim
	_started = true
	_results_btn.text = "Results →"
	if is_sb:
		var prof: Dictionary = SandboxAI.get_profile(GameState.sandbox_difficulty)
		_seed_lbl.text = "Sandbox • %s (%s) • Seed #%d%s" % [
			String(prof["name"]),
			SandboxAI.format_speed(float(prof["speed"])),
			GameState.battle_seed,
			" • REPLAY" if GameState.is_replay else "",
		]
	else:
		_seed_lbl.text = "%s • Seed #%d%s" % [
			GameState.get_mode_display_name(),
			GameState.battle_seed,
			" • REPLAY" if GameState.is_replay else "",
		]
	_refresh_live_hud()
	_view.queue_redraw()


func _on_sim_sound_event(ev: StringName, pos: Vector2 = Vector2(-1.0, -1.0)) -> void:
	AudioManager.play_battle_event(ev, pos)
	# Subtle throttled micro-shake on heavy impacts so clashes feel punchy
	if (ev == &"heavy_hit" or ev == &"critical_hit") and _view != null and not _sim.is_finished:
		var now_ms: int = Time.get_ticks_msec()
		if now_ms - _last_shake_ms >= 480:
			_last_shake_ms = now_ms
			Tweens2D.add_shake(create_tween(), _view, {"range": 2.4 if ev == &"critical_hit" else 2.0, "duration": 0.14, "intval": 0.03, "decay": 0.80})


func _build_top_hud() -> PanelContainer:
	var bar: PanelContainer = PanelContainer.new()
	bar.add_theme_stylebox_override("panel", ComicUI.make_style(ComicUI.PARCHMENT, ComicUI.GOLD_BORDER, 16, 3, 5, 10, 6))

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	bar.add_child(row)

	var back_btn: Button = ComicUI.make_back_button(func() -> void: SceneRouter.go_back())
	back_btn.custom_minimum_size = Vector2(94, 40)
	row.add_child(back_btn)

	# Red team emblem + counter + HP bar
	var red_ico: TextureRect = TextureRect.new()
	red_ico.texture = load("res://assets/sprites/icon_spartan.png") as Texture2D
	red_ico.custom_minimum_size = Vector2(30, 30)
	red_ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	red_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	red_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(red_ico)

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
	red_track.custom_minimum_size = Vector2(0, 12)
	red_track.clip_contents = true
	var rts: StyleBoxFlat = StyleBoxFlat.new()
	rts.bg_color = Color(0.24, 0.14, 0.14, 0.90)
	rts.border_color = ComicUI.INK
	rts.set_border_width_all(2)
	rts.set_corner_radius_all(6)
	red_track.add_theme_stylebox_override("panel", rts)
	red_box.add_child(red_track)

	_red_hp_fill = ColorRect.new()
	_red_hp_fill.color = Color(0.92, 0.22, 0.18, 1.0)
	_red_hp_fill.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_red_hp_fill.anchor_right = 1.0
	_red_hp_fill.offset_left = 2.0
	_red_hp_fill.offset_top = 2.0
	_red_hp_fill.offset_right = -2.0
	_red_hp_fill.offset_bottom = -2.0
	red_track.add_child(_red_hp_fill)

	# Timer center navy pill
	var timer_pill: PanelContainer = PanelContainer.new()
	timer_pill.add_theme_stylebox_override("panel", ComicUI.make_style(ComicUI.NAVY_DARK, ComicUI.GOLD_BORDER, 14, 2, 3, 12, 4))
	_timer_lbl = ComicUI.outlined_label("00.0s", 17, Color(1.0, 0.92, 0.56, 1.0), 3)
	_timer_lbl.custom_minimum_size = Vector2(64, 0)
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
	blue_track.custom_minimum_size = Vector2(0, 12)
	blue_track.clip_contents = true
	var bts: StyleBoxFlat = StyleBoxFlat.new()
	bts.bg_color = Color(0.12, 0.16, 0.28, 0.90)
	bts.border_color = ComicUI.INK
	bts.set_border_width_all(2)
	bts.set_corner_radius_all(6)
	blue_track.add_theme_stylebox_override("panel", bts)
	blue_box.add_child(blue_track)

	_blue_hp_fill = ColorRect.new()
	_blue_hp_fill.color = Color(0.16, 0.50, 0.96, 1.0)
	_blue_hp_fill.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_blue_hp_fill.anchor_left = 0.0
	_blue_hp_fill.offset_left = 2.0
	_blue_hp_fill.offset_top = 2.0
	_blue_hp_fill.offset_right = -2.0
	_blue_hp_fill.offset_bottom = -2.0
	blue_track.add_child(_blue_hp_fill)

	var blue_ico: TextureRect = TextureRect.new()
	blue_ico.texture = load("res://assets/sprites/menu_helmet.png") as Texture2D
	blue_ico.custom_minimum_size = Vector2(28, 28)
	blue_ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	blue_ico.modulate = Color(0.16, 0.48, 0.96, 1.0)
	blue_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	blue_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(blue_ico)

	# Controls
	_pause_btn = ComicUI.make_glossy_button("Pause", Color(0.95, 0.89, 0.76, 1.0), ComicUI.INK, 14, 14, Vector2(82, 40))
	_pause_btn.pressed.connect(func() -> void:
		if _sim == null:
			return
		AudioManager.play_click()
		_sim.is_paused = not _sim.is_paused
		_pause_btn.text = "Resume" if _sim.is_paused else "Pause"
	)
	row.add_child(_pause_btn)

	var init_opts: PackedFloat32Array = SandboxAI.get_speed_options() if GameState.current_mode == GameState.GameMode.SANDBOX else GameState.rules.default_speed_options
	_speed_btn = ComicUI.make_glossy_button(SandboxAI.format_speed(init_opts[clampi(_speed_index, 0, init_opts.size() - 1)]), Color(0.16, 0.44, 0.86, 1.0), Color.WHITE, 14, 14, Vector2(72, 40))
	_speed_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		var opts: PackedFloat32Array = SandboxAI.get_speed_options() if GameState.current_mode == GameState.GameMode.SANDBOX else GameState.rules.default_speed_options
		_speed_index = (_speed_index + 1) % opts.size()
		var spd: float = opts[_speed_index]
		_speed_btn.text = SandboxAI.format_speed(spd)
		if _sim != null:
			_sim.speed_multiplier = spd
	)
	row.add_child(_speed_btn)

	_sound_btn = ComicUI.make_glossy_button("SFX ON", Color(0.24, 0.66, 0.34, 1.0), Color.WHITE, 12, 14, Vector2(70, 40))
	_update_sound_btn()
	_sound_btn.pressed.connect(func() -> void:
		var enabled: bool = bool(SaveManager.get_setting("sfx_enabled", true))
		SaveManager.set_setting("sfx_enabled", not enabled)
		_update_sound_btn()
		if not enabled:
			AudioManager.play_click()
	)
	row.add_child(_sound_btn)

	var restart_btn: Button = ComicUI.make_glossy_button("Restart", Color(0.84, 0.42, 0.14, 1.0), Color.WHITE, 14, 14, Vector2(82, 40))
	restart_btn.pressed.connect(func() -> void:
		AudioManager.play_confirm()
		_pause_btn.text = "Pause"
		_start_simulation(GameState.battle_seed, true)
	)
	row.add_child(restart_btn)

	_results_btn = ComicUI.make_glossy_button("Results →", Color(0.98, 0.76, 0.14, 1.0), ComicUI.INK, 14, 14, Vector2(102, 40))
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
	frame.add_theme_stylebox_override("panel", ComicUI.make_style(Color(0.32, 0.28, 0.24, 1.0), ComicUI.GOLD_BORDER, 16, 4, 8, 5, 5))

	_view = BattleView.new()
	_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(_view)
	return frame


func _build_bottom_bar() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)

	var seed_pill: PanelContainer = PanelContainer.new()
	seed_pill.add_theme_stylebox_override("panel", ComicUI.make_style(ComicUI.NAVY_DARK, ComicUI.INK, 12, 2, 2, 12, 4))
	_seed_lbl = Label.new()
	_seed_lbl.add_theme_font_size_override("font_size", 13)
	_seed_lbl.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88, 1.0))
	seed_pill.add_child(_seed_lbl)
	row.add_child(seed_pill)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	var menu_btn: Button = ComicUI.make_glossy_button("Main Menu", Color(0.95, 0.89, 0.76, 1.0), ComicUI.INK, 13, 12, Vector2(114, 34))
	menu_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		SceneRouter.replace_with(SceneRouter.Screen.MAIN_MENU)
	)
	row.add_child(menu_btn)
	return row


func _build_victory_overlay() -> void:
	_overlay = ColorRect.new()
	_overlay.color = Color(0.06, 0.08, 0.14, 0.56)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.visible = false
	add_child(_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.name = "VictoryCard"
	card.custom_minimum_size = Vector2(560, 0)
	card.add_theme_stylebox_override("panel", ComicUI.make_style(ComicUI.PARCHMENT, ComicUI.GOLD_BORDER, 22, 5, 16, 28, 22))
	center.add_child(card)

	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(col)

	_overlay_banner = ComicUI.make_ribbon_banner("Battle Complete", ComicUI.CRIMSON, 420.0, 28)
	_overlay_banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_overlay_title = _overlay_banner.get_child(0) as Label
	col.add_child(_overlay_banner)

	_overlay_mvp_slot = CenterContainer.new()
	_overlay_mvp_slot.custom_minimum_size = Vector2(0, 74)
	col.add_child(_overlay_mvp_slot)

	_overlay_sub = Label.new()
	_overlay_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay_sub.add_theme_font_size_override("font_size", 16)
	_overlay_sub.add_theme_color_override("font_color", ComicUI.BROWN_TEXT)
	col.add_child(_overlay_sub)

	var row1: HBoxContainer = HBoxContainer.new()
	row1.alignment = BoxContainer.ALIGNMENT_CENTER
	row1.add_theme_constant_override("separation", 12)
	col.add_child(row1)

	var stats_btn: Button = ComicUI.make_glossy_button("View Stats", Color(0.16, 0.44, 0.88, 1.0), Color.WHITE, 16, 16, Vector2(150, 46))
	stats_btn.pressed.connect(func() -> void:
		AudioManager.play_confirm()
		SceneRouter.go_to(SceneRouter.Screen.RESULTS)
	)
	row1.add_child(stats_btn)

	var replay_btn: Button = ComicUI.make_glossy_button("Replay", Color(0.95, 0.89, 0.76, 1.0), ComicUI.INK, 16, 16, Vector2(124, 46))
	replay_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		_pause_btn.text = "Pause"
		_start_simulation(GameState.battle_seed, true)
	)
	row1.add_child(replay_btn)

	var edit_btn: Button = ComicUI.make_glossy_button("Edit Armies", Color(0.84, 0.42, 0.14, 1.0), Color.WHITE, 16, 16, Vector2(140, 46))
	edit_btn.pressed.connect(func() -> void:
		AudioManager.play_back()
		SceneRouter.go_to(SceneRouter.Screen.ARMY_EDITOR, false)
	)
	row1.add_child(edit_btn)

	_overlay_next_btn = ComicUI.make_glossy_button("Next Campaign Stage ▶", Color(0.18, 0.66, 0.28, 1.0), Color.WHITE, 17, 16, Vector2(0, 48))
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
	if _sim.is_sandbox:
		_red_count_lbl.text = "PLAYER: %d/%d" % [_sim.red_alive, _sim.red_initial]
		_blue_count_lbl.text = "COMPUTER (AI): %d/%d" % [_sim.blue_alive, _sim.blue_initial]
	else:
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
	var banner_bg: Color = Color(0.32, 0.30, 0.28, 1.0)
	if winner == int(GameState.Team.RED):
		banner_bg = ComicUI.CRIMSON
	elif winner == int(GameState.Team.BLUE):
		banner_bg = Color(0.12, 0.36, 0.80, 1.0)
	_overlay_banner.add_theme_stylebox_override("panel", ComicUI.make_style(banner_bg, ComicUI.GOLD_BORDER, 16, 4, 6, 26, 6))

	# Show live chibi MVP warrior portrait
	for child in _overlay_mvp_slot.get_children():
		child.queue_free()
	var mvp_id: StringName = StringName(result.get("mvp_unit_id", &"infantry"))
	var mvp_team: int = int(result.get("mvp_team", maxi(0, winner)))
	var mvp_def: UnitDefinition = UnitCatalog.get_by_id(mvp_id)
	if mvp_def == null:
		mvp_def = UnitCatalog.get_by_id(&"infantry")
	if mvp_def != null:
		var mvp_wrap: HBoxContainer = HBoxContainer.new()
		mvp_wrap.add_theme_constant_override("separation", 10)
		mvp_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
		var portrait: UnitPortrait = UnitPortrait.new()
		portrait.custom_minimum_size = Vector2(76, 76)
		portrait.setup(mvp_def, mvp_team, false, false)
		mvp_wrap.add_child(portrait)
		var badge_lbl: Label = ComicUI.outlined_label("MVP", 22, Color(1.0, 0.82, 0.16, 1.0), 4)
		mvp_wrap.add_child(badge_lbl)
		_overlay_mvp_slot.add_child(mvp_wrap)

	var coins: int = int(result.get("coins_earned", 0))
	var mvp: String = String(result.get("mvp_unit", "—"))
	var ach_list: Array = result.get("achievements_unlocked", []) as Array
	if not bool(result.get("is_replay", false)) and not ach_list.is_empty():
		AudioManager.play_achievement()
	var extra: String = "\n+%d Coins Earned • MVP: %s (%d DMG)" % [coins, mvp, int(result.get("mvp_damage", 0))]
	if bool(result.get("is_sandbox", false)):
		extra = "\nSandbox (%s • %s) • MVP: %s (%d DMG) • No Campaign Rewards" % [
			SandboxAI.get_difficulty_name(int(result.get("sandbox_difficulty", 0))),
			SandboxAI.format_speed(float(result.get("sandbox_speed", 1.0))),
			mvp,
			int(result.get("mvp_damage", 0)),
		]
	elif bool(result.get("is_replay", false)):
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
