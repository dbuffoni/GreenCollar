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
	print("three places")
	ok(p.bag.size() == 2 and same() and p.bag[0][0] == "trap" and p.bag[1][0] == "trap", "the run starts with an electric floor and a mine")
	w.sv_take(drop("bomb", 0), [])
	ok(p.bag.size() == 3 and same() and w.items.is_empty(), "the third place takes a bomb")
	var id := drop("bomb", 1)
	w.sv_take(id, [])
	ok(p.bag.size() == 3 and same() and w.items.has(id), "a fourth item stays on the ground")
	ok(not p._pickup(false), "and is not picked up by walking")
	w.sv_take(id, ["weapon", 14])
	ok(w.items.has(id) and same(), "it cannot be swapped with something you do not have")
	p.sel = 0; p._ask_t = 0.0
	ok(p._pickup(true) and str(p.bag[0]) == str(["bomb", 1, 1]) and same(), "E swaps it with the selected one")
	ok(w.items.size() == 1 and w.items.values()[0].kind == "trap", "which stays on the ground for the others")
	print("using")
	var before := w.traps.size()
	var c := Vector2i.ZERO
	for y in w.room.h:
		for x in w.room.w:
			if w.trap_ok(0, Vector2i(x, y)): c = Vector2i(x, y)
	w.sv_trap(0, c, 0)
	ok(w.traps.size() == before and same(), "a trap that is not in the backpack cannot be placed")
	w.sv_trap(1, c, 0)
	ok(w.traps.size() == before + 1 and p.bag.size() == 2 and same(), "one that is there can, once")
	w.sv_trap(1, c + Vector2i(1, 0), 0); w.backpack.sv_throw(3, p.pos); w.backpack.sv_throw(99, p.pos); w.backpack.sv_throw(-1, p.pos); w.backpack.sv_throw(0, Vector2(NAN, 0))
	ok(w.traps.size() == before + 1 and p.bag.size() == 2 and w.bombs._air.is_empty(), "nonsense and missing bombs are refused")
	print("melee")
	var bat := DB.weapon("bat")
	ok(not w.arsenal.spend(1, bat), "no bat, no blow")
	for i in w.items.keys(): w.cl_item_gone(i)
	w.sv_take(drop("weapon", bat), [])
	ok(p.weapon == p.main and p.ammo[bat][0] == 20 and same(), "it stays in the backpack, good for 20 blows")
	p.sel = 2
	p._secondary({"trap": true, "trap_aim": false})
	ok(p.weapon == bat, "released, G takes it in hand")
	for i in 7:
		p.cooldown = 0.0; p._shoot({"reload": false, "fire": true, "fire_just": true})
	ok(same() and p.bag[2][2] == 13, "host and player count the same blows")
	var other := drop("bomb", 0)
	w.sv_take(other, ["weapon", bat])
	ok(p.weapon == p.main and w.items.values()[0].ammo[0] == 13, "swapped while in hand: the main weapon comes back, and it is left with 13 blows")
	p._ask_t = 0.0; w.sv_take(w.items.keys()[0], ["bomb", 0])
	ok(p.bag[Backpack.find(p.bag, "weapon", bat)][2] == 13 and same(), "and keeps them when taken again")
	p.weapon = bat
	for i in 13:
		p.cooldown = 0.0; p._shoot({"reload": false, "fire": true, "fire_just": true})
	ok(w.backpack.bags[1].size() == 2 and p.bag.size() == 2 and p.weapon == p.main and same(), "after the last one it breaks")
	print("runs")
	w.new_room(2)
	ok(p.bag.size() == 2 and str(p.bag[0]) == str(["bomb", 1, 1]) and same(), "the backpack stays between floors")
	w.new_room(1)
	ok(str(p.bag) == str(Backpack.fresh()) and same(), "a new run starts from the beginning")
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	quit(fails)
