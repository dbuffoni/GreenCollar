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
		if p._turn_t > 0.0: p._turn(1.0 / 60.0)
		await process_frame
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
		clear(); put("chair", r.position + Vector2i(4, 4)); put("cabinet", r.position + Vector2i(5, 4), 901)
		await take(w.room.area_of(w.room.furn[900]).get_center() - Vector2(0.75, 0))
		for i in 40: p._push(Vector2(1, 0)); await process_frame
		ok(w.room.furn[900].c == r.position + Vector2i(4, 4), "but against other furniture it stays where it is")
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	main.queue_free()
	await process_frame
	quit(fails)
