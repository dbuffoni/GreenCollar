extends SceneTree
## Main weapons: career locks, numbers of the design, ammo counted by the host, boxes, what lies in the rooms, the choice in the menu.
var fails := 0
var w: World
var p: Player

func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func same() -> bool:
	return str(p.ammo[p.main]) == str(w.arsenal.kit[1].ammo)

func fire(n: int) -> void:
	for i in n:
		p.cooldown = 0.0
		p._shoot({"reload": false, "fire": true, "fire_just": true})

func reload() -> void:
	p.reloading = 0.0
	p._shoot({"reload": true, "fire": false, "fire_just": false})
	var t := 0
	while p.reloading > 0.0 and t < 900:
		await process_frame
		t += 1

func _initialize() -> void:
	seed(5)
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	print("career")
	var m := Arsenal.mains()
	ok(m.size() == 12, "twelve main weapons")
	var by := [0, 1200, 4000, 10000, 20000, 40000, 80000].map(func(n: int) -> int: return m.filter(func(i: int) -> bool: return Arsenal.allowed(i, n)).size())
	ok(by == [3, 5, 7, 9, 10, 11, 12], "unlocked by rank %s" % [by])
	ok(not Arsenal.allowed(0, 99999) and not Arsenal.allowed(DB.weapon("bat"), 99999) and not Arsenal.allowed(-1, 99999) and not Arsenal.allowed(99, 99999), "revolver, bat and nonsense cannot be chosen")
	ok(Arsenal.pick("launcher", 100) == DB.weapon("pistol") and Arsenal.pick("launcher", 80000) == DB.weapon("launcher") and Arsenal.pick("", 0) == DB.weapon("pistol"), "a locked choice becomes the pistol")
	print("numbers")
	for id: String in ["pistol", "smg", "shotgun"]:
		var i := DB.weapon(id)
		var s := Arsenal.most(i) * Arsenal.pace(i)
		var b: float = DB.WEAPONS[i].box * Arsenal.pace(i)
		ok(s > 42.0 and s < 48.0 and b > 9.0 and b < 11.0, "%s: %.0f s of fire, %.0f in a box" % [id, s, b])
	var g := DB.weapon("launcher")
	ok(absf(Arsenal.most(g) * Arsenal.pace(g) - 26.0) < 1.0 and absf(DB.WEAPONS[g].box * Arsenal.pace(g) - 6.0) < 0.5, "launcher: 26 s of fire, 6 in a box")
	for lvl in [1, 6]:
		var bad := 0
		var kinds := {}
		for s in 60:
			var r := Room.new(); r.generate(s, lvl)
			var n := {"ammo": 0, "trap": 0, "bomb": 0, "weapon": 0}
			for i in r.items:
				n[i.kind] += 1
				if i.kind == "weapon" and not DB.WEAPONS[i.type].has("melee"): bad += 1
			for k in n: kinds[k] = kinds.get(k, 0) + n[k]
			var more: int = n.trap + n.weapon + n.bomb
			if n.ammo != 0 or r.depot.is_empty() or more < r.rooms.size() - 2 or more > r.rooms.size() - 1: bad += 1
		ok(bad == 0, "floor %d: a cabinet and no loose boxes, one secondary item per room, no main weapons %s" % [lvl, kinds])
	print("counting")
	main.arm = "pistol"
	main._solo()
	await create_timer(0.3).timeout
	w = main.world; p = w.me(); p.set_process(false)
	for i in w.items.keys(): w.cl_item_gone(i)
	w.dispenser.cl_cabinet(Dispenser.S.REFILL, 40.0, 40.0)
	ok(p.weapon == p.main and str(p.ammo[p.main]) == "[17, 221]" and same(), "the run starts full")
	fire(5)
	ok(p.ammo[p.main][0] == 12 and same(), "host and player count the same shots")
	p.set_process(true); await reload(); p.set_process(false)
	ok(str(p.ammo[p.main]) == "[17, 216]" and same(), "and the same reloads %s %s" % [p.ammo[p.main], w.arsenal.kit[1].ammo])
	w._new_item("ammo", 0, p.pos, [])
	var id: int = w.items.keys()[-1]
	w.sv_take(id)
	ok(p.left_in(p.main) == 238 and same() and w.items.is_empty(), "a box never goes above the maximum")
	w._new_item("ammo", 0, p.pos, [])
	w.sv_take(w.items.keys()[-1])
	ok(w.items.size() == 1 and not p._pickup(false) and same(), "with full pockets it stays on the ground")
	print("cabinet")
	for i in w.items.keys(): w.cl_item_gone(i)
	var d := w.dispenser
	for lvl in [1, 2, 3]:
		var bad := 0
		for k in 40:
			var r := Room.new(); r.generate(k, lvl)
			var way := r.way_to(r.start)
			if r.depot.is_empty() or r.kind_at(r.depot.out) != Room.FREE or not Medic.reachable(r, way, r.depot.out): bad += 1
		ok(bad == 0, "floor %d: in 40 plans the cabinet can always be reached on foot" % lvl)
	var spans := []
	for n in [1, 2, 3, 4, 7]: d.begin(n); spans.append(d.span); w.cl_item_gone(d.box)
	ok(spans == [40.0, 25.0, 18.0, 15.0, 15.0], "a refill takes %s seconds" % [spans])
	d.begin(1)
	ok(d.state == Dispenser.S.READY and w.items.has(d.box) and w.items.size() == 1, "one box is waiting when the floor begins")
	var first := d.box
	p.teleport(w.room.depot.out); p.ammo[p.main] = [1, 0]; w.arsenal.kit[1].ammo = [1, 0]
	w.sv_take(first); w.sv_take(first)
	ok(p.left_in(p.main) == 1 + DB.WEAPONS[p.main].box and same() and d.state == Dispenser.S.REFILL, "asked twice, given once")
	d._physics_process(5.0); ok(d.left == 40.0, "the clock waits for the siege")
	w.phase = World.P.SIEGE; d._physics_process(39.0); d.tick(0.1)
	ok(d.state == Dispenser.S.REFILL and w.items.is_empty() and "1s" in d.text(), "39 seconds are not enough")
	d.hurry(); d.tick(0.1)
	ok(d.state == Dispenser.S.READY and w.items.size() == 1, "a kill streak brings it at once")
	d.hurry(); d.tick(0.1); d.tick(0.1)
	ok(w.items.size() == 1, "and never two together")
	w.sv_take(d.box); d.left = 0.0
	var at: int = w.room.idx(Room.cell_of(w.room.depot.out)); w.room.kind[at] = Room.LOW; d.tick(0.1)
	ok(d.state == Dispenser.S.BLOCKED and w.items.is_empty() and d.text() == "Collection area blocked", "furniture in front of it blocks it")
	w.room.kind[at] = Room.FREE; d.tick(0.3)
	ok(d.state == Dispenser.S.READY and w.items.size() == 1, "and it comes out when the place is free")
	w.phase = World.P.PREP; w.cl_item_gone(d.box); d.cl_cabinet(Dispenser.S.REFILL, 40.0, 40.0)
	p.ammo[p.main] = Arsenal.full(p.main, p.mag_of(p.main)); w.arsenal.kit[1].ammo = p.ammo[p.main].duplicate()
	print("crossed messages")
	w.arsenal.kit[1].ammo = [2, 10]
	p.ammo[p.main] = [1, 10]                             # it fired, and the host already has it on the floor
	w._vit[1].down = true
	w.sv_fire(p.main, p.pos, PackedVector2Array([Vector2(1, 0)]))
	ok(same(), "a shot fired while falling is spent on both sides")
	w._vit[1].down = false
	var full := p.mag_of(p.main)
	w.arsenal.kit[1].ammo = [3, 50]                      # three rounds given, not yet heard of; the player reloaded from zero and fired twice
	p.ammo[p.main] = [full - 2 + 3, 50 - full]
	w.arsenal._gave[1] = w.clock
	w.arsenal.sv_reloaded(full)
	for k in 2: w.sv_fire(p.main, p.pos, PackedVector2Array([Vector2(1, 0)]))
	ok(same() and w.arsenal.kit[1].ammo[0] == full - 2, "a gift that crosses a reload, with shots in between")
	w.arsenal._gave.clear()
	print("cheating")
	w.arsenal.kit[1].ammo = [0, 0]
	ok(not w.arsenal.spend(1, p.main), "no rounds for the host, no shot")
	await process_frame
	ok(str(p.ammo[p.main]) == "[0, 0]", "and the player is corrected")
	ok(not w.arsenal.spend(1, DB.weapon("launcher")), "a weapon that is not theirs does not shoot")
	w.arsenal.kit[1].ammo = [3, 10]
	w.arsenal.sv_reloaded(500); w.arsenal.sv_reloaded(-3); w.arsenal.sv_reloaded(15)
	ok(str(w.arsenal.kit[1].ammo) == "[3, 10]", "impossible reloads are refused")
	ok(w.arsenal.spend(1, 0), "the revolver always shoots")
	print("between runs")
	w.new_room(2)
	ok(str(w.arsenal.kit[1].ammo) == "[3, 10]", "ammo stays between floors")
	p.ammo[p.main] = [3, 10]
	w.new_room(1)
	ok(str(p.ammo[p.main]) == "[17, 221]" and same(), "a new run starts full again")
	var l := DB.weapon("lmg")
	ok(DB.WEAPONS[l].walk == 0.7, "the machine gun slows you down")
	main._back("")
	await process_frame
	print("menu")
	main.arm = ""
	Save.use("user://test_ammo.cfg")
	Save.add_points(1300)
	Save.set_option("weapon", "launcher")
	ok(main.my_weapon() == DB.weapon("pistol"), "a saved weapon above the rank is not used")
	main._open_locker()
	await process_frame
	var b: Dictionary = main.locker.buttons
	ok(b.size() == 12 and b.keys().filter(func(i: int) -> bool: return Arsenal.allowed(i, Save.points())).size() == 5, "the cupboard shows twelve, five open")
	b[DB.weapon("launcher")].grab_focus(); b[DB.weapon("launcher")].pressed.emit()
	ok(main.locker._shown == DB.weapon("launcher") and main.my_weapon() != DB.weapon("launcher"), "a locked weapon can be looked at, not taken")
	b[DB.weapon("nailgun")].pressed.emit()
	main.locker._finds(); ok(main.locker._list.get_children().filter(func(c: Node) -> bool: return c is Button).size() == 4 + DB.TRAPS.size() + DB.BOMBS.size(), "and everything else is in the other drawer")
	main.locker.closed.emit()
	await process_frame
	ok(main.locker == null and main.menu.visible and main.my_weapon() == DB.weapon("nailgun") and "Nail Gun" in main.portal.buttons.locker.text, "the choice is saved")
	Save.forget()
	ok(main.my_weapon() == DB.weapon("nailgun"), "and found again")
	for f in ["user://test_ammo.cfg", "user://test_ammo.cfg.bak", "user://test_ammo_staff.cfg", "user://test_ammo_staff.cfg.bak"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	Save.use("user://none.cfg"); Save.off = true
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	quit(fails)
