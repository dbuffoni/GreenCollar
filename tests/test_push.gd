extends SceneTree
## Moving furniture: no pauses between cells, true diagonals, sliding along walls and into doorways, turning while it moves. Headless.
var fails := 0
var w: World
var p: Player

func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what)
	if not c: fails += 1

func put(type: String, c: Vector2i, id := 900) -> void:
	w.cl_furn_new({"id": id, "type": type, "c": c, "rot": 0, "toppled": false, "hp": 100.0})

func clear() -> void:
	p.grab = -1
	p._turn_t = 0.0
	for id in w.room.furn.keys(): w.cl_furn_gone(id)
	w._busy.clear(); w.until.clear()

func take(from: Vector2) -> bool:
	p.teleport(from)
	await process_frame
	var got := p._take(900)
	for i in 12: await process_frame
	return got

## Cells of every piece, to compare before and after.
func cells() -> Dictionary:
	var o := {}
	for id in w.room.furn: o[id] = w.room.furn[id].c
	return o

## The grid says exactly where the furniture is: no cell forgotten, none taken twice.
func tidy() -> bool:
	var n := 0
	for id in w.room.furn:
		var q := w.room.rect_of(w.room.furn[id])
		n += q.get_area()
		for y in range(q.position.y, q.end.y):
			for x in range(q.position.x, q.end.x):
				if w.room.owner_id[w.room.idx(Vector2i(x, y))] != id: return false
	return n == Array(w.room.owner_id).filter(func(o: int) -> bool: return o >= 0).size()

## Furniture shoves furniture.
func rows(r: Rect2i) -> void:
	var o := r.position + Vector2i(3, 4)
	var pace: Array[float] = []
	for n in [1, 2, 3, 4]:                                  # one to four cabinets in a row
		clear()
		for i in n: put("cabinet", o + Vector2i(i * 2, 0), 900 + i)
		await take(w.room.area_of(w.room.furn[900]).get_center() - Vector2(0.9, 0))
		var was := cells()
		p._push(Vector2(1, 0))
		var secs: float = w._busy.get(900, 0.0) - w.clock
		pace.append(DB.FURN.cabinet.push / maxf(secs, 0.001))
		for i in 30: await process_frame
		ok(cells().keys().all(func(id: int) -> bool: return w.room.furn[id].c == was[id] + Vector2i(1, 0)) and tidy(), "%d in a row: all take the step, at %.3f of the base speed" % [n, pace[-1]])
	ok(absf(pace[0] - 1.2) < 0.01 and absf(pace[1] / pace[0] - 0.8) < 0.01 and absf(pace[2] / pace[1] - 0.8) < 0.01 and absf(pace[3] / pace[2] - 0.8) < 0.01, "20% faster than the base, and 20% less for each further piece")
	clear(); put("chair", o); put("cabinet", o + Vector2i(3, 0), 901); put("plant", o + Vector2i(3, 3), 902)
	await take(w.room.area_of(w.room.furn[900]).get_center() - Vector2(0.75, 0))
	var still := 0; var last := p.pos
	for i in 60:
		p._push(Vector2(1, 0)); await process_frame
		if i > 3 and p.pos.distance_to(last) < 0.004: still += 1
		last = p.pos
	ok(w.room.furn[901].c.x > o.x + 3 and w.room.furn[901].c.x - w.room.furn[900].c.x == 1 and still <= 3 and w.room.furn[902].c == o + Vector2i(3, 3), "met on the way, a cabinet comes along without a pause; what is not touched stays")
	clear(); put("table", o); put("chair", o + Vector2i(5, 0), 901); put("chair", o + Vector2i(5, 1), 902); put("copier", o + Vector2i(6, 1), 903)
	ok(w.room.train(900, Vector2i(1, 0)).size() == 4 and w.room.train(900, Vector2i(-1, 0)).size() == 1, "it branches: a table shoves two chairs, and one of them a copier")
	clear(); put("desk", o); put("cabinet", o + Vector2i(3, 2), 901)
	await take(w.room.area_of(w.room.furn[900]).get_center() - Vector2(1.1, 0))
	p._push(Vector2(1, 1).normalized())
	for i in 30: await process_frame
	ok(w.room.furn[900].c == o + Vector2i(1, 1) and w.room.furn[901].c == o + Vector2i(4, 3) and tidy(), "diagonally too")
	var edge := Vector2i(r.end.x - 4, o.y)
	clear(); put("cabinet", edge); put("cabinet", edge + Vector2i(2, 0), 901)
	var side := w.room.train(900, Vector2i(1, 0))
	await take(w.room.area_of(w.room.furn[900]).get_center() - Vector2(0.9, 0))
	var before := cells()
	for i in 20: p._push(Vector2(1, 0)); await process_frame
	ok(side.is_empty() and cells() == before, "with the last one against a wall nothing moves")
	clear(); put("cabinet", o); put("cabinet", o + Vector2i(2, 0), 901)
	await take(w.room.area_of(w.room.furn[900]).get_center() - Vector2(0.9, 0))
	w._busy[901] = w.clock + 1.0
	p._push(Vector2(1, 0))
	ok(w.room.furn[900].c == o, "a piece somebody else is moving is not taken away")
	w._busy.clear()
	w.horde.list.clear()
	var z: Horde.Z = w.horde.spawn(0, 0)
	z.entry = -1; z.state = Horde.S.CHASE; z.pos = w.room.area_of(w.room.furn[901]).get_center() + Vector2(0.72, 0)
	var stood := z.pos
	for i in 3: await process_frame
	p._next_push = 0.0
	p._push(Vector2(1, 0))
	ok(w.room.furn[901].c == o + Vector2i(3, 0) and z.pos.x > stood.x and w.room.fits(z.pos, Horde.RADIUS - 0.02), "zombies ahead of the row are pushed aside, not run through")
	w.horde.list.clear(); w.hview.clear()


func _initialize() -> void:
	Save.off = true
	seed(4)
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main); await process_frame
	main._solo()
	for i in 10: await process_frame
	w = main.world; p = w.me()
	w.god = true; p.bot = null
	for id in w.items.keys(): w.cl_item_gone(id)
	var r: Rect2i = w.room.rooms[0]
	for q in w.room.rooms:
		if q.get_area() > r.get_area(): r = q
	var slow := 0
	var bent := 0
	var least := 9.0
	for dir: Vector2 in [Vector2(1, 0), Vector2(1, 1).normalized()]:
		for type: String in DB.FURN:
			clear()
			put(type, r.position + Vector2i(3, 3))
			var a := w.room.area_of(w.room.furn[900])
			if not await take(Vector2(a.position.x - 0.35, a.get_center().y)):
				ok(false, "%s: cannot be grabbed" % type); continue
			var last := p.pos
			var from := p.pos
			var still := 0
			for f in 60:
				p._push(dir); await process_frame
				if f > 3 and p.pos.distance_to(last) < 0.004: still += 1
				last = p.pos
			var went := p.pos - from
			least = minf(least, went.length())
			if still > 3: slow += 1; print("       %s stands still %d frames out of 60" % [type, still])
			if went.normalized().dot(dir) < 0.99: bent += 1; print("       %s goes %s instead of %s" % [type, went, dir])
	ok(slow == 0, "furniture runs from one cell into the next without stopping")
	ok(bent == 0, "and goes where it is pushed, diagonals included")
	ok(least > 1.3, "even the heaviest covers %.2f m in a second" % least)
	# a turn asked for in the middle of a push
	clear(); put("desk", r.position + Vector2i(3, 3))
	var d := w.room.area_of(w.room.furn[900])
	await take(Vector2(d.position.x - 0.35, d.get_center().y))
	for i in 8: p._push(Vector2(1, 0)); await process_frame
	ok(w.clock < w.until[900], "the desk is moving")
	p._turn_t = 0.45
	for i in 30:
		await process_frame                                # the player asks by itself, as in the game
	ok(w.room.furn[900].rot == 1, "and turns as soon as it arrives")
	# doorways
	var wall: Dictionary = {}
	for q in w.room.walls:
		if not q.doors.is_empty(): wall = q; break
	if wall.is_empty():
		ok(false, "no inner wall with a door on this floor")
	else:
		var along := Vector2i(0, 1) if wall.vert else Vector2i(1, 0)
		var into := Vector2i(1, 0) if wall.vert else Vector2i(0, 1)
		var at: Vector2i = into * int(wall.at) + along * (int(wall.doors[0]) - 1) - into
		clear(); put("chair", at)
		var mid := w.room.area_of(w.room.furn[900]).get_center()
		var got: bool = await take(mid - Vector2(into) * 0.75)
		for i in 60: p._push(Vector2(into)); await process_frame
		var c: Vector2i = w.room.furn[900].c
		ok(got and (c - at)[0 if wall.vert else 1] >= 2, "a chair pushed next to a doorway slips through it (%s to %s)" % [at, c])
	await rows(r)
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	main.queue_free()
	await process_frame
	quit(fails)
