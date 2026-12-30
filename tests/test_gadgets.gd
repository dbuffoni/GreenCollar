extends SceneTree
## The gadgets of every weapon, both levels, on open ground. Usage: test_gadgets.gd -- a | b | c | d
var fails := 0
var w: World
var p: Player
var m: Player                # a colleague, peer 2
var g: Gadgets
var o: Vector2
var wpn := 0

func ok(c: bool, t: String) -> void:
	print(("  ok   " if c else "  FAIL ") + t)
	if not c: fails += 1

func wait(s: float) -> void:
	await create_timer(s).timeout

func zed(at: Vector2, hp := 500.0, type := 0) -> Horde.Z:
	var z := w.horde.spawn(type, 0); z.pos = o + at; z.entry = -1; z.hp = hp; z.max_hp = hp; z.stun = 999.0; z.state = Horde.S.STUN; z.speed = 1.2
	return z

func lost(z: Horde.Z) -> float:
	return z.max_hp - z.hp

func reset() -> void:
	w.horde.list.clear(); w.zones.clear(); w.bombs.clear(); g.clear()
	for q: int in [1, 2]: w._vit[q].hp = 100.0; w._vit[q].down = false; w.players[q].down = false
	p.perks = {}
	p.teleport(o); m.teleport(o + Vector2(0, -30))
	for t in w.traps.keys(): w.cl_trap_fire(t, true, Vector2.ZERO)
	load_up()

func load_up(a: Array = []) -> void:
	w.arsenal.kit[1] = {"main": wpn, "ammo": a if not a.is_empty() else Arsenal.full(wpn, p.mag_of(wpn))}
	p.ammo[wpn] = w.arsenal.kit[1].ammo.duplicate()

## Takes this weapon with these gadgets: "" for none.
func arm(id: String, have := {}) -> void:
	wpn = DB.weapon(id)
	p.main = wpn; p.weapon = wpn
	g.owned[1] = have
	g._mount(1)
	reset()

func fire(dir := Vector2(1, 0), from := Vector2.INF) -> void:
	var dirs := PackedVector2Array()
	for k in DB.WEAPONS[wpn].pellets: dirs.append(dir.normalized())
	p.ammo[wpn][0] -= 1
	w.sv_fire(wpn, o if from == Vector2.INF else from, dirs)

func same() -> bool:
	return str(p.ammo[wpn]) == str(w.arsenal.kit[1].ammo)

func close(a: float, b: float, e := 0.6) -> bool:
	return absf(a - b) <= e

func _initialize() -> void:
	seed(6)
	Save.off = true
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._solo()
	await wait(0.3)
	w = main.world; p = w.me(); g = w.gadgets; p.set_process(false)
	w.cl_spawn(2, 1, [], 1); m = w.players[2]; m.set_process(false); g.owned[2] = {}; g.vouchers[2] = 0
	for id in w.room.furn.keys(): w.cl_furn_gone(id)
	w.rpc("cl_phase", World.P.SIEGE, 1.0, false); w._spawn = -9999.0
	var big := 0
	for i in w.room.rooms.size():
		if w.room.rooms[i].get_area() > w.room.rooms[big].get_area(): big = i
	o = Vector2(w.room.rooms[big].get_center()) * Room.CELL
	var a := OS.get_cmdline_user_args()
	for part in (a if not a.is_empty() else PackedStringArray(["a", "b", "c", "d"])):
		await call("part_" + part)
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	Sfx.silence()
	quit(fails)

func part_a() -> void:
	print("red line, every weapon")
	arm("pistol"); m.teleport(o + Vector2(1.2, 0)); p.aim_yaw = PI / 2; p.grab = -1
	for k in DB.WEAPONS.size():
		p.weapon = k; p.line.visible = true; p._warn()
		ok(p.line.visible == (DB.WEAPONS[k].id != "extinguisher"), "%s: %s" % [DB.WEAPONS[k].name, "warns of a colleague ahead" if p.line.visible else "no warning, it is harmless"])
	print("pistol")
	arm("pistol", {"laser": 1})
	var z := zed(Vector2(3, 0).rotated(deg_to_rad(12))); fire()
	ok(close(lost(z), 23), "Laser Pointer I: 12 degrees off, still hits")
	arm("pistol", {"laser": 1}); z = zed(Vector2(3, 0).rotated(deg_to_rad(20))); fire()
	ok(lost(z) == 0, "but not 20")
	arm("pistol", {"laser": 2}); z = zed(Vector2(3, 0).rotated(deg_to_rad(20))); fire()
	ok(close(lost(z), 23), "II: 20 degrees too")
	arm("pistol", {"bands": 1}); z = zed(Vector2(1.5, 0)); var y := zed(Vector2(1.5, 1.5)); var x := zed(Vector2(0.6, 2.4)); fire()
	ok(close(lost(z), 23) and close(lost(y), 13.8) and lost(x) == 0, "Rubber Bands I: one bounce at 60%% (%.1f)" % lost(y))
	arm("pistol", {"bands": 2}); z = zed(Vector2(1.5, 0)); y = zed(Vector2(1.5, 1.5)); x = zed(Vector2(0.6, 2.4)); fire()
	ok(close(lost(y), 13.8) and close(lost(x), 8.3), "II: two bounces (%.1f)" % lost(x))
	arm("pistol", {"bands": 1}); z = zed(Vector2(1.5, 0)); y = zed(Vector2(1.5, 1.8)); m.teleport(o + Vector2(1.5, 0.9)); fire()
	ok(close(100 - w._vit[2].hp, 1.38, 0.02), "a colleague in the way of the bounce is hurt")
	arm("pistol", {"receipt": 1}); load_up([2, 100]); zed(Vector2(1.5, 0), 10); fire()
	ok(str(w.arsenal.kit[1].ammo) == "[17, 84]" and same(), "Read Receipt I: a kill with the last but one refills")
	load_up([4, 100]); zed(Vector2(1.5, 0), 10); fire()
	ok(w.arsenal.kit[1].ammo[0] == 3 and same(), "not with the fourth to last")
	arm("pistol", {"receipt": 2}); load_up([4, 5]); zed(Vector2(1.5, 0), 10); fire()
	ok(str(w.arsenal.kit[1].ammo) == "[8, 0]" and same(), "II: it does, with what the reserve holds")
	arm("pistol", {"laser": 1, "bands": 1, "receipt": 1, "reply": 1}); g.owned[1] = {"reply": 1}
	z = zed(Vector2(1.5, 0)); var side: Array[Horde.Z] = [zed(Vector2(0, 2)), zed(Vector2(0, -2)), zed(Vector2(-2, 0)), zed(Vector2(-3, 0))]; fire()
	ok(close(lost(z), 23) and side.slice(0, 3).all(func(s: Horde.Z) -> bool: return close(lost(s), 9.2)) and lost(side[3]) == 0, "Reply All: the three nearest get 40%")
	ok(w.arsenal.kit[1].ammo[0] == 16 and same(), "for one round")
	p.perks = {Perks.index("dmg"): 2}; load_up(); fire()
	ok(close(lost(side[0]), 9.2 + 9.2 * p.stat("dmg") + 9.2, 0.1), "damage cards count for gadgets too")
	print("submachine gun")
	arm("smg", {"postit": 1}); z = zed(Vector2(1.5, 0), 35); y = zed(Vector2(2.4, 0.5)); x = zed(Vector2(1.5, 2.0))
	for k in 4: fire()
	await wait(0.1)
	ok(z.hp <= 0 and lost(y) > 6 and lost(y) < 24 and lost(x) == 0, "Explosive Post-its I: 4 notes go off within 1.5 m (%.1f)" % lost(y))
	arm("smg", {"postit": 2}); z = zed(Vector2(1.5, 0), 4000)
	for k in 15: fire()
	ok(g.kits[1].notes[z] == 10, "10 notes at most")
	y = zed(Vector2(1.5, 1.7), 9000); x = zed(Vector2(2.0, 0.6), 1); g.kits[1].notes[x] = 5; w.horde.damage(z, 9999, Vector2.ZERO, 0)
	await wait(0.1)
	ok(lost(y) > 45 and lost(y) < 60 and x.hp <= 0 and g.kits[1].notes.is_empty(), "II: 9 each, 2 m; whoever a gadget kills does not go off in turn (%.1f)" % lost(y))
	arm("smg", {"shredder": 2}); var cuts := [0, 0]
	for lvl in 2:
		g.owned[1] = {"shredder": 3 * lvl}
		w.horde.gore_rng.seed = 5
		for k in 900:
			z = zed(Vector2(1.5, 0), 5); load_up(); fire()
			cuts[lvl] += int(z.cut != 0)
	await wait(0.2); w.combo = 0; w.combo_t = 0.0             # 1800 kills: let the streak prizes land before going on
	ok(cuts[1] > cuts[0] * 2.3 and cuts[1] < cuts[0] * 3.8, "Shredder II: pieces come off three times as often %s" % [cuts])
	arm("smg", {"feed": 1}); load_up([20, 100]); zed(Vector2(1.5, 0), 5); fire()
	ok(str(w.arsenal.kit[1].ammo) == "[22, 100]" and same(), "Auto-Feed I: 3 free rounds")
	arm("smg", {"feed": 2}); zed(Vector2(1.5, 0), 5); load_up([45, 100]); fire()
	ok(w.arsenal.kit[1].ammo[0] == 45 and same(), "never above the magazine")
	arm("smg", {"storm": 1}); z = zed(Vector2(0, 1.5), 900); y = zed(Vector2(0, 2.2), 900); m.teleport(o + Vector2(0, -1.4))
	var began := w.phase_t
	while w.phase_t < began + 2.0: fire(); load_up(); await wait(0.05)
	ok(lost(z) > 30 and lost(z) < 55 and lost(y) == 0, "Paper Storm: after a second, 40 a second within 1.8 m (%.0f in the first two)" % lost(z))
	ok(w._vit[1].hp == 100.0 and w._vit[2].hp < 96 and w._vit[2].hp > 91, "it spares the shooter, not the colleague (%.0f)" % (100 - w._vit[2].hp))
	await wait(0.4); var was := lost(z); await wait(0.5)
	ok(lost(z) == was, "and stops with the shooting")
	print("shotgun")
	for l in [1, 2]:
		arm("shotgun", {"slam": l}); z = zed(Vector2(1.2, 0), 9000); y = zed(Vector2(2.6, 0), 9000); var far := zed(Vector2(4.0, 1.8), 9000); var from := z.pos
		y.pos = o + Vector2(2.6, 0.2)
		w.horde.list.erase(y); fire(); w.horde.list.append(y); var had := lost(y)
		await wait(1.2)
		ok(close(z.pos.distance_to(from), [3.0, 4.5][l - 1], 0.5), "Slam the Door %s: it flies %.1f m" % ["I" if l == 1 else "II", z.pos.distance_to(from)])
		ok(close(lost(y) - had, [0.0, 40.0][l - 1]) and y.stun_as == Horde.S.FALLEN and lost(far) == 0, "knocks down who is behind, %.0f damage" % (lost(y) - had))
	for l in [1, 2]:
		arm("shotgun", {"confetti": l}); zed(Vector2(1.5, 0), 5); z = zed(Vector2(1.5, 1.4)); y = zed(Vector2(1.5, -2.0)); z.stun = 0; y.stun = 0; fire()
		ok(close(z.stun, [0.8, 1.2][l - 1], 0.01) and (y.stun > 0) == (l == 2), "Confetti %s: stunned for %.1f s" % ["I" if l == 1 else "II", z.stun])
	for l in [0, 1, 2]:
		arm("shotgun", {"punch": l} if l else {})
		var row: Array[Horde.Z] = []
		for k in 6: row.append(zed(Vector2(1.0 + k * 0.7, 0), 9000))
		fire()
		ok(row.filter(func(s: Horde.Z) -> bool: return lost(s) > 0).size() == [2, 5, 6][l], "Hole Punch %d: goes through %d in a row" % [l, row.filter(func(s: Horde.Z) -> bool: return lost(s) > 0).size()])
	arm("shotgun", {"party": 1}); var hit := []
	for k in 3:
		w.horde.list.clear(); z = zed(Vector2(2, 0), 9000); fire(); hit.append(lost(z))
	ok(close(hit[0], 162) and close(hit[1], 162) and close(hit[2], 324), "Year-End Party: the third shot does double damage %s" % [hit])

func furn(type: String, at: Vector2) -> int:
	var c := Room.cell_of(o + at)
	w._furn_id += 1
	w.cl_furn_new({"id": w._furn_id, "type": type, "c": c, "rot": 0, "toppled": false, "hp": float(DB.FURN[type].hp)})
	return w._furn_id

func mid(id: int) -> Vector2:
	return w.room.area_of(w.room.furn[id]).get_center()

func zones(kind: String) -> Array:
	return w.zones.live.values().filter(func(d: Dictionary) -> bool: return d.kind == kind)

func part_b() -> void:
	print("crossbow")
	for l in [1, 2]:
		arm("crossbow", {"pencils": l}); var stop := w.room.ray(o, Vector2(1, 0), 30.0) - 0.4; var z := zed(Vector2(stop, 0)); var y := zed(Vector2(stop, 1.0)); fire(); z.kb = Vector2.ZERO
		await wait(0.6)
		ok(close(lost(z), 175) and lost(y) == 0, "Exploding Pencils %d: not at once" % l)
		await wait(0.7)
		var full: float = [80.0, 120.0][l - 1]
		ok(close(lost(z), 175 + full, full * 0.12) and lost(y) > full * 0.6 and lost(y) < full, "after a second it goes off (%.0f and %.0f)" % [lost(z) - 175, lost(y)])
	for l in [1, 2]:
		arm("crossbow", {"sender": l}); var z := zed(Vector2(2, 0), 90000)
		var back := 0
		for k in 40:
			load_up([1, 10]); z.pos = o + Vector2(2, 0); z.kb = Vector2.ZERO; fire(); g.kits[1].tick(0.36)
			back += w.arsenal.kit[1].ammo[1] - 10
		ok(close(lost(z), 40 * 175 * (1 + [0.5, 1.0][l - 1]), 5) and same(), "Return to Sender %d: hits again for %d" % [l, 175 * [0.5, 1.0][l - 1]])
		ok(back > [12, 23][l - 1] and back < [28, 37][l - 1], "and %d bolts out of 40 come back" % back)
	for l in [1, 2]:
		arm("crossbow", {"spike": l}); zed(Vector2(2, 0), 10); fire()
		ok(zones("skewer").size() == 1 and close(zones("skewer")[0].t, [3, 5][l - 1], 0.1), "Paper Spike %d: the dead stay for %d s" % [l, [3, 5][l - 1]])
		var z := zed(Vector2(2.3, 0)); await wait(0.1); ok(z.slow > 0, "and slow down whoever passes")
		w.horde.list.clear(); z = zed(Vector2(2, 0), 9000); z.stun = 0; load_up(); fire(); await wait(0.5)
		ok(z.pin > 2.0 and z.pos.distance_to(o + Vector2(2, 0)) < 0.05, "survivors are held still")
	arm("crossbow", {"tape": 1}); w.horde.list.clear()
	load_up([5, 5]); m.teleport(o + Vector2(0, -30)); fire(Vector2(1, 0.35)); fire(Vector2(1, -0.35))
	ok(zones("tape").size() == 1, "Red Tape: two bolts, one tape")
	if zones("tape").size() == 1:
		var t: Dictionary = zones("tape")[0]
		var z := zed(((t.pos + t.b) * 0.5) - o, 900); await wait(0.5)
		ok(close(lost(z), 60) and t.pos.distance_to(t.b) <= 8.0, "60 damage once to whoever crosses it, %.1f m long" % t.pos.distance_to(t.b))
		z.pos = o + Vector2(-2, 0); await wait(0.1); z.pos = (t.pos + t.b) * 0.5; await wait(0.2); ok(close(lost(z), 60), "and only once")
	print("nail gun")
	for l in [1, 2]:
		arm("nailgun", {"handy": l}); var id := furn("desk", Vector2(1.5, 0)); w.room.furn[id].hp = 100.0; fire()
		ok(close(w.room.furn[id].hp, 100 + [3, 5][l - 1]), "Handyman %d: %d back to the desk" % [l, [3, 5][l - 1]])
		w.room.furn[id].hp = DB.FURN.desk.hp - 1.0; fire(); ok(w.room.furn[id].hp == DB.FURN.desk.hp, "never more than new")
		w.cl_furn_gone(id)
	var cop := furn("copier", Vector2(1.5, 0)); w.room.furn[cop].hp = 300.0
	for k in 30: fire(); load_up()
	ok(w.room.furn.has(cop) and w.room.furn[cop].hp > 440, "a copier is repaired, not blown up"); w.cl_furn_gone(cop)
	for l in [1, 2]:
		arm("nailgun", {"loose": l})
		for k in 9: fire()
		ok(zones("pins").is_empty(), "Loose Nails %d: nothing after nine" % l); fire()
		ok(zones("pins").size() == 1 and zones("pins")[0].charges == [10, 20][l - 1], "pins after ten, for %d steps" % [10, 20][l - 1])
		for k in 60: fire(Vector2.from_angle(k * 0.7)); load_up()
		ok(zones("pins").size() == 5, "five patches at most")
		w.zones.clear(); w.zones.add("pins", o, {"charges": 3, "by": 1}); var z := zed(Vector2.ZERO); await wait(1.6)
		ok(lost(z) > 20 and z.slow > 0 and zones("pins").is_empty(), "they hurt, slow down and run out (%.0f)" % lost(z))
	for l in [1, 2]:
		arm("nailgun", {"magnet": l}); var z := zed(Vector2(2, 0), 9000)
		for k in 12: fire()
		var had := lost(z); load_up([0, 100]); p.ammo[wpn] = [40, 60]; w.arsenal.sv_reloaded(40)
		ok(close(lost(z) - had, 8 * [5, 8][l - 1]), "Magnet %d: 8 nails at most, %.0f damage" % [l, lost(z) - had])
		had = lost(z); load_up([0, 100]); w.arsenal.sv_reloaded(40); ok(lost(z) == had, "once")
	arm("nailgun", {"human": 1}); var row: Array[Horde.Z] = []
	for k in 6: row.append(zed(Vector2(2, 0).rotated(k), 9000))
	for z in row:
		for k in 5: fire(z.pos - o)
	ok(row.filter(func(z: Horde.Z) -> bool: return z.pin > 4.5).size() == 4, "Human Barricade: five nails fix them, four at a time")
	var boss := zed(Vector2(-2, 0), 90000, DB.BOSS)
	for z in row: z.pin = 0.0
	for k in 8: fire(Vector2(-1, 0))
	ok(boss.pin <= 0.0, "not the Chief")
	w.horde.list.clear(); var wall := zed(Vector2(2, 0), 9000); wall.pin = 5.0; var pass_by := zed(Vector2(2.1, 0.1), 9000); await wait(0.2)
	ok(pass_by.pos.distance_to(wall.pos) > 0.58 and wall.pos == o + Vector2(2, 0), "nobody walks through them")
	print("double-barrel")
	for l in [1, 2]:
		arm("dbarrel", {"exit": l}); p.bot = null; p.aim_yaw = PI / 2; p.vel = Vector2(-2, 0); var z := zed(Vector2(1.5, 0), 90000)
		p.cooldown = 0; p._dash = 0; p._shoot({"reload": false, "fire": true, "fire_just": true})
		ok(close(p._dash * 15.0, [2.0, 3.5][l - 1], 0.01) and p._dash_dir.is_equal_approx(Vector2(-1, 0)), "Early Exit %d: %.1f m back" % [l, p._dash * 15.0])
		z.kb = Vector2.ZERO; load_up(); fire(); var slow := z.kb.x; z.kb = Vector2.ZERO; load_up(); g.kits[1]._move = Vector2(-2, 0); fire()
		ok((z.kb.x > slow + 5.0) == (l == 2), "who is in front %s" % ("is pushed back" if l == 2 else "is not pushed any harder"))
		p.vel = Vector2(2, 0); p._dash = 0; p.cooldown = 0; load_up(); p._shoot({"reload": false, "fire": true, "fire_just": true})
		ok(p._dash == 0.0, "not while going forward"); p.vel = Vector2.ZERO; p._dash = 0
	for l in [1, 2]:
		arm("dbarrel", {"shells": l}); fire(); await wait(0.1); var z := zed(Vector2(3.2, 0), 9000); await wait(0.5)
		ok(zones("embers").size() == 4 and z.burn > 0, "Toner Shells %d: four metres of fire" % l)
		await wait([1.7, 3.6][l - 1]); ok(zones("embers").is_empty() and w._vit[1].hp == 100.0, "for %d s, without burning the shooter" % [2, 4][l - 1])
	for l in [1, 2]:
		arm("dbarrel", {"sever": l}); zed(Vector2(1.5, 0), 5); fire(); load_up([1, 30])
		if l == 1:
			g.kits[1]._kills = 1; fire(); ok(w.arsenal.kit[1].ammo[0] == 0, "Severance I: one kill is not enough")
			load_up([1, 30]); w.horde.list.clear(); zed(Vector2(1.5, 0), 5); zed(Vector2(1.6, 0.1), 5); fire()
		else: w.horde.list.clear(); zed(Vector2(1.5, 0), 5); fire()
		ok(str(w.arsenal.kit[1].ammo) == "[2, 28]" and same(), "%d with the two barrels: loaded at once" % [2, 1][l - 1])
	arm("dbarrel", {"golden": 1})
	ok(p.mag_of(wpn) == 4 and w.arsenal.kit[1].ammo[0] == 4 and Arsenal.most(wpn) == 36, "Golden Handshake: four barrels")
	p.cooldown = 0; p._shoot({"reload": false, "fire": true, "fire_just": true}); ok(p.ammo[wpn][0] == 3, "a tap fires one")
	for k in 12:
		p.cooldown -= 0.017; p._shoot({"reload": false, "fire": true, "fire_just": false})
		if p.ammo[wpn][0] == 0: break
	ok(p.ammo[wpn][0] == 0 and same() and p.reloading <= 0.0, "holding fires the others together")

func part_c() -> void:
	print("rifle")
	var burst := func(dir := Vector2(1, 0)) -> void:
		g.kits[1]._quiet = 9.0
		for k in 3: fire(dir); g.kits[1]._quiet = 0.05
	for l in [1, 2]:
		arm("rifle", {"desk": l}); var z := zed(Vector2(3, 0), 90000)
		for k in 4: burst.call()
		await wait(0.4); var had := lost(z); w.horde.list.clear(); z = zed(Vector2(3, 0), 90000); burst.call(); var shots := lost(z); z.kb = Vector2.ZERO; await wait(0.4)
		var full: float = [80, 120][l - 1]
		ok(had == 4 * 3 * 35 and lost(z) - shots > full * 0.85 and lost(z) - shots <= full, "Desk Launcher %d: a grenade every fifth burst (%.0f)" % [l, lost(z) - shots])
	for l in [1, 2]:
		arm("rifle", {"fill": l}); zed(Vector2(3, 0), 30); var z := zed(Vector2(3, [3.0, 3.2][l - 1]), 900); burst.call()
		ok(close(lost(z), 2 * 35 * [1.0, 1.25][l - 1]), "Auto-Fill %d: the two shots left jump to the next one (%.0f)" % [l, lost(z)])
	arm("rifle", {"fill": 1}); var none := zed(Vector2(3, 3), 900); burst.call(); ok(lost(none) == 0, "missed shots stay missed")
	for l in [1, 2]:
		arm("rifle", {"marker": l}); var z := zed(Vector2(3, 0), 900); fire(); w.horde.damage(z, 100, Vector2.ZERO, 0)
		ok(close(lost(z), 35 + 100 * [1.15, 1.25][l - 1]), "Highlighter %d: +%d%% from everyone" % [l, [15, 25][l - 1]])
		fire(); fire(); z.hp = 900; w.horde.damage(z, 100, Vector2.ZERO, 0); ok(close(lost(z), 100 * [1.15, 1.25][l - 1]), "it does not add up")
		await wait([3.2, 4.2][l - 1]); z.hp = 900; w.horde.damage(z, 100, Vector2.ZERO, 0); ok(close(lost(z), 100), "and it fades")
	arm("rifle", {"results": 1}); zed(Vector2(3, 0), 90000)
	for k in 3: burst.call()
	burst.call(Vector2(-1, 0)); for k in 3: burst.call()
	ok(p.surge <= 0.0, "Quarterly Results: a miss starts the count again")
	burst.call(); load_up([10, 0]); fire(); ok(p.surge > 3.9 and w.arsenal.kit[1].ammo[0] == 10 and same(), "four in a row: no ammo used")
	ok(g.handling(p).rate < 0.1, "and no pauses"); p.surge = 0.0
	print("sniper")
	for l in [1, 2]:
		arm("sniper", {"domino": l}); zed(Vector2(2, 0), 5); var z := zed(Vector2(3.5, 0.6), 900); var y := zed(Vector2(4.6, 0.6), 900); var x := zed(Vector2(1.0, 0.6), 900); fire()
		ok(z.stun_as == Horde.S.FALLEN and close(lost(z), [0, 60][l - 1]) and (y.stun_as == Horde.S.FALLEN) == (l == 2) and x.stun_as != Horde.S.FALLEN, "Domino %d: floors whoever is behind, %.0f damage" % [l, lost(z)])
	var cab := furn("cabinet", Vector2(1.2, 0)); var at := mid(cab) + Vector2(1.6, 0) - o; var line := (mid(cab) - o)
	for l in [0, 1]:
		arm("sniper", {"open": l} if l else {}); var z := zed(at, 900); fire(z.pos - o)
		ok((lost(z) > 0) == (l == 1), "Open-Plan Shot %d: furniture %s" % [l, "does not stop it" if l else "stops it"])
	w.cl_furn_gone(cab)
	var inner := Vector2.INF
	for k in 360:
		var d := Vector2.from_angle(deg_to_rad(k)); var r := w.room.ray(o, d, 20.0)
		if w.room.inside(Room.cell_of(o + d * (r + 1.0))) and w.room.kind_at(o + d * (r + 1.0)) == Room.FREE: inner = d * (r + 1.0); break
	for l in [1, 2]:
		arm("sniper", {"open": l}); var z := zed(inner, 900); fire(inner)
		ok((lost(z) > 0) == (l == 2), "level %d: inner walls %s" % [l, "too" if l == 2 else "do"])
	for l in [1, 2]:
		arm("sniper", {"review": l}); var z := zed(Vector2(3, 0), 9000); var y := zed(Vector2(3, 2)); y.stun = 0; g.kits[1]._still = [1.9, 1.1][l - 1]; fire(); ok(y.stun <= 0, "Performance Review %d: too early" % l)
		z.pos = o + Vector2(3, 0); y.stun = 0; g.kits[1]._still = [2.05, 1.25][l - 1]; fire(); ok(close(y.stun, 1.5, 0.01), "standing still for %.1f s stuns them all" % [2.0, 1.2][l - 1])
	arm("sniper", {"printer": 1}); var bz := zed(Vector2(3, 0), 90000); fire(); var first := lost(bz); m.teleport(o + Vector2(1.8, 0)); bz.kb = Vector2.ZERO; bz.pos = o + Vector2(3, 0); await wait(1.0)
	ok(lost(bz) - first > 60 and lost(bz) - first < 100 and w._vit[2].hp < 97, "Laser Printer: 80 a second (%.0f), colleagues too" % (lost(bz) - first))
	fire(Vector2(0, 1)); ok(zones("beam").size() == 1, "one beam at a time"); await wait(3.2); ok(zones("beam").is_empty(), "for 3 s")
	print("shock gun")
	for l in [1, 2]:
		arm("tesla", {"cord": l}); var id := furn("cabinet", Vector2(1.5, 0)); fire(mid(id) - o); var z := zed(Vector2.ZERO, 900); z.pos = mid(id) + Vector2(0, 0.6)
		w.players[1].pos = mid(id) + Vector2(0, 0.6); await wait(2.0)
		ok(lost(z) >= 40 and lost(z) <= 60 and w._vit[1].hp == 100.0, "Extension Cord %d: 20 every 0.8 s (%.0f), not to its owner" % [l, lost(z)])
		ok(close(g.kits[1]._wired[id][0], [2.0, 5.0][l - 1], 0.3), "for %d s" % [4, 7][l - 1]); w.cl_furn_gone(id)
	for l in [1, 2]:
		arm("tesla", {"strip": l})
		for k in 4: zed(Vector2(2, 0).rotated(k * 1.5), 5); fire(Vector2(1, 0).rotated(k * 1.5))
		ok(zones("orb").size() == 3 and close(zones("orb")[2].t, [3, 5][l - 1], 0.2), "Power Strip %d: three balls at most" % l)
		w.zones.clear(); w.zones.add("orb", o, {"by": 1}); var z := zed(Vector2(0.5, 0), 900); m.teleport(o + Vector2(-0.5, 0)); await wait(1.2)
		ok(lost(z) >= 30 and lost(z) <= 46 and w._vit[1].hp == 100 and w._vit[2].hp < 100, "15 every half second (%.0f), its owner is spared" % lost(z))
	for l in [1, 2]:
		arm("tesla", {"carpet": l}); g.kits[1]._was = p.pos; p.sprinting = true
		for k in 50: p.pos += Vector2(0.1 if k % 2 else -0.1, 0); g.kits[1].tick(0.016)
		ok(close(g.kits[1]._charge, 0.5, 0.02), "Static Carpet %d: 5 m, +50%%" % l)
		for k in 300: p.pos += Vector2(0.1 if k % 2 else -0.1, 0); g.kits[1].tick(0.016)
		p.sprinting = false; p.pos = o; var z := zed(Vector2(2, 0), 900); fire(); ok(close(lost(z), 37 * [2, 3][l - 1], 1), "at most +%d%%, on the next shot (%.0f)" % [[100, 200][l - 1], lost(z)])
		z.hp = 900; fire(); ok(close(lost(z), 37), "only on that one")
	arm("tesla", {"blackout": 1}); var dark := zed(Vector2(-3, 0), 9000); dark.stun = 0
	for k in 9: fire(Vector2(1, 0)); load_up()
	ok(lost(dark) == 0, "Blackout: nothing for nine shots"); fire(); ok(close(lost(dark), 60) and close(dark.stun, 1.0, 0.01), "the tenth strikes everyone within 8 m")

func low(at: Vector2) -> int:
	return furn("desk", at)

func part_d() -> void:
	print("machine gun")
	for l in [1, 2]:
		arm("lmg", {"mount": l}); fire(); ok(w.arsenal.kit[1].ammo[0] == p.mag_of(wpn) - 1, "Desk Mount %d: nothing to lean on" % l)
		var id := low(Vector2(0.9, 0)); p.aim_yaw = PI / 2
		ok(g.resting(o, Vector2(1, 0)) and not g.resting(o, Vector2(-1, 0)), "leaning on the desk ahead, not behind")
		ok(g.handling(p).spread < 1.0, "far more precise")
		load_up()
		for k in 12: fire()
		ok(p.mag_of(wpn) - w.arsenal.kit[1].ammo[0] == [6, 4][l - 1] and same(), "12 shots cost %d" % [6, 4][l - 1]); w.cl_furn_gone(id)
	for l in [1, 2]:
		arm("lmg", {"heat": l}); var z := zed(Vector2(2, 0), 90000); var n: int = [50, 30][l - 1]
		for k in n: fire(); load_up()
		ok(z.burn <= 0.0, "Overheat %d: not in the first %d" % [l, n]); fire(); ok(close(z.burn, 3.0, 0.01), "then they burn for 3 s")
		await wait(0.6); z.burn = 0.0; fire(); ok(z.burn <= 0.0, "letting go cools it down")
	for l in [1, 2]:
		arm("lmg", {"riot": l}); fire(); var z := zed(Vector2(0.8, 0), 9000); z.kb = Vector2.ZERO
		w._bitten(1, 10.0, z); ok(close(w._vit[1].hp, 100 - 10 * [0.4, 0.1][l - 1], 0.01) and (z.kb.x > 1) == (l == 2), "Riot Clipboard %d: from the front %.0f of 10" % [l, 100 - w._vit[1].hp])
		w._vit[1].hp = 100.0; z.pos = o + Vector2(-0.8, 0); w._bitten(1, 10.0, z); ok(close(w._vit[1].hp, 90, 0.01), "from behind all of it")
		w._vit[1].hp = 100.0; z.pos = o + Vector2(0.8, 0); await wait(0.6); w._bitten(1, 10.0, z); ok(close(w._vit[1].hp, 90, 0.01), "only while shooting")
	arm("lmg", {"overtime": 1})
	for k in 13: fire()
	var had: int = w.arsenal.kit[1].ammo[0]; ok(had == p.mag_of(wpn) - 13, "Overtime Machine: spinning up costs ammo")
	for k in 10: fire()
	ok(w.arsenal.kit[1].ammo[0] == had and same(), "at full speed it is free")
	g.kits[1]._kill = 2.1; fire(); ok(w.arsenal.kit[1].ammo[0] == had - 1, "two seconds without a kill: not any more")
	zed(Vector2(2, 0), 1); fire(); had = w.arsenal.kit[1].ammo[0]; fire(); ok(w.arsenal.kit[1].ammo[0] == had, "a kill and it is free again")
	p._spin = 1.0; g.kits[1]._used = 9.99; g.kits[1].tick(0.05); fire(); ok(p._spin < 0.2 and w.arsenal.kit[1].ammo[0] == had - 1, "ten seconds at most, then from the start")
	print("flamethrower")
	for l in [1, 2]:
		arm("flamer", {"mix": l}); var row: Array[Horde.Z] = []
		for k in 4: row.append(zed(Vector2(4.4 + k * 0.7, 0), 9000))
		fire(); for z in row: z.kb = Vector2.ZERO
		await wait(1.0); ok(row[0].burn > 0 and row[1].burn > 0 and (row[2].burn > 0) == (l == 2) and row[3].burn <= 0, "Toner Mix %d: passed on %d times" % [l, l])
	for l in [1, 2]:
		arm("flamer", {"spilled": l})
		for k in 9: g.kits[1]._spill = 0.0; fire()
		ok(zones("puddle").size() == 6 and close(zones("puddle")[0].t, [3, 6][l - 1], 0.1), "Spilled Coffee %d: six puddles for %d s" % [l, [3, 6][l - 1]])
		w.zones.clear(); w.zones.add("puddle", o + Vector2(0, 3), {"by": 1}); var z := zed(Vector2(0, 3), 900); await wait(1.1); ok(lost(z) >= 10 and lost(z) <= 16, "10 a second (%.0f)" % lost(z))
	for l in [1, 2]:
		arm("flamer", {"air": l}); var z := zed(Vector2(6.5, 0), 9000); g.kits[1]._on = 1.5; fire(); await wait(0.9); ok(lost(z) == 0, "Compressed Air %d: not before 2 s" % l)
		fire(); g.kits[1]._on = 2.1; await wait(1.0); var full: float = [60, 100][l - 1]
		ok(lost(z) > full * 0.85 and lost(z) <= full and z.pos.x > o.x + 7.0, "then a ball: %.0f and pushed %.1f m" % [lost(z), z.pos.x - o.x - 6.5])
	arm("flamer", {"evergreen": 1}); var count := w.kills
	for k in 6: zed(Vector2(2 + k * 0.2, 0), 1)
	fire(); ok(w.horde.allies.size() == 4 and w.kills == count + 6 and w.horde.list.is_empty(), "Project Evergreen: four get up again, six kills")
	var foe := zed(Vector2(3, 1.5), 9000); var ids: Array = w.horde.allies.map(func(a: Horde.Z) -> int: return a.id)
	await wait(2.0); ok(lost(foe) >= 90, "they fight for us (%.0f)" % lost(foe)); ok(w.hview.items.has(ids[0]), "and are seen")
	fire(Vector2(1, 0.3)); ok(w.horde.allies.size() == 4 and w._vit[1].hp == 100.0, "we do not hurt each other")
	await wait(3.4); ok(w.horde.allies.is_empty() and w.kills == count + 6, "five seconds, and no second prize")
	w.horde.list.clear(); foe = zed(Vector2(2, 0), 20); fire(); await wait(1.2); ok(w.horde.allies.size() == 1, "burning to death later counts too")
	arm("flamer", {"evergreen": 1}); zed(Vector2(2, 0), 1, DB.BOSS); fire(); ok(w.horde.allies.is_empty(), "the Chief does not change sides")
	print("grenade launcher")
	arm("launcher"); var plain := zed(Vector2(5, 0), 9000); fire(); await wait(0.6); var base := lost(plain); ok(base > 130, "plain grenade %.0f" % base)
	for l in [1, 2]:
		arm("launcher", {"sticky": l}); var z := zed(Vector2(5, 0), 9000); fire(); await wait(0.8); ok(lost(z) == 0, "Sticky Notes %d: a second later" % l)
		z.pos = o + Vector2(5, 2); await wait(0.8); ok(lost(z) > 150 * [1.3, 1.6][l - 1] * 0.97, "stuck to whoever it hit, wherever they go (%.0f)" % lost(z))
	for l in [1, 2]:
		arm("launcher", {"folders": l}); var z := zed(Vector2(5, 0), 9000); var y := zed(Vector2(5 + 1.1, 1.1), 9000); fire(); await wait(0.45); var first := lost(y); y.kb = Vector2.ZERO; y.pos = o + Vector2(5 + 1.0, 1.1); await wait(0.6)
		var full: float = [30, 45][l - 1]; ok(lost(y) - first > full * 0.6 and lost(y) - first <= full, "Subfolders %d: then the small ones (%.0f)" % [l, lost(y) - first])
	for l in [1, 2]:
		arm("launcher", {"office": l})
		for k in 4: fire(Vector2.from_angle(k * 1.5)); load_up(); await wait(0.8)
		ok(zones("mine").size() == 3 and (zones("mine")[0].t > 100) == (l == 2), "Out of Office %d: three mines at most" % l)
		var at: Vector2 = zones("mine")[0].pos; var z := zed(at - o, 9000); await wait(0.3); ok(lost(z) > 140 and zones("mine").size() == 2, "whoever steps on it (%.0f)" % lost(z))
	arm("launcher", {"hands": 1}); var a := zed(Vector2(5, 0), 9000); var b := zed(Vector2(5, 3.2), 9000); var boss := zed(Vector2(5, -3.2), 90000, DB.BOSS); fire(); await wait(0.6)
	ok(b.pos.distance_to(a.pos) < 1.8 and boss.pos.distance_to(o + Vector2(5, -3.2)) < 0.1, "All-Hands Meeting: everyone in, %.1f m away, not the Chief" % b.pos.distance_to(a.pos))
	await wait(0.5); ok(lost(a) > 150 * 1.25 * 0.9 and lost(b) > 100, "then it goes off (%.0f and %.0f)" % [lost(a), lost(b)])
