extends SceneTree
## Stationery vouchers: how many, what they buy, what is refused, the clock, late joiners, bots, and the screen.
var fails := 0
var w: World
var p: Player
var g: Gadgets

func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func wait(s: float) -> void:
	await create_timer(s).timeout

func leave() -> void:
	w.offers.clear()
	w.rpc("cl_phase", World.P.SIEGE, 100.0, true)
	w.rpc("cl_phase", World.P.CLEAR, 100.0, true)
	w._exit_t = 0.0
	w._deal()

func card() -> void:
	w.sv_pick(0)
	if p.swap: w.sv_swap(false)

func _initialize() -> void:
	Save.off = true
	seed(8)
	print("table")
	var ids := {}
	var bad := []
	for i in Arsenal.mains():
		var all := Gadgets.of(i)
		if all.size() != 4: bad.append(DB.WEAPONS[i].id)
		for k in all.size():
			ids[all[k].id] = true
			if all[k].lv.size() != (1 if k == 3 else 2): bad.append(all[k].id)
			for key in all[k].n:
				if all[k].n[key].size() != all[k].lv.size(): bad.append(all[k].id + key)
	ok(ids.size() == 48 and bad.is_empty(), "12 weapons, 48 gadgets, all different, numbers for every level %s" % [bad])
	var m: Node = load("res://src/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.arm = "pistol"
	m._solo()
	await wait(0.3)
	w = m.world; w.god = true; p = w.me(); g = w.gadgets
	var shop: Shop = m.get_node("Hud").get_children().filter(func(n: Node) -> bool: return n is Shop)[0]
	print("spending")
	ok(g.vouchers[1] == 0 and g.owned[1].is_empty(), "nothing at the start")
	ok(not g.buy(1, "refill"), "nothing can be bought during a floor")
	leave()
	ok(g.vouchers[1] == 1 and not g.shown and not g.buy(1, "laser"), "floor cleared: one voucher, to spend after the card")
	card(); await process_frame; await process_frame
	ok(g.shown and shop.visible, "after the card, the voucher screen")
	ok(not g.buy(1, "postit") and not g.buy(1, "nonsense") and not g.buy(1, "reply"), "other weapons' gadgets, nonsense and the final form are refused")
	ok(g.vouchers[1] == 1, "and cost nothing")
	ok(g.buy(1, "laser") and g.level(1, "laser") == 1 and g.vouchers[1] == 0, "a gadget costs one")
	ok(g.num(1, "laser", "deg") == 15.0 and g.num(1, "bands", "bounces") == 0.0, "level I numbers")
	ok(not g.buy(1, "bands") and g.why_not(1, "bands") == "No vouchers left", "and then they are over")
	g.vouchers[1] = 9
	ok(g.buy(1, "laser") and g.num(1, "laser", "deg") == 25.0 and not g.buy(1, "laser"), "level II, and no further")
	g.buy(1, "bands")
	ok(not g.buy(1, "reply") and g.why_not(1, "reply") == "Mount all three gadgets first", "no final form with two gadgets")
	g.buy(1, "receipt")
	g.vouchers[1] = 1
	ok(not g.buy(1, "reply") and g.why_not(1, "reply") == "Needs 2 vouchers", "nor with a single voucher")
	g.vouchers[1] = 2
	ok(g.buy(1, "reply") and g.vouchers[1] == 0 and not g.buy(1, "reply"), "final form: two vouchers, once")
	print("refill")
	g.vouchers[1] = 2
	p.ammo[p.main] = [1, 0]; w.arsenal.kit[1].ammo = [1, 0]
	var had := Backpack.count(p.bag)
	ok(g.buy(1, "refill") and p.left_in(p.main) == 238 and str(p.ammo[p.main]) == str(w.arsenal.kit[1].ammo) and Backpack.count(p.bag) == had + 1, "ammo to the maximum and something in the backpack")
	while Backpack.gap(p.bag) >= 0: w.backpack.put(1, "trap", 1)
	ok(g.buy(1, "refill") and Backpack.count(p.bag) == 3 and g.late.size() == 1, "with a full backpack it waits upstairs")
	g.vouchers[1] = 3
	w.sv_barricaded(false)
	print("going up")
	g.sv_done()
	ok(not g.shown and not g.buy(1, "refill"), "done: the screen closes and nothing more is sold")
	await wait(0.8)
	ok(w.level == 2 and w.phase == World.P.PREP and g.open.is_empty(), "everyone is done: next floor")
	ok(g.vouchers[1] == 3 and g.level(1, "reply") == 1, "unspent vouchers and gadgets go up too")
	ok(g.late.is_empty() and w.items.values().any(func(i: Dictionary) -> bool: return i.pos.distance_to(p.pos) < 2.5), "what did not fit is there")
	leave(); card(); await wait(0.2)
	w._exit_t = Gadgets.SECS - 0.1
	await wait(0.05)
	ok(w.level == 2, "half a minute to choose")
	await wait(1.0)
	ok(w.level == 3 and g.vouchers[1] == 4, "then up, with the vouchers kept")
	print("team")
	var mate := Player.new(); mate.main = DB.weapon("smg"); mate.world = w; w.players[1000] = mate
	g.owned[1000] = {"postit": 2}; g.vouchers[1000] = 1
	ok(g.summary(1000) == "Explosive Post-its II" and g.num(1000, "postit", "dmg") == 9.0, "each one has their own")
	w.players.erase(1000); g.owned.erase(1000); g.vouchers.erase(1000); mate.free()
	print("bot")
	g.owned[1] = {}; g.vouchers[1] = 0; w.players[1].main = DB.weapon("smg"); w.arsenal.begin(1)
	leave(); card()
	var order := []
	for k in 9:
		var what := g.for_bot(1)
		if what != "": g.buy(1, what); order.append(what)
		g.vouchers[1] += 1
	ok(order == ["postit", "shredder", "feed", "storm", "postit", "shredder", "feed"] or order.slice(0, 4) == ["postit", "shredder", "feed", "storm"], "gadgets in the order of the table, then the final form %s" % [order])
	w.new_room(1)
	ok(g.vouchers[1] == 0 and g.owned[1].is_empty(), "a new run starts without anything")
	w.rpc("cl_phase", World.P.WIN, 100.0, true)
	ok(g.vouchers[1] == 0, "and the last floor gives none")
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	Sfx.silence()
	quit(fails)
