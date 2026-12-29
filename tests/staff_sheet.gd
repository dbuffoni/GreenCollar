extends SceneTree
## Zombie come si vedono nel gioco (pose cotte), uno per riga doppia: andatura, azione, seconda azione, morso, colpi, morte.
## $GODOT --path . -s res://tests/staff_sheet.gd -- foglio.png manager clerk…      (nome=clip,clip… per guardare solo quelle)
const W := 1750
const H := 420
const N := 7
func _initialize() -> void:
	root.unfocusable = true
	var args := OS.get_cmdline_user_args()
	root.size = Vector2i(W, H)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.32, 0.34, 0.37)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	env.environment.ambient_light_energy = 0.6
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.5, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	floor_.mesh.size = Vector2(60, 60)
	root.add_child(floor_)
	var hv := HordeView.new()
	root.add_child(hv)
	await process_frame
	hv.set_process(false)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.75
	root.add_child(cam)
	cam.look_at_from_position(Vector3(5, 5.0, 9), Vector3(5, 0.85, 0))
	cam.current = true
	var rows: Array[Image] = []
	for a in args.slice(1):
		var id := a.get_slice("=", 0)
		var type := 0
		for t in DB.ZOMBIES.size():
			if DB.ZOMBIES[t].id == id: type = t
		var big: float = DB.ZOMBIES[type].scale
		cam.size = 2.75 * big
		cam.look_at_from_position(Vector3(5, 5.0 * big, 9), Vector3(5, 0.85 * big, 0))
		var clips: Dictionary = hv.bodies[DB.ZOMBIES[type].body].clips
		var shots := []
		if "=" in a:
			for c in a.get_slice("=", 1).split(","):
				for k in N: shots.append([c, k / float(N)])
		else:
			for k in 2: shots.append(["walk_own" if clips.has("walk_own") else "walk", k * 0.45])
			if clips.has("act"):
				for k in 5: shots.append(["act", 0.05 + k * 0.23])
			if clips.has("act2"):
				for k in 3: shots.append(["act2", 0.1 + k * 0.35])
			for c in [["attack", 0.45], ["attack_bite", 0.45], ["bang_fists", 0.4], ["slam_low", 0.45], ["death_back", 0.98], ["walk_limp", 0.3], ["idle", 0.0]]: shots.append(c)
		for from in range(0, shots.size(), N):
			hv.clear()
			for k in mini(N, shots.size() - from):
				hv.target(k * 11, type, 0, 0.45, Vector2(5 + (k - (N - 1) / 2.0) * 1.62 * big, 0))
				var v: HordeView.V = hv.items[k * 11]
				v.size = 1.0
				v.clip = shots[from + k][0]
				v.t = shots[from + k][1] * clips[v.clip][1]
				v.dead = 0.0
				hv.corpses.append(v)
			hv.items.clear()
			hv._process(0.0)
			for f in 3: await process_frame
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(W, H)
			rows.append(im)
	var sheet := Image.create(W, H * rows.size(), false, Image.FORMAT_RGB8)
	for r in rows.size(): sheet.blit_rect(rows[r], Rect2i(0, 0, W, H), Vector2i(0, r * H))
	sheet.save_png(args[0])
	print("FOGLIO ", args[0])
	quit()
