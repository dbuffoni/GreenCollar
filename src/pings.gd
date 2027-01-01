class_name Pings
extends Node3D
## Signals between colleagues: a mark on the floor with a name and a colour, gone after five seconds. They change nothing in the game. Child of World, named "Pings".
const SECS := 5.0
const RATE := 1.0            # a second, after the first two
const KINDS: Array[Dictionary] = [
	{"id": "move", "name": "Move here"}, {"id": "barricade", "name": "Barricade here"}, {"id": "supplies", "name": "Supplies here"},
	{"id": "danger", "name": "Danger"}, {"id": "help", "name": "Need assistance"}, {"id": "exit", "name": "Head to the exit"},
]

var w: World
var list: Array[Dictionary] = []      # {q, kind, pos, t, node}
var _credit := {}            # server: peer -> [signals left, when]


@rpc("any_peer", "call_local", "reliable")
func sv_ping(kind: int, p: Vector2) -> void:
	var q := w._caller()
	if kind < 0 or kind >= KINDS.size() or not p.is_finite() or not w.players.has(q) or w.room == null or w.phase > World.P.SIEGE or not w.room.inside(Room.cell_of(p)):
		return
	var c: Array = _credit.get(q, [2.0, w.clock])
	c[0] = minf(2.0, c[0] + (w.clock - c[1]) * RATE)
	c[1] = w.clock
	_credit[q] = c
	if c[0] < 1.0:
		return
	c[0] -= 1.0
	rpc("cl_ping", q, kind, p)


## The signal a player means with a tap: what is under the finger decides.
func guess(p: Vector2) -> int:
	if w.exit_open and w.in_square(p):
		return 5
	if not w.room.depot.is_empty() and p.distance_to(w.room.depot.out) < 1.0 or w.items.values().any(func(i: Dictionary) -> bool: return i.pos.distance_to(p) < 0.7):
		return 2
	if w.hview.items.values().any(func(v: HordeView.V) -> bool: return v.pos.distance_to(p) < 0.9):
		return 3
	return 0


@rpc("authority", "call_local", "reliable")
func cl_ping(q: int, kind: int, p: Vector2) -> void:
	if w.room == null or not w.players.has(q):
		return
	for o: Dictionary in list.filter(func(e: Dictionary) -> bool: return e.q == q and e.kind == kind):      # the same one again moves
		_drop(o)
	var who: Player = w.players[q]
	var col := Player.RINGS[who.slot]
	var n := Node3D.new()
	n.position = Vector3(p.x, 0.05, p.y)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.34
	tm.outer_radius = 0.42
	ring.mesh = tm
	ring.scale.y = 0.15
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.no_depth_test = true
	ring.material_override = m
	n.add_child(ring)
	var l := Label3D.new()
	l.text = "%s\n%s" % [KINDS[kind].name, who.called()]
	l.font = Ui.bold()
	l.font_size = 44
	l.outline_size = 14
	l.pixel_size = 0.0052
	l.modulate = col
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position.y = 1.0
	n.add_child(l)
	add_child(n)
	list.append({"q": q, "kind": kind, "pos": p, "t": SECS, "node": n})
	if who.local or Save.option("pings", true):
		Sfx.ui("ping")


func _drop(o: Dictionary) -> void:
	o.node.queue_free()
	list.erase(o)


func clear() -> void:
	for o: Dictionary in list.duplicate():
		_drop(o)


func _process(dt: float) -> void:
	for o: Dictionary in list.duplicate():
		o.t -= dt
		o.node.get_child(0).scale = Vector3(1, 0.15, 1) * (1.0 + 0.12 * sin(o.t * 6.0) * float(not Fx.calm))
		if o.t <= 0.0:
			_drop(o)
