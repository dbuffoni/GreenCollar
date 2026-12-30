extends SceneTree
## Turning on the spot while aiming: a foot on the floor must not slide or spin, and the barrel must still point where the player aims. Headless, --fixed-fps 60.
## The legs must also stay with the body: no foot far from the other, no torso far from the feet (bent = frames past 70 degrees).
## -- [hero=P02]     Prints, for each weapon and way of turning: how fast planted feet slide (cm/s) and spin (deg/s), steps taken, mean aim error (deg).
class Still extends Bot:
	var yaw := 0.0
	func think(_dt: float) -> Dictionary:
		return {"move": Vector2.ZERO, "fire": false, "fire_just": false, "sprint": false, "use": false, "use_just": false,
			"rotate": false, "topple": false, "reload": false, "trap": false, "ability": false, "aim": yaw}

var ways := {
	"still": func(_t: float) -> float: return 0.0,
	"sweep": func(t: float) -> float: return sin(t * 1.5) * 0.75,           # the flamethrower of the trailer
	"wide": func(t: float) -> float: return sin(t * 1.5) * 1.8,
	"round": func(t: float) -> float: return t * 2.5,
	"flick": func(t: float) -> float: return [0.0, 1.4, -1.2, 3.0][int(t / 0.9) % 4]}

func _initialize() -> void:
	Save.off = true
	seed(4)
	var who := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("hero="): who = a.substr(5)
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main); await process_frame
	if who != "": main.hero = who
	main._solo()
	for i in 10: await process_frame
	var w: World = main.world
	var p := w.me()
	w.god = true
	for id in w.items.keys(): w.cl_item_gone(id)
	for id in w.room.furn.keys(): w.cl_furn_gone(id)
	w.room.walls.clear()
	for i in w.room.kind.size():
		w.room.kind[i] = Room.FREE; w.room.reserved[i] = 0; w.room.owner_id[i] = -1
	var bot := Still.new(p)
	p.bot = bot
	p.teleport(Vector2(w.room.w, w.room.h) * 0.25)
	var sk: Skeleton3D = p._model.find_children("*", "Skeleton3D", true, false)[0]
	var bones := ["LeftToeBase", "LeftFoot", "RightToeBase", "RightFoot"].map(func(b: String) -> int: return sk.find_bone(b))
	var at := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var body := ["LeftFoot", "RightFoot", "Hips", "Chest"].map(func(b: String) -> int: return sk.find_bone(b))
	var face := [0.0, 0.0, 0.0, 0.0]                           # where feet, pelvis and chest look, compared with the model
	sk.skeleton_updated.connect(func() -> void:
		for i in 4:
			var q := (sk.get_bone_global_pose(body[i]).basis.orthonormalized() * sk.get_bone_global_rest(body[i]).basis.orthonormalized().inverse()).z
			face[i] = atan2(q.x, q.z)
		for i in 4: at[i] = sk.global_transform * sk.get_bone_global_pose(bones[i]).origin)
	var fails := 0
	for gun: String in ["flamer", "smg", "revolver", "bat"]:
		p.weapon = DB.weapon(gun)
		p.ammo[p.weapon] = [99, 99]
		var line := ""
		var bends: Array = []
		for way: String in ways:
			bot.yaw = ways[way].call(0.0)
			for i in 60: await process_frame
			w.phase_t = 0.0
			var track: Array = []
			var off := 0.0
			var bent := 0
			var twist := {"feet-pelvis": [9.0, -9.0], "feet-chest": [9.0, -9.0], "pelvis-chest": [9.0, -9.0], "left-right": [9.0, -9.0]}
			for i in 240:
				bot.yaw = ways[way].call(i / 60.0); await process_frame
				track.append(at.duplicate())
				var mid: float = face[0] + angle_difference(face[0], face[1]) * 0.5
				var now := {"feet-pelvis": angle_difference(face[2], mid), "feet-chest": angle_difference(face[3], mid), "pelvis-chest": angle_difference(face[3], face[2]), "left-right": angle_difference(face[1], face[0])}
				if absf(now["feet-chest"]) > 1.2: bent += 1
				for k: String in now: twist[k] = [minf(twist[k][0], now[k]), maxf(twist[k][1], now[k])]
				var d := -p._gun.global_basis.z
				off += absf(angle_difference(atan2(d.x, d.z), p.aim_yaw))
			var slid := 0.0; var spun := 0.0; var n := 0; var steps := 0
			for f in 2:
				var low := 9.0; var up := false
				for t: Array in track: low = minf(low, t[f * 2].y)
				for k in range(1, track.size()):
					var a: Vector3 = track[k - 1][f * 2]; var b: Vector3 = track[k][f * 2]
					if a.y < low + 0.01 and b.y < low + 0.01:
						var u: Vector3 = track[k - 1][f * 2 + 1]; var v: Vector3 = track[k][f * 2 + 1]
						slid += Vector2(b.x - a.x, b.z - a.z).length()
						spun += absf(angle_difference(atan2(a.x - u.x, a.z - u.z), atan2(b.x - v.x, b.z - v.z)))
						n += 1; up = false
					elif b.y > low + 0.02 and not up:
						up = true; steps += 1
			slid *= 6000.0 / maxi(n, 1); spun = rad_to_deg(spun) * 60.0 / maxi(n, 1); off = rad_to_deg(off / 240.0)
			var ok := slid < 4.0 and spun < 8.0 and n > 150 and off < (9.0 if way == "flick" else 5.0) and (steps > 0) == (way != "still")
			if gun == "bat": ok = slid < 4.0 and spun < 8.0 and n > 150              # a bat is not aimed with the barrel
			var apart: Array = twist["left-right"].map(func(v: float) -> float: return rad_to_deg(v))
			if apart[0] < 0.0 or apart[1] > (115.0 if way == "flick" else 75.0) or bent > (60 if way == "flick" else 0): ok = false      # legs that follow the body, not corkscrews
			if not ok: fails += 1
			bends.append("       %-6s bent %d" % [way, bent] + "".join(twist.keys().map(func(k: String) -> String: return "  %s %+d..%+d" % [k, roundi(rad_to_deg(twist[k][0])), roundi(rad_to_deg(twist[k][1]))])))
			line += "  %s %.1f/%.0f %dst %.0f°%s" % [way, slid, spun, steps, off, "" if ok else "!"]
		print("%-4s %-9s%s" % [who, gun, line])
		print("\n".join(bends))
	print("RESULT: ", "all ok" if fails == 0 else "%d ways of turning in which the feet skate or the legs twist" % fails)
	main.queue_free()
	await process_frame
	quit(fails)
