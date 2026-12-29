extends SceneTree
## Fotocopiatrici, server ed estintori: quanti colpi reggono, quanto spazzano, reazioni a catena.
var fails := 0
var w: World
func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func field(list: Array) -> Vector2:                       # campo libero nel mezzo di una stanza, coi mobili dati: [tipo, cella relativa]
	for id in w.room.furn.keys(): w.cl_furn_gone(id)
	w.horde.list.clear()
	var c := w.room.rooms[0].get_center()
	for i in list.size():
		w.cl_furn_new({"id": 900 + i, "type": list[i][0], "c": c + list[i][1], "rot": 0, "toppled": false, "hp": float(DB.FURN[list[i][0]].hp)})
	return Room.center(c)

func mob(at: Vector2) -> Horde.Z:
	var z := w.horde.spawn(0, 0); z.entry = -1; z.pos = at; z.hp = 60.0
	return z

func shots(id: int, dmg: float) -> int:                   # colpi finché parte la miccia
	var a := w.room.area_of(w.room.furn[id])
	for n in range(1, 200):
		w._shot_props(a.get_center() - Vector2(2, 0), Vector2.RIGHT, 4.0, dmg)
		if w.room.furn[id].has("lit"): return n
	return 999

func ring(p: Vector2, r: float) -> int:                   # quanti muoiono a questa distanza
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
		if t != "canister": ok(w.room.furn.has(900), t + ": sfrigola prima di scoppiare")
		await create_timer(1.0).timeout
		ok(not w.room.furn.has(900), t + ": è scoppiato")
		dead[t] = 12 - w.horde.list.filter(func(z): return z.hp > 0.0).size()
	print("       colpi di revolver ", count, "   zombie abbattuti ", dead)
	ok(count.canister == 1, "estintore: basta un colpo")
	ok(count.copier >= 4 and count.rack >= count.copier * 2, "il server regge almeno il doppio della fotocopiatrice")
	ok(dead.canister < dead.rack and dead.copier < dead.rack and dead.copier >= 5, "il server spazza più lontano")
	var at := field([["canister", Vector2i(0, 0)], ["canister", Vector2i(1, 0)], ["canister", Vector2i(0, 1)], ["canister", Vector2i(1, 1)], ["canister", Vector2i(2, 0)]])
	ring(at, 2.9)
	shots(900, 1.0)
	await create_timer(0.4).timeout
	ok(w.room.furn.is_empty(), "estintori ammucchiati: scoppiano insieme")
	ok(w.horde.list.filter(func(z): return z.hp > 0.0).size() == 0, "e in cinque arrivano dove uno solo non arriva")
	field([["canister", Vector2i(0, 0)], ["copier", Vector2i(2, 0)], ["rack", Vector2i(5, 0)]])
	shots(900, 1.0)
	await create_timer(1.2).timeout
	ok(w.room.furn.has(901) and w.room.furn[901].has("fuse"), "un estintore da solo danneggia la fotocopiatrice")
	w._hurt_prop(901, INF)
	await create_timer(1.2).timeout
	ok(not w.room.furn.has(901) and w.room.furn.has(902) and w.room.furn[902].has("fuse"), "la fotocopiatrice intacca il server")
	at = field([["copier", Vector2i(0, 0)]])
	w._vit[p.get_multiplayer_authority()].hp = 100.0; p.pos = at + Vector2(1.6, 0); w.god = false
	w._hurt_prop(900, INF)
	await create_timer(1.0).timeout
	ok(w._vit[p.get_multiplayer_authority()].hp < 95.0, "chi sta vicino si fa male")
	var n := 0
	for s in 40:
		var r := Room.new(); r.generate(s, 1 + s % 9)
		n += r.furn.values().filter(func(f): return f.type == "canister").size()
	ok(n >= 160, "in media %.1f estintori a piano" % (n / 40.0))
	print("RISULTATO: ", "tutto ok" if fails == 0 else "%d errori" % fails)
	Sfx.silence()
	await create_timer(0.2).timeout
	quit(fails)
