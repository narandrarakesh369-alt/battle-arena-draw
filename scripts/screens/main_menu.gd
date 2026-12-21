extends Control
## Target-faithful 2D cartoon animated Main Menu for Battle Arena Draw.
## Matches the vibrant cliff-castle composition:
## - Top-left: Player avatar medallion + Lv. + XP bar
## - Top-right: Gold Coins pill (+), Purple Gems pill (+), round Settings gear
## - Center-top: Red/Blue paint slash logo with crossed swords (animated shine!),
##   "BATTLE ARENA DRAW" + chunky yellow pencil & ink squiggle
## - Center stack: Big pulsing golden "Play" pill + 4 parchment pills:
##   Campaign, Sandbox, My Armies, Collection
## - Bottom-left: Daily Reward (! badge), Achievements, Leaderboard
## - Bottom-right: How to Play (+ update pill when a newer Vercel version exists)

var _coins_label: Label
var _gems_label: Label
var _level_label: Label
var _xp_fill: ColorRect
var _daily_badge: Control
var _update_btn: Button
var _play_btn: Button
var _menu_buttons: Array[Button] = []
var _logo_anim: AnimationPlayer
var _modal_layer: Control
var _modal_title: Label
var _modal_body: Label
var _modal_action_btn: Button
var _update_modal: UpdateModal


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	SaveManager.economy_changed.connect(func(_c: int) -> void: _refresh_hud())
	UpdateChecker.update_available.connect(_on_update_available)

	add_child(HomeParallaxStage.new())

	_build_top_bar()
	_build_center_logo_and_buttons()
	_build_bottom_bar()
	_build_info_modal()
	_update_modal = UpdateModal.new()
	add_child(_update_modal)

	_refresh_hud()
	AudioManager.stop_ambience()
	AudioManager.play_music(&"main_menu")
	if UpdateChecker.should_auto_show_popup():
		call_deferred("_show_pending_update")
	call_deferred("_start_ui_animations")


func _exit_tree() -> void:
	if UpdateChecker.update_available.is_connected(_on_update_available):
		UpdateChecker.update_available.disconnect(_on_update_available)


func on_back_requested() -> bool:
	if _update_modal != null and _update_modal.visible:
		AudioManager.play_back()
		UpdateChecker.dismiss_popup()
		_update_modal.visible = false
		return true
	if _modal_layer != null and _modal_layer.visible:
		AudioManager.play_back()
		_modal_layer.visible = false
		return true
	return false


func _build_top_bar() -> void:
	var top: HBoxContainer = HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 18.0
	top.offset_right = -18.0
	top.offset_top = 14.0
	top.offset_bottom = 78.0
	top.add_theme_constant_override("separation", 12)
	add_child(top)

	# Top-left: Player avatar + Lv. + XP bar
	var player_group: Control = Control.new()
	player_group.custom_minimum_size = Vector2(280, 64)
	top.add_child(player_group)

	var bar_bg: Panel = Panel.new()
	bar_bg.position = Vector2(36.0, 10.0)
	bar_bg.size = Vector2(236.0, 44.0)
	var bsb: StyleBoxFlat = StyleBoxFlat.new()
	bsb.bg_color = Color(0.16, 0.21, 0.30, 0.94)
	bsb.border_color = Color(0.08, 0.10, 0.14, 1.0)
	bsb.set_border_width_all(3)
	bsb.set_corner_radius_all(18)
	bar_bg.add_theme_stylebox_override("panel", bsb)
	player_group.add_child(bar_bg)

	var p_name: Label = Label.new()
	p_name.text = "Player"
	p_name.position = Vector2(40.0, 3.0)
	p_name.add_theme_font_size_override("font_size", 16)
	p_name.add_theme_color_override("font_color", Color.WHITE)
	bar_bg.add_child(p_name)

	_level_label = Label.new()
	_level_label.text = "Lv. 1"
	_level_label.position = Vector2(40.0, 22.0)
	_level_label.add_theme_font_size_override("font_size", 12)
	_level_label.add_theme_color_override("font_color", Color(0.90, 0.93, 0.98, 1.0))
	bar_bg.add_child(_level_label)

	var xp_track: Panel = Panel.new()
	xp_track.position = Vector2(84.0, 25.0)
	xp_track.size = Vector2(132.0, 11.0)
	var xts: StyleBoxFlat = StyleBoxFlat.new()
	xts.bg_color = Color(0.09, 0.11, 0.16, 0.92)
	xts.set_corner_radius_all(5)
	xp_track.add_theme_stylebox_override("panel", xts)
	bar_bg.add_child(xp_track)

	_xp_fill = ColorRect.new()
	_xp_fill.color = Color(0.98, 0.78, 0.14, 1.0)
	_xp_fill.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_xp_fill.anchor_right = 0.35
	_xp_fill.offset_left = 2.0
	_xp_fill.offset_top = 2.0
	_xp_fill.offset_bottom = -2.0
	_xp_fill.offset_right = -2.0
	xp_track.add_child(_xp_fill)

	var avatar: TextureRect = TextureRect.new()
	avatar.texture = load("res://assets/sprites/icon_spartan.png") as Texture2D
	avatar.position = Vector2(0.0, 0.0)
	avatar.size = Vector2(64.0, 64.0)
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	player_group.add_child(avatar)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)

	# Coins pill + green '+'
	var coin_pill: Control = _make_currency_pill("res://assets/sprites/icon_coin.png", func() -> void:
		AudioManager.play_click()
		_open_daily_reward_modal()
	)
	_coins_label = coin_pill.get_meta("label") as Label
	top.add_child(coin_pill)

	# Gems pill + green '+'
	var gem_pill: Control = _make_currency_pill("res://assets/sprites/icon_gem.png", func() -> void:
		AudioManager.play_click()
		_open_daily_reward_modal()
	)
	_gems_label = gem_pill.get_meta("label") as Label
	top.add_child(gem_pill)

	# Circular dark Settings button
	var gear_btn: Button = Button.new()
	gear_btn.custom_minimum_size = Vector2(54, 54)
	gear_btn.focus_mode = Control.FOCUS_NONE
	var gsb: StyleBoxFlat = StyleBoxFlat.new()
	gsb.bg_color = Color(0.14, 0.19, 0.27, 0.96)
	gsb.border_color = Color(0.06, 0.08, 0.12, 1.0)
	gsb.set_border_width_all(3)
	gsb.set_corner_radius_all(27)
	gear_btn.add_theme_stylebox_override("normal", gsb)
	gear_btn.add_theme_stylebox_override("hover", gsb)
	gear_btn.add_theme_stylebox_override("pressed", gsb)
	var gico: TextureRect = TextureRect.new()
	gico.texture = load("res://assets/sprites/icon_gear.png") as Texture2D
	gico.set_anchors_preset(Control.PRESET_CENTER)
	gico.offset_left = -16.0
	gico.offset_top = -16.0
	gico.offset_right = 16.0
	gico.offset_bottom = 16.0
	gico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gear_btn.add_child(gico)
	UITheme.attach_tap_feedback(gear_btn)
	gear_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		SceneRouter.go_to(SceneRouter.Screen.SETTINGS)
	)
	top.add_child(gear_btn)


func _make_currency_pill(icon_path: String, on_plus: Callable) -> Control:
	var holder: Control = Control.new()
	holder.custom_minimum_size = Vector2(154, 54)

	var bg: Panel = Panel.new()
	bg.position = Vector2(18.0, 9.0)
	bg.size = Vector2(132.0, 36.0)
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.19, 0.27, 0.94)
	sb.border_color = Color(0.06, 0.08, 0.12, 1.0)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(18)
	bg.add_theme_stylebox_override("panel", sb)
	holder.add_child(bg)

	var lbl: Label = Label.new()
	lbl.position = Vector2(30.0, 4.0)
	lbl.size = Vector2(72.0, 28.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	bg.add_child(lbl)

	var plus_btn: Button = Button.new()
	plus_btn.text = "+"
	plus_btn.position = Vector2(101.0, 4.0)
	plus_btn.size = Vector2(28.0, 28.0)
	plus_btn.focus_mode = Control.FOCUS_NONE
	var psb: StyleBoxFlat = StyleBoxFlat.new()
	psb.bg_color = Color(0.32, 0.80, 0.20, 1.0)
	psb.border_color = Color(0.10, 0.24, 0.08, 1.0)
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(8)
	plus_btn.add_theme_stylebox_override("normal", psb)
	plus_btn.add_theme_stylebox_override("hover", psb)
	plus_btn.add_theme_stylebox_override("pressed", psb)
	plus_btn.add_theme_font_size_override("font_size", 18)
	plus_btn.add_theme_color_override("font_color", Color(0.08, 0.16, 0.06, 1.0))
	plus_btn.pressed.connect(on_plus)
	bg.add_child(plus_btn)

	var ico: TextureRect = TextureRect.new()
	ico.texture = load(icon_path) as Texture2D
	ico.position = Vector2(0.0, 6.0)
	ico.size = Vector2(42.0, 42.0)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(ico)

	holder.set_meta("label", lbl)
	return holder


func _build_center_logo_and_buttons() -> void:
	var center: VBoxContainer = VBoxContainer.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.offset_left = -220.0
	center.offset_right = 220.0
	center.offset_top = -346.0
	center.offset_bottom = 290.0
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 10)
	add_child(center)

	# --- Title Logo Block (Red/Blue brush slash + swords + bold comic text + pencil) ---
	var logo: Control = Control.new()
	logo.custom_minimum_size = Vector2(420, 232)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	center.add_child(logo)

	var slash: TextureRect = TextureRect.new()
	slash.texture = load("res://assets/sprites/title_slash.png") as Texture2D
	slash.position = Vector2(-10.0, 8.0)
	slash.size = Vector2(440.0, 206.0)
	slash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	slash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.add_child(slash)

	# Crossed swords framing the logo (wide span so both blades clearly flank BATTLE)
	var swords_wrap: Control = Control.new()
	swords_wrap.name = "Control"
	swords_wrap.position = Vector2(-24.0, -26.0)
	swords_wrap.size = Vector2(468.0, 204.0)
	swords_wrap.clip_contents = true
	logo.add_child(swords_wrap)

	var swords: TextureRect = TextureRect.new()
	swords.texture = load("res://assets/sprites/crossed_swords.png") as Texture2D
	swords.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	swords.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	swords.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	swords_wrap.add_child(swords)

	# Angled shine sweep bar driven by AnimationPlayer (fades cleanly to zero outside sweep!)
	var shine: ColorRect = ColorRect.new()
	shine.name = "LogoShine"
	shine.color = Color(1.0, 1.0, 1.0, 0.0)
	shine.size = Vector2(20.0, 160.0)
	shine.pivot_offset = Vector2(10.0, 80.0)
	shine.rotation = 0.45
	shine.position = Vector2(-40.0, 0.0)
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	swords_wrap.add_child(shine)

	var crest_sparks: CPUParticles2D = CPUParticles2D.new()
	crest_sparks.texture = load("res://assets/sprites/sparkle_star.png") as Texture2D
	crest_sparks.position = Vector2(210.0, 74.0)
	crest_sparks.amount = 8
	crest_sparks.lifetime = 1.6
	crest_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	crest_sparks.emission_rect_extents = Vector2(120.0, 44.0)
	crest_sparks.gravity = Vector2(0.0, -14.0)
	crest_sparks.initial_velocity_min = 6.0
	crest_sparks.initial_velocity_max = 18.0
	crest_sparks.scale_amount_min = 0.25
	crest_sparks.scale_amount_max = 0.56
	crest_sparks.color = Color(1.0, 0.94, 0.58, 0.92)
	logo.add_child(crest_sparks)

	var battle_lbl: Label = _comic_title_label("BATTLE", 54, Color.WHITE, 12)
	battle_lbl.position = Vector2(0.0, 18.0)
	battle_lbl.size = Vector2(420.0, 62.0)
	logo.add_child(battle_lbl)

	var arena_lbl: Label = _comic_title_label("ARENA", 50, Color.WHITE, 12)
	arena_lbl.position = Vector2(0.0, 68.0)
	arena_lbl.size = Vector2(420.0, 58.0)
	logo.add_child(arena_lbl)

	var draw_lbl: Label = _comic_title_label("DRAW", 72, Color(1.0, 0.80, 0.12, 1.0), 14)
	draw_lbl.position = Vector2(-14.0, 118.0)
	draw_lbl.size = Vector2(360.0, 82.0)
	draw_lbl.rotation = -0.045
	logo.add_child(draw_lbl)

	# Drawn ink squiggle underline
	var squiggle: Line2D = Line2D.new()
	squiggle.points = PackedVector2Array([
		Vector2(150.0, 210.0), Vector2(174.0, 204.0), Vector2(198.0, 214.0),
		Vector2(228.0, 206.0), Vector2(256.0, 216.0), Vector2(278.0, 208.0),
	])
	squiggle.width = 5.5
	squiggle.default_color = Color(0.08, 0.10, 0.14, 0.96)
	squiggle.begin_cap_mode = Line2D.LINE_CAP_ROUND
	squiggle.end_cap_mode = Line2D.LINE_CAP_ROUND
	logo.add_child(squiggle)

	var pencil: TextureRect = TextureRect.new()
	pencil.name = "LogoPencil"
	pencil.texture = load("res://assets/sprites/icon_pencil.png") as Texture2D
	pencil.position = Vector2(272.0, 140.0)
	pencil.size = Vector2(88.0, 88.0)
	pencil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pencil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.add_child(pencil)

	# AnimationPlayer driving sword shine sweep + playful pencil wiggle
	_logo_anim = AnimationPlayer.new()
	_logo_anim.name = "LogoAnimationPlayer"
	logo.add_child(_logo_anim)
	var a: Animation = Animation.new()
	a.length = 3.0
	a.loop_mode = Animation.LOOP_LINEAR
	var t_pos: int = a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(t_pos, NodePath("Control/LogoShine:position"))
	a.track_insert_key(t_pos, 0.0, Vector2(-40.0, 0.0))
	a.track_insert_key(t_pos, 0.65, Vector2(380.0, 0.0))
	a.track_insert_key(t_pos, 3.0, Vector2(380.0, 0.0))
	var t_alpha: int = a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(t_alpha, NodePath("Control/LogoShine:color:a"))
	a.track_insert_key(t_alpha, 0.0, 0.0)
	a.track_insert_key(t_alpha, 0.22, 0.72)
	a.track_insert_key(t_alpha, 0.55, 0.0)
	a.track_insert_key(t_alpha, 3.0, 0.0)
	var t_pen: int = a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(t_pen, NodePath("LogoPencil:rotation"))
	a.track_insert_key(t_pen, 0.0, -0.04)
	a.track_insert_key(t_pen, 0.35, 0.09)
	a.track_insert_key(t_pen, 0.70, -0.04)
	a.track_insert_key(t_pen, 3.0, -0.04)
	swords_wrap.name = "Control"
	var lib: AnimationLibrary = AnimationLibrary.new()
	lib.add_animation("logo_fx", a)
	_logo_anim.add_animation_library("", lib)
	_logo_anim.play("logo_fx")

	# --- Big Golden-Yellow Pulsing "Play" Pill Button ---
	_play_btn = Button.new()
	_play_btn.text = "  ▶  Play"
	_play_btn.custom_minimum_size = Vector2(342, 74)
	_play_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_play_btn.focus_mode = Control.FOCUS_NONE
	_play_btn.add_theme_font_size_override("font_size", 36)
	_play_btn.add_theme_color_override("font_color", Color(0.10, 0.11, 0.14, 1.0))
	_play_btn.add_theme_color_override("font_hover_color", Color(0.06, 0.07, 0.10, 1.0))
	_play_btn.add_theme_color_override("font_pressed_color", Color(0.06, 0.07, 0.10, 1.0))
	var play_sb: StyleBoxFlat = _pill_style(Color(1.0, 0.84, 0.12, 1.0), Color(0.10, 0.11, 0.15, 1.0), 37, 4, 8)
	var play_hover: StyleBoxFlat = play_sb.duplicate() as StyleBoxFlat
	play_hover.bg_color = Color(1.0, 0.89, 0.24, 1.0)
	var play_press: StyleBoxFlat = play_sb.duplicate() as StyleBoxFlat
	play_press.bg_color = Color(0.95, 0.72, 0.06, 1.0)
	_play_btn.add_theme_stylebox_override("normal", play_sb)
	_play_btn.add_theme_stylebox_override("hover", play_hover)
	_play_btn.add_theme_stylebox_override("pressed", play_press)
	UITheme.attach_tap_feedback(_play_btn)
	_play_btn.pressed.connect(func() -> void:
		AudioManager.play_confirm()
		SceneRouter.go_to(SceneRouter.Screen.MODE_SELECT)
	)
	center.add_child(_play_btn)

	# --- 4 Parchment Menu Pill Buttons (matching mockup verbatim) ---
	var b_camp: Button = _make_parchment_btn("Campaign", "res://assets/sprites/menu_swords.png", func() -> void:
		AudioManager.play_confirm()
		GameState.set_mode(GameState.GameMode.CAMPAIGN)
		SceneRouter.go_to(SceneRouter.Screen.MODE_SELECT)
	)
	var b_sand: Button = _make_parchment_btn("Sandbox", "res://assets/sprites/menu_flask.png", func() -> void:
		AudioManager.play_confirm()
		GameState.set_mode(GameState.GameMode.SANDBOX)
		GameState.clear_draft()
		SceneRouter.go_to(SceneRouter.Screen.ARMY_EDITOR)
	)
	var b_armies: Button = _make_parchment_btn("My Armies", "res://assets/sprites/menu_helmet.png", func() -> void:
		AudioManager.play_click()
		GameState.set_mode(GameState.GameMode.CUSTOM_DUEL)
		SceneRouter.go_to(SceneRouter.Screen.ARMY_EDITOR)
	)
	var b_col: Button = _make_parchment_btn("Collection", "res://assets/sprites/menu_crown.png", func() -> void:
		AudioManager.play_click()
		SceneRouter.go_to(SceneRouter.Screen.UNIT_COLLECTION)
	)

	_menu_buttons = [b_camp, b_sand, b_armies, b_col]
	for b in _menu_buttons:
		center.add_child(b)


func _make_parchment_btn(label_text: String, icon_path: String, on_press: Callable) -> Button:
	var btn: Button = Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(316, 52)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 22)
	btn.add_theme_color_override("font_color", Color(0.10, 0.11, 0.14, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(0.06, 0.07, 0.10, 1.0))
	btn.add_theme_color_override("font_pressed_color", Color(0.06, 0.07, 0.10, 1.0))

	var sb: StyleBoxFlat = _pill_style(Color(0.93, 0.89, 0.83, 0.96), Color(0.12, 0.13, 0.16, 1.0), 26, 3, 5)
	var hover: StyleBoxFlat = sb.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.98, 0.95, 0.90, 0.98)
	var pressed: StyleBoxFlat = sb.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.84, 0.79, 0.72, 0.98)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)

	var ico: TextureRect = TextureRect.new()
	ico.texture = load(icon_path) as Texture2D
	ico.position = Vector2(32.0, 12.0)
	ico.size = Vector2(28.0, 28.0)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(ico)

	UITheme.attach_tap_feedback(btn)
	btn.pressed.connect(on_press)
	return btn


func _build_bottom_bar() -> void:
	var left: HBoxContainer = HBoxContainer.new()
	left.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	left.offset_left = 18.0
	left.offset_right = 380.0
	left.offset_top = -96.0
	left.offset_bottom = -14.0
	left.add_theme_constant_override("separation", 10)
	add_child(left)

	var daily_btn: Control = _make_bottom_badge("Daily Reward", "res://assets/sprites/icon_gift.png", _open_daily_reward_modal)
	# Red '!' notification dot when unclaimed today
	_daily_badge = Panel.new()
	_daily_badge.position = Vector2(72.0, 2.0)
	_daily_badge.size = Vector2(22.0, 22.0)
	var rds: StyleBoxFlat = StyleBoxFlat.new()
	rds.bg_color = Color(0.92, 0.18, 0.18, 1.0)
	rds.border_color = Color.WHITE
	rds.set_border_width_all(2)
	rds.set_corner_radius_all(11)
	_daily_badge.add_theme_stylebox_override("panel", rds)
	var excl: Label = Label.new()
	excl.text = "!"
	excl.set_anchors_preset(Control.PRESET_FULL_RECT)
	excl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	excl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	excl.add_theme_font_size_override("font_size", 14)
	excl.add_theme_color_override("font_color", Color.WHITE)
	_daily_badge.add_child(excl)
	daily_btn.add_child(_daily_badge)
	left.add_child(daily_btn)

	left.add_child(_make_bottom_badge("Achievements", "res://assets/sprites/icon_trophy.png", func() -> void:
		AudioManager.play_click()
		SceneRouter.go_to(SceneRouter.Screen.RESULTS)
	))
	left.add_child(_make_bottom_badge("Leaderboard", "res://assets/sprites/icon_podium.png", _open_leaderboard_modal))

	var right: HBoxContainer = HBoxContainer.new()
	right.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	right.offset_left = -290.0
	right.offset_right = -18.0
	right.offset_top = -94.0
	right.offset_bottom = -14.0
	right.alignment = BoxContainer.ALIGNMENT_END
	right.add_theme_constant_override("separation", 10)
	add_child(right)

	_update_btn = Button.new()
	_update_btn.visible = UpdateChecker.has_update()
	_update_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.style_button(_update_btn, UITheme.ACCENT_GOLD, Color.WHITE, 14, 14, Vector2(150, 42))
	UITheme.attach_tap_feedback(_update_btn)
	_update_btn.pressed.connect(func() -> void:
		AudioManager.play_confirm()
		if _update_modal != null and UpdateChecker.has_update():
			_update_modal.show_update(UpdateChecker.latest_info)
		else:
			UpdateChecker.open_download_url()
	)
	right.add_child(_update_btn)

	right.add_child(_make_bottom_badge("How to Play", "res://assets/sprites/icon_help.png", _open_how_to_play_modal))


func _make_bottom_badge(caption: String, icon_path: String, on_press: Callable) -> Control:
	var holder: Control = Control.new()
	holder.custom_minimum_size = Vector2(104, 82)

	var btn: Button = Button.new()
	btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn.focus_mode = Control.FOCUS_NONE
	var sb: StyleBoxFlat = _pill_style(Color(0.11, 0.15, 0.22, 0.90), Color(0.05, 0.07, 0.11, 1.0), 18, 2, 4)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	UITheme.attach_tap_feedback(btn)
	btn.pressed.connect(on_press)
	holder.add_child(btn)

	var ico: TextureRect = TextureRect.new()
	ico.texture = load(icon_path) as Texture2D
	ico.position = Vector2(28.0, 6.0)
	ico.size = Vector2(48.0, 48.0)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(ico)

	var lbl: Label = Label.new()
	lbl.text = caption
	lbl.position = Vector2(4.0, 56.0)
	lbl.size = Vector2(96.0, 22.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(lbl)

	return holder


func _build_info_modal() -> void:
	_modal_layer = ColorRect.new()
	_modal_layer.color = Color(0.06, 0.10, 0.18, 0.55)
	_modal_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_layer.visible = false
	add_child(_modal_layer)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.name = "ModalCard"
	card.custom_minimum_size = Vector2(520, 0)
	card.add_theme_stylebox_override("panel", ComicUI.make_style(ComicUI.PARCHMENT, ComicUI.GOLD_BORDER, 24, 5, 16, 22, 16))
	center.add_child(card)

	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)

	var title_rib: PanelContainer = ComicUI.make_ribbon_banner("Local Battle Records", ComicUI.CRIMSON, 320.0, 24)
	title_rib.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(title_rib)
	_modal_title = title_rib.get_child(0) as Label

	var body_panel: PanelContainer = PanelContainer.new()
	body_panel.add_theme_stylebox_override("panel", ComicUI.make_style(ComicUI.PARCHMENT_ROW, Color(0.76, 0.62, 0.40, 1.0), 14, 2, 0, 18, 12))
	col.add_child(body_panel)

	_modal_body = Label.new()
	_modal_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_modal_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_body.add_theme_font_size_override("font_size", 16)
	_modal_body.add_theme_color_override("font_color", ComicUI.BROWN_TEXT)
	body_panel.add_child(_modal_body)

	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	col.add_child(row)

	_modal_action_btn = ComicUI.make_glossy_button("Claim Gift!", ComicUI.GOLD_BORDER, ComicUI.INK, 18, 22, Vector2(180, 48))
	_modal_action_btn.visible = false
	row.add_child(_modal_action_btn)

	var close_btn: Button = ComicUI.make_glossy_button("Close", ComicUI.GOLD_BORDER, ComicUI.INK, 18, 22, Vector2(160, 48))
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_back()
		_modal_layer.visible = false
	)
	row.add_child(close_btn)


func _open_daily_reward_modal() -> void:
	_modal_title.text = "Daily Reward"
	for c in _modal_action_btn.pressed.get_connections():
		_modal_action_btn.pressed.disconnect(c["callable"] as Callable)
	if SaveManager.can_claim_daily_reward():
		_modal_body.text = "Welcome back, Commander!\nClaim today's bonus gift:\n+100 Coins  •  +10 Gems"
		_modal_action_btn.text = "Claim Gift!"
		_modal_action_btn.visible = true
		_modal_action_btn.pressed.connect(func() -> void:
			var gift: Dictionary = SaveManager.claim_daily_reward()
			if bool(gift.get("claimed", false)):
				AudioManager.play_coins_big()
				_modal_body.text = "Claimed +%d Coins and +%d Gems!\nCome back tomorrow for your next reward." % [int(gift["coins"]), int(gift["gems"])]
				_modal_action_btn.visible = false
				_refresh_hud()
		)
	else:
		_modal_body.text = "Today's reward has already been claimed.\nPlay Campaign or Custom Battles to earn more coins!"
		_modal_action_btn.visible = false
	_modal_layer.visible = true
	AudioManager.play_popup_open()
	_pop_modal_card()


func _open_leaderboard_modal() -> void:
	AudioManager.play_click()
	_modal_title.text = "Local Battle Records"
	_modal_action_btn.visible = false
	_modal_body.text = "Player Level: Lv. %d\nBattles Played: %d\nRed Wins: %d  •  Blue Wins: %d\nTotal Units Defeated: %d\nHighest Campaign Stage: %d / %d\n\n(Offline local stats — online leaderboard coming later!)" % [
		SaveManager.get_player_level(),
		SaveManager.get_stat("battles_played"),
		SaveManager.get_stat("red_wins"),
		SaveManager.get_stat("blue_wins"),
		SaveManager.get_stat("total_units_defeated"),
		int(SaveManager.data.get("campaign_unlocked_level", 1)),
		CampaignPresets.get_campaign_stage_count(),
	]
	_modal_layer.visible = true
	AudioManager.play_popup_open()
	_pop_modal_card()


func _open_how_to_play_modal() -> void:
	AudioManager.play_click()
	_modal_title.text = "How to Play"
	_modal_action_btn.visible = false
	_modal_body.text = "1. Pick a mode (Play, Campaign, or Sandbox).\n2. Select a warrior portrait at the bottom.\n3. Draw with your finger on the battlefield to spawn Red (left) and Blue (right) armies.\n4. Use Brush Size, Eraser, Undo/Redo, and Save/Load to craft formations.\n5. Press START to watch the automatic clash with battle sounds & speed controls!"
	_modal_layer.visible = true
	AudioManager.play_popup_open()
	_pop_modal_card()


func _pop_modal_card() -> void:
	var card: Control = _modal_layer.find_child("ModalCard", true, false) as Control
	if card != null:
		card.pivot_offset = card.size * 0.5
		Tweens2D.add_appear(create_tween(), card, {"default_scale": Vector2.ONE, "duration": 0.48})


func _comic_title_label(txt: String, font_size: int, fill: Color, outline: int) -> Label:
	var lbl: Label = Label.new()
	lbl.text = txt
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", fill)
	lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.09, 0.13, 1.0))
	lbl.add_theme_constant_override("outline_size", outline)
	lbl.add_theme_color_override("font_shadow_color", Color(0.06, 0.08, 0.12, 0.45))
	lbl.add_theme_constant_override("shadow_offset_y", 5)
	return lbl


func _pill_style(bg: Color, border: Color, radius: int, bw: int, shadow: int) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	if shadow > 0:
		sb.shadow_color = Color(0.06, 0.09, 0.15, 0.28)
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(0, 4)
	return sb


func _format_num(n: int) -> String:
	var s: String = str(n)
	if s.length() <= 3:
		return s
	return s.substr(0, s.length() - 3) + "," + s.substr(s.length() - 3)


func _start_ui_animations() -> void:
	for i in _menu_buttons.size():
		var b: Button = _menu_buttons[i]
		b.pivot_offset = b.size * 0.5
		b.scale = Vector2(0.55, 0.55)
		b.modulate.a = 0.0
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_property(b, "scale", Vector2.ONE, 0.42).set_delay(0.08 + float(i) * 0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "modulate:a", 1.0, 0.22).set_delay(0.08 + float(i) * 0.06)

	if _play_btn != null:
		_play_btn.pivot_offset = _play_btn.size * 0.5
		_play_btn.scale = Vector2.ONE
		var intro: Tween = create_tween()
		Tweens2D.add_appear(intro, _play_btn, {"default_scale": Vector2.ONE, "duration": 0.45})
		intro.finished.connect(func() -> void:
			if not is_instance_valid(_play_btn):
				return
			var pulse: Tween = create_tween().set_loops()
			Tweens2D.add_pulse(pulse, _play_btn, {"amount": 1.07, "duration": 1.4})
		)


func _refresh_hud() -> void:
	_coins_label.text = _format_num(SaveManager.get_coins())
	_gems_label.text = _format_num(SaveManager.get_gems())
	_level_label.text = "Lv. %d" % SaveManager.get_player_level()
	_xp_fill.anchor_right = maxf(0.18, SaveManager.get_player_xp_ratio())
	if _daily_badge != null:
		_daily_badge.visible = SaveManager.can_claim_daily_reward()


func _show_pending_update() -> void:
	if _update_modal != null and UpdateChecker.should_auto_show_popup():
		_on_update_available(UpdateChecker.latest_info)


func _on_update_available(info: Dictionary) -> void:
	if _update_btn != null:
		_update_btn.text = "Update v%s ↓" % String(info.get("version_name", ""))
		_update_btn.visible = true
	if _update_modal != null and UpdateChecker.should_auto_show_popup():
		_update_modal.show_update(info)
