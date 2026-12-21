class_name UpdateModal
extends Control
## Gold-framed medieval "Update Available!" popup matching the target mockup.
## Shows sunlit valley backdrop, crimson cloud-upload ribbon, parchment "What's New"
## checklist parsed from Vercel's version.json, Red & Blue chibi Commanders,
## glowing green "Update Now" button, "Later" button, and red circular X close button.

signal dismissed()
signal update_pressed()

var _card_root: Control
var _version_pill_lbl: Label
var _notes_box: VBoxContainer
var _update_btn: Button
var _left_knight: TextureRect
var _right_knight: TextureRect


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	z_index = 90

	# Dimmed modal backdrop (rich enough to keep background logo from competing)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.11, 0.80)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	# Outer container holds card + overflowing logo, X button, and flanking knights
	_card_root = Control.new()
	_card_root.custom_minimum_size = Vector2(980, 560)
	_card_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_card_root)

	# Inner gold-bordered frame with clipped castle valley artwork
	var frame_panel: Panel = Panel.new()
	frame_panel.position = Vector2(40.0, 48.0)
	frame_panel.size = Vector2(900.0, 482.0)
	frame_panel.clip_contents = true
	var fsb: StyleBoxFlat = StyleBoxFlat.new()
	fsb.bg_color = Color(0.10, 0.36, 0.78, 1.0)
	fsb.border_color = Color(0.99, 0.80, 0.16, 1.0)
	fsb.set_border_width_all(7)
	fsb.set_corner_radius_all(28)
	fsb.shadow_color = Color(0.0, 0.0, 0.0, 0.52)
	fsb.shadow_size = 18
	frame_panel.add_theme_stylebox_override("panel", fsb)
	_card_root.add_child(frame_panel)

	var bg: TextureRect = TextureRect.new()
	bg.texture = load("res://assets/sprites/home_bg_valley.jpg") as Texture2D
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.offset_left = 7.0
	bg.offset_top = 7.0
	bg.offset_right = -7.0
	bg.offset_bottom = -7.0
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame_panel.add_child(bg)

	# Subtle sunlit sky tint behind top ribbon for crisp contrast
	var top_tint: ColorRect = ColorRect.new()
	top_tint.color = Color(0.06, 0.28, 0.72, 0.28)
	top_tint.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_tint.offset_bottom = 148.0
	top_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame_panel.add_child(top_tint)

	# Dark inner bevel stroke around the gold frame
	var outer_stroke: Panel = Panel.new()
	outer_stroke.position = frame_panel.position
	outer_stroke.size = frame_panel.size
	outer_stroke.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var osb: StyleBoxFlat = StyleBoxFlat.new()
	osb.bg_color = Color(0, 0, 0, 0)
	osb.border_color = Color(0.99, 0.82, 0.20, 1.0)
	osb.set_border_width_all(6)
	osb.set_corner_radius_all(28)
	outer_stroke.add_theme_stylebox_override("panel", osb)
	_card_root.add_child(outer_stroke)

	# Crimson "Update Available!" ribbon banner
	var ribbon: PanelContainer = PanelContainer.new()
	ribbon.position = Vector2(150.0, 92.0)
	ribbon.size = Vector2(680.0, 78.0)
	var rsb: StyleBoxFlat = ComicUI.make_style(Color(0.76, 0.08, 0.09, 1.0), Color(0.99, 0.80, 0.16, 1.0), 20, 5, 10, 26, 6)
	ribbon.add_theme_stylebox_override("panel", rsb)
	_card_root.add_child(ribbon)

	var r_row: HBoxContainer = HBoxContainer.new()
	r_row.alignment = BoxContainer.ALIGNMENT_CENTER
	r_row.add_theme_constant_override("separation", 14)
	ribbon.add_child(r_row)

	var cloud_badge: _CloudUploadIcon = _CloudUploadIcon.new()
	cloud_badge.custom_minimum_size = Vector2(62, 48)
	cloud_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r_row.add_child(cloud_badge)

	var banner_lbl: Label = ComicUI.outlined_label("Update Available!", 40, Color(1.0, 0.90, 0.28, 1.0), 8)
	r_row.add_child(banner_lbl)

	# Subtitle: "A new version is ready!"
	var sub_lbl: Label = ComicUI.outlined_label("A new version is ready!", 24, Color.WHITE, 6)
	sub_lbl.position = Vector2(190.0, 174.0)
	sub_lbl.size = Vector2(600.0, 36.0)
	_card_root.add_child(sub_lbl)

	# Inner parchment "What's New" card
	var notes_panel: PanelContainer = PanelContainer.new()
	notes_panel.position = Vector2(246.0, 236.0)
	notes_panel.size = Vector2(488.0, 150.0)
	notes_panel.add_theme_stylebox_override(
		"panel",
		ComicUI.make_style(Color(0.985, 0.935, 0.790, 0.98), Color(0.62, 0.36, 0.10, 1.0), 16, 4, 8, 22, 22)
	)
	_card_root.add_child(notes_panel)

	var scroll_inner: VBoxContainer = VBoxContainer.new()
	scroll_inner.alignment = BoxContainer.ALIGNMENT_CENTER
	notes_panel.add_child(scroll_inner)

	_notes_box = VBoxContainer.new()
	_notes_box.add_theme_constant_override("separation", 6)
	scroll_inner.add_child(_notes_box)

	# Royal blue ribbon header pill on top of parchment box
	var ver_pill: PanelContainer = PanelContainer.new()
	ver_pill.position = Vector2(342.0, 216.0)
	ver_pill.size = Vector2(296.0, 36.0)
	ver_pill.add_theme_stylebox_override(
		"panel",
		ComicUI.make_style(Color(0.08, 0.36, 0.84, 1.0), Color(0.06, 0.12, 0.24, 1.0), 12, 3, 4, 16, 3)
	)
	_card_root.add_child(ver_pill)

	_version_pill_lbl = ComicUI.outlined_label("What's New (v0.4.0)", 19, Color.WHITE, 4)
	ver_pill.add_child(_version_pill_lbl)

	# Glowing green "Update Now" button
	_update_btn = ComicUI.make_glossy_button("Update Now", Color(0.14, 0.72, 0.12, 1.0), Color.WHITE, 26, 26, Vector2(380, 58))
	_update_btn.position = Vector2(300.0, 398.0)
	_update_btn.size = Vector2(380.0, 58.0)
	var u_norm: StyleBoxFlat = ComicUI.make_style(Color(0.12, 0.72, 0.12, 1.0), Color(0.99, 0.82, 0.18, 1.0), 28, 4, 8, 22, 6)
	var u_hov: StyleBoxFlat = u_norm.duplicate() as StyleBoxFlat
	u_hov.bg_color = Color(0.18, 0.82, 0.18, 1.0)
	var u_prs: StyleBoxFlat = u_norm.duplicate() as StyleBoxFlat
	u_prs.bg_color = Color(0.08, 0.56, 0.08, 1.0)
	_update_btn.add_theme_stylebox_override("normal", u_norm)
	_update_btn.add_theme_stylebox_override("hover", u_hov)
	_update_btn.add_theme_stylebox_override("pressed", u_prs)
	_update_btn.pressed.connect(func() -> void:
		AudioManager.play_confirm()
		update_pressed.emit()
		UpdateChecker.open_download_url()
	)
	_card_root.add_child(_update_btn)

	# Clean parchment "Later" button
	var later_btn: Button = ComicUI.make_glossy_button("Later", Color(0.97, 0.91, 0.77, 1.0), ComicUI.INK, 20, 20, Vector2(180, 44))
	later_btn.position = Vector2(400.0, 466.0)
	later_btn.size = Vector2(180.0, 44.0)
	later_btn.pressed.connect(func() -> void:
		AudioManager.play_back()
		_close()
	)
	_card_root.add_child(later_btn)

	# Flanking Red & Blue chibi Commanders
	_left_knight = TextureRect.new()
	_left_knight.texture = load("res://assets/sprites/army/red_commander.png") as Texture2D
	_left_knight.position = Vector2(-2.0, 224.0)
	_left_knight.size = Vector2(236.0, 268.0)
	_left_knight.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_left_knight.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_left_knight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_root.add_child(_left_knight)

	_right_knight = TextureRect.new()
	_right_knight.texture = load("res://assets/sprites/army/blue_commander.png") as Texture2D
	_right_knight.flip_h = true
	_right_knight.position = Vector2(746.0, 224.0)
	_right_knight.size = Vector2(236.0, 268.0)
	_right_knight.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_right_knight.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_right_knight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_root.add_child(_right_knight)

	# Top mini Battle Arena Draw logo peeking above gold frame
	var logo: Control = ComicUI.make_mini_logo()
	logo.position = Vector2(396.0, -4.0)
	logo.size = Vector2(188.0, 90.0)
	_card_root.add_child(logo)

	# Top-right glossy red circular X close button
	var close_btn: Button = Button.new()
	close_btn.text = "✕"
	close_btn.position = Vector2(898.0, 18.0)
	close_btn.size = Vector2(62.0, 62.0)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.add_theme_font_size_override("font_size", 30)
	close_btn.add_theme_color_override("font_color", Color.WHITE)
	close_btn.add_theme_color_override("font_outline_color", Color(0.10, 0.04, 0.04, 1.0))
	close_btn.add_theme_constant_override("outline_size", 5)
	var x_norm: StyleBoxFlat = ComicUI.make_style(Color(0.92, 0.14, 0.12, 1.0), Color(0.18, 0.04, 0.04, 1.0), 31, 4, 6, 0, 0)
	var x_hov: StyleBoxFlat = x_norm.duplicate() as StyleBoxFlat
	x_hov.bg_color = Color(1.0, 0.24, 0.20, 1.0)
	close_btn.add_theme_stylebox_override("normal", x_norm)
	close_btn.add_theme_stylebox_override("hover", x_hov)
	close_btn.add_theme_stylebox_override("pressed", x_norm)
	UITheme.attach_tap_feedback(close_btn)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_back()
		_close()
	)
	_card_root.add_child(close_btn)


func show_update(info: Dictionary) -> void:
	var ver_name: String = String(info.get("version_name", "New"))
	_version_pill_lbl.text = "What's New (v%s)" % ver_name

	var size_mb: float = float(info.get("size_mb", 0.0))
	if size_mb > 0.1:
		_update_btn.text = "⬇  Update Now (%.1f MB)" % size_mb
	else:
		_update_btn.text = "⬇  Update Now"

	# Populate bulleted checklist with green checkmark icons
	for child in _notes_box.get_children():
		child.queue_free()

	var items: Array = info.get("notes_list", []) as Array
	if items.is_empty():
		var fallback: String = String(info.get("notes", "")).strip_edges()
		if fallback.is_empty():
			items = ["New improvements and polish", "Bug fixes & stability updates"]
		else:
			items = [fallback]

	var max_items: int = mini(4, items.size())
	for i in max_items:
		var line_txt: String = String(items[i]).strip_edges()
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var chk: _GreenCheckIcon = _GreenCheckIcon.new()
		chk.custom_minimum_size = Vector2(22, 22)
		chk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(chk)

		var lbl: Label = Label.new()
		lbl.text = line_txt
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.add_theme_color_override("font_color", ComicUI.BROWN_TEXT)
		row.add_child(lbl)
		_notes_box.add_child(row)

	visible = true
	_card_root.pivot_offset = _card_root.size * 0.5
	Tweens2D.add_appear(create_tween(), _card_root, {"default_scale": Vector2.ONE, "duration": 0.48})


func _close() -> void:
	UpdateChecker.dismiss_popup()
	visible = false
	dismissed.emit()


class _CloudUploadIcon extends Control:
	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var col: Color = Color(0.16, 0.78, 0.16, 1.0)
		var ink: Color = Color(0.06, 0.14, 0.06, 1.0)
		# Dark outline cloud
		draw_circle(Vector2(w * 0.30, h * 0.58), h * 0.28, ink)
		draw_circle(Vector2(w * 0.50, h * 0.36), h * 0.33, ink)
		draw_circle(Vector2(w * 0.72, h * 0.58), h * 0.26, ink)
		draw_rect(Rect2(w * 0.28, h * 0.54, w * 0.46, h * 0.32), ink, true)
		# Inner green cloud fill
		draw_circle(Vector2(w * 0.30, h * 0.58), h * 0.22, col)
		draw_circle(Vector2(w * 0.50, h * 0.36), h * 0.27, col)
		draw_circle(Vector2(w * 0.72, h * 0.58), h * 0.20, col)
		draw_rect(Rect2(w * 0.28, h * 0.52, w * 0.46, h * 0.28), col, true)
		# Crisp white upload arrow
		var cx: float = w * 0.51
		var pts: PackedVector2Array = PackedVector2Array([
			Vector2(cx, h * 0.22),
			Vector2(cx + w * 0.15, h * 0.48),
			Vector2(cx + w * 0.06, h * 0.48),
			Vector2(cx + w * 0.06, h * 0.72),
			Vector2(cx - w * 0.06, h * 0.72),
			Vector2(cx - w * 0.06, h * 0.48),
			Vector2(cx - w * 0.15, h * 0.48),
		])
		draw_colored_polygon(pts, Color.WHITE)


class _GreenCheckIcon extends Control:
	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.48
		draw_circle(c, r, Color(0.06, 0.24, 0.06, 1.0))
		draw_circle(c, r - 1.8, Color(0.14, 0.72, 0.16, 1.0))
		var pts: PackedVector2Array = PackedVector2Array([
			c + Vector2(-r * 0.42, r * 0.02),
			c + Vector2(-r * 0.10, r * 0.34),
			c + Vector2(r * 0.44, -r * 0.30),
		])
		draw_polyline(pts, Color.WHITE, 2.8, true)
