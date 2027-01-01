extends SceneTree
## The training from the first module to the certificate, played by a diligent pupil with the same commands as a person. Then: skip, resume, fail, and nothing that touches the career.
var fails := 0
var main: Node
var w: World
var p: Player
var t: Training

class Pupil extends Bot:
	var todo := {}
	func think(_dt: float) -> Dictionary:
		var c := {"move": Vector2.ZERO, "fire": false, "fire_just": false, "sprint": false, "use": false, "use_just": false, "rotate": false, "kick": false,
			"reload": false, "trap": false, "trap_aim": false, "cancel": false, "ability": false, "aim": p.aim_yaw, "far": 4.0}
		c.merge(todo, true)
		todo = {}
		return c

func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func to(a: Vector2) -> float:
	return atan2(a.x - p.pos.x, a.y - p.pos.y)

var _i := 0
## What a person would do now, one frame at a time.
func act() -> Dictionary:
	_i += 1
	var on := _i % 2 == 0
	var k := "%d.%d" % [t.module + 1, t.step + 1]
	var d := {}
	var z: Horde.Z = w.horde.list[0] if not w.horde.list.is_empty() else null
	var go := func(a: Vector2, fast := false) -> Dictionary: return {"move": (a - p.pos).limit_length(1.0), "sprint": fast}
	var item := func(kind: String) -> void: p.sel = maxi(0, Backpack.find(p.bag, kind))
	match k:
		"1.1": d = go.call(t._goal)
		"1.2": d = go.call(t._goal, true)
		"1.3": w.cam_target += PI / 2
		"1.4": w.cam.size -= 1.0
		"1.5": w.pings.sv_ping(0, p.pos)
		"1.6": main.get_node("Hud").status.visible = true
		"2.1", "2.4": d = {"aim": to(z.pos), "fire": true, "fire_just": on} if z else {}
		"2.2": d = {"reload": on}
		"2.3": d = {"aim": 0.0, "fire": true, "fire_just": on}
		"2.5": d = go.call(t._goal)
		"3.1", "3.2":
			d = go.call(z.pos); d["aim"] = to(z.pos)
			if p.pos.distance_to(z.pos) < 0.9: d["move"] = Vector2.ZERO; d["kick"] = on
		"4.1":
			var a := w.room.area_of(w.room.furn.values()[-1])
			if p.hover < 0: p.teleport(w.room.nearest_free(a.get_center() + Vector2(0, 0.95)))
			d = {"aim": to(a.get_center()), "use_just": on}
		"4.2": d = {"move": Vector2(0, -1)}
		"4.3": d = {"rotate": _i % 90 == 0}
		"4.4": d = {"use_just": _i % 40 == 0}
		"4.5":
			var a := w.room.area_of(w.room.furn.values()[-1]).get_center()
			d = go.call(a + Vector2(0, 0.8)); d["aim"] = to(a)
			if p.pos.distance_to(a + Vector2(0, 0.8)) < 0.15: d["move"] = Vector2.ZERO; d["kick"] = on
		"5.1": if not w.items.is_empty(): d = go.call(w.items.values()[0].pos)
		"5.2": p.select(Backpack.after(p.bag, p.sel))
		"5.3", "5.4":
			item.call("weapon")
			if not w.items.is_empty():
				d = go.call(w.items.values()[0].pos); d["use_just"] = on and p.swap_near() >= 0
		"5.5": item.call("bomb"); d = {"trap_aim": _i % 30 < 20, "cancel": _i % 30 == 20}
		"5.6": item.call("bomb"); d = {"trap_aim": _i % 30 < 20, "trap": _i % 30 == 20, "far": 5.0, "aim": to(Training.MID)}
		"5.7": item.call("trap"); d = {"trap_aim": _i % 30 < 20, "trap": _i % 30 == 20, "aim": to(Training.MID)}
		"5.8": item.call("weapon"); d = {"trap": _i % 30 == 20 and p.weapon != DB.weapon("bat"), "fire": true, "fire_just": on and p.weapon == DB.weapon("bat")}
		"6.1": d = go.call(t._goal)
		"6.2": item.call("med"); d = {"trap_aim": not p.treating() and _i % 30 < 20, "trap": not p.treating() and _i % 30 == 20, "cancel": p.treating() and _i % 30 == 5}
		"6.3": item.call("med"); d = {"trap": not p.treating() and _i % 30 == 20, "trap_aim": not p.treating() and _i % 30 < 20, "aim": 0.0}
		"6.4", "6.5":
			item.call("med"); var c: Player = w.players[2]
			if not p.treating(): d = go.call(c.pos) if p.pos.distance_to(c.pos) > 1.0 else {}
			d["aim"] = to(c.pos)
			if p.pos.distance_to(c.pos) <= 1.1: d["trap_aim"] = not p.treating() and _i % 30 < 20; d["trap"] = not p.treating() and _i % 30 == 20
		"6.6":
			var c: Player = w.players[2]
			d = {"use": true} if p.pos.distance_to(c.pos) < 1.0 else go.call(c.pos)
		"6.7": d = {"ability": on, "move": Vector2(0.1, 0)}
		"7.1": if _i % 30 == 0: w.cl_furn(w.room.furn.keys()[-2], Room.cell_of(t._goal) - Vector2i(1, 0), 0, false, 0.1, PackedInt32Array(), Vector2.ZERO)
		"7.2": if on: w.sv_barricaded(true)
		"7.3":
			if z: d = {"aim": to(z.pos), "fire": z.entry < 0 or p.pos.distance_to(z.pos) < 6.0, "fire_just": on, "reload": p.ammo[p.weapon][0] == 0}
			t._health(1, 100.0)
		"7.4": d = go.call(t._goal)
	return d

func frames(n: int) -> void:
	for i in n: await process_frame

func grab() -> void:
	w = main.world; p = w.me(); t = w.get_node("Training"); p.bot = Pupil.new(p)

func study(until: Callable, most := 5400) -> void:
	var at := ""
	for i in most:
		if until.call() or not is_instance_valid(t): return
		var k := "%d.%d" % [t.module + 1, t.step + 1]
		if k != at: at = k; _i = 0
		if t._wait <= 0.0: p.bot.todo = act()
		await process_frame
	ok(false, "stuck in %s: %s   pos %s goal %s items %s bag %s msg %s note %s" % [at, t._text.text, p.pos, t._goal, w.items.values().map(func(i: Dictionary) -> Array: return [i.kind, i.pos]), p.bag, p.msg, str(t._note).left(200)])

func _initialize() -> void:
	seed(1)
	for f in ["user://test_training.cfg", "user://test_training_staff.cfg"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	Save.use("user://test_training.cfg"); Film.media = {}
	Save.rename("Pupil")
	main = load("res://src/main.tscn").instantiate()
	root.add_child(main); await frames(3)
	print("invitation")
	Save.off = false; main._welcome(); await frames(1)
	ok(main.page is Film and main.page.video == null, "without the film, its story on paper")
	main.page.skip.pressed.emit(); await frames(1)
	ok(main.page is Induction, "then a newcomer is invited")
	main._shut(); ok(Save.due("training"), "not now: it will be offered again")
	main._go("training"); await frames(1)
	var shelf := func() -> String: return str([Save.points(), Save.num("runs"), Save.num("zombies"), Save.num("floors"), Save.num("seconds"), Save.num("best_streak")])
	var was: String = shelf.call()
	main.page.first.pressed.emit(); await frames(3); grab()
	ok(w.drill and w.horde.list.is_empty() and w.players.size() == 1 and not main.get_node("Hud")._top.visible, "a floor of its own, with nobody around")
	var before := w.room.furn.size(); await create_timer(0.5).timeout
	ok(w.phase == World.P.PREP and w.horde.list.is_empty(), "no clock and no arrivals")
	print("modules")
	for i in Training.MODULES - 1:
		await study(func() -> bool: return t.module > i)
		ok(t.module == i + 1, "%d %s" % [i + 1, Training.called(i)])
		if t.module != i + 1: break
		if i == 1:
			w._hurt(1, 999.0); await frames(3)
			ok(t.module == 2 and t.step == 0 and not p.down and p.hp == 100.0, "whoever falls starts the module again, in one piece")
		if i == 2:
			main._pause(true); ok(paused and main.pause._over.visible and main.pause._skip.visible, "the pause offers to restart the module or skip"); main.pause.again.emit(); ok(not paused and t.module == 3 and t.step == 0, "restarted")
		if i == 3:
			main.pause.leave.emit(); await frames(3)
			ok(main.world == null and Save.due("training") and Save.reached() == 4, "left halfway it stays due, from module 5")
			main._go("training"); await frames(1); ok(main.page.at == 4, "and it says so"); main.page.first.pressed.emit(); await frames(3); grab()
			ok(t.module == 4, "resumed from there")
	await study(func() -> bool: return main.world == null)
	await frames(3)
	ok(main.world == null and main.page is Induction and main.page.done, "7 Emergency Drill, and the certificate")
	ok(not Save.due("training") and shelf.call() == was, "it will not be offered again, and the career has not moved %s" % was)
	main.page.closed.emit(); await frames(2); ok(main.menu.visible and main.page == null, "back to the portal")
	print("skip")
	Save.hire("Lazy"); main._offer(); await frames(1)
	main.page._skip.pressed.emit(); ok(Save.due("training"), "skipping asks for confirmation"); main.page._skip.pressed.emit(); await frames(1)
	ok(not Save.due("training") and main.page == null, "and then it is not offered again")
	main._go("handbook"); await frames(1); main.page.training.emit(); await frames(1)
	ok(main.page is Induction and main.page._skip == null, "but it is always there, from the handbook and the portal"); main._shut()
	main._solo(); await frames(3); ok(not main.world.drill and main.world.horde.list.size() > 0, "and a real shift is a real shift"); main._back("")
	for f in ["user://test_training.cfg", "user://test_training.cfg.bak", "user://test_training_staff.cfg", "user://test_training_staff.cfg.bak"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	Save.use("user://none.cfg"); Save.off = true
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	quit(fails)
