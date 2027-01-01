extends SceneTree
## A game alone with simulated keys and mouse, no bot: covers the path of a real player.
var fails := 0

func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k; e.keycode = k; e.pressed = down
	Input.parse_input_event(e)

func click(b: MouseButton, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b; e.pressed = down; e.position = root.get_mouse_position()
	Input.parse_input_event(e)

func hold(k: Key, s: float) -> void:
	key(k, true); await create_timer(s).timeout; key(k, false); await process_frame; await process_frame

func _initialize() -> void:
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._solo()
	await create_timer(0.4).timeout
	var w: World = main.world
	var p := w.me()
	ok(w.cam.global_transform.is_finite(), "valid camera")
	ok(w.cam.is_position_in_frustum(p.global_position + Vector3.UP), "the player is in frame")
	ok(is_finite(p.aim_yaw) and is_finite(p.body_yaw), "valid aim")
	var a := p.pos
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
		await hold(k, 0.25)
		if p.pos.distance_to(a) > 0.3: break
	ok(p.pos.distance_to(a) > 0.3, "WASD moves")
	p.teleport(w.room.nearest_free(Vector2(3, 3)))
	for i in w.items.keys(): w.cl_item_gone(i)
	ok(p.weapon == p.main and p.main == DB.weapon("pistol") and Backpack.count(p.bag) == 1, "you start with the main weapon in hand")
	await hold(KEY_2, 0.05); await hold(KEY_3, 0.05)
	ok(p.weapon == p.main and p.sel == 2, "2 and 3 select a slot, the weapon does not change")
	await hold(KEY_1, 0.05)
	ok(p.sel == 0, "1 goes back to the first slot")
	var bat := DB.weapon("bat")
	var axe := DB.weapon("axe")
	w.backpack.bags[1] = [Backpack.item("trap", 1), Backpack.item("trap", 1), []]; w.backpack.send(1)
	w._new_item("weapon", bat, p.pos, [])
	await create_timer(0.3).timeout
	ok(p.weapon == p.main and p.bag[2][1] == bat, "a bat goes into the third slot by walking over it")
	await create_timer(0.4).timeout
	w._new_item("weapon", axe, p.pos, [])
	await create_timer(0.3).timeout
	ok(p.bag[2][1] == bat and p.swap_near() >= 0 and main.get_node("Hud")._swap.visible, "with a full backpack an axe stays on the ground, and the exchange is offered")
	await hold(KEY_T, 0.05); await hold(KEY_T, 0.05)
	ok(p.sel == 2, "T changes the selected item")
	await hold(KEY_E, 0.05); await create_timer(0.2).timeout
	ok(p.bag[2][1] == axe and w.items.values().any(func(i): return i.kind == "weapon" and i.type == bat and i.pos.distance_to(p.pos) < 1), "E swaps it with the selected one, left on the ground")
	for i in w.items.keys(): w.cl_item_gone(i)
	await hold(KEY_G, 0.1)
	ok(p.weapon == axe, "G takes the axe in hand")
	key(KEY_G, true); await create_timer(0.1).timeout
	await hold(KEY_ESCAPE, 0.05); key(KEY_G, false); await create_timer(0.1).timeout
	ok(p.weapon == axe and not p._aim_trap and not main.pause.visible, "Esc calls an aim off, without the menu")
	p.ammo[axe] = [1, 0]; p.bag[2][2] = 1; w.backpack.bags[1][2][2] = 1
	click(MOUSE_BUTTON_LEFT, true); await create_timer(0.1).timeout; click(MOUSE_BUTTON_LEFT, false)
	await create_timer(0.3).timeout
	ok(p.weapon == p.main and p.special < 0 and p.bag[2].is_empty() and p.bag[1].size() > 0, "it breaks, the main weapon comes back and nothing shifts")
	var was := p._kick_cd
	await hold(KEY_F, 0.05)
	ok(p._kick_cd > 0.0 and was <= 0.0 and p.kicking(), "F kicks")
	await create_timer(0.7).timeout
	p.ammo[p.main] = [1, 0]; w.arsenal.kit[1].ammo = [1, 0]
	await create_timer(0.4).timeout
	click(MOUSE_BUTTON_LEFT, true); await create_timer(0.1).timeout; click(MOUSE_BUTTON_LEFT, false)
	await create_timer(0.1).timeout
	ok(p.weapon == 0 and p.ammo.has(p.main), "out of ammo you use the revolver, and the main weapon is not lost")
	w._new_item("ammo", 0, p.pos, [])
	await create_timer(0.6).timeout
	ok(p.weapon == p.main and p.left_in(p.main) == 50, "a box puts it back in hand (%d rounds)" % p.left_in(p.main))
	for i in 5:
		w._new_item("trap", 1, p.pos, []); await create_timer(0.5).timeout
	ok(Backpack.count(p.bag) == 3, "never more than 3 items")
	p.sel = 0
	var hud: Hud = main.get_node("Hud")
	await hold(KEY_H, 0.05)
	ok(hud.help.visible, "H opens the help")
	await hold(KEY_H, 0.05)
	ok(not hud.help.visible, "H closes it again")
	var fired: int = p.stats.shots
	await create_timer(0.25).timeout                          # for a moment after a menu closes the game listens to nothing
	click(MOUSE_BUTTON_LEFT, true); await create_timer(0.4).timeout; click(MOUSE_BUTTON_LEFT, false)
	ok(p.stats.shots > fired, "the mouse shoots")
	await hold(KEY_R, 0.05)
	ok(p.reloading > 0.0, "R reloads")
	var y := w.cam_target
	await hold(KEY_C, 0.05)
	ok(w.cam_target != y, "C rotates the view")
	ok(not p.ghost.visible, "no frame on the ground until it is needed")
	key(KEY_G, true); await create_timer(0.1).timeout
	var had := Backpack.count(p.bag)
	var from := p.ghost.global_position
	ok(p.ghost.visible and w.traps.is_empty(), "G held: you see where it will go, still nothing on the ground")
	p.teleport(w.room.nearest_free(p.pos + Vector2(1.5, 1.5))); await process_frame; await process_frame
	ok(p.ghost.global_position != from and Backpack.count(p.bag) == had, "and you can move while holding it")
	key(KEY_G, false); await create_timer(0.1).timeout
	ok(not p.ghost.visible, "on release the frame disappears")
	var placed := false                             # trap: find a free point in front of the player
	for c in [Vector2(3, 3), Vector2(8, 6), Vector2(5, 8), Vector2(11, 4), Vector2(7, 3)]:
		p.teleport(w.room.nearest_free(c)); await process_frame
		await hold(KEY_G, 0.1)
		if w.traps.size() > 0: placed = true; break
	ok(placed, "G places a trap")
	for i in w.items.keys(): w.cl_item_gone(i)        # with a weapon nearby E swaps it, does not grab
	for i in w.room.furn.keys():                    # furniture: stand next to it, facing it
		var r := w.room.rect_of(w.room.furn[i])
		var mid := (Vector2(r.position) + Vector2(r.size) * 0.5) * Room.CELL
		p.teleport(w.room.nearest_free(mid))
		w.mouse_active = false                      # the camera is still catching up: the mouse would turn the aim away
		p.aim_yaw = atan2(mid.x - p.pos.x, mid.y - p.pos.y); await process_frame; await process_frame
		if p.hover >= 0 and not p._hold_for(p.hover, p.pos).is_empty(): break
	if p.hover >= 0:
		await hold(KEY_E, 0.05)
		ok(p.grab >= 0, "E grabs" + ("" if p.grab >= 0 else ": hover %d, held %s, phase %d at %.1f, hp %.0f down %s, items %s" % [p.hover, p._hold_for(p.hover, p.pos).keys(), w.phase, w.phase_t, p.hp, p.down, w.items.values().filter(func(i): return i.pos.distance_to(p.pos) < 2)]))
		for k in [KEY_W, KEY_A, KEY_S, KEY_D]: await hold(k, 0.8)
		ok(p.stats.moves > 0, "WASD pushes the furniture (%d steps)" % p.stats.moves)
		await hold(KEY_E, 0.05)
		ok(p.grab < 0, "E lets go")
	else:
		ok(false, "no reachable furniture")
	ok(w.cam.global_transform.is_finite(), "camera still valid")
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	quit(fails)
