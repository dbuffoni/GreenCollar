extends SceneTree
## Closed doors while the team barricades: whoever waits outside hits them without ever going through. Headless.
var fails := 0

func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what)
	if not c: fails += 1

## Vertices of the body as the shader draws them: how far [past the leaves, into the frame] they go, in metres. e: the entrance.
var _mesh := {}
func depth(w: World, v: HordeView.V, e: Dictionary) -> Array:
	if not _mesh.has(v.body):
		var a: Array = v.body.shadow.multimesh.mesh.surface_get_arrays(0)
		_mesh[v.body] = [a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_CUSTOM0], a[Mesh.ARRAY_CUSTOM1]]
	var m: Array = _mesh[v.body]
	var at: float = w.hview._frame(v)
	var bones: Array[Transform3D] = []
	for b in v.body.pose.get_width() / 3:
		var q: Array[Color] = []
		for r in 3:
			var c: Color = v.body.pose.get_pixel(b * 3 + r, int(at)).lerp(v.body.pose.get_pixel(b * 3 + r, int(at) + 1), fposmod(at, 1.0))
			q.append(c.lerp(v.body.pose.get_pixel(b * 3 + r, int(v.prev)), v.blend) if v.blend > 0.01 else c)
		bones.append(Transform3D(Vector3(q[0].r, q[1].r, q[2].r), Vector3(q[0].g, q[1].g, q[2].g), Vector3(q[0].b, q[1].b, q[2].b), Vector3(q[0].a, q[1].a, q[2].a)))
	var turn: Basis = Basis(Vector3.UP, v.yaw) * (DB.ZOMBIES[v.type].scale * v.size)
	var o: Vector2 = v.pos - Vector2(sin(v.yaw), cos(v.yaw)) * v.back - e.pos
	var out := [-9.0, -9.0]
	for i in range(0, m[0].size(), 2):
		var p := Vector3.ZERO
		var sum := 0.0
		for j in 4:
			var k: float = m[2][i * 4 + j]
			if k > 0.0:
				p += bones[int(m[1][i * 4 + j] + 0.5)] * m[0][i] * k
				sum += k
		p = turn * (p / sum)
		var r: Vector2 = o + Vector2(p.x, p.z)
		var side: float = absf(r.cross(e.dir))
		if side < 0.95:
			var f := 0 if side < 0.75 else 1
			out[f] = maxf(out[f], r.dot(e.dir) + HordeView.DOOR_HALF + HordeView.JAMB * f)
	return out

func _initialize() -> void:
	Save.off = true
	seed(4)
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main); await process_frame
	main._solo()
	for i in 10: await process_frame
	var w: World = main.world
	w.god = true
	w.me().bot = null
	for lvl: int in [1, 4]:
		w.new_room(lvl)
		await process_frame
		var worst := -9.0
		var who := ""
		var hits := 0
		var waits := 0
		var touch := 0
		for f in 60 * 14:
			await process_frame
			for v in w.hview.items.values():
				if v.state != Horde.S.BANG or f < 5: continue
				var e: Dictionary = w.room.entries[0]
				for q in w.room.entries:
					if v.pos.distance_to(q.pos) < v.pos.distance_to(e.pos): e = q
				if (f + v.type) % 5 or (v.pos - e.pos).dot(e.dir) < -1.6: continue
				var far := depth(w, v, e)
				for k in 2:
					if far[k] > worst:
						worst = far[k]; who = "%s %s%s" % [DB.ZOMBIES[v.type].id, v.clip, ", in the frame" if k else ""]
				if v.clip in HordeView.SMASH:
					hits += 1
					if maxf(far[0], far[1]) > -0.35: touch += 1
				elif v.clip == "idle":
					waits += 1
		ok(worst < 0.025, "floor %d: not even a finger goes through a closed door (at most %.0f cm, %s)" % [lvl, maxf(worst, 0.0) * 100.0, who])
		ok(hits > 80 and waits > 80 and touch > hits * 0.7, "floor %d: and hits do reach it (%d%%)" % [lvl, 100 * touch / maxi(hits, 1)])
		var worn: Array = w.view.entry_nodes.filter(func(n: Dictionary) -> bool: return n.wear > 0.05)
		ok(not worn.is_empty() and w.view.entry_nodes[-1].wear == 0.0, "floor %d: the glass suffers, but not on the exit" % lvl)
	var door: Dictionary = w.view.entry_nodes[0]
	Sfx.count.clear()
	var seen := [door.glass[0].stage]
	for i in 200:
		w.view.batter(0, 0.01, w.fx)
		if door.glass[0].stage != seen[-1]: seen.append(door.glass[0].stage)
	ok(seen[-1] == RoomView.WEAR.size() - 1 and door.glass[1].stage == seen[-1], "the glass goes one stage at a time until it is gone %s" % [seen])
	ok(Sfx.count.get("glass_break", 0) > 0, "and it is heard")
	var fresh: Dictionary = w.view.entry_nodes[1]
	w.cl_open(1)
	ok(fresh.glass.all(func(g: Dictionary) -> bool: return g.stage == RoomView.WEAR.size() - 1), "a door that falls takes its glass with it")
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	main.queue_free()
	await process_frame
	quit(fails)
