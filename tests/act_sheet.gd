extends SceneTree
## The kick and the two treatments on every character, seen from the side: one row each. Needs a window.
## $GODOT --fixed-fps 60 --windowed --disable-vsync --resolution 1280x720 --path . -s res://tests/act_sheet.gd -- sheet.png kick|self|mate [weapon]
const W := 300
const H := 340
const TIMES := {"kick": [0.0, 0.07, 0.15, 0.22, 0.32, 0.45, 0.6], "self": [0.1, 0.4, 0.8, 1.2, 1.6, 2.0, 2.4], "mate": [0.1, 0.4, 0.8, 1.2, 1.6, 2.0, 2.4]}

func _initialize() -> void:
	root.unfocusable = true
	var a := OS.get_cmdline_user_args()
	var what: String = a[1]
	var times: Array = TIMES[what]
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var sheet := Image.create(W * times.size(), H * DB.HEROES.size(), false, Image.FORMAT_RGB8)
	for h in DB.HEROES.size():
		main.hero = DB.HEROES[h].id
		main.arm = a[2] if a.size() > 2 else "rifle"
		main._solo()
		var w: World = main.world
		var p := w.me()
		main.get_node("Hud").visible = false
		for id in w.room.furn.keys(): w.cl_furn_gone(id)
		p.teleport(Vector2(w.room.rooms[0].get_center()) * Room.CELL)
		w.mouse_active = false; p.aim_yaw = PI / 4; p.body_yaw = PI / 4
		w.cam_target = -PI / 4; w.cam_yaw = -PI / 4; w.cam.size = 3.4
		if what == "mate":
			w.cl_spawn(2, (h + 1) % 4, [], 1); w.players[2].teleport(p.pos + Vector2(1, 1).normalized() * 0.95); w.players[2].aim_yaw = -PI * 0.75
		for i in 50: await process_frame
		if what == "kick": p.boot(p.aim_yaw)
		else:
			for q: int in w._vit: w._vit[q].hp = 40.0
			w._push_vitals(); w.backpack.bags[1] = [Backpack.item("med", 0), [], []]; w.backpack.send(1)
			w.medic.sv_treat(0, w.backpack.bags[1][0][3], 2 if what == "mate" else 1)
		var t := 0.0
		for k in times.size():
			while t < times[k] - 0.001:
				await process_frame
				t += 1.0 / 60.0
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var s := im.get_height() / 720.0
			im = im.get_region(Rect2i(im.get_width() / 2 - int(300 * s), im.get_height() / 2 - int(400 * s), int(600 * s), int(680 * s)))
			im.resize(W, H, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(W * k, H * h))
		main._back("")
		for i in 3: await process_frame
	sheet.save_png(a[0])
	quit()
