extends SceneTree
## Feet while moving furniture: a foot on the floor must stay where it is, whatever the furniture, the direction and the character. Headless.
## -- [hero=P02] [desk chair ...]     Prints, for each way, how fast the planted foot slides compared with the body (0% = no skating).
const WAYS := {"push": Vector2(1, 0), "pull": Vector2(-1, 0), "left": Vector2(0, -1), "right": Vector2(0, 1), "slant": Vector2(1, 1)}
const MOST := 0.12

func _initialize() -> void:
	Save.off = true
	seed(4)
	var who := ""
	var types: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("hero="): who = a.substr(5)
		else: types.append(a)
	if types.is_empty(): types = DB.FURN.keys()
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main); await process_frame
	if who != "": main.hero = who
	main._solo()
	for i in 10: await process_frame
	var w: World = main.world
	var p := w.me()
	w.god = true; p.bot = null
	for id in w.items.keys(): w.cl_item_gone(id)
	w.room.walls.clear()
	for i in w.room.kind.size():                              # one big empty hall
		w.room.kind[i] = Room.FREE; w.room.reserved[i] = 0; w.room.owner_id[i] = -1
	var sk: Skeleton3D = p._model.find_children("*", "Skeleton3D", true, false)[0]
	var feet := [sk.find_bone("LeftToeBase"), sk.find_bone("RightToeBase")]
	var at := [Vector3.ZERO, Vector3.ZERO]
	var seen := [0]
	sk.skeleton_updated.connect(func() -> void:
		seen[0] += 1
		for i in 2: at[i] = sk.global_transform * sk.get_bone_global_pose(feet[i]).origin)
	var fails := 0
	for type: String in types:
		var line := ""
		for way: String in WAYS:
			p.grab = -1
			for id in w.room.furn.keys(): w.cl_furn_gone(id)
			w._busy.clear(); w.until.clear(); w.phase_t = 0.0          # the siege never starts
			w.cl_furn_new({"id": 900, "type": type, "c": Vector2i(w.room.w / 2 - 2, w.room.h / 2 - 2), "rot": 0, "toppled": false, "hp": 100.0})
			var a := w.room.area_of(w.room.furn[900])
			p.teleport(Vector2(a.position.x - 0.35, a.get_center().y))
			await process_frame
			if not p._take(900):
				line += "  %s CANNOT GRAB" % way; fails += 1; continue
			for i in 25: await process_frame
			var track: Array = []
			for i in 70:
				p._push(WAYS[way].normalized()); await process_frame
				if i > 12: track.append([at[0], at[1], p.pos, get_root().get_process_delta_time()])
			var slid := 0.0; var gone := 0.0; var low := [9.0, 9.0]; var n := 0
			for t: Array in track:
				for i in 2: low[i] = minf(low[i], t[i].y)
			for k in range(1, track.size()):
				gone += track[k][2].distance_to(track[k - 1][2])
				for i in 2:
					if track[k][i].y < low[i] + 0.008 and track[k - 1][i].y < low[i] + 0.008:
						slid += Vector2(track[k][i].x - track[k - 1][i].x, track[k][i].z - track[k - 1][i].z).length(); n += 1
			var body := gone / (track.size() - 1)
			var r := slid / maxf(n, 1.0) / maxf(body, 0.0001)
			var ok: bool = r <= MOST and n > track.size() * 0.4 and gone > 0.5
			if not ok: fails += 1
			line += "  %s %3d%%%s" % [way, roundi(r * 100), "" if ok else "!"]
		print("%-5s %-10s%s   clip %.2f m/s, body %.2f m/s" % [who, type, line, p._clip_speed.get(p._haul(), 0.0), 0.5 / DB.FURN[type].push])
	print("RESULT: ", "all ok" if fails == 0 else "%d ways in which the feet skate" % fails)
	main.queue_free()
	await process_frame
	quit(fails)
