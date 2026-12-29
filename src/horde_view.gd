class_name HordeView
extends Node3D
## Disegna tutta l'orda con un MultiMesh per corpo (HordeBody). Riceve bersagli (dal server locale o dalla rete) e interpola.

const CAP := 200              # per corpo
const AREA := AABB(Vector3(-10, -2, -10), Vector3(60, 8, 60))
const SHIRTS: Array[Color] = [Color(1, 1, 1), Color(0.78, 0.86, 1.1), Color(1.12, 0.86, 0.76), Color(0.82, 1.04, 0.80), Color(0.72, 0.70, 0.74), Color(1.12, 1.06, 0.88)]      # gli impiegati sono tanti: abiti diversi
const BITES := ["attack", "attack_swipe", "attack_bite"]
const BANGS := ["attack", "bang_fists", "bang_claw", "bang_shoulder"]
const SMASH := ["attack", "bang_fists", "bang_claw", "bang_shoulder", "slam_high", "ram", "shove", "slam_low", "reach_over", "kick"]
const HIGHS := ["bang_fists", "slam_high", "ram", "shove"]        # contro armadi e scaffali
const LOWS := ["bang_claw", "slam_low", "reach_over", "kick"]        # contro scrivanie, divani e mobili ribaltati
const FURY := ["bang_fists", "bang_claw", "slam_high", "shove", "slam_low", "reach_over"]      # ci si butta anche con la testa
const DEATHS := ["death", "death_back", "death_crumple", "death_spin"]

const ACT_SOUND := {"junior": "leap", "janitor": "brute", "manager": "retch", "ceo2": "boss", "developer": "sabotage", "accountant": "snarl", "cleaner": "groan", "guard2": "dry"}

class Body:
	var clips := {}
	var hand := PackedFloat32Array()
	var view: MultiMeshInstance3D
	var shadow: MultiMeshInstance3D
	var buf := PackedFloat32Array()
	var n := 0

class V:
	var body: Body
	var acting := 0.0        # da quanto fa la sua azione speciale
	var armed := false       # guardia che ha ancora la pistola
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
	var back := 0.0          # arretrato quanto serve perché mani e testa tocchino il mobile senza entrarci
	var dead := -1.0
	var seen := 0.0
	var flash := 0.0
	var vel: Vector2
	var tint := Color.WHITE
	var rate := 1.0          # ritmo personale delle animazioni
	var size := 1.0
	var ph := 0.0
	var move := "walk"       # le sue varianti: al passo e quando scatta
	var dash := "sprint"
	var fast := false
	var turn := -1
	var usual := 1.0         # passo abituale, m/s
	var real := 0.0          # velocità vera, smussata
	var bite := "attack"
	var bang := "attack"
	var high := "attack"
	var low := "attack"

var room: Room
var items := {}
var tris := []
var corpses: Array[V] = []
var bodies := {}       # nome del corpo -> Body
var level := 1
var sd := 0                      # seme del piano
var now := 0.0                   # orologio della fase
var hurry := 1.0                 # passo moltiplicato dalla circolare
var staff: Array[int] = [0]      # tipi in servizio: gli striscianti sono scelti fra loro
var _guns: MultiMeshInstance3D
var _gun_xf := Transform3D.IDENTITY
var _gbuf := PackedFloat32Array()
var time := 0.0


func _ready() -> void:
	for t in DB.ZOMBIES.size():
		var n: String = DB.ZOMBIES[t].body
		if n != "" and not bodies.has(n):
			var f := "res://assets/characters/staff/" + n
			bodies[n] = _body(load(f + ".res"), load(f + "_albedo.png"), load(f + "_normal.png") if ResourceLoader.exists(f + "_normal.png") else null)
	var gun: Mesh = _gun_mesh()
	_guns = MultiMeshInstance3D.new()
	_guns.multimesh = MultiMesh.new()
	_guns.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_guns.multimesh.mesh = gun
	_guns.multimesh.instance_count = 60
	_guns.multimesh.visible_instance_count = 0
	_guns.custom_aabb = AREA
	add_child(_guns)


func _body(b: HordeBody, albedo: Texture2D, normal: Texture2D) -> Body:
	var o := Body.new()
	o.clips = b.clips
	o.hand = b.hand
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/horde.gdshader")
	mat.set_shader_parameter("albedo_tex", albedo)
	if normal:
		mat.set_shader_parameter("normal_tex", normal)
	mat.set_shader_parameter("bones", b.bones)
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


## La pistola delle guardie: una mesh sola, disegnata nella mano di ognuna.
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


func target(id: int, type: int, state: int, yaw: float, pos: Vector2) -> void:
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
		v.armed = z.id == "guard"
		_gait(id, v)
		v.bite = _pick(BITES, id / 3)
		v.bang = _pick(BANGS, id / 5)
		v.high = _pick(HIGHS, id / 2)
		v.low = _pick(LOWS, id / 2)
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


## Ogni pochi secondi cambia modo di colpire, ognuno coi suoi tempi.
func _swap(v: V, from: Array, own: String) -> String:
	var turn := int((time + v.ph) / (2.6 + v.rate))
	return own if turn % 2 == 0 else _pick(from, turn + int(v.ph))


## Passo e animazioni del momento, gli stessi che il server usa per muoverlo.
func _gait(id: int, v: V) -> void:
	var n := Gait.turn(id, sd, now)
	if n == v.turn:
		return
	v.turn = n
	var c := Gait.clips(v.type, id, level, sd, n, v.body.clips.has("walk_own"), hurry)
	v.move = c[0]
	v.dash = c[1]
	v.usual = Gait.speed(v.type, id, level, sd) * Gait.mood(v.type, id, level, sd, n) * hurry


## Striscia chiunque sia in servizio.
func _any(k: int) -> String:
	var on := staff.map(func(t: int) -> String: return DB.ZOMBIES[t].body).filter(func(b: String) -> bool: return b != "")
	return on[k % on.size()]


## Una variante, sempre la stessa per lo stesso zombie.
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
	v.vel = dir * 2.2
	_set_clip(v, _pick(DEATHS, id))
	v.t = 0.25
	corpses.append(v)
	if corpses.size() > 60:
		corpses.pop_front()
	return v.pos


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
		v.blend = 1.0
		v.clip = c
		if c.begins_with("trip"):
			v.t = 0.0
		elif c in ["fallen", "shocked"]:
			v.t = v.ph if c == "shocked" else fmod(v.ph, 0.35)      # mai tutti nella stessa posa
		elif c == v.bite or c in SMASH:          # chi morde parte dall'inizio, chi batte sulle porte da un punto a caso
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
		var old := v.pos
		v.pos = v.pos.lerp(v.tpos, k)
		v.yaw = lerp_angle(v.yaw, v.tyaw, k)
		var d: Dictionary = DB.ZOMBIES[v.type]
		var sp := 1.0
		var lift := 0.0
		match v.state:
			Horde.S.ATTACK: _set_clip(v, v.bite); sp = 2.0
			Horde.S.BREAK: _set_clip(v, _swap(v, HIGHS, v.high)); sp = 1.75 * v.rate
			Horde.S.BREAK_LOW: _set_clip(v, _swap(v, LOWS, v.low)); sp = 1.75 * v.rate
			Horde.S.TRIP: _set_clip(v, "trip"); sp = 2.2
			Horde.S.TRIP_FALL: _set_clip(v, "trip_fall"); sp = 1.4
			Horde.S.BANG:                          # alterna colpi e attese, ognuno coi suoi tempi
				var busy := sin(time * (0.4 + v.rate * 0.5) + v.ph) > -0.7
				_set_clip(v, _swap(v, HIGHS, v.bang) if busy else "idle")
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
					lift = sin(clampf((v.acting / d.act[0] - 0.12) / 0.76, 0.0, 1.0) * PI) * 0.25          # il resto dello stacco è già nell'animazione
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
				v.fast = v.real > v.usual * (1.15 if v.fast else 1.32) and v.real > 1.6      # soglie diverse: non cambia passo di continuo
				if real < 0.2: _set_clip(v, "idle"); sp = v.rate
				else:
					var c := v.dash if v.fast else v.move
					_set_clip(v, c)
					var cs: float = Gait.SPEED.get(c, v.body.clips[c][3])
					sp = clampf(real / (cs * d.scale * v.size), 0.5, 2.4)
		v.t += dt * sp
		var lean := 0.0
		if v.state in [Horde.S.BREAK, Horde.S.BREAK_LOW, Horde.S.BANG] and v.body.clips[v.clip].size() > 5:
			lean = clampf(v.body.clips[v.clip][5 if v.state == Horde.S.BREAK_LOW else 4] * d.scale * v.size - Horde.RADIUS - 0.03, 0.0, 0.65)
		v.back = lerpf(v.back, lean, 1.0 - exp(-dt * 8.0))
		v.y = lift
		_write(v, d.scale * v.size)
		v.blend = maxf(0.0, v.blend - dt * 6.0)
		v.flash = maxf(0.0, v.flash - dt * 5.0)
	for i in range(corpses.size() - 1, -1, -1):
		var v := corpses[i]
		v.dead += dt
		v.t += dt * 1.9
		v.pos = room.slide(v.pos, v.vel * dt) if room else v.pos + v.vel * dt
		v.vel = v.vel.move_toward(Vector2.ZERO, dt * 5.0)
		v.y = move_toward(v.y, -0.5 if v.dead > 9.0 else 0.0, dt * (0.25 if v.dead > 9.0 else 2.5))
		v.blend = maxf(0.0, v.blend - dt * 6.0)
		if v.dead > 11.0:
			corpses.remove_at(i)
		else:
			_write(v, DB.ZOMBIES[v.type].scale * v.size)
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


## Mano destra nel mondo, com'è in questo momento.
func hand(v: V) -> Transform3D:
	var o := int(_frame(v)) * 12
	var h := v.body.hand
	var m := Transform3D(Vector3(h[o], h[o + 4], h[o + 8]), Vector3(h[o + 1], h[o + 5], h[o + 9]), Vector3(h[o + 2], h[o + 6], h[o + 10]), Vector3(h[o + 3], h[o + 7], h[o + 11]))
	var s: float = DB.ZOMBIES[v.type].scale * v.size
	return Transform3D(Basis(Vector3.UP, v.yaw).scaled(Vector3.ONE * s), Vector3(v.pos.x, v.y, v.pos.y)) * m


## Dove punta la pistola rispetto al corpo (radianti), e la volata.
func arm_yaw(id: int) -> float:
	var v: V = items.get(id)
	if v == null:
		return 0.0
	var d := -hand(v).basis.z.normalized()           # -Z del socket: la canna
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
	_buf[o + 12] = v.tint.r; _buf[o + 13] = v.tint.g; _buf[o + 14] = v.tint.b; _buf[o + 15] = 1.0
	_buf[o + 16] = _frame(v); _buf[o + 17] = v.prev; _buf[o + 18] = v.blend; _buf[o + 19] = v.flash
