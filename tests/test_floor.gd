extends SceneTree
## Floor phases, horde formula and spawner, quiet time, exit and "ready". Sections: -- formula|spawner|quiet|exit (none = all)
var fails := 0
var w: World
var p: Player

func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func wait(s: float) -> void:
	await create_timer(s).timeout

func at(id: String) -> float:
	return Balance.starts_at(Balance.STAGES.find_custom(func(g: Dictionary) -> bool: return g.id == id))

func siege(t: float) -> void:
	w.rpc("cl_phase", World.P.SIEGE, t, false)
	w._exit_t = 0.0
	w.leaving = -1.0
	w.horde.list.clear()
	w._spawn = -9999.0

func into_square() -> void:
	p.teleport(w.room.exit.pos + w.room.exit.dir * 0.8)

func _initialize() -> void:
	Save.off = true
	var a := OS.get_cmdline_user_args()
	if a.is_empty() or "formula" in a: t_formula()
	if a.is_empty() or a[0] != "formula":
		var m: Node = load("res://src/main.tscn").instantiate()
		root.add_child(m)
		await process_frame
		m._solo()
		await wait(0.3)
		w = m.world; w.god = true; p = w.me()
	if a.is_empty() or "spawner" in a: t_spawner()
	if a.is_empty() or "quiet" in a: await t_quiet()
	if a.is_empty() or "exit" in a: await t_exit()
	print("RESULT: ", "all ok" if fails == 0 else "%d failures" % fails)
	quit(fails)

func t_formula() -> void:
	print("phases")
	ok(Balance.BARRICADE == 45.0 and Balance.STAGES.map(func(g: Dictionary) -> float: return g.secs) == [90.0, 20.0, 60.0, 20.0, 45.0, INF], "phase lengths")
	ok(Balance.STAGES.map(func(g: Dictionary) -> bool: return g.exit) == [false, true, false, true, false, true], "work and exits alternate")
	var clock := []
	for t: float in [0.0, 89.9, 90.0, 109.9, 110.0, 169.9, 170.0, 190.0, 234.9, 235.0, 9999.0]: clock.append(Balance.stage_at(t))
	ok(clock == [0, 0, 1, 1, 2, 2, 3, 4, 4, 5, 5], "phase at each moment: %s" % [clock])
	ok(Balance.shift_secs(110.0) == 90.0 and Balance.shift_secs(190.0) == 150.0 and Balance.shift_secs(235.0) == 195.0 and Balance.shift_secs(100.0) == 90.0 and Balance.shift_secs(295.0) == 255.0, "s is 90, 150 and 195 when overtimes and open exit start")
	var q := []
	for t: float in [79.9, 80.0, 109.9, 110.0, 159.9, 160.0, 189.9, 190.0, 224.9, 225.0, 234.9, 235.0, 400.0]: q.append(Balance.quiet(t))
	ok(q == [false, true, true, false, false, true, true, false, false, true, true, false, false], "quiet: last 10 s of each shift and both windows, never once the exit is open")
	print("horde formula")
	for c: Array in [[1, 1, 0.0, 6.4], [1, 1, 90.0, 12.4], [5, 1, 90.0, 18.0], [10, 1, 195.0, 32.0], [1, 4, 0.0, 23.68], [10, 4, 90.0, 92.5]]:
		ok(is_equal_approx(Balance.arrivals(c[0], c[2], c[1]), c[3]), "floor %d, %d players, s=%d: %.1f arrivals every 10 s" % [c[0], c[1], c[2], c[3]])
	ok([Balance.alive_limit(10.0), Balance.alive_limit(37.0), Balance.alive_limit(14.0), Balance.alive_limit(19.0), Balance.alive_limit(92.5)] == [30, 111, 42, 57, 220], "alive together: three times the arrivals, 220 at most")
	ok(is_equal_approx(Balance.hp_scale(10), 2.08), "health grows 12% per floor")

## The real spawner, the zombies removed at once: only arrivals are measured, not the alive limit.
func t_spawner() -> void:
	print("spawner")
	var table := {1: [72, 70, 61, 128], 5: [117, 98, 81, 162], 10: [173, 133, 106, 204]}
	var windows := [[0.0, 80.0], [110.0, 160.0], [190.0, 225.0], [235.0, 295.0]]
	w.set_physics_process(false)
	for lvl: int in table:
		for n: int in [1, 4]:
			for k in range(2, n + 1): w.players[k] = p
			w.level = lvl; w.memo = Shift.MEMOS[0]; w.roster = [0]; w.horde.roster = w.roster
			var got := []
			var good := true
			for i in 4:
				w.arrived = 0
				w._waves.clear(); w._wave_t = 0.0; w._spawn = 0.0; w._left = 0; w._pack = 1.0
				var runs := 12
				for r in runs:
					w.phase_t = windows[i][0]
					while w.phase_t < windows[i][1]:
						w._spawner(1.0 / 30)
						w.horde.list.clear()
						w.phase_t += 1.0 / 30
				var mean := w.arrived / float(runs)
				var want: float = table[lvl][i] * Balance.team(n)
				got.append(roundi(mean))
				if absf(mean - want) > want * 0.05: good = false
			ok(good, "floor %d, %d players: %s arrivals, expected %s" % [lvl, n, got, table[lvl].map(func(x: int) -> int: return roundi(x * Balance.team(n)))])
			for k in range(2, n + 1): w.players.erase(k)
	for c: Array in [[1, 1, 90.0, 37], [5, 1, 90.0, 54], [10, 1, 90.0, 75], [1, 4, 90.0, 138], [10, 4, 90.0, 220]]:      # nobody removed: the limit holds
		for k in range(2, c[1] + 1): w.players[k] = p
		w.level = c[0]; w.phase_t = Balance.starts_at(2)
		w.horde.list.clear(); w._spawn = 400.0
		w._spawner(0.001)
		ok(absi(w.horde.list.size() - c[3]) <= 1, "floor %d, %d players: at most %d alive (expected %d)" % [c[0], c[1], w.horde.list.size(), c[3]])
		for k in range(2, c[1] + 1): w.players.erase(k)
	w.horde.list.clear()
	w.set_physics_process(true)

func t_quiet() -> void:
	print("quiet time")
	w._gate = 99; w._left = 5; w._pack = 5.0
	w.new_room(1); await wait(0.1)
	w._spawn = 3.0
	w.phase_t = 1.0
	w._spawner(0.001)
	ok(w._gate < w.room.entries.size(), "a group half arrived does not carry its entrance to the next floor")
	w.new_room(1); await wait(0.1)
	ok(w.horde.list.size() == 6 * w.room.entries.size(), "6 zombies wait outside each door")
	for from: String in ["shift", "over1", "over2"]:
		var i := Balance.STAGES.find_custom(func(g: Dictionary) -> bool: return g.id == from)
		var t := Balance.starts_at(i + 1) - Balance.QUIET
		siege(t + 0.01)
		w._spawn = 0.0
		w._door_reset()
		for k in w.room.entries.size(): w.room.entries[k].open = k % 2 == 0
		for k in w.room.entries.size():
			for j in 4: w.horde.spawn(0, k)
		var inside := w.horde.spawn(0, 0); inside.entry = -1
		var bait: Vector2 = w.room.entries[0].pos + w.room.entries[0].dir * 1.5
		for k in 24:                                     # far enough from the bait to have some way to go
			inside.pos = w.room.nearest_free(bait + Vector2.from_angle(k * 2.4) * 5.0)
			if inside.pos.distance_to(bait) > 4.0: break
		var was := inside.pos
		var before := w.arrived
		var doors := w.doors.duplicate()
		p.teleport(w.room.entries[0].pos + w.room.entries[0].dir * 1.5)      # bait right behind an open door
		var end := Balance.starts_at(i + 2) if i < 4 else Balance.starts_at(i + 1)
		var bad := 0
		var step := 1.0 / 30
		w.set_physics_process(false)
		while w.phase_t < end - 0.05:
			w.phase_t += step
			w._server_phase(step)
			w.horde.players = {1: p.pos}
			w.horde.tick(step)
			for z in w.horde.list:
				if z != inside and z.entry < 0: bad += 1
		var moved := inside.pos.distance_to(was)
		ok(w.arrived == before and bad == 0 and w.doors == doors, "end of %s: no arrivals, no door damage, nobody enters (%d s)" % [from, roundi(end - t)])
		ok(moved > 1.0, "those already inside keep coming (%.1f m)" % moved)
		w.phase_t = end + 0.02
		var came := false
		for k in 240:
			w.phase_t += step
			w._server_phase(step)
			w.horde.tick(step)
			if w.horde.list.any(func(z: Horde.Z) -> bool: return z != inside and z.entry < 0): came = true
		ok(came and w.doors != doors, "then they come in again")
		w.set_physics_process(true)
	print("ready")
	w.new_room(1); await wait(0.1)
	ok(w.phase == World.P.PREP, "barricading")
	w.players[7] = p; w._vit[7] = w._vit[1].duplicate()
	w.sv_barricaded(true); await wait(0.15)
	ok(w.phase == World.P.PREP and w.ready_set.size() == 1, "one of two ready: still barricading")
	w.players.erase(7); w._vit.erase(7); await wait(0.15)
	ok(w.phase == World.P.SIEGE and w.phase_t < 1.0 and w.stage == 0, "everyone ready: the shift starts at once")

func t_exit() -> void:
	print("exit")
	w.new_room(1); await wait(0.1)
	siege(at("exit1") - 3.0); into_square(); await wait(0.3)
	ok(not w.exit_open and not w.view.exit_square.visible and w.leaving < 0.0, "during the shift the exit is dark and closed")
	siege(at("exit1") + 0.1); await wait(0.2)
	ok(w.exit_open and w.view.exit_square.visible, "first exit: the square lights up")
	ok(w.leaving > 2.0, "countdown running")
	p.teleport(w.room.start); await wait(0.2)
	ok(w.leaving < 0.0 and w.phase == World.P.SIEGE, "stepping out resets it")
	into_square(); await wait(2.5)
	ok(w.phase == World.P.SIEGE, "not before 3 seconds")
	await wait(0.9)
	ok(w.phase == World.P.CLEAR, "after 3 seconds the team leaves")
	w.new_room(1); await wait(0.1)
	siege(at("over1") - 1.0); into_square(); await wait(1.6)
	ok(w.exit_open and w.stage == 2, "a countdown that started in time goes on after the window")
	await wait(1.9)
	ok(w.phase == World.P.CLEAR, "and lets them leave")
	w.new_room(1); await wait(0.1)
	siege(at("over1") - 0.5); p.teleport(w.room.start); await wait(0.8)
	ok(not w.exit_open and not w.view.exit_square.visible, "otherwise the square goes dark")
	print("team at the exit")
	siege(at("exit1") + 0.1); into_square()
	var mate := Player.new(); mate.pos = w.room.start
	w.players[7] = mate; w._vit[7] = {"hp": 100.0, "down": false, "bleed": 0.0, "revive": 0.0}
	await wait(0.3)
	ok(w.leaving < 0.0, "one colleague is missing: no countdown")
	mate.pos = p.pos; w._vit[7].down = true; await wait(0.3)
	ok(w.leaving < 0.0, "someone down in the square: no countdown")
	w._vit[7].down = false; await wait(0.3)
	ok(w.leaving > 0.0, "everyone standing in the square: countdown")
	w.players.erase(7); w._vit.erase(7); mate.free()
	print("CEO")
	for c: Array in [["shift", false], ["exit1", true], ["over1", false], ["exit2", true], ["over2", false], ["open", true]]:
		w.new_room(5); await wait(0.05)
		w.phase_t = Balance.BARRICADE; await wait(0.15)
		siege(at(c[0]) + 1.0)
		w._boss_z = w.horde.spawn(DB.BOSS, 0); w._boss_z.set_meta("max", w._boss_z.hp)
		into_square(); await wait(0.15)
		var shut := not w.exit_open and w.leaving < 0.0
		w.horde.damage(w._boss_z, 1e6, Vector2.RIGHT, 0.0); await wait(0.15)
		ok(shut and w.exit_open == c[1], "%s: closed while he lives, %s when he dies" % [c[0], "opens at once" if c[1] else "stays closed until the next window"])
		if not c[1]:
			w.phase_t = Balance.starts_at(w.stage + 1) + 0.01; await wait(0.1)
			ok(w.exit_open, "   and the next window is open")
