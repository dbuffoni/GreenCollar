extends SkeletonModifier3D
## Posa di presa: chiude le dita di una mano sopra l'animazione in corso (dopo l'AnimationPlayer).
## Ogni falange ruota verso il palmo attorno a un asse calcolato dalla posa di riposo dello scheletro SOMA,
## quindi funziona con personaggi di proporzioni diverse. "influence" (0..1) sfuma la presa.
## Uso: aggiungere come figlio dello Skeleton3D (lo fa props.gd quando si aggancia un'arma a hand_r/hand_l).

@export var side := "Right"            ## "Right" o "Left"
@export var trigger_finger := false    ## indice quasi disteso, sul grilletto (pistole)
@export var curl := 1.0                ## scala degli angoli: <1 per impugnature sottili, >1 per spesse

const FINGERS := {"Index": [70.0, 80.0, 45.0], "Middle": [75.0, 85.0, 45.0], "Ring": [78.0, 85.0, 45.0],
	"Pinky": [80.0, 85.0, 45.0], "Thumb": [0.0, 25.0, 35.0]}
const TRIGGER := [25.0, 30.0, 15.0]

var _rot := {}        # indice osso -> Quaternion da applicare dopo la posa animata


func _build(sk: Skeleton3D) -> void:
	_rot.clear()
	var o := func(n: String) -> Vector3: return sk.get_bone_global_rest(sk.find_bone(side + n)).origin
	var y: Vector3 = o.call("HandMiddle2") - o.call("Hand")
	var z: Vector3 = o.call("HandIndex1") - o.call("HandPinky1")
	z = (z - y.normalized() * z.dot(y.normalized())).normalized()
	var palm := y.normalized().cross(z).normalized()
	if palm.y > 0.0:                   # a riposo (T/A-pose) il palmo guarda in basso
		palm = -palm
	for f in FINGERS:
		var angles: Array = TRIGGER if (f == "Index" and trigger_finger) else FINGERS[f]
		var first := 1 if f == "Thumb" else 2   # Index1..Pinky1 sono i metacarpi: non si piegano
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
			var axis := d.cross(palm).normalized()          # ruotando attorno a d × palmo la falange va verso il palmo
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
