extends SceneTree
## Ogni arma ferisce, ogni trappola scatta, e le combinazioni (acqua+scossa, olio+fuoco) funzionano.
var fails := 0
var w: World
var p: Player

func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func zed(at: Vector2, type := 0) -> Horde.Z:
	var z := w.horde.spawn(type, 0); z.entry = -1; z.pos = at; z.stun = 0.0; z.hp = 500.0; z.speed = 0.01
	return z

func reset() -> void:
	w.horde.list.clear()
	for t in w.traps.keys(): w.rpc("cl_trap_fire", t, true, Vector2.ZERO)
	for t in w.traps.keys(): w.traps.erase(t)
	for t in w.turrets.keys(): w.rpc("cl_turret_gone", t)

func _initialize() -> void:
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._solo()
	await create_timer(0.3).timeout
	w = main.world; w.god = true; p = w.me()
	for id in w.room.furn.keys(): w.cl_furn_gone(id)          # campo libero
	w.rpc("cl_phase", World.P.SIEGE, 1.0, false); w._spawn = -9999.0
	var o := Vector2(w.room.rooms[0].get_center()) * Room.CELL
	p.teleport(o)
	for i in DB.WEAPONS.size():
		reset()
		var d: Dictionary = DB.WEAPONS[i]
		var z := zed(o + Vector2(1.4, 0)); var z2 := zed(o + Vector2(1.6, 0.35))
		p.ammo[i] = [d.mag, d.reserve]; p.weapon = i; p.special = maxi(i, 1) ; p.cooldown = 0.0
		for k in 4:
			var dirs := PackedVector2Array()
			for j in d.pellets: dirs.append(Vector2(1, 0).rotated(deg_to_rad(randf_range(-d.spread, d.spread))))
			w.rpc_id(1, "sv_fire", i, o, dirs)
		await create_timer(0.5 if d.get("mode", "") == "blast" else 0.12).timeout
		var fxs: bool = (not d.has("burn") or z.burn > 0.0) and (not d.has("slow") or z.slow > 0.0)
		ok(z.hp < 500.0 and fxs, "arma: %s (%d danni%s)" % [d.name, 500.0 - z.hp, ", a gruppo" if z2.hp < 500.0 else ""])
	for i in DB.TRAPS.size():
		reset()
		var d: Dictionary = DB.TRAPS[i]
		var c := Room.cell_of(o)
		w.sv_trap(i, c, 0)
		await process_frame
		var mid := (Vector2(c) + Vector2(World.trap_size(i, 0)) * 0.5) * Room.CELL
		for t in w.traps.values(): t.cd = 0.0
		var a := zed(mid + (Vector2(0, 1.3) if d.kind in ["fall", "laser", "sentry"] else Vector2(0.05, 0)))
		var b := zed(a.pos + Vector2(0.3, 0.1))
		if d.kind == "decoy":
			p.teleport(o + Vector2(3, 0)); a.pos = mid + Vector2(-0.7, 0)
		await create_timer(1.3 if d.kind == "decoy" else 0.8).timeout
		var good := a.hp < 500.0 or b.hp < 500.0
		if d.id == "water": good = a.slow > 0.0
		if d.kind == "decoy": good = w.traps.values().any(func(t): return t.hp < d.hp)
		ok(good, "trappola: " + d.name)
		p.teleport(o)
	reset()
	var c := Room.cell_of(o)
	w.sv_trap(2, c, 0); w.sv_trap(0, c + Vector2i(2, 0), 0)
	var far := zed((Vector2(c) + Vector2(0.3, 2.7)) * Room.CELL); var near := zed((Vector2(c) + Vector2(3, 1)) * Room.CELL)
	for t in w.traps.values(): t.cd = 0.0
	await create_timer(0.4).timeout
	ok(w.traps.size() == 2 and far.hp < 500.0, "acqua + elettricità: la scossa corre nella pozza")
	reset()
	w.sv_trap(3, c + Vector2i(2, 0), 0); await process_frame
	w.sv_fire(10, o + Vector2(0, 0.7), PackedVector2Array([Vector2(1, 0)]))
	var on := zed((Vector2(c) + Vector2(3.5, 1.5)) * Room.CELL)
	await create_timer(0.5).timeout
	ok(on.burn > 0.0, "olio + fuoco: brucia chi ci passa")
	reset()
	w.god = false
	w._hurt(1, 999.0)
	await create_timer(0.5).timeout
	ok(p.down and w.phase == World.P.SIEGE, "da soli: a terra ma la partita continua")
	await create_timer(2.2).timeout
	ok(not p.down and p.hp >= 55.0, "da soli: secondo caffè, ci si rialza")
	w._hurt(1, 999.0)
	await create_timer(0.4).timeout
	ok(w.phase == World.P.OVER, "da soli: la seconda volta è finita")
	print("RISULTATO: ", "tutto ok" if fails == 0 else "%d errori" % fails)
	quit(fails)
