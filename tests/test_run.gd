extends SceneTree
## Guided game: siege, exit, cards, every ability, exploding zombie, boss, finale on the roof.
var fails := 0
var w: World
var p: Player

func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func wait(s: float) -> void:
	await create_timer(s).timeout

func siege(t: float) -> void:
	w.rpc("cl_phase", World.P.SIEGE, t, false)
	for i in w.room.entries.size(): w.rpc("cl_open", i)
	w.horde.list.clear()
	w._spawn = -9999.0

func _initialize() -> void:
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._solo()
	await wait(0.3)
	w = main.world; w.god = true; p = w.me()
	siege(Balance.starts_at(1) + 0.5)                  # first exit
	await wait(0.2)
	ok(w.exit_open, "the exit opens")
	p.teleport(w.room.exit.pos + w.room.exit.dir * 0.8)
	await wait(3.4)
	ok(w.phase == World.P.CLEAR and p.offer.size() == 3, "exit reached, 3 cards")
	var hud: Hud = main.get_node("Hud")
	await wait(0.1)
	ok(hud.results.cards.get_child_count() == 3, "cards on screen")
	if "shot" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[1])
	await wait(0.7)                                     # with the gamepad: right, then A
	var card: Button = hud.results.cards.get_child(0)
	ok(root.gui_get_focus_owner() == card, "the first card is ready for keyboard and gamepad")
	for b in [JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_A]:
		for down in [true, false]:
			var j := InputEventJoypadButton.new(); j.button_index = b; j.pressed = down
			Input.parse_input_event(j); await process_frame; await process_frame
	ok(w.offers.is_empty() or w.offers[1].taken == 1, "A takes the second one")
	await wait(0.2)
	ok(p.offer.is_empty() and not p.swap and p.revealed >= 0 and p.perks.size() + int(p.active >= 0) == 1, "one card and no more")
	ok(w.gadgets.shown and w.gadgets.vouchers[1] == 1, "then the voucher screen")
	w.gadgets.sv_done()
	await wait(2.4)
	ok(w.level == 2 and w.phase == World.P.PREP, "on to floor 2")
	for i in Perks.LIST.size():                          # the active abilities, one by one
		if not Perks.LIST[i].get("active", false): continue
		var id: String = Perks.LIST[i].id
		siege(5.0)
		for f in w.room.furn.keys(): w.cl_furn_gone(f)        # open ground: the outcome does not depend on the room drawn
		p.teleport(Vector2(w.room.rooms[0].get_center()) * Room.CELL); w.rpc("cl_perks", 1, {}, i); p.active_cd = 0.0
		w._vit[1].hp = 30.0
		await wait(0.1)
		var furn := w.room.furn.size(); var from := p.pos
		var zs: Array = []
		for k in 3:
			var z := w.horde.spawn(0, 0); z.entry = -1; z.stun = 5.0
			z.pos = w.room.nearest_free(p.pos + Vector2.from_angle(k * 2.1) * 1.8); zs.append(z)
		var e := InputEventKey.new(); e.physical_keycode = KEY_SPACE; e.keycode = KEY_SPACE; e.pressed = true
		Input.parse_input_event(e); await wait(0.7)
		e = e.duplicate(); e.pressed = false; Input.parse_input_event(e)
		var good := false
		match id:
			"dash": good = p.pos.distance_to(from) > 1.0 and w.room.kind_at(p.pos) < Room.HIGH
			"shock": good = zs.all(func(z): return z.hp < 70.0 * w.horde.hp_scale - 20.0)
			"heal": good = w._vit[1].hp >= 70.0
			"adren": good = p.espresso > 6.0
			"wall": good = w.room.furn.size() == furn + 1
			"turret": good = w.turrets.size() == 1 and zs.any(func(z): return z.hp < 70.0 * w.horde.hp_scale - 10.0)
		ok(good, "ability: " + Perks.LIST[i].name)
	siege(5.0)
	var a := w.horde.spawn(4, 0); a.entry = -1; a.pos = w.room.start
	var b := w.horde.spawn(0, 0); b.entry = -1; b.pos = w.room.start + Vector2(0.8, 0)
	w.horde.damage(a, 999.0, Vector2.RIGHT, 0.0); await wait(0.2)
	ok(b.hp < 20.0, "the bloated zombie explodes and wounds its neighbours")
	w.new_room(5); await wait(0.2)
	w.phase_t = Balance.BARRICADE; await wait(0.3)
	ok(w._boss_z != null and w.boss > 0.99, "floor 5: the CEO arrives")
	w._spawn = -9999.0; w.phase_t = Balance.starts_at(1) + 0.1; await wait(0.2)
	ok(not w.exit_open, "while he is alive the exit stays closed")
	w.horde.damage(w._boss_z, 1e6, Vector2.RIGHT, 0.0); await wait(0.2)
	ok(w.exit_open, "with the boss dead it opens")
	w.new_room(10); await wait(0.2)
	siege(Balance.starts_at(1) + 0.1); w._boss_z = null; await wait(0.2)
	p.teleport(w.room.exit.pos + w.room.exit.dir * 0.8); await wait(3.4)
	ok(w.phase == World.P.WIN, "floor 10 cleared: victory")
	w.new_room(2); await wait(0.2)                          # propped door: holds longer
	w.phase = World.P.PREP; w.phase_t = 0.0
	for f in w.room.furn.keys(): w.cl_furn_gone(f)
	var secs := []
	for held in [false, true]:
		var e: Dictionary = w.room.entries[0]
		if held:
			for y in w.room.h: for x in w.room.w:
				if w.room.propped(e) or not w.room.can_place(-5, "desk", Vector2i(x, y), 0, false): continue
				w.room.add_furn({"id": 777, "type": "desk", "c": Vector2i(x, y), "rot": 0, "toppled": false, "hp": 100.0})
				if not w.room.propped(e): w.room.remove_furn(777)
		ok(w.room.propped(e) == held, "door %s" % ("propped" if held else "unpropped"))
		w.doors.clear(); e.open = false
		var t := 0.0
		while not e.open and t < 60.0: w._assault(0, 0.1); t += 0.1
		secs.append(t)
	ok(secs[1] > secs[0] * 3.0, "the propped door holds %.0f s instead of %.0f" % [secs[1], secs[0]])
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	quit(fails)
