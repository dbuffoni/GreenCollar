extends SceneTree
## Presa di ogni mobile: misura mani e compenetrazioni mentre si spinge e si tira. -- [foglio.png] [tipi…]
## Senza immagine funziona anche headless. Con immagine: una riga per mobile (fermo, spinge ×2, tira ×2, ribaltato/girato).
const W := 330
const H := 330
const BODY := {"Head": 0.1, "Chest": 0.11, "Spine2": 0.11, "Hips": 0.12, "LeftShin": 0.045, "RightShin": 0.045, "LeftToeBase": 0.03, "RightToeBase": 0.03, "LeftForeArm": 0.03, "RightForeArm": 0.03, "LeftHand": 0.02, "RightHand": 0.02}
var fails := 0
var w: World
var p: Player
var sheet: Image
var sk: Skeleton3D
var worst := {}

## Quanto il corpo entra nella scatola vera del mobile (metri).
func pierce() -> Array:
	var n: Node3D = w.view.furn[p.grab if p.grab >= 0 else last]
	var bad := 0.0; var who := ""
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if m.mesh is QuadMesh: continue
		var inv := m.global_transform.affine_inverse()
		var faces: Array = tri[m.mesh] if tri.has(m.mesh) else _tris(m.mesh)
		for b in BODY:
			var c := inv * (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(b)).origin)
			var r: float = BODY[b]
			for k in range(0, faces.size(), 3):
				var q := Geometry3D.get_closest_point_to_segment(c, faces[k], faces[k + 1])
				var d := minf(_dist(c, faces[k], faces[k + 1], faces[k + 2]), c.distance_to(q))
				if r - d > bad: bad = r - d; who = b
	return [bad, who]
var tri := {}
var last := -1
func _tris(m: Mesh) -> Array:
	tri[m] = Array(m.get_faces()); return tri[m]
func _dist(p0: Vector3, a: Vector3, b: Vector3, c: Vector3) -> float:
	var n := (b - a).cross(c - a)
	if n.length() < 1e-9: return 9.0
	n = n.normalized(); var h := (p0 - a).dot(n); var q := p0 - n * h
	if (b - a).cross(q - a).dot(n) >= 0 and (c - b).cross(q - b).dot(n) >= 0 and (a - c).cross(q - c).dot(n) >= 0: return absf(h)
	return minf(p0.distance_to(Geometry3D.get_closest_point_to_segment(p0, b, c)), p0.distance_to(Geometry3D.get_closest_point_to_segment(p0, c, a)))

func snap(col: int, row: int) -> void:
	if sheet == null: return
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	var c := w.cam.unproject_position(p.global_position + Vector3(0, 0.9, 0))
	var side := im.get_height() * 0.62
	var r := Rect2i(Vector2i(c - Vector2.ONE * side / 2).clamp(Vector2i.ZERO, im.get_size() - Vector2i.ONE * int(side)), Vector2i.ONE * int(side))
	im = im.get_region(r); im.resize(W, H); im.convert(Image.FORMAT_RGB8)
	sheet.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(col * W, row * H))

func note(t: String, dt: float) -> void:
	for i in int(dt * 60):
		await process_frame
		if i % 4 == 0 and p._hands.weight > 0.98 and p.grab >= 0:
			var x := pierce()
			if not worst.has(t): worst[t] = [0.0, "", 0.0, 0]
			if x[0] > worst[t][0]: worst[t][0] = x[0]; worst[t][1] = x[1]
			worst[t][2] = maxf(worst[t][2], p._hands.error); worst[t][3] += 1

func _initialize() -> void:
	seed(3)
	var args := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return not a.begins_with("hero="))      # hero=P02: con quel personaggio
	var types: Array = Array(args.slice(1)) if args.size() > 1 else DB.FURN.keys()
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._solo()
	for i in 20: await process_frame
	w = main.world; w.god = true; p = w.me(); p.bot = null; p.set_process_input(false)
	sk = p._model.find_children("*", "Skeleton3D", true, false)[0]
	if args.size() > 0 and args[0].ends_with(".png"):
		sheet = Image.create(W * 6, H * types.size(), false, Image.FORMAT_RGB8)
		main.get_viewport().scaling_3d_scale = 1.0
	for row in types.size():
		var type: String = types[row]
		w.phase_t = 0.0; w.horde.list.clear()
		for id in w.room.furn.keys(): w.cl_furn_gone(id)
		for id in w.items.keys(): w.cl_item_gone(id)
		var c := spot()
		var f := {"id": 900 + row, "type": type, "c": c, "rot": 0, "toppled": false, "hp": 99999.0}
		w.room.add_furn(f); w.view.add_furn(w.room.furn[900 + row])
		var a := w.room.area_of(w.room.furn[900 + row])
		p.teleport(Vector2(a.get_center().x, a.end.y + 0.5)); p.aim_yaw = PI
		last = 900 + row
		w.cam.size = 4.2; w.cam_target = -PI / 2 + 0.55 if row % 2 == 0 else -PI / 2 + 0.55; w.cam_yaw = w.cam_target
		for i in 12: await process_frame
		if not p._take(last): print("  FAIL ", type, ": presa impossibile"); fails += 1; continue
		await note(type, 0.6); await snap(0, row)
		for dir in [Vector2(0, -1), Vector2(0, 1)]:
			drive = dir
			for k in 2:
				await note(type, 0.55); await snap((1 if dir.y < 0 else 3) + k, row)
		drive = Vector2.ZERO
		await note(type, 0.35)
		if DB.FURN[type].topple:
			p.act("topple"); p._topple_t = 0.42
			for i in 40: await process_frame
			p.aim_yaw = PI
			for i in 20: await process_frame
			if w.room.furn[last].toppled and p._take(last): await note(type + " a terra", 0.7)
		else:
			w.rpc_id(1, "sv_rotate", last); await note(type, 0.6)
		await snap(5, row)
		p.grab = -1
		for i in 15: await process_frame
	for t in worst:
		var x: Array = worst[t]
		var good: bool = x[0] < 0.06 and x[2] < 0.07 and x[3] > 3
		if not good: fails += 1
		print("  %s %-18s corpo dentro %.0f mm (%s)   mani a %.0f mm dalla presa" % ["ok  " if good else "FAIL", t, x[0] * 1000, x[1], x[2] * 1000])
	if sheet: sheet.save_png(args[0])
	print("RISULTATO: ", "tutto ok" if fails == 0 else "%d errori" % fails)
	quit(fails)

var drive := Vector2.ZERO
func _process(_d: float) -> bool:
	if p and p.grab >= 0 and drive != Vector2.ZERO and p._topple_t <= 0.0: p._push(drive)
	return false

## Una zona libera di 4 × 5 m per farci stare mobile e manovra.
func spot() -> Vector2i:
	for y in range(2, w.room.h - 11):
		for x in range(2, w.room.w - 8):
			var good := true
			for j in 11:
				for i in 8:
					if w.room.kind[w.room.idx(Vector2i(x + i, y + j))] != Room.FREE: good = false; break
				if not good: break
			if good: return Vector2i(x + 2, y + 4)
	return Vector2i(4, 4)
