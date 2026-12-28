class_name StanceModifier
extends SkeletonModifier3D
## Impugnatura diversa per ogni arma: porta la mano destra dove quell'arma si tiene e la sinistra sull'arma.
## Lavora dopo AimModifier, nel verso della mira. Misure in metri rispetto al petto: [destra, alto, avanti].
## left: distanza lungo la canna e sotto di essa; assente = braccio sinistro rilassato lungo il fianco. tilt: arma verso l'alto (radianti).
const STANCES := {
	"revolver": {"r": Vector3(0.12, 0.12, 0.52)},                                     # braccio teso, una mano sola
	"pistol": {"r": Vector3(0.02, 0.10, 0.44), "left": Vector2(0.02, 0.07)},           # due mani davanti al petto
	"smg": {"r": Vector3(0.10, -0.02, 0.24), "left": Vector2(0.20, 0.06)},              # raccolta contro il petto
	"nailgun": {"r": Vector3(0.20, -0.14, 0.34)},                                     # una mano, bassa
	"rifle": {"r": Vector3(0.13, 0.05, 0.20), "left": Vector2(0.34, 0.05)},
	"shotgun": {"r": Vector3(0.15, 0.01, 0.18), "left": Vector2(0.40, 0.06)},
	"dbarrel": {"r": Vector3(0.17, -0.10, 0.18), "left": Vector2(0.32, 0.06)},          # sotto l'ascella
	"sniper": {"r": Vector3(0.10, 0.12, 0.20), "left": Vector2(0.38, 0.06)},            # occhio al mirino
	"crossbow": {"r": Vector3(0.12, 0.08, 0.24), "left": Vector2(0.26, 0.06)},
	"lmg": {"r": Vector3(0.17, -0.24, 0.13), "left": Vector2(0.25, 0.03)},              # al fianco
	"flamer": {"r": Vector3(0.15, -0.18, 0.20), "left": Vector2(0.24, 0.04)},
	"launcher": {"r": Vector3(0.14, -0.10, 0.17), "left": Vector2(0.25, 0.06)},
	"tesla": {"r": Vector3(0.16, -0.13, 0.24), "left": Vector2(0.24, 0.06)},
	"extinguisher": {"r": Vector3(0.15, -0.22, 0.26), "left": Vector2(0.16, 0.05)},
	"bat": {"r": Vector3(0.20, 0.06, 0.18), "left": Vector2(-0.11, 0.0), "tilt": 1.15},   # caricata sopra la spalla
	"axe": {"r": Vector3(0.12, -0.12, 0.28), "left": Vector2(0.24, 0.0), "tilt": 0.75},   # di traverso davanti al petto
}
var id := ""
var weight := 0.0
var yaw := 0.0
var pitch := 0.0                 # quanto la canna è alzata in questo momento (tilt compreso)
var socket: Node3D
var error := 0.0                 # distanza mano sinistra-arma, per i test
var _arms := {}
var _at := Vector3.ZERO          # passaggio morbido da un'arma all'altra
var _fresh := true


func _setup(sk: Skeleton3D) -> void:
	for s: String in ["Left", "Right"]:
		var f := sk.get_bone_rest(sk.find_bone(s + "HandMiddle1")).origin.normalized()
		var t := sk.get_bone_rest(sk.find_bone(s + "HandThumb1")).origin
		t = (t - f * t.dot(f)).normalized()
		_arms[s] = {"up": sk.find_bone(s + "Arm"), "fore": sk.find_bone(s + "ForeArm"), "hand": sk.find_bone(s + "Hand"), "frame": Basis(f, t, f.cross(t))}


static func tilt_of(w: String) -> float:
	return STANCES.get(w, {}).get("tilt", 0.0)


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
	# busto di tre quarti: la spalla sinistra viene avanti, come chi imbraccia davvero, e la testa resta sul bersaglio
	var side: float = (0.75 if st.r.y < -0.05 else 0.55) * weight if st.has("left") and st.left.x > 0.1 else 0.0
	for b: Array in [["Spine2", -0.45], ["Chest", -0.55], ["Neck1", 0.5], ["Head", 0.5]]:
		var i := sk.find_bone(b[0])
		_turn(sk, i, Basis(Vector3.UP, side * b[1]) * Basis(sk.get_bone_global_pose(i).basis.get_rotation_quaternion()))
	var chest := sk.get_bone_global_pose(sk.find_bone("Chest")).origin
	var hand: int = _arms.Right.hand
	var turn := Basis(right, st.get("tilt", 0.0) * weight)
	var g := sk.get_bone_global_pose(hand)
	var goal := chest + right * _at.x + Vector3.UP * _at.y + fwd * _at.z
	_reach(sk, _arms.Right, g.origin.lerp(goal, weight), Vector3.DOWN + right * 0.7, turn * Basis(g.basis.get_rotation_quaternion()))
	var bar := fwd.rotated(right, pitch)
	var l := sk.get_bone_global_pose(_arms.Left.hand)
	if st.has("left"):
		var grip := (sk.get_bone_global_pose(hand) * socket.transform).origin
		var up := right.cross(bar)
		var p: Vector3 = grip + bar * st.left.x - up * (st.left.y + 0.03) - right * 0.07            # il polso sta a sinistra e sotto, il palmo regge
		var f := (right * 0.85 + bar * 0.35 + up * 0.25).normalized()
		var t := (bar - f * bar.dot(f)).normalized()
		var want := Basis(f, t, f.cross(t)) * (_arms.Left.frame as Basis).inverse()
		var q := l.basis.get_rotation_quaternion().slerp(want.get_rotation_quaternion(), weight)
		_reach(sk, _arms.Left, l.origin.lerp(p, weight), Vector3.DOWN - right * 0.8, Basis(q))
		error = sk.get_bone_global_pose(_arms.Left.hand).origin.distance_to(p) if weight > 0.99 else 0.0
	else:
		var p := chest - right * 0.30 + Vector3.DOWN * 0.42 + fwd * 0.10
		var f := (Vector3.DOWN + fwd * 0.35).normalized()
		var t := (fwd - f * fwd.dot(f)).normalized()
		var want := Basis(f, t, f.cross(t)) * (_arms.Left.frame as Basis).inverse()
		var q := l.basis.get_rotation_quaternion().slerp(want.get_rotation_quaternion(), weight)
		_reach(sk, _arms.Left, l.origin.lerp(p, weight), -fwd - right * 0.4, Basis(q))
		error = 0.0


## Braccio a due ossa fino al polso, gomito verso pole, mano orientata come rot.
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
