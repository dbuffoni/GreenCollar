extends SceneTree
## Rate of fire: trigger held for 3 s for every weapon (rapid clicks for single-shot ones). And the strength of melee.
var fails := 0
func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func _initialize() -> void:
	var m: Node = load("res://src/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	Save.off = true
	m._solo()
	await create_timer(0.2).timeout
	var w: World = m.world
	var p: Player = w.me()
	p.set_process(false)
	w.set_physics_process(false)
	var by := {}
	var dps := {}
	for i in DB.WEAPONS.size():
		var d: Dictionary = DB.WEAPONS[i]
		p.weapon = i; p.ammo[i] = [d.mag, 0]; p.reloading = 0.0; p.cooldown = 0.0; p._burst = 0; p._spin = 0.0
		var times: Array[float] = []
		for k in 360:                                      # 120 steps per second
			p.cooldown -= 1.0 / 120.0
			var before: int = p.ammo[i][0]
			p._shoot({"fire": true, "fire_just": true, "reload": false})
			if p.ammo[i][0] < before: times.append(k / 120.0)
		by[d.id] = times
		var n := times.filter(func(t: float) -> bool: return t < 2.0).size()
		dps[d.id] = n * d.dmg * d.pellets / 2.0
		print("       %-13s %4.1f shots/s   %4.0f damage/s if they all hit" % [d.id, n / 2.0, dps[d.id]])
	var gap := func(id: String, k: int) -> float: return by[id][k + 1] - by[id][k]
	ok(gap.call("rifle", 0) < 0.1 and gap.call("rifle", 1) < 0.1 and gap.call("rifle", 2) > 0.3, "assault rifle: bursts of three")
	ok(gap.call("lmg", 0) > gap.call("lmg", 25) * 2.0, "machine gun: starts slow and spins up")
	ok(by.smg.size() == 45 and by.smg[-1] < 2.4, "submachine gun: 20 shots per second")
	ok(gap.call("dbarrel", 0) < 0.15, "double-barrel: two barrels almost together")
	for id in w.room.furn.keys(): w.cl_furn_gone(id)
	var bat := DB.WEAPONS.find_custom(func(d: Dictionary) -> bool: return d.id == "bat")
	p.pos = w.room.nearest_free(w.room.start)
	w.horde.hp_scale = 1.0 + 0.12 * 5
	var ring := func(type: int) -> Array:
		w.horde.list.clear()
		var out := []
		for k in 5:
			var z := w.horde.spawn(type, 0); z.entry = -1
			z.pos = p.pos + Vector2.RIGHT.rotated((k - 2) * 0.12) * 0.9
			out.append(z)
		return out
	w.backpack.bags[1] = [Backpack.item("weapon", bat, 20), [], []]
	var n: int = w.backpack.bags[1][0][3]
	ring.call(0)
	w.sv_fire(bat, p.pos, PackedVector2Array([Vector2.RIGHT]), n)
	ok(w.horde.list.is_empty(), "bat: one swing floors five walkers on floor 6")
	w._homers.clear()
	var brute: Horde.Z = ring.call(3)[2]
	var hp: Array[float] = [brute.hp]
	for k in 3:
		brute.pos = p.pos + Vector2(0.9, 0)
		w.sv_fire(bat, p.pos, PackedVector2Array([Vector2.RIGHT]), n)
		hp.append(brute.hp)
	ok(is_equal_approx(hp[2] - hp[3], 2.0 * (hp[0] - hp[1])), "bat: the third hit in a row is a home run")
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	quit(fails)
