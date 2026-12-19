extends Control
## Upgraded 2D Cartoon Animated Main Menu for Battle Arena Draw.
## Combines:
## - HomeParallaxStage (parallax hills, moving clouds, waving AnimatedSprite2D flags,
##   idle/marching AnimatedSprite2D squads, Skeleton2D+Bone2D champions, CPUParticles2D)
## - Crossed swords emblem with AnimationPlayer metallic sword-shine sweep + sparkles
## - Pulsing PLAY button & staggered bouncing menu buttons driven by Tween animations
## - Full navigation, live coin/battle badges, and UpdateChecker integration

var _coins_label: Label
var _battles_label: Label
var _update_btn: Button
var _play_btn: Button
var _shine_bar: ColorRect
var _hero_anim: AnimationPlayer
var _menu_buttons: Array[Button] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	SaveManager.economy_changed.connect(_on_economy_changed)
	UpdateChecker.update_available.connect(_on_update_available)

	# Full-screen animated cartoon parallax battlefield background
	var stage: HomeParallaxStage = HomeParallaxStage.new()
	add_child(stage)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	var root_col: VBoxContainer = VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 10)
	margin.add_child(root_col)

	root_col.add_child(_build_top_bar())
	root_col.add_child(_build_center_showcase())
	root_col.add_child(_build_bottom_bar())

	_refresh_stats()
	call_deferred("_start_ui_animations")


func _build_top_bar() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)

	var brand_pill: PanelContainer = PanelContainer.new()
	brand_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(1.0, 1.0, 1.0, 0.90), UITheme.BORDER_LIGHT, 20, 2, 4))
	var brand_lbl: Label = Label.new()
	brand_lbl.text = "RED vs BLUE • v%s" % UpdateChecker.APP_VERSION_NAME
	brand_lbl.add_theme_font_size_override("font_size", 13)
	brand_lbl.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	brand_pill.add_child(brand_lbl)
	row.add_child(brand_pill)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	var battles_pill: PanelContainer = PanelContainer.new()
	battles_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(1.0, 1.0, 1.0, 0.90), UITheme.BORDER_LIGHT, 20, 2, 4))
	_battles_label = Label.new()
	_battles_label.add_theme_font_size_override("font_size", 14)
	_battles_label.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	battles_pill.add_child(_battles_label)
	row.add_child(battles_pill)

	var coins_pill: PanelContainer = PanelContainer.new()
	coins_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(1.0, 0.97, 0.86, 0.96), UITheme.ACCENT_GOLD, 20, 2, 4))
	_coins_label = Label.new()
	_coins_label.add_theme_font_size_override("font_size", 15)
	_coins_label.add_theme_color_override("font_color", Color(0.55, 0.34, 0.02, 1.0))
	coins_pill.add_child(_coins_label)
	row.add_child(coins_pill)

	return row


func _build_center_showcase() -> Control:
	# Clean centered floating header + compact action card so the marching armies below stay fully visible!
	var center_col: VBoxContainer = VBoxContainer.new()
	center_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_col.alignment = BoxContainer.ALIGNMENT_BEGIN
	center_col.add_theme_constant_override("separation", 12)

	# Crossed swords emblem with AnimationPlayer metallic shine sweep + sparkles
	var crest_holder: Control = Control.new()
	crest_holder.custom_minimum_size = Vector2(148, 102)
	crest_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	crest_holder.clip_contents = true
	center_col.add_child(crest_holder)

	var swords: TextureRect = TextureRect.new()
	swords.texture = load("res://assets/sprites/crossed_swords.png") as Texture2D
	swords.set_anchors_preset(Control.PRESET_FULL_RECT)
	swords.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	swords.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest_holder.add_child(swords)

	# Angled shine sweep bar driven by AnimationPlayer
	_shine_bar = ColorRect.new()
	_shine_bar.name = "SwordShine"
	_shine_bar.color = Color(1.0, 1.0, 1.0, 0.72)
	_shine_bar.size = Vector2(22.0, 148.0)
	_shine_bar.pivot_offset = Vector2(11.0, 74.0)
	_shine_bar.rotation = 0.48
	_shine_bar.position = Vector2(-50.0, -24.0)
	_shine_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crest_holder.add_child(_shine_bar)

	var spark_tex: Texture2D = load("res://assets/sprites/sparkle_star.png") as Texture2D
	var crest_sparks: CPUParticles2D = CPUParticles2D.new()
	crest_sparks.texture = spark_tex
	crest_sparks.position = Vector2(74.0, 50.0)
	crest_sparks.amount = 6
	crest_sparks.lifetime = 1.6
	crest_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	crest_sparks.emission_rect_extents = Vector2(46.0, 26.0)
	crest_sparks.gravity = Vector2(0.0, -14.0)
	crest_sparks.initial_velocity_min = 6.0
	crest_sparks.initial_velocity_max = 18.0
	crest_sparks.scale_amount_min = 0.25
	crest_sparks.scale_amount_max = 0.58
	crest_sparks.color = Color(1.0, 0.94, 0.60, 0.90)
	crest_holder.add_child(crest_sparks)

	# Build AnimationPlayer for the sword-shine glint sweep
	_hero_anim = AnimationPlayer.new()
	_hero_anim.name = "HeroCrestAnimationPlayer"
	crest_holder.add_child(_hero_anim)
	var shine_anim: Animation = Animation.new()
	shine_anim.length = 2.8
	shine_anim.loop_mode = Animation.LOOP_LINEAR
	var sx_track: int = shine_anim.add_track(Animation.TYPE_VALUE)
	shine_anim.track_set_path(sx_track, NodePath("SwordShine:position"))
	shine_anim.track_insert_key(sx_track, 0.0, Vector2(-54.0, -26.0))
	shine_anim.track_insert_key(sx_track, 0.65, Vector2(182.0, -26.0))
	shine_anim.track_insert_key(sx_track, 2.8, Vector2(182.0, -26.0))
	var sa_track: int = shine_anim.add_track(Animation.TYPE_VALUE)
	shine_anim.track_set_path(sa_track, NodePath("SwordShine:color:a"))
	shine_anim.track_insert_key(sa_track, 0.0, 0.0)
	shine_anim.track_insert_key(sa_track, 0.22, 0.78)
	shine_anim.track_insert_key(sa_track, 0.55, 0.0)
	shine_anim.track_insert_key(sa_track, 2.8, 0.0)
	var lib: AnimationLibrary = AnimationLibrary.new()
	lib.add_animation("sword_shine", shine_anim)
	_hero_anim.add_animation_library("", lib)
	_hero_anim.play("sword_shine")

	# Cartoon title banner with crisp dark outline shadow
	var title: Label = Label.new()
	title.text = "BATTLE ARENA DRAW"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color.WHITE)
	title.add_theme_color_override("font_outline_color", Color(0.10, 0.14, 0.22, 0.96))
	title.add_theme_constant_override("outline_size", 10)
	title.add_theme_color_override("font_shadow_color", Color(0.08, 0.14, 0.24, 0.28))
	title.add_theme_constant_override("shadow_offset_y", 5)
	center_col.add_child(title)

	var subtitle: Label = Label.new()
	subtitle.text = "Draw your squad. Watch the clash!"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color(0.10, 0.15, 0.24, 0.90))
	center_col.add_child(subtitle)

	# Big pulsing PLAY CTA
	_play_btn = Button.new()
	_play_btn.text = "PLAY"
	_play_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_button(_play_btn, UITheme.ACCENT_RED, Color.WHITE, 28, 22, Vector2(260, 68))
	var pstyle: StyleBoxFlat = _play_btn.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
	pstyle.border_color = Color.WHITE
	pstyle.set_border_width_all(4)
	pstyle.shadow_color = Color(0.75, 0.12, 0.12, 0.42)
	pstyle.shadow_size = 12
	pstyle.shadow_offset = Vector2(0, 5)
	_play_btn.add_theme_stylebox_override("normal", pstyle)
	UITheme.attach_tap_feedback(_play_btn)
	_play_btn.pressed.connect(func() -> void:
		AudioManager.play_confirm()
		SceneRouter.go_to(SceneRouter.Screen.MODE_SELECT)
	)
	center_col.add_child(_play_btn)

	# Secondary horizontal pill row keeping the central marching battlefield wide open!
	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	center_col.add_child(btn_row)

	var draw_btn: Button = _make_action_pill("Quick Draw", UITheme.ACCENT_BLUE, func() -> void:
		AudioManager.play_confirm()
		GameState.set_mode(GameState.GameMode.CUSTOM_DUEL)
		SceneRouter.go_to(SceneRouter.Screen.ARMY_EDITOR)
	)
	btn_row.add_child(draw_btn)

	var units_btn: Button = _make_action_pill("Warriors", Color(0.16, 0.22, 0.34, 0.94), func() -> void:
		AudioManager.play_click()
		SceneRouter.go_to(SceneRouter.Screen.UNIT_COLLECTION)
	)
	btn_row.add_child(units_btn)

	var settings_btn: Button = _make_action_pill("Settings", Color(0.16, 0.22, 0.34, 0.94), func() -> void:
		AudioManager.play_click()
		SceneRouter.go_to(SceneRouter.Screen.SETTINGS)
	)
	btn_row.add_child(settings_btn)

	_menu_buttons = [draw_btn, units_btn, settings_btn]
	return center_col


func _make_action_pill(label_text: String, bg: Color, on_press: Callable) -> Button:
	var btn: Button = Button.new()
	btn.text = label_text
	UITheme.style_button(btn, bg, Color.WHITE, 17, 16, Vector2(152, 48))
	var st: StyleBoxFlat = btn.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
	st.border_color = Color(1.0, 1.0, 1.0, 0.85)
	st.set_border_width_all(2)
	btn.add_theme_stylebox_override("normal", st)
	UITheme.attach_tap_feedback(btn)
	btn.pressed.connect(on_press)
	return btn


func _build_bottom_bar() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	_update_btn = Button.new()
	_update_btn.visible = UpdateChecker.has_update()
	UITheme.style_button(_update_btn, UITheme.ACCENT_GOLD, Color.WHITE, 14, 12, Vector2(174, 38))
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
	UITheme.style_secondary_button(results_btn, 14, 12, Vector2(130, 38))
	UITheme.attach_tap_feedback(results_btn)
	results_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		SceneRouter.go_to(SceneRouter.Screen.RESULTS)
	)
	row.add_child(results_btn)

	return row


func _start_ui_animations() -> void:
	# Staggered elastic bounce entrance for secondary buttons
	for i in _menu_buttons.size():
		var b: Button = _menu_buttons[i]
		b.pivot_offset = b.size * 0.5
		b.scale = Vector2(0.4, 0.4)
		b.modulate.a = 0.0
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_property(b, "scale", Vector2.ONE, 0.46).set_delay(0.10 + float(i) * 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "modulate:a", 1.0, 0.25).set_delay(0.10 + float(i) * 0.08)

	# Continuous pulsing PLAY button breathing animation via Tween
	if _play_btn != null:
		_play_btn.pivot_offset = _play_btn.size * 0.5
		_play_btn.scale = Vector2(0.55, 0.55)
		var intro: Tween = create_tween()
		intro.tween_property(_play_btn, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		intro.finished.connect(func() -> void:
			if not is_instance_valid(_play_btn):
				return
			var pulse: Tween = create_tween().set_loops()
			pulse.tween_property(_play_btn, "scale", Vector2(1.07, 1.07), 0.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			pulse.tween_property(_play_btn, "scale", Vector2(0.98, 0.98), 0.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		)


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
