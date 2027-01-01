extends SceneTree
## Effects sheet: $GODOT --fixed-fps 60 --path . -s res://tests/fx_sheet.gd -- sheet.png [weapon id | boom | wreck:type …]
## One row per effect, six instants. A wall and two still zombies in front of the shooter.
const W := 400
const H := 300
class Still extends Bot:
	var fire := false
	func think(_dt: float) -> Dictionary:
		return {"move": Vector2.ZERO, "fire": fire, "fire_just": fire, "sprint": false, "use": false, "use_just": false, "rotate": false, "kick": false, "reload": false, "trap": false, "ability": false, "aim": PI / 2}

func _initialize() -> void:
	root.unfocusable = true                   # does not steal keys from whoever is working
	seed(4)
	var args := OS.get_cmdline_user_args()
	var rows: Array = Array(args.slice(1)).filter(func(a: String) -> bool: return a != "nohud")
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._solo()
	for i in 20: await process_frame
	var w: World = main.world
	w.god = true
	var p := w.me()
	var bot := Still.new(p)
	p.bot = bot
	for id in w.room.furn.keys(): w.cl_furn_gone(id)
	for id in w.items.keys(): w.cl_item_gone(id)
	main.get_viewport().scaling_3d_scale = 1.0
	var sheet := Image.create(W * 6, H * rows.size(), false, Image.FORMAT_RGB8)
	var o := Vector2(2.2, 3.0)
	for y in range(3, w.room.h - 3):                      # solid wall to the east, 4 m free ahead
		if w.room.ray((Vector2(4, y) + Vector2(0.5, 0.5)) * 0.5, Vector2.RIGHT, 9.0) > 3.0:
			o = (Vector2(4, y) + Vector2(0.5, 0.5)) * 0.5; break
	var wall := w.room.ray(o, Vector2.RIGHT, 9.0)
	if wall > 4.2: o.x += wall - 4.2
	print("ready ", Time.get_ticks_msec())
	for row in rows.size():
		var id: String = rows[row]
		print(id, " ", Time.get_ticks_msec())
		w.phase_t = 0.0
		w.fx.clear(); w.horde.list.clear(); w.hview.clear()
		p.teleport(o); p.aim_yaw = PI / 2
		p.bag = [[], [], []]; w.cam.size = 6.0; w.cam_target = 0.35; w.cam_yaw = 0.35
		var wi := -1
		for i in DB.WEAPONS.size():
			if DB.WEAPONS[i].id == id: wi = i
		if wi >= 0:
			p.weapon = wi; p.ammo[wi] = [99, 99]
		var zs := []
		if row % 2 == 0 or wi < 0 or DB.WEAPONS[wi].get("mode", "") != "":
			for k in 2:
				var z := w.horde.spawn(0, 0)
				z.entry = -1; z.pos = o + Vector2(1.5 + k * 0.9, 0.15 - k * 0.3); z.hp = 9999.0; z.stun = 99.0; zs.append(z)
		for i in 30: await process_frame
		p.aim_yaw = PI / 2
		if id == "boom": w.cl_boom(o + Vector2(2.4, 0))
		elif id.begins_with("wreck:"):
			var t := id.substr(6)
			w.room.add_furn({"id": 800 + row, "type": t, "c": Room.cell_of(o + Vector2(1.6, -0.3)), "rot": 0, "toppled": false, "hp": 1.0})
			w.view.add_furn(w.room.furn[800 + row])
			await process_frame
			w.cl_furn_broken(800 + row)
		var auto: bool = wi >= 0 and DB.WEAPONS[wi].auto
		var col := 0
		for f in 46:
			bot.fire = wi >= 0 and (f == 0 or auto and f < 24)
			await process_frame
			if f in [0, 2, 7, 14, 24, 44]:
				await RenderingServer.frame_post_draw
				var im := root.get_texture().get_image()
				var c := w.cam.unproject_position(Vector3(o.x + 2.3, 0.9, o.y))
				var s := Vector2i(int(im.get_height() * 1.05), int(im.get_height() * 0.79))
				im.convert(Image.FORMAT_RGB8); im = im.get_region(Rect2i((Vector2i(c) - s / 2).clamp(Vector2i.ZERO, im.get_size() - s), s)); im.resize(W, H)
				sheet.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(col * W, row * H)); col += 1
	sheet.save_png(args[0])
	await process_frame
	main.queue_free()
	await process_frame
	print("done")
	quit()
