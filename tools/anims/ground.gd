extends SceneTree
## Appoggia a terra i giocatori: le clip nascono con l'altezza di bacino di uno scheletro standard, ma le gambe di ognuno sono diverse.
## Prima il bacino si scala come le gambe (ricavato dalla posa ferma), poi ogni clip si sposta finché il punto più basso tocca il pavimento.
## Si può rilanciare: su clip già a posto non cambia nulla. Uso: $GODOT --headless --path . -s res://tools/anims/ground.gd -- marine p02_curling ...
const VARY := ["death", "get_up", "place_trap"]       # si va a terra o ci si rialza: lo spostamento segue la clip
const STEP := 6                      # un vertice ogni STEP: basta per suole, ginocchia, schiena

class Body:
	var sk: Skeleton3D
	var ap: AnimationPlayer
	var _vs: PackedVector3Array
	var _bo: PackedInt32Array
	var _we: PackedFloat32Array
	var _pick := []
	var _mi: MeshInstance3D
	var _bind := []

	func _init(n: Node3D) -> void:
		sk = n.find_children("*", "Skeleton3D", true, false)[0]
		ap = n.find_children("*", "AnimationPlayer", true, false)[0]
		_mi = n.find_children("*", "MeshInstance3D", true, false)[0]
		for l in ap.get_animation_library_list():
			ap.remove_animation_library(l)
		var a := _mi.mesh.surface_get_arrays(0)
		_vs = a[Mesh.ARRAY_VERTEX]; _bo = a[Mesh.ARRAY_BONES]; _we = a[Mesh.ARRAY_WEIGHTS]
		for i in _vs.size():
			if i % STEP == 0 or _vs[i].y < 0.05:
				_pick.append(i)
		for q in _mi.skin.get_bind_count():
			var b := _mi.skin.get_bind_bone(q)
			_bind.append(b if b >= 0 else sk.find_bone(_mi.skin.get_bind_name(q)))

	## Quota del punto più basso della mesh nella posa attuale.
	func low() -> float:
		var b := []
		for q in _bind.size():
			b.append(sk.get_bone_global_pose(_bind[q]) * _mi.skin.get_bind_pose(q))
		var k := _bo.size() / _vs.size(); var y := 9.0
		for i: int in _pick:
			var p := 0.0
			for j in k:
				var w := _we[i * k + j]
				if w > 0.0:
					p += ((b[_bo[i * k + j]] as Transform3D) * _vs[i]).y * w
			y = minf(y, p)
		return y

	## Punti più bassi lungo la clip.
	func lows(clip: String, n := 12) -> Array:
		ap.play(clip)
		var out := []
		for f in n:
			ap.seek(ap.get_animation(clip).length * f / float(n - 1), true)
			out.append(low())
		return out


## add: uno solo per tutta la clip, oltre a una serie di valori lungo la clip.
static func _shift(an: Animation, mul: float, add: Array) -> void:
	for t in an.get_track_count():
		if an.track_get_type(t) == Animation.TYPE_POSITION_3D and String(an.track_get_path(t).get_concatenated_subnames()) == "Hips":
			for k in an.track_get_key_count(t):
				var p: Vector3 = an.track_get_key_value(t, k)
				var u := an.track_get_key_time(t, k) / an.length * (add.size() - 1)
				var i := clampi(int(u), 0, add.size() - 1)
				an.track_set_key_value(t, k, Vector3(p.x, p.y * mul + lerpf(add[i], add[mini(i + 1, add.size() - 1)], u - i), p.z))


func _initialize() -> void:
	await process_frame
	for id in OS.get_cmdline_user_args():
		var n: Node3D = load("res://assets/characters/%s.glb" % id).instantiate(); root.add_child(n)
		var b := Body.new(n)
		var paths := {"": "res://assets/characters/%s_animations.tres" % id, "x": "res://assets/characters/%s_extra.res" % id}
		for l: String in paths:
			b.ap.add_animation_library(l, load(paths[l]))
		b.ap.play("pistol_idle"); b.ap.seek(0.0, true)
		var hips := b.sk.get_bone_global_pose(b.sk.find_bone("Hips")).origin.y
		var mul := (hips - b.low()) / hips
		var done := []
		for l: String in paths:
			for c in b.ap.get_animation_library(l).get_animation_list():
				_shift(b.ap.get_animation(c if l == "" else l + "/" + c), mul, [0.0])
		for l: String in paths:
			for c in b.ap.get_animation_library(l).get_animation_list():
				var full: String = c if l == "" else l + "/" + c
				var low := b.lows(full, 25 if c in VARY else 12)
				var add := []
				if c in VARY:
					for i in low.size():
						add.append(-(low[maxi(i - 1, 0)] + 2.0 * low[i] + low[mini(i + 1, low.size() - 1)]) / 4.0)
				else:
					low.sort()
					add.append(-low[3])                       # non il minimo: un piede che striscia un attimo non deve sollevare il resto
				_shift(b.ap.get_animation(full), 1.0, add)
				done.append("%s %s" % [c, "/".join([add[0], add[-1]].map(func(q: float) -> String: return "%+d" % roundi(q * 1000))) if c in VARY else "%+d" % roundi(add[0] * 1000)])
			ResourceSaver.save(b.ap.get_animation_library(l), paths[l], ResourceSaver.FLAG_COMPRESS if l == "x" else 0)
		print("A TERRA %s: gambe ×%.3f, ritocchi mm: %s" % [id, mul, ", ".join(done)])
		n.free()
	quit()
