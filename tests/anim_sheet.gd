extends SceneTree
## Foglio di controllo delle animazioni importate: una riga per clip, 7 pose. -- <infected|marine> <file.png> [clip,clip...]
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var lib: AnimationLibrary = load("res://assets/characters/%s_extra.res" % a[0])
	var names: Array = Array(a[2].split(",")) if a.size() > 2 else Array(lib.get_animation_list())
	var cols := 7
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.75, 0.75, 0.72)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color.WHITE; env.environment.ambient_light_energy = 0.7
	root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 30, 0); root.add_child(sun)
	for r in names.size():
		for c in cols:
			var m: Node3D = load("res://assets/characters/%s.glb" % a[0]).instantiate()
			root.add_child(m)
			m.position = Vector3((c - cols / 2) * 2.0, -r * 2.25, 0); m.rotation.y = 0.9
			var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
			ap.add_animation_library("x", lib)
			ap.play("x/" + names[r]); ap.seek(lib.get_animation(names[r]).length * c / (cols - 0.98), true); ap.pause()
		var l := Label3D.new(); l.text = "%s %.1fs" % [names[r], lib.get_animation(names[r]).length]; l.pixel_size = 0.006; l.modulate = Color.BLACK; l.outline_size = 0
		l.position = Vector3(-cols - 0.6, -r * 2.25 + 1.9, 0.5); root.add_child(l)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; root.add_child(cam)
	cam.size = maxf(names.size() * 2.25 + 0.3, 9.0); cam.position = Vector3(-0.4, -(names.size() - 1) * 1.125 + 0.95, 20)
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[1]); quit()
