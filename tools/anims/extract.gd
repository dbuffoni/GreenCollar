extends SceneTree
## From the glb with the animations to an AnimationLibrary, with loop and walking speed (meta "speed", m/s).
## Clips cut and timed for the game: [second of the clip, second in the game]. The kick lands at 0.15 and the foot is down again at 0.55.
const TIMES := {"kick": [[0.27, 0.0], [0.733, 0.15], [0.867, 0.27], [1.333, 0.55]], "heal_self": [[0.0, 0.0], [3.0, 2.5]], "heal_mate": [[0.0, 0.0], [3.0, 2.5]]}


static func _timed(src: Animation, w: Array) -> Animation:
	var a := Animation.new()
	a.length = w[-1][1]
	for i in src.get_track_count():
		var ty := src.track_get_type(i)
		if ty != Animation.TYPE_ROTATION_3D and ty != Animation.TYPE_POSITION_3D:
			continue
		var k := a.add_track(ty)
		a.track_set_path(k, src.track_get_path(i))
		for f in roundi(a.length * 30.0) + 1:
			var t := minf(f / 30.0, a.length)
			var j := 0
			while j < w.size() - 2 and t > w[j + 1][1]:
				j += 1
			var s := minf(remap(t, w[j][1], w[j + 1][1], w[j][0], w[j + 1][0]), src.length)
			if ty == Animation.TYPE_ROTATION_3D:
				a.rotation_track_insert_key(k, t, src.rotation_track_interpolate(i, s))
			else:
				a.position_track_insert_key(k, t, src.position_track_interpolate(i, s))
	return a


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
		lib.add_animation(k, _timed(an, TIMES[k]) if TIMES.has(k) else an)
	ResourceSaver.save(lib, a[2], ResourceSaver.FLAG_COMPRESS)
	print("LIB ", a[2], " ", lib.get_animation_list().size(), " animations")
	n.free(); quit()
