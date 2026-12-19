class_name SkeletalSoldier
extends Node2D
## Sleek articulated stick-warrior champion built with a real Godot 4
## Skeleton2D + Bone2D hierarchy driven by AnimationPlayer keyframe tracks.
## Styled to match the AnimatedSprite2D stick-warrior squads cleanly.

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
	var ink: Color = Color(0.086, 0.102, 0.141, 1.0)
	var main: Color = Color(0.910, 0.212, 0.165, 1.0) if is_red else Color(0.149, 0.478, 0.941, 1.0)
	var dark: Color = Color(0.647, 0.110, 0.086, 1.0) if is_red else Color(0.078, 0.290, 0.698, 1.0)
	var gold: Color = Color(0.980, 0.761, 0.165, 1.0)
	var steel: Color = Color(0.855, 0.894, 0.949, 1.0)
	var wood: Color = Color(0.620, 0.400, 0.204, 1.0)

	# Ground shadow
	var shadow: Polygon2D = Polygon2D.new()
	shadow.polygon = _ellipse_pts(22.0, 5.5, 14)
	shadow.color = Color(0.09, 0.12, 0.18, 0.24)
	shadow.position = Vector2(0.0, 4.0)
	add_child(shadow)

	skeleton = Skeleton2D.new()
	skeleton.name = "Skeleton2D"
	add_child(skeleton)

	_hip = _make_bone("Hip", Vector2(0.0, -28.0))
	skeleton.add_child(_hip)

	# Sleek stick-warrior legs
	_leg_l = _make_bone("LegL", Vector2(-3.0, 0.0))
	_hip.add_child(_leg_l)
	_leg_l.add_child(_make_capsule_limb(Vector2(0.0, 27.0), 6.0, dark, ink))

	# Weapon arm + team-specific weapon (sword for Red, spear for Blue)
	_arm_sword = _make_bone("ArmSword", Vector2(5.0, -23.0))
	_hip.add_child(_arm_sword)
	_arm_sword.add_child(_make_capsule_limb(Vector2(17.0, 6.0), 5.2, main, ink))
	if is_red:
		var blade: Node2D = _make_sword(Color(1.0, 0.70, 0.20, 1.0), gold, ink)
		blade.position = Vector2(18.0, 6.0)
		blade.rotation = -0.82
		_arm_sword.add_child(blade)
	else:
		var spear: Node2D = _make_spear(wood, steel, ink)
		spear.position = Vector2(15.0, 6.0)
		spear.rotation = -0.78
		_arm_sword.add_child(spear)

	_leg_r = _make_bone("LegR", Vector2(3.0, 0.0))
	_hip.add_child(_leg_r)
	_leg_r.add_child(_make_capsule_limb(Vector2(0.0, 27.0), 6.2, main, ink))

	# Sleek stick-warrior torso
	_torso = _make_bone("Torso", Vector2(0.0, -1.0))
	_hip.add_child(_torso)
	_torso.add_child(_make_capsule_limb(Vector2(2.0, -24.0), 7.2, main, ink))

	# Head + matching domed team helmet + subtle plume
	_head = _make_bone("Head", Vector2(3.5, -34.0))
	_torso.add_child(_head)
	_plume = _make_bone("Plume", Vector2(-3.0, -11.0))
	_head.add_child(_plume)
	_plume.add_child(_make_poly(PackedVector2Array([
		Vector2(2.0, 2.0),
		Vector2(-12.0, -9.0),
		Vector2(-17.0, 2.0),
		Vector2(-6.0, 4.0),
	]), gold if is_red else steel, ink, Vector2.ZERO))

	_head.add_child(_make_poly(_ellipse_pts(11.0, 11.0, 14), main, ink, Vector2.ZERO))
	var eye: Polygon2D = Polygon2D.new()
	eye.polygon = _ellipse_pts(2.0, 2.5, 8)
	eye.color = ink
	eye.position = Vector2(5.2, 0.5)
	_head.add_child(eye)

	# Helmet dome + crisp rim
	_head.add_child(_make_poly(_half_dome_pts(12.8, 12.2, 12), main.darkened(0.08), ink, Vector2(0.0, -2.5)))
	var rim: Line2D = Line2D.new()
	rim.points = PackedVector2Array([Vector2(-13.0, -2.5), Vector2(13.0, -2.5)])
	rim.width = 3.2
	rim.default_color = ink
	_head.add_child(rim)

	# Shield arm + matching kite shield
	_arm_shield = _make_bone("ArmShield", Vector2(-2.0, -15.0))
	_torso.add_child(_arm_shield)
	var outer_col: Color = gold if is_red else steel
	var inner_col: Color = dark if is_red else main
	var k_pts: PackedVector2Array = PackedVector2Array([
		Vector2(-11.0, -13.0), Vector2(11.0, -13.0), Vector2(10.0, 4.0),
		Vector2(0.0, 18.0), Vector2(-10.0, 4.0),
	])
	var k_in: PackedVector2Array = PackedVector2Array([
		Vector2(-7.2, -9.2), Vector2(7.2, -9.2), Vector2(6.5, 2.5),
		Vector2(0.0, 12.5), Vector2(-6.5, 2.5),
	])
	_arm_shield.add_child(_make_poly(k_pts, outer_col, ink, Vector2(-6.0, 4.0)))
	_arm_shield.add_child(_make_poly(k_in, inner_col, outer_col, Vector2(-6.0, 4.0)))
	var stripe: Line2D = Line2D.new()
	stripe.points = PackedVector2Array([Vector2(-6.0, -4.0), Vector2(-6.0, 13.0)])
	stripe.width = 2.6
	stripe.default_color = outer_col
	_arm_shield.add_child(stripe)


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
		[0.0, Vector2(0.0, -28.0)], [0.8, Vector2(0.0, -30.5)], [1.6, Vector2(0.0, -28.0)],
	])
	_add_float_track(a, "Skeleton2D/Hip/Torso:rotation", [[0.0, 0.08], [0.8, 0.14], [1.6, 0.08]])
	_add_float_track(a, "Skeleton2D/Hip/Torso/Head:rotation", [[0.0, -0.04], [0.8, 0.03], [1.6, -0.04]])
	_add_float_track(a, "Skeleton2D/Hip/Torso/Head/Plume:rotation", [[0.0, -0.10], [0.8, 0.16], [1.6, -0.10]])
	_add_float_track(a, "Skeleton2D/Hip/ArmSword:rotation", [[0.0, -0.06], [0.8, 0.08], [1.6, -0.06]])
	_add_float_track(a, "Skeleton2D/Hip/Torso/ArmShield:rotation", [[0.0, 0.02], [0.8, -0.04], [1.6, 0.02]])
	_add_float_track(a, "Skeleton2D/Hip/LegL:rotation", [[0.0, 0.24], [1.6, 0.24]])
	_add_float_track(a, "Skeleton2D/Hip/LegR:rotation", [[0.0, -0.24], [1.6, -0.24]])
	return a


func _make_march_animation() -> Animation:
	var a: Animation = Animation.new()
	a.length = 0.68
	a.loop_mode = Animation.LOOP_LINEAR
	_add_vec_track(a, "Skeleton2D/Hip:position", [
		[0.0, Vector2(0.0, -28.0)], [0.17, Vector2(0.0, -33.0)],
		[0.34, Vector2(0.0, -28.0)], [0.51, Vector2(0.0, -33.0)], [0.68, Vector2(0.0, -28.0)],
	])
	_add_float_track(a, "Skeleton2D/Hip/LegL:rotation", [[0.0, 0.52], [0.34, -0.52], [0.68, 0.52]])
	_add_float_track(a, "Skeleton2D/Hip/LegR:rotation", [[0.0, -0.52], [0.34, 0.52], [0.68, -0.52]])
	_add_float_track(a, "Skeleton2D/Hip/Torso:rotation", [[0.0, 0.16], [0.17, 0.22], [0.34, 0.16], [0.51, 0.22], [0.68, 0.16]])
	_add_float_track(a, "Skeleton2D/Hip/Torso/Head:rotation", [[0.0, -0.06], [0.17, 0.02], [0.34, -0.06], [0.51, 0.02], [0.68, -0.06]])
	_add_float_track(a, "Skeleton2D/Hip/Torso/Head/Plume:rotation", [[0.0, -0.22], [0.17, 0.24], [0.34, -0.22], [0.51, 0.24], [0.68, -0.22]])
	_add_float_track(a, "Skeleton2D/Hip/ArmSword:rotation", [[0.0, -0.32], [0.34, 0.28], [0.68, -0.32]])
	_add_float_track(a, "Skeleton2D/Hip/Torso/ArmShield:rotation", [[0.0, 0.14], [0.34, -0.14], [0.68, 0.14]])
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
	outer.width = width + 4.8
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


func _make_sword(blade_col: Color, gold: Color, ink: Color) -> Node2D:
	var g: Node2D = Node2D.new()
	g.add_child(_make_poly(PackedVector2Array([
		Vector2(2.0, -4.5), Vector2(36.0, 0.0), Vector2(2.0, 4.5),
	]), blade_col, ink, Vector2.ZERO))
	var guard: Line2D = Line2D.new()
	guard.points = PackedVector2Array([Vector2(2.0, -8.5), Vector2(2.0, 8.5)])
	guard.width = 4.2
	guard.default_color = gold
	g.add_child(guard)
	return g


func _make_spear(wood: Color, steel: Color, ink: Color) -> Node2D:
	var g: Node2D = Node2D.new()
	var shaft_ink: Line2D = Line2D.new()
	shaft_ink.points = PackedVector2Array([Vector2(-30.0, 0.0), Vector2(44.0, 0.0)])
	shaft_ink.width = 6.2
	shaft_ink.default_color = ink
	g.add_child(shaft_ink)
	var shaft: Line2D = Line2D.new()
	shaft.points = PackedVector2Array([Vector2(-30.0, 0.0), Vector2(44.0, 0.0)])
	shaft.width = 3.0
	shaft.default_color = wood
	g.add_child(shaft)
	g.add_child(_make_poly(PackedVector2Array([
		Vector2(40.0, -5.0), Vector2(56.0, 0.0), Vector2(40.0, 5.0),
	]), steel, ink, Vector2.ZERO))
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
