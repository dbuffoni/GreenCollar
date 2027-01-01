extends SceneTree
## The boot: reach, cone, two metres, obstacles, weights, furniture, rhythm, and a host nobody can fool.
var fails := 0
var w: World
var p: Player
var o: Vector2
var n := 1000

func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func zed(type: String, at: Vector2) -> Horde.Z:
	var z := w.horde.spawn(DB.ZOMBIES.find_custom(func(d: Dictionary) -> bool: return d.id == type), 0)
	z.entry = -1; z.pos = at; z.hp = 9000.0; z.speed = 0.0
	return z

func put(type: String, c: Vector2i, id := 900) -> void:
	w.cl_furn_new({"id": id, "type": type, "c": c, "rot": 0, "toppled": false, "hp": 100.0})

func ask(yaw := PI / 2, item := -1) -> bool:
	n += 1
	w.kick.sv_kick(n, yaw, item)
	return w.kick.run.has(1)

## Steps of the host alone: the horde walks nowhere, only the shove moves it.
func wait(secs: float) -> void:
	for i in ceili(secs * 30.0):
		w.clock += 1.0 / 30.0
		w.kick.tick(1.0 / 30.0)
		for z in w.horde.list.duplicate():
			if z.shove_t > 0.0: w.horde._swept(z, 1.0 / 30.0)

func clean() -> void:
	w.horde.list.clear(); w.kick.run.clear(); w.clock += 5.0
	for id in w.room.furn.keys(): w.cl_furn_gone(id)
	p.teleport(o)

func boot(z: Horde.Z, yaw := PI / 2) -> float:
	var was := z.pos
	ask(yaw); wait(0.6)
	return was.distance_to(z.pos)

func _initialize() -> void:
	seed(8)
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._solo()
	await create_timer(0.3).timeout
	w = main.world; p = w.me(); p.set_process(false); w.set_physics_process(false); w.set_process(false)
	for i in w.items.keys(): w.cl_item_gone(i)
	var hall := Rect2i()
	for r: Rect2i in w.room.rooms:
		if mini(r.size.x, r.size.y) > mini(hall.size.x, hall.size.y): hall = r
	o = (Vector2(hall.position) + Vector2(3.5, hall.size.y * 0.5)) * Room.CELL
	print("reach")
	clean()
	var z := zed("clerk", o + Vector2(0.8, 0)); var hp := z.hp
	var far := boot(z)
	ok(absf(far - 2.0) < 0.05 and z.hp == hp and w.kills == 0, "a clerk goes back %.2f m, unhurt" % far)
	var edge: float = Balance.KICK.reach + Horde.RADIUS * DB.ZOMBIES[0].scale
	clean(); ok(boot(zed("clerk", o + Vector2(edge - 0.03, 0))) > 1.5, "the last centimetres still count")
	clean(); ok(boot(zed("clerk", o + Vector2(edge + 0.05, 0))) == 0.0, "a little further they do not")
	clean(); ok(boot(zed("clerk", o + Vector2(1.0, 0).rotated(deg_to_rad(28)))) > 1.5, "28 degrees to the side is inside the cone")
	clean(); ok(boot(zed("clerk", o + Vector2(1.0, 0).rotated(deg_to_rad(33)))) == 0.0, "33 is not")
	clean(); ok(boot(zed("clerk", o - Vector2(0.8, 0))) == 0.0, "nor is behind")
	clean(); var a := zed("clerk", o + Vector2(0.7, 0)); var b := zed("clerk", o + Vector2(1.2, 0.35)); var bp := b.pos
	ask(); wait(0.6); ok(a.pos.x > o.x + 0.71 and b.pos == bp, "one target only, the nearest")
	print("obstacles")
	clean(); z = zed("clerk", o + Vector2(0.7, 0)); put("cabinet", Room.cell_of(o + Vector2(2.3, 0)) - Vector2i(0, 0)); far = boot(z)
	ok(far > 0.3 and far < 1.5 and w.room.fits(z.pos, Horde.RADIUS - 0.03), "furniture behind stops them at %.2f m, outside it" % far)
	clean(); a = zed("clerk", o + Vector2(0.7, 0)); b = zed("manager", o + Vector2(1.7, 0)); bp = b.pos; far = boot(a)
	ok(far < 1.0 and b.pos == bp and b.hp == 9000.0, "another zombie too, and it does not pass the push on")
	clean(); z = zed("clerk", o + Vector2(0.9, 0)); put("partition", Room.cell_of(o + Vector2(0.5, 0))); z.pos = o + Vector2(1.25, 0)
	ask(); wait(0.6); ok(z.pos == o + Vector2(1.25, 0), "nobody is kicked through furniture")
	print("weights")
	for d: Dictionary in DB.ZOMBIES:
		clean(); z = zed(d.id, o + Vector2(0.9, 0)); z.stun = 0.0; far = boot(z)
		ok((far > 1.8) == (d.kick == "small") and (z.stun > 0.0) == (d.kick != "heavy") and z.hp == 9000.0, "%s: %s, %.2f m" % [d.name, d.kick, far])
	print("rhythm")
	clean(); ask(); wait(0.1); var t1: float = w.kick.run[1].t; ask(); ok(w.kick.run[1].t == t1, "a second kick at once is refused"); wait(0.5)
	ok(not ask(), "and for a whole second, even after a miss"); wait(0.45); ok(ask(), "then it is allowed"); wait(1.1)
	w.kick.sv_kick(n, 0.0, -1); ok(not w.kick.run.has(1), "a request already served does nothing")
	w.kick.sv_kick(n + 1, NAN, -1); ok(not w.kick.run.has(1), "nor does nonsense")
	w._vit[1].down = true; ok(not ask(), "not from the floor"); w._vit[1].down = false
	w.phase = World.P.CLEAR; ok(not ask(), "not after the floor is cleared"); w.phase = World.P.PREP
	z = zed("clerk", o + Vector2(0.8, 0)); ask(); var t0 := z.pos; wait(0.1); ok(z.pos == t0, "the foot takes a moment to land"); wait(0.6); ok(z.pos != t0, "and then it does")
	print("furniture")
	for type: String in ["cabinet", "bookshelf", "fridge", "rack"]:
		clean(); var c := Room.cell_of(o + Vector2(1.0, 0)); put(type, c)
		p.teleport(Vector2(w.room.area_of(w.room.furn[900]).position.x - 0.45, w.room.area_of(w.room.furn[900]).get_center().y))
		ask(); wait(0.6); ok(w.room.furn[900].toppled, "%s topples" % type)
	clean(); put("desk", Room.cell_of(o + Vector2(1.0, 0))); ask(); wait(0.6); ok(not w.room.furn[900].toppled and w.room.furn[900].hp == 100.0, "a desk does not, and is not damaged")
	clean(); put("desk", Room.cell_of(o + Vector2(1.0, 0))); p.grab = 900; ask(PI / 2, 900); wait(0.6); ok(p.grab == 900, "a desk held stays in the hands")
	clean()
	var looks := 0                                  # furniture on the last cells of the map: the boot must not look beyond them
	for c: Vector2i in [Vector2i(4, w.room.h - 1), Vector2i(4, 0), Vector2i(0, 4), Vector2i(w.room.w - 1, 4)]:
		put("cabinet", c); var body := w.room.area_of(w.room.furn[900])
		for i in 400:
			w.kick.meets(body.get_center() + Vector2.from_angle(i * 0.37) * (0.3 + (i % 20) * 0.05), Vector2.from_angle(i * 1.13), 900); looks += 1
		w.cl_furn_gone(900)
	ok(looks == 1600, "furniture on the edge of the map can be looked at from every side")
	clean(); put("cabinet", Room.cell_of(o + Vector2(1.0, 0))); p.teleport(Vector2(w.room.area_of(w.room.furn[900]).position.x - 0.45, w.room.area_of(w.room.furn[900]).get_center().y))
	p.grab = 900; ask(PI / 2, 900); wait(0.6); ok(w.room.furn[900].toppled and p.grab < 0, "a cabinet held falls, and is let go")
	print("colleagues")
	clean(); w.cl_spawn(2, 1, [], 1); var m: Player = w.players[2]; m.set_process(false); m.teleport(o + Vector2(0.8, 0))
	ask(); wait(0.6); ok(m.pos == o + Vector2(0.8, 0) and w._vit[2].hp == 100.0, "a colleague is neither hurt nor moved")
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	quit(fails)
