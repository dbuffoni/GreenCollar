extends SceneTree
## Weapons, traps and bombs up close, in the light of the catalogue. Loads the .glb files of a folder directly, without importing them.
## Usage: $GODOT --path . --windowed --disable-vsync --resolution 1800x1200 -s res://tests/gear_sheet.gd -- FOLDER_OF_GLB PICTURE.jpg COLUMNS [back] name ...
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var cols := int(a[2])
	var names := Array(a.slice(3))
	var back := names.has("back")
	names.erase("back")
	var bg := ColorRect.new(); bg.color = Ui.DEEP; root.add_child(bg); bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 5: await process_frame               # the window takes its size
	var full := Vector2(DisplayServer.window_get_size())
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var rows := ceili(names.size() / float(cols))
	for i in names.size():
		var id: String = names[i]
		var s := Showcase.new()
		s.size = Vector2(full.x / cols, full.y / rows)
		s.position = Vector2(i % cols, i / cols) * s.size
		root.add_child(s)
		s.spin = 0.0
		var d := GLTFDocument.new(); var st := GLTFState.new()
		d.append_from_file(a[0].path_join(id + ".glb"), st)
		var n: Node3D = d.generate_scene(st)
		var b := AABB()
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): b = m.get_aabb() if b.size == Vector3.ZERO else b.merge(m.get_aabb())
		n.position = -b.get_center()
		s._pivot.add_child(n)
		var flat := DB.weapon(id) < 0
		s._pivot.rotation.y = (0.6 if flat else 1.25) + (PI if back else 0.0)
		var r := b.size.length() * 0.5
		s._look(Vector3(0, r * (1.7 if flat else 0.5), r * (3.2 if flat else 3.1)), Vector3.ZERO)
		var l := Label.new(); l.text = id; l.position = s.position + Vector2(10, 6); root.add_child(l)
	await create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(a[1], 0.92)
	Showcase.cool()
	quit()
