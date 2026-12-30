class_name StepModifier
extends SkeletonModifier3D
## Real steps while furniture is being moved or the body turns on the spot: a foot on the floor stays exactly where it landed, the other one swings to where the body is going.
## Any speed and any direction: the hips turn towards the way they go, the torso stays on the furniture. Runs before GripModifier.
var weight := 0.0
var vel := Vector2.ZERO              # of the body, in the world
var front := 9.0                     # how far ahead the furniture is
var spot := false                    # standing with free hands: the feet belong where the idle animation has them
var lead := 0.0                      # how much further the body is about to turn: a step lands facing that way
var look := 0.0                      # where the aim is, compared with the body: the pelvis goes half way
var landings := 0                    # steps taken so far, for the sound
const LANE := 0.105                  # half the distance between the feet
const SPREAD := 0.45                 # on the spot, how much further than in the idle pose one foot may turn from the other
const TOE := 0.13                    # from the ball of the foot to the tip of the shoe, and a little air
var _legs: Array = []
var _hips := -1
var _spine := -1
var _phase := 0.0
var _turn_hips := 0.0
var _drop := 0.0
var _calm := 0.0                     # seconds since the body stopped turning
var _v := Vector2.ZERO


func _setup(sk: Skeleton3D) -> void:
	_hips = sk.find_bone("Hips")
	for b in sk.get_bone_children(_hips):
		if sk.get_bone_name(b).begins_with("Spine"):
			_spine = b
	for s: String in ["Left", "Right"]:
		var l := {"on": false, "at": Vector2.ZERO, "from": Vector2.ZERO, "yaw": 0.0, "yaw0": 0.0, "up": 0.0, "tilt": 0.0, "swing": false, "t": 0.0}
		for b: String in ["Leg", "Shin", "Foot", "ToeBase"]:
			l[b] = sk.find_bone(s + b)
			l[b + "0"] = sk.get_bone_global_rest(l[b])
		l.side = signf(l.Leg0.origin.x)
		l.l1 = l.Leg0.origin.distance_to(l.Shin0.origin)
		l.l2 = l.Shin0.origin.distance_to(l.Foot0.origin)
		_legs.append(l)


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if weight < 0.01:
		for l: Dictionary in _legs: l.on = false
		return
	if _legs.is_empty():
		_setup(sk)
	var world := sk.global_transform
	var inv := world.affine_inverse()
	var body := Vector2(world.origin.x, world.origin.z)
	var facing := atan2(world.basis.z.x, world.basis.z.z)
	for l: Dictionary in _legs:
		if not l.on or l.at.distance_to(body) > 1.3:          # starts from wherever the animation has the foot
			var p := world * sk.get_bone_global_pose(l.ToeBase).origin
			l.merge({"on": true, "at": Vector2(p.x, p.z), "from": Vector2(p.x, p.z), "yaw": facing, "yaw0": facing, "up": 0.0, "tilt": 0.0, "swing": false}, true)
	_v = _v.lerp(vel, 1.0 - exp(-dt * 25.0))
	var seat := world * sk.get_bone_global_pose(_hips).origin
	if spot:
		_shuffle(dt, sk, world, body, facing)
	else:
		_walk(dt, body, facing, Vector2(seat.x, seat.z))
	# hips towards the way it goes, torso still
	var g := sk.get_bone_global_pose(_hips)
	var spine := sk.get_bone_global_pose(_spine)
	var q := Basis(Vector3.UP, _turn_hips * weight)
	var need := 0.0
	var goals: Array = []
	for l: Dictionary in _legs:
		var turn := Basis(Vector3.UP, angle_difference(facing, l.yaw))
		var roll := turn * Basis(Vector3.RIGHT, l.tilt)
		var toe := inv * Vector3(l.at.x, 0, l.at.y)
		toe.y = l.ToeBase0.origin.y + l.up
		var ankle: Vector3 = toe - roll * (l.ToeBase0.origin - l.Foot0.origin)
		var top: Vector3 = g.origin + q * (sk.get_bone_global_pose(l.Leg).origin - g.origin)
		var flat := Vector2(ankle.x - top.x, ankle.z - top.z).length()
		var most: float = (l.l1 + l.l2) * 0.985
		need = maxf(need, top.y - ankle.y - sqrt(maxf(most * most - flat * flat, 0.04)))
		goals.append([ankle, turn, roll])
	_drop = maxf(lerpf(_drop, need, 1.0 - exp(-dt * 14.0)), need - 0.02)
	g.origin.y -= clampf(_drop, 0.0, 0.17) * weight
	g.basis = q * g.basis
	sk.set_bone_global_pose(_hips, g)
	_turn(sk, _spine, spine.basis)
	for i in 2:
		_leg(sk, _legs[i], goals[i][0], goals[i][1], goals[i][2])


## Decides where the feet are. Lengths and times come from the speed, so that a foot leaves the floor just when the leg is fully stretched.
func _walk(dt: float, body: Vector2, facing: float, seat: Vector2) -> void:
	var ahead := Vector2(sin(facing), cos(facing))
	var s := _v.length()
	var go := s > 0.25
	var way := _v / s if go else Vector2.ZERO
	var off := angle_difference(facing, atan2(way.x, way.y)) if go else 0.0
	if absf(off) > PI * 0.55:                                  # going backwards, the hips turn the short way
		off = angle_difference(PI, off)
	_turn_hips = lerp_angle(_turn_hips, clampf(off, -1.05, 1.05) * 0.85, 1.0 - exp(-dt * 10.0))
	var hips := facing + _turn_hips
	var left := Vector2(cos(hips), -sin(hips))
	var long := clampf(0.3 + s * 0.12, 0.35, 0.66)              # metres the body covers over a planted foot
	var duty := clampf(0.66 - s * 0.075, 0.36, 0.6)            # share of the time a foot is on the floor
	var secs := long / maxf(s * duty, 0.01)
	var reach := absf(way.dot(ahead)) * long * 0.5
	var under := (seat - body).dot(ahead) + 0.04 - 0.05 * maxf(way.dot(ahead), 0.0)      # below the hips, a little behind when leaning into it
	var mid := body + ahead * minf(under, front - TOE - reach)   # feet never go under or into the furniture: the whole step moves back
	if go:
		_phase = fposmod(_phase + dt / secs, 1.0)
	for i in 2:
		var l: Dictionary = _legs[i]
		var home: Vector2 = mid + left * LANE * l.side
		if go:
			var f := fposmod(_phase + i * 0.5, 1.0)
			if f < duty:
				_land(l)
				l.tilt = lerpf(0.0, 0.95, smoothstep(0.35, 1.0, f / duty)) * clampf(way.dot(Vector2(sin(l.yaw), cos(l.yaw))), 0.0, 1.0)
			else:
				_lift(l)
				var u := (f - duty) / (1.0 - duty)
				_swing(l, home + _v * (1.0 - f) * secs + way * long * 0.5, hips, u, 0.05 + 0.03 * s)
		else:                                                    # standing: a small step at a time until both feet are in place
			home += ahead * (0.07 if i == 0 else -0.11)
			if l.swing:
				l.t = minf(l.t + dt / 0.2, 1.0)
				_swing(l, home, facing, l.t, 0.05)
				if l.t >= 1.0: _land(l)
			elif l.at.distance_to(home) > 0.13 and not _legs[1 - i].swing:
				_lift(l)
			l.tilt = move_toward(l.tilt, 0.0, dt * 4.0)


## On the spot: one foot at a time, the one that is most out of place, and only when it is worth a step.
## Small steps: a foot never turns far from the other one, and the pelvis stays between the feet and the aim.
func _shuffle(dt: float, sk: Skeleton3D, world: Transform3D, body: Vector2, facing: float) -> void:
	var idle: Array = []                                       # where the idle animation has each foot: [from the body, yaw]
	var gone: Array = []                                       # how far each foot has turned from there
	for l: Dictionary in _legs:
		var toe := sk.get_bone_global_pose(l.ToeBase).origin
		var foot := toe - sk.get_bone_global_pose(l.Foot).origin
		var rest: Vector3 = l.ToeBase0.origin - l.Foot0.origin
		var p := world * toe
		var yaw := facing + clampf(angle_difference(atan2(rest.x, rest.z), atan2(foot.x, foot.z)), -0.6, 0.6)
		idle.append([Vector2(p.x, p.z) - body, yaw])
		gone.append(angle_difference(yaw, l.yaw))
	_turn_hips = lerp_angle(_turn_hips, clampf(((gone[0] + gone[1]) * 0.5 + look) * 0.5, -0.6, 0.6), 1.0 - exp(-dt * 14.0))
	_calm = _calm + dt if absf(look) < 0.12 and absf(lead) < 0.05 else 0.0
	var behind: float = absf(gone[0] + gone[1]) * 0.5              # a sudden turn: longer and quicker steps
	var spread := SPREAD + clampf((behind - 0.7) * 1.0, 0.0, 0.75)
	var secs := lerpf(0.16, 0.10, smoothstep(0.4, 1.2, behind))
	var worst := -1
	var most := 0.55 if _calm > 0.2 else 1.0                     # the turn is over: back into the idle pose, even with a tiny step
	var goals: Array = []
	for i in 2:
		var l: Dictionary = _legs[i]
		var out := spread if l.side > 0.0 else SPREAD * 0.8       # toes may open outwards a lot, inwards only a little
		var inn := SPREAD * 0.8 if l.side > 0.0 else spread
		var by := clampf(lead, gone[1 - i] - inn, gone[1 - i] + out)
		var home: Vector2 = body + idle[i][0].rotated(-by)         # Vector2 turns the other way round
		goals.append([home, idle[i][1] + by])
		var wrong := maxf(l.at.distance_to(home) / 0.13, absf(angle_difference(l.yaw, idle[i][1] + by)) / 0.32)
		if (by - gone[i]) * l.side > 0.0: wrong *= 1.3             # the foot that opens outwards goes first: legs never cross
		if wrong > most and not l.swing:
			most = wrong
			worst = i
	if worst >= 0 and (not _legs[1 - worst].swing or behind > 0.7 and _legs[1 - worst].t > 0.6):
		_lift(_legs[worst])
	for i in 2:
		var l: Dictionary = _legs[i]
		if l.swing:
			l.t = minf(l.t + dt / secs, 1.0)
			if l.t < 0.7 or not l.has("goal"):             # about to touch the floor: it no longer changes its mind
				l.goal = goals[i]
			_swing(l, l.goal[0], l.goal[1], l.t, 0.05)
			if l.t >= 1.0: _land(l)
		else:
			l.up = 0.0
			l.tilt = move_toward(l.tilt, 0.0, dt * 4.0)


func _lift(l: Dictionary) -> void:
	if not l.swing:
		l.merge({"swing": true, "from": l.at, "yaw0": l.yaw, "tilt0": l.tilt, "t": 0.0}, true)


func _land(l: Dictionary) -> void:
	if l.swing:
		l.swing = false
		landings += 1
	l.up = 0.0


func _swing(l: Dictionary, to: Vector2, yaw: float, u: float, high: float) -> void:
	l.t = u
	l.at = l.from.lerp(to, smoothstep(0.0, 1.0, u))
	l.yaw = lerp_angle(l.yaw0, yaw, smoothstep(0.0, 1.0, u))
	l.up = sin(PI * u) * high
	l.tilt = lerpf(l.tilt0, 0.0, smoothstep(0.1, 0.8, u))


## Two bones that bring the ankle to its place, knee towards the way the foot points.
func _leg(sk: Skeleton3D, l: Dictionary, ankle: Vector3, turn: Basis, roll: Basis) -> void:
	var top := sk.get_bone_global_pose(l.Leg).origin
	var to := ankle - top
	var far := clampf(to.length(), absf(l.l1 - l.l2) + 0.05, l.l1 + l.l2 - 0.002)
	var dir := to.normalized()
	var pole := turn * Vector3(l.side * 0.12, 0, 1)
	pole = (pole - dir * pole.dot(dir)).normalized()
	var ca := clampf((l.l1 * l.l1 + far * far - l.l2 * l.l2) / (2.0 * l.l1 * far), -1.0, 1.0)
	var thigh := dir * ca + pole * sqrt(1.0 - ca * ca)
	var knee: Vector3 = top + thigh * l.l1
	_turn(sk, l.Leg, _bone(l.Leg0, l.Shin0.origin, thigh, turn))
	_turn(sk, l.Shin, _bone(l.Shin0, l.Foot0.origin, (top + dir * far - knee).normalized(), turn))
	_turn(sk, l.Foot, roll * l.Foot0.basis)
	_turn(sk, l.ToeBase, turn * l.ToeBase0.basis)


## The bone at rest, turned like the foot and then aimed: the knee never twists.
func _bone(rest: Transform3D, tip: Vector3, dir: Vector3, turn: Basis) -> Basis:
	var was := turn * (tip - rest.origin).normalized()
	return Basis(Quaternion(was, dir)) * turn * rest.basis


func _turn(sk: Skeleton3D, b: int, g: Basis) -> void:
	var parent := sk.get_bone_global_pose(sk.get_bone_parent(b)).basis.get_rotation_quaternion()
	var want := parent.inverse() * g.get_rotation_quaternion()
	sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b).slerp(want, weight))
