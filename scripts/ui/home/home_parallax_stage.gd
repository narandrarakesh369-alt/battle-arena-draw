class_name HomeParallaxStage
extends Control
## Lush 2D cartoon battlefield stage featuring the full Red & Blue chibi armored armies
## (Infantry, Archer, Spearman, Shieldman, Heavy, Commander), waving crown flags,
## drifting cartoon clouds, parallax valley backdrop, and CPUParticles2D effects.

var _time: float = 0.0
var _bg_tex: TextureRect
var _clouds: Array[Dictionary] = []
var _red_units: Array[Dictionary] = []
var _blue_units: Array[Dictionary] = []
var _red_flag_pivot: Node2D
var _blue_flag_pivot: Node2D
var _stage_anim: AnimationPlayer
var _red_dust: CPUParticles2D
var _blue_dust: CPUParticles2D
var _sparkles: CPUParticles2D

var _phase_timer: float = 0.0
var _is_marching: bool = true
var _march_offset: float = 0.0

const ARMY_LAYOUT: Array = [
	# [unit_id, norm_x_from_left, norm_y, scale_mult]
	["commander", 0.30, 0.80, 0.72],
	["heavy_warrior", 0.21, 0.76, 0.68],
	["shield_bearer", 0.26, 0.66, 0.56],
	["infantry", 0.14, 0.73, 0.56],
	["spearman", 0.18, 0.61, 0.52],
	["archer", 0.12, 0.56, 0.48],
]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_bg_tex = TextureRect.new()
	_bg_tex.texture = load("res://assets/sprites/home_bg_valley.jpg") as Texture2D
	_bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_tex)

	_spawn_clouds()
	_spawn_flags()
	_spawn_chibi_armies()
	_spawn_particles()
	_build_flag_sway_animation()
	_layout_stage()
	resized.connect(_layout_stage)


func _process(delta: float) -> void:
	_time += delta
	var s: Vector2 = size
	if s.x <= 4.0 or s.y <= 4.0:
		return

	# Subtle parallax breathing pan on valley background
	if _bg_tex != null:
		var pan_x: float = sin(_time * 0.24) * 14.0
		var pan_y: float = cos(_time * 0.18) * 5.0
		_bg_tex.position = Vector2(-24.0 + pan_x, -12.0 + pan_y)
		_bg_tex.size = s + Vector2(48.0, 24.0)

	# Drift clouds across upper sky
	for c in _clouds:
		var spr: Sprite2D = c["node"] as Sprite2D
		spr.position.x += float(c["speed"]) * delta
		if spr.position.x > s.x + 180.0:
			spr.position.x = -180.0
		spr.position.y = float(c["ny"]) * s.y + sin(_time * 0.55 + float(c["phase"])) * 4.0

	# Alternate cleanly between marching forward and animated idle stance
	_phase_timer += delta
	if _is_marching:
		_march_offset = minf(1.0, _march_offset + delta * 0.18)
		if _phase_timer >= 4.0:
			_is_marching = false
			_phase_timer = 0.0
			_set_dust_emitting(false)
	else:
		if _phase_timer >= 2.6:
			_is_marching = true
			_phase_timer = 0.0
			_march_offset = 0.0
			_set_dust_emitting(true)

	_animate_armies()


func _set_dust_emitting(emit: bool) -> void:
	if _red_dust != null:
		_red_dust.emitting = emit
	if _blue_dust != null:
		_blue_dust.emitting = emit


func _spawn_clouds() -> void:
	var c1: Texture2D = load("res://assets/sprites/cloud_1.png") as Texture2D
	var c2: Texture2D = load("res://assets/sprites/cloud_2.png") as Texture2D
	var defs: Array = [
		[c1, 0.22, 0.10, 14.0, 0.62, 0.36],
		[c2, 0.62, 0.08, 10.0, 0.52, 0.32],
		[c1, 0.85, 0.16, 17.0, 0.58, 0.28],
	]
	for i in defs.size():
		var item: Array = defs[i] as Array
		var spr: Sprite2D = Sprite2D.new()
		spr.texture = item[0] as Texture2D
		spr.modulate = Color(1.0, 1.0, 1.0, float(item[5]))
		var sc: float = float(item[4])
		spr.scale = Vector2(sc, sc)
		add_child(spr)
		_clouds.append({
			"node": spr,
			"nx": float(item[1]),
			"ny": float(item[2]),
			"speed": float(item[3]),
			"phase": float(i) * 1.4,
		})


func _spawn_flags() -> void:
	var red_frames: SpriteFrames = _make_strip_frames("res://assets/sprites/red_flag_wave.png", 4, 136, 88, 8.0, "wave")
	var blue_frames: SpriteFrames = _make_strip_frames("res://assets/sprites/blue_flag_wave.png", 4, 136, 88, 8.0, "wave")

	_red_flag_pivot = _create_flag_pole("RedFlagPivot", red_frames, false, 0.20)
	add_child(_red_flag_pivot)

	_blue_flag_pivot = _create_flag_pole("BlueFlagPivot", blue_frames, true, -0.20)
	add_child(_blue_flag_pivot)


func _create_flag_pole(node_name: String, frames: SpriteFrames, flip_left: bool, base_tilt: float) -> Node2D:
	var pivot: Node2D = Node2D.new()
	pivot.name = node_name
	pivot.rotation = base_tilt

	var pole_bg: Line2D = Line2D.new()
	pole_bg.points = PackedVector2Array([Vector2(0, 0), Vector2(0, -196)])
	pole_bg.width = 10.0
	pole_bg.default_color = Color(0.09, 0.11, 0.15, 1.0)
	pivot.add_child(pole_bg)

	var pole_fg: Line2D = Line2D.new()
	pole_fg.points = PackedVector2Array([Vector2(0, 0), Vector2(0, -196)])
	pole_fg.width = 5.4
	pole_fg.default_color = Color(0.60, 0.40, 0.22, 1.0)
	pivot.add_child(pole_fg)

	var flag_spr: AnimatedSprite2D = AnimatedSprite2D.new()
	flag_spr.sprite_frames = frames
	flag_spr.centered = false
	flag_spr.flip_h = flip_left
	flag_spr.position = Vector2(-128.0 if flip_left else -6.0, -194.0)
	flag_spr.scale = Vector2(0.98, 0.98)
	flag_spr.play("wave")
	pivot.add_child(flag_spr)

	var finial: Polygon2D = Polygon2D.new()
	finial.color = Color(0.98, 0.76, 0.16, 1.0)
	var pts: PackedVector2Array = PackedVector2Array()
	for i in 10:
		var a: float = (float(i) / 10.0) * TAU
		pts.append(Vector2(cos(a) * 7.5, sin(a) * 7.5))
	finial.polygon = pts
	finial.position = Vector2(0.0, -200.0)
	pivot.add_child(finial)
	return pivot


func _spawn_chibi_armies() -> void:
	# Sort back-to-front by norm_y so foreground Heavy & Commander overlap cleanly
	var sorted_layout: Array = ARMY_LAYOUT.duplicate()
	sorted_layout.sort_custom(func(a: Array, b: Array) -> bool:
		return float(a[2]) < float(b[2])
	)

	for i in sorted_layout.size():
		var spec: Array = sorted_layout[i] as Array
		var uid: StringName = StringName(spec[0])
		var nx: float = float(spec[1])
		var ny: float = float(spec[2])
		var sc: float = float(spec[3])
		_red_units.append(_make_warrior_node(uid, 0, nx, ny, sc, float(i) * 0.95))
		_blue_units.append(_make_warrior_node(uid, 1, 1.0 - nx, ny, sc, float(i) * 0.95 + 0.5))


func _make_warrior_node(uid: StringName, team: int, nx: float, ny: float, sc: float, phase: float) -> Dictionary:
	var holder: Node2D = Node2D.new()
	var sh: Polygon2D = Polygon2D.new()
	sh.color = Color(0.09, 0.12, 0.18, 0.22)
	var pts: PackedVector2Array = PackedVector2Array()
	for k in 14:
		var a: float = (float(k) / 14.0) * TAU
		pts.append(Vector2(cos(a) * 42.0 * sc, sin(a) * 10.0 * sc))
	sh.polygon = pts
	holder.add_child(sh)

	var spr: Sprite2D = Sprite2D.new()
	spr.texture = UnitRenderer.get_unit_texture(uid, team)
	spr.centered = true
	spr.offset = Vector2(0.0, -70.0)
	var facing: float = 1.0 if team == 0 else -1.0
	spr.scale = Vector2(facing * sc, sc)
	holder.add_child(spr)

	add_child(holder)
	return {
		"holder": holder,
		"sprite": spr,
		"team": team,
		"nx": nx,
		"ny": ny,
		"base_scale": sc,
		"phase": phase,
	}


func _spawn_particles() -> void:
	var dust_tex: Texture2D = load("res://assets/sprites/particle_dot.png") as Texture2D
	var spark_tex: Texture2D = load("res://assets/sprites/sparkle_star.png") as Texture2D

	_red_dust = _make_dust_emitter(dust_tex, Vector2(-1.0, -0.35))
	add_child(_red_dust)
	_blue_dust = _make_dust_emitter(dust_tex, Vector2(1.0, -0.35))
	add_child(_blue_dust)

	_sparkles = CPUParticles2D.new()
	_sparkles.texture = spark_tex
	_sparkles.amount = 14
	_sparkles.lifetime = 3.6
	_sparkles.preprocess = 2.0
	_sparkles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_sparkles.emission_rect_extents = Vector2(600.0, 220.0)
	_sparkles.direction = Vector2(0.2, -1.0)
	_sparkles.spread = 36.0
	_sparkles.gravity = Vector2(0.0, -5.0)
	_sparkles.initial_velocity_min = 6.0
	_sparkles.initial_velocity_max = 18.0
	_sparkles.scale_amount_min = 0.24
	_sparkles.scale_amount_max = 0.56
	_sparkles.color = Color(1.0, 0.96, 0.72, 0.78)
	add_child(_sparkles)


func _make_dust_emitter(tex: Texture2D, dir: Vector2) -> CPUParticles2D:
	var p: CPUParticles2D = CPUParticles2D.new()
	p.texture = tex
	p.amount = 10
	p.lifetime = 0.72
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(72.0, 10.0)
	p.direction = dir
	p.spread = 34.0
	p.gravity = Vector2(0.0, -16.0)
	p.initial_velocity_min = 18.0
	p.initial_velocity_max = 42.0
	p.scale_amount_min = 0.34
	p.scale_amount_max = 0.78
	p.color = Color(0.96, 0.92, 0.80, 0.58)
	p.emitting = true
	return p


func _build_flag_sway_animation() -> void:
	_stage_anim = AnimationPlayer.new()
	_stage_anim.name = "StageAnimationPlayer"
	add_child(_stage_anim)

	var sway: Animation = Animation.new()
	sway.length = 2.8
	sway.loop_mode = Animation.LOOP_LINEAR

	var t1: int = sway.add_track(Animation.TYPE_VALUE)
	sway.track_set_path(t1, NodePath("RedFlagPivot:rotation"))
	sway.track_insert_key(t1, 0.0, 0.16)
	sway.track_insert_key(t1, 1.4, 0.24)
	sway.track_insert_key(t1, 2.8, 0.16)

	var t2: int = sway.add_track(Animation.TYPE_VALUE)
	sway.track_set_path(t2, NodePath("BlueFlagPivot:rotation"))
	sway.track_insert_key(t2, 0.0, -0.16)
	sway.track_insert_key(t2, 1.4, -0.24)
	sway.track_insert_key(t2, 2.8, -0.16)

	var lib: AnimationLibrary = AnimationLibrary.new()
	lib.add_animation("sway", sway)
	_stage_anim.add_animation_library("", lib)
	_stage_anim.play("sway")


func _layout_stage() -> void:
	var s: Vector2 = size
	if s.x <= 4.0 or s.y <= 4.0:
		return
	if _bg_tex != null:
		_bg_tex.position = Vector2(-24.0, -12.0)
		_bg_tex.size = s + Vector2(48.0, 24.0)
	for c in _clouds:
		var spr: Sprite2D = c["node"] as Sprite2D
		spr.position = Vector2(float(c["nx"]) * s.x, float(c["ny"]) * s.y)
	if _red_flag_pivot != null:
		_red_flag_pivot.position = Vector2(s.x * 0.015, s.y * 0.78)
	if _blue_flag_pivot != null:
		_blue_flag_pivot.position = Vector2(s.x * 0.985, s.y * 0.78)
	if _sparkles != null:
		_sparkles.position = Vector2(s.x * 0.5, s.y * 0.44)
		_sparkles.emission_rect_extents = Vector2(s.x * 0.48, s.y * 0.34)
	_animate_armies()


func _animate_armies() -> void:
	var s: Vector2 = size
	var shift: float = lerpf(-18.0, 18.0, smoothstep(0.0, 1.0, _march_offset))

	for list in [_red_units, _blue_units]:
		for item in list:
			var holder: Node2D = item["holder"] as Node2D
			var spr: Sprite2D = item["sprite"] as Sprite2D
			var team: int = int(item["team"])
			var dir: float = 1.0 if team == 0 else -1.0
			var sc: float = float(item["base_scale"])
			var ph: float = float(item["phase"])
			holder.position = Vector2(float(item["nx"]) * s.x + shift * dir, float(item["ny"]) * s.y)

			if _is_marching:
				var bob: float = -absf(sin(_time * 8.0 + ph)) * 8.5 * sc
				spr.position.y = bob
				spr.rotation = sin(_time * 8.0 + ph) * 0.08 * dir
				var sx: float = 1.0 + sin(_time * 16.0 + ph) * 0.035
				var sy: float = 1.0 - sin(_time * 16.0 + ph) * 0.035
				spr.scale = Vector2(dir * sc * sx, sc * sy)
			else:
				var breath: float = sin(_time * 2.8 + ph)
				spr.position.y = 0.0
				spr.rotation = breath * 0.02 * dir
				spr.scale = Vector2(dir * sc * (1.0 - breath * 0.02), sc * (1.0 + breath * 0.025))

	if _red_dust != null:
		_red_dust.position = Vector2(s.x * 0.18 + shift, s.y * 0.78)
	if _blue_dust != null:
		_blue_dust.position = Vector2(s.x * 0.82 - shift, s.y * 0.78)


func _make_strip_frames(path: String, count: int, fw: int, fh: int, fps: float, anim_name: String) -> SpriteFrames:
	var sf: SpriteFrames = SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	var tex: Texture2D = load(path) as Texture2D
	sf.add_animation(anim_name)
	sf.set_animation_speed(anim_name, fps)
	sf.set_animation_loop(anim_name, true)
	if tex != null:
		for i in count:
			var atlas: AtlasTexture = AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = Rect2(float(i * fw), 0.0, float(fw), float(fh))
			sf.add_frame(anim_name, atlas)
	return sf
