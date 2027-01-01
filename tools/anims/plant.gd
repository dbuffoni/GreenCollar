extends SceneTree
## Keeps the foot that stands on the floor where it is for the whole clip, moving the hips instead. Run it after importing, on the kick of every character:
## $GODOT --headless --path . -s res://tools/anims/plant.gd -- kick LeftFoot marine p02_curling p03_recovery p04_runner
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	for who in a.slice(2):
		var path := "res://assets/characters/%s_extra.res" % who
		var lib: AnimationLibrary = load(path)
		var an: Animation = lib.get_animation(a[0])
		var scene: Node = load("res://assets/characters/%s.glb" % who).instantiate()
		var sk: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
		var hips := -1
		for t in an.get_track_count():
			if an.track_get_type(t) == Animation.TYPE_POSITION_3D and String(an.track_get_path(t)).ends_with(":Hips"): hips = t
		var fixed: Array[Vector3] = []
		var first := Vector3(0.08, 0, -0.02)              # almost under the body
		var slid := 0.0
		for k in an.track_get_key_count(hips):
			var time := an.track_get_key_time(hips, k)
			for t in an.get_track_count():
				var b := sk.find_bone(String(an.track_get_path(t).get_concatenated_subnames()))
				if b < 0: continue
				match an.track_get_type(t):
					Animation.TYPE_ROTATION_3D: sk.set_bone_pose_rotation(b, an.rotation_track_interpolate(t, time))
					Animation.TYPE_POSITION_3D: sk.set_bone_pose_position(b, an.position_track_interpolate(t, time))
			var foot := sk.get_bone_global_pose(sk.find_bone(a[1])).origin
			var off := Vector3(foot.x - first.x, 0, foot.z - first.z)
			slid = maxf(slid, off.length())
			fixed.append(an.track_get_key_value(hips, k) - off)
		for k in fixed.size(): an.track_set_key_value(hips, k, fixed[k])
		ResourceSaver.save(lib, path, ResourceSaver.FLAG_COMPRESS)
		print("%s: %s planted, it was up to %.2f m away" % [who, a[0], slid])
		scene.free()
	quit()
