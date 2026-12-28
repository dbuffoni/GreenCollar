extends SceneTree
## Impugnature: ogni arma ha la sua posa e la mano sinistra tocca l'arma. Con un'immagine salva il foglio. -- [foglio.png]
const W := 300
const H := 300
func _initialize() -> void:
	root.unfocusable = true                   # non ruba i tasti a chi sta lavorando
	var args := OS.get_cmdline_user_args()
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	Save.off = true
	main._solo()
	for i in 10: await process_frame
	var w: World = main.world
	var p := w.me()
	w.god = true
	for id in w.room.furn.keys(): w.cl_furn_gone(id)
	for id in w.items.keys(): w.cl_item_gone(id)
	p.teleport(Vector2(w.room.w, w.room.h) * 0.0 + w.room.nearest_free(Vector2(3.5, 3.5)))
	var sk: Skeleton3D = p._model.find_children("*", "Skeleton3D", true, false)[0]
	var sheet := Image.create(W * 8, H * 2, false, Image.FORMAT_RGB8)
	var fails := 0
	var poses := {}
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.fov = 34
	for l in main.find_children("*", "CanvasLayer", true, false): l.visible = false
	p.aim_yaw = 0.0
	var at := Vector3(p.pos.x, 0, p.pos.y)
	cam.look_at_from_position(at + Vector3(1.9, 1.75, 2.6), at + Vector3(0, 1.05, 0.15))
	cam.make_current()
	var lamp := OmniLight3D.new(); lamp.light_energy = 2.5; main.add_child(lamp); lamp.position = cam.position + Vector3(0, 1, 0)
	for i in DB.WEAPONS.size():
		p.ammo[i] = [DB.WEAPONS[i].mag, 5]
		p.weapon = i
		if i > 0: p.special = i
		p.set_process(false)
		p.aim_yaw = 0.0
		p.body_yaw = p.aim_yaw
		p.recoil = 0.0
		var err := 0.0
		for k in 150:
			p._animate(1.0 / 60.0)
			await process_frame
			if k > 45: err = maxf(err, p._stance.error)
		var hand := p._gun.global_position - p.global_position
		poses[DB.WEAPONS[i].id] = hand.rotated(Vector3.UP, -p.aim_yaw)
		var ok: bool = err < 0.06
		if not ok: fails += 1
		print("  %s %-13s mano destra alta %.2f avanti %.2f, sinistra-arma %.0f mm" % ["ok  " if ok else "FAIL", DB.WEAPONS[i].id, hand.y, poses[DB.WEAPONS[i].id].z, err * 1000])
		if not args.is_empty():
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			var side := int(im.get_height() * 0.9)
			im = im.get_region(Rect2i((im.get_width() - side) / 2, (im.get_height() - side) / 2, side, side))
			im.resize(W, H); im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(i % 8 * W, i / 8 * H))
	var close := 0
	for a: String in poses:
		for c: String in poses:
			if a < c and poses[a].distance_to(poses[c]) < 0.02: close += 1
	print("  %s armi con la stessa posa: %d" % ["ok  " if close <= 1 else "FAIL", close])
	if close > 1: fails += 1
	if not args.is_empty(): sheet.save_png(args[0])
	print("RISULTATO: ", "tutto ok" if fails == 0 else "%d errori" % fails)
	main.queue_free()
	await process_frame
	quit(fails)
