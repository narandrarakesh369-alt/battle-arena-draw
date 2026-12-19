class_name HomeParallaxStage
extends Control
## Polished Android-friendly 2D cartoon parallax stage for Battle Arena Draw's Home Screen.
## Combines:
## - Sunlit sky, rotating sun rays, and moving cartoon clouds
## - 3-layer parallax rolling hills & distant fortress towers
## - AnimatedSprite2D waving Red & Blue flags (+ AnimationPlayer pole sway)
## - AnimatedSprite2D Red & Blue soldier squads with real idle & march SpriteFrames
## - Skeleton2D + Bone2D hero champions driven by AnimationPlayer
## - Lightweight CPUParticles2D dust puffs & floating sunlit sparkles

var _time: float = 0.0
var _clouds: Array[Dictionary] = []
var _red_sprites: Array[AnimatedSprite2D] = []
var _blue_sprites: Array[AnimatedSprite2D] = []
var _red_hero: SkeletalSoldier
var _blue_hero: SkeletalSoldier
var _red_flag_pivot: Node2D
var _blue_flag_pivot: Node2D
var _stage_anim: AnimationPlayer
var _red_dust: CPUParticles2D
var _blue_dust: CPUParticles2D
var _sparkles: CPUParticles2D

var _phase_timer: float = 0.0
var _is_marching: bool = true
var _march_offset: float = 0.0  # 0.0 = outer flanks, 1.0 = battle clash readiness


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	set_anchors_preset(Control.PRESET_FULL_RECT)

	_spawn_clouds()
	_spawn_flags()
	_spawn_soldiers()
	_spawn_particles()
	_build_flag_sway_animation()
	_layout_stage()
	resized.connect(_layout_stage)


func _process(delta: float) -> void:
	_time += delta
	var s: Vector2 = size
	if s.x <= 4.0 or s.y <= 4.0:
		return

	# Drift clouds smoothly across the sky
	for c in _clouds:
		var spr: Sprite2D = c["node"] as Sprite2D
		var spd: float = float(c["speed"])
		spr.position.x += spd * delta
		if spr.position.x > s.x + 180.0:
			spr.position.x = -180.0
		spr.position.y = float(c["ny"]) * s.y + sin(_time * 0.6 + float(c["phase"])) * 4.5

	# Cycle squads smoothly between marching and animated idle stance
	_phase_timer += delta
	if _is_marching:
		_march_offset = minf(1.0, _march_offset + delta * 0.16)
		if _phase_timer >= 4.2:
			_is_marching = false
			_phase_timer = 0.0
			_set_squad_animation(&"idle")
	else:
		if _phase_timer >= 2.8:
			_is_marching = true
			_phase_timer = 0.0
			_march_offset = 0.0
			_set_squad_animation(&"march")

	_position_armies()
	queue_redraw()


func _set_squad_animation(anim_name: StringName) -> void:
	for spr in _red_sprites:
		spr.play(String(anim_name))
	for spr in _blue_sprites:
		spr.play(String(anim_name))
	if _red_hero != null:
		_red_hero.play_anim(anim_name)
	if _blue_hero != null:
		_blue_hero.play_anim(anim_name)
	var emit: bool = anim_name == &"march"
	if _red_dust != null:
		_red_dust.emitting = emit
	if _blue_dust != null:
		_blue_dust.emitting = emit


func _spawn_clouds() -> void:
	var c1: Texture2D = load("res://assets/sprites/cloud_1.png") as Texture2D
	var c2: Texture2D = load("res://assets/sprites/cloud_2.png") as Texture2D
	var defs: Array = [
		[c1, 0.12, 0.13, 22.0, 0.85],
		[c2, 0.44, 0.10, 14.0, 0.65],
		[c1, 0.78, 0.17, 19.0, 0.78],
		[c2, 0.28, 0.24, 11.0, 0.56],
		[c2, 0.90, 0.22, 16.0, 0.62],
	]
	for i in defs.size():
		var item: Array = defs[i] as Array
		var spr: Sprite2D = Sprite2D.new()
		spr.texture = item[0] as Texture2D
		spr.modulate = Color(1.0, 1.0, 1.0, 0.90)
		var sc: float = float(item[4])
		spr.scale = Vector2(sc, sc)
		add_child(spr)
		_clouds.append({
			"node": spr,
			"nx": float(item[1]),
			"ny": float(item[2]),
			"speed": float(item[3]),
			"phase": float(i) * 1.3,
		})


func _spawn_flags() -> void:
	var red_frames: SpriteFrames = _make_strip_frames("res://assets/sprites/red_flag_wave.png", 4, 128, 80, 8.0, "wave")
	var blue_frames: SpriteFrames = _make_strip_frames("res://assets/sprites/blue_flag_wave.png", 4, 128, 80, 8.0, "wave")

	_red_flag_pivot = _create_flag_pole("RedFlagPivot", red_frames, false)
	add_child(_red_flag_pivot)

	_blue_flag_pivot = _create_flag_pole("BlueFlagPivot", blue_frames, true)
	add_child(_blue_flag_pivot)


func _create_flag_pole(node_name: String, frames: SpriteFrames, flip_left: bool) -> Node2D:
	var pivot: Node2D = Node2D.new()
	pivot.name = node_name

	# Wooden pole with ink outline & gold finial sphere
	var pole_bg: Line2D = Line2D.new()
	pole_bg.points = PackedVector2Array([Vector2(0, 0), Vector2(0, -108)])
	pole_bg.width = 9.0
	pole_bg.default_color = Color(0.118, 0.141, 0.188, 1.0)
	pivot.add_child(pole_bg)

	var pole_fg: Line2D = Line2D.new()
	pole_fg.points = PackedVector2Array([Vector2(0, 0), Vector2(0, -108)])
	pole_fg.width = 5.0
	pole_fg.default_color = Color(0.56, 0.38, 0.22, 1.0)
	pivot.add_child(pole_fg)

	var flag_spr: AnimatedSprite2D = AnimatedSprite2D.new()
	flag_spr.sprite_frames = frames
	flag_spr.centered = false
	flag_spr.flip_h = flip_left
	flag_spr.position = Vector2(-78.0 if flip_left else -6.0, -106.0)
	flag_spr.scale = Vector2(0.68, 0.68)
	flag_spr.play("wave")
	pivot.add_child(flag_spr)

	var finial: Polygon2D = Polygon2D.new()
	finial.color = Color(0.957, 0.714, 0.133, 1.0)
	var pts: PackedVector2Array = PackedVector2Array()
	for i in 10:
		var a: float = (float(i) / 10.0) * TAU
		pts.append(Vector2(cos(a) * 6.5, sin(a) * 6.5))
	finial.polygon = pts
	finial.position = Vector2(0.0, -111.0)
	pivot.add_child(finial)

	return pivot


func _spawn_soldiers() -> void:
	var red_frames: SpriteFrames = _make_soldier_frames("red")
	var blue_frames: SpriteFrames = _make_soldier_frames("blue")

	for i in 3:
		var rs: AnimatedSprite2D = AnimatedSprite2D.new()
		rs.sprite_frames = red_frames
		rs.scale = Vector2(0.76, 0.76)
		rs.play("march")
		rs.frame = i % 6
		add_child(rs)
		_red_sprites.append(rs)

	for i in 3:
		var bs: AnimatedSprite2D = AnimatedSprite2D.new()
		bs.sprite_frames = blue_frames
		bs.scale = Vector2(0.76, 0.76)
		bs.play("march")
		bs.frame = (i + 2) % 6
		add_child(bs)
		_blue_sprites.append(bs)

	# Articulated Skeleton2D + Bone2D hero champions leading each side!
	_red_hero = SkeletalSoldier.new()
	_red_hero.setup(0)
	_red_hero.scale = Vector2(1.06, 1.06)
	add_child(_red_hero)

	_blue_hero = SkeletalSoldier.new()
	_blue_hero.setup(1)
	_blue_hero.scale = Vector2(-1.06, 1.06)
	add_child(_blue_hero)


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
	_sparkles.lifetime = 3.8
	_sparkles.preprocess = 2.0
	_sparkles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_sparkles.emission_rect_extents = Vector2(620.0, 220.0)
	_sparkles.direction = Vector2(0.25, -1.0)
	_sparkles.spread = 38.0
	_sparkles.gravity = Vector2(0.0, -6.0)
	_sparkles.initial_velocity_min = 8.0
	_sparkles.initial_velocity_max = 22.0
	_sparkles.scale_amount_min = 0.25
	_sparkles.scale_amount_max = 0.62
	_sparkles.color = Color(1.0, 0.96, 0.72, 0.72)
	add_child(_sparkles)


func _make_dust_emitter(tex: Texture2D, dir: Vector2) -> CPUParticles2D:
	var p: CPUParticles2D = CPUParticles2D.new()
	p.texture = tex
	p.amount = 10
	p.lifetime = 0.75
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(52.0, 6.0)
	p.direction = dir
	p.spread = 35.0
	p.gravity = Vector2(0.0, -18.0)
	p.initial_velocity_min = 18.0
	p.initial_velocity_max = 42.0
	p.scale_amount_min = 0.32
	p.scale_amount_max = 0.78
	p.color = Color(0.95, 0.92, 0.82, 0.55)
	p.emitting = true
	return p


func _build_flag_sway_animation() -> void:
	_stage_anim = AnimationPlayer.new()
	_stage_anim.name = "StageAnimationPlayer"
	add_child(_stage_anim)

	var sway: Animation = Animation.new()
	sway.length = 2.6
	sway.loop_mode = Animation.LOOP_LINEAR

	var t1: int = sway.add_track(Animation.TYPE_VALUE)
	sway.track_set_path(t1, NodePath("RedFlagPivot:rotation"))
	sway.track_insert_key(t1, 0.0, -0.04)
	sway.track_insert_key(t1, 1.3, 0.05)
	sway.track_insert_key(t1, 2.6, -0.04)

	var t2: int = sway.add_track(Animation.TYPE_VALUE)
	sway.track_set_path(t2, NodePath("BlueFlagPivot:rotation"))
	sway.track_insert_key(t2, 0.0, 0.05)
	sway.track_insert_key(t2, 1.3, -0.04)
	sway.track_insert_key(t2, 2.6, 0.05)

	var lib: AnimationLibrary = AnimationLibrary.new()
	lib.add_animation("sway", sway)
	_stage_anim.add_animation_library("", lib)
	_stage_anim.play("sway")


func _layout_stage() -> void:
	var s: Vector2 = size
	if s.x <= 4.0 or s.y <= 4.0:
		return
	for c in _clouds:
		var spr: Sprite2D = c["node"] as Sprite2D
		spr.position = Vector2(float(c["nx"]) * s.x, float(c["ny"]) * s.y)

	var ground_y: float = s.y * 0.83
	if _red_flag_pivot != null:
		_red_flag_pivot.position = Vector2(s.x * 0.075, ground_y + 4.0)
	if _blue_flag_pivot != null:
		_blue_flag_pivot.position = Vector2(s.x * 0.925, ground_y + 4.0)
	if _sparkles != null:
		_sparkles.position = Vector2(s.x * 0.5, s.y * 0.42)
		_sparkles.emission_rect_extents = Vector2(s.x * 0.48, s.y * 0.34)
	_position_armies()


func _position_armies() -> void:
	var s: Vector2 = size
	var ground_y: float = s.y * 0.83
	var shift: float = lerpf(-34.0, 26.0, smoothstep(0.0, 1.0, _march_offset))

	var red_hero_x: float = s.x * 0.33 + shift
	var blue_hero_x: float = s.x * 0.67 - shift

	if _red_hero != null:
		_red_hero.position = Vector2(red_hero_x, ground_y + 8.0)
	if _blue_hero != null:
		_blue_hero.position = Vector2(blue_hero_x, ground_y + 8.0)

	for i in _red_sprites.size():
		var ox: float = -76.0 - float(i) * 58.0
		var oy: float = 4.0 + (float(i % 2) * 10.0)
		_red_sprites[i].position = Vector2(red_hero_x + ox, ground_y - 24.0 + oy)

	for i in _blue_sprites.size():
		var ox: float = 76.0 + float(i) * 58.0
		var oy: float = 4.0 + (float(i % 2) * 10.0)
		_blue_sprites[i].position = Vector2(blue_hero_x + ox, ground_y - 24.0 + oy)

	if _red_dust != null:
		_red_dust.position = Vector2(red_hero_x - 86.0, ground_y + 10.0)
	if _blue_dust != null:
		_blue_dust.position = Vector2(blue_hero_x + 86.0, ground_y + 10.0)


func _make_soldier_frames(team: String) -> SpriteFrames:
	var sf: SpriteFrames = SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	_add_sheet_anim(sf, "idle", "res://assets/sprites/%s_soldier_idle.png" % team, 4, 96, 96, 5.5)
	_add_sheet_anim(sf, "march", "res://assets/sprites/%s_soldier_march.png" % team, 6, 96, 96, 10.0)
	return sf


func _make_strip_frames(path: String, count: int, fw: int, fh: int, fps: float, anim_name: String) -> SpriteFrames:
	var sf: SpriteFrames = SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	_add_sheet_anim(sf, anim_name, path, count, fw, fh, fps)
	return sf


func _add_sheet_anim(sf: SpriteFrames, anim_name: String, path: String, count: int, fw: int, fh: int, fps: float) -> void:
	var tex: Texture2D = load(path) as Texture2D
	sf.add_animation(anim_name)
	sf.set_animation_speed(anim_name, fps)
	sf.set_animation_loop(anim_name, true)
	if tex == null:
		return
	for i in count:
		var atlas: AtlasTexture = AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(float(i * fw), 0.0, float(fw), float(fh))
		sf.add_frame(anim_name, atlas)


func _draw() -> void:
	var s: Vector2 = size
	if s.x <= 2.0 or s.y <= 2.0:
		return

	# 1. Bright cartoon sky gradient (warm daylight bands)
	var bands: Array = [
		[0.00, 0.25, Color(0.54, 0.78, 0.99, 1.0)],
		[0.25, 0.50, Color(0.69, 0.86, 1.00, 1.0)],
		[0.50, 0.76, Color(0.84, 0.93, 1.00, 1.0)],
		[0.76, 1.00, Color(0.96, 0.97, 0.94, 1.0)],
	]
	for b in bands:
		draw_rect(Rect2(0.0, float(b[0]) * s.y, s.x, (float(b[1]) - float(b[0])) * s.y + 2.0), b[2] as Color, true)

	# 2. Sun & rotating cartoon sunburst rays
	var sun_c: Vector2 = Vector2(s.x * 0.50, s.y * 0.23)
	for i in 12:
		var a: float = _time * 0.08 + float(i) * (TAU / 12.0)
		var ray: PackedVector2Array = PackedVector2Array([
			sun_c,
			sun_c + Vector2(cos(a - 0.11), sin(a - 0.11)) * (s.x * 0.55),
			sun_c + Vector2(cos(a + 0.11), sin(a + 0.11)) * (s.x * 0.55),
		])
		draw_colored_polygon(ray, Color(1.0, 0.98, 0.82, 0.12))
	draw_circle(sun_c, 74.0, Color(1.0, 0.95, 0.65, 0.28))
	draw_circle(sun_c, 48.0, Color(1.0, 0.96, 0.74, 0.92))

	# Gentle parallax pan wave
	var pan_far: float = sin(_time * 0.22) * 18.0
	var pan_mid: float = sin(_time * 0.30 + 0.8) * 32.0
	var pan_near: float = sin(_time * 0.38 + 1.5) * 46.0

	# 3. Far mountains layer
	_draw_hill_layer(s, s.y * 0.62, 42.0, 2.2, pan_far, Color(0.65, 0.78, 0.90, 1.0))

	# 4. Distant cartoon fortress silhouettes on left (Red) & right (Blue) ridges
	_draw_distant_keep(Vector2(s.x * 0.14 + pan_mid * 0.4, s.y * 0.65), Color(0.64, 0.48, 0.54, 0.70), Color(0.88, 0.28, 0.28, 0.8))
	_draw_distant_keep(Vector2(s.x * 0.86 + pan_mid * 0.4, s.y * 0.65), Color(0.46, 0.56, 0.74, 0.70), Color(0.20, 0.48, 0.90, 0.8))

	# 5. Mid rolling green hills
	_draw_hill_layer(s, s.y * 0.70, 30.0, 3.0, pan_mid, Color(0.56, 0.80, 0.52, 1.0))

	# 6. Near sunlit grassy meadow + battlefield edge
	_draw_hill_layer(s, s.y * 0.78, 16.0, 3.6, pan_near, Color(0.42, 0.72, 0.40, 1.0))
	draw_rect(Rect2(0.0, s.y * 0.80, s.x, s.y * 0.20), Color(0.82, 0.88, 0.74, 1.0), true)
	draw_rect(Rect2(0.0, s.y * 0.80, s.x, 8.0), Color(0.36, 0.64, 0.34, 1.0), true)

	# Subtle sandy battleground lane with faint Red/Blue territory tint & center dashed line
	var lane_y: float = s.y * 0.81
	draw_rect(Rect2(0.0, lane_y, s.x * 0.5, s.y - lane_y), Color(0.95, 0.30, 0.28, 0.08), true)
	draw_rect(Rect2(s.x * 0.5, lane_y, s.x * 0.5, s.y - lane_y), Color(0.18, 0.48, 0.92, 0.08), true)
	var cx: float = s.x * 0.5
	var dy: float = lane_y + 10.0
	while dy < s.y - 8.0:
		draw_line(Vector2(cx, dy), Vector2(cx, minf(dy + 12.0, s.y - 6.0)), Color(1.0, 1.0, 1.0, 0.68), 3.0)
		dy += 22.0


func _draw_hill_layer(s: Vector2, base_y: float, amp: float, waves: float, phase_px: float, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	var steps: int = 28
	pts.append(Vector2(-40.0, s.y + 4.0))
	for i in range(steps + 1):
		var u: float = float(i) / float(steps)
		var x: float = u * (s.x + 80.0) - 40.0
		var y: float = base_y + sin((u * waves + phase_px * 0.0025) * TAU) * amp
		pts.append(Vector2(x, y))
	pts.append(Vector2(s.x + 40.0, s.y + 4.0))
	draw_colored_polygon(pts, col)


func _draw_distant_keep(base_pos: Vector2, stone_col: Color, flag_col: Color) -> void:
	draw_rect(Rect2(base_pos.x - 28.0, base_pos.y - 36.0, 56.0, 44.0), stone_col, true)
	draw_rect(Rect2(base_pos.x - 36.0, base_pos.y - 52.0, 18.0, 60.0), stone_col.darkened(0.08), true)
	draw_rect(Rect2(base_pos.x + 18.0, base_pos.y - 52.0, 18.0, 60.0), stone_col.darkened(0.08), true)
	# Tiny fluttering pennant on turret
	var wave: float = sin(_time * 4.5 + base_pos.x * 0.02) * 3.0
	draw_line(Vector2(base_pos.x - 27.0, base_pos.y - 52.0), Vector2(base_pos.x - 27.0, base_pos.y - 72.0), stone_col.darkened(0.25), 2.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(base_pos.x - 27.0, base_pos.y - 72.0),
		Vector2(base_pos.x - 10.0, base_pos.y - 66.0 + wave),
		Vector2(base_pos.x - 27.0, base_pos.y - 60.0),
	]), flag_col)
