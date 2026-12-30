extends SkeletonModifier3D
## Holding pose: closes the fingers of one hand on top of the running animation (after the AnimationPlayer).
## Every phalanx turns towards the palm around an axis worked out from the rest pose of the SOMA skeleton,
## so it works with characters of different proportions. "influence" (0..1) fades the grip.
## Usage: add as a child of the Skeleton3D (props.gd does it when a weapon is attached to hand_r/hand_l).

@export var side := "Right"            ## "Right" or "Left"
@export var trigger_finger := false    ## index finger almost straight, on the trigger (pistols)
@export var curl := 1.0                ## angle scale: <1 for thin grips, >1 for thick ones

const FINGERS := {"Index": [70.0, 80.0, 45.0], "Middle": [75.0, 85.0, 45.0], "Ring": [78.0, 85.0, 45.0],
	"Pinky": [80.0, 85.0, 45.0], "Thumb": [0.0, 25.0, 35.0]}
const TRIGGER := [25.0, 30.0, 15.0]

var _rot := {}        # bone index -> Quaternion to apply after the animated pose


func _build(sk: Skeleton3D) -> void:
	_rot.clear()
	var o := func(n: String) -> Vector3: return sk.get_bone_global_rest(sk.find_bone(side + n)).origin
	var y: Vector3 = o.call("HandMiddle2") - o.call("Hand")
	var z: Vector3 = o.call("HandIndex1") - o.call("HandPinky1")
	z = (z - y.normalized() * z.dot(y.normalized())).normalized()
	var palm := y.normalized().cross(z).normalized()
	if palm.y > 0.0:                   # at rest (T/A-pose) the palm faces down
		palm = -palm
	for f in FINGERS:
		var angles: Array = TRIGGER if (f == "Index" and trigger_finger) else FINGERS[f]
		var first := 1 if f == "Thumb" else 2   # Index1..Pinky1 are the metacarpals: they do not bend
		for k in range(first, first + 3):
			var ang: float = angles[k - first] if f != "Thumb" else angles[k - 1]
			var b := sk.find_bone(side + "Hand" + f + str(k))
			if b < 0 or ang == 0.0:
				continue
			var nxt := sk.find_bone(side + "Hand" + f + str(k + 1))
			if nxt < 0:
				nxt = sk.find_bone(side + "Hand" + f + "End")
			var rest := sk.get_bone_global_rest(b)
			var d := sk.get_bone_global_rest(nxt).origin - rest.origin
			var axis := d.cross(palm).normalized()          # turning around d × palm, the phalanx goes towards the palm
			var local := (rest.basis.orthonormalized().inverse() * axis).normalized()
			_rot[b] = Quaternion(local, deg_to_rad(ang * curl))


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if _rot.is_empty():
		_build(sk)
	for b in _rot:
		sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b) * _rot[b])
