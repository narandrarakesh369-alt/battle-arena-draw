extends Control
## Game Mode Selection screen with responsive 2x2 mode cards
## and an interactive Campaign Stage Picker modal (Stages 1-5).

var _stage_modal: Control
var _stage_list: VBoxContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(BattlefieldBackdrop.new())

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var root_col: VBoxContainer = VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 20)
	margin.add_child(root_col)

	root_col.add_child(_build_header())

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 20)
	root_col.add_child(grid)

	grid.add_child(_build_mode_card(
		GameState.GameMode.CUSTOM_DUEL,
		"Custom Battle",
		"Paint both Red and Blue armies on opposite halves of the arena. Balanced rules and team limits.",
		"DRAW & BATTLE",
		UITheme.ACCENT_RED,
		"Available"
	))
	grid.add_child(_build_mode_card(
		GameState.GameMode.SANDBOX,
		"Sandbox Mode",
		"Paint freely anywhere on the canvas with relaxed placement rules to experiment with huge formations.",
		"OPEN SANDBOX",
		UITheme.ACCENT_BLUE,
		"Available"
	))
	grid.add_child(_build_mode_card(
		GameState.GameMode.CAMPAIGN,
		"Campaign",
		"Outsmart progressive preset formations to earn coins and unlock Heavy Warriors and Commanders.",
		"ENTER CAMPAIGN",
		UITheme.ACCENT_GOLD,
		"Stage %d Ready" % int(SaveManager.data.get("campaign_unlocked_level", 1))
	))
	grid.add_child(_build_mode_card(
		GameState.GameMode.QUICK_SKIRMISH,
		"Quick Skirmish",
		"Preview the battle arena flow immediately with a starter skirmish setup and speed controls.",
		"OPEN ARENA",
		UITheme.ACCENT_GREEN,
		"Instant"
	))
	_build_campaign_modal()


func _build_campaign_modal() -> void:
	_stage_modal = ColorRect.new()
	_stage_modal.color = Color(0.08, 0.12, 0.20, 0.48)
	_stage_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage_modal.visible = false
	add_child(_stage_modal)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage_modal.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(560, 0)
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL, UITheme.BORDER_LIGHT, 22, 2, 16))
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


func on_back_requested() -> bool:
	if _stage_modal != null and _stage_modal.visible:
		AudioManager.play_back()
		_stage_modal.visible = false
		return true
	return false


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


func _build_header() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)

	var back_btn: Button = Button.new()
	back_btn.text = "← Back"
	UITheme.style_secondary_button(back_btn, 18, 12, Vector2(120, 48))
	UITheme.attach_tap_feedback(back_btn)
	back_btn.pressed.connect(func() -> void: SceneRouter.go_back())
	row.add_child(back_btn)

	var title_box: VBoxContainer = VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 2)
	row.add_child(title_box)

	var title: Label = Label.new()
	title.text = "Choose Game Mode"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	title_box.add_child(title)

	var sub: Label = Label.new()
	sub.text = "Select how you want to set up and command your armies."
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	title_box.add_child(sub)

	return row


func _build_mode_card(
	mode: GameState.GameMode,
	title_text: String,
	desc_text: String,
	cta_text: String,
	accent: Color,
	badge_text: String
) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL, UITheme.BORDER_LIGHT, 20, 2, 10))

	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)

	var top: HBoxContainer = HBoxContainer.new()
	col.add_child(top)

	var title: Label = Label.new()
	title.text = title_text
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)

	var badge: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(accent.r, accent.g, accent.b, 0.14)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	badge.add_theme_stylebox_override("panel", sb)
	var badge_lbl: Label = Label.new()
	badge_lbl.text = badge_text
	badge_lbl.add_theme_font_size_override("font_size", 12)
	badge_lbl.add_theme_color_override("font_color", accent.darkened(0.2))
	badge.add_child(badge_lbl)
	top.add_child(badge)

	var desc: Label = Label.new()
	desc.text = desc_text
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc.add_theme_font_size_override("font_size", 15)
	desc.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	col.add_child(desc)

	var btn: Button = Button.new()
	btn.text = cta_text
	UITheme.style_button(btn, accent, Color.WHITE, 18, 12, Vector2(0, 50))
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
	col.add_child(btn)

	return card
