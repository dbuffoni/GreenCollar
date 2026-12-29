extends SceneTree
## Partita da soli con tasti e mouse simulati, senza bot: copre il percorso di un giocatore vero.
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
	ok(w.cam.global_transform.is_finite(), "camera valida")
	ok(w.cam.is_position_in_frustum(p.global_position + Vector3.UP), "il giocatore è inquadrato")
	ok(is_finite(p.aim_yaw) and is_finite(p.body_yaw), "mira valida")
	var a := p.pos
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
		await hold(k, 0.25)
		if p.pos.distance_to(a) > 0.3: break
	ok(p.pos.distance_to(a) > 0.3, "WASD muove")
	p.teleport(w.room.nearest_free(Vector2(3, 3)))
	ok(p.weapon == 0 and p.special < 0 and p.trap_count() <= 3, "si parte col revolver")
	w._new_item("weapon", 3, p.pos, [])
	await create_timer(0.3).timeout
	ok(p.weapon == 3, "l'arma si raccoglie passandoci sopra")
	await hold(KEY_1, 0.05)
	ok(p.weapon == 0, "1 torna al revolver")
	await hold(KEY_2, 0.05)
	ok(p.weapon == 3, "2 riprende l'arma raccolta")
	await create_timer(0.5).timeout
	w._new_item("weapon", 2, p.pos, [])
	await create_timer(0.2).timeout
	ok(p.weapon == 3, "un'altra arma non si prende da sola")
	await hold(KEY_E, 0.05); await create_timer(0.2).timeout
	ok(p.weapon == 2 and w.items.values().any(func(i): return i.kind == "weapon" and i.type == 3 and i.pos.distance_to(p.pos) < 1), "E scambia e lascia l'altra a terra")
	var spot := p.pos
	p.teleport(w.room.nearest_free(w.room.start + Vector2(2, 2)))          # lontano da altre armi a terra
	p.ammo[2] = [1, 0]
	await create_timer(0.3).timeout
	click(MOUSE_BUTTON_LEFT, true); await create_timer(0.1).timeout; click(MOUSE_BUTTON_LEFT, false)
	await create_timer(0.1).timeout
	ok(p.weapon == 0 and p.special < 0, "finite le munizioni si torna al revolver")
	p.teleport(spot); await create_timer(0.5).timeout
	ok(p.weapon == 3, "e si può raccogliere di nuovo")
	for i in 5:
		w._new_item("trap", 1, p.pos, []); await create_timer(0.5).timeout
	ok(p.trap_count() == 3, "mai più di 3 trappole")
	var hud: Hud = main.get_node("Hud")
	await hold(KEY_H, 0.05)
	ok(hud.help.visible, "H apre l'aiuto")
	await hold(KEY_H, 0.05)
	ok(not hud.help.visible, "H lo richiude")
	click(MOUSE_BUTTON_LEFT, true); await create_timer(0.4).timeout; click(MOUSE_BUTTON_LEFT, false)
	ok(p.stats.shots >= 2, "il mouse spara")
	await hold(KEY_R, 0.05)
	ok(p.reloading > 0.0, "R ricarica")
	var y := w.cam_target
	await hold(KEY_C, 0.05)
	ok(w.cam_target != y, "C ruota la vista")
	ok(not p.ghost.visible, "nessun riquadro a terra finché non serve")
	key(KEY_G, true); await create_timer(0.1).timeout
	var had := p.trap_count()
	var from := p.ghost.global_position
	ok(p.ghost.visible and w.traps.is_empty(), "G premuto: si vede dove andrà, ancora niente a terra")
	p.teleport(w.room.nearest_free(p.pos + Vector2(1.5, 1.5))); await process_frame; await process_frame
	ok(p.ghost.global_position != from and p.trap_count() == had, "e ci si può spostare tenendolo premuto")
	key(KEY_G, false); await create_timer(0.1).timeout
	ok(not p.ghost.visible, "al rilascio il riquadro sparisce")
	var placed := false                             # trappola: cerca un punto libero davanti al giocatore
	for c in [Vector2(3, 3), Vector2(8, 6), Vector2(5, 8), Vector2(11, 4), Vector2(7, 3)]:
		p.teleport(w.room.nearest_free(c)); await process_frame
		await hold(KEY_G, 0.1)
		if w.traps.size() > 0: placed = true; break
	ok(placed, "G piazza una trappola")
	for i in w.items.keys(): w.cl_item_gone(i)        # con un'arma vicina E la scambia, non afferra
	for i in w.room.furn.keys():                    # mobile: mettiti accanto, girato verso di lui
		var r := w.room.rect_of(w.room.furn[i])
		var mid := (Vector2(r.position) + Vector2(r.size) * 0.5) * Room.CELL
		p.teleport(w.room.nearest_free(mid)); await process_frame; await process_frame
		if p.hover >= 0 and not p._hold_for(p.hover, p.pos).is_empty(): break
	if p.hover >= 0:
		await hold(KEY_E, 0.05)
		ok(p.grab >= 0, "E afferra" + ("" if p.grab >= 0 else ": hover %d, presa %s, fase %d a %.1f, hp %.0f giù %s, oggetti %s" % [p.hover, p._hold_for(p.hover, p.pos).keys(), w.phase, w.phase_t, p.hp, p.down, w.items.values().filter(func(i): return i.pos.distance_to(p.pos) < 2)]))
		for k in [KEY_W, KEY_A, KEY_S, KEY_D]: await hold(k, 0.8)
		ok(p.stats.moves > 0, "WASD spinge il mobile (%d passi)" % p.stats.moves)
		await hold(KEY_E, 0.05)
		ok(p.grab < 0, "E lascia")
	else:
		ok(false, "nessun mobile raggiungibile")
	ok(w.cam.global_transform.is_finite(), "camera ancora valida")
	print("RISULTATO: ", "tutto ok" if fails == 0 else "%d errori" % fails)
	quit(fails)
