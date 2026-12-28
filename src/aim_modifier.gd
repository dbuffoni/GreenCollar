class_name AimModifier
extends SkeletonModifier3D
## Ruota il busto finché la canna punta davvero a "yaw", qualunque cosa facciano le gambe. Anello chiuso sull'arma.
var yaw := 0.0            # direzione voluta nello spazio dello scheletro
var weight := 1.0
var socket: Node3D
var _bones := PackedInt32Array()
var _hand := -1


func _process_modification_with_delta(_d: float) -> void:
	var sk := get_skeleton()
	if sk == null or socket == null or weight < 0.01:
		return
	if _hand < 0:
		_hand = sk.find_bone("RightHand")
		for b in ["Spine1", "Spine2", "Chest"]:
			_bones.append(sk.find_bone(b))
	var dir := -(sk.get_bone_global_pose(_hand).basis * socket.transform.basis).z
	var delta := clampf(angle_difference(atan2(dir.x, dir.z), yaw), -2.0, 2.0) * weight
	var r := Basis(Vector3.UP, delta / 3.0)
	for b in _bones:
		var parent := sk.get_bone_global_pose(sk.get_bone_parent(b)).basis
		var g := sk.get_bone_global_pose(b).basis
		sk.set_bone_pose_rotation(b, (parent.inverse() * r * g).get_rotation_quaternion())
