class_name Room
extends RefCounted
## Stanza come dati puri: griglia, mobili, ingressi e campo dei percorsi. Nessun nodo: identica su ogni peer dallo stesso seme.

const CELL := 0.5
enum { FREE, LOW, HIGH }
const DIRS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]
const UNREACHED := 1 << 29

var w := 36
var h := 26
var level := 1
var kind := PackedByteArray()
var owner_id := PackedInt32Array()
var reserved := PackedByteArray()      # celle dell'uscita: niente mobili
var furn := {}                         # id -> {id,type,c:Vector2i,rot,toppled,hp}
var entries: Array[Dictionary] = []    # {side,at:int,pos:Vector2,dir:Vector2,type,open}
var exit := {}
var dist := PackedInt32Array()
var next := PackedInt32Array()


func generate(seed_value: int, lvl: int) -> void:
	var rng := RandomNumberGenerator.new()
	level = lvl
	for attempt in 50:
		rng.seed = hash([seed_value, attempt])
		_layout(rng)
		if _playable():
			return
	push_error("stanza non valida dopo 50 tentativi, seme %d" % seed_value)


func _layout(rng: RandomNumberGenerator) -> void:
	w = rng.randi_range(30, 38)
	h = rng.randi_range(22, 28)
	var n := w * h
	for a in [kind, reserved]:
		a.resize(n)
		a.fill(0)
	owner_id.resize(n)
	owner_id.fill(-1)
	furn.clear()
	entries.clear()
	var sides := [0, 1, 2, 3]
	for i in range(3, 0, -1):          # mescola con il generatore della stanza (Array.shuffle non è deterministico)
		var j := rng.randi_range(0, i)
		var t: int = sides[i]
		sides[i] = sides[j]
		sides[j] = t
	exit = _opening(rng, sides[0], "exit", [])
	var count := mini(3 + (level - 1) / 2, 6)
	for i in count:
		var s: int = sides[1 + i % 3]
		entries.append(_opening(rng, s, "door" if rng.randf() < 0.6 else "window", entries))
	for c in _front_cells(exit, 3):
		reserved[idx(c)] = 1
	# isole di scrivanie
	var id := 1
	for gx in range(6, w - 8, 9):
		for gy in range(5, h - 7, 8):
			if rng.randf() < 0.22:
				continue
			var o := Vector2i(gx + rng.randi_range(-1, 1), gy + rng.randi_range(-1, 1))
			id = _try(id, "desk", o, 0)
			id = _try(id, "chair", o + Vector2i(1, 2), 2)
			if rng.randf() < 0.6:
				id = _try(id, "partition", o + Vector2i(0, -1), 0)
				id = _try(id, "desk", o + Vector2i(0, -3), 2)
				id = _try(id, "chair", o + Vector2i(1, -4), 0)
	# mobili alti lungo le pareti
	for i in 40:
		var t: String = ["cabinet", "bookshelf", "cabinet", "copier"][rng.randi_range(0, 3)]
		var s := rng.randi_range(0, 3)
		var rot: int = [0, 3, 2, 1][s]
		var sz := footprint(t, rot, false)
		var c := Vector2i(rng.randi_range(1, w - 5), rng.randi_range(1, h - 5))
		match s:
			0: c.y = 0
			1: c.x = w - sz.x
			2: c.y = h - sz.y
			3: c.x = 0
		if furn.size() < 26:
			id = _try(id, t, c, rot)
	for i in 14:
		var t: String = ["plant", "sofa", "chair", "copier", "plant", "partition"][rng.randi_range(0, 5)]
		if furn.size() < 34:
			id = _try(id, t, Vector2i(rng.randi_range(1, w - 5), rng.randi_range(1, h - 4)), rng.randi_range(0, 3))


func _opening(rng: RandomNumberGenerator, side: int, type: String, others: Array) -> Dictionary:
	var length := w if side % 2 == 0 else h
	var at := 0
	for k in 30:
		at = rng.randi_range(3, length - 4)
		var ok := true
		for o in others:
			if o.side == side and absi(o.at - at) < 6:
				ok = false
		if ok:
			break
	var along := (at + 0.5) * CELL
	var p: Vector2 = [Vector2(along, 0), Vector2(w * CELL, along), Vector2(along, h * CELL), Vector2(0, along)][side]
	var d: Vector2 = [Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0)][side]
	return {"side": side, "at": at, "pos": p, "dir": d, "type": type, "open": false}


func _front_cells(o: Dictionary, depth: int) -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	var lat := Vector2(-o.dir.y, o.dir.x)
	for d in depth:
		for l in [-1, 0, 1]:
			r.append(cell_of(o.pos + o.dir * (d + 0.5) * CELL + lat * l * CELL))
	return r


func _try(id: int, type: String, c: Vector2i, rot: int) -> int:
	if not can_place(-1, type, c, rot, false):
		return id
	var sz := footprint(type, rot, false)
	for o in entries + [exit]:            # la mappa iniziale non blocca gli ingressi
		for f in _front_cells(o, 3):
			if Rect2i(c, sz).has_point(f):
				return id
	add_furn({"id": id, "type": type, "c": c, "rot": rot, "toppled": false, "hp": float(DB.FURN[type].hp)})
	return id + 1


func _playable() -> bool:
	compute_flow([cell_of(exit.pos + exit.dir * 0.75)])
	for e in entries:
		if dist[idx(cell_of(e.pos + e.dir * 0.25))] > 10 * (w + h) * 2:
			return false
	return furn.size() >= 12


# ---------- griglia ----------
func idx(c: Vector2i) -> int:
	return c.y * w + c.x


func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < w and c.y < h


static func cell_of(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.y / CELL))


static func center(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * CELL


func kind_at(p: Vector2) -> int:
	var c := cell_of(p)
	return kind[c.y * w + c.x] if inside(c) else HIGH


func height_at(p: Vector2) -> float:
	var c := cell_of(p)
	if not inside(c) or kind[idx(c)] != LOW:
		return 0.0
	var f: Dictionary = furn[owner_id[idx(c)]]
	return DB.TOPPLED_HEIGHT if f.toppled else DB.FURN[f.type].tall


static func footprint(type: String, rot: int, toppled: bool) -> Vector2i:
	var s: Vector2i = DB.FURN[type].size
	if toppled:
		s.y = DB.TOPPLED_LEN
	return Vector2i(s.y, s.x) if rot % 2 == 1 else s


func rect_of(f: Dictionary) -> Rect2i:
	return Rect2i(f.c, footprint(f.type, f.rot, f.toppled))


func can_place(id: int, type: String, c: Vector2i, rot: int, toppled: bool) -> bool:
	var s := footprint(type, rot, toppled)
	if c.x < 0 or c.y < 0 or c.x + s.x > w or c.y + s.y > h:
		return false
	for y in range(c.y, c.y + s.y):
		for x in range(c.x, c.x + s.x):
			var i := y * w + x
			if reserved[i] or (kind[i] != FREE and owner_id[i] != id):
				return false
	return true


func _stamp(f: Dictionary, on: bool) -> void:
	var r := rect_of(f)
	var k := FREE
	if on:
		k = LOW if f.toppled or DB.FURN[f.type].h == DB.H.LOW else HIGH
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			kind[y * w + x] = k
			owner_id[y * w + x] = f.id if on else -1


func add_furn(f: Dictionary) -> void:
	furn[f.id] = f
	_stamp(f, true)


func set_furn(id: int, c: Vector2i, rot: int, toppled: bool) -> void:
	var f: Dictionary = furn[id]
	_stamp(f, false)
	f.c = c
	f.rot = rot
	f.toppled = toppled
	_stamp(f, true)


func remove_furn(id: int) -> void:
	if furn.has(id):
		_stamp(furn[id], false)
		furn.erase(id)


## Rotazione di 90° attorno al centro, provando piccoli spostamenti. Vector2i(-1,-1) se non c'è spazio.
func rotated_cell(id: int) -> Vector2i:
	var f: Dictionary = furn[id]
	var a := footprint(f.type, f.rot, f.toppled)
	var b := Vector2i(a.y, a.x)
	var base: Vector2i = f.c + Vector2i(floori((a.x - b.x) / 2.0), floori((a.y - b.y) / 2.0))
	for o in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1)]:
		if can_place(id, f.type, base + o, (f.rot + 1) % 4, f.toppled):
			return base + o
	return Vector2i(-1, -1)


## Ribaltamento lontano da chi spinge: restituisce {c, rot} oppure {} se non c'è spazio.
func topple_result(id: int, from: Vector2) -> Dictionary:
	var f: Dictionary = furn[id]
	if f.toppled or not DB.FURN[f.type].topple:
		return {}
	var r := rect_of(f)
	var mid := (Vector2(r.position) + Vector2(r.size) * 0.5) * CELL
	var rot: int = f.rot
	if Vector2(DIRS[rot]).dot(mid - from) < 0.0:
		rot = (rot + 2) % 4
	var c: Vector2i = f.c
	var ext := DB.TOPPLED_LEN - int(DB.FURN[f.type].size.y)
	if rot == 2: c.y -= ext
	if rot == 3: c.x -= ext
	return {"c": c, "rot": rot} if can_place(id, f.type, c, rot, true) else {}


func nearest_free(p: Vector2) -> Vector2:
	var c := cell_of(p).clamp(Vector2i.ZERO, Vector2i(w - 1, h - 1))
	if kind[idx(c)] == FREE:
		return p.clamp(Vector2(0.1, 0.1), Vector2(w, h) * CELL - Vector2(0.1, 0.1))
	for r in range(1, 12):
		var best := Vector2.INF
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var q := c + Vector2i(x, y)
				if inside(q) and kind[idx(q)] == FREE and center(q).distance_squared_to(p) < best.distance_squared_to(p):
					best = center(q)
		if best != Vector2.INF:
			return best
	return p


# ---------- percorsi ----------
## Dijkstra a secchi dai bersagli verso l'esterno. Aggirare costa meno che scavalcare, che costa meno che sfondare.
func compute_flow(targets: Array) -> void:
	var n := w * h
	dist.resize(n)
	dist.fill(UNREACHED)
	next.resize(n)
	next.fill(-1)
	var buckets: Array[PackedInt32Array] = []
	buckets.resize(64)
	for t: Vector2i in targets:
		if inside(t):
			dist[idx(t)] = 0
			buckets[0].append(idx(t))
	var d := 0
	while d < buckets.size():
		var b := buckets[d]
		var k := 0
		while k < b.size():
			var i := b[k]
			k += 1
			if dist[i] != d:
				continue
			var cx := i % w
			var cy := i / w
			var extra := _enter_cost(i)
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var x := cx + dx
					var y := cy + dy
					if (dx == 0 and dy == 0) or x < 0 or y < 0 or x >= w or y >= h:
						continue
					var j := y * w + x
					var c := 10
					if dx != 0 and dy != 0:
						if kind[i] | kind[j] | kind[cy * w + x] | kind[y * w + cx]:
							continue
						c = 14
					var nd := d + c + extra
					if nd < dist[j]:
						dist[j] = nd
						next[j] = i
						if nd >= buckets.size():
							buckets.resize(nd + 64)
						buckets[nd].append(j)
		d += 1


func _enter_cost(i: int) -> int:
	match kind[i]:
		LOW: return 45
		HIGH: return 110 + int(furn[owner_id[i]].hp * 0.4)
	return 0


## Raggio 2D: distanza percorsa prima di un muro o di un mobile alto (i mobili bassi non fermano i colpi).
func ray(o: Vector2, d: Vector2, maxd: float) -> float:
	var t := 0.0
	while t < maxd:
		var p := o + d * t
		var c := cell_of(p)
		if not inside(c):
			if not _near_open(p):
				return t
		elif kind[c.y * w + c.x] == HIGH:
			return t
		t += 0.12
	return maxd


func _near_open(p: Vector2) -> bool:
	for e in entries:
		var r: Vector2 = p - e.pos
		if e.open and absf(r.dot(Vector2(-e.dir.y, e.dir.x))) < 0.75 and r.dot(e.dir) <= 0.0 and r.dot(e.dir) > -5.0:
			return true
	return false
