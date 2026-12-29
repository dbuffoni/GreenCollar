extends SceneTree
## Copiers, servers and extinguishers: how many shots they take, how far they sweep, chain reactions.
var fails := 0
var w: World
func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func field(list: Array) -> Vector2:                       # open ground in the middle of a room, with the given furniture: [type, relative cell]
	for id in w.room.furn.keys(): w.cl_furn_gone(id)
	w.horde.list.clear()
	var c := w.room.rooms[0].get_center()
	for i in list.size():
		w.cl_furn_new({"id": 900 + i, "type": list[i][0], "c": c + list[i][1], "rot": 0, "toppled": false, "hp": float(DB.FURN[list[i][0]].hp)})
	return Room.center(c)

func mob(at: Vector2) -> Horde.Z:
	var z := w.horde.spawn(0, 0); z.entry = -1; z.pos = at; z.hp = 60.0
	return z

func shots(id: int, dmg: float) -> int:                   # shots until the fuse starts
	var a := w.room.area_of(w.room.furn[id])
	for n in range(1, 200):
		w._shot_props(a.get_center() - Vector2(2, 0), Vector2.RIGHT, 4.0, dmg)
		if w.room.furn[id].has("lit"): return n
	return 999

func ring(p: Vector2, r: float) -> int:                   # how many die at this distance
	var zs := []
	for k in 6: zs.append(mob(p + Vector2.from_angle(k * TAU / 6) * r))
	return zs.size()

func _initialize() -> void:
	var m: Node = load("res://src/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	Save.off = true
	m._solo()
	await create_timer(0.2).timeout
	w = m.world
	w.set_physics_process(false)
	var p := w.me(); p.set_process(false)
	var rev: float = DB.WEAPONS[0].dmg
	var count := {}
	var dead := {}
	for t in ["canister", "copier", "rack"]:
		var at := field([[t, Vector2i.ZERO]])
		p.pos = at + Vector2(30, 0); w._vit[p.get_multiplayer_authority()].hp = 100.0
		count[t] = shots(900, rev)
		ring(w.room.area_of(w.room.furn[900]).get_center(), 1.4); ring(w.room.area_of(w.room.furn[900]).get_center(), 2.9)
		if t != "canister": ok(w.room.furn.has(900), t + ": sizzles before blowing up")
		await create_timer(1.0).timeout
		ok(not w.room.furn.has(900), t + ": it blew up")
		dead[t] = 12 - w.horde.list.filter(func(z): return z.hp > 0.0).size()
	print("       revolver shots ", count, "   zombies killed ", dead)
	ok(count.canister == 1, "extinguisher: one shot is enough")
	ok(count.copier >= 4 and count.rack >= count.copier * 2, "the server takes at least twice as much as the copier")
	ok(dead.canister < dead.rack and dead.copier < dead.rack and dead.copier >= 5, "the server sweeps further")
	var at := field([["canister", Vector2i(0, 0)], ["canister", Vector2i(1, 0)], ["canister", Vector2i(0, 1)], ["canister", Vector2i(1, 1)], ["canister", Vector2i(2, 0)]])
	ring(at, 2.9)
	shots(900, 1.0)
	await create_timer(0.4).timeout
	ok(w.room.furn.is_empty(), "piled extinguishers: they go off together")
	ok(w.horde.list.filter(func(z): return z.hp > 0.0).size() == 0, "and five of them reach where a single one does not")
	field([["canister", Vector2i(0, 0)], ["copier", Vector2i(2, 0)], ["rack", Vector2i(5, 0)]])
	shots(900, 1.0)
	await create_timer(1.2).timeout
	ok(w.room.furn.has(901) and w.room.furn[901].has("fuse"), "a lone extinguisher damages the copier")
	w._hurt_prop(901, INF)
	await create_timer(1.2).timeout
	ok(not w.room.furn.has(901) and w.room.furn.has(902) and w.room.furn[902].has("fuse"), "the copier dents the server")
	at = field([["copier", Vector2i(0, 0)]])
	w._vit[p.get_multiplayer_authority()].hp = 100.0; p.pos = at + Vector2(1.6, 0); w.god = false
	w._hurt_prop(900, INF)
	await create_timer(1.0).timeout
	ok(w._vit[p.get_multiplayer_authority()].hp < 95.0, "whoever is near gets hurt")
	var n := 0
	for s in 40:
		var r := Room.new(); r.generate(s, 1 + s % 9)
		n += r.furn.values().filter(func(f): return f.type == "canister").size()
	ok(n >= 160, "on average %.1f extinguishers per floor" % (n / 40.0))
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	Sfx.silence()
	await create_timer(0.2).timeout
	quit(fails)
