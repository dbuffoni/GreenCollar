extends SceneTree
## First aid kits: where they lie, whom they treat, what interrupts a treatment, and that no kit is ever lost or spent twice.
var fails := 0
var w: World
var p: Player
var m: Player

func ok(c: bool, t: String) -> void:
	print(("  ok   " if c else "  FAIL ") + t)
	if not c: fails += 1

func run(secs: float) -> void:
	for i in roundi(secs * 30.0):
		w.medic._physics_process(1.0 / 30.0)
		w.medic.tick(1.0 / 30.0)
		await process_frame                       # a completed treatment is confirmed at the end of the step

func kit() -> void:
	w.medic.stop_all()
	w.backpack.bags[1] = [[], Backpack.item("med", 0), []]; w.backpack.send(1)
	for q in [1, 2]:
		w._vit[q].hp = 50.0; w._vit[q].down = false
		w.players[q].hp = 50.0; w.players[q].down = false
	m.teleport(p.pos + Vector2(1.0, 0)); p.aim_yaw = PI / 2

func treat(to: int) -> bool:
	w.medic.sv_treat(1, w.backpack.bags[1][1][3] if not w.backpack.bags[1][1].is_empty() else 0, to)
	return w.medic.busy(1)

func left() -> bool:
	return not w.backpack.bags[1][1].is_empty() and str(p.bag) == str(w.backpack.bags[1])

func _initialize() -> void:
	seed(2)
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._solo()
	await create_timer(0.3).timeout
	w = main.world; p = w.me(); w.set_physics_process(false); w.medic.set_physics_process(false); w.set_process(false); p.set_process(false)
	print("on the floor")
	ok(w.items.values().filter(func(i: Dictionary) -> bool: return i.kind == "med").size() == 1, "alone there is one kit")
	w.cl_spawn(2, 1, [], 1); m = w.players[2]; m.set_process(false)
	var bad := 0
	for s in 12:
		for lvl in [1, 2, 3]:
			for k in [1, 4]:
				for i in w.items.keys(): w.cl_item_gone(i)
				w.room = Room.new(); w.room.generate(s, lvl); w.seed_value = s; w.level = lvl
				w.medic.stock(k)
				var at := w.items.values().map(func(i: Dictionary) -> Vector2: return i.pos)
				var way := w.room.way_to(w.room.start)
				if at.size() != k or not at.all(func(a: Vector2) -> bool: return Medic.reachable(w.room, way, a) and a.distance_to(w.room.depot.out) > 1.0): bad += 1
	ok(bad == 0, "one each, always within reach on foot and away from the cabinet")
	for i in w.items.keys(): w.cl_item_gone(i)
	main._back(""); await process_frame; main._solo(); await create_timer(0.3).timeout
	w = main.world; p = w.me(); w.set_physics_process(false); w.medic.set_physics_process(false); w.set_process(false); p.set_process(false)
	w.cl_spawn(2, 1, [], 1); m = w.players[2]; m.set_process(false)
	for id in w.room.furn.keys(): w.cl_furn_gone(id)
	p.teleport(Vector2(w.room.rooms[0].get_center()) * Room.CELL)
	print("oneself")
	kit(); ok(treat(1), "the treatment begins"); await run(2.3); ok(w._vit[1].hp == 50.0 and left(), "at 2.3 seconds nothing yet, the kit is still there")
	await run(0.4); ok(w._vit[1].hp == 80.0 and not left() and not w.medic.busy(1), "at 2.5: 30 health, one kit less")
	ok(not treat(1), "and no more without a kit")
	kit(); w._vit[1].hp = 90.0; treat(1); await run(2.7); ok(w._vit[1].hp == 100.0, "never above the maximum")
	kit(); w._vit[1].hp = 100.0; ok(not treat(1) and left(), "with full health it is refused, and kept")
	kit(); treat(1); await run(1.0); w.medic.sv_stop(); ok(not w.medic.busy(1) and left() and w._vit[1].hp == 50.0, "called off: the kit is kept")
	kit(); treat(1); await run(1.0); w._hurt(1, 3.0); ok(not w.medic.busy(1) and left() and w._vit[1].hp == 47.0, "a blow interrupts it")
	kit(); treat(1); p.teleport(p.pos + Vector2(0.9, 0)); await run(2.7); ok(w._vit[1].hp == 80.0, "one may walk while treating oneself")
	print("a colleague")
	kit(); ok(w.medic.target(p, Vector2(1, 0)) == 2 and w.medic.target(p, Vector2(-1, 0)) == 1, "aimed at, or else oneself")
	ok(treat(2) and w.medic.by(2) == 1, "the treatment begins"); await run(2.7); ok(w._vit[2].hp == 80.0 and w._vit[1].hp == 50.0 and not left(), "30 health to the colleague")
	kit(); treat(2); await run(1.0); m.teleport(p.pos + Vector2(2.2, 0)); await run(0.1); ok(not w.medic.busy(1) and left(), "too far: interrupted, the kit is kept")
	kit(); m.teleport(p.pos + Vector2(1.8, 0)); ok(not treat(2) and w.medic.beyond(p, Vector2(1, 0)) == m, "from afar it does not begin")
	kit(); treat(2); await run(1.0); w._hurt(2, 3.0); ok(not w.medic.busy(1) and left(), "a blow to the patient interrupts it too")
	kit(); w._vit[2].down = true; m.down = true; ok(not treat(2) and w.medic.target(p, Vector2(1, 0)) == 1, "a colleague who is down is revived, not treated")
	print("mischief")
	kit(); w.medic.sv_treat(1, 424242, 1); w.medic.sv_treat(9, 0, 1); w.medic.sv_treat(1, w.backpack.bags[1][1][3], 77); ok(not w.medic.busy(1), "nonsense is refused")
	kit(); treat(1); treat(1); await run(2.7); await run(2.7); ok(w._vit[1].hp == 80.0, "asked twice, treated once")
	kit(); treat(2); await run(1.0); w.medic.sv_treat(1, w.backpack.bags[1][1][3], 1); ok(w.medic.by(2) == 1 and w.medic.by(1) == 0, "one treatment at a time")
	w.cl_left(2); ok(not w.medic.busy(1) and left(), "a patient who leaves the game does not take the kit with them")
	kit2(); w.phase = World.P.CLEAR; ok(not treat(1), "not after the floor is cleared")
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	quit(fails)

func kit2() -> void:
	w.backpack.bags[1] = [[], Backpack.item("med", 0), []]; w.backpack.send(1); w._vit[1].hp = 50.0
