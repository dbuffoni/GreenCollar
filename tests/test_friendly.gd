extends SceneTree
## Friendly fire: every weapon against a colleague, the limits, what does not hurt, and the red line that warns about it.
var fails := 0
var w: World
var p: Player
var m: Player
var o: Vector2

func ok(c: bool, t: String) -> void:
	print(("  ok   " if c else "  FAIL ") + t)
	if not c: fails += 1

func lost() -> float:
	return 100.0 - w._vit[2].hp

func reset() -> void:
	w.horde.list.clear(); w.zones.clear(); w.bombs.clear()
	for q: int in [1, 2]: w._vit[q].hp = 100.0; w._vit[q].down = false; w.players[q].down = false
	p.teleport(o); m.teleport(o + Vector2(1.2, 0))
	for t in w.traps.keys(): w.cl_trap_fire(t, true, Vector2.ZERO)

func zed(at: Vector2) -> Horde.Z:
	var z := w.horde.spawn(0, 0); z.pos = at; z.entry = -1; z.hp = 9000.0; z.max_hp = 9000.0; z.stun = 99.0; z.state = Horde.S.STUN
	return z

func fire(id: String) -> void:
	var i := DB.weapon(id)
	var d := DB.WEAPONS[i]
	if d.has("rank"): w.arsenal.kit[1] = {"main": i, "ammo": [5, 0]}
	elif d.has("melee"): w.backpack.bags[1] = [Backpack.item("weapon", i, 20), [], []]
	var dirs := PackedVector2Array()
	for k in d.pellets: dirs.append(Vector2(1, 0))
	w.sv_fire(i, o, dirs, w.backpack.bags[1][0][3] if d.has("melee") else 0)

func _initialize() -> void:
	seed(4)
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._solo()
	await create_timer(0.3).timeout
	w = main.world; p = w.me(); p.set_process(false)
	w.cl_spawn(2, 1, [], 1); m = w.players[2]; m.set_process(false)
	for id in w.room.furn.keys(): w.cl_furn_gone(id)
	w.rpc("cl_phase", World.P.SIEGE, 1.0, false); w._spawn = -9999.0
	o = Vector2(w.room.rooms[0].get_center()) * Room.CELL
	print("weapons")
	for c: Array in [["revolver", 5.0], ["pistol", 2.3], ["smg", 1.0], ["shotgun", 15.0], ["dbarrel", 15.0], ["rifle", 3.5], ["sniper", 15.0], ["crossbow", 15.0], ["nailgun", 1.7], ["lmg", 2.3],
			["bat", 15.0], ["axe", 15.0], ["flamer", 6.0 * DB.WEAPONS[DB.weapon("flamer")].rate], ["extinguisher", 0.0]]:
		reset()
		var z := zed(o + Vector2(1.9, 0))
		var at := m.pos
		fire(c[0])
		var want: float = c[1] if c[0] != "revolver" else minf(DB.WEAPONS[0].dmg * 0.1, 15.0)
		ok(absf(lost() - want) < 0.01 and z.hp < 9000.0 and m.pos == at, "%s: %.2f, the zombie behind is hit, nobody is pushed" % [c[0], lost()])
	reset()
	zed(o + Vector2(2.4, 0)); fire("tesla")
	ok(absf(lost() - 2.7) < 0.01 and w._vit[1].hp == 100.0, "shock gun: %.1f to whoever stands in between, nothing to the shooter" % lost())
	reset()
	var front := zed(o + Vector2(0.7, 0)); fire("pistol")
	ok(front.hp < 9000.0 and lost() == 0.0, "a zombie in front of the colleague takes the bullet")
	reset()
	m.teleport(o + Vector2(0, 1.2)); zed(o + Vector2(2, 0)); fire("sniper"); fire("flamer"); fire("axe")
	ok(lost() == 0.0, "nothing to whoever stands beside")
	print("explosions")
	reset()
	zed(o + Vector2(1.6, 0)); fire("launcher")
	await create_timer(0.5).timeout
	ok(lost() > 25.0 and lost() <= 35.0 and w._vit[1].hp < 100.0 and w._vit[1].hp >= 65.0, "grenade: %.0f to the colleague, %.0f to the shooter" % [lost(), 100 - w._vit[1].hp])
	reset()
	w._put_trap(1, 1, Room.cell_of(o + Vector2(1.2, 0)), 0)
	for t in w.traps.values(): t.cd = 0.0
	var on := zed(o + Vector2(1.2, 0.1))
	await create_timer(0.3).timeout
	ok(on.hp < 9000.0 and lost() == 0.0, "traps do not hurt players")
	print("rules")
	reset()
	p.perks = {}
	for i in Perks.LIST.size():
		if Perks.LIST[i].get("mod", {}).has("dmg") or Perks.LIST[i].get("mod", {}).has("crit"): p.perks[i] = 5
	fire("pistol")
	ok(absf(lost() - 2.3) < 0.01, "damage cards do not count")
	p.perks = {}
	for i in Perks.LIST.size():
		if Perks.LIST[i].get("mod", {}).has("thorns"): m.perks[i] = 1
	reset()
	fire("sniper"); await process_frame
	ok(m.stat("thorns") > 0.0 and w._vit[1].hp == 100.0, "Formal Complaint only answers bites")
	reset()
	w._vit[2].down = true; m.down = true; w._vit[2].hp = 0.0
	var was: Dictionary = w._vit[2].duplicate()
	fire("sniper"); fire("axe")
	ok(str(was) == str(w._vit[2]), "whoever is down is left alone")
	print("warning")
	reset()
	p.weapon = 0; p.aim_yaw = PI / 2
	p._warn()
	ok(p.in_the_way() == [2] and p.line.visible, "red line with a colleague in the way")
	p.aim_yaw = -PI / 2; p._warn()
	ok(p.in_the_way().is_empty() and not p.line.visible, "none when aiming elsewhere")
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	quit(fails)
