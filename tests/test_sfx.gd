extends SceneTree
## Sounds: every name used exists in the package, continuous ones loop and fade, voice limits hold, game events start them.
var fails := 0
func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func _initialize() -> void:
	var m: Node = load("res://src/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	Save.off = true
	var names := {}
	for k: String in Sfx.MIX.keys() + Sfx.LOOPS.keys(): names[k] = true
	for w in DB.WEAPONS:                               # every weapon has its voice
		if w.get("mode", "") != "melee": names[w.id] = true
	for s: String in World.TRAP_SOUND.values(): names[s] = true
	var re := RegEx.create_from_string('Sfx\\.(?:at|at2|ui)\\("(\\w+)"|Sfx\\.(?:later|hold)\\([^,]+, "(\\w+)"|"(reload_\\w+|beat_\\w+|break_\\w+|drag_\\w+|hit_\\w+)"')
	for f in ["world", "player", "hud", "main", "horde_view", "room_view", "bombs", "zones", "gadgets", "gadget_fx", "shop", "locker"]:
		for r in re.search_all(FileAccess.get_file_as_string("res://src/%s.gd" % f)):
			for i in [1, 2, 3]:
				if r.get_string(i) != "": names[r.get_string(i)] = true
	for k in ["heal", "coffee"]: names[k] = true
	if not DirAccess.dir_exists_absolute("res://assets/sfx"):
		print("RESULT: SKIPPED, sound package not installed yet (assets/sfx)")
		quit(0)
		return
	var missing := names.keys().filter(func(n: String) -> bool: return Sfx.me.stream(n) == null)
	ok(missing.is_empty(), "%d sounds used, missing: %s" % [names.size(), missing])
	var bad := Sfx.LOOPS.keys().filter(func(n: String) -> bool: return not (Sfx.me.stream(n) is AudioStreamOggVorbis and Sfx.me.stream(n).loop))
	ok(bad.is_empty(), "continuous sounds loop %s" % [bad])
	m._solo()
	await create_timer(0.3).timeout
	var w: World = m.world
	var me: Player = w.me()
	w.god = true
	for i in 40:
		Sfx.at2("groan", me.pos)
		Sfx.at2("rifle", me.pos)
		await process_frame
	var by := {}
	for v in Sfx.me._voices:
		if v.playing: by[v.get_meta("n")] = by.get(v.get_meta("n"), 0) + 1
	ok(by.get("groan", 0) <= 4 and by.get("rifle", 0) <= 6, "voice limit respected %s" % by)
	Sfx.hold("trial", "fire", Vector3.ZERO, 0.0, 0.15)
	await create_timer(0.1).timeout
	ok(Sfx.me._held.has("trial"), "the continuous sound starts")
	await create_timer(1.0).timeout
	ok(not Sfx.me._held.has("trial"), "and stops if nobody calls it again")
	Sfx.count.clear()
	w.cl_phase(World.P.SIEGE, 0.0, false)
	w.cl_open(0)
	me.fired(Vector2.RIGHT)
	var t := DB.TRAPS.find_custom(func(d: Dictionary) -> bool: return d.id == "electric")
	w.cl_trap(900, t, Vector2i(3, 3), 0)
	w.cl_trap_fire(900, true, Vector2.ZERO)
	w.cl_boom(me.pos)
	w.cl_vital(1, 60.0, false, 0.0); w.cl_vital(1, 0.0, true, 0.0); w.cl_vital(1, 60.0, false, 0.0)
	var id: int = w.room.furn.keys()[0]
	w.cl_furn_hit(id, 0.5)
	w.cl_furn_broken(id)
	await create_timer(0.6).timeout
	for n in ["alarm", "door_break", "pistol", "place", "shock", "explosion", "hurt", "down", "revive"]:
		ok(Sfx.count.get(n, 0) > 0, "starts: " + n)
	ok(Sfx.count.keys().any(func(n: String) -> bool: return n.begins_with("beat_")) and Sfx.count.keys().any(func(n: String) -> bool: return n.begins_with("break_")), "furniture sounds when hit and when it breaks")
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	quit(fails)
