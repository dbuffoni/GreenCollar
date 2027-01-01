class_name Room
extends RefCounted
## A floor of the building as pure data: rooms, grid, furniture, entrances, items and path field. No nodes: identical on every peer from the same seed.

const CELL := 0.5
const TURNS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]
enum { FREE, LOW, HIGH, WALL }          # WALL: inner wall, cannot be broken
const MIN_ROOM := 13
const DIRS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]
const UNREACHED := 1 << 29
const BODY := 0.235                    # radius of the bodies: they just fit through a one-cell gap

var w := 36
var h := 26
var level := 1
var kind := PackedByteArray()
var owner_id := PackedInt32Array()
var reserved := PackedByteArray()      # exit cells: no furniture
var furn := {}                         # id -> {id,type,c:Vector2i,rot,toppled,hp}
var entries: Array[Dictionary] = []    # {side,at:int,pos:Vector2,dir:Vector2,type,open}
var exit := {}
var rooms: Array[Rect2i] = []
var themes := PackedInt32Array()       # theme of every room
var walls: Array[Dictionary] = []      # inner walls {vert, at, a, b, doors:[first cell of the gap]}
var items: Array[Dictionary] = []      # starting items {kind, type, pos}
var start := Vector2.ZERO
var depot := {}                        # the ammunition cabinet: {c, size, pos, dir, out (where the box lands)}
var _clear: Array[Rect2i] = []         # areas without furniture at the start (gaps)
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
	push_error("no valid room after 50 attempts, seed %d" % seed_value)


func _layout(rng: RandomNumberGenerator) -> void:
	w = rng.randi_range(50, 58)
	h = rng.randi_range(36, 42)
	var n := w * h
	for a in [kind, reserved]:
		a.resize(n)
		a.fill(0)
	owner_id.resize(n)
	owner_id.fill(-1)
	furn.clear()
	entries.clear()
	items.clear()
	_split(rng, rng.randi_range(4, 5))
	# exit in one room, zombie entrances spread over the others
	var order := _shuffled(rng, rooms.size())
	exit = {}
	exit = _opening(rng, order[0], "exit")
	if exit.is_empty():
		return
	for i in mini(4 + (level - 1) / 2, 7):
		var e := _opening(rng, order[(i + 1) % rooms.size()], "door")
		if not e.is_empty():
			entries.append(e)
	for c in _front_cells(exit, 3):
		reserved[idx(c)] = 1
	_depot()
	if depot.is_empty():
		return
	var id := 1
	themes.clear()
	var th := _shuffled(rng, DB.THEMES.size())
	for i in rooms.size():
		themes.append(th[i % th.size()])
		id = _furnish(rng, id, rooms[i], DB.THEMES[themes[i]])
	start = nearest_free(Vector2(rooms[order[1]].get_center()) * CELL)
	# items: something secondary in every room but the first
	var away := order.filter(func(i: int) -> bool: return i != order[1])
	for i: int in away:
		var s := DB.secondary(rng, level)
		_item(rng, rooms[i], s[0], s[1])


## The ammunition cabinet: against a wall as near as possible to the middle of the floor, away from doors and gaps, with room in front.
## It is part of the building: its cells count as wall, so nobody moves it and nobody breaks it.
func _depot() -> void:
	depot = {}
	var mid := Vector2(w, h) * 0.5
	var best := INF
	for r in rooms:
		for s in 4:
			var d := DIRS[s]
			var along := absi(d.y) == 1
			for t in range(2, (r.size.x if along else r.size.y) - 4):
				var c := r.position + (Vector2i(t, 0 if s == 0 else r.size.y - 1) if along else Vector2i(0 if s == 1 else r.size.x - 1, t))
				var size := Vector2i(2, 1) if along else Vector2i(1, 2)
				var far := (Vector2(c) + Vector2(size) * 0.5).distance_to(mid)
				var free := Rect2i(c, size).merge(Rect2i(c + d * 3, size)).grow_individual(int(along), int(not along), int(along), int(not along))
				if far < best and _solid(c - d) and _solid(c - d + size - Vector2i.ONE) and not _busy(free):
					best = far
					var at := (Vector2(c) + Vector2(size) * 0.5) * CELL
					depot = {"c": c, "size": size, "pos": at, "dir": Vector2(d), "out": at + Vector2(d) * 0.75, "free": free}
	if depot.is_empty():
		return
	for y in depot.size.y:
		for x in depot.size.x:
			kind[idx(depot.c + Vector2i(x, y))] = WALL
			owner_id[idx(depot.c + Vector2i(x, y))] = -2
	_clear.append(depot.free)


func _solid(c: Vector2i) -> bool:
	return not inside(c) or kind[idx(c)] == WALL


## Is this part of a gap, or in front of an entrance?
func _busy(r: Rect2i) -> bool:
	return _clear.any(func(z: Rect2i) -> bool: return z.intersects(r)) or (entries + [exit]).any(func(o: Dictionary) -> bool:
		return _front_cells(o, 4).any(func(c: Vector2i) -> bool: return r.grow(1).has_point(c)))


func _shuffled(rng: RandomNumberGenerator, n: int) -> Array:      # Array.shuffle would not use the floor seed
	var a := range(n)
	for i in range(n - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: int = a[i]
		a[i] = a[j]
		a[j] = t
	return a


## Splits the floor into rooms with one-cell walls and 1.5 m gaps, which can be barricaded.
func _split(rng: RandomNumberGenerator, count: int) -> void:
	rooms.assign([Rect2i(0, 0, w, h)])
	walls.clear()
	_clear.clear()
	while rooms.size() < count:
		var best := -1
		for i in rooms.size():
			if maxi(rooms[i].size.x, rooms[i].size.y) >= MIN_ROOM * 2 + 1 and (best < 0 or rooms[i].get_area() > rooms[best].get_area()):
				best = i
		if best < 0:
			break
		var r := rooms[best]
		var vert := r.size.x >= r.size.y
		var length := r.size.x if vert else r.size.y
		var cut := clampi(roundi(length * rng.randf_range(0.4, 0.6)), MIN_ROOM, length - MIN_ROOM - 1)
		if vert:
			rooms[best] = Rect2i(r.position, Vector2i(cut, r.size.y))
			rooms.append(Rect2i(r.position + Vector2i(cut + 1, 0), Vector2i(r.size.x - cut - 1, r.size.y)))
			walls.append({"vert": true, "at": r.position.x + cut, "a": r.position.y, "b": r.end.y, "doors": []})
		else:
			rooms[best] = Rect2i(r.position, Vector2i(r.size.x, cut))
			rooms.append(Rect2i(r.position + Vector2i(0, cut + 1), Vector2i(r.size.x, r.size.y - cut - 1)))
			walls.append({"vert": false, "at": r.position.y + cut, "a": r.position.x, "b": r.end.x, "doors": []})
	for m in walls:
		for t in range(m.a, m.b):
			var i := idx(_wc(m, 0, t))
			kind[i] = WALL
			owner_id[i] = -2
	for m in walls:                         # long walls: two gaps, so there are loops and escape routes
		for k in (2 if m.b - m.a >= 24 else 1):
			for attempt in 40:
				var t := rng.randi_range(m.a + 2, m.b - 5)
				var good := true
				for d in m.doors:
					if absi(d - t) < 8:
						good = false
				for u in range(t - 1, t + 4):          # not where another wall joins
					if kind[idx(_wc(m, -1, u))] == WALL or kind[idx(_wc(m, 1, u))] == WALL:
						good = false
				if good:
					m.doors.append(t)
					break
		for d in m.doors:
			for u in range(d, d + 3):
				var i := idx(_wc(m, 0, u))
				kind[i] = FREE
				owner_id[i] = -1
			var c := _wc(m, -2, d)
			_clear.append(Rect2i(c, Vector2i(5, 3) if m.vert else Vector2i(3, 5)))


func _wc(m: Dictionary, off: int, t: int) -> Vector2i:
	return Vector2i(m.at + off, t) if m.vert else Vector2i(t, m.at + off)


func _furnish(rng: RandomNumberGenerator, id: int, r: Rect2i, th: Dictionary) -> int:
	if th.desks:
		for gx in range(r.position.x + 3, r.end.x - 6, 8):
			for gy in range(r.position.y + 5, r.end.y - 4, 8):
				var o := Vector2i(gx + rng.randi_range(-1, 1), gy)
				id = _try(id, "desk", o, 0)
				id = _try(id, "chair", o + Vector2i(1, 2), 2)
				if rng.randf() < 0.7:
					id = _try(id, "partition", o + Vector2i(0, -1), 0)
					id = _try(id, "desk", o + Vector2i(0, -3), 2)
					id = _try(id, "chair", o + Vector2i(1, -4), 0)
	for it in th.items:
		for k in it[1]:
			for attempt in 12:
				var tall: bool = DB.FURN[it[0]].h == DB.H.HIGH and it[0] != "partition"
				var s := rng.randi_range(0, 3)
				var rot: int = [0, 3, 2, 1][s]
				var sz := footprint(it[0], rot, false)
				var c := Vector2i(rng.randi_range(r.position.x + 1, r.end.x - sz.x - 1), rng.randi_range(r.position.y + 1, r.end.y - sz.y - 1))
				if tall:                              # tall furniture stands against the walls
					match s:
						0: c.y = r.position.y
						1: c.x = r.end.x - sz.x
						2: c.y = r.end.y - sz.y
						3: c.x = r.position.x
				var before := id
				id = _try(id, it[0], c, rot)
				if id != before:
					break
	for k in rng.randi_range(1, 2):                    # extinguishers: can be pushed and piled up
		for attempt in 12:
			var before := id
			id = _try(id, "canister", Vector2i(rng.randi_range(r.position.x + 1, r.end.x - 2), rng.randi_range(r.position.y + 1, r.end.y - 2)), rng.randi_range(0, 3))
			if id != before:
				break
	return id


func _item(rng: RandomNumberGenerator, r: Rect2i, k: String, type: int) -> void:
	for attempt in 30:
		var c := Vector2i(rng.randi_range(r.position.x + 1, r.end.x - 2), rng.randi_range(r.position.y + 1, r.end.y - 2))
		if kind[idx(c)] == FREE and not reserved[idx(c)]:
			items.append({"kind": k, "type": type, "pos": center(c)})
			return


## Opening on the outer perimeter, matching the given room. {} if there is no space.
func _opening(rng: RandomNumberGenerator, ri: int, type: String) -> Dictionary:
	var r := rooms[ri]
	var sides := []
	if r.position.y == 0: sides.append(0)
	if r.end.x == w: sides.append(1)
	if r.end.y == h: sides.append(2)
	if r.position.x == 0: sides.append(3)
	if sides.is_empty():
		return {}
	for k in 40:
		var side: int = sides[rng.randi_range(0, sides.size() - 1)]
		var at := rng.randi_range(r.position.x + 2, r.end.x - 3) if side % 2 == 0 else rng.randi_range(r.position.y + 2, r.end.y - 3)
		var good := true
		for o in entries + ([exit] if not exit.is_empty() and type != "exit" else []):
			if o.side == side and absi(o.at - at) < 6:
				good = false
		if not good:
			continue
		var along := (at + 0.5) * CELL
		var p: Vector2 = [Vector2(along, 0), Vector2(w * CELL, along), Vector2(along, h * CELL), Vector2(0, along)][side]
		var d: Vector2 = [Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0)][side]
		return {"side": side, "at": at, "pos": p, "dir": d, "type": type, "open": false}
	return {}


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
	for z in _clear:
		if z.intersects(Rect2i(c, sz)):
			return id
	for o in entries + [exit]:            # the starting layout does not block the entrances
		for f in _front_cells(o, 3):
			if Rect2i(c, sz).has_point(f):
				return id
	add_furn({"id": id, "type": type, "c": c, "rot": rot, "toppled": false, "hp": float(DB.FURN[type].hp)})
	return id + 1


## From the exit every entrance, room and item can be reached without moving or breaking anything.
func _playable() -> bool:
	if exit.is_empty() or depot.is_empty() or entries.size() < 3 or rooms.size() < 4 or furn.size() < 14:
		return false
	compute_flow([cell_of(exit.pos + exit.dir * 0.75)], true)
	var pts: Array = [start]
	for e in entries: pts.append(e.pos + e.dir * 0.25)
	for r in rooms: pts.append(nearest_free(Vector2(r.get_center()) * CELL))
	for i in items: pts.append(i.pos)
	pts.append(depot.out)
	for p: Vector2 in pts:
		var c := idx(cell_of(p))
		if dist[c] >= UNREACHED:
			return false
		while next[c] >= 0:
			c = next[c]
			if kind[c] != FREE:
				return false
	return true


func room_at(p: Vector2) -> int:
	for i in rooms.size():
		if rooms[i].has_point(cell_of(p)):
			return i
	return -1


# ---------- grid ----------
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


## Everything that moves if this furniture takes one step: itself and, one after the other, whatever is in the way. Empty if a wall stops it.
func train(id: int, d: Vector2i) -> Array[int]:
	var all: Array[int] = [id]
	var k := 0
	while k < all.size():
		var r := rect_of(furn[all[k]])
		k += 1
		for y in range(r.position.y + d.y, r.end.y + d.y):
			for x in range(r.position.x + d.x, r.end.x + d.x):
				var c := Vector2i(x, y)
				if not inside(c) or reserved[idx(c)]:
					return []
				var i := idx(c)
				if kind[i] != FREE and owner_id[i] < 0:
					return []
				if owner_id[i] >= 0 and not all.has(owner_id[i]):
					all.append(owner_id[i])
	if d.x and d.y:                                       # diagonally it must not cut through a corner
		for e: Vector2i in [Vector2i(d.x, 0), Vector2i(0, d.y)]:
			var part := train(id, e)
			if not part.is_empty() and part.all(func(o: int) -> bool: return all.has(o)):
				return all
		return []
	return all


## Moves several pieces together: first they all leave their cells, then they all take the new ones.
func shift(ids: Array[int], d: Vector2i) -> void:
	for id in ids:
		_stamp(furn[id], false)
	for id in ids:
		furn[id].c += d
		_stamp(furn[id], true)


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


## Rotation by 90° around the centre, trying small shifts. Vector2i(-1,-1) if there is no space.
func rotated_cell(id: int) -> Vector2i:
	var f: Dictionary = furn[id]
	var a := footprint(f.type, f.rot, f.toppled)
	var b := Vector2i(a.y, a.x)
	var base: Vector2i = f.c + Vector2i(floori((a.x - b.x) / 2.0), floori((a.y - b.y) / 2.0))
	var mid := area_of(f).get_center()
	for o: Vector2i in TURNS:                             # next to a wall or to other furniture it shifts as much as it needs
		if can_place(id, f.type, base + o, (f.rot + 1) % 4, f.toppled) and not walled(mid, (Vector2(base + o) + Vector2(b) * 0.5) * CELL):
			return base + o
	return Vector2i(-1, -1)


## Toppling away from the pusher: returns {c, rot} or {} if there is no space.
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


## Nearest free point, always on the same side of the walls.
func nearest_free(p: Vector2) -> Vector2:
	var lo := Vector2.ONE * (BODY + 0.01)
	p = p.clamp(lo, Vector2(w, h) * CELL - lo)
	var c := cell_of(p)
	if kind[idx(c)] == FREE:
		return settle(p, BODY)
	for same_side in [true, false]:
		for r in range(1, 12):
			var best := Vector2.INF
			for y in range(-r, r + 1):
				for x in range(-r, r + 1):
					var q := c + Vector2i(x, y)
					if inside(q) and kind[idx(q)] == FREE and center(q).distance_squared_to(p) < best.distance_squared_to(p):
						if not same_side or not walled(p, center(q)):
							best = center(q)
			if best != Vector2.INF:
				return best
	return p


## Is there a wall between two points?
func walled(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 0.05)
	for i in range(1, n):
		var c := cell_of(a.lerp(b, float(i) / n))
		if inside(c) and kind[c.y * w + c.x] == WALL:
			return true
	return false


## Pushes a circle out of the occupied cells it touches. skip: furniture to ignore.
func settle(p: Vector2, r: float, skip := -9) -> Vector2:
	for pass_n in 3:
		var moved := false
		for y in range(floori((p.y - r) / CELL), floori((p.y + r) / CELL) + 1):
			for x in range(floori((p.x - r) / CELL), floori((p.x + r) / CELL) + 1):
				if x >= 0 and y >= 0 and x < w and y < h:
					var i := y * w + x
					if kind[i] == FREE or owner_id[i] == skip:
						continue
				var lo := Vector2(x, y) * CELL
				var near := p.clamp(lo, lo + Vector2(CELL, CELL))
				var d := p - near
				var q := d.length_squared()
				if q >= r * r - 0.000001:
					continue
				moved = true
				if q > 0.000001:
					p = near + d / sqrt(q) * r
				else:                                      # centre inside the cell: leaves by the nearest free side
					var best := INF
					var to := p
					for k in 4:
						var dir := DIRS[k]
						var n := Vector2i(x, y) + dir
						if not inside(n) or (kind[idx(n)] != FREE and owner_id[idx(n)] != skip):
							continue
						var edge := lo + Vector2(CELL, CELL) * 0.5 + Vector2(dir) * (CELL * 0.5 + r)
						var dd := absf((edge - p).dot(Vector2(dir)))
						if dd < best:
							best = dd
							to = p + Vector2(dir) * dd
					p = to
		if not moved:
			break
	return p


## Moves a body by "step", sliding along obstacles. Short steps: no passing through at any speed.
func slide(p: Vector2, step: Vector2, r := BODY, skip := -9) -> Vector2:
	var n := maxi(1, ceili(step.length() / 0.12))
	for i in n:
		var q := settle(p + step / n, r, skip)
		var c := cell_of(q)
		if not inside(c) or (kind[c.y * w + c.x] != FREE and owner_id[c.y * w + c.x] != skip) or q.distance_squared_to(p) > 0.09:
			break
		p = q
	return p


## Does the circle fit here without touching anything?
func fits(p: Vector2, r: float, skip := -9) -> bool:
	for y in range(floori((p.y - r) / CELL), floori((p.y + r) / CELL) + 1):
		for x in range(floori((p.x - r) / CELL), floori((p.x + r) / CELL) + 1):
			if x >= 0 and y >= 0 and x < w and y < h and (kind[y * w + x] == FREE or owner_id[y * w + x] == skip):
				continue
			var lo := Vector2(x, y) * CELL
			if p.distance_squared_to(p.clamp(lo, lo + Vector2(CELL, CELL))) < r * r - 0.0001:
				return false
	return true


## Free space ahead of a point (walls and furniture, low ones too), up to maxd.
func gap(p: Vector2, d: Vector2, maxd: float) -> float:
	var t := 0.0
	while t < maxd:
		t += 0.06
		var c := cell_of(p + d * t)
		if not inside(c) or kind[c.y * w + c.x] != FREE:
			return t - 0.06
	return maxd


func area_of(f: Dictionary) -> Rect2:
	var r := rect_of(f)
	return Rect2(Vector2(r.position) * CELL, Vector2(r.size) * CELL)


## Is there furniture right behind this door?
func propped(e: Dictionary) -> bool:
	for c in _front_cells(e, 2):
		if inside(c) and owner_id[idx(c)] >= 0 and not DB.FURN[furn[owner_id[idx(c)]].type].has("light"):
			return true
	return false


# ---------- paths ----------
## Bucket Dijkstra from the targets outwards. Furniture is broken only if there is no other way at all;
## chairs and plants (light) are trampled with a stumble. on_foot: paths of a person, who breaks nothing.
func compute_flow(targets: Array, on_foot := false) -> void:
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
			var extra := _enter_cost(i, on_foot)
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var x := cx + dx
					var y := cy + dy
					if (dx == 0 and dy == 0) or x < 0 or y < 0 or x >= w or y >= h:
						continue
					var j := y * w + x
					if kind[j] == WALL:
						continue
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


## The way to a point for anyone on foot (next cell of every cell), leaving the horde's own untouched: arrays are shared, so it works on new ones.
func way_to(p: Vector2) -> PackedInt32Array:
	var d := dist
	var n := next
	dist = PackedInt32Array()
	next = PackedInt32Array()
	compute_flow([cell_of(p)], true)
	var out := next
	dist = d
	next = n
	return out


func _enter_cost(i: int, on_foot: bool) -> int:
	if kind[i] == FREE or kind[i] == WALL:      # WALL: only a target standing right on the edge of a wall
		return 0
	var f: Dictionary = furn[owner_id[i]]
	if DB.FURN[f.type].has("light") and not on_foot:
		return 70
	return 2500 + int(f.hp * 0.5)


## 2D ray: distance covered before a wall or tall furniture (low furniture does not stop shots). open: 1 = through furniture, 2 = through inner walls too.
func ray(o: Vector2, d: Vector2, maxd: float, open := 0) -> float:
	var t := 0.0
	while t < maxd:
		var p := o + d * t
		var c := cell_of(p)
		if not inside(c):
			if not _near_open(p):
				return t
		elif kind[c.y * w + c.x] >= HIGH and (open == 0 or open == 1 and kind[c.y * w + c.x] == WALL):
			return t
		t += 0.12
	return maxd


func _near_open(p: Vector2) -> bool:
	for e in entries:
		var r: Vector2 = p - e.pos
		if e.open and absf(r.dot(Vector2(-e.dir.y, e.dir.x))) < 0.75 and r.dot(e.dir) <= 0.0 and r.dot(e.dir) > -5.0:
			return true
	return false
