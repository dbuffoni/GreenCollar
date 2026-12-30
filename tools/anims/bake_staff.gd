extends SceneTree
## From the light model and the animations to a HordeBody. -- <body> <LOD2.glb> <anims.glb> <animations folders...>
func _open(p: String) -> Node3D:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	doc.append_from_file(p, st)
	return doc.generate_scene(st)


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var body: String = a[0]
	var scene := _open(a[1])
	var src := _open(a[2])
	root.add_child(scene)
	var mi: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var sk: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
	for x in scene.find_children("*", "AnimationPlayer", true, false):
		x.free()
	var ap: AnimationPlayer = src.find_children("*", "AnimationPlayer", true, false)[0]
	ap.get_parent().remove_child(ap)
	scene.add_child(ap)
	ap.root_node = NodePath("..")
	await process_frame
	var speeds := {}
	for d in a.slice(3):
		var sum: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(d + "/selected/summary.json"))
		var sel: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(d + "/selection.json"))
		for k: String in sum:
			var rep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("%s/%s/report.json" % [d, sel[k].get("from", k)]))
			for s in rep.samples:
				if s.id == sum[k].sample:
					speeds[k] = s.root_speed_mean
	var out := HordeBaker.bake(body, scene, sk, ap, mi, speeds)
	var dir := "res://assets/characters/staff/"
	var mat: BaseMaterial3D = mi.get_active_material(0)
	if a[1].begins_with("/"):                          # textures as files: that gives them mipmaps and compression
		for t: Array in [["albedo", mat.albedo_texture], ["normal", mat.normal_texture]]:
			if t[1] == null:                             # light LODs have no normal map
				continue
			var img: Image = t[1].get_image()
			if img.is_compressed():
				img.decompress()
			if img.get_width() > 1024:
				img.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
			var f := "%s%s_%s.png" % [dir, body, t[0]]
			if not FileAccess.file_exists(f) or Image.load_from_file(f).get_data() != img.get_data():
				img.save_png(f)
	out.set_meta("rows", out.hand.size() / 12)
	ResourceSaver.save(out, dir + body + ".res", ResourceSaver.FLAG_COMPRESS)
	print("BAKE %s: %d clips, %d rows, %d bones, %d/%d triangles" % [body, out.clips.size(), out.hand.size() / 12, mi.skin.get_bind_count(), out.mesh.surface_get_array_index_len(0) / 3, out.shadow.surface_get_array_index_len(0) / 3])
	quit()
