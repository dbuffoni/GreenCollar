class_name HordeView
extends Node3D
## Draws the whole horde with one MultiMesh per body (HordeBody). Receives targets (from the local server or the network) and interpolates.

const CAP := 200              # per body
const AREA := AABB(Vector3(-10, -2, -10), Vector3(60, 8, 60))
const SHIRTS: Array[Color] = [Color(1, 1, 1), Color(0.78, 0.86, 1.1), Color(1.12, 0.86, 0.76), Color(0.82, 1.04, 0.80), Color(0.72, 0.70, 0.74), Color(1.12, 1.06, 0.88)]      # there are many clerks: different clothes
const BITES := ["attack", "attack_swipe", "attack_bite"]
const BANGS := ["bang_fists", "bang_shoulder", "slam_high", "ram"]
const SMASH := ["attack", "bang_fists", "bang_claw", "bang_shoulder", "slam_high", "ram", "shove", "slam_low", "reach_over", "kick"]
const HIGHS := ["bang_fists", "slam_high", "ram", "shove"]        # against cabinets and shelves
const LOWS := ["bang_claw", "slam_low", "reach_over", "kick"]        # against desks, sofas and toppled furniture
const FACES := ["kick", "bang_claw"]        # sofas, counters and toppled furniture: there is no top within reach of a fist
const QUEUE := 0.85        # beyond this distance from the door there is no reaching it: wait for a turn
const DOOR_HALF := 0.13     # outer face of the door leaves, from the middle of the entrance (RoomView draws them 0.1 back)
const JAMB := 0.10           # the steel frame sticks out this much further than the leaves
const HALF := {"idle": 0.46, "bang_shoulder": 0.44, "ram": 0.44}      # half width of whatever touches first; fists: 0.38
const INSET := {"desk": 0.04, "sofa": 0.05, "copier": 0.10, "rack": 0.08, "fridge": 0.09, "table": 0.03}      # how far the mesh sits inside its cells
const DEATHS := ["death", "death_back", "death_crumple", "death_spin"]

const ACT_SOUND := {"junior": "leap", "janitor": "brute", "manager": "retch", "ceo2": "boss", "developer": "sabotage", "accountant": "snarl", "cleaner": "groan", "guard2": "dry"}

class Body:
	var clips := {}
	var hand := PackedFloat32Array()
	var rest := PackedVector3Array()
	var pose: Image            # the same poses as the texture, to know where a joint is
	var view: MultiMeshInstance3D
	var shadow: MultiMeshInstance3D
	var buf := PackedFloat32Array()
	var n := 0

const OURS := 128            # bit of the state: it fights for us


class V:
	var body: Body
	var acting := 0.0        # how long it has been doing its special action
	var armed := false       # guard that still has the pistol
	var type := 0
	var pos: Vector2
	var tpos: Vector2
	var yaw := 0.0
	var tyaw := 0.0
	var state := 0
	var clip := "idle"
	var t := 0.0
	var prev := 0.0
	var blend := 0.0
	var y := 0.0
	var gap := 0.265         # real distance between the centre of the body and what it hits
	var flat := false        # there is a desk or a table ahead
	var back := 0.0          # moved back as needed for hands and head to touch the furniture without going in
	var ready := -INF             # room it is making before the next hit
	var was := "idle"        # clip it is blending away from
	var aside := 0.0         # how far from the middle of the door, sideways
	var dead := -1.0
	var seen := 0.0
	var flash := 0.0
	var vel: Vector2
	var tint := Color.WHITE
	var rate := 1.0          # personal rhythm of the animations
	var size := 1.0
	var ph := 0.0
	var move := "walk"       # its variants: at walking pace and when sprinting
	var dash := "sprint"
	var fast := false
	var turn := -1
	var usual := 1.0         # usual pace, m/s
	var real := 0.0          # real speed, smoothed
	var bite := "attack"
	var bang := "attack"
	var high := "attack"
	var low := "attack"
	var cut := 0             # lost parts (Gore)
	var hit := ""            # reaction to the hit under way, and how long is left
	var hit_t := 0.0
	var hit_rate := 1.0
	var fate := ""           # how it will die
	var push := 1.0
	var prone := false       # crawls
	var hold := 0.0          # freeze frame on the hit
	var jets: Array = []     # [bone, seconds]: spurting blood
	var trail := 0.0

## A severed piece: the same mesh as the body, with only that part visible.
class Bit:
	var body: Body
	var part := 0
	var frame := 0
	var s := 1.0
	var tint := Color.WHITE
	var c: Vector3           # centre and axis of the piece, in the model
	var axis: Vector3
	var half := 0.1
	var r := 0.05
	var p: Vector3
	var v: Vector3
	var w: Vector3
	var b := Basis.IDENTITY
	var t := 0.0
	var drip := 0.0
	var rest := false
	var gun := false         # the hand still clutches the pistol

const BITS := 40
const GONE := 1.5                # non-violent mode: seconds on the ground before going home
var bits: Array[Bit] = []
var fx: Fx                       # blood and splinters; without, no splashes
var scars := {}                  # id -> lost parts, even if the zombie has not been seen yet

var room: Room
var items := {}
var tris := []
var corpses: Array[V] = []
var bodies := {}       # body name -> Body
var lazy := false            # one body at a time, when needed: the employee directory
var level := 1
var sd := 0                      # floor seed
var now := 0.0                   # phase clock
var hurry := 1.0                 # pace multiplied by the memo
var staff: Array[int] = [0]      # types on duty: crawlers are picked among them
var _guns: MultiMeshInstance3D
var _gun_xf := Transform3D.IDENTITY
var _gbuf := PackedFloat32Array()
var time := 0.0


func _ready() -> void:
	if not lazy:
		for d in DB.ZOMBIES:
			need(d.body)
	var gun: Mesh = _gun_mesh()
	_guns = MultiMeshInstance3D.new()
	_guns.multimesh = MultiMesh.new()
	_guns.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_guns.multimesh.mesh = gun
	_guns.multimesh.instance_count = 60
	_guns.multimesh.visible_instance_count = 0
	_guns.custom_aabb = AREA
	add_child(_guns)


## Loads a body, if it is not there yet.
func need(n: String) -> void:
	if n != "" and not bodies.has(n):
		var f := "res://assets/characters/staff/" + n
		bodies[n] = _body(n, load(f + ".res"), load(f + "_albedo.png"), load(f + "_normal.png") if ResourceLoader.exists(f + "_normal.png") else null)


func _body(name_of: String, b: HordeBody, albedo: Texture2D, normal: Texture2D) -> Body:
	var o := Body.new()
	o.clips = b.clips.duplicate(true)
	o.hand = b.hand
	o.rest = b.rest
	if not b.rest.is_empty():
		o.pose = b.bones.get_image()
		_measure_idle(o, b)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/horde.gdshader")
	mat.set_shader_parameter("albedo_tex", albedo)
	if normal:
		mat.set_shader_parameter("normal_tex", normal)
	mat.set_shader_parameter("bones", b.bones)
	var mo: Vector3 = HordePose.MOUTH.get(name_of, Vector3(9, 9, 1))
	mat.set_shader_parameter("mouth", Vector4(mo.x, mo.y, mo.z, HordePose.LIP))
	if not b.rest.is_empty():
		mat.set_shader_parameter("part_bones", Gore.PARTS.values().map(func(p: Array) -> Vector2i: return Vector2i(p[0], p[1])))
		mat.set_shader_parameter("part_joint", PackedVector3Array(Gore.PARTS.values().map(func(p: Array) -> Vector3: return b.rest[p[0]] - (b.rest[p[2]] - b.rest[p[0]]).normalized() * p[4])))
	for sh in [false, true]:
		var m := MultiMeshInstance3D.new()
		m.multimesh = _multi(b.shadow if sh else b.mesh)
		m.material_override = mat
		m.custom_aabb = AREA
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		if sh:
			o.shadow = m
		else:
			o.view = m
	o.buf.resize(CAP * 20)
	tris.append(b.mesh.surface_get_array_index_len(0) / 3)
	return o


## Whoever waits holds its hands out in front: how far, so that they do not end up inside the door.
func _measure_idle(o: Body, b: HordeBody) -> void:
	var pts := HordePose.sample(b.shadow, true)
	var r: Array = o.clips.idle
	for f in range(r[0], r[0] + int(r[1] * 30.0), 4):
		var ms: Array[Transform3D] = []
		for i in b.rest.size():
			var q := [o.pose.get_pixel(i * 3, f), o.pose.get_pixel(i * 3 + 1, f), o.pose.get_pixel(i * 3 + 2, f)]
			ms.append(Transform3D(Vector3(q[0].r, q[1].r, q[2].r), Vector3(q[0].g, q[1].g, q[2].g), Vector3(q[0].b, q[1].b, q[2].b), Vector3(q[0].a, q[1].a, q[2].a)))
		r[4] = maxf(r[4], HordePose.front(pts, ms))
		r[5] = maxf(r[5], HordePose.front(pts, ms, 0.0, 0.85))


## The guards' pistol: a single mesh, drawn in each one's hand.
func _gun_mesh() -> Mesh:
	var n := RoomView.prop("pistol")
	var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	var m := mi.mesh
	var x := Transform3D.IDENTITY
	var q: Node = mi
	while q is Node3D:
		x = (q as Node3D).transform * x
		q = q.get_parent()
	_gun_xf = x
	m = HordeBaker.light(m, 1400)
	n.free()
	return m


func _multi(m: Mesh) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = m
	mm.instance_count = CAP
	mm.visible_instance_count = 0
	return mm


func clear() -> void:
	items.clear()
	corpses.clear()
	bits.clear()
	scars.clear()


func target(id: int, type: int, state: int, yaw: float, pos: Vector2) -> void:
	var ours := state & OURS
	state &= ~OURS
	var v: V = items.get(id)
	if v == null:
		v = V.new()
		v.type = type
		v.pos = pos
		v.yaw = yaw
		v.ph = fmod(id * 0.7548, 1.0) * 50.0
		v.t = v.ph
		v.rate = 0.75 + 0.55 * fmod(id * 0.5698, 1.0)
		v.size = 0.93 + 0.13 * fmod(id * 0.3247, 1.0)
		var g := 0.8 + 0.25 * fmod(id * 0.618, 1.0)
		var z: Dictionary = DB.ZOMBIES[type]
		v.body = bodies[z.body if z.body != "" else _any(id * 7 + id / 10)]
		v.tint = Color(g, g * (0.94 + 0.1 * fmod(id * 0.41, 1.0)), g)
		if type == 0:
			v.tint *= SHIRTS[(id * 5 + id / 6) % SHIRTS.size()]
			v.size = 0.90 + 0.17 * fmod(id * 0.3247, 1.0)
		if ours:
			v.tint = Color(0.35, 1.5, 0.4)
		v.armed = z.id == "guard" and not ours
		_gait(id, v)
		v.bite = _pick(BITES, id / 3)
		v.bang = _pick(BANGS, id / 5)
		v.high = _pick(HIGHS, id / 2)
		v.low = _pick(LOWS, id / 2)
		v.cut = scars.get(id, 0)
		v.prone = Gore.low(type, v.cut)
		v.armed = v.armed and not v.cut & Gore.RIGHT_ARM
		items[id] = v
	v.tpos = pos
	v.tyaw = yaw
	if state == Horde.S.ATTACK and v.state != state:
		Sfx.at2("attack", pos, 0.0, 1.0 / DB.ZOMBIES[type].scale)
	if state != v.state:
		v.acting = 0.0
		if state in [Horde.S.ACT, Horde.S.ACT2]:
			v.t = 0.0
			var snd: String = ACT_SOUND.get(DB.ZOMBIES[type].id + ("2" if state == Horde.S.ACT2 else ""), "")
			if snd != "":
				Sfx.at2(snd, pos)
	v.state = state
	v.seen = time


## How far back the body stands for this clip to touch what is in front without going in. Whoever only waits is never drawn closer.
func _lean(v: V, c: String) -> float:
	var r: Array = v.body.clips[c]
	if r.size() <= 5:
		return 0.0
	var reach: float = r[5 if v.state == Horde.S.BREAK_LOW else 4] * DB.ZOMBIES[v.type].scale * v.size
	if v.state == Horde.S.BANG:                    # too far to one side: it meets the frame before the leaves
		var edge: float = 0.75 - HALF.get(c, 0.38) * DB.ZOMBIES[v.type].scale * v.size
		reach += JAMB * smoothstep(edge - 0.06, edge + 0.02, v.aside)
	return clampf(reach - v.gap, 0.0 if c == "idle" else -0.6, 0.9)


## Starts a hit only once there is room for it: first a step back, then the blow. Otherwise hands and head go through the door.
func _strike(v: V, c: String) -> void:
	var need := _lean(v, c)
	if v.clip != c and need - v.back > 0.05:
		v.ready = need
		if v.clip not in SMASH:
			_set_clip(v, "idle")
		return
	v.ready = -INF
	_set_clip(v, c)


## Every few seconds it changes its way of hitting, each to its own schedule.
func _swap(v: V, from: Array, own: String) -> String:
	var turn := int((time + v.ph) / (2.6 + v.rate))
	return own if turn % 2 == 0 else _pick(from, turn + int(v.ph))


## What it has in front and how far: needed to stop where hands and shoulders really touch.
func _facing(v: V) -> void:
	v.gap = 0.265
	if room == null:
		return
	if v.state == Horde.S.BANG:
		var best := INF
		for e in room.entries:
			var r: Vector2 = v.pos - e.pos
			var deep: float = -r.dot(e.dir)
			if deep > -0.3 and absf(r.cross(e.dir)) < 1.6 and deep < best:
				best = deep
				v.aside = absf(r.cross(e.dir))
				v.gap = deep - DOOR_HALF
		return
	var d := Vector2(sin(v.yaw), cos(v.yaw))
	for k in 6:
		var c := Room.cell_of(v.pos + d * (0.25 + k * 0.13))
		if not room.inside(c):
			continue
		var f: Dictionary = room.furn.get(room.owner_id[room.idx(c)], {})
		if f.is_empty():
			continue
		var a := room.area_of(f)
		v.flat = not f.toppled and f.type in ["desk", "table"]
		v.gap = clampf(v.pos.distance_to(v.pos.clamp(a.position, a.end)) + INSET.get(f.type, 0.03), 0.1, 0.9)
		return


## Current pace and animations, the same ones the server uses to move it.
func _gait(id: int, v: V) -> void:
	var n := Gait.turn(id, sd, now)
	if n == v.turn:
		return
	v.turn = n
	if v.cut & Gore.LEGS:
		v.move = "crawl"
		v.dash = "crawl"
		v.usual = 0.6
		return
	var c := Gait.clips(v.type, id, level, sd, n, v.body.clips.has("walk_own"), hurry)
	v.move = c[0]
	v.dash = c[1]
	v.usual = Gait.speed(v.type, id, level, sd) * Gait.mood(v.type, id, level, sd, n) * hurry


## Anyone on duty can crawl.
func _any(k: int) -> String:
	var on := staff.map(func(t: int) -> String: return DB.ZOMBIES[t].body).filter(func(b: String) -> bool: return b != "")
	return on[k % on.size()]


## A variant, always the same for the same zombie.
func _pick(from: Array, k: int) -> String:
	return from[(k * 7 + k / 4) % from.size()]


func apply_snapshot(b: PackedByteArray) -> void:
	for k in b.size() / 9:
		target(b.decode_u16(k * 9), b.decode_u8(k * 9 + 2), b.decode_u8(k * 9 + 3), b.decode_u8(k * 9 + 4) / 255.0 * TAU,
			Vector2(b.decode_s16(k * 9 + 5), b.decode_s16(k * 9 + 7)) / 500.0)


func kill(id: int, dir: Vector2) -> Vector2:
	var v: V = items.get(id)
	if v == null:
		return Vector2.INF
	items.erase(id)
	v.dead = 0.0
	v.vel = dir * 2.2 * v.push
	scars.erase(id)
	v.hit = ""
	if v.prone:                                             # it was already on the ground: it stops there
		_set_clip(v, "crawl")
	else:
		_set_clip(v, v.fate if v.fate != "" else _pick(DEATHS, id))
		v.t = 0.25 if v.fate == "" else 0.0
	corpses.append(v)
	if corpses.size() > 60:
		corpses.pop_front()
	return v.pos


## Where a joint is right now, in the model.
func joint(v: V, bone: int) -> Vector3:
	var f := int(_frame(v))
	var p := v.body.rest[bone]
	var o := Vector3.ZERO
	for r in 3:
		var q := v.body.pose.get_pixel(bone * 3 + r, f)
		o[r] = q.r * p.x + q.g * p.y + q.b * p.z + q.a
	return o


func _world(v: V, m: Vector3) -> Vector3:
	return Vector3(v.pos.x, v.y, v.pos.y) + Basis(Vector3.UP, v.yaw) * m * (DB.ZOMBIES[v.type].scale * v.size)


## The hit landed: reaction, pieces, blood. Returns where.
func hurt(id: int, clip: String, part: int, how: String, secs: float, dir: Vector2) -> Vector2:
	if part:
		scars[id] = scars.get(id, 0) | part
	var v: V = items.get(id)
	if v == null or v.body.rest.is_empty():
		return Vector2.INF
	if how != "" and not Fx.gentle:
		for p: int in Gore.list(part):
			_sever(v, p, how, dir)
	v.cut |= part
	v.prone = v.prone or clip.begins_with("lose_leg") or how == "" and part & Gore.LEGS != 0
	if part & Gore.RIGHT_ARM:
		v.armed = false
	v.turn = -1
	_gait(id, v)
	if clip.begins_with("death"):
		v.fate = clip if not Fx.gentle else ""
		v.push = {"pellet": 1.8, "blast": 2.4, "homer": 3.4, "bat": 1.7, "heavy": 2.0}.get(how, 1.0)
		if Fx.gentle:
			v.push = 1.0
		v.push = 1.0 + (v.push - 1.0) * DB.ZOMBIES[v.type].get("kb", 1.0)      # colossi do not fly
	elif clip != "":
		v.prev = _frame(v)
		v.blend = 1.0
		v.clip = clip
		v.t = 0.0
		v.hit = clip
		v.hit_t = secs
		v.hit_rate = v.body.clips[clip][1] / secs
	if part or how in ["bat", "homer", "axe"]:
		v.hold = 0.10 if how in ["homer", "axe"] else 0.06
	return v.pos


## Severs a part: cleanly with the axe, far with the bat, to pieces up close with the shotgun.
func _sever(v: V, part: int, how: String, dir: Vector2) -> void:
	var d: Array = Gore.PARTS[part]
	var a := joint(v, d[0])
	var b := joint(v, d[2])
	var at := _world(v, a)
	var to := Vector3(dir.x, 0, dir.y)
	v.jets.append([d[0], 1.6 if part != Gore.HEAD else 2.2])
	var smash := part == Gore.HEAD and (how in ["heavy", "blast"] or how in ["pellet", "bat"] and randf() < 0.6)      # the head bursts: nothing to send flying
	if fx:
		fx.puff("drops", at, to + Vector3(0, 0.6, 0), 1.6)
		fx.puff("mist", at, to, 1.5)
		fx.stain(Vector2(at.x, at.z) + dir * randf_range(0.5, 1.6), randf_range(0.8, 1.4))
		for i in (22 if smash else 7):
			var bone := i % 4 == 0
			var piece := fx.debris.add(at + Vector3(randf_range(-0.08, 0.08), randf_range(-0.05, 0.15), randf_range(-0.08, 0.08)), to * randf_range(0.5, 4.5) + Vector3(randf_range(-1.6, 1.6), randf_range(0.8, 3.6), randf_range(-1.6, 1.6)),
				Vector3(randf_range(0.012, 0.035), randf_range(0.012, 0.03), randf_range(0.02, 0.05)), Color(0.82, 0.74, 0.60) if bone else Color(0.36, 0.015, 0.015).lerp(Color(0.20, 0.0, 0.01), randf()), 9.0)
			piece.flesh = true
	Sfx.at("melee_hit" if how in ["bat", "homer", "axe"] else "hit_flesh", at, 2.0, 0.8)
	Sfx.at("burst" if smash else "body_fall", at, -5.0 if smash else -8.0, 1.5)
	if smash:
		return
	var o := Bit.new()
	o.body = v.body
	o.part = part
	o.frame = int(_frame(v))
	o.s = DB.ZOMBIES[v.type].scale * v.size
	o.tint = v.tint
	o.c = (a + b) * 0.5
	o.axis = (b - a).normalized()
	o.half = a.distance_to(b) * 0.5 * o.s
	o.r = d[3]
	o.b = Basis(Vector3.UP, v.yaw)
	o.p = _world(v, o.c)
	o.gun = v.armed and part & Gore.RIGHT_ARM != 0
	var kick: Vector2 = {"homer": Vector2(9.0, 4.2), "bat": Vector2(5.0, 3.0), "axe": Vector2(1.6, 3.8), "blast": Vector2(5.5, 5.0), "pellet": Vector2(4.5, 2.6)}.get(how, Vector2(2.6, 2.6))
	o.v = to * kick.x * randf_range(0.8, 1.2) + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.9 + Vector3(0, kick.y * randf_range(0.8, 1.15), 0)
	o.w = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() * randf_range(6.0, 13.0)
	bits.append(o)
	if bits.size() > BITS:
		bits.pop_front()


func _fly(o: Bit, dt: float) -> void:
	o.t += dt
	var u := (o.b * o.axis).normalized()
	var low := o.r + absf(u.y) * o.half
	if not o.rest:
		o.v.y -= 9.8 * dt
		var np := o.p + o.v * dt
		if room:
			var c := Room.cell_of(Vector2(np.x, np.z))
			if not room.inside(c) or room.kind[room.idx(c)] == Room.WALL and np.y < 2.6:
				o.v = Vector3(o.v.x * -0.35, o.v.y, o.v.z * -0.35)
				np = Vector3(o.p.x, np.y, o.p.z)
		o.p = np
		if o.w.length() > 0.05:
			o.b = (Basis(o.w.normalized(), o.w.length() * dt) * o.b).orthonormalized()
		if o.p.y < low and o.v.y <= 0.0:
			o.p.y = low
			if o.v.y < -1.6 and fx:
				Sfx.at("hit_flesh", o.p, -10.0, 0.7)
				fx.stain(Vector2(o.p.x, o.p.z), randf_range(0.25, 0.5))
			o.v = Vector3(o.v.x * 0.55, -o.v.y * 0.28 if o.v.y < -1.2 else 0.0, o.v.z * 0.55)
			o.w *= 0.45
		if o.p.y < low + 0.03:                            # on the ground it lies down and stops
			var flat := u.cross(Vector3(u.x, 0, u.z).normalized())
			if flat.length() > 0.02:
				o.b = (Basis(flat.normalized(), minf(flat.length(), dt * 7.0)) * o.b).orthonormalized()
			elif Vector2(o.v.x, o.v.z).length() < 0.15:
				o.rest = true
				o.p.y = o.r
			o.v.x *= 1.0 - minf(1.0, dt * 5.0)
			o.v.z *= 1.0 - minf(1.0, dt * 5.0)
		o.drip -= dt
		if fx and o.drip <= 0.0 and o.p.y > 0.3:
			o.drip = 0.07
			fx.puff("drops", o.p - u * o.half, -o.v * 0.2, 0.4)
	if o.body.n >= CAP:
		return
	var i := o.body.n * 20
	o.body.n += 1
	var m := o.b.scaled(Vector3.ONE * o.s)
	var at := o.p - m * o.c - Vector3(0, maxf(0.0, o.t - 10.0) * 0.12, 0)
	for r in 3:
		o.body.buf[i + r * 4] = m.x[r]; o.body.buf[i + r * 4 + 1] = m.y[r]; o.body.buf[i + r * 4 + 2] = m.z[r]; o.body.buf[i + r * 4 + 3] = at[r]
	if o.gun:
		var h := o.body.hand
		var g := o.frame * 12
		var x := Transform3D(m, at) * Transform3D(Vector3(h[g], h[g + 4], h[g + 8]), Vector3(h[g + 1], h[g + 5], h[g + 9]), Vector3(h[g + 2], h[g + 6], h[g + 10]), Vector3(h[g + 3], h[g + 7], h[g + 11])) * _gun_xf
		for r in 3:
			_gbuf.append_array([x.basis.x[r], x.basis.y[r], x.basis.z[r], x.origin[r]])
	o.body.buf[i + 12] = o.tint.r; o.body.buf[i + 13] = o.tint.g; o.body.buf[i + 14] = o.tint.b; o.body.buf[i + 15] = -o.part
	o.body.buf[i + 16] = o.frame; o.body.buf[i + 17] = 0.0; o.body.buf[i + 18] = 0.0; o.body.buf[i + 19] = 0.0


## Spurts from the stumps, and the trail of crawlers.
func _bleed(v: V, dt: float) -> void:
	for j: Array in v.jets:
		var before: float = j[1]
		j[1] -= dt
		if fx and int(before * 9.0) != int(j[1] * 9.0):
			fx.puff("drops", _world(v, joint(v, j[0])), Vector3(randf_range(-0.4, 0.4), 1.0, randf_range(-0.4, 0.4)), 0.45 + 0.4 * clampf(j[1], 0.0, 1.0))
	v.jets = v.jets.filter(func(j: Array) -> bool: return j[1] > 0.0)
	if fx and v.dead < 0.0 and v.cut & Gore.LEGS:
		v.trail -= dt * (0.3 + v.real)
		if v.trail <= 0.0:
			v.trail = 0.35
			fx.stain(v.pos, randf_range(0.25, 0.45))


## Distance of the first zombie on a line of fire, INF if there is none.
func nearest_ahead(o: Vector2, d: Vector2) -> float:
	var best := INF
	for v: V in items.values():
		var t := (v.pos - o).dot(d)
		if t > 0.0 and t < best and absf((v.pos - o).cross(d)) < 0.36:
			best = t
	return best


func flash_at(p: Vector2) -> void:
	for v: V in items.values():
		if v.pos.distance_squared_to(p) < 0.16:
			v.flash = 0.16


func _frame(v: V) -> float:
	var r: Array = v.body.clips[v.clip]
	return r[0] + (fmod(v.t, r[1]) if r[2] else minf(v.t, r[1] - 0.04)) * 30.0


func _set_clip(v: V, c: String) -> void:
	if v.clip != c:
		v.prev = _frame(v)
		v.was = v.clip
		v.blend = 1.0
		v.clip = c
		if c.begins_with("trip"):
			v.t = 0.0
		elif c in ["fallen", "shocked"]:
			v.t = v.ph if c == "shocked" else fmod(v.ph, 0.35)      # never all in the same pose
		elif c == v.bite or c in SMASH:          # biters start from the beginning, door bangers from a random point
			v.t = 0.0 if v.state == Horde.S.ATTACK else v.ph


func _process(dt: float) -> void:
	time += dt
	for b: Body in bodies.values():
		b.n = 0
	_gbuf.clear()
	var k := 1.0 - exp(-dt * 14.0)
	for id in items.keys():
		var v: V = items[id]
		if time - v.seen > 1.0:
			items.erase(id)
			continue
		if v.hold > 0.0:                                    # freeze frame: the hit is felt
			v.hold -= dt
			_write(v, DB.ZOMBIES[v.type].scale * v.size)
			continue
		var old := v.pos
		v.pos = v.pos.lerp(v.tpos, k)
		v.yaw = lerp_angle(v.yaw, v.tyaw, k)
		var d: Dictionary = DB.ZOMBIES[v.type]
		var sp := 1.0
		var lift := 0.0
		if v.state in [Horde.S.BREAK, Horde.S.BREAK_LOW, Horde.S.BANG] and (v.state == Horde.S.BANG or Engine.get_process_frames() % 6 == id % 6):
			_facing(v)
		match v.state:
			Horde.S.ATTACK: _set_clip(v, v.bite); sp = 2.0
			Horde.S.BREAK: _strike(v, _swap(v, HIGHS, v.high)); sp = 1.75 * v.rate
			Horde.S.BREAK_LOW: _strike(v, _swap(v, LOWS, v.low) if v.flat else _swap(v, FACES, FACES[id % 2])); sp = 1.75 * v.rate
			Horde.S.TRIP: _set_clip(v, "trip"); sp = 2.2
			Horde.S.TRIP_FALL: _set_clip(v, "trip_fall"); sp = 1.4
			Horde.S.BANG:                          # alternates hits and waits, each to its own schedule
				var busy := v.gap < QUEUE and sin(time * (0.4 + v.rate * 0.5) + v.ph) > -0.7
				_strike(v, _swap(v, BANGS, v.bang) if busy else "idle")
				sp = 1.75 * v.rate
			Horde.S.ACT, Horde.S.ACT2:
				var own := "act" if v.state == Horde.S.ACT else "act2"
				if v.body.clips.has(own) and d.has("act"):
					_set_clip(v, own)
					sp = 1.0 if v.body.clips[own][2] else v.body.clips[own][1] / (d.act[0] if own == "act" else 1.75)
				if v.acting == 0.0:
					v.t = 0.0
				v.acting += dt
				if d.id == "junior":
					lift = sin(clampf((v.acting / d.act[0] - 0.12) / 0.76, 0.0, 1.0) * PI) * 0.25          # the rest of the take-off is already in the animation
				if d.id == "guard" and own == "act2" and v.acting > 1.3:
					v.armed = false
			Horde.S.STUN: _set_clip(v, "stun"); sp = 1.4
			Horde.S.SHOCKED: _set_clip(v, "shocked"); sp = 1.2 * v.rate
			Horde.S.FALLEN: _set_clip(v, "fallen"); sp = 1.7 + 0.5 * v.rate
			_:
				var real := (v.pos - old).length() / maxf(dt, 0.001)
				if Engine.get_process_frames() % 16 == id % 16:
					_gait(id, v)
				v.real = lerpf(v.real, real, 1.0 - exp(-dt * 6.0))
				v.fast = v.real > v.usual * (1.15 if v.fast else 1.32) and v.real > 1.6      # different thresholds: the gait does not keep changing
				if real < 0.2: _set_clip(v, "idle"); sp = v.rate
				else:
					var c := v.dash if v.fast else v.move
					_set_clip(v, c)
					var cs: float = Gait.SPEED.get(c, v.body.clips[c][3])
					sp = clampf(real / (cs * d.scale * v.size), 0.5, 2.4)
		if v.hit_t > 0.0:                                   # the reaction to the hit covers everything else
			v.hit_t -= dt
			if v.clip != v.hit:
				_set_clip(v, v.hit)
			sp = v.hit_rate
			lift = 0.0
		elif v.prone and v.state != Horde.S.CHASE:      # nobody gets up from the ground any more
			_set_clip(v, "crawl")
			sp = 0.25 if v.state in [Horde.S.STUN, Horde.S.SHOCKED, Horde.S.FALLEN] else 1.6
		elif v.cut & Gore.LEFT_ARM and v.cut & Gore.RIGHT_ARM and v.state == Horde.S.ATTACK:
			_set_clip(v, "attack_bite")
		if v.cut:
			_bleed(v, dt)
		v.t += dt * sp
		var lean := 0.0
		if v.state in [Horde.S.BREAK, Horde.S.BREAK_LOW, Horde.S.BANG]:
			lean = maxf(_lean(v, v.clip), v.ready)
			if v.blend > 0.01:                                # half way between two poses the hands are still where the old one had them
				lean = maxf(lean, _lean(v, v.was))
		v.back = lerpf(v.back, lean, 1.0 - exp(-dt * 8.0))
		if v.state == Horde.S.BANG:                           # it may still be walking up to the door
			v.back = maxf(v.back, lean - 0.01)
		v.y = lift
		_write(v, d.scale * v.size)
		v.blend = maxf(0.0, v.blend - dt * 6.0)
		v.flash = maxf(0.0, v.flash - dt * 5.0)
	for i in range(corpses.size() - 1, -1, -1):
		var v := corpses[i]
		if v.hold > 0.0:
			v.hold -= dt
			_write(v, DB.ZOMBIES[v.type].scale * v.size)
			continue
		v.dead += dt
		v.t += dt * (maxf(0.0, 1.0 - v.dead * 2.5) if v.prone else 1.9 if v.fate == "" else 1.3)
		if not v.jets.is_empty():
			_bleed(v, dt)
		v.pos = room.slide(v.pos, v.vel * dt) if room else v.pos + v.vel * dt
		v.vel = v.vel.move_toward(Vector2.ZERO, dt * 5.0)
		v.y = move_toward(v.y, -0.5 if v.dead > 9.0 else 0.0, dt * (0.25 if v.dead > 9.0 else 2.5))
		v.blend = maxf(0.0, v.blend - dt * 6.0)
		if Fx.gentle and v.dead > GONE:                      # they get up from the floor somewhere else
			if fx and v.dead < GONE + 0.5:
				var at := Vector3(v.pos.x, 0.35, v.pos.y)
				fx.puff("dust", at, Vector3.UP, 1.1)
				fx.sheets(at, 5, 1.6)
			corpses.remove_at(i)
		elif v.dead > 11.0:
			corpses.remove_at(i)
		else:
			_write(v, DB.ZOMBIES[v.type].scale * v.size)
	if Fx.gentle:
		bits.clear()
	for i in range(bits.size() - 1, -1, -1):
		_fly(bits[i], dt)
		if bits[i].t > 12.0:
			bits.remove_at(i)
	for b: Body in bodies.values():
		if b.n > 0:
			b.view.multimesh.buffer = b.buf
			b.shadow.multimesh.buffer = b.buf
		b.view.multimesh.visible_instance_count = b.n
		b.shadow.multimesh.visible_instance_count = b.n
	var g := mini(_gbuf.size() / 12, _guns.multimesh.instance_count)
	if g > 0:
		_gbuf.resize(_guns.multimesh.instance_count * 12)
		_guns.multimesh.buffer = _gbuf
	_guns.multimesh.visible_instance_count = g


## Right hand in the world, as it is at this moment.
func hand(v: V) -> Transform3D:
	var o := int(_frame(v)) * 12
	var h := v.body.hand
	var m := Transform3D(Vector3(h[o], h[o + 4], h[o + 8]), Vector3(h[o + 1], h[o + 5], h[o + 9]), Vector3(h[o + 2], h[o + 6], h[o + 10]), Vector3(h[o + 3], h[o + 7], h[o + 11]))
	var s: float = DB.ZOMBIES[v.type].scale * v.size
	return Transform3D(Basis(Vector3.UP, v.yaw).scaled(Vector3.ONE * s), Vector3(v.pos.x, v.y, v.pos.y)) * m


## Where the pistol points relative to the body (radians), and the muzzle.
func arm_yaw(id: int) -> float:
	var v: V = items.get(id)
	if v == null:
		return 0.0
	var d := -hand(v).basis.z.normalized()           # -Z of the socket: the barrel
	return angle_difference(v.yaw, atan2(d.x, d.z)) if Vector2(d.x, d.z).length() > 0.25 else 0.0


func muzzle(id: int) -> Vector3:
	var v: V = items.get(id)
	if v == null:
		return Vector3.INF
	var h := hand(v)
	return h.origin - h.basis.z.normalized() * 0.2 + h.basis.y.normalized() * 0.07


func _write(v: V, s: float) -> void:
	if v.body.n >= CAP:
		return
	var o := v.body.n * 20
	v.body.n += 1
	if v.armed:
		var x := hand(v) * _gun_xf
		for r in 3:
			_gbuf.append_array([x.basis.x[r], x.basis.y[r], x.basis.z[r], x.origin[r]])
	var _buf := v.body.buf
	var c := cos(v.yaw) * s
	var z := sin(v.yaw) * s
	_buf[o] = c; _buf[o + 1] = 0.0; _buf[o + 2] = z; _buf[o + 3] = v.pos.x - sin(v.yaw) * v.back
	_buf[o + 4] = 0.0; _buf[o + 5] = s; _buf[o + 6] = 0.0; _buf[o + 7] = v.y
	_buf[o + 8] = -z; _buf[o + 9] = 0.0; _buf[o + 10] = c; _buf[o + 11] = v.pos.y - cos(v.yaw) * v.back
	_buf[o + 12] = v.tint.r; _buf[o + 13] = v.tint.g; _buf[o + 14] = v.tint.b; _buf[o + 15] = v.cut
	_buf[o + 16] = _frame(v); _buf[o + 17] = v.prev; _buf[o + 18] = v.blend; _buf[o + 19] = v.flash
