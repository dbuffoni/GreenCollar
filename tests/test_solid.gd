extends SceneTree
## Corpi solidi: nessuno attraversa muri o mobili, nessun colpo passa i muri. -- a|b (due gruppi di piani in parallelo)
const BODY := 0.2          # corpo rigido minimo: più dentro di così è compenetrazione visibile
var fails := 0
func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

## Quanto un cerchio entra nelle celle occupate (senza le sedie e i vasi, che si spostano).
func depth(r: Room, p: Vector2, walls_only: bool) -> float:
	var worst := 0.0
	var c := Room.cell_of(p)
	for y in range(c.y - 1, c.y + 2):
		for x in range(c.x - 1, c.x + 2):
			var q := Vector2i(x, y)
			if r.inside(q) and r.kind[r.idx(q)] == Room.FREE: continue
			if walls_only and r.inside(q) and r.kind[r.idx(q)] != Room.WALL: continue
			var n := p.clamp(Vector2(q) * Room.CELL, Vector2(q + Vector2i.ONE) * Room.CELL)
			worst = maxf(worst, BODY - n.distance_to(p) if n != p else BODY + 0.1)
	return worst

func crosses(r: Room, a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 0.1)
	for i in range(1, n):
		var c := Room.cell_of(a.lerp(b, float(i) / n))
		if r.inside(c) and r.kind[r.idx(c)] == Room.WALL: return true
	return false

func _init() -> void:
	var base := 40 if "b" in OS.get_cmdline_user_args() else 0
	var n := 0; var inwall := 0; var infurn := 0; var cross := 0; var hits := [0, 0]; var pushes := 0; var broke := [0]
	var rng := RandomNumberGenerator.new(); rng.seed = 5 + base
	for f in 4:
		var r := Room.new(); r.generate(base + f, 3)
		for e in r.entries: e.open = true
		var h := Horde.new(); h.rng.seed = f; h.setup(r, 3)
		var me := [r.start]
		h.hit_player.connect(func(_p, _d, _z):
			hits[0] += 1                                       # deve esserci almeno un morso con la via libera
			if not h.list.any(func(z): return z.struck and z.state == Horde.S.ATTACK and z.timer > 0.4 and z.pos.distance_to(me[0]) < 1.3 and not crosses(r, z.pos, me[0])): hits[1] += 1)
		h.hit_furn.connect(func(id, d):
			if r.furn.has(id):
				r.furn[id].hp -= d
				if r.furn[id].hp <= 0.0: r.remove_furn(id); h.mark_dirty(); broke[0] += 1)
		for i in 60: h.spawn(i % 5, i % r.entries.size())
		for k in 30 * 25:
			if k % 90 == 0:                                       # il giocatore cambia posto, anche a ridosso dei muri
				var w: Dictionary = r.walls[rng.randi() % r.walls.size()]
				me[0] = r.nearest_free((Vector2(r._wc(w, 1 if k % 180 else -1, rng.randi_range(w.a + 1, w.b - 2))) + Vector2(0.5, 0.5)) * Room.CELL)
			h.players = {1: me[0]}
			if k % 4 == 0 and not r.furn.is_empty():              # mobili spinti in mezzo alla folla
				var id: int = r.furn.keys()[rng.randi() % r.furn.size()]; var fu: Dictionary = r.furn[id]
				var d: Vector2i = Room.DIRS[rng.randi() % 4]
				if r.can_place(id, fu.type, fu.c + d, fu.rot, fu.toppled) and (not h.has_method("make_way") or h.call("make_way", id, fu.c + d, fu.rot, fu.toppled, Vector2(d))):
					r.set_furn(id, fu.c + d, fu.rot, fu.toppled); h.mark_dirty(); pushes += 1
			for z in h.list:
				if k % 45 == 0 and rng.randf() < 0.2: z.kb = Vector2.from_angle(rng.randf() * TAU) * 9.0
			var old := {}
			for z in h.list: old[z.id] = z.pos
			h.tick(1.0 / 30)
			for z in h.list:
				if z.entry >= 0 or not old.has(z.id) or (h.has_method("leaping") and h.call("leaping", z)): continue      # chi salta passa sopra
				n += 1
				if crosses(r, old[z.id], z.pos): cross += 1
				if depth(r, z.pos, true) > 0.03: inwall += 1
				elif depth(r, z.pos, false) > 0.03: infurn += 1
	print("       %d posizioni, %d mobili spinti, %d rotti, %d colpi" % [n, pushes, broke[0], hits[0]])
	ok(cross == 0, "nessuno attraversa un muro (%d)" % cross)
	ok(inwall == 0, "nessun corpo dentro un muro (%.2f%%)" % (100.0 * inwall / n))
	ok(infurn < n * 0.002, "nessun corpo dentro un mobile (%.2f%%)" % (100.0 * infurn / n))
	ok(hits[0] > 0 and hits[1] == 0, "nessun morso attraverso un muro (%d su %d)" % [hits[1], hits[0]])
	for t in (["cabinet", "desk", "chair"] if base == 0 else []):                  # quanto regge un mobile contro tre zombie che non hanno altra strada
		var r := Room.new(); r.w = 9; r.h = 20; r.kind.resize(180); r.kind.fill(Room.FREE); r.owner_id.resize(180); r.owner_id.fill(-1); r.reserved.resize(180); r.reserved.fill(0)
		for x in 9: if x < 3 or x > 5: r.kind[r.idx(Vector2i(x, 10))] = Room.WALL
		r.entries.append({"side": 0, "at": 4, "pos": Vector2(2.25, 0), "dir": Vector2(0, 1), "type": "door", "open": true})
		var s: Vector2i = DB.FURN[t].size
		for x in range(0, 3 if s.x == 1 else 1, s.x): r.add_furn({"id": x, "type": t, "c": Vector2i(3 + x, 10), "rot": 0, "toppled": false, "hp": float(DB.FURN[t].hp)})
		if t == "cabinet": r.add_furn({"id": 50, "type": "cabinet", "c": Vector2i(5, 9), "rot": 1, "toppled": false, "hp": float(DB.FURN[t].hp)})
		var h := Horde.new(); h.setup(r, 1)
		h.hit_furn.connect(func(id, d):
			if r.furn.has(id):
				r.furn[id].hp -= d
				if r.furn[id].hp <= 0: r.remove_furn(id); h.mark_dirty())
		for i in 3:
			var z: Horde.Z = h.spawn(0, 0); z.entry = -1; z.pos = Vector2(1.6 + i * 0.6, 3.0)
		var secs := 0.0
		while secs < 90.0 and not h.list.any(func(z): return z.pos.y > 6.2):
			h.players = {1: Vector2(2.25, 8.5)}; h.tick(1.0 / 30); secs += 1.0 / 30
		var lim: Array = {"cabinet": [15.0, 60.0], "desk": [9.0, 45.0], "chair": [0.0, 20.0]}[t]
		ok(secs >= lim[0] and secs <= lim[1], "tre zombie contro %s: passano in %.0f s" % [t, secs])
	print("RISULTATO: ", "tutto ok" if fails == 0 else "%d errori" % fails); quit(fails)
