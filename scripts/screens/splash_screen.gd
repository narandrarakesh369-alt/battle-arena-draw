extends Control
## Full-screen illustrated Loading / Splash screen for Battle Arena Draw.
## Displays the user's epic Red vs Blue castle loading artwork with a pixel-locked,
## live-animated gold-bordered blue progress bar (0% -> 100%) covering the static bar.
## Auto-advances to the Main Menu (or tap anywhere to skip).

const AUTO_ADVANCE_SECONDS: float = 1.9
const ART_SIZE: Vector2 = Vector2(1280.0, 720.0)
const BAR_RECT_DESIGN: Rect2 = Rect2(262.0, 612.0, 756.0, 70.0)

var _elapsed: float = 0.0
var _advanced: bool = false
var _bar_frame: Panel
var _bar_track: Panel
var _bar_fill: ColorRect
var _bar_shine: ColorRect
var _bar_spark: ColorRect
var _pct_lbl: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var bg: TextureRect = TextureRect.new()
	bg.texture = load("res://assets/sprites/loading_bg.jpg") as Texture2D
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# Outer gold-trimmed progress frame covering the static bar across all aspect ratios
	_bar_frame = Panel.new()
	_bar_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame_style: StyleBoxFlat = StyleBoxFlat.new()
	frame_style.bg_color = Color(0.05, 0.05, 0.07, 1.0)
	frame_style.border_color = Color(0.98, 0.78, 0.16, 1.0)
	frame_style.set_border_width_all(6)
	frame_style.set_corner_radius_all(28)
	frame_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	frame_style.shadow_size = 8
	_bar_frame.add_theme_stylebox_override("panel", frame_style)
	add_child(_bar_frame)

	_bar_track = Panel.new()
	_bar_track.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bar_track.offset_left = 8.0
	_bar_track.offset_top = 8.0
	_bar_track.offset_right = -8.0
	_bar_track.offset_bottom = -8.0
	_bar_track.clip_contents = true
	_bar_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var track_style: StyleBoxFlat = StyleBoxFlat.new()
	track_style.bg_color = Color(0.06, 0.07, 0.09, 1.0)
	track_style.set_corner_radius_all(22)
	_bar_track.add_theme_stylebox_override("panel", track_style)
	_bar_frame.add_child(_bar_track)

	# Glowing royal-to-cyan live fill
	_bar_fill = ColorRect.new()
	_bar_fill.color = Color(0.08, 0.62, 1.0, 1.0)
	_bar_fill.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_bar_fill.anchor_right = 0.0
	_bar_fill.offset_left = 0.0
	_bar_fill.offset_top = 0.0
	_bar_fill.offset_right = 0.0
	_bar_fill.offset_bottom = 0.0
	_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_track.add_child(_bar_fill)

	# Top glossy specular highlight strip
	_bar_shine = ColorRect.new()
	_bar_shine.color = Color(0.75, 0.94, 1.0, 0.42)
	_bar_shine.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_bar_shine.anchor_bottom = 0.40
	_bar_shine.offset_left = 0.0
	_bar_shine.offset_top = 0.0
	_bar_shine.offset_right = 0.0
	_bar_shine.offset_bottom = 0.0
	_bar_shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_fill.add_child(_bar_shine)

	# Bright golden-white spark at the leading edge
	_bar_spark = ColorRect.new()
	_bar_spark.color = Color(1.0, 0.97, 0.72, 0.92)
	_bar_spark.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_bar_spark.offset_left = -10.0
	_bar_spark.offset_right = 0.0
	_bar_spark.offset_top = 0.0
	_bar_spark.offset_bottom = 0.0
	_bar_spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_fill.add_child(_bar_spark)

	_pct_lbl = ComicUI.outlined_label("0%", 28, Color.WHITE, 6)
	_pct_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pct_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_frame.add_child(_pct_lbl)

	resized.connect(_layout_bar)
	call_deferred("_layout_bar")


func _layout_bar() -> void:
	if _bar_frame == null:
		return
	var vp: Vector2 = size
	if vp.x <= 2.0 or vp.y <= 2.0:
		vp = ART_SIZE
	var scale_f: float = maxf(vp.x / ART_SIZE.x, vp.y / ART_SIZE.y)
	var origin: Vector2 = (vp - ART_SIZE * scale_f) * 0.5
	_bar_frame.position = origin + BAR_RECT_DESIGN.position * scale_f
	_bar_frame.size = BAR_RECT_DESIGN.size * scale_f


func _process(delta: float) -> void:
	if _advanced:
		return
	_elapsed += delta
	var raw_t: float = clampf(_elapsed / AUTO_ADVANCE_SECONDS, 0.0, 1.0)
	# Smooth ease-out progress feel from 0% to 100%
	var ratio: float = 1.0 - pow(1.0 - raw_t, 1.7)
	_bar_fill.anchor_right = ratio
	_bar_spark.visible = ratio > 0.02 and ratio < 0.995
	_pct_lbl.text = "%d%%" % int(round(ratio * 100.0))
	if _elapsed >= AUTO_ADVANCE_SECONDS + 0.12:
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
