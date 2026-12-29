extends SceneTree
## Foglio dei tagli: -- file.png [corpo]. Sopra ogni parte persa, da due lati; sotto il volo dei pezzi nel tempo, un'arma per riga.
func _initialize() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	seed(5)
	root.size = Vector2i(1800, 1100); print("via")
	var w := Node3D.new(); root.add_child(w)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.25, 0.27, 0.3)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color.WHITE; env.environment.ambient_light_energy = 0.5
	w.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 30, 0); sun.shadow_enabled = true; w.add_child(sun)
	var fl := MeshInstance3D.new(); fl.mesh = PlaneMesh.new(); fl.mesh.size = Vector2(80, 80); fl.position = Vector3(20, 0, 20); w.add_child(fl)
	var cam := Camera3D.new(); w.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.current = true
	var hv := HordeView.new(); w.add_child(hv); hv.set_process(false)
	var fx := Fx.new(); w.add_child(fx); hv.fx = fx
	await process_frame
	var parts := Gore.PARTS.keys()
	for row in 2:
		for i in parts.size():
			var v := HordeView.V.new(); v.type = 0; v.body = hv.bodies.z07_clerk; v.clip = "walk"; v.t = 0.3; v.dead = 0.0
			v.pos = Vector2(2 + i * 1.5, 4 + row * 3.4); v.yaw = 0.5 if row == 0 else 2.6; v.cut = parts[i]
			hv.corpses.append(v)
	cam.size = 5.2; cam.position = Vector3(8, 8, 17); cam.look_at(Vector3(8, 0.8, 5.6))
	hv._process(0.0)
	for i in 6: await process_frame
	root.get_texture().get_image().save_png(out)
	hv.clear()
	cam.size = 7.0; cam.position = Vector3(9, 11, 18); cam.look_at(Vector3(9, 0.4, 6))
	var hows := ["shot", "pellet", "bat", "homer", "axe", "blast"]
	for i in hows.size():
		hv.target(i + 1, 0, Horde.S.CHASE, 0.4, Vector2(2.5 + i * 2.6, 5.5))
	hv._process(0.0)
	for i in hows.size():
		hv.hurt(i + 1, "", [Gore.HEAD, Gore.ARM_L, Gore.FORE_R, Gore.HEAD, Gore.HEAD | Gore.ARM_R, Gore.SHIN_L | Gore.ARM_L | Gore.ARM_R][i], hows[i], 0.0, Vector2(0.25, 0.97))
		hv.kill(i + 1, Vector2(0.25, 0.97))
	for k in 70:
		hv._process(1.0 / 60)
		await process_frame
		if k in [14, 32, 68]: root.get_texture().get_image().save_png(out.replace(".png", "_%d.png" % k))
	quit()
