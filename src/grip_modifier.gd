class_name GripModifier
extends SkeletonModifier3D
## Brings the palms to the furniture's grip points: two-bone arms, hands aligned with the surface. So they always touch and never go in.
var weight := 0.0
var points: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]      # left, right, in world coordinates
var out := Vector3.BACK                                        # outward normal of the face
var over := false                                              # true: hands over the edge; false: palms on the side
var error := 0.0                                               # largest hand-to-grip distance, for the tests
var _arms: Array = []


func _setup(sk: Skeleton3D) -> void:
	for s: String in ["Left", "Right"]:
		var hand := sk.find_bone(s + "Hand")
		var f := sk.get_bone_rest(sk.find_bone(s + "HandMiddle1")).origin.normalized()
		var t := sk.get_bone_rest(sk.find_bone(s + "HandThumb1")).origin
		t = (t - f * t.dot(f)).normalized()
		_arms.append({"up": sk.find_bone(s + "Arm"), "fore": sk.find_bone(s + "ForeArm"), "hand": hand, "frame": Basis(f, t, f.cross(t))})


func _process_modification_with_delta(_d: float) -> void:
	var sk := get_skeleton()
	if sk == null or weight < 0.01:
		error = 0.0
		return
	if _arms.is_empty():
		_setup(sk)
	var inv := sk.global_transform.affine_inverse()
	var n := (inv.basis * out).normalized()
	var mid := (inv * points[0] + inv * points[1]) * 0.5
	error = 0.0
	_bend(sk, inv, n)
	for k in 2:
		var a: Dictionary = _arms[k]
		var face := inv * points[k]
		var side := (mid - face).normalized()                    # towards the centre: that is where the thumbs go
		var f := _palm(n, side)
		var wrist := _wrist(face, n, f)
		var from := sk.get_bone_global_pose(a.hand).origin
		wrist = from.lerp(wrist, weight)
		var p0 := sk.get_bone_global_pose(a.up).origin
		var p1 := sk.get_bone_global_pose(a.fore).origin
		var l1 := p0.distance_to(p1)
		var l2 := p1.distance_to(from)
		var to := wrist - p0
		var l := clampf(to.length(), absf(l1 - l2) + 0.02, l1 + l2 - 0.004)
		var dir := to.normalized()
		var pole := Vector3(0, -1, 0) - side * 0.55 + n * 0.25     # elbows down and slightly out
		pole = (pole - dir * pole.dot(dir)).normalized()
		var ca := clampf((l1 * l1 + l * l - l2 * l2) / (2.0 * l1 * l), -1.0, 1.0)
		var elbow := p0 + dir * (l1 * ca) + pole * (l1 * sqrt(1.0 - ca * ca))
		_aim(sk, a.up, p1 - p0, elbow - p0)
		p1 = sk.get_bone_global_pose(a.fore).origin
		_aim(sk, a.fore, sk.get_bone_global_pose(a.hand).origin - p1, p0 + dir * l - p1)
		var t := (side - f * side.dot(f)).normalized()
		var want: Basis = Basis(f, t, f.cross(t)) * a.frame.inverse()
		var g := sk.get_bone_global_pose(a.hand)
		_turn(sk, a.hand, Basis(g.basis.get_rotation_quaternion().slerp(want.get_rotation_quaternion(), weight)))
		error = maxf(error, sk.get_bone_global_pose(a.hand).origin.distance_to(wrist))


## Direction of the fingers, and where the wrist sits for the palm to touch.
func _palm(n: Vector3, side: Vector3) -> Vector3:
	return (-n + Vector3(0, -0.25, 0)).normalized() if over else (Vector3.UP * 0.97 - side * 0.22).normalized()


func _wrist(face: Vector3, n: Vector3, f: Vector3) -> Vector3:
	return face + (n * 0.075 + Vector3(0, 0.045, 0) if over else n * 0.05 - f * 0.08)


## If the arms do not reach the grip the back bends, just enough, and the head stays up.
func _bend(sk: Skeleton3D, inv: Transform3D, n: Vector3) -> void:
	var bent := 0.0
	var axis := Vector3.UP.cross(-n).normalized()
	var mid := (inv * points[0] + inv * points[1]) * 0.5
	for step in 14:
		var miss := 0.0
		for k in 2:
			var a: Dictionary = _arms[k]
			var p0 := sk.get_bone_global_pose(a.up).origin
			var p1 := sk.get_bone_global_pose(a.fore).origin
			var p2 := sk.get_bone_global_pose(a.hand).origin
			var face := inv * points[k]
			miss = maxf(miss, _wrist(face, n, _palm(n, (mid - face).normalized())).distance_to(p0) - p0.distance_to(p1) - p1.distance_to(p2) + 0.012)
		if miss <= 0.0 or bent >= 1.35:
			break
		var turn := minf(miss * 1.6 * weight, 1.35 - bent)
		bent += turn
		for b: String in ["Spine1", "Spine2"]:
			var i := sk.find_bone(b)
			_turn(sk, i, Basis(axis, turn * 0.5) * Basis(sk.get_bone_global_pose(i).basis.get_rotation_quaternion()))
	if bent > 0.0:
		var h := sk.find_bone("Neck1")
		_turn(sk, h, Basis(axis, -bent * 0.55) * Basis(sk.get_bone_global_pose(h).basis.get_rotation_quaternion()))


func _aim(sk: Skeleton3D, b: int, a: Vector3, c: Vector3) -> void:
	_turn(sk, b, Basis(Quaternion(a.normalized(), c.normalized())) * Basis(sk.get_bone_global_pose(b).basis.get_rotation_quaternion()))


func _turn(sk: Skeleton3D, b: int, g: Basis) -> void:
	var parent := sk.get_bone_global_pose(sk.get_bone_parent(b)).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(b, parent.inverse() * g.get_rotation_quaternion())
