extends Control
## Animated medieval comic splash screen matching Battle Arena Draw's valley aesthetic.
## Automatically transitions to the Main Menu after a short delay (or tap to skip).

const AUTO_ADVANCE_SECONDS: float = 1.65

var _elapsed: float = 0.0
var _advanced: bool = false
var _card: PanelContainer
var _progress_fill: ColorRect
var _progress_bg: Panel


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ComicUI.add_valley_backdrop(self, 0.08)

	# Chibi face-off flanking warriors (subtle bounce entrance)
	var left_champ: TextureRect = TextureRect.new()
	left_champ.texture = load("res://assets/sprites/army/red_commander.png") as Texture2D
	left_champ.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	left_champ.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	left_champ.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	left_champ.offset_left = 70.0
	left_champ.offset_right = 270.0
	left_champ.offset_top = -120.0
	left_champ.offset_bottom = 140.0
	left_champ.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(left_champ)

	var right_champ: TextureRect = TextureRect.new()
	right_champ.texture = load("res://assets/sprites/army/blue_commander.png") as Texture2D
	right_champ.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	right_champ.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	right_champ.flip_h = true
	right_champ.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	right_champ.offset_left = -270.0
	right_champ.offset_right = -70.0
	right_champ.offset_top = -120.0
	right_champ.offset_bottom = 140.0
	right_champ.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(right_champ)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(560, 0)
	_card.add_theme_stylebox_override("panel", ComicUI.make_style(ComicUI.PARCHMENT, ComicUI.GOLD_BORDER, 24, 5, 16, 36, 26))
	_card.modulate.a = 0.0
	_card.scale = Vector2(0.92, 0.92)
	center.add_child(_card)

	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.add_child(col)

	var logo_wrap: Control = Control.new()
	logo_wrap.custom_minimum_size = Vector2(260, 128)
	logo_wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(logo_wrap)

	var slash: TextureRect = TextureRect.new()
	slash.texture = load("res://assets/sprites/title_slash.png") as Texture2D
	slash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	slash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	slash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	logo_wrap.add_child(slash)

	var swords: TextureRect = TextureRect.new()
	swords.texture = load("res://assets/sprites/crossed_swords.png") as Texture2D
	swords.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	swords.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	swords.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	swords.offset_left = -28.0
	swords.offset_right = 28.0
	swords.offset_top = -18.0
	swords.offset_bottom = 12.0
	logo_wrap.add_child(swords)

	var l1: Label = ComicUI.outlined_label("BATTLE", 30, Color.WHITE, 7)
	l1.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l1.offset_top = 4.0
	l1.offset_bottom = 42.0
	logo_wrap.add_child(l1)

	var l2: Label = ComicUI.outlined_label("ARENA", 28, Color.WHITE, 7)
	l2.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l2.offset_top = 36.0
	l2.offset_bottom = 74.0
	logo_wrap.add_child(l2)

	var l3: Label = ComicUI.outlined_label("DRAW", 44, Color(1.0, 0.82, 0.12, 1.0), 8)
	l3.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l3.offset_top = 68.0
	l3.offset_bottom = 126.0
	logo_wrap.add_child(l3)

	var subtitle: Label = Label.new()
	subtitle.text = "Sketch your army. Command the clash."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", ComicUI.BROWN_TEXT)
	col.add_child(subtitle)

	_progress_bg = Panel.new()
	_progress_bg.custom_minimum_size = Vector2(320, 14)
	_progress_bg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var track_style: StyleBoxFlat = StyleBoxFlat.new()
	track_style.bg_color = Color(0.24, 0.18, 0.12, 0.85)
	track_style.border_color = ComicUI.INK
	track_style.set_border_width_all(2)
	track_style.set_corner_radius_all(7)
	_progress_bg.add_theme_stylebox_override("panel", track_style)
	col.add_child(_progress_bg)

	_progress_fill = ColorRect.new()
	_progress_fill.color = Color(0.98, 0.78, 0.16, 1.0)
	_progress_fill.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_progress_fill.anchor_right = 0.0
	_progress_fill.offset_left = 0.0
	_progress_fill.offset_top = 0.0
	_progress_fill.offset_right = 0.0
	_progress_fill.offset_bottom = 0.0
	_progress_bg.clip_contents = true
	_progress_bg.add_child(_progress_fill)

	var hint: Label = Label.new()
	hint.text = "Tap anywhere to continue"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", ComicUI.BROWN_SUB)
	col.add_child(hint)

	_card.pivot_offset = Vector2(280, 140)
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(_card, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_card, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Tweens2D.add_appear(create_tween(), left_champ, {"default_scale": Vector2.ONE, "duration": 0.55})
	Tweens2D.add_appear(create_tween(), right_champ, {"default_scale": Vector2.ONE, "duration": 0.55})


func _process(delta: float) -> void:
	if _advanced:
		return
	_elapsed += delta
	var ratio: float = clampf(_elapsed / AUTO_ADVANCE_SECONDS, 0.0, 1.0)
	_progress_fill.anchor_right = ratio
	if _elapsed >= AUTO_ADVANCE_SECONDS:
		_advance()


func _gui_input(event: InputEvent) -> void:
	if _advanced:
		return
	if event is InputEventScreenTouch and event.pressed:
		_advance()
	elif event is InputEventMouseButton and event.pressed:
		_advance()


func _advance() -> void:
	_advanced = true
	SceneRouter.replace_with(SceneRouter.Screen.MAIN_MENU)
