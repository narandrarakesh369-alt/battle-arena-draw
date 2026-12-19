extends Control
## Animated landscape splash screen introducing Battle Arena Draw.
## Automatically transitions to the Main Menu after a short delay (or tap to skip).

const AUTO_ADVANCE_SECONDS: float = 1.65

var _elapsed: float = 0.0
var _advanced: bool = false
var _card: PanelContainer
var _progress_fill: ColorRect
var _progress_bg: Panel


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg: BattlefieldBackdrop = BattlefieldBackdrop.new()
	add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(540, 0)
	_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_PANEL, UITheme.BORDER_LIGHT, 26, 2, 16))
	_card.modulate.a = 0.0
	_card.scale = Vector2(0.94, 0.94)
	center.add_child(_card)

	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.add_child(col)

	var icon_rect: TextureRect = TextureRect.new()
	var icon_tex: Texture2D = load("res://icon.svg")
	if icon_tex != null:
		icon_rect.texture = icon_tex
	icon_rect.custom_minimum_size = Vector2(96, 96)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(icon_rect)

	var title: Label = Label.new()
	title.text = "BATTLE ARENA DRAW"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	col.add_child(title)

	var subtitle: Label = Label.new()
	subtitle.text = "Sketch your army. Command the clash."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	col.add_child(subtitle)

	_progress_bg = Panel.new()
	_progress_bg.custom_minimum_size = Vector2(280, 10)
	_progress_bg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var track_style: StyleBoxFlat = StyleBoxFlat.new()
	track_style.bg_color = UITheme.BG_SUBTLE
	track_style.set_corner_radius_all(5)
	_progress_bg.add_theme_stylebox_override("panel", track_style)
	col.add_child(_progress_bg)

	_progress_fill = ColorRect.new()
	_progress_fill.color = UITheme.ACCENT_BLUE
	_progress_fill.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_progress_fill.anchor_right = 0.0
	_progress_fill.offset_right = 0.0
	_progress_fill.offset_bottom = 0.0
	_progress_bg.add_child(_progress_fill)

	var hint: Label = Label.new()
	hint.text = "Tap anywhere to continue"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
	col.add_child(hint)

	_card.pivot_offset = Vector2(270, 150)
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(_card, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_card, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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
