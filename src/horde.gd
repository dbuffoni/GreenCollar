class_name Horde
extends RefCounted
## Simulazione dell'orda, solo sul server. Dati puri: niente nodi, niente motore fisico.

signal died(id: int, dir: Vector2)
signal dropped(pos: Vector2)
signal exploded(pos: Vector2, radius: float)
signal screamed(pos: Vector2)
signal hit_player(peer: int, dmg: float)
signal hit_furn(id: int, dmg: float)
signal kicked(id: int, dir: Vector2)          # sedia o vaso travolto

enum S { BANG, ENTER, CHASE, ATTACK, BREAK, STUN, SHOCKED, FALLEN,    # SHOCKED e FALLEN: stordito, ma si vede diverso
	BREAK_LOW, TRIP, TRIP_FALL }                                       # mobile basso; inciampa e si riprende; inciampa e cade
const RADIUS := Room.BODY
const MAX := 220

class Z:
	var id: int
	var type: int
	var pos: Vector2
	var yaw := 0.0
	var hp := 1.0
	var state := S.BANG
	var entry := -1
	var lat := 0.0
	var kb := Vector2.ZERO
	var stun := 0.0
	var timer := 0.0
	var target := 0
	var speed := 1.0
	var struck := false
	var age := 0.0                 # orologio personale: nessuno barcolla allo stesso ritmo
	var sway := 1.0                # ampiezza del barcollamento
	var freq := 1.0
	var pause := 0.0               # si ferma un attimo, poi riparte
	var next_pause := 0.0
	var burst := 0.0               # scatto improvviso
	var scream := 3.0
	var burn := 0.0
	var stun_as := S.STUN
	var slow := 0.0
	var trip := 0.0                # secondi di inciampo ancora da smaltire
	var trip_cd := 0.0
	var look := 0.0                # prossimo sguardo ai cadaveri per terra
	var go := Vector2.ZERO         # slancio mentre inciampa

var room: Room
var list: Array[Z] = []
var bodies: Array[Vector2] = []      # cadaveri recenti: ci si inciampa
var players := {}              # peer -> Vector2, solo chi è in piedi
var hp_scale := 1.0
var memo := {}                 # circolare del piano (Shift)
var _next_id := 1
var _hash := {}
var _flow_t := 0.0
var _dirty := true
var rng := RandomNumberGenerator.new()


func setup(r: Room, level: int) -> void:
	room = r
	list.clear()
	bodies.clear()
	hp_scale = 1.0 + 0.12 * (level - 1)
	_dirty = true


func mark_dirty() -> void:
	_dirty = true


func spawn(type: int, entry: int) -> Z:
	if list.size() >= MAX:
		return null
	var z := Z.new()
	z.id = _next_id
	_next_id = _next_id % 60000 + 1
	z.type = type
	z.hp = DB.ZOMBIES[type].hp * hp_scale * memo.get("hp", 1.0)
	z.speed = DB.ZOMBIES[type].speed * rng.randf_range(0.65, 1.4) * memo.get("speed", 1.0)
	z.age = rng.randf_range(0.0, 60.0)
	z.sway = rng.randf_range(0.25, 0.85)
	z.freq = rng.randf_range(0.6, 1.9)
	z.next_pause = rng.randf_range(0.5, 6.0)
	z.entry = entry
	z.lat = rng.randf_range(-0.5, 0.5)
	var e := room.entries[entry]
	z.pos = e.pos - e.dir * rng.randf_range(0.5, 6.0) + Vector2(-e.dir.y, e.dir.x) * z.lat
	z.state = S.ENTER if e.open else S.BANG
	z.yaw = atan2(e.dir.x, e.dir.y)
	list.append(z)
	return z


func tick(dt: float) -> void:
	_flow_t -= dt
	if _flow_t <= 0.0 or _dirty:
		_flow_t = 0.25
		_dirty = false
		var t := []
		for p in players.values():
			t.append(Room.cell_of(p))
		room.compute_flow(t)
	_hash.clear()
	for z in list:
		var k := Room.cell_of(z.pos)
		if _hash.has(k):
			_hash[k].append(z)
		else:
			_hash[k] = [z]
	for z in list:
		_step(z, dt)
	for z in list.filter(func(o: Z) -> bool: return o.burn > 0.0):
		z.burn -= dt
		damage(z, 22.0 * dt, Vector2.ZERO, 0.0)


func _step(z: Z, dt: float) -> void:
	var want := Vector2.ZERO
	z.timer -= dt
	z.trip_cd -= dt
	z.look -= dt
	if z.entry >= 0:
		var e := room.entries[z.entry]
		var depth: float = (z.pos - e.pos).dot(e.dir)
		if not e.open:
			z.state = S.BANG
			if depth < -0.55:
				want = e.dir * minf(z.speed, 1.5)
		elif depth > 0.2:
			z.entry = -1
			z.state = S.CHASE
		else:
			z.state = S.ENTER
			var inner: Vector2 = z.pos + e.dir * maxf(0.3, 0.25 - depth)
			if depth > -0.45 and room.kind_at(inner) != Room.FREE:
				var fid := room.owner_id[room.idx(Room.cell_of(inner))]
				if fid >= 0:
					_break(z, fid)
				else:                              # uno spigolo di muro, non un mobile: rientra verso il centro della porta
					want = (e.pos + e.dir * 0.8 - z.pos).normalized() * z.speed
			else:
				want = e.dir * z.speed
	elif z.stun > 0.0:
		z.stun -= dt
		z.state = z.stun_as
		if z.stun <= 0.0:
			z.stun_as = S.STUN
	elif z.trip > 0.0:
		z.trip -= dt
		want = z.go
		z.go = z.go.move_toward(Vector2.ZERO, dt * (3.5 if z.state == S.TRIP_FALL else 1.2))
	else:
		if DB.ZOMBIES[z.type].has("scream"):
			z.scream -= dt
			if z.scream <= 0.0:
				z.scream = DB.ZOMBIES[z.type].scream
				screamed.emit(z.pos)
				for o in in_radius(z.pos, 5.5):         # aizza chi gli sta attorno
					o.burst = 2.5
					o.pause = 0.0
		want = _stagger(z, _think(z), dt)
		if z.slow > 0.0:
			z.slow -= dt
			want *= 0.4
	if z.stun <= 0.0 and want != Vector2.ZERO:
		z.yaw = lerp_angle(z.yaw, atan2(want.x, want.y), minf(1.0, dt * 9.0))
	_move(z, want, dt)


func _think(z: Z) -> Vector2:
	var best := 0
	var bd := 1.05
	for p in players:
		var d: float = z.pos.distance_to(players[p])
		if d < bd and room.ray(z.pos, (players[p] - z.pos) / maxf(d, 0.01), d) >= d - 0.05 and not room.walled(z.pos, players[p]):      # non si morde attraverso i muri
			bd = d
			best = p
	if z.state == S.ATTACK and z.timer > 0.0:          # colpo in corso: colpisce a metà, si può schivare
		if not z.struck and z.timer < 0.55:
			z.struck = true
			if best == z.target and best != 0:
				hit_player.emit(z.target, DB.ZOMBIES[z.type].dmg)
		return Vector2.ZERO
	if best != 0:
		z.state = S.ATTACK
		z.target = best
		z.timer = 1.0
		z.struck = false
		var d: Vector2 = players[best] - z.pos
		z.yaw = atan2(d.x, d.y)
		return Vector2.ZERO
	z.state = S.CHASE
	var c := Room.cell_of(z.pos)
	if not room.inside(c):
		return Vector2.ZERO
	var i := room.idx(c)
	if room.kind[i] != Room.FREE:                      # un mobile gli è stato spinto addosso
		z.pos = room.nearest_free(z.pos)
		return Vector2.ZERO
	var j := room.next[i]
	if j < 0:                                          # stessa cella del giocatore, o nessuno in piedi
		for p in players:
			if Room.cell_of(players[p]) == c:
				return (players[p] - z.pos).limit_length(1.0) * z.speed
		return Vector2.ZERO
	_trip_on_bodies(z)
	if z.trip > 0.0:
		return z.go
	if room.kind[j] != Room.FREE:
		return _obstacle(z, j)
	var j2 := room.next[j]                             # guarda due celle avanti: curve più morbide
	var goal := j
	if j2 >= 0 and not (room.kind[i] | room.kind[j] | room.kind[j2]):
		goal = _own_way(z, c, i, j)
	var v := Room.center(Vector2i(goal % room.w, goal / room.w)) - z.pos
	return v.normalized() * z.speed


## Ognuno preferisce celle diverse a parità (quasi) di percorso: il gruppo si sparpaglia invece di marciare in fila.
func _own_way(z: Z, c: Vector2i, i: int, j: int) -> int:
	var best := j
	var bs := 1 << 30
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var q := c + Vector2i(dx, dy)
			if (dx == 0 and dy == 0) or not room.inside(q):
				continue
			var k := room.idx(q)
			if room.kind[k] | room.kind[c.y * room.w + q.x] | room.kind[q.y * room.w + c.x]:
				continue
			var s := room.dist[k] + ((z.id * 7919 + k * 104729) >> 3) % 17
			if room.dist[k] < room.dist[i] and s < bs:
				bs = s
				best = k
	return best


## Barcollamento, pause e scatti individuali.
func _stagger(z: Z, want: Vector2, dt: float) -> Vector2:
	z.age += dt
	if want == Vector2.ZERO or z.state != S.CHASE:
		return want
	z.next_pause -= dt
	if z.next_pause <= 0.0:
		z.next_pause = rng.randf_range(2.0, 8.0)
		if rng.randf() < 0.6:
			z.pause = rng.randf_range(0.2, 0.9) * (0.4 if z.type == 1 else 1.0)
		else:
			z.burst = rng.randf_range(0.4, 1.2)
	if z.pause > 0.0:
		z.pause -= dt
		return want * 0.08
	var k := 1.0
	if z.burst > 0.0:
		z.burst -= dt
		k = 1.6
	var a := sin(z.age * z.freq * 2.1) * 0.65 + sin(z.age * z.freq * 0.83 + z.id) * 0.6
	k *= 0.8 + 0.35 * sin(z.age * z.freq * 3.7 + z.id * 1.7)
	return want.rotated(a * z.sway) * k


func _break(z: Z, fid: int) -> void:
	var f: Dictionary = room.furn[fid]
	z.state = S.BREAK_LOW if f.toppled or DB.FURN[f.type].h == DB.H.LOW else S.BREAK
	if z.timer <= 0.0:
		z.timer = 0.8
		hit_furn.emit(fid, DB.ZOMBIES[z.type].dmg * DB.BREAK_DMG * DB.ZOMBIES[z.type].get("brk", 1.0))


## Davanti a un mobile che chiude la strada: prima ci arriva addosso, poi lo prende a colpi. Sedie e vasi li travolge.
func _obstacle(z: Z, j: int) -> Vector2:
	var fid := room.owner_id[j]
	var f: Dictionary = room.furn[fid]
	var area := room.area_of(f)
	var to := z.pos.clamp(area.position, area.end) - z.pos
	var d := to.length()
	if d > RADIUS + 0.1:
		return (Room.center(Vector2i(j % room.w, j / room.w)) - z.pos).normalized() * z.speed
	z.yaw = lerp_angle(z.yaw, atan2(to.x, to.y), 0.25)
	if DB.FURN[f.type].has("light"):
		if z.trip_cd <= 0.0:
			trip(z, to / maxf(d, 0.01))
			hit_furn.emit(fid, 25.0)
			kicked.emit(fid, to)
		return Vector2.ZERO
	_break(z, fid)
	return Vector2.ZERO


## Inciampa: se davanti c'è posto e andava forte può finire lungo disteso.
func trip(z: Z, dir: Vector2) -> void:
	var fall := rng.randf() < (0.6 if z.speed > 2.0 or z.burst > 0.0 else 0.3) and room.gap(z.pos, dir, 1.7) > 1.5
	z.state = S.TRIP_FALL if fall else S.TRIP
	z.trip = 2.3 if fall else 1.0
	z.trip_cd = z.trip + rng.randf_range(3.0, 9.0)
	z.go = dir * clampf(z.speed, 0.7, 1.8)
	z.yaw = atan2(dir.x, dir.y)


func _trip_on_bodies(z: Z) -> void:
	if z.trip_cd > 0.0 or z.look > 0.0 or DB.ZOMBIES[z.type].id in ["crawler", "boss"]:
		return
	z.look = 0.3
	if memo.get("id", "") == "wet" and rng.randf() < 0.05:
		trip(z, Vector2(sin(z.yaw), cos(z.yaw)))
		return
	for b in bodies:
		if b.distance_squared_to(z.pos) < 0.2:
			if rng.randf() < 0.14:
				trip(z, Vector2(sin(z.yaw), cos(z.yaw)))
			return


## Un mobile sta per occupare questo spazio: chi c'è viene spinto via. False se non c'è posto (resta tutto fermo).
func make_way(id: int, c: Vector2i, rot: int, toppled: bool, d: Vector2) -> bool:
	var f: Dictionary = room.furn[id]
	var r := Rect2i(c, Room.footprint(f.type, rot, toppled))
	var area := Rect2(Vector2(r.position) * Room.CELL, Vector2(r.size) * Room.CELL)
	var old := [f.c, f.rot, f.toppled]
	var moved := []
	for z in list:
		if z.entry < 0 and z.pos.distance_squared_to(z.pos.clamp(area.position, area.end)) < RADIUS * RADIUS:
			moved.append(z)
	if moved.is_empty():
		return true
	if moved.size() > 5:                                 # la calca regge la spinta
		return false
	room.set_furn(id, c, rot, toppled)
	var to := []
	for z: Z in moved:
		var q := room.settle(z.pos + d * 0.1, RADIUS)
		if not room.fits(q, RADIUS - 0.01) or room.walled(z.pos, q) or q.distance_to(z.pos) > 1.2:
			room.set_furn(id, old[0], old[1], old[2])
			return false
		to.append(q)
	room.set_furn(id, old[0], old[1], old[2])
	for i in moved.size():
		moved[i].pos = to[i]
		moved[i].stun = maxf(moved[i].stun, 0.3)
	return true


func _move(z: Z, want: Vector2, dt: float) -> void:
	var c := Room.cell_of(z.pos)
	var sep := Vector2.ZERO
	for y in range(c.y - 1, c.y + 2):
		for x in range(c.x - 1, c.x + 2):
			var l: Variant = _hash.get(Vector2i(x, y))
			if l == null:
				continue
			for o: Z in l:
				if o == z:
					continue
				var d := z.pos - o.pos
				var q := d.length_squared()
				var gap := 0.74 if o.state == S.BREAK or o.state == S.BREAK_LOW else 0.55      # chi mena colpi si fa largo
				if q < gap * gap:
					if q < 0.0001:
						d = Vector2(0.01 * (1 if z.id > o.id else -1), 0.005)
						q = d.length_squared()
					var m := sqrt(q)
					sep += d / m * (gap - m)
	var v := (want + sep * 7.0).limit_length(maxf(z.speed * 1.7, 2.0)) + z.kb
	for p in players:                                 # non sta dentro chi sta mordendo
		var d: Vector2 = z.pos - players[p]
		var m := d.length()
		if m < 0.62 and m > 0.001 and p > 0:
			v += d / m * (0.62 - m) * 14.0
	z.kb = z.kb.move_toward(Vector2.ZERO, dt * 16.0)
	var step := v * dt
	if z.entry >= 0:
		var e := room.entries[z.entry]
		var lat := Vector2(-e.dir.y, e.dir.x)
		var r: Vector2 = z.pos + step - e.pos
		var depth: float = r.dot(e.dir)
		if not e.open:
			depth = minf(depth, -0.5)
		elif z.state == S.BREAK or z.state == S.BREAK_LOW:
			depth = minf(depth, -0.3)
		z.pos = e.pos + e.dir * depth + lat * clampf(r.dot(lat), -0.5, 0.5)
		return
	z.pos = room.slide(z.pos, step)


func damage(z: Z, dmg: float, dir: Vector2, kb: float, stun := 0.0) -> bool:
	if z.hp <= 0.0:
		return false
	z.hp -= dmg
	var heavy: float = DB.ZOMBIES[z.type].get("kb", 1.0)
	z.kb += dir * kb * heavy
	z.stun = maxf(z.stun, stun * heavy)
	if z.hp <= 0.0:
		list.erase(z)
		bodies.append(z.pos)
		if bodies.size() > 40:
			bodies.pop_front()
		died.emit(z.id, dir)
		if z.entry < 0:
			dropped.emit(z.pos)
			if DB.ZOMBIES[z.type].has("boom"):
				exploded.emit(z.pos, DB.ZOMBIES[z.type].boom)
		return true
	return false


func effects(z: Z, src: Dictionary) -> void:
	z.slow = maxf(z.slow, src.get("slow", 0.0))
	z.burn = maxf(z.burn, src.get("burn", 0.0))
	if src.has("as"):
		z.stun_as = src.as


## Getto o fendente: tutti quelli nell'arco davanti, senza muri di mezzo.
func arc(o: Vector2, d: Vector2, wpn: Dictionary, mul: float) -> Dictionary:
	var kills := 0
	var hits := 0
	for z in in_radius(o, wpn.range):
		var r := z.pos - o
		var l := r.length()
		if l > 0.7 and absf(rad_to_deg(r.angle_to(d))) > wpn.arc:
			continue
		if l > 0.3 and room.ray(o, r / l, l) < l - 0.3:
			continue
		hits += 1
		effects(z, wpn)
		if damage(z, wpn.dmg * mul, d, wpn.kb, wpn.get("stun", 0.0)):
			kills += 1
	return {"end": minf(wpn.range, room.ray(o, d, wpn.range)), "hits": hits, "kills": kills, "pts": PackedVector2Array()}


## Fulmine: prende il primo sulla linea di tiro (tolleranza ampia) e salta ai vicini.
func chain(o: Vector2, d: Vector2, wpn: Dictionary, mul: float) -> Dictionary:
	var reach := room.ray(o, d, wpn.range)
	var cur: Z = null
	var bt := reach + 0.3
	for z in list:
		var r := z.pos - o
		if r.dot(d) > 0.0 and r.dot(d) < bt and absf(r.cross(d)) < 0.9:
			bt = r.dot(d)
			cur = z
	var pts := PackedVector2Array()
	var done := {}
	var kills := 0
	while cur and done.size() < wpn.jumps:
		done[cur.id] = true
		pts.append(cur.pos)
		effects(cur, wpn)
		if damage(cur, wpn.dmg * mul, d, 0.0, wpn.stun):
			kills += 1
		var nxt: Z = null
		var nd := 3.0
		for z in list:
			var q := z.pos.distance_to(cur.pos)
			if q < nd and not done.has(z.id):
				nd = q
				nxt = z
		cur = nxt
	return {"end": bt if pts.size() > 0 else reach, "hits": 0, "kills": kills, "pts": pts}


## Colpo istantaneo: restituisce {"end": distanza, "hits": n, "kills": n}.
func shoot(o: Vector2, d: Vector2, wpn: Dictionary, dmg_mul := 1.0) -> Dictionary:
	var reach := room.ray(o, d, wpn.range)
	var found: Array = []
	for z in list:
		var r := z.pos - o
		var t := r.dot(d)
		if t > 0.0 and t < reach + 0.3 and absf(r.cross(d)) < 0.36:
			found.append([t, z])
	found.sort_custom(func(a, b): return a[0] < b[0])
	var kills := 0
	var hits := 0
	for f in found:
		var mul := pow(0.75, hits) * dmg_mul
		effects(f[1], wpn)
		if damage(f[1], wpn.dmg * mul, d, wpn.kb, wpn.get("stun", 0.0)):
			kills += 1
		hits += 1
		if hits > wpn.pierce:
			reach = f[0]
			break
	return {"end": reach, "hits": hits, "kills": kills}


func in_radius(p: Vector2, r: float) -> Array[Z]:
	var out: Array[Z] = []
	for z in list:
		if z.pos.distance_squared_to(p) < r * r:
			out.append(z)
	return out


## Tipo da far comparire, secondo piano e minuti di assedio.
func pick_type(level: int, t: float) -> int:
	var tot := 0.0
	for d in DB.ZOMBIES:
		if level >= d.lvl:
			tot += d.w + d.ramp * t / 60.0
	var r := rng.randf() * tot
	for i in DB.ZOMBIES.size():
		if level >= DB.ZOMBIES[i].lvl:
			r -= DB.ZOMBIES[i].w + DB.ZOMBIES[i].ramp * t / 60.0
			if r <= 0.0:
				return i
	return 0


func in_rect(r: Rect2) -> Array[Z]:
	var out: Array[Z] = []
	for z in list:
		if z.entry < 0 and r.has_point(z.pos):
			out.append(z)
	return out


## Istantanee per la rete: 9 byte per zombie, in pacchetti sotto l'MTU.
func snapshots() -> Array[PackedByteArray]:
	var out: Array[PackedByteArray] = []
	var i := 0
	while i < list.size():
		var n := mini(130, list.size() - i)
		var b := PackedByteArray()
		b.resize(n * 9)
		for k in n:
			var z := list[i + k]
			b.encode_u16(k * 9, z.id)
			b.encode_u8(k * 9 + 2, z.type)
			b.encode_u8(k * 9 + 3, z.state)
			b.encode_u8(k * 9 + 4, int(fposmod(z.yaw, TAU) / TAU * 255.0))
			b.encode_s16(k * 9 + 5, int(z.pos.x * 500.0))
			b.encode_s16(k * 9 + 7, int(z.pos.y * 500.0))
		out.append(b)
		i += n
	return out
