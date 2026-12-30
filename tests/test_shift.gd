extends SceneTree
## Memos, objectives, streaks and new cards.
var fails := 0
func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func card(id: String) -> int:
	return Perks.LIST.find_custom(func(d: Dictionary) -> bool: return d.id == id)

func _initialize() -> void:
	var seen := {}
	var goals := {}
	for s in 400:
		seen[Shift.memo(s, 4).id] = true
		goals[Shift.goal(s, 4).id] = true
	ok(seen.size() == Shift.MEMOS.size() - 1 and goals.size() == Shift.GOALS.size(), "every memo and every objective comes up")
	ok(Shift.memo(5, 1).id == "" and Shift.memo(5, DB.BOSS_EVERY).id == "", "no memo on the first floor or with the CEO")
	var m: Node = load("res://src/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	Save.off = true
	m._solo()
	await create_timer(0.2).timeout
	var w: World = m.world
	var p: Player = w.me()
	for id: String in ["blackout", "rush", "wet", "stock", "gas", "promo"]:      # every memo holds up on a real floor
		var s := 0
		while Shift.memo(s, 4).id != id: s += 1
		w.cl_room(s, 4, [])
		w.horde.setup(w.room, 4)
		w.horde.memo = w.memo
		w.cl_phase(World.P.SIEGE, 0.0, false)
		for i in 12: w.horde.spawn(0, i % w.room.entries.size())
		await create_timer(0.15).timeout
		for z in w.horde.list.duplicate():
			z.entry = -1
			z.pos = w.room.nearest_free(w.room.start + Vector2(2, 0))
			w.horde.damage(z, 9999.0, Vector2.RIGHT, 1.0)
		await create_timer(0.1).timeout
		ok(w.memo.id == id and w.kills >= 12, "memo %s: playable floor" % id)
	w.cl_room(1, 1, [])
	w.horde.setup(w.room, 1); w.horde.memo = w.memo
	w.cl_phase(World.P.SIEGE, 0.0, false)
	w._vit[1].hp = 50.0
	p.active_cd = 9.0
	w.goal = Shift.GOALS[0]; w.goal_n = 0
	var before := w.items.size()
	for i in 25: w.cl_died(60000, Vector2.RIGHT)
	await process_frame
	ok(w.combo == 25 and is_equal_approx(w._vit[1].hp, 60.0), "streak of 10: health for everyone")
	ok(p.active_cd <= 0.0 and p.adren > 4.0, "streak of 25: ability and adrenaline")
	ok(not w.goal_done() and w.goal_n == 25, "25 of 30 for the streak objective")
	for i in 25: w.cl_died(60000, Vector2.RIGHT)
	await process_frame
	ok(w.goal_done(), "30 in a row: objective reached")
	ok(w.items.size() == before + 2 and w.items.values().any(func(i: Dictionary) -> bool: return i.kind == "ammo"), "streak of 50: a box of ammo and something secondary")
	for i in 40: w.cl_died(60000, Vector2.RIGHT)
	await create_timer(0.1).timeout
	w.combo_t = 0.05
	await create_timer(0.2).timeout
	ok(w.combo == 0 and w.combo_best == 90, "the streak ends, the best one stays")
	ok(Shift.GOALS.map(func(g: Dictionary) -> int: return g.n) == [30, 12, 5, 9, 1], "objectives: 30 streak, 12 traps, 5 crushed, 9 s doors, nobody down")
	w.goal = Shift.GOALS[4]; w.goal_n = 0
	w.god = false; w.coffee = true
	w._hurt(1, 999.0)
	w._goal(1)
	ok(w.goal_n == -1, "someone goes down: failed, and it stays failed")
	w._vit[1] = {"hp": 60.0, "down": false, "bleed": 0.0, "revive": 0.0}; w._push_vitals()
	w.goal_n = 0; w.phase_t = Balance.starts_at(1) + 1.0; w.points = 10.0
	w.god = true; w._spawn = -9999.0; w.horde.list.clear()
	p.teleport(w.room.exit.pos + w.room.exit.dir * 0.8)
	await create_timer(3.4).timeout
	ok(w.phase == World.P.CLEAR and w.goal_done() and w.share == 12, "nobody down until they left: done, with 20% more points")
	w.cl_room(1, 1, []); w.cl_phase(World.P.SIEGE, 0.0, false); w.horde.setup(w.room, 1); w._spawn = -9999.0
	w.goal = Shift.GOALS[3]; w.goal_n = 0; w.phase_t = 9.2
	for e in w.room.entries: e.open = false
	w._goal_clock(); w._goal_clock()
	for k in 9: w._goal_clock()
	ok(w.goal_done(), "doors: nine seconds without a broken one")
	w.goal_n = 0; w.room.entries[1].open = true; w._goal_clock()
	ok(w.goal_n == -1, "doors: one broken before, failed")
	p.perks = {card("thorns"): 1, card("tough"): 1}
	var z := w.horde.spawn(0, 0)
	z.entry = -1; z.pos = p.pos + Vector2(0.5, 0)
	var hp := z.hp
	var by := w.horde.spawn(0, 0); by.entry = -1; by.pos = p.pos + Vector2(-0.5, 0)
	var calm := by.hp
	w._hurt(1, 1.0)
	w._bitten(1, 1.0, z)
	await process_frame
	ok(is_equal_approx(hp - z.hp, 50.0) and by.hp == calm, "Formal Complaint: 50 damage to whoever bit, not to a bystander nor after an explosion")
	var id: int = w.room.furn.keys()[0]
	hp = w.room.furn[id].hp
	w._hurt_furn(id, 20.0)
	w.room.entries[0].open = true                      # wall corner behind the door: it is not furniture to break
	var en: Dictionary = w.room.entries[0]
	var cell := w.room.idx(Room.cell_of(en.pos + en.dir * 0.3))
	w.room.kind[cell] = Room.WALL
	w.room.owner_id[cell] = -2
	z = w.horde.spawn(0, 0)
	z.pos = en.pos - en.dir * 0.1; z.state = Horde.S.ENTER
	w.horde._step(z, 0.05)
	ok(z.state == Horde.S.ENTER, "a wall corner is not furniture to break")
	ok(is_equal_approx(hp - w.room.furn[id].hp, 17.6), "Hardware Store: tougher furniture")
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	quit(fails)
