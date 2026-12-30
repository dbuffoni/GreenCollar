extends SceneTree
## Feet on the ground and posture of every player, on the real posed mesh. -- [marine p02_curling ...]   (headless)
## Prints per clip the height of the lowest point (mm): close to 0 = grounded; negative = sinking.
const CLIPS := ["idle", "walk", "run", "pistol_idle", "pistol_shoot", "x/rifle_run", "x/push_desk", "x/place_trap", "x/revive", "x/get_up", "death"]
func _initialize() -> void:
	await process_frame
	var ids: Array = Array(OS.get_cmdline_user_args())
	if ids.is_empty(): ids = DB.HEROES.map(func(h: Dictionary) -> String: return h.id)
	var fails := 0
	for id: String in ids:
		var n: Node3D = load("res://assets/characters/%s.glb" % id).instantiate(); root.add_child(n)
		var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
		var ap: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
		for l in ap.get_animation_library_list(): ap.remove_animation_library(l)
		ap.add_animation_library("", load("res://assets/characters/%s_animations.tres" % id)); ap.add_animation_library("x", load("res://assets/characters/%s_extra.res" % id))
		var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
		var arr := mi.mesh.surface_get_arrays(0); var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]; var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var k := bo.size() / vs.size(); var low := []
		for i in vs.size(): if vs[i].y < 0.14 or i % 6 == 0: low.append(i)
		var line := []
		for c: String in CLIPS:
			ap.play(c); var y := 9.0; var mean := 0.0
			for f in 8:
				ap.seek(ap.get_animation(c).length * f / 8.0, true)
				var b := []
				for q in mi.skin.get_bind_count():
					var bi := mi.skin.get_bind_bone(q)
					if bi < 0: bi = sk.find_bone(mi.skin.get_bind_name(q))
					b.append(sk.get_bone_global_pose(bi) * mi.skin.get_bind_pose(q))
				var at := 9.0
				for i: int in low:
					var p := Vector3.ZERO
					for j in k: if we[i * k + j] > 0.0: p += (b[bo[i * k + j]] as Transform3D) * vs[i] * we[i * k + j]
					at = minf(at, p.y)
				mean += at / 8.0; y = minf(y, at)
			line.append("%s %+d/%+d" % [c.trim_prefix("x/"), roundi(y * 1000), roundi(mean * 1000)])
			if absf(mean) > 0.04: fails += 1
		ap.play("pistol_idle"); ap.seek(0.0, true)
		var chest := sk.get_bone_global_pose(sk.find_bone("Chest")).origin; var foot := (sk.get_bone_global_pose(sk.find_bone("LeftFoot")).origin + sk.get_bone_global_pose(sk.find_bone("RightFoot")).origin) * 0.5
		print("%s  lowest/average mm: %s   chest ahead of the feet %d mm" % [id, "  ".join(line), roundi((chest.z - foot.z) * 1000)])
		n.free()
	print("RESULT: ", "all ok" if fails == 0 else "%d clips with floating or sinking feet" % fails)
	quit(fails)
