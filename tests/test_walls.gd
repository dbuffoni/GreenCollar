extends SceneTree
## Walls: shots, blasts, soot and blood leave a mark where they land, walls still stop everyone, hanging things come down.
## With a window it also photographs them: -- FOLDER
var fails := 0
var w: World
func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func settle() -> void:
	while not w.view.walls._jobs.is_empty() or not w.view.walls._dirty.is_empty():
		w.view.walls.draw_damage(20000)

func photo(folder: String, n: String, f: Dictionary, x: float, size: float) -> void:
	var p: Vector2 = f.o + f.t * x
	for l in root.find_children("*", "CanvasLayer", true, false): l.visible = false
	w.set_process(false); w.set_physics_process(false)
	w.cam.size = size
	var at := Vector3(p.x, 1.1, p.y)
	var dir := Vector3(f.n.x + f.t.x * 0.7, 1.05, f.n.y + f.t.y * 0.7).normalized()
	w.cam.look_at_from_position(at + dir * 30.0, at)
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, n])

func _initialize() -> void:
	var m: Node = load("res://src/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	Save.off = true
	seed(7)
	m._solo()
	await create_timer(0.2).timeout
	w = m.world
	var args := OS.get_cmdline_user_args()
	var v := w.view.walls
	ok(v.faces.size() >= 12 and v.hung.size() >= 12, "faces %d, things on the walls %d, layers %d" % [v.faces.size(), v.hung.size(), v.layers.size()])
	var lost := 0                                             # every face can be found from a shot in the room
	for f in v.faces:
		for k in 5:
			var x: float = f.long * (k + 0.5) / 5.0
			var p: Vector2 = f.o + f.t * x + f.n * 0.6
			if w.room.kind_at(p) != Room.FREE: continue
			var s := w.fx.surface(p, -f.n, w.room.ray(p, -f.n, 3.0))
			if s.mat == "wall" and v.face_at(s.p, s.n) != f:
				lost += 1; print("  lost ", f.o, f.t, " long ", f.long, " x ", x, " -> ", s)
	ok(lost == 0, "shots that miss the map: %d" % lost)
	for g in v.hung:
		var at: Vector2 = g.face.o + g.face.t * g.x + g.face.n * 0.25
		if w.room.kind_at(at) >= Room.HIGH: fails += 1; print("  FAIL ", g.id, " behind furniture")
	var clear := func(f: Dictionary) -> float:                # a stretch with free floor in front
		for k in range(3, int(f.long * 2.0) - 3):
			var good := true
			for a in range(-3, 4):
				for d in [0.3, 0.8, 1.4]:
					if w.room.kind_at(f.o + f.t * (k + a) * 0.5 + f.n * d) != Room.FREE: good = false
			if good: return k * 0.5
		return -1.0
	var spots := []
	for f in v.faces:
		var x: float = clear.call(f)
		if x > 0.0: spots.append([f, x])
	ok(spots.size() >= 4, "clear stretches %d" % spots.size())
	var kinds := w.room.kind.duplicate()
	var f: Dictionary = spots[0][0]; var x: float = spots[0][1]
	var n3 := Vector3(f.n.x, 0, f.n.y)
	var p2: Vector2 = f.o + f.t * x
	var before := v.depth(f, x, 1.2)
	w.fx.impact(Vector3(p2.x, 1.2, p2.y), n3, "wall"); settle()
	var one := v.depth(f, x, 1.2)
	for i in 4: w.fx.impact(Vector3(p2.x, 1.2, p2.y), n3, "wall")
	settle()
	ok(before == 0.0 and one > 0.15 and one < 0.5 and v.depth(f, x, 1.2) > 0.75, "one shot %.2f, five in the same place %.2f" % [one, v.depth(f, x, 1.2)])
	ok(v.depth(f, x + 1.5, 1.2) == 0.0, "further along the wall is intact")
	var b: Dictionary = spots[1][0]; var bx: float = spots[1][1]
	var hang := v.hung.size()
	v._hang(b, bx + 0.3, "synergy")
	var q: Vector2 = b.o + b.t * bx + b.n * 0.5
	var t0 := Time.get_ticks_usec(); w.fx.boom(Vector3(q.x, 0.4, q.y), 1.0); var t1 := Time.get_ticks_usec() - t0; settle()
	ok(v.depth(b, bx, 0.9) > 0.6, "blast close to the wall: %.2f, %d us" % [v.depth(b, bx, 0.9), t1])
	ok(v.hung.size() <= hang, "the poster came down")
	ok(kinds == w.room.kind, "the walls still stop everyone")
	v.scorch(b.o + b.t * (bx + 1.2), b.n, 1.2, 0.6, 0.5); v.blood(Vector3(p2.x, 1.3, p2.y) + Vector3(f.t.x, 0, f.t.y) * 0.9, f.n, 0.3); settle()
	ok(v.layers[f.layer][v._index(f, x + 0.9, 1.3) + 2] > 100, "blood stays on the wall")
	if not args.is_empty():
		var dir := args[0]
		for i in 14:
			var o := x + randf_range(-1.3, 1.3); var y := randf_range(0.95, 1.6)
			w.fx.impact(Vector3(f.o.x + f.t.x * o, y, f.o.y + f.t.y * o), n3, "wall")
		settle()
		await create_timer(2.5).timeout
		await photo(dir, "shots", f, x, 3.4)
		await photo(dir, "blast", b, bx, 4.4)
		for i in w.room.rooms.size():
			for s in spots:
				if w.room.room_at(s[0].o + s[0].t * s[1] + s[0].n * 0.3) == i:
					await photo(dir, "room%d" % i, s[0], s[1], 6.0); print("room ", i, " ", DB.THEMES[w.room.themes[i]].name); break
	w.new_room(2)                                             # the next floor starts intact
	await process_frame
	ok(w.fx.walls == w.view.walls and w.view.walls != v and w.view.walls.layers.all(func(l: PackedByteArray) -> bool: return l.count(0) == l.size()), "new floor, new walls")
	print("RESULT: walls ", "ok" if fails == 0 else "FAILED %d" % fails)
	quit(1 if fails else 0)
