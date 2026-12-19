class_name SkeletalSoldier
extends Node2D
## Articulated 2D cartoon champion soldier built with a real Godot 4
## Skeleton2D + Bone2D hierarchy driven by AnimationPlayer keyframe tracks.
## Supports authentic "idle" and "march" skeletal animations.

var team: int = 0
var skeleton: Skeleton2D
var anim_player: AnimationPlayer
var _hip: Bone2D
var _torso: Bone2D
var _head: Bone2D
var _plume: Bone2D
var _arm_sword: Bone2D
var _arm_shield: Bone2D
var _leg_l: Bone2D
var _leg_r: Bone2D


func setup(p_team: int) -> void:
	team = p_team
	var facing: float = 1.0 if team == 0 else -1.0
	scale = Vector2(facing, 1.0)
	_build_skeleton()
	_build_animations()
	play_anim(&"idle")


func play_anim(anim_name: StringName) -> void:
	if anim_player == null:
		return
	if anim_player.current_animation == String(anim_name) and anim_player.is_playing():
		return
	anim_player.play(String(anim_name))


func _build_skeleton() -> void:
	var is_red: bool = team == 0
	var ink: Color = Color(0.118, 0.141, 0.188, 1.0)
	var body: Color = Color(0.898, 0.243, 0.243, 1.0) if is_red else Color(0.176, 0.478, 0.902, 1.0)
	var body_dark: Color = Color(0.698, 0.141, 0.141, 1.0) if is_red else Color(0.110, 0.329, 0.714, 1.0)
	var gold: Color = Color(0.957, 0.714, 0.133, 1.0)
	var steel: Color = Color(0.839, 0.878, 0.933, 1.0)
	var skin: Color = Color(0.988, 0.855, 0.722, 1.0)
	var boot: Color = Color(0.282, 0.204, 0.165, 1.0)

	# Ground contact shadow
	var shadow: Polygon2D = Polygon2D.new()
	shadow.polygon = _ellipse_pts(22.0, 6.0, 14)
	shadow.color = Color(0.09, 0.13, 0.20, 0.24)
	shadow.position = Vector2(0.0, 3.0)
	add_child(shadow)

	skeleton = Skeleton2D.new()
	skeleton.name = "Skeleton2D"
	add_child(skeleton)

	_hip = _make_bone("Hip", Vector2(0.0, -24.0))
	skeleton.add_child(_hip)

	# Back Leg
	_leg_l = _make_bone("LegL", Vector2(-6.0, 2.0))
	_hip.add_child(_leg_l)
	_leg_l.add_child(_make_capsule_limb(Vector2(0.0, 16.0), 8.0, body_dark, ink))
	_leg_l.add_child(_make_poly(_ellipse_pts(8.0, 4.5, 10), boot, ink, Vector2(3.0, 19.0)))

	# Back Sword Arm + Longsword
	var sword_arm_layer: Bone2D = _make_bone("ArmSword", Vector2(12.0, -22.0))
	_arm_sword = sword_arm_layer
	_hip.add_child(_arm_sword)
	_arm_sword.add_child(_make_capsule_limb(Vector2(10.0, 8.0), 7.5, body, ink))
	var blade: Node2D = _make_sword(steel, gold, ink)
	blade.position = Vector2(12.0, 8.0)
	blade.rotation = -0.95
	_arm_sword.add_child(blade)

	# Front Leg
	_leg_r = _make_bone("LegR", Vector2(6.0, 2.0))
	_hip.add_child(_leg_r)
	_leg_r.add_child(_make_capsule_limb(Vector2(0.0, 16.0), 8.0, body_dark, ink))
	_leg_r.add_child(_make_poly(_ellipse_pts(8.0, 4.5, 10), boot, ink, Vector2(3.0, 19.0)))

	# Torso
	_torso = _make_bone("Torso", Vector2(0.0, -4.0))
	_hip.add_child(_torso)
	_torso.add_child(_make_poly(_round_rect_pts(32.0, 30.0, 9.0), body, ink, Vector2(0.0, -14.0)))
	# Gold champion chest sash / belt
	_torso.add_child(_make_poly(_round_rect_pts(30.0, 6.5, 2.0), ink, ink, Vector2(0.0, -5.0)))
	_torso.add_child(_make_poly(_round_rect_pts(10.0, 8.0, 1.5), gold, ink, Vector2(0.0, -5.0)))

	# Head + Helmet + Plume
	_head = _make_bone("Head", Vector2(0.0, -34.0))
	_torso.add_child(_head)
	_plume = _make_bone("Plume", Vector2(-3.0, -16.0))
	_head.add_child(_plume)
	_plume.add_child(_make_poly(PackedVector2Array([
		Vector2(2.0, 2.0),
		Vector2(-15.0, -12.0),
		Vector2(-24.0, 1.0),
		Vector2(-8.0, 4.0),
	]), body, ink, Vector2.ZERO))

	_head.add_child(_make_poly(_ellipse_pts(15.5, 15.0, 14), skin, ink, Vector2(0.0, -4.0)))
	# Expressive eyes
	var e1: Polygon2D = Polygon2D.new()
	e1.polygon = _ellipse_pts(2.3, 2.8, 8)
	e1.color = ink
	e1.position = Vector2(3.5, -2.5)
	_head.add_child(e1)
	var e2: Polygon2D = Polygon2D.new()
	e2.polygon = _ellipse_pts(2.3, 2.8, 8)
	e2.color = ink
	e2.position = Vector2(9.2, -2.5)
	_head.add_child(e2)

	# Dome helmet + gold crest band
	_head.add_child(_make_poly(_half_dome_pts(17.2, 16.5, 12), steel, ink, Vector2(0.0, -6.5)))
	_head.add_child(_make_poly(_round_rect_pts(35.0, 5.5, 2.5), gold, ink, Vector2(0.0, -7.0)))

	# Front Shield Arm + Champion Crest Shield
	_arm_shield = _make_bone("ArmShield", Vector2(-8.0, -14.0))
	_torso.add_child(_arm_shield)
	_arm_shield.add_child(_make_poly(_round_rect_pts(24.0, 28.0, 9.0), body_dark, ink, Vector2(0.0, 2.0)))
	_arm_shield.add_child(_make_poly(_round_rect_pts(17.5, 21.0, 6.5), body, gold, Vector2(0.0, 2.0)))
	_arm_shield.add_child(_make_poly(_ellipse_pts(4.0, 4.0, 8), gold, ink, Vector2(0.0, 2.0)))


func _build_animations() -> void:
	anim_player = AnimationPlayer.new()
	anim_player.name = "AnimationPlayer"
	add_child(anim_player)

	var lib: AnimationLibrary = AnimationLibrary.new()
	lib.add_animation("idle", _make_idle_animation())
	lib.add_animation("march", _make_march_animation())
	anim_player.add_animation_library("", lib)


func _make_idle_animation() -> Animation:
	var a: Animation = Animation.new()
	a.length = 1.6
	a.loop_mode = Animation.LOOP_LINEAR

	_add_vec_track(a, "Skeleton2D/Hip:position", [
		[0.0, Vector2(0.0, -24.0)],
		[0.8, Vector2(0.0, -26.8)],
		[1.6, Vector2(0.0, -24.0)],
	])
	_add_float_track(a, "Skeleton2D/Hip/Torso:rotation", [
		[0.0, -0.02], [0.8, 0.03], [1.6, -0.02],
	])
	_add_float_track(a, "Skeleton2D/Hip/Torso/Head:rotation", [
		[0.0, 0.03], [0.8, -0.04], [1.6, 0.03],
	])
	_add_float_track(a, "Skeleton2D/Hip/Torso/Head/Plume:rotation", [
		[0.0, -0.10], [0.8, 0.14], [1.6, -0.10],
	])
	_add_float_track(a, "Skeleton2D/Hip/ArmSword:rotation", [
		[0.0, -0.08], [0.8, 0.08], [1.6, -0.08],
	])
	_add_float_track(a, "Skeleton2D/Hip/Torso/ArmShield:rotation", [
		[0.0, 0.03], [0.8, -0.04], [1.6, 0.03],
	])
	_add_float_track(a, "Skeleton2D/Hip/LegL:rotation", [[0.0, 0.12], [1.6, 0.12]])
	_add_float_track(a, "Skeleton2D/Hip/LegR:rotation", [[0.0, -0.12], [1.6, -0.12]])
	return a


func _make_march_animation() -> Animation:
	var a: Animation = Animation.new()
	a.length = 0.68
	a.loop_mode = Animation.LOOP_LINEAR

	_add_vec_track(a, "Skeleton2D/Hip:position", [
		[0.0, Vector2(0.0, -24.0)],
		[0.17, Vector2(0.0, -29.5)],
		[0.34, Vector2(0.0, -24.0)],
		[0.51, Vector2(0.0, -29.5)],
		[0.68, Vector2(0.0, -24.0)],
	])
	_add_float_track(a, "Skeleton2D/Hip/LegL:rotation", [
		[0.0, 0.58], [0.34, -0.58], [0.68, 0.58],
	])
	_add_float_track(a, "Skeleton2D/Hip/LegR:rotation", [
		[0.0, -0.58], [0.34, 0.58], [0.68, -0.58],
	])
	_add_float_track(a, "Skeleton2D/Hip/Torso:rotation", [
		[0.0, 0.09], [0.17, 0.14], [0.34, 0.09], [0.51, 0.14], [0.68, 0.09],
	])
	_add_float_track(a, "Skeleton2D/Hip/Torso/Head:rotation", [
		[0.0, -0.05], [0.17, 0.04], [0.34, -0.05], [0.51, 0.04], [0.68, -0.05],
	])
	_add_float_track(a, "Skeleton2D/Hip/Torso/Head/Plume:rotation", [
		[0.0, -0.22], [0.17, 0.24], [0.34, -0.22], [0.51, 0.24], [0.68, -0.22],
	])
	_add_float_track(a, "Skeleton2D/Hip/ArmSword:rotation", [
		[0.0, -0.36], [0.34, 0.34], [0.68, -0.36],
	])
	_add_float_track(a, "Skeleton2D/Hip/Torso/ArmShield:rotation", [
		[0.0, 0.18], [0.34, -0.18], [0.68, 0.18],
	])
	return a


func _add_float_track(anim: Animation, path: String, keys: Array) -> void:
	var idx: int = anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(idx, NodePath(path))
	anim.track_set_interpolation_type(idx, Animation.INTERPOLATION_LINEAR)
	for k in keys:
		anim.track_insert_key(idx, float(k[0]), float(k[1]))


func _add_vec_track(anim: Animation, path: String, keys: Array) -> void:
	var idx: int = anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(idx, NodePath(path))
	anim.track_set_interpolation_type(idx, Animation.INTERPOLATION_LINEAR)
	for k in keys:
		anim.track_insert_key(idx, float(k[0]), k[1] as Vector2)


func _make_bone(bone_name: String, pos: Vector2) -> Bone2D:
	var b: Bone2D = Bone2D.new()
	b.name = bone_name
	b.position = pos
	b.rest = Transform2D(0.0, pos)
	b.set_autocalculate_length_and_angle(false)
	b.set_length(12.0)
	return b


func _make_poly(pts: PackedVector2Array, fill_col: Color, outline_col: Color, offset: Vector2) -> Node2D:
	var holder: Node2D = Node2D.new()
	holder.position = offset
	var poly: Polygon2D = Polygon2D.new()
	poly.polygon = pts
	poly.color = fill_col
	holder.add_child(poly)
	var line: Line2D = Line2D.new()
	var closed: PackedVector2Array = pts.duplicate()
	if not pts.is_empty():
		closed.append(pts[0])
	line.points = closed
	line.width = 2.6
	line.default_color = outline_col
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	holder.add_child(line)
	return holder


func _make_capsule_limb(end_pos: Vector2, width: float, fill_col: Color, ink: Color) -> Node2D:
	var holder: Node2D = Node2D.new()
	var outer: Line2D = Line2D.new()
	outer.points = PackedVector2Array([Vector2.ZERO, end_pos])
	outer.width = width + 4.4
	outer.default_color = ink
	outer.begin_cap_mode = Line2D.LINE_CAP_ROUND
	outer.end_cap_mode = Line2D.LINE_CAP_ROUND
	holder.add_child(outer)
	var inner: Line2D = Line2D.new()
	inner.points = PackedVector2Array([Vector2.ZERO, end_pos])
	inner.width = width
	inner.default_color = fill_col
	inner.begin_cap_mode = Line2D.LINE_CAP_ROUND
	inner.end_cap_mode = Line2D.LINE_CAP_ROUND
	holder.add_child(inner)
	return holder


func _make_sword(steel: Color, gold: Color, ink: Color) -> Node2D:
	var g: Node2D = Node2D.new()
	g.add_child(_make_poly(PackedVector2Array([
		Vector2(2.0, -4.5),
		Vector2(34.0, 0.0),
		Vector2(2.0, 4.5),
	]), steel, ink, Vector2.ZERO))
	var guard: Line2D = Line2D.new()
	guard.points = PackedVector2Array([Vector2(2.0, -8.5), Vector2(2.0, 8.5)])
	guard.width = 4.2
	guard.default_color = gold
	g.add_child(guard)
	return g


func _ellipse_pts(rx: float, ry: float, segs: int) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i in segs:
		var ang: float = (float(i) / float(segs)) * TAU
		pts.append(Vector2(cos(ang) * rx, sin(ang) * ry))
	return pts


func _half_dome_pts(rx: float, ry: float, segs: int) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i in range(segs + 1):
		var ang: float = PI + (float(i) / float(segs)) * PI
		pts.append(Vector2(cos(ang) * rx, sin(ang) * ry))
	return pts


func _round_rect_pts(w: float, h: float, r: float) -> PackedVector2Array:
	var hw: float = w * 0.5
	var hh: float = h * 0.5
	var cr: float = minf(r, minf(hw, hh) * 0.9)
	var pts: PackedVector2Array = PackedVector2Array()
	var corners: Array = [
		[Vector2(hw - cr, -hh + cr), -PI * 0.5],
		[Vector2(hw - cr, hh - cr), 0.0],
		[Vector2(-hw + cr, hh - cr), PI * 0.5],
		[Vector2(-hw + cr, -hh + cr), PI],
	]
	for c in corners:
		var center: Vector2 = c[0] as Vector2
		var start_a: float = float(c[1])
		for k in 4:
			var a: float = start_a + (float(k) / 3.0) * (PI * 0.5)
			pts.append(center + Vector2(cos(a) * cr, sin(a) * cr))
	return pts
