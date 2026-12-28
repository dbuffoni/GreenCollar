extends SceneTree
## Foto di gruppo dei contenuti: $GODOT --path . -s res://tests/gallery.gd -- <file.png>
func _initialize() -> void:
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._solo()
	await create_timer(0.3).timeout
	var w: World = main.world
	w.god = true
	w.horde.list.clear()
	for id in w.room.furn.keys(): w.cl_furn_gone(id)
	for id in w.items.keys(): w.cl_item_gone(id)
	var o := w.room.start
	var ax := w.cam_axes()
	w.me().teleport(o)
	w.me().bot = null
	w.cam.size = 9.0
	w.cam.set_meta("f", Vector3(o.x, 0.8, o.y))
	for i in range(1, DB.WEAPONS.size()):
		var k := i - 1
		var n := RoomView.prop(DB.WEAPONS[i].id)
		n.scale = Vector3.ONE * 1.6
		var q: Vector2 = o + ax[0] * ((k % 5 - 2) * 2.7) - ax[1] * (1.6 + (k / 5) * 1.5)
		n.position = Vector3(q.x, 0.8, q.y)
		n.rotation.y = w.cam_yaw - PI / 2
		w.view.add_child(n)
	for i in DB.TRAPS.size():
		var n := RoomView.prop(DB.TRAPS[i].id)
		var q: Vector2 = o + ax[0] * ((i % 6 - 2.5) * 2.3) + ax[1] * (1.7 + (i / 6) * 2.4)
		n.position = Vector3(q.x, 0, q.y)
		w.view.add_child(n)
	w.phase_t = 0.0
	await create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
