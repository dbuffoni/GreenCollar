extends SceneTree
## Holds: every weapon has its own pose and the left palm touches the weapon (distance measured from its surface). With an image it saves the sheet. -- [sheet.png]
const W := 300
const H := 300
func _initialize() -> void:
	root.unfocusable = true                   # does not steal keys from whoever is working
	var args := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return not a.begins_with("hero="))      # hero=P02: with that character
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
	var worst := [0.0, 0.0]                 # degrees: how uneven the shoulders are, how high a collarbone goes
	p._stance.modification_processed.connect(func() -> void:
		var at := func(n: String) -> Vector3: return sk.get_bone_global_pose(sk.find_bone(n)).origin
		var ra: Vector3 = at.call("RightArm"); var la: Vector3 = at.call("LeftArm")
		if p._stance.weight > 0.99:
			worst[0] = maxf(worst[0], rad_to_deg(absf(asin((la - ra).normalized().y))))
			for q: Array in [[ra, "RightShoulder"], [la, "LeftShoulder"]]:
				worst[1] = maxf(worst[1], rad_to_deg(asin((q[0] - at.call(q[1])).normalized().y))))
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
		var gap := _gap(p) if StanceModifier.STANCES[DB.WEAPONS[i].id].has("left") else 0.0
		var ok: bool = err < 0.01 and gap < 0.025
		if not ok: fails += 1
		print("  %s %-13s right hand up %.2f forward %.2f, arm short by %.0f mm, palm to weapon %.0f mm" % ["ok  " if ok else "FAIL", DB.WEAPONS[i].id, hand.y, poses[DB.WEAPONS[i].id].z, err * 1000, gap * 1000])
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
			if a < c and poses[a].distance_to(poses[c]) < 0.02:
				close += 1
				print("       same: ", a, " and ", c)
	print("  %s weapons with the same pose: %d" % ["ok  " if close <= 1 else "FAIL", close])
	if close > 1: fails += 1
	var calm: bool = worst[0] < 12.0 and worst[1] < 20.0 and worst[1] != 0.0
	print("  %s shoulders level with every weapon: at most %.0f degrees apart, collarbone up %.0f" % ["ok  " if calm else "FAIL", worst[0], worst[1]])
	if not calm: fails += 1
	if not args.is_empty(): sheet.save_png(args[0])
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	main.queue_free()
	await process_frame
	quit(fails)


## Real distance between the centre of the left palm and the weapon's surface.
func _gap(p: Player) -> float:
	var palm: Vector3 = p._model.find_child("socket_hand_l", true, false).global_position
	var best := INF
	for mi: MeshInstance3D in p._gun.find_children("*", "MeshInstance3D", true, false):
		var f := mi.global_transform * mi.mesh.get_faces()
		for t in range(0, f.size(), 3):
			for u in 9:
				for v in 9 - u: best = minf(best, palm.distance_to(f[t] + (f[t + 1] - f[t]) * u / 8.0 + (f[t + 2] - f[t]) * v / 8.0))
	return best
