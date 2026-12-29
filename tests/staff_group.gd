extends SceneTree
## Tutti gli zombie in fila, ognuno in un momento della sua azione. Uso: ... -s res://tests/staff_group.gd -- foglio.png
const POSE := [["clerk", "walk", 0.2], ["junior", "act", 0.45], ["accountant", "act", 0.5], ["guard", "act", 0.55], ["manager", "walk_own", 0.3],
	["ceo", "act", 0.6], ["director", "act", 0.4], ["janitor", "act", 0.5], ["developer", "walk_own", 0.4], ["cleaner", "act", 0.25]]
const W := 2000
const H := 620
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
	cam.size = 3.6
	cam.look_at_from_position(Vector3(5, 3.6, 9), Vector3(5, 1.05, 0))
	var order: Array[HordeView.V] = []
	for k in POSE.size():
		var type := 0
		for t in DB.ZOMBIES.size():
			if DB.ZOMBIES[t].id == POSE[k][0]: type = t
		var clips: Dictionary = hv.bodies[DB.ZOMBIES[type].body].clips
		hv.target(k * 11, type, 0, 0.25, Vector2(5 + (k - 4.5) * 1.12, 0.35 * (k % 2)))
		var v: HordeView.V = hv.items[k * 11]
		v.size = 1.0
		v.clip = POSE[k][1] if clips.has(POSE[k][1]) else "walk"
		v.t = POSE[k][2] * clips[v.clip][1]
		v.dead = 0.0
		hv.corpses.append(v)
	hv.items.clear()
	hv._process(0.0)
	for f in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0])
	print("FOGLIO ", args[0])
	quit()
