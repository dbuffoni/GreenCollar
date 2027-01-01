extends SceneTree
## Zombies against a barricade: sheet of instants. $GODOT --fixed-fps 60 --path . -s res://tests/siege_sheet.gd -- sheet.png furniture [furniture…]
## The player is closed in a corner by furniture of one type: the zombies have no other way.
const W := 460
const H := 400
func _initialize() -> void:
	root.unfocusable = true                   # does not steal keys from whoever is working
	seed(2)
	var args := OS.get_cmdline_user_args()
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._solo()
	for i in 20: await process_frame
	var w: World = main.world
	var p := w.me()
	w.god = true
	p.bot = null; p.bag = [[], [], []]
	main.get_viewport().scaling_3d_scale = 1.0
	var sheet := Image.create(W * 5, H * (args.size() - 1), false, Image.FORMAT_RGB8)
	for row in args.size() - 1:
		var type := args[row + 1]
		for id in w.room.furn.keys(): w.cl_furn_gone(id)
		for id in w.items.keys(): w.cl_item_gone(id)
		w.fx.clear(); w.horde.list.clear(); w.hview.clear()
		var c := Vector2i(0, 0)                            # corner of the first room: whoever is inside has 2 × 2 cells
		while w.room.kind[w.room.idx(c)] != Room.FREE: c += Vector2i.ONE
		var s: Vector2i = DB.FURN[type].size
		var id := 700
		for x in range(0, 3 + s.y, s.x):                    # row below and column on the right
			w.room.add_furn({"id": id, "type": type, "c": c + Vector2i(x, 3), "rot": 0, "toppled": false, "hp": float(DB.FURN[type].hp) * 0.5}); id += 1
		for y in range(0, 3, s.x):
			w.room.add_furn({"id": id, "type": type, "c": c + Vector2i(3, y), "rot": 1, "toppled": false, "hp": float(DB.FURN[type].hp) * 0.5}); id += 1
		for f in w.room.furn.values(): w.view.add_furn(f)
		p.teleport(Room.center(c + Vector2i(1, 1)))
		for k in 7:
			var z := w.horde.spawn(0, 0)
			z.entry = -1; z.pos = w.room.nearest_free(Room.center(c + Vector2i(1 + k % 4, 7 + k / 4)))
		w.horde.mark_dirty()
		w.phase = World.P.PREP
		w.cam.size = 5.5; w.cam_target = 0.5; w.cam_yaw = 0.5
		for f in 60 * 26:
			w.phase_t = 0.0
			await process_frame
			if f % 312 == 200:
				await RenderingServer.frame_post_draw
				var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
				var q := Vector2i(int(im.get_height() * 1.15), im.get_height())
				im = im.get_region(Rect2i((im.get_size() - q) / 2, q)); im.resize(W, H)
				sheet.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(f / 312 * W, row * H))
		print(type, " left: ", w.room.furn.values().map(func(f): return int(f.hp)))
	sheet.save_png(args[0])
	await process_frame; main.queue_free(); await process_frame; quit()
