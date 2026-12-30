class_name GadgetFx
extends Node3D
## What gadgets look like. Child of Gadgets; called on every computer by Gadgets.cl_show.
const PAPER := [Color(0.95, 0.93, 0.85), Color(1.0, 0.9, 0.35), Color(1.0, 0.62, 0.75), Color(0.6, 0.9, 1.0)]
const PARTY := [Color(1.0, 0.25, 0.3), Color(1.0, 0.8, 0.2), Color(0.3, 0.85, 0.45), Color(0.3, 0.6, 1.0), Color(0.9, 0.4, 1.0)]

var w: World
var _storms := {}            # peer -> {t, node}


func clear() -> void:
	for d: Dictionary in _storms.values():
		d.node.queue_free()
	_storms.clear()


static func up(p: Vector2, y := 1.1) -> Vector3:
	return Vector3(p.x, y, p.y)


func show_it(kind: String, q: int, pts: PackedVector2Array, v: float) -> void:
	var p := pts[0]
	match kind:
		"boom":
			w.fx.boom(up(p, 0.4), v)
			Sfx.at2("explosion", p, -4.0, 1.25)
		"shot":
			w.fx.tracer(up(p), up(pts[1]), false, "", false, "pistol")
			w.fx.blood(up(pts[1], 1.2), (pts[1] - p).normalized(), 0.6)
		"ding":
			Sfx.at2("reload_mag", p, 0.0, 1.4)
			w.fx.flash(up(p), Color(0.5, 1.0, 0.7), 2.5, 0.15)
		"note":
			_bits(up(p, 1.2), 1, PAPER, 0.8)
		"paper":
			_bits(up(p, 1.0), 6 + int(v) * 2, PAPER, 3.5)
		"confetti":
			_bits(up(p, 1.1), 22, PARTY, 3.0)
			Sfx.at2("burst", p, -6.0, 1.6)
		"cannon":
			_bits(up(p, 1.3), 46, PARTY, 7.0, up(pts[1]) - up(p))
			w.fx.shake = maxf(w.fx.shake, 0.2)
		"fuse":
			Sfx.at2("snap", p, -2.0, 1.4)
			w.fx.flash(up(p), Color(1.0, 0.5, 0.2), 2.0, 0.9)
		"bolt":
			w.fx.tracer(up(p), up(pts[1]), false, "bolt")
			Sfx.at2("swing", p, -4.0, 1.5)
		"nails":
			for i in int(v):
				w.fx.tracer(up(p + Vector2.from_angle(randf() * TAU) * 0.25, randf_range(0.7, 1.4)), up(pts[1]), false, "nail")
			w.fx.blood(up(p), (pts[1] - p).normalized(), 0.5)
			Sfx.at2("hit_metal", p, 2.0, 1.4)
		"pinned":
			w.fx.puff("sparks", up(p, 0.1), Vector3.UP, 0.8)
			Sfx.at2("snap", p, 2.0)
		"grenade":
			w.fx.grenade(up(p, 1.3), up(pts[1], 0.4), World._flight(p.distance_to(pts[1])))
			Sfx.at2("launcher", p, -5.0, 1.3)
		"mark":
			w.fx.flash(up(p, 1.5), Color(0.85, 1.0, 0.1), 1.6, 0.25)
		"stamp":
			w.fx.flash(up(p, 1.6), Color(1.0, 0.2, 0.2), 6.0, 0.35)
			_bits(up(p, 1.4), 12, [PAPER[0]], 3.0)
			Sfx.at2("place", p, 6.0, 0.7)
		"wired":
			for i in 4:
				var a := Vector2(randf_range(p.x, pts[1].x), randf_range(p.y, pts[1].y))
				w.fx.arc(up(a, randf_range(0.4, 1.5)), up(a + Vector2.from_angle(randf() * TAU) * 0.6, randf_range(0.1, 1.0)))
			Sfx.at2("shock", p, -6.0)
		"blackout":
			for i in range(1, pts.size()):
				w.fx.arc(up(p, 1.3), up(pts[i]))
			w.fx.flash(up(p, 2.2), Color(0.5, 0.8, 1.0), 14.0, 0.5)
			Sfx.at2("powerdown", p, 2.0)
			w.flicker = 1.1
		"lit":
			if w.hview.items.has(int(v)):
				w.fx.ignite(w.hview.items[int(v)], 3.0)
		"ball":
			var d := (pts[1] - p).normalized()
			w.fx.puff("smoke", up(p + d * 0.5), Vector3(d.x, 0.1, d.y), 2.0)
			w.fx.grenade(up(p, 1.2), up(pts[1], 1.0), p.distance_to(pts[1]) / 12.0)
			Sfx.at2("swing", p, 6.0, 0.6)
		"suck":
			for i in 10:
				var out := Vector2.from_angle(TAU * i / 10.0)
				w.fx.puff("smoke", up(p + out * v * 0.8, 0.5), Vector3(-out.x, 0.0, -out.y), 1.6)
			w.fx.flash(up(p, 0.8), Color(0.6, 0.5, 1.0), 6.0, 0.5)
			Sfx.at2("powerdown", p, 4.0, 1.6)
		"rise":
			w.fx.flash(up(p, 0.8), Color(0.3, 1.0, 0.35), 6.0, 0.6)
			Sfx.at2("scream", p, -6.0, 1.3)
		"wilt":
			w.hview.kill(int(v), Vector2.ZERO)
			w.fx.flash(up(p, 0.6), Color(0.3, 1.0, 0.35), 2.0, 0.4)
		"storm":
			_storm(q, v)


## Bits of paper in the air. dir: thrown that way instead of all around.
func _bits(p: Vector3, n: int, cols: Array, speed: float, dir := Vector3.ZERO) -> void:
	for i in n:
		var v := Vector3(randf_range(-1, 1), randf_range(0.1, 1.2), randf_range(-1, 1))
		if dir != Vector3.ZERO:
			v = v * 0.35 + dir
		w.fx.debris.add(p, v * speed * randf_range(0.4, 1.0), Vector3(randf_range(0.05, 0.09), 0.004, randf_range(0.05, 0.09)), cols.pick_random(), 2.5)


func _storm(q: int, r: float) -> void:
	if not w.players.has(q):
		return
	if not _storms.has(q):
		var n := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var b := BoxMesh.new()
		b.size = Vector3(0.15, 0.004, 0.21)
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.9
		b.material = m
		mm.mesh = b
		mm.instance_count = 46
		for i in 46:
			mm.set_instance_color(i, PAPER[i % 4] if i % 3 == 0 else PAPER[0])
		n.multimesh = mm
		add_child(n)
		_storms[q] = {"node": n, "t": 0.0, "r": r, "k": 0.0}
	_storms[q].t = 0.4


func _process(dt: float) -> void:
	for q: int in _storms.keys():
		var d: Dictionary = _storms[q]
		d.t -= dt
		if not w.players.has(q) or d.t <= 0.0 and d.k <= 0.02:
			d.node.queue_free()
			_storms.erase(q)
			continue
		d.k = move_toward(d.k, 1.0 if d.t > 0.0 else 0.0, dt * 3.0)
		var p: Player = w.players[q]
		d.node.position = up(p.pos, 0.0)
		var now := Time.get_ticks_msec() * 0.001
		var mm: MultiMesh = d.node.multimesh
		for i in mm.instance_count:
			var u := fmod(i * 0.618, 1.0)
			var a := now * (4.5 + 2.0 * u) + i * 2.4
			var r: float = d.r * (0.45 + 0.55 * u) * d.k
			var at := Vector3(cos(a) * r, 0.2 + fmod(i * 0.37 + now * 0.35, 1.0) * 1.9, sin(a) * r)
			mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(now * 5.0 + i, a, sin(a) * 1.2)).scaled(Vector3.ONE * maxf(d.k, 0.01)), at))
