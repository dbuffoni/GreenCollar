extends SceneTree
## Closed doors while the team barricades: whoever waits outside hits them without ever going through. Headless.
var fails := 0

func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what)
	if not c: fails += 1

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
		var touch := 0
		for f in 60 * 14:
			await process_frame
			for v in w.hview.items.values():
				if v.state != Horde.S.BANG or f < 5: continue
				var e: Dictionary = w.room.entries[0]
				for q in w.room.entries:
					if v.pos.distance_to(q.pos) < v.pos.distance_to(e.pos): e = q
				var c: Array = v.body.clips[v.clip]
				if c.size() <= 5: continue
				var tip: float = (v.pos - e.pos).dot(e.dir) - v.back + c[4] * DB.ZOMBIES[v.type].scale * v.size + HordeView.DOOR_HALF      # past the outer face of the leaves
				if tip > worst:
					worst = tip; who = "%s %s" % [DB.ZOMBIES[v.type].id, v.clip]
				if v.clip in HordeView.SMASH:
					hits += 1
					if tip > -0.08: touch += 1
		ok(worst < 0.07, "floor %d: nobody goes through a closed door (at most %.0f cm, %s)" % [lvl, maxf(worst, 0.0) * 100.0, who])
		ok(hits > 500 and touch > hits * 0.7, "floor %d: and hits do reach it (%d%%)" % [lvl, 100 * touch / maxi(hits, 1)])
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	main.queue_free()
	await process_frame
	quit(fails)
