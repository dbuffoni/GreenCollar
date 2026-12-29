class_name StanceModifier
extends SkeletonModifier3D
## A different hold for every weapon: brings the right hand where that weapon is held and the left one onto the weapon.
## Works after AimModifier, along the aim. Measures in metres from the chest: [right, up, forward].
## left: where the left hand supports it, along the barrel; the height is found on the weapon's shape, so the palm really touches it.
## hold: "handle" = handle closed in the fist, "cup" = hand cupped under the right one. Without left the arm hangs. tilt: weapon upwards (radians).
const STANCES := {
	"revolver": {"r": Vector3(0.12, 0.12, 0.52)},                                     # straight arm, one hand only
	"pistol": {"r": Vector3(0.02, 0.10, 0.44), "left": 0.045, "hold": "cup"},           # two hands in front of the chest
	"smg": {"r": Vector3(0.10, -0.02, 0.24), "left": 0.15},              # tucked against the chest
	"nailgun": {"r": Vector3(0.20, -0.14, 0.34)},                                     # one hand, low
	"rifle": {"r": Vector3(0.13, 0.05, 0.20), "left": 0.32},
	"shotgun": {"r": Vector3(0.15, 0.01, 0.18), "left": 0.38},
	"dbarrel": {"r": Vector3(0.17, -0.10, 0.18), "left": 0.28},          # under the armpit
	"sniper": {"r": Vector3(0.10, 0.12, 0.20), "left": 0.25},            # eye to the sight
	"crossbow": {"r": Vector3(0.12, 0.08, 0.24), "left": 0.24},
	"lmg": {"r": Vector3(0.17, -0.24, 0.13), "left": 0.24},              # at the hip
	"flamer": {"r": Vector3(0.15, -0.18, 0.20), "left": 0.21},
	"launcher": {"r": Vector3(0.14, -0.10, 0.17), "left": 0.21},
	"tesla": {"r": Vector3(0.20, -0.17, 0.25), "left": 0.18},
	"extinguisher": {"r": Vector3(0.18, -0.27, 0.26), "left": 0.18},
	"bat": {"r": Vector3(0.20, 0.06, 0.18), "left": -0.11, "hold": "handle", "tilt": 1.15},   # wound up over the shoulder
	"axe": {"r": Vector3(0.12, -0.12, 0.28), "left": 0.24, "hold": "handle", "tilt": 0.75},   # across the chest
}
var id := ""
var weight := 0.0
var yaw := 0.0
var pitch := 0.0                 # how far the barrel is raised at this moment (tilt included)
var socket: Node3D
var gun: Node3D
var error := 0.0                 # how far the left hand is from reaching the weapon, for the tests
var _palm: Node3D                 # centre of the left palm
static var _under := {}           # weapon -> support point, in weapon coordinates
var _arms := {}
var _at := Vector3.ZERO          # smooth change from one weapon to another
var _fresh := true


## Point of the weapon where the centre of the palm goes: the first met coming up from below, one finger lower.
func _hold_point(st: Dictionary) -> Vector3:
	if not _under.has(id):
		var y := 0.0
		if st.get("hold", "") == "cup":
			y = -0.03
		elif not st.has("hold"):
			y = INF
			for mi: MeshInstance3D in gun.find_children("*", "MeshInstance3D", true, false):
				var x := gun.global_transform.affine_inverse() * mi.global_transform
				var f := x * mi.mesh.get_faces()
				for t in range(0, f.size(), 3):
					for d: float in [-0.025, 0.0, 0.025]:
						var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(0.003, -1.0, -st.left + d), Vector3.UP, f[t], f[t + 1], f[t + 2])
						if hit != null: y = minf(y, hit.y)
			y = (y if is_finite(y) else 0.0) - 0.008
		_under[id] = Vector3(0, y, -st.left)
	return _under[id]


func _setup(sk: Skeleton3D) -> void:
	_palm = sk.get_parent().find_child("socket_hand_l", true, false)
	for s: String in ["Left", "Right"]:
		var f := sk.get_bone_rest(sk.find_bone(s + "HandMiddle1")).origin.normalized()
		var t := sk.get_bone_rest(sk.find_bone(s + "HandThumb1")).origin
		t = (t - f * t.dot(f)).normalized()
		_arms[s] = {"up": sk.find_bone(s + "Arm"), "fore": sk.find_bone(s + "ForeArm"), "hand": sk.find_bone(s + "Hand"), "frame": Basis(f, t, f.cross(t))}


static func tilt_of(w: String) -> float:
	return STANCES.get(w, {}).get("tilt", 0.0)


## How far the fingers of the left hand close: tight on the weapon, barely bent if the arm hangs.
func left_curl() -> float:
	return weight * (0.8 if STANCES.get(id, {}).has("left") else 0.4)


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	var st: Dictionary = STANCES.get(id, {})
	if sk == null or st.is_empty() or weight < 0.01:
		error = 0.0
		_fresh = true
		return
	if _arms.is_empty():
		_setup(sk)
	_at = st.r if _fresh else _at.lerp(st.r, 1.0 - exp(-dt * 12.0))
	_fresh = false
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var right := fwd.cross(Vector3.UP)
	# torso at three-quarters: the left shoulder comes forward, as when really shouldering a weapon, and the head stays on target
	var side: float = (0.75 if st.r.y < -0.05 else 0.55) * weight if st.has("left") and st.left > 0.1 else 0.0
	for b: Array in [["Spine2", -0.45], ["Chest", -0.55], ["Neck1", 0.5], ["Head", 0.5]]:
		var i := sk.find_bone(b[0])
		_turn(sk, i, Basis(Vector3.UP, side * b[1]) * Basis(sk.get_bone_global_pose(i).basis.get_rotation_quaternion()))
	var chest := sk.get_bone_global_pose(sk.find_bone("Chest")).origin
	var hand: int = _arms.Right.hand
	var turn := Basis(right, st.get("tilt", 0.0) * weight)
	var g := sk.get_bone_global_pose(hand)
	var goal := chest + right * _at.x + Vector3.UP * _at.y + fwd * _at.z
	var rot := turn * Basis(g.basis.get_rotation_quaternion())
	var bar := fwd.rotated(right, pitch)
	var aim := Basis(right, right.cross(bar), -bar)          # in the game the weapon follows the aim, not the hand
	if st.has("left"):                                     # short arms: the weapon comes closer until the left hand reaches it
		var far: Vector3 = goal + rot * socket.transform.origin + aim * _hold_point(st) - _left_rot(right, bar) * _palm.transform.origin
		var p0 := sk.get_bone_global_pose(_arms.Left.up).origin
		var p1 := sk.get_bone_global_pose(_arms.Left.fore).origin
		var arm := p0.distance_to(p1) + p1.distance_to(sk.get_bone_global_pose(_arms.Left.hand).origin) - 0.012
		goal += (p0 - far).normalized() * maxf(0.0, p0.distance_to(far) - arm)
	_reach(sk, _arms.Right, g.origin.lerp(goal, weight), Vector3.DOWN + right * 0.7, rot)
	var l := sk.get_bone_global_pose(_arms.Left.hand)
	if st.has("left"):
		var want := _left_rot(right, bar)
		var hold := (sk.get_bone_global_pose(hand) * socket.transform).origin + aim * _hold_point(st)
		var p := hold - want * _palm.transform.origin                                               # the wrist sits where the palm supports the weapon
		var q := l.basis.get_rotation_quaternion().slerp(want.get_rotation_quaternion(), weight)
		_reach(sk, _arms.Left, l.origin.lerp(p, weight), Vector3.DOWN - right * 0.8, Basis(q))
		error = sk.get_bone_global_pose(_arms.Left.hand).origin.distance_to(p) if weight > 0.99 else 0.0
	else:
		var p := chest - right * 0.30 + Vector3.DOWN * 0.42 + fwd * 0.10
		var hip := sk.get_bone_global_pose(sk.find_bone("LeftLeg")).origin       # the arm hangs beside the thigh, never inside it
		var knee := sk.get_bone_global_pose(sk.find_bone("LeftShin")).origin
		var leg := hip.lerp(knee, clampf((hip.y - p.y + 0.08) / maxf(hip.y - knee.y, 0.05), 0.0, 1.0))
		p -= right * maxf(0.0, 0.17 - (leg - p).dot(right))
		var f := (Vector3.DOWN + fwd * 0.35).normalized()
		var t := (fwd - f * fwd.dot(f)).normalized()
		var want := Basis(f, t, f.cross(t)) * (_arms.Left.frame as Basis).inverse()
		var q := l.basis.get_rotation_quaternion().slerp(want.get_rotation_quaternion(), weight)
		_reach(sk, _arms.Left, l.origin.lerp(p, weight), -fwd - right * 0.4, Basis(q))
		error = 0.0


## Left hand palm up under the barrel, fingers to the right and slightly forward.
func _left_rot(right: Vector3, bar: Vector3) -> Basis:
	var f := (right * 0.85 + bar * 0.35 + right.cross(bar) * 0.25).normalized()
	var t := (bar - f * bar.dot(f)).normalized()
	return Basis(f, t, f.cross(t)) * (_arms.Left.frame as Basis).inverse()


## Two-bone arm to the wrist, elbow towards pole, hand oriented as rot.
func _reach(sk: Skeleton3D, a: Dictionary, wrist: Vector3, pole: Vector3, rot: Basis) -> void:
	var p0 := sk.get_bone_global_pose(a.up).origin
	var p1 := sk.get_bone_global_pose(a.fore).origin
	var p2 := sk.get_bone_global_pose(a.hand).origin
	var l1 := p0.distance_to(p1)
	var l2 := p1.distance_to(p2)
	var to := wrist - p0
	var l := clampf(to.length(), absf(l1 - l2) + 0.03, l1 + l2 - 0.006)
	var dir := to.normalized()
	pole = (pole - dir * pole.dot(dir)).normalized()
	var ca := clampf((l1 * l1 + l * l - l2 * l2) / (2.0 * l1 * l), -1.0, 1.0)
	_swing(sk, a.up, p1 - p0, dir * (l1 * ca) + pole * (l1 * sqrt(1.0 - ca * ca)))
	p1 = sk.get_bone_global_pose(a.fore).origin
	_swing(sk, a.fore, sk.get_bone_global_pose(a.hand).origin - p1, p0 + dir * l - p1)
	_turn(sk, a.hand, rot)


func _swing(sk: Skeleton3D, b: int, a: Vector3, c: Vector3) -> void:
	_turn(sk, b, Basis(Quaternion(a.normalized(), c.normalized())) * Basis(sk.get_bone_global_pose(b).basis.get_rotation_quaternion()))


func _turn(sk: Skeleton3D, b: int, g: Basis) -> void:
	var parent := sk.get_bone_global_pose(sk.get_bone_parent(b)).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(b, parent.inverse() * g.get_rotation_quaternion())
