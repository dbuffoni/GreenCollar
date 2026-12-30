extends SceneTree
## The four bombs: flight, walls, what they do to zombies and to players, and how they combine with electricity and fire.
var fails := 0
var w: World
var p: Player
var o: Vector2

func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func zed(at: Vector2, hp := 500.0, type := 0) -> Horde.Z:
	var z := w.horde.spawn(type, 0); z.pos = at; z.entry = -1; z.hp = hp; z.max_hp = hp; z.stun = 999.0; z.state = Horde.S.STUN; z.speed = 1.2
	return z

func reset() -> void:
	w.horde.list.clear(); w.zones.clear(); w.bombs.clear(); w._vit[1].hp = 100.0; w._vit[1].down = false
	for t in w.traps.keys(): w.cl_trap_fire(t, true, Vector2.ZERO)
	p.teleport(o)

func wait(s: float) -> void:
	await create_timer(s).timeout

func _initialize() -> void:
	seed(4)
	Engine.time_scale = 2.0
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._solo()
	await wait(0.3)
	w = main.world; p = w.me(); p.set_process(false)
	for id in w.room.furn.keys(): w.cl_furn_gone(id)
	w.rpc("cl_phase", World.P.SIEGE, 1.0, false); w._spawn = -9999.0
	var big := 0
	for i in w.room.rooms.size():
		if w.room.rooms[i].get_area() > w.room.rooms[big].get_area(): big = i
	o = Vector2(w.room.rooms[big].get_center()) * Room.CELL
	reset()
	print("flight")
	ok(w.bombs.reach(o, o + Vector2(1.5, 0)).distance_to(o + Vector2(1.5, 0)) < 0.05, "it lands where aimed")
	var bad := 0
	for i in 64:
		var to := w.bombs.reach(o, o + Vector2.from_angle(i * TAU / 64) * 30.0)
		if to.distance_to(o) > 8.01 or w.room.walled(o, to) or w.room.kind_at(to) != Room.FREE: bad += 1
	ok(bad == 0, "never beyond 8 m, never through a wall")
	print("phone")
	w.room.compute_flow([Room.cell_of(o)])
	var mine := w.room.next.duplicate()
	var other := w.room.way_to(w.room.start + Vector2(3, 3))
	ok(w.room.next == mine and other != mine, "looking for another way does not touch the horde's")
	var a := zed(o + Vector2(3.0, 0)); a.stun = 0.0
	p.teleport(o + Vector2(0, 2.4))
	var spot := o + Vector2(0.6, 0)
	w.bombs.throw(1, 0, spot)
	await wait(0.9)
	ok(w.horde.lures.size() == 1, "it rings")
	var boss := zed(o + Vector2(2.0, 0), 5000.0, DB.BOSS); boss.stun = 0.0
	ok(w.horde._lured(boss) == null and w.horde._lured(a) != null, "it draws in everyone but the Chief")
	w.horde.list.erase(boss)
	await wait(3.2)
	ok(a.pos.distance_to(spot) < 1.0 and a.hp == 500.0, "they walk to it (%.1f m)" % a.pos.distance_to(spot))
	await wait(1.7)
	ok(a.hp < 400.0 and w.horde.lures.is_empty() and w._vit[1].hp < 100.0 and w._vit[1].hp >= 65.0, "after 5 s it explodes: %.0f to them, %.0f to whoever threw it" % [500 - a.hp, 100 - w._vit[1].hp])
	reset()
	print("coffee")
	a = zed(o + Vector2(1, 0))
	w.bombs.throw(1, 1, o + Vector2(1, 0))
	p.teleport(o + Vector2(1.5, 0))
	await wait(7.6)
	ok(absf(500 - a.hp - 150.0) < 16.0 and w.zones.live.is_empty(), "25 a second for 6 s (%.0f)" % (500 - a.hp))
	ok(absf(100 - w._vit[1].hp - 36.0) < 5.0, "6 a second to players (%.0f)" % (100 - w._vit[1].hp))
	reset()
	print("soda")
	a = zed(o + Vector2(1, 0))
	w.bombs.throw(1, 2, o)
	await wait(0.9)
	ok(a.hp == 480.0 and a.pos.distance_to(o) > 1.8, "20 damage and a push (%.1f m away)" % a.pos.distance_to(o))
	ok(w._vit[1].hp == 95.0 and p.pos == o, "5 to the player, who is not moved")
	ok(w.zones.slippery(o), "the floor is wet")
	w._put_trap(1, 0, Room.cell_of(o + Vector2(0.8, 0)), 0)
	for t in w.traps.values(): t.cd = 0.0
	zed(o + Vector2(1.2, 0.3)); var far := zed(o + Vector2(-1.2, 0))
	await wait(0.4)
	ok(far.hp < 500.0, "and it conducts electricity")
	reset()
	print("toner")
	a = zed(o + Vector2(2, 0))
	w.bombs.throw(1, 3, o + Vector2(2, 0))
	await wait(1.2)
	ok(a.slow > 0.0 and a.hp == 500.0, "the cloud slows them down")
	w._blast(o + Vector2(4.5, 0), 1.0, 1.0, 0.0)
	await wait(0.6)
	ok(a.burn > 0.0 and w.zones.live.values().any(func(d: Dictionary) -> bool: return d.kind == "blaze"), "an explosion nearby sets it on fire")
	reset()
	w.zones.add("toner", o + Vector2(2, 0))
	w._ignite(o, Vector2(1, 0), 4.0)
	ok(w.zones.live.values().any(func(d: Dictionary) -> bool: return d.kind == "blaze"), "and so does a flame")
	reset()
	print("friendly numbers")
	ok(is_equal_approx(Friendly.of("shot", 23), 2.3) and Friendly.of("shot", 280) == 15 and Friendly.of("melee", 260) == 15 and Friendly.of("blast", 150) == 35 and Friendly.of("blast", 20) == 5, "shares and limits")
	w._vit[1].down = true; w._vit[1].hp = 0.0
	Friendly.blast(w, o, 3.0, 160.0)
	ok(w._vit[1].hp == 0.0, "whoever is down is left alone")
	reset()
	w.bombs.throw(1, 0, o); w.new_room(2)
	await wait(0.8)
	ok(w.bombs._air.is_empty() and w.bombs.get_child_count() == 0 and w.zones.live.is_empty(), "nothing follows to the next floor")
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	quit(fails)
