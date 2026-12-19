class_name HomeParallaxStage
extends Control
## Lush 2D cartoon battlefield stage matching the target Battle Arena Draw home screen.
## Layers:
## 1. Cohesive cliff-castle valley backdrop (home_bg_valley.jpg) with subtle parallax drift
## 2. Drifting translucent cartoon clouds near top sky
## 3. Large angled waving Red (golden crown) & Blue (white crest) AnimatedSprite2D flags
##    with AnimationPlayer flagpole sway
## 4. Rear archer squads (AnimatedSprite2D, 4-frame archer idle)
## 5. Frontline melee stick-warrior squads (AnimatedSprite2D, 4f idle + 6f march)
## 6. Hero Skeleton2D + Bone2D champions (AnimationPlayer idle + march)
## 7. Lightweight Android-safe CPUParticles2D dust puffs & floating sunlit sparkles

var _time: float = 0.0
var _bg_tex: TextureRect
var _clouds: Array[Dictionary] = []
var _red_sprites: Array[AnimatedSprite2D] = []
var _blue_sprites: Array[AnimatedSprite2D] = []
var _red_archers: Array[AnimatedSprite2D] = []
var _blue_archers: Array[AnimatedSprite2D] = []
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
var _march_offset: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 1. Cohesive cel-shaded medieval cliff-castle valley illustration
	_bg_tex = TextureRect.new()
	_bg_tex.texture = load("res://assets/sprites/home_bg_valley.jpg") as Texture2D
	_bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_tex)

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

	# Subtle parallax breathing pan on the background illustration
	if _bg_tex != null:
		var pan_x: float = sin(_time * 0.24) * 14.0
		var pan_y: float = cos(_time * 0.18) * 5.0
		_bg_tex.position = Vector2(-24.0 + pan_x, -12.0 + pan_y)
		_bg_tex.size = s + Vector2(48.0, 24.0)

	# Moving cartoon clouds drifting across upper sky
	for c in _clouds:
		var spr: Sprite2D = c["node"] as Sprite2D
		spr.position.x += float(c["speed"]) * delta
		if spr.position.x > s.x + 180.0:
			spr.position.x = -180.0
		spr.position.y = float(c["ny"]) * s.y + sin(_time * 0.55 + float(c["phase"])) * 4.0

	# Cycle squads smoothly between marching forward and animated idle battle stance
	_phase_timer += delta
	if _is_marching:
		_march_offset = minf(1.0, _march_offset + delta * 0.18)
		if _phase_timer >= 4.0:
			_is_marching = false
			_phase_timer = 0.0
			_set_squad_animation(&"idle")
	else:
		if _phase_timer >= 2.6:
			_is_marching = true
			_phase_timer = 0.0
			_march_offset = 0.0
			_set_squad_animation(&"march")

	_position_armies()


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
		[c1, 0.22, 0.10, 14.0, 0.62, 0.38],
		[c2, 0.62, 0.08, 10.0, 0.52, 0.34],
		[c1, 0.85, 0.16, 17.0, 0.58, 0.30],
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

	_red_flag_pivot = _create_flag_pole("RedFlagPivot", red_frames, false, 0.24)
	add_child(_red_flag_pivot)

	_blue_flag_pivot = _create_flag_pole("BlueFlagPivot", blue_frames, true, -0.24)
	add_child(_blue_flag_pivot)


func _create_flag_pole(node_name: String, frames: SpriteFrames, flip_left: bool, base_tilt: float) -> Node2D:
	var pivot: Node2D = Node2D.new()
	pivot.name = node_name
	pivot.rotation = base_tilt

	var pole_bg: Line2D = Line2D.new()
	pole_bg.points = PackedVector2Array([Vector2(0, 0), Vector2(0, -186)])
	pole_bg.width = 10.0
	pole_bg.default_color = Color(0.09, 0.11, 0.15, 1.0)
	pivot.add_child(pole_bg)

	var pole_fg: Line2D = Line2D.new()
	pole_fg.points = PackedVector2Array([Vector2(0, 0), Vector2(0, -186)])
	pole_fg.width = 5.4
	pole_fg.default_color = Color(0.60, 0.40, 0.22, 1.0)
	pivot.add_child(pole_fg)

	var flag_spr: AnimatedSprite2D = AnimatedSprite2D.new()
	flag_spr.sprite_frames = frames
	flag_spr.centered = false
	flag_spr.flip_h = flip_left
	flag_spr.position = Vector2(-128.0 if flip_left else -6.0, -184.0)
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
	finial.position = Vector2(0.0, -190.0)
	pivot.add_child(finial)

	return pivot


func _spawn_soldiers() -> void:
	# Elevated rear archers matching the target composition
	var r_arch_sf: SpriteFrames = _make_strip_frames("res://assets/sprites/red_archer_idle.png", 4, 104, 104, 5.0, "idle")
	var b_arch_sf: SpriteFrames = _make_strip_frames("res://assets/sprites/blue_archer_idle.png", 4, 104, 104, 5.0, "idle")
	for i in 2:
		var ra: AnimatedSprite2D = AnimatedSprite2D.new()
		ra.sprite_frames = r_arch_sf
		ra.scale = Vector2(0.66 if i == 0 else 0.78, 0.66 if i == 0 else 0.78)
		ra.play("idle")
		ra.frame = i * 2
		add_child(ra)
		_red_archers.append(ra)

		var ba: AnimatedSprite2D = AnimatedSprite2D.new()
		ba.sprite_frames = b_arch_sf
		ba.scale = Vector2(0.66 if i == 0 else 0.78, 0.66 if i == 0 else 0.78)
		ba.play("idle")
		ba.frame = (i + 1) % 4
		add_child(ba)
		_blue_archers.append(ba)

	# Frontline AnimatedSprite2D squads (4f idle + 6f march)
	var red_frames: SpriteFrames = _make_soldier_frames("red")
	var blue_frames: SpriteFrames = _make_soldier_frames("blue")
	for i in 3:
		var rs: AnimatedSprite2D = AnimatedSprite2D.new()
		rs.sprite_frames = red_frames
		var sc: float = 0.88 + float(i) * 0.14
		rs.scale = Vector2(sc, sc)
		rs.play("march")
		rs.frame = i * 2 % 6
		add_child(rs)
		_red_sprites.append(rs)

		var bs: AnimatedSprite2D = AnimatedSprite2D.new()
		bs.sprite_frames = blue_frames
		bs.scale = Vector2(sc, sc)
		bs.play("march")
		bs.frame = (i * 2 + 1) % 6
		add_child(bs)
		_blue_sprites.append(bs)

	# Hero Skeleton2D + Bone2D champions leading both armies!
	_red_hero = SkeletalSoldier.new()
	_red_hero.setup(0)
	_red_hero.scale = Vector2(1.08, 1.08)
	add_child(_red_hero)

	_blue_hero = SkeletalSoldier.new()
	_blue_hero.setup(1)
	_blue_hero.scale = Vector2(-1.08, 1.08)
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
	p.emission_rect_extents = Vector2(62.0, 8.0)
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
	sway.track_insert_key(t1, 0.0, 0.20)
	sway.track_insert_key(t1, 1.4, 0.28)
	sway.track_insert_key(t1, 2.8, 0.20)

	var t2: int = sway.add_track(Animation.TYPE_VALUE)
	sway.track_set_path(t2, NodePath("BlueFlagPivot:rotation"))
	sway.track_insert_key(t2, 0.0, -0.20)
	sway.track_insert_key(t2, 1.4, -0.28)
	sway.track_insert_key(t2, 2.8, -0.20)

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
		_red_flag_pivot.position = Vector2(s.x * 0.02, s.y * 0.77)
	if _blue_flag_pivot != null:
		_blue_flag_pivot.position = Vector2(s.x * 0.98, s.y * 0.77)
	if _sparkles != null:
		_sparkles.position = Vector2(s.x * 0.5, s.y * 0.44)
		_sparkles.emission_rect_extents = Vector2(s.x * 0.48, s.y * 0.34)
	_position_armies()


func _position_armies() -> void:
	var s: Vector2 = size
	var shift: float = lerpf(-22.0, 20.0, smoothstep(0.0, 1.0, _march_offset))

	# Rear archers standing on the upper sandy ridge
	var ra_offsets: Array = [Vector2(0.24, 0.55), Vector2(0.16, 0.59)]
	var ba_offsets: Array = [Vector2(0.76, 0.55), Vector2(0.84, 0.59)]
	for i in _red_archers.size():
		var rp: Vector2 = ra_offsets[i] as Vector2
		_red_archers[i].position = Vector2(s.x * rp.x + shift * 0.25, s.y * rp.y)
		var bp: Vector2 = ba_offsets[i] as Vector2
		_blue_archers[i].position = Vector2(s.x * bp.x - shift * 0.25, s.y * bp.y)

	# Frontline melee stick-warriors charging across left & right flanks
	var r_spots: Array = [Vector2(0.28, 0.67), Vector2(0.19, 0.71), Vector2(0.09, 0.73)]
	var b_spots: Array = [Vector2(0.72, 0.67), Vector2(0.81, 0.71), Vector2(0.91, 0.73)]
	for i in _red_sprites.size():
		var rs_p: Vector2 = r_spots[i] as Vector2
		_red_sprites[i].position = Vector2(s.x * rs_p.x + shift, s.y * rs_p.y)
		var bs_p: Vector2 = b_spots[i] as Vector2
		_blue_sprites[i].position = Vector2(s.x * bs_p.x - shift, s.y * bs_p.y)

	# Hero Skeleton2D champions standing closest to the center clearing
	if _red_hero != null:
		_red_hero.position = Vector2(s.x * 0.30 + shift, s.y * 0.79)
	if _blue_hero != null:
		_blue_hero.position = Vector2(s.x * 0.70 - shift, s.y * 0.79)

	if _red_dust != null:
		_red_dust.position = Vector2(s.x * 0.16 + shift, s.y * 0.78)
	if _blue_dust != null:
		_blue_dust.position = Vector2(s.x * 0.84 - shift, s.y * 0.78)


func _make_soldier_frames(team: String) -> SpriteFrames:
	var sf: SpriteFrames = SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	_add_sheet_anim(sf, "idle", "res://assets/sprites/%s_soldier_idle.png" % team, 4, 104, 104, 5.5)
	_add_sheet_anim(sf, "march", "res://assets/sprites/%s_soldier_march.png" % team, 6, 104, 104, 10.0)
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
