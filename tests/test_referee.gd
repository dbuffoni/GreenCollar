extends SceneTree
## Whoever runs the game does not believe everything: distances, walls, weapons, reloads, abilities. And honest players, even on a bad line, are left alone.
var fails := 0
var w: World
var p: Player

func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func at(v: Vector2) -> void:
	p.teleport(v)
	w.ref.forget(7)
	w.ref._move(7)

## Walks n steps of 0.1 s at this speed; how many are accepted.
func walk(speed: float, n: int, dir := Vector2.RIGHT) -> int:
	var good := 0
	for i in n:
		w.clock += 0.1
		var to := p._tpos + dir * speed * 0.1
		if w.ref.step(7, to, w.ref.stamp(7), -1):
			p._tpos = to
			good += 1
	return good

func _initialize() -> void:
	Save.off = true
	Controls.start()
	w = World.new()
	root.add_child(w)
	await process_frame
	w.set_physics_process(false)
	w.cl_spawn(7, 0, [], 1, "Seven")
	p = w.players[7]
	for id in w.room.furn.keys(): w.cl_furn_gone(id)
	var o := Vector2.ZERO
	for y in w.room.h:                                      # a free corridor of 5 m
		for x in w.room.w - 12:
			if o == Vector2.ZERO and range(-1, 12).all(func(k: int) -> bool: return range(-1, 2).all(func(j: int) -> bool:
				var c := Vector2i(x + k, y + j)
				return w.room.inside(c) and w.room.kind[w.room.idx(c)] == Room.FREE)):
				o = (Vector2(x, y) + Vector2.ONE * 0.5) * Room.CELL
	ok(o != Vector2.ZERO, "room to run")
	at(o)
	ok(walk(Player.SPRINT, 10) == 10, "a sprint is a sprint")
	at(o)
	w.clock += 2.0
	ok(walk(Player.SPRINT * 2.0, 10) < 10, "twice as fast is not")
	at(o)
	w.clock += 0.4
	ok(w.ref.step(7, o + Vector2(Player.SPRINT * 0.4, 0), w.ref.stamp(7), -1), "0.4 s of lost packets, all in one step")
	at(o)
	ok(not w.ref.step(7, o + Vector2(4.5, 0), w.ref.stamp(7), -1), "nobody teleports")
	var old := w.ref.stamp(7)
	w.ref.pull(7, o)
	ok(not w.ref.step(7, o, old, -1), "what was said before being put back does not count")
	at(o)
	w.ref.allow(7, 3.6)
	ok(w.ref.step(7, o + Vector2(3.0, 0), w.ref.stamp(7), -1), "a dash does count")
	var wall := Vector2i(-1, -1)
	for y in w.room.h:
		for x in range(2, w.room.w - 2):
			if wall.x < 0 and w.room.kind[w.room.idx(Vector2i(x, y))] == Room.WALL and w.room.kind[w.room.idx(Vector2i(x - 1, y))] == Room.FREE and w.room.kind[w.room.idx(Vector2i(x + 1, y))] == Room.FREE:
				wall = Vector2i(x, y)
	if wall.x >= 0:
		at((Vector2(wall) + Vector2(-0.5, 0.5)) * Room.CELL)
		w.clock += 0.3
		ok(not w.ref.step(7, (Vector2(wall) + Vector2(1.5, 0.5)) * Room.CELL, w.ref.stamp(7), -1), "nor walks through walls")
	p.down = true
	at(o)
	w.clock += 3.0
	w.ref._move(7).credit = 0.0
	ok(not w.ref.step(7, o + Vector2(0.5, 0), w.ref.stamp(7), -1), "whoever is down stays there")
	p.down = false
	for i in DB.WEAPONS.size():
		var d: Dictionary = DB.WEAPONS[i]
		var aim := PackedVector2Array([Vector2.RIGHT])
		w.ref.forget(7)
		var good := 0
		var n := 30
		for k in n:
			w.clock += d.rate if not d.has("burst") else ((d.rate + d.gap * (d.burst - 1)) / d.burst)
			good += int(w.ref.shot(7, i, aim))
		w.ref.forget(7)
		var greedy := 0
		for k in 200:
			w.clock += 0.01
			greedy += int(w.ref.shot(7, i, aim))
		var most: float = 2.9 / (d.rate * minf(1.0, d.get("spin", 1.0)) * 0.9 if not d.has("burst") else (d.rate + d.gap * (d.burst - 1)) / d.burst * 0.9) + 2.0 + d.get("burst", 0)
		ok(good == n and greedy <= most, "%s: %d of %d at its own pace, %d in 2 s for who tries a hundred a second (at most %d)" % [d.name, good, n, greedy, most])
	for bad: PackedVector2Array in [PackedVector2Array([Vector2(NAN, 0)]), PackedVector2Array([Vector2(5, 0)]), PackedVector2Array([Vector2.RIGHT, Vector2.LEFT]), PackedVector2Array()]:
		w.ref.forget(7)
		ok(not w.ref.shot(7, 1, bad), "no shot with %s" % [bad])
	at(o)
	ok(w.ref.muzzle(7, o + Vector2(0.6, 0)) == o + Vector2(0.6, 0) and w.ref.muzzle(7, o + Vector2(30, 0)) == o and w.ref.muzzle(7, Vector2(INF, 0)) == o, "shots start where one is")
	ok(w.ref.reloaded(7, 1) and not w.ref.reloaded(7, 1), "a reload takes its time")
	p.active = Perks.LIST.find_custom(func(d: Dictionary) -> bool: return d.id == "dash")
	ok(w.ref.ability(7) and not w.ref.ability(7), "and so does an ability")
	w.clock += 999.0
	ok(w.ref.ability(7), "until it is back")
	print("RESULT: referee " + ("ok" if fails == 0 else "FAILED %d" % fails))
	quit(fails)
