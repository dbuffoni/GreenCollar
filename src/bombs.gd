class_name Bombs
extends Node3D
## Bombs are thrown: they fly in an arc, over furniture but never through a wall. The host decides where they land and what they do. Child of World, named "Bombs".
const REACH := 8.0
const FLIGHT := 0.55

var w: World
var _air: Array[Dictionary] = []      # server: {id, type, by, at, t, rings}
var _nodes := {}             # id -> {node, a, b, t, phone}
var _next := 0


func clear() -> void:
	_air.clear()
	for id: int in _nodes.keys():
		cl_bomb_gone(id)
	if w.server and w.horde:
		w.horde.lures.clear()


## Where it lands: at most REACH away, on the last free floor before a wall or the furniture aimed at.
func reach(from: Vector2, to: Vector2) -> Vector2:
	var v := (to - from).limit_length(REACH)
	var best := from
	var n := ceili(v.length() / 0.2)
	for i in range(1, n + 1):
		var q := from + v * (float(i) / n)
		if not w.room.inside(Room.cell_of(q)) or w.room.walled(from, q):
			break
		if w.room.kind_at(q) == Room.FREE:
			best = q
	return best


# ---------- host ----------
func throw(q: int, type: int, to: Vector2) -> void:
	var a: Vector2 = w.players[q].pos
	var b := reach(a, to)
	_next += 1
	_air.append({"id": _next, "type": type, "at": b, "t": FLIGHT, "rings": false})
	rpc("cl_bomb", _next, type, q, a, b)


func tick(dt: float) -> void:
	for b: Dictionary in _air.duplicate():
		b.t -= dt
		if b.t > 0.0:
			continue
		var d: Dictionary = DB.BOMBS[b.type]
		if d.id == "phone" and not b.rings:
			b.rings = true
			b.t = d.wait
			w.horde.lure(b.id, b.at, d.pull)
			continue
		_air.erase(b)
		w.horde.lures.erase(b.id)
		rpc("cl_bomb_gone", b.id)
		match d.id:
			"phone":
				w._blast(b.at, d.radius, d.dmg, 7.0)
				Friendly.blast(w, b.at, d.radius, d.dmg)
				w.rpc("cl_boom", b.at)
			"soda":
				for z in w.horde.in_radius(b.at, d.radius):
					w.horde.damage(z, d.dmg, (z.pos - b.at).normalized(), 10.0, 0.6)
				Friendly.blast(w, b.at, d.radius, d.dmg)
				w.zones.add("soda", b.at)
				rpc("cl_burst", d.id, b.at)
			_:
				w.zones.add(d.zone, b.at)
				rpc("cl_burst", d.id, b.at)


# ---------- everyone ----------
@rpc("authority", "call_local", "reliable")
func cl_bomb(id: int, type: int, q: int, a: Vector2, b: Vector2) -> void:
	if w.room == null:
		return
	var n := Node3D.new()
	var m := RoomView.prop(DB.BOMBS[type].id)
	m.scale = Vector3.ONE * 1.25
	n.add_child(m)
	add_child(n)
	_nodes[id] = {"node": n, "a": Vector3(a.x, 1.4, a.y), "b": Vector3(b.x, 0.0, b.y), "t": 0.0, "phone": DB.BOMBS[type].id == "phone", "ring": 0.0}
	if w.players.has(q):
		w.players[q].swing()
	Sfx.at2("swing", a, 0.0, 0.85)


@rpc("authority", "call_local", "reliable")
func cl_bomb_gone(id: int) -> void:
	if _nodes.has(id):
		_nodes[id].node.queue_free()
		_nodes.erase(id)


@rpc("authority", "call_local", "reliable")
func cl_burst(what: String, p: Vector2) -> void:
	if w.room == null:
		return
	var at := Vector3(p.x, 0.3, p.y)
	match what:
		"soda":
			for i in 8:
				w.fx.puff("fizz", at, Vector3.UP + Vector3(cos(i * 0.785), 0, sin(i * 0.785)), 1.6)
			Sfx.at2("soda", p, 4.0)
			Sfx.at2("splash", p, 6.0, 1.3)
		"coffee":
			for i in 5:
				w.fx.puff("fizz", at, Vector3(randf_range(-1, 1), 1.2, randf_range(-1, 1)), 1.2)
			Sfx.at2("splash", p, 8.0)
		"toner":
			for i in 6:
				w.fx.puff("toner", at, Vector3(randf_range(-1, 1), 0.5, randf_range(-1, 1)), 1.4)
			Sfx.at2("burst", p, -4.0, 1.5)


func _process(dt: float) -> void:
	for id: int in _nodes:
		var d: Dictionary = _nodes[id]
		d.t += dt
		var u: float = minf(1.0, d.t / FLIGHT)
		d.node.position = d.a.lerp(d.b, u) + Vector3(0, sin(u * PI) * 1.3, 0)
		if u < 1.0:
			d.node.rotation = Vector3(d.t * 9.0, 0, d.t * 4.0)
		elif d.phone:                                  # it rings: the handset jumps
			d.ring -= dt
			if d.ring <= 0.0:
				d.ring = 1.0
				Sfx.at2("ring", Vector2(d.b.x, d.b.z), 4.0)
			d.node.rotation = Vector3(0, 0, sin(d.t * 55.0) * 0.12 if d.ring > 0.4 else 0.0)
