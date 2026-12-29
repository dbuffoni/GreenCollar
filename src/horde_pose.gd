class_name HordePose
extends RefCounted
## Ritocchi alle pose mentre si cuociono (HordeBaker): bocca che si apre, mani che toccano davvero, braccia diverse per ogni corsa.
## Tutto è in coordinate del modello: x verso la sinistra dello zombie, y in alto, z in avanti.
const VERSION := 5

## Bocca a riposo: x, y della fessura e mezza larghezza, misurate sui volti.
const MOUTH := {
	"z01_ceo": Vector3(0.000, 1.601, 0.035), "z02_director": Vector3(-0.002, 1.514, 0.031), "z03_manager": Vector3(-0.006, 1.587, 0.033),
	"z04_junior": Vector3(-0.005, 1.5655, 0.028), "z05_developer": Vector3(-0.007, 1.436, 0.023), "z06_accountant": Vector3(-0.001, 1.443, 0.029),
	"z07_clerk": Vector3(0.001, 1.560, 0.034), "z08_janitor": Vector3(-0.003, 1.644, 0.035), "z09_cleaner": Vector3(0.002, 1.430, 0.031),
	"z10_guard": Vector3(-0.001, 1.624, 0.034),
}
const LIP := 0.0022          # mezza altezza della fessura a riposo: è la striscia che si apre
const GAPE := 27.0           # gradi di apertura massima

## Colpi contro porte e mobili. hands: L e R alternate, B insieme, P puntate sempre, X una puntata e l'altra che afferra, "" di peso (spalla).
## y: altezza del contatto in metri veri; x: distanza dal centro; top: colpisce il piano dall'alto e non la faccia davanti; up: carica.
const STRIKE := {
	"bang_fists": {"hands": "LR", "y": 1.36, "x": 0.15, "up": 0.24, "fist": 1.0, "beat": 0.62},
	"slam_high": {"hands": "B", "y": 1.42, "x": 0.13, "up": 0.50, "fist": 1.0, "beat": 1.0},
	"shove": {"hands": "P", "y": 1.18, "x": 0.20, "up": 0.0, "fist": 0.0, "beat": 1.25},
	"bang_shoulder": {"hands": "", "beat": 1.25},
	"ram": {"hands": "", "beat": 1.7},
	"bang_claw": {"hands": "LR", "y": 0.50, "x": 0.15, "up": 0.30, "fist": 0.35, "beat": 0.62, "low": true},
	"slam_low": {"hands": "B", "y": 0.77, "x": 0.15, "up": 0.50, "fist": 1.0, "beat": 1.0, "low": true, "top": true},
	"reach_over": {"hands": "X", "y": 0.77, "x": 0.19, "up": 0.22, "fist": 0.2, "beat": 1.25, "low": true, "top": true},
}
## Corse: polso rispetto alla spalla [x verso fuori, y, z] a sinistra e a destra, oscillazione col passo, dita chiuse (0-1), polso piegato in gradi.
const RUN := {
	"run_jog": [Vector3(0.10, -0.52, -0.04), Vector3(0.12, -0.51, -0.08), Vector3(0.0, 0.02, 0.13), 0.25, 12.0],
	"run_limp": [Vector3(0.40, -0.26, -0.08), Vector3(-0.17, -0.34, 0.24), Vector3(0.02, 0.06, 0.05), 0.55, 20.0],
	"run_stagger": [Vector3(0.47, -0.05, 0.02), Vector3(0.45, -0.22, 0.06), Vector3(0.0, 0.20, 0.08), 0.15, 35.0],
	"run_reach": [Vector3(-0.02, 0.02, 0.53), Vector3(0.0, -0.09, 0.50), Vector3(0.0, 0.07, 0.06), 0.45, -18.0],
	"run_flail": [Vector3(0.20, 0.34, 0.20), Vector3(0.24, 0.26, 0.22), Vector3(0.05, 0.20, 0.24), 0.35, 25.0],
	"run_hunched": [Vector3(0.17, -0.27, -0.40), Vector3(0.19, -0.22, -0.42), Vector3(0.02, 0.04, 0.06), 0.6, 0.0],
	"run_fast": [Vector3(0.05, -0.30, 0.10), Vector3(0.05, -0.30, 0.10), Vector3(-0.02, 0.10, 0.27), 1.0, 0.0],
}
const SIDES := ["Left", "Right"]


static func key() -> Array:
	return [VERSION, MOUTH, LIP, GAPE, STRIKE, RUN]


static func _turn(sk: Skeleton3D, i: int, q: Quaternion) -> void:      # ruota un osso, asse nello spazio dello scheletro
	var pb := sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(i, (pb.inverse() * q * pb * sk.get_bone_pose_rotation(i)).normalized())


## Porta il polso su un punto, col gomito verso pole. w: quanto conta rispetto alla posa originale.
static func reach(sk: Skeleton3D, side: int, to: Vector3, pole: Vector3, w := 1.0) -> void:
	if w <= 0.001:
		return
	var n: String = SIDES[side]
	var ia := sk.find_bone(n + "Arm")
	var ib := sk.find_bone(n + "ForeArm")
	var a := sk.get_bone_global_pose(ia).origin
	var b := sk.get_bone_global_pose(ib).origin
	var c := sk.get_bone_global_pose(sk.find_bone(n + "Hand")).origin
	to = c.lerp(to, w)
	var la := a.distance_to(b)
	var lb := b.distance_to(c)
	var v := to - a
	var d := clampf(v.length(), absf(la - lb) + 0.02, (la + lb) * 0.995)
	v = v.normalized()
	var cs := clampf((la * la + d * d - lb * lb) / (2.0 * la * d), -1.0, 1.0)
	var side_v := (pole - v * pole.dot(v)).normalized()
	var e := a + v * la * cs + side_v * la * sqrt(1.0 - cs * cs)
	_turn(sk, ia, Quaternion((b - a).normalized(), (e - a).normalized()))
	b = sk.get_bone_global_pose(ib).origin
	c = sk.get_bone_global_pose(sk.find_bone(n + "Hand")).origin
	_turn(sk, ib, Quaternion((c - b).normalized(), (a + v * d - b).normalized()))


## Gira la mano: dita verso dir, palmo verso palm.
static func aim_hand(sk: Skeleton3D, side: int, dir: Vector3, palm: Vector3) -> void:
	var i := sk.find_bone(SIDES[side] + "Hand")
	var m := sk.find_bone(SIDES[side] + "HandMiddle1")
	var r := sk.get_bone_global_rest(i)
	var fwd := (sk.get_bone_global_rest(m).origin - r.origin).normalized()
	var from := _frame(fwd, Vector3.DOWN)                # a riposo (braccia a T) il palmo guarda in basso
	var g := _frame(dir, palm) * from.inverse() * r.basis.orthonormalized()
	var pb := sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.orthonormalized()
	sk.set_bone_pose_rotation(i, (pb.inverse() * g).get_rotation_quaternion())


static func _frame(f: Vector3, down: Vector3) -> Basis:
	f = f.normalized()
	var d := (down - f * down.dot(f)).normalized()
	return Basis(f, d, f.cross(d))


## Dita: 0 tese, 1 pugno. wrist: gradi di polso, verso il palmo.
static func curl(sk: Skeleton3D, side: int, k: float, wrist := 0.0) -> void:
	var ax := Vector3.BACK * (-1.0 if side == 0 else 1.0)
	for f in ["Index", "Middle", "Ring", "Pinky"]:
		for j in 3:
			var i := sk.find_bone("%sHand%s%d" % [SIDES[side], f, j + 1])
			var l := (sk.get_bone_global_rest(i).basis.orthonormalized().inverse() * ax).normalized()
			sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(l, deg_to_rad([66.0, 92.0, 62.0][j] * k)))
	if wrist != 0.0:
		var h := sk.find_bone(SIDES[side] + "Hand")
		var l := (sk.get_bone_global_rest(h).basis.orthonormalized().inverse() * ax).normalized()
		sk.set_bone_pose_rotation(h, sk.get_bone_pose_rotation(h) * Quaternion(l, deg_to_rad(wrist)))


## Braccia di una corsa: ogni andatura ha il suo modo di portarle.
static func run_arms(sk: Skeleton3D, c: String, u: float, wide: float) -> void:
	var d: Array = RUN[c]
	var step := clampf((sk.get_bone_global_pose(sk.find_bone("LeftFoot")).origin.z - sk.get_bone_global_pose(sk.find_bone("RightFoot")).origin.z) / 0.7, -1.0, 1.0)
	for s in 2:
		var o: float = 1.0 if s == 0 else -1.0
		var sh := sk.get_bone_global_pose(sk.find_bone(SIDES[s] + "Arm")).origin
		var p: Vector3 = d[s] - d[2] * step * o              # il braccio va opposto alla sua gamba
		p += Vector3(0.02, 0.025, 0.02) * sin(u * TAU * (3.0 + s) + s * 2.0)      # mai due passi identici
		p.x += wide
		var back := p.z < -0.2
		reach(sk, s, sh + Vector3(p.x * o, p.y, p.z), Vector3(0.7 * o, -0.35, 0.3 if back else -0.7))
		if c == "run_limp" and s == 1:                       # si tiene la pancia
			aim_hand(sk, s, Vector3(0.9, -0.1, 0.35), Vector3(0.2, 0.0, -1.0))
		elif c == "run_reach":
			aim_hand(sk, s, Vector3(0, 0.25, 1), Vector3(0, -1, 0.25))
		curl(sk, s, d[3], d[4] if c != "run_reach" and not (c == "run_limp" and s == 1) else 0.0)


## Apertura della bocca (0-1) in un punto della clip.
static func gape(c: String, u: float) -> float:
	var w := 0.5 + 0.5 * sin(u * TAU * 2.0)
	if c == "attack_bite":                               # si spalanca, azzanna al 45% (quando il server ferisce), poi strappa
		if u < 0.40: return smoothstep(0.04, 0.26, u)
		if u < 0.46: return 1.0 - smoothstep(0.40, 0.46, u) * 0.92
		return 0.08 + 0.5 * maxf(0.0, sin((u - 0.46) / 0.54 * PI * 3.0)) * (1.0 - smoothstep(0.8, 1.0, u))
	if c.begins_with("attack"): return 0.35 + 0.5 * smoothstep(0.1, 0.4, u) * (1.0 - smoothstep(0.55, 0.95, u))
	if STRIKE.has(c) or c == "kick": return 0.25 + 0.55 * w
	if c.begins_with("hit_") or c.begins_with("lose_"): return 0.85 * (1.0 - u * 0.6)
	if c.begins_with("death"): return lerpf(0.8, 0.45, smoothstep(0.2, 1.0, u))
	if c in ["stun", "shocked", "trip", "trip_fall", "fallen", "act", "act2"]: return 0.45 + 0.4 * w
	if c.begins_with("run") or c == "sprint" or c == "crawl": return 0.35 + 0.3 * w
	return 0.10 + 0.16 * w


static func jaw(sk: Skeleton3D, k: float) -> void:
	var i := sk.find_bone("Jaw")
	var l := (sk.get_bone_global_rest(i).basis.orthonormalized().inverse() * Vector3.RIGHT).normalized()
	sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(l, deg_to_rad(GAPE * k)))


## Il morso: allunga il collo e tiene il viso verso la preda invece che verso terra.
static func bite(sk: Skeleton3D, u: float) -> void:
	var k := smoothstep(0.05, 0.3, u) * (1.0 - smoothstep(0.85, 1.0, u))
	var snap := smoothstep(0.38, 0.46, u) * (1.0 - smoothstep(0.5, 0.62, u))
	var tear := sin((u - 0.46) * TAU * 4.0) * smoothstep(0.5, 0.6, u) * (1.0 - smoothstep(0.85, 1.0, u))
	var i := sk.find_bone("Head")
	var f := sk.get_bone_global_pose(i).basis.get_rotation_quaternion() * sk.get_bone_global_rest(i).basis.get_rotation_quaternion().inverse() * Vector3.BACK
	var down := asin(clampf(-f.y, -1.0, 1.0))            # quanto guarda in basso
	var fix := maxf(0.0, down - 0.12 - 0.3 * snap) * k
	for b: Array in [["Neck1", 0.35], ["Head", 0.65]]:
		_turn(sk, sk.find_bone(b[0]), Quaternion(Vector3.UP, tear * 0.16) * Quaternion(Vector3.RIGHT, -fix * b[1]))
	for s in 2:                                          # le mani afferrano le spalle della preda e la tirano a sé, senza coprire il viso
		var o: float = 1.0 if s == 0 else -1.0
		var sh := sk.get_bone_global_pose(sk.find_bone(SIDES[s] + "Arm")).origin
		var pull := lerpf(0.46, 0.33, smoothstep(0.25, 0.45, u)) + 0.03 * tear * o
		reach(sk, s, Vector3(0.24 * o, minf(sh.y - 0.03, 1.40), sh.z + pull), Vector3(0.9 * o, -0.5, -0.2))
		aim_hand(sk, s, Vector3(-0.25 * o, 0.1, 1.0), Vector3(-0.5 * o, -0.9, 0.0))


static func beats(c: String, secs: float) -> int:
	return maxi(1, roundi(secs / STRIKE[c].beat / 1.6))      # in gioco girano a 1,75x


## 0 carica, 1 contatto. Il contatto dura un decimo di battuta.
static func hit(u: float) -> float:
	if u < 0.42: return 0.0
	if u < 0.58: return pow((u - 0.42) / 0.16, 1.7)
	return 1.0 if u < 0.70 else 1.0 - smoothstep(0.70, 1.0, u)


## Busto in avanti finché la spalla arriva a portata.
static func stoop(sk: Skeleton3D, to: Vector3, room: float, steps: int) -> void:
	for n in steps:
		var far := 0.0
		for s in SIDES:
			far = maxf(far, (sk.get_bone_global_pose(sk.find_bone(s + "Arm")).origin - Vector3(0, to.y, to.z)).length_squared() - pow(sk.get_bone_global_pose(sk.find_bone(s + "Arm")).origin.x, 2.0))
		if sqrt(maxf(far, 0.0)) < room:
			return
		for b in ["Spine1", "Spine2", "Chest"]:
			_turn(sk, sk.find_bone(b), Quaternion(Vector3.RIGHT, deg_to_rad(1.6)))


## Mani di un colpo. face: distanza della faccia del mobile. fix: dalla posa al modello (rotazione nulla). s: scala in gioco.
static func strike(sk: Skeleton3D, c: String, beat: float, face: float, fix: Transform3D, s: float) -> void:
	var d: Dictionary = STRIKE[c]
	var u := fposmod(beat, 1.0)
	var left := posmod(int(floor(beat)), 2) == 0
	var top: bool = d.get("top", false)
	var inv := fix.affine_inverse()
	var y: float = d.y / s + (0.045 if top else 0.0)
	var arm := sk.get_bone_global_rest(sk.find_bone("LeftArm")).origin.distance_to(sk.get_bone_global_rest(sk.find_bone("LeftHand")).origin)
	stoop(sk, inv * Vector3(0, y, face + (0.06 if top else -0.09)), arm * 0.93, 22 if d.get("low", false) else ceili(16.0 * (1.0 if d.hands == "P" else hit(u))))
	for k in 2:
		var o: float = 1.0 if k == 0 else -1.0
		var h := 1.0
		var to := Vector3(d.x * o, y, face)
		match d.hands:
			"LR": h = hit(u) if (k == 0) == left else 0.0
			"B": h = hit(u)
			"P": h = 1.0
			"X": h = 1.0 if k == 0 else hit(u)
		var dir := Vector3(0, 0, 1)
		var palm := Vector3(0, -1, 0)
		if d.hands == "P":                                 # palmi piatti contro il mobile
			dir = Vector3(0.12 * o, 1, 0.1)
			palm = Vector3(0, 0, 1)
		elif c == "bang_claw":                             # unghie che scendono lungo la faccia
			dir = Vector3(0, 0.45 - h, 0.9)
			to.y += 0.10 * (1.0 - smoothstep(0.58, 0.72, u))
		elif d.hands == "X" and k == 1:                    # allunga la mano verso chi sta di là, poi ricade sul piano
			to.z += 0.24
		if d.fist >= 0.9 and top:
			palm = Vector3(-o, 0, 0)                          # pugni a martello
		elif d.fist >= 0.9:
			palm = Vector3(-0.6 * o, -0.8, 0)
		curl(sk, k, d.fist)
		var up := Vector3(to.x * 1.25, y + d.up, face - (0.10 if top else 0.34))
		for pass_n in 2:                                   # prima il polso, poi si corregge di quanto sporge la mano
			var at := up.lerp(to, h)
			reach(sk, k, inv * at, Vector3(0.75 * o, -0.65, -0.2))
			aim_hand(sk, k, dir, palm)
			if pass_n == 0:
				var tip := -INF
				var low := INF
				for b in ["HandMiddle1", "HandMiddle2", "HandMiddle3", "HandIndex2", "HandMiddleEnd", "Hand"]:
					var q := fix * sk.get_bone_global_pose(sk.find_bone(SIDES[k] + b)).origin
					tip = maxf(tip, q.z)
					low = minf(low, q.y)
				var w := fix * sk.get_bone_global_pose(sk.find_bone(SIDES[k] + "Hand")).origin
				if top:
					to.y = d.y / s + (w.y - low) + 0.018
				else:
					to.z = face - (tip - w.z) - 0.014
				if absf(at.y - w.y) + absf(at.z - w.z) > 0.3:
					break                                          # fuori portata: resta com'è


# ---------- pesi sbagliati ----------
## Orli di giacche e camicie legati per errore a mani e dita lontane: si stirerebbero come spuntoni. Tornano al busto.
static func strays(a: Array, rest: PackedVector3Array) -> void:
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bones: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var wts: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1]
	for i in pos.size():
		var lost := 0.0
		var slot := 0
		var most := 0
		for k in 4:
			var b := int(bones[i * 4 + k])
			if (b >= 15 and b <= 39 or b >= 43 and b <= 67) and wts[i * 4 + k] > 0.0 and pos[i].distance_to(rest[b]) > 0.2:
				lost += wts[i * 4 + k]
				wts[i * 4 + k] = 0.0
				slot = k
			if wts[i * 4 + k] > wts[i * 4 + most]:
				most = k
		if lost <= 0.0:
			continue
		if wts[i * 4 + most] > 0.3:                        # c'è già un osso giusto: prende il resto
			wts[i * 4 + most] += lost
			continue
		var near := 1
		for b in [2, 3, 4]:
			if absf(pos[i].y - rest[b].y) < absf(pos[i].y - rest[near].y):
				near = b
		bones[i * 4 + slot] = near
		wts[i * 4 + slot] = lost
	a[Mesh.ARRAY_CUSTOM0] = bones
	a[Mesh.ARRAY_CUSTOM1] = wts


# ---------- bocca ----------
## Infittisce la mesh attorno alla bocca e lega labbro inferiore e mento all'osso della mandibola.
static func mouth_mesh(a: Array, m: Vector3, head: int, jaw_b: int, fine: bool) -> void:
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var front := -INF
	for p in pos:
		if absf(p.x - m.x) < 0.02 and absf(p.y - m.y) < 0.012:
			front = maxf(front, p.z)
	if front == -INF:
		for p in pos:
			if absf(p.x - m.x) < 0.04 and absf(p.y - m.y) < 0.03:
				front = maxf(front, p.z)
	var c := Vector3(m.x, m.y, front)
	if fine:
		for n in 5:
			_split(a, c, m.z)
	pos = a[Mesh.ARRAY_VERTEX]
	var bones: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var wts: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1]
	for i in pos.size():                                 # viso e cranio sono un pezzo solo: nei modelli la metà bassa seguiva il collo e si schiacciava
		var p := pos[i]
		var fore := smoothstep(front - 0.13, front - 0.07, p.z)
		var k := smoothstep(lerpf(m.y - 0.01, m.y - 0.080, fore), lerpf(m.y + 0.04, m.y - 0.040, fore), p.y)
		if k <= 0.0:
			continue
		var own := 0.0
		var at := -1
		for j in 4:
			var b := int(bones[i * 4 + j])
			if b == head and wts[i * 4 + j] > 0.0:
				at = j
			elif (b == head - 1 or b == head - 2) and wts[i * 4 + j] > 0.0:
				own += wts[i * 4 + j] * k
				wts[i * 4 + j] *= 1.0 - k
		if own <= 0.0:
			continue
		if at < 0:                                         # prende il posto del peso più piccolo
			at = 0
			for j in 4:
				if wts[i * 4 + j] < wts[i * 4 + at]:
					at = j
			own += wts[i * 4 + at]
			wts[i * 4 + at] = 0.0
			bones[i * 4 + at] = head
		wts[i * 4 + at] += own
	for i in pos.size():
		var p := pos[i]
		if p.y > m.y + 0.03 or p.y < m.y - 0.09 or p.z < front - 0.10 or absf(p.x - m.x) > 0.09:
			continue
		var t := lerpf(LIP, 0.030, smoothstep(0.72, 1.7, absf(p.x - m.x) / m.z))
		var w := clampf((m.y + t - p.y) / (2.0 * t), 0.0, 1.0)
		w *= smoothstep(front - 0.085, front - 0.03, p.z + maxf(0.0, m.y - 0.045 - p.y) * -0.6) * (1.0 - smoothstep(0.060, 0.088, m.y - p.y))
		if w <= 0.004:
			continue
		var own := 0.0
		for k in 4:                                        # solo ciò che appartiene alla testa e al collo, non i colletti
			if int(bones[i * 4 + k]) >= head - 2 and int(bones[i * 4 + k]) <= head:
				own += wts[i * 4 + k]
		w *= own
		var least := 0
		for k in 4:
			wts[i * 4 + k] *= 1.0 - w
			if wts[i * 4 + k] < wts[i * 4 + least]:
				least = k
		bones[i * 4 + least] = jaw_b
		wts[i * 4 + least] = w
	a[Mesh.ARRAY_CUSTOM0] = bones
	a[Mesh.ARRAY_CUSTOM1] = wts


## Lato troppo lungo per quanto è vicino alla fessura? La regola guarda solo le posizioni: i bordi condivisi si dividono uguale.
static func _long(p: Vector3, q: Vector3, c: Vector3, hw: float) -> bool:
	var a := p
	var ab := q - p
	var near := INF
	for k in 5:
		var x := a + ab * (k / 4.0) - c
		if x.z < -0.06:
			continue
		near = minf(near, Vector2(maxf(0.0, absf(x.x) - hw), x.y).length())
	return ab.length() > (0.0045 if near < 0.005 else 0.010 if near < 0.018 else 0.022 if near < 0.04 else INF)


static func _split(a: Array, c: Vector3, hw: float) -> void:
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var out := PackedInt32Array()
	var made := {}
	var n := pos.size()
	var mid := func(i: int, j: int) -> int:
		var k := Vector2i(mini(i, j), maxi(i, j))
		if not made.has(k):
			made[k] = n + made.size()
		return made[k]
	for t in range(0, idx.size(), 3):
		var v := [idx[t], idx[t + 1], idx[t + 2]]
		var cut := []
		for e in 3:
			var p := pos[v[e]]
			var q := pos[v[(e + 1) % 3]]
			cut.append(p.distance_squared_to(c) < 0.02 and _long(p if p < q else q, q if p < q else p, c, hw))
		var many := cut.count(true)
		if many == 0:
			out.append_array(v)
			continue
		if many == 3:
			var m := [mid.call(v[0], v[1]), mid.call(v[1], v[2]), mid.call(v[2], v[0])]
			out.append_array([v[0], m[0], m[2], m[0], v[1], m[1], m[2], m[1], v[2], m[0], m[1], m[2]])
			continue
		var s := cut.find(true) if many == 1 else posmod(cut.find(false) + 1, 3)
		var x: int = v[s]
		var y: int = v[(s + 1) % 3]
		var z: int = v[(s + 2) % 3]
		var xy: int = mid.call(x, y)
		if many == 1:
			out.append_array([x, xy, z, xy, y, z])
		else:
			var yz: int = mid.call(y, z)
			out.append_array([xy, y, yz, x, xy, yz, x, yz, z])
	a[Mesh.ARRAY_INDEX] = out
	var pairs := made.keys()
	for ch in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1]:
		var src = a[ch]
		if src == null or src.size() == 0:
			continue
		if src is PackedVector3Array:
			for k: Vector2i in pairs:
				src.append((src[k.x] + src[k.y]) * 0.5 if ch == Mesh.ARRAY_VERTEX else (src[k.x] + src[k.y]).normalized())
		elif src is PackedVector2Array:
			for k: Vector2i in pairs:
				src.append((src[k.x] + src[k.y]) * 0.5)
		elif ch == Mesh.ARRAY_TANGENT:
			for k: Vector2i in pairs:
				for j in 4:
					src.append((src[k.x * 4 + j] + src[k.y * 4 + j]) * 0.5 if j < 3 else src[k.x * 4 + 3])
		else:                                              # ossa e pesi: si sommano e restano i quattro più forti
			continue
		a[ch] = src
	var bs: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var ws: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1]
	for k: Vector2i in pairs:
		var sum := {}
		for v in [k.x, k.y]:
			for j in 4:
				sum[bs[v * 4 + j]] = sum.get(bs[v * 4 + j], 0.0) + ws[v * 4 + j] * 0.5
		var ks := sum.keys()
		ks.sort_custom(func(x: float, y: float) -> bool: return sum[x] > sum[y])
		for j in 4:
			bs.append(ks[j] if j < ks.size() else ks[0])
			ws.append(sum[ks[j]] if j < ks.size() else 0.0)
	a[Mesh.ARRAY_CUSTOM0] = bs
	a[Mesh.ARRAY_CUSTOM1] = ws


# ---------- sagoma ----------
## Vertici radi del corpo, per misurare dove arriva davvero: [ossa, pesi, posizioni]. arms: comprese le braccia.
static func sample(m: ArrayMesh, arms: bool) -> Array:
	var a := m.surface_get_arrays(0)
	var out := []
	var bs: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var ws: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1]
	var ps: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in ps.size():
		var best := 0
		for k in 4:
			if ws[i * 4 + k] > ws[i * 4 + best]:
				best = k
		var b := int(bs[i * 4 + best])
		if arms or not (b >= 13 and b <= 39 or b >= 41 and b <= 67):
			out.append([b, ps[i]])
	return out


## Quanto sporge in avanti la sagoma. below: solo sotto questa quota.
static func front(pts: Array, mats: Array, tilt := 0.0, below := INF) -> float:
	var far := -INF
	var r := Transform3D(Basis(Vector3.RIGHT, tilt), Vector3.ZERO)
	for p: Array in pts:
		var q: Vector3 = r * (mats[p[0]] * p[1])
		if q.y < below:
			far = maxf(far, q.z)
	return far
