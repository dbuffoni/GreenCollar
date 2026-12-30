class_name Walls
extends Node3D
## The walls you see: meshes, what hangs on them and the map of their damage. Looks only: walls always stop everyone,
## and every computer draws its own damage from the shots and blasts it already receives.
const PER_M := 32.0                    # points of the damage map in one metre
const WIDE := 1024
const TALL := 84
const NONE := 255                      # layer of the faces that take no damage
const BUDGET := 700                    # microseconds a frame spent on drawing damage: a crater takes a few frames, behind the fireball
enum { DEPTH, SOOT, BLOOD, HOLE }
const HUNG := {                        # what hangs on the walls: width, height, height of the middle, shots it takes
	"clock": [0.34, 0.34, 1.95, 1], "whiteboard": [1.5, 0.95, 1.55, 6], "synergy": [0.62, 0.82, 1.62, 2], "resilience": [0.62, 0.82, 1.62, 2],
	"employee": [0.5, 0.68, 1.6, 2], "notices": [1.1, 0.8, 1.58, 5], "vent": [0.6, 0.32, 2.28, 9], "alarm": [0.18, 0.24, 1.38, 2],
	"tv": [1.12, 0.66, 1.72, 2], "menu": [0.7, 0.95, 1.6, 3], "socket": [0.16, 0.09, 0.32, 9], "fuses": [0.55, 0.75, 1.55, 5],
}
const DECOR := [                       # by theme, in order of importance
	["synergy", "clock", "notices", "vent", "alarm", "employee"], ["notices", "clock", "fuses", "vent", "alarm"],
	["employee", "tv", "clock", "resilience", "alarm"], ["notices", "clock", "vent", "synergy", "alarm"],
	["resilience", "tv", "synergy", "clock", "employee"], ["fuses", "vent", "vent", "clock", "alarm", "fuses"],
	["menu", "clock", "tv", "employee", "alarm"], ["whiteboard", "tv", "clock", "synergy", "alarm"],
]

var room: Room
var mat := ShaderMaterial.new()
var faces: Array[Dictionary] = []      # {o, t, n: Vector2, long, layer, x, node}
var hung: Array[Dictionary] = []       # {node, face, id, x, y, half: Vector2, hp}
var layers: Array[PackedByteArray] = []
var _used := PackedInt32Array()        # points taken in each layer
var _map: Texture2DArray
var _jobs: Array[Dictionary] = []
var _dirty := {}


func begin(r: Room, tint: Texture2D) -> void:
	room = r
	mat.shader = load("res://src/wall.gdshader")
	mat.set_shader_parameter("room", Vector2(r.w, r.h) * Room.CELL)
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("texel", Vector2(1.0 / WIDE, 1.0 / TALL))
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	var finish := PackedInt32Array()
	for t in DB.THEMES:
		low.append(Vector3(t.low.r, t.low.g, t.low.b))
		high.append(Vector3(t.high.r, t.high.g, t.high.b))
		finish.append(t.finish)
	mat.set_shader_parameter("low", low)
	mat.set_shader_parameter("high", high)
	mat.set_shader_parameter("finish", finish)


## One stretch of wall from a to b (metres), `thick` wide, in two heights: the upper one can turn transparent.
func stretch(parent: Node3D, a: Vector2, b: Vector2, thick: float) -> void:
	var along := (b - a).normalized()
	var long := a.distance_to(b)
	var ends: Array[Dictionary] = []
	for s: float in [1.0, -1.0]:
		var n2 := Vector2(-along.y, along.x) * s
		var t := Vector2(n2.y, -n2.x)                       # up x n: the shader counts on it
		var o := (a if t.dot(along) > 0.0 else b) + n2 * thick * 0.5
		var mid := (a + b) * 0.5 + n2 * (thick * 0.5 + 0.1)
		var f := {"o": o, "t": t, "n": n2, "long": long, "layer": NONE, "x": 0, "node": parent}
		if room.inside(Room.cell_of(mid)):
			_place(f)
			faces.append(f)
		ends.append(f)
	for k in 2:
		var y0 := 0.0 if k == 0 else RoomView.BASE_H
		var y1 := RoomView.BASE_H if k == 0 else RoomView.WALL_H
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for f in ends:
			_quad(st, f, y0, y1)
		for s: float in [1.0, -1.0]:                        # the two ends
			var e: Vector2 = b if s > 0.0 else a
			var side := Vector2(-along.y, along.x) * thick * 0.5
			var n3 := Vector3(along.x, 0, along.y) * s
			_poly(st, [_v(e - side, y0), _v(e + side, y0), _v(e + side, y1), _v(e - side, y1)], n3, [Vector2(0, y0), Vector2(thick, y0), Vector2(thick, y1), Vector2(0, y1)])
		var w := Vector2(-along.y, along.x) * thick * 0.5
		_poly(st, [_v(a - w, y1), _v(b - w, y1), _v(b + w, y1), _v(a + w, y1)], Vector3.UP, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = mat
		if k == 1:
			mi.set_meta("top", RoomView.GHOST)
		parent.add_child(mi)


static func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


func _quad(st: SurfaceTool, f: Dictionary, y0: float, y1: float) -> void:
	var e: Vector2 = f.o + f.t * f.long
	var uv := [Vector2(0, y0), Vector2(f.long, y0), Vector2(f.long, y1), Vector2(0, y1)]
	_poly(st, [_v(f.o, y0), _v(e, y0), _v(e, y1), _v(f.o, y1)], Vector3(f.n.x, 0, f.n.y), uv, f.layer, f.x)


func _poly(st: SurfaceTool, v: Array, n3: Vector3, uv: Array, layer := NONE, x := 0) -> void:
	var order := [0, 1, 2, 0, 2, 3]
	if (v[1] - v[0]).cross(v[2] - v[0]).dot(n3) > 0.0:      # clockwise seen from the front
		order = [0, 2, 1, 0, 3, 2]
	for i: int in order:
		st.set_normal(n3)
		st.set_color(Color8(layer, 0, 0))
		st.set_uv(uv[i])
		st.set_uv2(Vector2((x + uv[i].x * PER_M) / WIDE, uv[i].y * PER_M / TALL))
		st.add_vertex(v[i])


func _place(f: Dictionary) -> void:
	var need := ceili(f.long * PER_M) + 4
	for i in _used.size():
		if _used[i] + need <= WIDE:
			f.layer = i
			f.x = _used[i]
			_used[i] += need
			return
	f.layer = _used.size()
	_used.append(need)


## After all the stretches: the map, and what hangs on the walls.
func finish() -> void:
	var imgs: Array[Image] = []
	for i in _used.size():
		var d := PackedByteArray()
		d.resize(WIDE * TALL * 4)
		layers.append(d)
		imgs.append(Image.create_from_data(WIDE, TALL, false, Image.FORMAT_RGBA8, d))
	_map = Texture2DArray.new()
	_map.create_from_images(imgs)
	mat.set_shader_parameter("harm", _map)
	_decorate()


# ---------- what hangs on the walls ----------
func _decorate() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([room.w, room.h, room.start])
	for i in room.rooms.size():
		var here := faces.filter(func(f: Dictionary) -> bool: return _spans(f, i))
		if here.is_empty():
			continue
		var want: Array = DECOR[room.themes[i]].duplicate()
		for k in 4:
			want.append("socket")
		for id: String in want:
			for attempt in 14:
				var f: Dictionary = here[rng.randi_range(0, here.size() - 1)]
				var x := rng.randf_range(0.0, f.long)
				if _free(f, x, HUNG[id], i):
					_hang(f, x, id)
					break


func _at(f: Dictionary, x: float, off: float) -> Vector2:
	return f.o + f.t * x + f.n * off


func _spans(f: Dictionary, i: int) -> bool:
	for k in 9:
		if room.room_at(_at(f, f.long * (k + 0.5) / 9.0, 0.25)) == i:
			return true
	return false


func _free(f: Dictionary, x: float, d: Array, i: int) -> bool:
	var half: float = d[0] * 0.5
	if x < half + 0.25 or x > f.long - half - 0.25:
		return false
	for k in 5:                                             # in this room, and nothing tall in front
		var p := _at(f, x + (k - 2) * 0.5 * (half + 0.1), 0.25)
		if room.room_at(p) != i or room.kind_at(p) >= Room.HIGH or (d[2] < 0.6 and room.kind_at(p) != Room.FREE):
			return false
	for o: Dictionary in room.entries + [room.exit]:
		if absf((o.pos - f.o).dot(f.n)) < 0.3 and absf((o.pos - f.o).dot(f.t) - x) < half + 1.1:
			return false
	for g in hung:
		if g.face == f and absf(g.x - x) < g.half.x + half + 0.25:
			return false
	return true


func _hang(f: Dictionary, x: float, id: String) -> void:
	var d: Array = HUNG[id]
	var node := RoomView.prop("wall_" + id)
	var p := _at(f, x, 0.002)
	node.position = Vector3(p.x, d[2], p.y)
	node.rotation.y = atan2(f.n.x, f.n.y)
	for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if d[2] > RoomView.BASE_H:
			m.set_meta("top", 1.0)                          # gone with the wall it hangs on: a lit screen would float in the air
	f.node.add_child(node)
	hung.append({"node": node, "face": f, "id": id, "x": x, "y": d[2], "half": Vector2(d[0], d[1]) * 0.5, "hp": d[3]})


## It comes off the wall and ends up flat on the floor.
func _drop(g: Dictionary, fx: Fx) -> void:
	hung.erase(g)
	var node: Node3D = g.node
	if g.half.x < 0.15:                                     # too small to matter: it just breaks
		node.queue_free()
	else:
		node.reparent(self)
		for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			m.transparency = 0.0
		var p := _at(g.face, g.x, g.half.y + randf_range(0.08, 0.3))
		var flat := Basis(Vector3.UP, atan2(g.face.n.x, g.face.n.y) + randf_range(-0.35, 0.35)) * Basis(Vector3.RIGHT, -PI / 2)
		var tw := create_tween().set_parallel()
		var t := sqrt(g.y / 4.9)
		tw.tween_property(node, "position", Vector3(p.x, 0.004, p.y), t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(node, "quaternion", flat.get_rotation_quaternion(), t)
	var at := _at(g.face, g.x, 0.08)
	var n3 := Vector3(g.face.n.x, 0, g.face.n.y)
	if g.id in ["clock", "tv", "synergy", "resilience", "employee", "alarm"]:
		fx.glass(Vector3(at.x, g.y, at.y), g.face.n, g.half * 2.0, 12)
	if g.id in ["tv", "fuses", "alarm"]:
		fx.puff("volts", Vector3(at.x, g.y, at.y), n3, 1.0)
	fx.puff("dust", Vector3(at.x, g.y, at.y), n3, 0.8)


# ---------- damage ----------
## The face at this point, or {}.
func face_at(p: Vector2, normal: Vector2) -> Dictionary:
	for f in faces:
		var v: Vector2 = p - f.o
		if f.n.dot(normal) > 0.7 and absf(v.dot(f.n)) < 0.12:
			var x := v.dot(f.t)
			if x >= 0.0 and x <= f.long:
				return f
	return {}


func depth(f: Dictionary, x: float, y: float) -> float:
	return layers[f.layer][_index(f, x, y)] / 255.0


func _index(f: Dictionary, x: float, y: float) -> int:
	return (clampi(int(y * PER_M), 0, TALL - 1) * WIDE + f.x + clampi(int(x * PER_M), 0, int(f.long * PER_M))) * 4


## A shot: a hole, and some paint and plaster gone. Returns how deep the wall already was there, -1 if it is not a wall.
func shot(p: Vector3, normal: Vector3, size: float, fx: Fx) -> float:
	var f := face_at(Vector2(p.x, p.z), Vector2(normal.x, normal.z))
	if f.is_empty():
		return -1.0
	var x: float = (Vector2(p.x, p.z) - f.o).dot(f.t)
	for g in hung:
		if g.face == f and absf(g.x - x) < g.half.x and absf(g.y - p.y) < g.half.y:
			g.hp -= 1
			if g.hp <= 0:
				_drop(g, fx)
			break
	var was := depth(f, x, p.y)
	_stamp(f, x, p.y, randf_range(0.08, 0.14) * (0.7 + 0.3 * size), DEPTH, 0.36 * (0.6 + 0.4 * size))
	_stamp(f, x, p.y, 0.055, HOLE, 1.0)
	return was


## A blast: a crater on every face it can see, soot around it, and whatever hangs nearby comes down.
func blast(p: Vector3, size: float, fx: Fx) -> void:
	var at := Vector2(p.x, p.z)
	var r := 1.05 + 0.75 * size
	for f in faces:
		var v: Vector2 = at - f.o
		var away := v.dot(f.n)
		var x := v.dot(f.t)
		if away < -0.05 or away > r * 1.5 or x < -r or x > f.long + r:
			continue
		var near := clampf(x, 0.05, f.long - 0.05)
		if room.walled(at, _at(f, near, 0.1)):
			continue
		var y := clampf(p.y + 0.45, 0.0, 1.2)
		var k := 1.0 - away / (r * 1.5)
		_stamp(f, x, y, r * (0.5 + 0.7 * k), SOOT, 1.05 * k)
		if away < r:
			_stamp(f, x, y, r * (0.35 + 0.65 * k), DEPTH, 1.25 * k)
			for i in int(16 * k * size):
				var q := _at(f, clampf(x + randfn(0.0, r * 0.35), 0.0, f.long), 0.06)
				var big := randf() < 0.45
				fx.debris.add(Vector3(q.x, randf_range(0.2, 1.6), q.y), Vector3(f.n.x, 0, f.n.y) * randf_range(0.6, 3.5) + Vector3(randf_range(-1, 1), randf_range(0.5, 2.5), randf_range(-1, 1)),
					Vector3(0.10, 0.065, 0.13) * randf_range(0.5, 1.1) if big else Vector3.ONE * randf_range(0.02, 0.06), Color(0.34, 0.14, 0.09) if big else Color(0.56, 0.54, 0.49), 40.0)
		for g: Dictionary in hung.duplicate():
			if g.face == f and Vector2(g.x - x, away).length() < r:
				_drop(g, fx)


func scorch(p: Vector2, normal: Vector2, y: float, r: float, much: float) -> void:
	var f := face_at(p, normal)
	if not f.is_empty():
		_stamp(f, (p - f.o).dot(f.t), y, r, SOOT, much)


func blood(p: Vector3, normal: Vector2, r: float) -> void:
	var f := face_at(Vector2(p.x, p.z), normal)
	if not f.is_empty():
		_stamp(f, (Vector2(p.x, p.z) - f.o).dot(f.t), p.y, r, BLOOD, 0.9)


func _stamp(f: Dictionary, x: float, y: float, r: float, what: int, much: float) -> void:
	if _jobs.size() > 400:
		return
	var c := Vector2(x, y) * PER_M
	var q := r * PER_M
	var drip := q * 1.6 if what == BLOOD else 0.0
	var x0 := maxi(0, floori(c.x - q))
	var x1 := mini(int(f.long * PER_M) + 1, ceili(c.x + q))
	var y1 := mini(TALL - 1, ceili(c.y + q))
	var row := maxi(0, floori(c.y - q - drip))
	if x1 >= x0 and y1 >= row:
		_jobs.append({"layer": f.layer, "off": f.x, "c": c, "r": q, "drip": drip, "x0": x0, "x1": x1, "y1": y1, "row": row, "what": what, "much": much * 255.0, "seed": randi() % 997})


func _process(_dt: float) -> void:
	draw_damage(BUDGET)


func draw_damage(budget: int) -> void:
	var t0 := Time.get_ticks_usec()
	var done := 0
	while done < _jobs.size() and Time.get_ticks_usec() - t0 < budget:
		var j := _jobs[done]
		_row(j)
		j.row += 1
		if j.row > j.y1:
			done += 1
	if done > 0:
		_jobs = _jobs.slice(done)
	if not _dirty.is_empty():                               # one layer a frame goes to the graphics card
		var i: int = _dirty.keys()[0]
		_dirty.erase(i)
		_map.update_layer(Image.create_from_data(WIDE, TALL, false, Image.FORMAT_RGBA8, layers[i]), i)


func _row(j: Dictionary) -> void:
	var d := layers[j.layer]
	layers[j.layer] = PackedByteArray()                     # the only owner: writing does not copy the whole layer
	var c: Vector2 = j.c
	var r2: float = j.r * j.r
	var dy: float = j.row + 0.5 - c.y
	var much: float = j.much
	var at: int = (j.row * WIDE + j.off + j.x0) * 4 + j.what
	for x in range(j.x0, j.x1 + 1):
		var dx: float = x + 0.5 - c.x
		var k := 1.0 - (dx * dx + dy * dy) / r2
		if j.drip > 0.0 and dy < 0.0 and absf(dx) < j.r * 0.7:      # blood runs down
			var run: int = (x * 7919 + j.seed * 31) % 11
			if run < 3 and -dy < j.drip * (0.5 + run * 0.3):
				k = maxf(k, 0.72)
		if k > 0.0:
			d[at] = mini(255, d[at] + int(much * k))
		at += 4
	layers[j.layer] = d
	_dirty[j.layer] = true
