extends Control
## Illustrated Game Mode Selection screen matching the gold-framed comic card mockup.
## Features cliff-castle backdrop, flanking Red & Blue Commanders, crimson/gold
## "Choose Game Mode" banner, 2x2 illustrated cards with glossy pill CTAs,
## Tween entrance animations, and the interactive Campaign Stage Picker modal.

var _stage_modal: Control
var _stage_list: VBoxContainer
var _cards: Array[Control] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_build_backdrop()
	_build_flanking_commanders()
	_build_header()
	_build_cards_grid()
	_build_campaign_modal()
	call_deferred("_play_entrance_tweens")


func on_back_requested() -> bool:
	if _stage_modal != null and _stage_modal.visible:
		AudioManager.play_back()
		_stage_modal.visible = false
		return true
	return false


func _build_backdrop() -> void:
	var bg: TextureRect = TextureRect.new()
	bg.texture = load("res://assets/sprites/home_bg_valley.jpg") as Texture2D
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# Gentle sunlit wash so gold-framed cards pop sharply
	var tint: ColorRect = ColorRect.new()
	tint.color = Color(0.95, 0.97, 1.0, 0.14)
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tint)

	var sparks: CPUParticles2D = CPUParticles2D.new()
	sparks.texture = load("res://assets/sprites/sparkle_star.png") as Texture2D
	sparks.position = Vector2(640.0, 120.0)
	sparks.amount = 10
	sparks.lifetime = 3.2
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparks.emission_rect_extents = Vector2(580.0, 90.0)
	sparks.gravity = Vector2(0.0, -5.0)
	sparks.initial_velocity_min = 6.0
	sparks.initial_velocity_max = 16.0
	sparks.scale_amount_min = 0.22
	sparks.scale_amount_max = 0.48
	sparks.color = Color(1.0, 0.95, 0.68, 0.72)
	add_child(sparks)


func _build_flanking_commanders() -> void:
	var left_cmd: TextureRect = TextureRect.new()
	left_cmd.texture = UnitRenderer.get_unit_texture(&"commander", 0)
	left_cmd.position = Vector2(-14.0, 74.0)
	left_cmd.size = Vector2(204.0, 204.0)
	left_cmd.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	left_cmd.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	left_cmd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(left_cmd)

	var right_cmd: TextureRect = TextureRect.new()
	right_cmd.texture = UnitRenderer.get_unit_texture(&"commander", 1)
	right_cmd.flip_h = true
	right_cmd.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right_cmd.offset_left = -190.0
	right_cmd.offset_right = 14.0
	right_cmd.offset_top = 74.0
	right_cmd.offset_bottom = 278.0
	right_cmd.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	right_cmd.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	right_cmd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(right_cmd)

	# Gentle heroic breathing float via Tween
	var tw: Tween = create_tween().set_loops().set_parallel(true)
	tw.tween_property(left_cmd, "position:y", 66.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.chain().tween_property(left_cmd, "position:y", 74.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var tw2: Tween = create_tween().set_loops()
	tw2.tween_property(right_cmd, "offset_top", 66.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw2.tween_property(right_cmd, "offset_top", 74.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _build_header() -> void:
	# Top-left warm parchment Back button
	var back_btn: Button = Button.new()
	back_btn.text = "← Back"
	back_btn.position = Vector2(20.0, 18.0)
	back_btn.custom_minimum_size = Vector2(118, 44)
	back_btn.focus_mode = Control.FOCUS_NONE
	back_btn.add_theme_font_size_override("font_size", 18)
	back_btn.add_theme_color_override("font_color", Color(0.14, 0.12, 0.10, 1.0))
	var bsb: StyleBoxFlat = _flat_style(Color(0.92, 0.87, 0.78, 0.96), Color(0.16, 0.13, 0.10, 1.0), 12, 3, 4)
	back_btn.add_theme_stylebox_override("normal", bsb)
	back_btn.add_theme_stylebox_override("hover", bsb)
	back_btn.add_theme_stylebox_override("pressed", bsb)
	UITheme.attach_tap_feedback(back_btn)
	back_btn.pressed.connect(func() -> void: SceneRouter.go_back())
	add_child(back_btn)

	# Compact centered logo + crimson gold-trimmed banner + parchment subtitle
	var head: Control = Control.new()
	head.set_anchors_preset(Control.PRESET_CENTER_TOP)
	head.offset_left = -330.0
	head.offset_right = 330.0
	head.offset_top = 4.0
	head.offset_bottom = 200.0
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(head)

	var slash: TextureRect = TextureRect.new()
	slash.texture = load("res://assets/sprites/title_slash.png") as Texture2D
	slash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	slash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	slash.anchor_left = 0.5
	slash.anchor_right = 0.5
	slash.offset_left = -140.0
	slash.offset_right = 140.0
	slash.offset_top = 0.0
	slash.offset_bottom = 104.0
	head.add_child(slash)

	var swords: TextureRect = TextureRect.new()
	swords.texture = load("res://assets/sprites/crossed_swords.png") as Texture2D
	swords.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	swords.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	swords.anchor_left = 0.5
	swords.anchor_right = 0.5
	swords.offset_left = -134.0
	swords.offset_right = 134.0
	swords.offset_top = -10.0
	swords.offset_bottom = 104.0
	head.add_child(swords)

	var l_battle: Label = _outlined_lbl("BATTLE", 28, Color.WHITE, 7)
	l_battle.position = Vector2(190.0, 4.0)
	l_battle.size = Vector2(280.0, 32.0)
	head.add_child(l_battle)

	var l_arena: Label = _outlined_lbl("ARENA", 26, Color.WHITE, 7)
	l_arena.position = Vector2(190.0, 30.0)
	l_arena.size = Vector2(280.0, 30.0)
	head.add_child(l_arena)

	var l_draw: Label = _outlined_lbl("DRAW", 38, Color(1.0, 0.80, 0.12, 1.0), 8)
	l_draw.position = Vector2(190.0, 56.0)
	l_draw.size = Vector2(280.0, 44.0)
	head.add_child(l_draw)

	# Crimson gold-bordered "Choose Game Mode" ribbon
	var ribbon: Panel = Panel.new()
	ribbon.position = Vector2(110.0, 102.0)
	ribbon.size = Vector2(440.0, 54.0)
	ribbon.add_theme_stylebox_override("panel", _flat_style(Color(0.56, 0.08, 0.08, 0.98), Color(0.95, 0.74, 0.18, 1.0), 14, 4, 8))
	head.add_child(ribbon)

	var r_lbl: Label = _outlined_lbl("Choose Game Mode", 30, Color(1.0, 0.97, 0.90, 1.0), 4)
	r_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ribbon.add_child(r_lbl)

	# Subtitle parchment strip
	var sub_bg: Panel = Panel.new()
	sub_bg.position = Vector2(126.0, 159.0)
	sub_bg.size = Vector2(408.0, 32.0)
	sub_bg.add_theme_stylebox_override("panel", _flat_style(Color(0.96, 0.93, 0.86, 0.95), Color(0.24, 0.20, 0.16, 0.90), 8, 2, 3))
	head.add_child(sub_bg)

	var sub_lbl: Label = Label.new()
	sub_lbl.text = "Select how you want to set up and command your armies."
	sub_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 14)
	sub_lbl.add_theme_color_override("font_color", Color(0.16, 0.13, 0.11, 1.0))
	sub_bg.add_child(sub_lbl)


func _build_cards_grid() -> void:
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grid.offset_left = 44.0
	grid.offset_right = -44.0
	grid.offset_top = 206.0
	grid.offset_bottom = -28.0
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 18)
	add_child(grid)

	_cards.clear()
	var c1: Control = _build_mode_card(
		GameState.GameMode.CUSTOM_DUEL,
		"Custom Battle",
		"Paint both Red and Blue armies on opposite halves of the arena. Balanced rules and team limits.",
		"DRAW & BATTLE",
		"✓ Available",
		Color(0.16, 0.62, 0.22, 1.0),
		Color(0.76, 0.12, 0.10, 1.0),
		Color(0.99, 0.92, 0.86, 1.0),
		"res://assets/sprites/modes/card_custom_battle.jpg",
		"res://assets/sprites/menu_swords.png"
	)
	var c2: Control = _build_mode_card(
		GameState.GameMode.SANDBOX,
		"Sandbox Mode",
		"Paint freely anywhere on the canvas with relaxed placement rules to experiment with huge formations.",
		"OPEN SANDBOX",
		"✓ Available",
		Color(0.16, 0.62, 0.22, 1.0),
		Color(0.12, 0.44, 0.88, 1.0),
		Color(0.88, 0.95, 1.0, 1.0),
		"res://assets/sprites/modes/card_sandbox.jpg",
		"res://assets/sprites/menu_flask.png"
	)
	var c3: Control = _build_mode_card(
		GameState.GameMode.CAMPAIGN,
		"Campaign",
		"Outsmart progressive preset formations to earn coins and unlock Heavy Warriors and Commanders.",
		"ENTER CAMPAIGN",
		"★ Stage %d Ready" % int(SaveManager.data.get("campaign_unlocked_level", 1)),
		Color(0.86, 0.60, 0.08, 1.0),
		Color(0.88, 0.56, 0.08, 1.0),
		Color(0.93, 0.89, 0.98, 1.0),
		"res://assets/sprites/modes/card_campaign.jpg",
		"res://assets/sprites/menu_crown.png"
	)
	var c4: Control = _build_mode_card(
		GameState.GameMode.QUICK_SKIRMISH,
		"Quick Skirmish",
		"Preview the battle arena flow immediately with a starter skirmish setup and speed controls.",
		"OPEN ARENA",
		"⚡ Instant",
		Color(0.16, 0.62, 0.22, 1.0),
		Color(0.14, 0.68, 0.18, 1.0),
		Color(0.90, 0.96, 0.87, 1.0),
		"res://assets/sprites/modes/card_skirmish.jpg",
		"res://assets/sprites/menu_helmet.png"
	)
	_cards = [c1, c2, c3, c4]
	for c in _cards:
		grid.add_child(c)


func _build_mode_card(
	mode: GameState.GameMode,
	title_text: String,
	desc_text: String,
	cta_text: String,
	badge_text: String,
	badge_col: Color,
	header_accent: Color,
	card_bg: Color,
	art_path: String,
	icon_path: String
) -> Control:
	# Outer gold-framed rounded card
	var card: Panel = Panel.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.clip_contents = true
	card.add_theme_stylebox_override("panel", _flat_style(card_bg, Color(0.94, 0.72, 0.18, 1.0), 22, 4, 8))

	# Illustrated banner positioned across right ~68% of card
	var art: TextureRect = TextureRect.new()
	art.texture = load(art_path) as Texture2D
	art.anchor_left = 0.24
	art.anchor_right = 1.0
	art.anchor_top = 0.0
	art.anchor_bottom = 1.0
	art.offset_left = 0.0
	art.offset_right = -4.0
	art.offset_top = 4.0
	art.offset_bottom = -4.0
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(art)

	# Butter-smooth horizontal gradient fade so text reads clearly with ZERO hard seam!
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.36, 0.64, 1.0])
	grad.colors = PackedColorArray([
		Color(card_bg.r, card_bg.g, card_bg.b, 1.0),
		Color(card_bg.r, card_bg.g, card_bg.b, 0.96),
		Color(card_bg.r, card_bg.g, card_bg.b, 0.0),
		Color(card_bg.r, card_bg.g, card_bg.b, 0.0),
	])
	var gtex: GradientTexture2D = GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill = GradientTexture2D.FILL_LINEAR
	gtex.fill_from = Vector2(0.0, 0.5)
	gtex.fill_to = Vector2(1.0, 0.5)
	var fade_rect: TextureRect = TextureRect.new()
	fade_rect.texture = gtex
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_rect.offset_left = 4.0
	fade_rect.offset_right = -4.0
	fade_rect.offset_top = 4.0
	fade_rect.offset_bottom = -4.0
	fade_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade_rect.stretch_mode = TextureRect.STRETCH_SCALE
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(fade_rect)

	# Colored comic header stripe across top
	var hdr_col: Color = header_accent
	if mode == GameState.GameMode.CAMPAIGN:
		hdr_col = Color(0.46, 0.24, 0.68, 1.0)
	elif mode == GameState.GameMode.QUICK_SKIRMISH:
		hdr_col = Color(0.24, 0.54, 0.18, 1.0)

	var hdr_bar: Panel = Panel.new()
	hdr_bar.anchor_left = 0.0
	hdr_bar.anchor_right = 1.0
	hdr_bar.offset_left = 4.0
	hdr_bar.offset_right = -4.0
	hdr_bar.offset_top = 4.0
	hdr_bar.offset_bottom = 52.0
	var hsb: StyleBoxFlat = StyleBoxFlat.new()
	hsb.bg_color = hdr_col
	hsb.corner_radius_top_left = 18
	hsb.corner_radius_top_right = 18
	hdr_bar.add_theme_stylebox_override("panel", hsb)
	hdr_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(hdr_bar)

	# Crisp white circular medallion behind dark-ink header icon for instant contrast
	var ico_bg: Panel = Panel.new()
	ico_bg.position = Vector2(12.0, 6.0)
	ico_bg.size = Vector2(36.0, 36.0)
	ico_bg.add_theme_stylebox_override("panel", _flat_style(Color(1.0, 1.0, 1.0, 0.96), Color(0.12, 0.12, 0.16, 0.65), 18, 2, 0))
	hdr_bar.add_child(ico_bg)

	var ico: TextureRect = TextureRect.new()
	ico.texture = load(icon_path) as Texture2D
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ico.offset_left = 6.0
	ico.offset_right = -6.0
	ico.offset_top = 6.0
	ico.offset_bottom = -6.0
	ico_bg.add_child(ico)

	var title: Label = _outlined_lbl(title_text, 24, Color.WHITE, 4)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.position = Vector2(56.0, 4.0)
	title.size = Vector2(340.0, 40.0)
	hdr_bar.add_child(title)

	# Status badge pill on top-right of header
	var badge: Panel = Panel.new()
	badge.anchor_left = 1.0
	badge.anchor_right = 1.0
	badge.offset_left = -132.0 if badge_text.length() > 11 else -112.0
	badge.offset_right = -12.0
	badge.offset_top = 10.0
	badge.offset_bottom = 38.0
	badge.add_theme_stylebox_override("panel", _flat_style(badge_col, Color(0.08, 0.14, 0.08, 0.85), 14, 2, 0))
	hdr_bar.add_child(badge)

	var blbl: Label = Label.new()
	blbl.text = badge_text
	blbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	blbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	blbl.add_theme_font_size_override("font_size", 12)
	blbl.add_theme_color_override("font_color", Color.WHITE)
	badge.add_child(blbl)

	# Readable description text on left half
	var desc: Label = Label.new()
	desc.text = desc_text
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.anchor_left = 0.0
	desc.anchor_right = 0.56
	desc.offset_left = 18.0
	desc.offset_right = -8.0
	desc.offset_top = 64.0
	desc.offset_bottom = 152.0
	desc.add_theme_font_size_override("font_size", 15)
	desc.add_theme_color_override("font_color", Color(0.14, 0.16, 0.22, 1.0))
	card.add_child(desc)

	# Glossy comic pill CTA button across bottom
	var btn: Button = Button.new()
	btn.text = cta_text
	btn.anchor_left = 0.14
	btn.anchor_right = 0.86
	btn.anchor_top = 1.0
	btn.anchor_bottom = 1.0
	btn.offset_top = -62.0
	btn.offset_bottom = -12.0
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_outline_color", Color(0.08, 0.08, 0.12, 0.90))
	btn.add_theme_constant_override("outline_size", 4)
	var bnorm: StyleBoxFlat = _flat_style(header_accent, Color(0.12, 0.10, 0.08, 1.0), 25, 3, 5)
	var bhov: StyleBoxFlat = bnorm.duplicate() as StyleBoxFlat
	bhov.bg_color = header_accent.lightened(0.10)
	var bprs: StyleBoxFlat = bnorm.duplicate() as StyleBoxFlat
	bprs.bg_color = header_accent.darkened(0.12)
	btn.add_theme_stylebox_override("normal", bnorm)
	btn.add_theme_stylebox_override("hover", bhov)
	btn.add_theme_stylebox_override("pressed", bprs)
	UITheme.attach_tap_feedback(btn)
	btn.pressed.connect(func() -> void:
		AudioManager.play_confirm()
		GameState.set_mode(mode)
		if mode == GameState.GameMode.QUICK_SKIRMISH:
			GameState.draft_units = CampaignPresets.get_balanced_skirmish()
			SceneRouter.go_to(SceneRouter.Screen.BATTLE_ARENA)
		elif mode == GameState.GameMode.CAMPAIGN:
			_open_campaign_modal()
		else:
			GameState.clear_draft()
			SceneRouter.go_to(SceneRouter.Screen.ARMY_EDITOR)
	)
	card.add_child(btn)

	return card


func _build_campaign_modal() -> void:
	_stage_modal = ColorRect.new()
	_stage_modal.color = Color(0.08, 0.12, 0.20, 0.55)
	_stage_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage_modal.visible = false
	add_child(_stage_modal)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage_modal.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(560, 0)
	card.add_theme_stylebox_override("panel", _flat_style(Color(0.98, 0.96, 0.92, 1.0), Color(0.94, 0.72, 0.18, 1.0), 22, 4, 14))
	center.add_child(card)

	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)

	var hdr: HBoxContainer = HBoxContainer.new()
	col.add_child(hdr)

	var title: Label = Label.new()
	title.text = "Select Campaign Stage"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	hdr.add_child(title)

	var close_btn: Button = Button.new()
	close_btn.text = "Close"
	UITheme.style_secondary_button(close_btn, 14, 10, Vector2(88, 38))
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_back()
		_stage_modal.visible = false
	)
	hdr.add_child(close_btn)

	_stage_list = VBoxContainer.new()
	_stage_list.add_theme_constant_override("separation", 8)
	col.add_child(_stage_list)


func _open_campaign_modal() -> void:
	for child in _stage_list.get_children():
		child.queue_free()
	var unlocked_level: int = int(SaveManager.data.get("campaign_unlocked_level", 1))
	for i in CampaignPresets.get_campaign_stage_count():
		var is_unlocked: bool = (i + 1) <= unlocked_level
		var enemies: Array[Dictionary] = CampaignPresets.get_campaign_enemy_units(i)
		var reward: int = 60 + i * 25

		var row_card: PanelContainer = PanelContainer.new()
		row_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_SUBTLE if is_unlocked else Color(0.95, 0.96, 0.97, 0.7), UITheme.ACCENT_GOLD if is_unlocked else UITheme.BORDER_LIGHT, 12, 1, 0))
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row_card.add_child(row)

		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var slbl: Label = Label.new()
		slbl.text = CampaignPresets.get_campaign_stage_name(i)
		slbl.add_theme_font_size_override("font_size", 16)
		slbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY if is_unlocked else UITheme.TEXT_SECONDARY)
		info.add_child(slbl)
		var meta: Label = Label.new()
		meta.text = "%d enemy units • Reward: %d coins" % [enemies.size(), reward]
		meta.add_theme_font_size_override("font_size", 12)
		meta.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
		info.add_child(meta)

		var play_btn: Button = Button.new()
		play_btn.text = "PLAY" if is_unlocked else "LOCKED"
		play_btn.disabled = not is_unlocked
		UITheme.style_button(play_btn, UITheme.ACCENT_GOLD, Color.WHITE, 14, 10, Vector2(98, 40))
		var stage_idx: int = i
		play_btn.pressed.connect(func() -> void:
			AudioManager.play_confirm()
			GameState.set_mode(GameState.GameMode.CAMPAIGN)
			GameState.campaign_level_index = stage_idx
			GameState.draft_units = CampaignPresets.get_campaign_enemy_units(stage_idx)
			GameState.active_team = GameState.Team.RED
			_stage_modal.visible = false
			SceneRouter.go_to(SceneRouter.Screen.ARMY_EDITOR)
		)
		row.add_child(play_btn)
		_stage_list.add_child(row_card)
	_stage_modal.visible = true


func _play_entrance_tweens() -> void:
	for i in _cards.size():
		var c: Control = _cards[i]
		c.pivot_offset = c.size * 0.5
		c.scale = Vector2(0.86, 0.86)
		c.modulate.a = 0.0
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_property(c, "scale", Vector2.ONE, 0.36).set_delay(float(i) * 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "modulate:a", 1.0, 0.22).set_delay(float(i) * 0.07)


func _outlined_lbl(txt: String, font_size: int, fill: Color, outline: int) -> Label:
	var lbl: Label = Label.new()
	lbl.text = txt
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", fill)
	lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.09, 0.13, 1.0))
	lbl.add_theme_constant_override("outline_size", outline)
	lbl.add_theme_color_override("font_shadow_color", Color(0.06, 0.08, 0.12, 0.38))
	lbl.add_theme_constant_override("shadow_offset_y", 3)
	return lbl


func _flat_style(bg: Color, border: Color, radius: int, bw: int, shadow: int) -> StyleBoxFlat:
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
		sb.shadow_color = Color(0.06, 0.08, 0.14, 0.26)
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(0, 4)
	return sb
