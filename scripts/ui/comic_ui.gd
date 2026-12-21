class_name ComicUI
extends RefCounted
## Shared medieval comic parchment & gold-framed UI helper for Battle Arena Draw.
## Keeps Home, Mode Select, Settings, Results, Collection, and Army Editor visually unified.

const PARCHMENT: Color = Color(0.985, 0.945, 0.845, 0.98)
const PARCHMENT_DARK: Color = Color(0.935, 0.880, 0.755, 0.98)
const PARCHMENT_ROW: Color = Color(0.995, 0.968, 0.895, 0.95)
const GOLD_BORDER: Color = Color(0.920, 0.690, 0.140, 1.0)
const GOLD_DARK: Color = Color(0.680, 0.440, 0.060, 1.0)
const CRIMSON: Color = Color(0.680, 0.095, 0.090, 1.0)
const INK: Color = Color(0.110, 0.095, 0.080, 1.0)
const BROWN_TEXT: Color = Color(0.190, 0.145, 0.105, 1.0)
const BROWN_SUB: Color = Color(0.380, 0.305, 0.225, 1.0)
const NAVY_DARK: Color = Color(0.125, 0.170, 0.255, 0.96)


static func make_style(
	bg: Color,
	border: Color,
	radius: int = 16,
	border_w: int = 3,
	shadow: int = 6,
	pad_h: int = 14,
	pad_v: int = 10
) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	if shadow > 0:
		sb.shadow_color = Color(0.06, 0.08, 0.14, 0.26)
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(0, 4)
	return sb


static func add_valley_backdrop(parent: Control, wash_alpha: float = 0.08) -> void:
	var bg: TextureRect = TextureRect.new()
	bg.texture = load("res://assets/sprites/home_bg_valley.jpg") as Texture2D
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bg)

	if wash_alpha > 0.0:
		var wash: ColorRect = ColorRect.new()
		wash.color = Color(0.96, 0.97, 1.0, wash_alpha)
		wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(wash)


static func make_back_button(on_press: Callable) -> Button:
	var btn: Button = Button.new()
	btn.text = "← Back"
	btn.custom_minimum_size = Vector2(114, 44)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 18)
	btn.add_theme_color_override("font_color", INK)
	btn.add_theme_color_override("font_hover_color", INK)
	btn.add_theme_color_override("font_pressed_color", INK)
	var norm: StyleBoxFlat = make_style(Color(0.94, 0.88, 0.76, 0.98), Color(0.20, 0.15, 0.10, 1.0), 14, 3, 4, 16, 8)
	var hov: StyleBoxFlat = norm.duplicate() as StyleBoxFlat
	hov.bg_color = Color(0.99, 0.95, 0.86, 1.0)
	var prs: StyleBoxFlat = norm.duplicate() as StyleBoxFlat
	prs.bg_color = Color(0.84, 0.78, 0.66, 1.0)
	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	UITheme.attach_tap_feedback(btn)
	btn.pressed.connect(on_press)
	return btn


static func make_mini_logo() -> Control:
	var box: Control = Control.new()
	box.custom_minimum_size = Vector2(138, 60)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var slash: TextureRect = TextureRect.new()
	slash.texture = load("res://assets/sprites/title_slash.png") as Texture2D
	slash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	slash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	slash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_child(slash)

	var swords: TextureRect = TextureRect.new()
	swords.texture = load("res://assets/sprites/crossed_swords.png") as Texture2D
	swords.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	swords.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	swords.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	swords.offset_top = -6.0
	box.add_child(swords)

	var l1: Label = outlined_label("BATTLE", 15, Color.WHITE, 5)
	l1.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l1.offset_top = 0.0
	l1.offset_bottom = 20.0
	box.add_child(l1)

	var l2: Label = outlined_label("ARENA", 14, Color.WHITE, 5)
	l2.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l2.offset_top = 15.0
	l2.offset_bottom = 35.0
	box.add_child(l2)

	var l3: Label = outlined_label("DRAW", 22, Color(1.0, 0.82, 0.12, 1.0), 6)
	l3.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l3.offset_top = 30.0
	l3.offset_bottom = 58.0
	box.add_child(l3)
	return box


static func make_ribbon_banner(text: String, bg: Color = CRIMSON, min_w: float = 340.0, font_size: int = 26) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(min_w, 50)
	panel.add_theme_stylebox_override("panel", make_style(bg, GOLD_BORDER, 16, 4, 6, 26, 6))
	var lbl: Label = outlined_label(text, font_size, Color(1.0, 0.98, 0.92, 1.0), 5)
	panel.add_child(lbl)
	return panel


static func make_glossy_button(
	text: String,
	bg: Color,
	text_color: Color = Color.WHITE,
	font_size: int = 16,
	radius: int = 18,
	min_size: Vector2 = Vector2(0, 44)
) -> Button:
	var btn: Button = Button.new()
	btn.text = text
	btn.custom_minimum_size = min_size
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", text_color)
	btn.add_theme_color_override("font_hover_color", text_color)
	btn.add_theme_color_override("font_pressed_color", text_color)
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.56, 0.60, 1.0))
	if text_color == Color.WHITE:
		btn.add_theme_color_override("font_outline_color", Color(0.08, 0.08, 0.12, 0.85))
		btn.add_theme_constant_override("outline_size", 3)

	var norm: StyleBoxFlat = make_style(bg, Color(0.14, 0.12, 0.10, 1.0), radius, 3, 4, 16, 6)
	var hov: StyleBoxFlat = norm.duplicate() as StyleBoxFlat
	hov.bg_color = bg.lightened(0.09)
	var prs: StyleBoxFlat = norm.duplicate() as StyleBoxFlat
	prs.bg_color = bg.darkened(0.12)
	prs.shadow_size = 1
	var dis: StyleBoxFlat = norm.duplicate() as StyleBoxFlat
	dis.bg_color = Color(0.84, 0.84, 0.82, 0.90)
	dis.border_color = Color(0.58, 0.56, 0.52, 0.90)
	dis.shadow_size = 0
	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("disabled", dis)
	UITheme.attach_tap_feedback(btn)
	return btn


static func make_coin_pill(coins: int) -> PanelContainer:
	var pill: PanelContainer = PanelContainer.new()
	pill.add_theme_stylebox_override("panel", make_style(NAVY_DARK, INK, 20, 3, 4, 12, 5))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	pill.add_child(row)

	var ico: TextureRect = TextureRect.new()
	ico.texture = load("res://assets/sprites/icon_coin.png") as Texture2D
	ico.custom_minimum_size = Vector2(26, 26)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(ico)

	var lbl: Label = Label.new()
	lbl.text = "Coins: %d" % coins
	lbl.name = "CoinLabel"
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	row.add_child(lbl)
	return pill


static func outlined_label(txt: String, font_size: int, fill: Color, outline: int) -> Label:
	var lbl: Label = Label.new()
	lbl.text = txt
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", fill)
	lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.08, 0.12, 1.0))
	lbl.add_theme_constant_override("outline_size", outline)
	lbl.add_theme_color_override("font_shadow_color", Color(0.06, 0.08, 0.12, 0.35))
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	return lbl


static var _arena_bg_tex: Texture2D = null


## Draws the illustrated castle battlefield arena shared by Army Editor & Battle Arena.
## Keeps zero grid lines and frames the subtle center divider inside the open sandy clearing.
static func draw_arena_floor(
	canvas: CanvasItem,
	s: Vector2,
	_show_grid: bool,
	divider_alpha: float = 0.45
) -> void:
	if s.x <= 2.0 or s.y <= 2.0:
		return

	if _arena_bg_tex == null and ResourceLoader.exists("res://assets/sprites/battlefield_arena_bg.jpg"):
		_arena_bg_tex = load("res://assets/sprites/battlefield_arena_bg.jpg") as Texture2D

	if _arena_bg_tex != null:
		# Aspect-cover crop so castles, bridge, waterfall & tents never stretch
		var tex_sz: Vector2 = _arena_bg_tex.get_size()
		var target_ratio: float = s.x / s.y
		var src_ratio: float = tex_sz.x / maxf(1.0, tex_sz.y)
		var src_rect: Rect2 = Rect2(Vector2.ZERO, tex_sz)
		if src_ratio > target_ratio:
			var crop_w: float = tex_sz.y * target_ratio
			src_rect = Rect2((tex_sz.x - crop_w) * 0.5, 0.0, crop_w, tex_sz.y)
		else:
			var crop_h: float = tex_sz.x / maxf(0.01, target_ratio)
			src_rect = Rect2(0.0, (tex_sz.y - crop_h) * 0.5, tex_sz.x, crop_h)
		canvas.draw_texture_rect_region(_arena_bg_tex, Rect2(Vector2.ZERO, s), src_rect)
	else:
		# Minimal fallback warm sand if asset missing
		canvas.draw_rect(Rect2(Vector2.ZERO, s), Color(0.945, 0.876, 0.742, 1.0), true)

	# Subtle dashed center divider inside the open sandy clearing (never cuts across bridge/waterfall)
	if divider_alpha > 0.02:
		var cx: float = s.x * 0.5
		var div_shadow: Color = Color(0.24, 0.16, 0.08, divider_alpha * 0.55)
		var div_line: Color = Color(1.0, 0.96, 0.84, divider_alpha * 0.78)
		var dy: float = s.y * 0.21
		var dy_end: float = s.y * 0.82
		while dy < dy_end:
			var seg_end: float = minf(dy + 14.0, dy_end)
			canvas.draw_line(Vector2(cx, dy + 1.0), Vector2(cx, seg_end + 1.0), div_shadow, 4.2)
			canvas.draw_line(Vector2(cx, dy), Vector2(cx, seg_end), div_line, 2.4)
			dy += 28.0
