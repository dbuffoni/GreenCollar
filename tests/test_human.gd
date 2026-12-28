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
	await hold(KEY_3, 0.05)
	ok(p.weapon == 2, "3 cambia arma")
	click(MOUSE_BUTTON_LEFT, true); await create_timer(0.4).timeout; click(MOUSE_BUTTON_LEFT, false)
	ok(p.stats.shots >= 2, "il mouse spara")
	await hold(KEY_R, 0.05)
	ok(p.reloading > 0.0, "R ricarica")
	var y := w.cam_target
	await hold(KEY_C, 0.05)
	ok(w.cam_target != y, "C ruota la vista")
	var placed := false                             # trappola: cerca un punto libero davanti al giocatore
	for c in [Vector2(3, 3), Vector2(8, 6), Vector2(5, 8), Vector2(11, 4), Vector2(7, 3)]:
		p.teleport(w.room.nearest_free(c)); await process_frame
		await hold(KEY_G, 0.1)
		if w.traps.size() > 0: placed = true; break
	ok(placed, "G piazza una trappola")
	for i in w.room.furn.keys():                    # mobile: mettiti accanto, girato verso di lui
		var r := w.room.rect_of(w.room.furn[i])
		var mid := (Vector2(r.position) + Vector2(r.size) * 0.5) * Room.CELL
		p.teleport(w.room.nearest_free(mid)); await process_frame; await process_frame
		if p.hover >= 0: break
	if p.hover >= 0:
		await hold(KEY_E, 0.05)
		ok(p.grab >= 0, "E afferra")
		for k in [KEY_W, KEY_A, KEY_S, KEY_D]: await hold(k, 0.8)
		ok(p.stats.moves > 0, "WASD spinge il mobile (%d passi)" % p.stats.moves)
		await hold(KEY_E, 0.05)
		ok(p.grab < 0, "E lascia")
	else:
		ok(false, "nessun mobile raggiungibile")
	ok(w.cam.global_transform.is_finite(), "camera ancora valida")
	print("RISULTATO: ", "tutto ok" if fails == 0 else "%d errori" % fails)
	quit(fails)
