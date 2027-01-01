extends SceneTree
## The backpack: three places, swaps, what lies in the rooms, melee weapons that break, and a host nobody can fool.
var fails := 0
var w: World
var p: Player

func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func same() -> bool:
	return str(p.bag) == str(w.backpack.bags[1])

func drop(k: String, type: int) -> int:
	w._new_item(k, type, p.pos, [])
	return w._item_id

func num(slot: int) -> int:
	return w.backpack.bags[1][slot][3]

func _initialize() -> void:
	seed(3)
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	print("what lies around")
	var n := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for i in 6000:
		var s := DB.secondary(rng, 5)
		n[s[0]] = n.get(s[0], 0) + 1
	ok(absf(n.bomb / 60.0 - 45) < 2.5 and absf(n.trap / 60.0 - 45) < 2.5 and absf(n.weapon / 60.0 - 10) < 1.5, "45%% bombs, 45%% traps, 10%% melee %s" % n)
	var early := {}
	for i in 600:
		var s := DB.secondary(rng, 1)
		early[Backpack.data(s).id] = true
	ok(early.has("phone") and early.has("coffee") and early.has("bat") and early.has("axe") and not early.has("soda") and not early.has("toner") and not early.has("extinguisher"), "floor 1: phone, coffee, bat and axe; the rest later")
	main._solo()
	await create_timer(0.3).timeout
	w = main.world; p = w.me(); p.set_process(false)
	for i in w.items.keys(): w.cl_item_gone(i)
	w.dispenser.cl_cabinet(Dispenser.S.REFILL, 40.0, 40.0)
	print("three places")
	ok(p.bag.size() == 3 and same() and str(p.bag[0].slice(0, 2)) == str(["trap", DB.TRAPS.find_custom(func(t: Dictionary) -> bool: return t.start > 0)]) and Backpack.count(p.bag) == 1, "the run starts with a Stapler Mine in the first slot")
	w.sv_take(drop("bomb", 0)); w.sv_take(drop("bomb", 0))
	ok(Backpack.count(p.bag) == 3 and same() and w.items.is_empty() and p.bag[1][3] != p.bag[2][3], "two equal bombs fill the other two, each with its own number")
	var id := drop("bomb", 1)
	w.sv_take(id)
	ok(Backpack.count(p.bag) == 3 and same() and w.items.has(id), "a fourth item stays on the ground")
	ok(not p._pickup(false), "and is not picked up by walking")
	w.backpack.sv_exchange(id, 0, 999999, 101); w.backpack.sv_exchange(id, 7, num(0), 102); w.backpack.sv_exchange(id, -1, num(0), 103); w.backpack.sv_exchange(424242, 0, num(0), 104)
	ok(w.items.has(id) and same(), "it cannot be exchanged with something you do not have")
	var mine: Array = p.bag[0].duplicate()
	p._asked = 200; p.sel = 0; p._ask_t = 0.0
	ok(p._pickup(true) and str(p.bag[0].slice(0, 2)) == str(["bomb", 1]) and same(), "E exchanges it with the selected one")
	ok(w.items.size() == 1 and w.items.values()[0].kind == "trap", "which stays on the ground for the others")
	var left: int = w.items.keys()[0]
	w.backpack.sv_exchange(left, 0, num(0), 201)
	ok(w.items.has(left) and p.bag[0][0] == "bomb", "a repeated request does nothing")
	ok(w.items[left].from == 1 and p.swap_near() < 0, "what one has just put down is not offered back at once")
	w.clock += 1.0
	ok(p.swap_near() == left, "but it can be recovered a moment later")
	p._ask_t = 0.0; p._pickup(true)
	ok(str(p.bag[0].slice(0, 3)) == str(mine.slice(0, 3)) and same() and w.items.size() == 1, "and nothing was lost or doubled")
	print("no room")
	var kind := w.room.kind.duplicate()
	w.clock += 1.0
	for i in w.room.kind.size(): w.room.kind[i] = Room.WALL
	var was := str(p.bag)
	w.backpack.sv_exchange(w.items.keys()[0], 0, num(0), 300)
	ok(str(p.bag) == was and same() and w.items.size() == 1 and p.msg == L10n.text("say.no_drop"), "no free floor: nothing changes, and it says so")
	w.room.kind = kind; p._asked = 400
	print("using")
	for i in w.items.keys(): w.cl_item_gone(i)
	w.backpack.bags[1] = [Backpack.item("bomb", 1), Backpack.item("trap", 0), Backpack.item("bomb", 0)]; w.backpack.send(1)
	var before := w.traps.size()
	var c := Vector2i.ZERO
	for y in w.room.h:
		for x in w.room.w:
			if w.trap_ok(0, Vector2i(x, y)): c = Vector2i(x, y)
	w.sv_trap(0, num(0), c, 0)
	ok(w.traps.size() == before and same(), "a bomb cannot be placed like a trap")
	var mark := num(1)
	w.sv_trap(1, mark, c, 0)
	ok(w.traps.size() == before + 1 and p.bag[1].is_empty() and not p.bag[2].is_empty() and same(), "a trap can, once, and the third slot does not move")
	w.sv_trap(1, mark, c + Vector2i(1, 0), 0); w.backpack.sv_throw(0, 1, p.pos); w.backpack.sv_throw(99, num(0), p.pos); w.backpack.sv_throw(-1, num(0), p.pos); w.backpack.sv_throw(0, num(0), Vector2(NAN, 0))
	ok(w.traps.size() == before + 1 and Backpack.count(p.bag) == 2 and w.bombs._air.is_empty(), "nonsense and used items are refused")
	p.sel = 1
	ok(Backpack.after(p.bag, 1) == 2 and Backpack.after(p.bag, 2) == 0, "cycling skips the empty slot")
	p.select(1); ok(p.held_item().is_empty(), "but it can be selected directly")
	print("melee")
	var bat := DB.weapon("bat")
	ok(not w.arsenal.spend(1, bat), "no bat, no blow")
	w.backpack.bags[1] = [Backpack.item("weapon", bat, 20), Backpack.item("weapon", bat, 5), Backpack.item("trap", 1)]; w.backpack.send(1)
	ok(p.weapon == p.main and same(), "two bats stay in the backpack")
	p.sel = 1
	p._secondary({"trap": true, "trap_aim": false})
	ok(p.weapon == bat and p.ammo[bat][0] == 5, "released, the worn one is taken in hand")
	for i in 3:
		p.cooldown = 0.0; p._shoot({"reload": false, "fire": true, "fire_just": true})
	ok(same() and p.bag[1][2] == 2 and p.bag[0][2] == 20, "host and player wear the same one, the other is untouched")
	var other := drop("bomb", 0)
	p._ask_t = 0.0; p._pickup(true)
	ok(p.weapon == p.main and w.items.values()[0].ammo[0] == 2 and not w.items.has(other) and same(), "exchanged while in hand: the main weapon comes back, and it is left with 2 blows")
	w.clock += 1.0; p._ask_t = 0.0; p._pickup(true)
	ok(p.bag[1][0] == "weapon" and p.bag[1][2] == 2 and same(), "and keeps them when taken again")
	p.sel = 1
	p._secondary({"trap": true, "trap_aim": false})
	for i in 2:
		p.cooldown = 0.0; p._shoot({"reload": false, "fire": true, "fire_just": true})
	p.set_process(true); await process_frame; await process_frame; p.set_process(false)
	ok(w.backpack.bags[1][1].is_empty() and p.bag[1].is_empty() and p.weapon == p.main and p.bag[0][2] == 20 and same(), "after the last blow that one breaks, in its place")
	print("runs")
	var kept := str(p.bag)
	w.new_room(2)
	ok(str(p.bag) == kept and same(), "the backpack stays between floors")
	w.new_room(1)
	ok(Backpack.count(p.bag) == 1 and p.bag[0][0] == "trap" and same(), "a new run starts from the beginning")
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	quit(fails)
