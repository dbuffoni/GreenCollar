extends SceneTree
## Andature: varietà, pseudo-casualità ripetibile, accordo fra passo e animazione, arrivi a ondate.
var fails := 0
func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func _initialize() -> void:
	var bad := []
	for b: String in Catalog.bodies():
		var h: HordeBody = load("res://assets/characters/staff/%s.res" % b)
		for c: String in Gait.SPEED:
			if not h.clips.has(c): bad.append(b + "/" + c)
			elif h.clips[c][3] > 0.0 and absf(h.clips[c][3] / Gait.SPEED[c] - 1.0) > 0.12: bad.append("%s/%s %.2f" % [b, c, h.clips[c][3]])
	ok(bad.is_empty(), "%d andature comuni su tutti i corpi, velocità dichiarata uguale a quella vera %s" % [Gait.SPEED.size(), bad])
	var line := ""
	var means := []
	for lvl in [1, 5, 10]:
		var sum := 0.0; var slow := 0; var fast := 0; var used := {}; var off := 0
		for id in 4000:
			var n := id % 7
			var s := Gait.speed(0, id, lvl, 3) * Gait.mood(0, id, lvl, 3, n)
			var c := Gait.clips(0, id, lvl, 3, n, false)
			used[c[0]] = 1
			var r: float = s / Gait.SPEED[c[0]]
			if r < 0.68 or r > 1.5: off += 1
			sum += s; slow += int(s < 0.8); fast += int(s > 2.0)
		means.append(sum / 4000)
		line += "piano %d: %.2f m/s, lenti %d%%, di corsa %d%%, %d andature, fuori passo %d; " % [lvl, sum / 4000, slow / 40, fast / 40, used.size(), off]
		if used.size() < 12 or off > 40 or slow < 300 or fast < 100: bad.append(lvl)
	ok(bad.is_empty() and means[0] < 1.5 and means[2] > means[0] and means[2] < 1.8, line)
	var same := 0; var other := 0
	for id in 500:
		same += int(Gait.clips(0, id, 4, 11, 2, false) == Gait.clips(0, id, 4, 11, 2, false))
		other += int(Gait.clips(0, id, 4, 11, 2, false)[0] != Gait.clips(0, id, 4, 12, 2, false)[0])
	ok(same == 500 and other > 300, "stesso seme, stessa orda; seme diverso, orda diversa (%d su 500 cambiano)" % other)
	var m: Node = load("res://src/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	Save.off = true
	m._solo()
	await create_timer(0.2).timeout
	var w: World = m.world
	w.god = true
	w.cl_phase(World.P.SIEGE, 0.0, false)
	w.horde.list.clear(); w.hview.clear()
	var into := []
	var gates := []
	var was := 0
	for k in 40:                                         # tre minuti e venti di arrivi, a blocchi di 5 s, sempre allo stesso punto dell'assedio
		for i in 50:
			w.phase_t = 60.0
			w._spawner(0.1)
		into.append(w.horde.list.size())
		gates.append_array(w.horde.list.map(func(z: Horde.Z) -> int: return z.entry))
		w.horde.list.clear()
	var tot: int = into.reduce(func(a: int, b: int) -> int: return a + b)
	var want := 20.0 * Balance.arrivals(1, 60.0, 1)
	into.sort()
	for i in range(1, gates.size()): was += int(gates[i] == gates[i - 1])
	ok(absf(tot / want - 1.0) < 0.25, "average rate follows the formula: %d arrivals, expected %d" % [tot, want])
	ok(into[-1] >= maxi(4, into[0] * 3) and was > gates.size() * 0.5, "a ondate (da %d a %d ogni 5 s) e a gruppetti (%d%% dallo stesso ingresso del precedente)" % [into[0], into[-1], 100 * was / gates.size()])
	w._spawn = -9999.0
	for z in 60: w.horde.spawn(0, z % w.room.entries.size()).entry = -1
	for z in w.horde.list: z.pos = w.room.nearest_free(Vector2(w.horde.rng.randf_range(1, 17), w.horde.rng.randf_range(1, 12))); z.state = Horde.S.CHASE
	var seen := {}; var changed := 0; var first := {}; var apart := 0
	for k in 60:
		await create_timer(0.1).timeout
		for id: int in w.hview.items:
			var v: HordeView.V = w.hview.items[id]
			seen[v.clip] = 1
			if first.get(id, v.move) != v.move: changed += 1
			first[id] = v.move
			var z: Horde.Z = w.horde.list.filter(func(q: Horde.Z) -> bool: return q.id == id).front() if k == 59 else null
			if z and z.turn == v.turn and absf(z.speed * z.mood - v.usual) > 0.01: apart += 1
	ok(apart == 0, "server e schermo d'accordo sul passo di ognuno")
	ok(seen.keys().filter(func(c: String) -> bool: return Gait.SPEED.has(c)).size() >= 9 and changed > 10, "in partita: %d animazioni insieme, %d cambi d'andatura in 6 s" % [seen.size(), changed])
	print("RISULTATO: ", "tutto ok" if fails == 0 else "%d errori" % fails)
	Sfx.silence()
	await create_timer(0.2).timeout
	quit(fails)
