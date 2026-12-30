extends SceneTree
## Test without graphics: $GODOT --headless --path . -s res://tests/test_sim.gd
var fails := 0

func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func empty(ww := 30, hh := 20) -> Room:
	var r := Room.new()
	r.w = ww; r.h = hh
	r.kind.resize(ww * hh); r.reserved.resize(ww * hh); r.owner_id.resize(ww * hh); r.owner_id.fill(-1)
	r.entries = [{"side": 3, "at": 10, "pos": Vector2(0, 5.25), "dir": Vector2(1, 0), "type": "door", "open": true}]
	r.exit = {"side": 1, "at": 10, "pos": Vector2(15, 5.25), "dir": Vector2(-1, 0), "type": "exit", "open": false}
	return r

func put(r: Room, id: int, t: String, c: Vector2i, rot := 0) -> void:
	r.add_furn({"id": id, "type": t, "c": c, "rot": rot, "toppled": false, "hp": float(DB.FURN[t].hp)})

## Independent sections, can run in parallel: -- rooms|logic|perf (no argument = all)
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.is_empty() or "rooms1" in a: t_rooms(0)
	if a.is_empty() or "rooms2" in a: t_rooms(150)
	if a.is_empty() or "logic" in a: t_logic()
	if a.is_empty() or "perks" in a: t_perks()
	if a.is_empty() or "chaos" in a: t_chaos()
	if a.is_empty() or "perf" in a: t_perf()
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	quit(fails)

func t_rooms(from: int) -> void:
	print("rooms")
	var bad := 0
	var t0 := Time.get_ticks_msec()
	var counts := {}
	for s in range(from, from + 150):
		var a := Room.new(); a.generate(s, 1 + s % 8)
		if not a._playable(): bad += 1
		counts[a.rooms.size()] = counts.get(a.rooms.size(), 0) + 1
		if s < from + 15:
			var b := Room.new(); b.generate(s, 1 + s % 8)
			if a.kind != b.kind or str(a.items) != str(b.items) or str(a.entries) != str(b.entries): bad += 1
	ok(bad == 0, "150 playable, deterministic floors, rooms: %s (%d ms)" % [counts, Time.get_ticks_msec() - t0])

func t_logic() -> void:
	print("furniture")
	var r := empty()
	put(r, 1, "cabinet", Vector2i(10, 8))
	put(r, 2, "desk", Vector2i(14, 8))
	ok(not r.can_place(1, "cabinet", Vector2i(13, 8), 0, false), "no overlaps")
	ok(r.can_place(1, "cabinet", Vector2i(11, 8), 0, false), "move by one cell")
	var tr := r.topple_result(1, Vector2(5.5, 2.0))
	ok(tr.get("rot") == 0, "topples away from the pusher")
	r.set_furn(1, tr.c, tr.rot, true)
	ok(r.kind[r.idx(Vector2i(10, 11))] == Room.LOW, "toppled it becomes low and long")
	r.remove_furn(1); r.remove_furn(2)
	ok(r.kind.count(0) == r.w * r.h, "the grid is free again")

	print("paths")
	for y in 20:                                   # wall of cabinets with a gap at the bottom
		if y < 18 and y % 2 == 0: put(r, 100 + y, "cabinet", Vector2i(12, y), 1)
	r.compute_flow([Vector2i(25, 3)])
	var c := r.idx(Vector2i(3, 3)); var broke := false
	while r.next[c] >= 0:
		c = r.next[c]
		if r.kind[c] == Room.HIGH: broke = true
	ok(not broke and c == r.idx(Vector2i(25, 3)), "with a gap they go around the barrier")
	put(r, 200, "cabinet", Vector2i(12, 18), 1)
	r.compute_flow([Vector2i(25, 3)])
	c = r.idx(Vector2i(3, 3)); broke = false
	while r.next[c] >= 0:
		c = r.next[c]
		if r.kind[c] == Room.HIGH: broke = true
	ok(broke, "if everything is closed they break through")
	ok(r.ray(Vector2(3, 5), Vector2(1, 0), 14.0) < 3.4, "tall furniture stops shots")

	var walled := Room.new(); walled.generate(3, 1)
	var wall := walled.kind.find(Room.WALL)
	walled.compute_flow([Vector2i(wall % walled.w, wall / walled.w)])
	ok(wall >= 0 and walled.dist[wall] == 0, "a target on the edge of a wall does not stop the paths")

	print("horde")
	var h := Horde.new(); h.rng.seed = 1; h.setup(r, 1)
	h.players = {1: Vector2(12.6, 1.6)}
	var hits := [0]
	h.hit_player.connect(func(_p, _d, _z): hits[0] += 1)
	h.hit_furn.connect(func(id, d):
		if r.furn.has(id):
			r.furn[id].hp -= d
			if r.furn[id].hp <= 0.0: r.remove_furn(id); h.mark_dirty())
	for i in 40: h.spawn(i % 2, 0)
	var bad_pos := 0
	var arrive := -1.0
	for k in 30 * 60:
		h.tick(1.0 / 30)
		for z in h.list:
			if z.entry < 0 and r.kind_at(z.pos) == Room.HIGH: bad_pos += 1
		if hits[0] > 0 and arrive < 0: arrive = k / 30.0
	ok(arrive > 0, "they break through and reach the player in %.1f s" % arrive)
	ok(bad_pos == 0, "never inside walls or tall furniture")
	ok(h.list.all(func(z): return z.entry < 0), "nobody stuck at the entrance")
	var free := empty()
	h.setup(free, 1); h.players = {1: Vector2(14, 5.2)}
	for i in 5:
		var z := h.spawn(0, 0); z.entry = -1; z.pos = Vector2(4 + i * 0.6, 5.25)
	var res := h.shoot(Vector2(2, 5.25), Vector2(1, 0), DB.WEAPONS[3])
	ok(res.hits == 3, "the assault rifle goes through 3 zombies")

## Disorder: walkers on open ground. Before the changes they marched aligned and at the same pace.
func t_perks() -> void:
	print("reward cards")
	var h := Horde.new(); h.rng.seed = 2
	var name_of := func(i: int) -> String: return DB.ZOMBIES[i].id
	var real := func(a: Array) -> Array: return a.filter(func(i: int) -> bool: return DB.ZOMBIES[i].id != "crawler")
	ok(real.call(Shift.roster(5, 1)).map(name_of) == ["clerk", "junior"], "floor 1: only clerks and juniors")
	var wrong := 0; var met := {}; var same := 0; var share := []
	for lvl in range(1, DB.LAST_FLOOR + 1):
		var born := DB.ZOMBIES.filter(func(d: Dictionary) -> bool: return d.lvl == lvl and not d.id in ["clerk", "crawler"])
		if born.size() != (1 if lvl <= 8 else 0): wrong += 1
		var spec := 0
		var first := {}
		for s in 200:
			var on := Shift.roster(s, lvl)
			if on != Shift.roster(s, lvl) or on.has(DB.BOSS) or not on.has(0): wrong += 1
			if on.size() != real.call(on).size() + int(lvl > 1): wrong += 1
			if real.call(on).size() != 2 + lvl / 2: wrong += 1
			if on.any(func(i: int) -> bool: return DB.ZOMBIES[i].lvl > lvl): wrong += 1
			if born.any(func(d: Dictionary) -> bool: return not on.has(DB.ZOMBIES.find(d))): wrong += 1
			if Shift.memo(s, lvl).id == "promo" and not on.map(name_of).has("janitor"): wrong += 1
			first[str(on)] = 1
			h.roster = on
			for k in 20:
				var z := h.pick_type(lvl, 60)
				if not on.has(z): wrong += 1
				if z != 0: spec += 1
				met[z] = 1
		if lvl >= 4 and first.size() < 3: same += 1
		share.append(spec / 40.0)
	ok(wrong == 0, "one new type per floor, always present at its debut; the others in rotation (%d errors)" % wrong)
	ok(same == 0, "from floor 4 the team changes from one night to the next")
	ok(met.size() == DB.ZOMBIES.size() - 1, "every type appears, the CEO only as a boss")
	ok(share[0] < 30.0 and share[-1] > share[0] * 1.6 and share[-1] < 70.0, "specials grow with the floors: %s %%" % [share])

func t_chaos() -> void:
	print("disorder")
	var r := empty(60, 40)
	var h := Horde.new(); h.rng.seed = 3; h.setup(r, 1); h.players = {1: Vector2(29, 10)}
	for i in 40:
		var z := h.spawn(0, 0); z.entry = -1; z.pos = Vector2(1 + i % 5 * 0.7, 6 + i / 5 * 0.9)
	var from := h.list.map(func(z): return z.pos.x)
	var align := 0.0; var cv := 0.0; var n := 0
	for k in 240:
		var old := h.list.map(func(z): return z.pos)
		h.tick(1.0 / 30)
		if k < 60: continue
		var sum := Vector2.ZERO; var sp := []; var mean := 0.0
		for i in h.list.size():
			var v: Vector2 = (h.list[i].pos - old[i]) * 30.0
			sum += v.normalized(); sp.append(v.length()); mean += v.length()
		mean /= sp.size()
		var vr := 0.0
		for x in sp: vr += (x - mean) * (x - mean)
		align += sum.length() / sp.size(); cv += sqrt(vr / sp.size()) / mean; n += 1
	ok(align / n < 0.93, "varied directions: alignment %.2f (1 = marching)" % (align / n))
	ok(cv / n > 0.35, "varied speeds: variation %.0f%%" % (cv / n * 100))
	var made := range(h.list.size()).map(func(i): return (h.list[i].pos.x - from[i]) / (h.list[i].speed * 8.0))      # distance covered, relative to each one's pace
	var all_in: float = made.reduce(func(a, b): return a + b) / made.size()
	ok(made.min() > 0.2 and all_in > 0.6, "they still move towards the player, each at its own pace (on average %.0f%%, the worst %.0f%%)" % [all_in * 100, made.min() * 100])

func t_perf() -> void:
	print("CPU performance")
	var h := Horde.new(); h.rng.seed = 1
	var big := Room.new(); big.generate(5, 3)
	for e in big.entries: e.open = true
	h.setup(big, 1); h.players = {1: Vector2(big.w, big.h) * 0.25}
	var t0 := 0
	for n in [150, Balance.MAX_ALIVE]:
		while h.list.size() < n: h.spawn(h.list.size() % 2, h.list.size() % big.entries.size())
		for k in 200: h.tick(1.0 / 30)
		t0 = Time.get_ticks_usec()
		for k in 200: h.tick(1.0 / 30)
		var ms := (Time.get_ticks_usec() - t0) / 200000.0
		ok(ms < 10.0, "%d zombies: %.2f ms per tick (30 per second)" % [n, ms])
	t0 = Time.get_ticks_usec()
	for k in 50: big.compute_flow([Vector2i(10, 10)])
	print("       path field: %.2f ms" % ((Time.get_ticks_usec() - t0) / 50000.0))
