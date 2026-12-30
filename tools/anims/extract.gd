extends SceneTree
## From the glb with the animations to an AnimationLibrary, with loop and walking speed (meta "speed", m/s).
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var sum: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[1] + "/selected/summary.json"))
	var sel: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[1] + "/selection.json"))
	var doc := GLTFDocument.new(); var st := GLTFState.new()
	doc.append_from_file(a[0], st)
	var n := doc.generate_scene(st)
	var ap: AnimationPlayer = n.find_children("*", "AnimationPlayer")[0]
	var lib := AnimationLibrary.new()
	for k: String in sum:
		var an := ap.get_animation(k)
		an.loop_mode = Animation.LOOP_LINEAR if sum[k].loop else Animation.LOOP_NONE
		var rep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("%s/%s/report.json" % [a[1], sel[k].get("from", k)]))
		for s in rep.samples:
			if s.id == sum[k].sample: an.set_meta("speed", s.root_speed_mean)
		lib.add_animation(k, an)
	ResourceSaver.save(lib, a[2], ResourceSaver.FLAG_COMPRESS)
	print("LIB ", a[2], " ", lib.get_animation_list().size(), " animations")
	n.free(); quit()
