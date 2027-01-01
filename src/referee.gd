class_name Referee
extends RefCounted
## What a player's computer says it did, checked by whoever runs the game: how far one can have walked, through what, how fast a weapon fires, how long a reload takes.
## Each player still moves and shoots at once on their own screen; here it is decided whether it counts. Whoever asks too much is put back where they were (World.cl_pull).
## The allowances cover a slow, uneven network, not a faster character: see tests/test_referee.gd.
const SPARE := 0.75          # seconds of walking a late packet may bring all together
const SLACK := 1.1
const AGREE := 1.2           # metres between where a shot starts and where its owner is known to be

var w: World
var moves := {}              # peer -> {credit (metres), extra (dash), t, stamp}
var guns := {}               # peer -> {t, secs (of fire put by), reload}
var boost := {}              # peer -> until when they are faster (Triple Espresso, streaks)
var ready := {}              # peer -> when the ability is back
var pulls := 0               # how many were put back, for the tests and the diagnostics


func _init(world: World) -> void:
	w = world


func forget(q: int) -> void:
	for d: Dictionary in [moves, guns, boost, ready]:
		d.erase(q)


func _move(q: int) -> Dictionary:
	return moves.get_or_add(q, {"credit": 1.0, "extra": 0.0, "t": w.clock, "stamp": 0})


func stamp(q: int) -> int:
	return _move(q).stamp


## Somebody hops for a good reason: a dash, the recoil of a gadget, the step up to a piece of furniture.
func allow(q: int, metres: float) -> void:
	_move(q).extra = maxf(_move(q).extra, metres)


func hurry(q: int, secs: float) -> void:
	boost[q] = maxf(boost.get(q, 0.0), w.clock + secs)


func _quick(q: int) -> bool:
	return w.clock < boost.get(q, 0.0)


## From now on only what is said after hearing this counts.
func pull(q: int, at: Vector2) -> void:
	var m := _move(q)
	m.stamp = (m.stamp + 1) % 65536
	m.credit = 1.0
	m.extra = 0.0
	pulls += 1
	w.rpc_id(q, "cl_pull", at, m.stamp)


## Where a player says they are. False: it cannot be, and they have been put back.
func step(q: int, to: Vector2, said: int, holds: int) -> bool:
	var m := _move(q)
	if said != m.stamp:
		return false
	var p: Player = w.players[q]
	var at := p.stood()
	var fast := Player.SPRINT * (1.0 + p.stat("speed")) * (1.25 if _quick(q) else 1.0) * SLACK
	if p.held == 0 and not p.down:
		m.credit = minf(m.credit + (w.clock - m.t) * fast, fast * SPARE)
	m.t = w.clock
	if holds >= 0 and holds != p.grab:
		allow(q, 1.6)
	var d := at.distance_to(to)
	if holds >= 0 and holds == p.grab and _beside(holds, to):      # carried along by what they push, and that moves only when the host says so
		return true
	if d > m.credit + m.extra + 0.05 or not (through(at, to, holds if holds >= 0 else p.grab) or _around(at, to, m.credit + m.extra)):
		if w.bot_mode:                                     # honest players are almost never stopped: the network tests look at these
			print("PULLED %d: %.2f m with %.2f, %s, from %s (%d) to %s (%d), holds %d was %d, down %s held %d" % [q, d, m.credit + m.extra, "free" if through(at, to, holds if holds >= 0 else p.grab) else "blocked",
				at, w.room.kind_at(at), to, w.room.kind_at(to), holds, p.grab, p.down, p.held])
		pull(q, at)
		return false
	m.credit -= d
	if m.credit < 0.0:
		m.extra = maxf(0.0, m.extra + m.credit)
		m.credit = 0.0
	return true


func _beside(id: int, p: Vector2) -> bool:
	var a := w.room.area_of(w.room.furn[id])
	return p.distance_to(p.clamp(a.position, a.end)) < 1.3 and w.room.inside(Room.cell_of(p)) and w.room.kind_at(p) != Room.WALL


## A few packets were lost and the straight line cuts a corner: is there a way round that they had the time to walk?
func _around(a: Vector2, b: Vector2, metres: float) -> bool:
	var r := w.room
	var from := Room.cell_of(a)
	var to := Room.cell_of(b)
	if not r.inside(to) or r.kind_at(b) != Room.FREE:
		return false
	var far := {from: 0.0}
	var todo: Array[Vector2i] = [from]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_front()
		if c == to:
			return true
		for s: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN, Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var n := c + s
			var l: float = far[c] + Vector2(s).length() * Room.CELL
			if l <= metres + Room.CELL and not far.has(n) and r.inside(n) and r.kind[r.idx(n)] == Room.FREE \
					and r.kind[r.idx(Vector2i(c.x, n.y))] == Room.FREE and r.kind[r.idx(Vector2i(n.x, c.y))] == Room.FREE:
				far[n] = l
				todo.append(n)
	return false


## Nothing solid on the way. What is being held does not count, nor what has just moved: the two computers hear of it at different moments.
func through(a: Vector2, b: Vector2, holds: int) -> bool:
	var r := w.room
	if not r.inside(Room.cell_of(b)):
		return false
	if r.kind_at(a) != Room.FREE:                        # something was dropped on them: any way out is good, except through a wall
		return not r.walled(a, b)
	var n := ceili(a.distance_to(b) / 0.1)
	for i in range(1, n + 1):
		var c := r.idx(Room.cell_of(a.lerp(b, float(i) / n)))
		if r.kind[c] == Room.WALL:
			return false
		if r.kind[c] != Room.FREE:
			var id := r.owner_id[c]
			if id < 0 or id != holds and w.clock > w.until.get(id, 0.0) + 0.6:
				return false
	return true


## A shot: enough time since the others, and barrels that point the same way.
func shot(q: int, wpn: int, dirs: PackedVector2Array) -> bool:
	var d: Dictionary = DB.WEAPONS[wpn]
	if dirs.is_empty():
		return false
	var wide := deg_to_rad(float(d.spread) * 2.0 + 1.0)
	for v in dirs:
		if not v.is_finite() or absf(v.length_squared() - 1.0) > 0.02 or absf(dirs[0].angle_to(v)) > wide:
			return false
	var p: Player = w.players[q]
	var each: float = d.rate * minf(1.0, d.get("spin", 1.0))
	if d.has("burst"):
		each = (d.rate + d.gap * (d.burst - 1)) / d.burst
	if wpn == p.main and w.gadgets.level(q, Gadgets.final(wpn).get("id", "")) > 0:      # some final forms empty the magazine at once
		each = minf(each, d.get("gap", d.rate))
	if wpn == p.main and w.gadgets.level(q, "golden"):
		each = 0.02
	each *= 0.9 / (1.0 + p.stat("rate")) / (2.0 if _quick(q) else 1.0)
	var g: Dictionary = guns.get_or_add(q, {"t": -9.0, "secs": 1.0, "reload": -9.0})
	g.secs = minf(g.secs + w.clock - g.t, each * d.get("burst", 1) + 0.4)
	g.t = w.clock
	if g.secs < each:
		return false
	g.secs -= each
	return true


## Where the shot really starts.
func muzzle(q: int, o: Vector2) -> Vector2:
	var at: Vector2 = w.players[q].stood()
	return o if o.is_finite() and o.distance_to(at) < AGREE and not w.room.walled(at, o) else at


func reloaded(q: int, wpn: int) -> bool:
	var g: Dictionary = guns.get_or_add(q, {"t": -9.0, "secs": 1.0, "reload": -9.0})
	var long: float = DB.WEAPONS[wpn].reload / (1.0 + w.players[q].stat("reload"))
	if w.clock - g.reload < long * 0.6:
		return false
	g.reload = w.clock
	return true


func ability(q: int) -> bool:
	if w.clock < ready.get(q, 0.0):
		return false
	ready[q] = w.clock + Perks.LIST[w.players[q].active].cd - 0.6
	return true
