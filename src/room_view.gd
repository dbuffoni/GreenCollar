class_name RoomView
extends Node3D
## Look of the room: floor, walls cut away towards the camera, furniture, entrances, traps.

const WALL_H := 2.6
const BASE_H := 1.05         # the lower part of a wall always stays solid: you can see there is no way through
const GHOST := 0.86          # transparency of the upper part when the wall blocks the view

## Real size of a model, to put hands on it and keep distances.
class Hull:
	var half: Vector2          # half width and half depth in the world
	func face(n: Vector2) -> float:
		return absf(n.x) * half.x + absf(n.y) * half.y

const PANE := [Vector2(0.34, 0.80), 0.37, 1.45]      # glass of a door leaf: size, distance from the middle, height
const WEAR := [0.0, 0.22, 0.50, 0.68, 0.84, 1.0]      # what the glass looks like after each stage: cracks, more cracks, holes, splinters

const TWIN := ["desk", "bookshelf", "partition"]      # these come in two versions of the same size: the number of the piece decides, so everybody sees the same

static var _boxes := {}

static func box_of(type: String) -> AABB:
	if not _boxes.has(type):
		var n := prop(type)
		var bb := AABB()
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var x := Transform3D.IDENTITY
			var q: Node = m
			while q is Node3D:
				x = (q as Node3D).transform * x
				q = q.get_parent()
			bb = x * m.get_aabb() if bb.size == Vector3.ZERO else bb.merge(x * m.get_aabb())
		n.free()
		_boxes[type] = bb
	return _boxes[type]


## Weapons and traps loaded in the background while somebody reads the menu, and kept: no hitch when one appears for the first time.
static func warm() -> void:
	if DisplayServer.get_name() == "headless" or not _warm.is_empty():
		return
	for f in ResourceLoader.list_directory("res://assets/props"):
		if f.ends_with(".glb"):
			_warm.append("res://assets/props/" + f)
			ResourceLoader.load_threaded_request(_warm[-1])


static func cool() -> void:
	for f in _warm:
		ResourceLoader.load_threaded_get(f)
	_warm.clear()


static func skin(f: Dictionary) -> Hull:
	var b := box_of(f.type)
	var s := Hull.new()
	s.half = Vector2(b.size.x, b.size.y if f.toppled else b.size.z) * 0.5
	if f.type == "plant":
		s.half = Vector2(0.16, 0.16)                 # the pot counts, not the leaves
	if f.rot % 2 == 1:
		s.half = Vector2(s.half.y, s.half.x)
	return s

var room: Room
var furn := {}        # id -> Node3D
var sides: Array[Node3D] = []
var entry_nodes: Array[Dictionary] = []
var inner: Array[Dictionary] = []
var depot: Node3D              # the ammunition cabinet
var _lamp: MeshInstance3D
var _screen: Label3D
var items := {}
var turrets := {}
static var _warm: Array[String] = []
var traps := {}
var floor_mat: ShaderMaterial
var walls: Walls
var exit_light: OmniLight3D
var exit_square: MeshInstance3D
var _t := 0.0
var _flicker: Array[OmniLight3D] = []

static func prop(n: String) -> Node3D:
	if n == "canister":                                  # the same extinguisher you wield, upright and furniture-sized
		var o := Node3D.new()
		var e: Node3D = load("res://assets/props/extinguisher.glb").instantiate()
		e.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.55), Vector3(0, 0.465, 0.12))
		o.add_child(e)
		return o
	var m: Node3D = load("res://assets/props/%s.glb" % n).instantiate()
	if n == "fan":
		var blades := Blades.new()
		blades.add_child(load("res://assets/props/fan_blades.glb").instantiate())
		m.add_child(blades)
	return m


func _square() -> MeshInstance3D:
	exit_square = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Balance.SQUARE
	exit_square.mesh = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.2, 1.0, 0.45, 0.42)
	exit_square.material_override = m
	exit_square.position = Vector3(0, 0.035, Balance.SQUARE.y * 0.5 + 0.1)
	exit_square.visible = false
	return exit_square


func build(r: Room) -> void:
	room = r
	for c in get_children():
		c.queue_free()
	_side_g.clear()
	furn.clear(); sides.clear(); entry_nodes.clear(); traps.clear(); _flicker.clear(); inner.clear(); items.clear(); _sway.clear(); turrets.clear()
	var size := Vector2(r.w, r.h) * Room.CELL
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	fl.mesh = pm
	fl.position = Vector3(size.x / 2, 0, size.y / 2)
	floor_mat = ShaderMaterial.new()
	floor_mat.shader = load("res://src/floor.gdshader")
	floor_mat.set_shader_parameter("room", size)
	fl.material_override = floor_mat
	add_child(fl)
	var img := Image.create(r.w, r.h, false, Image.FORMAT_RGBAF)
	img.fill(Color(0.1, 0.1, 0.11, -1.0))
	for i in r.rooms.size():
		var c: Color = DB.THEMES[r.themes[i]].floor
		c.a = r.themes[i]
		img.fill_rect(r.rooms[i], c)
	var tint := ImageTexture.create_from_image(img)
	floor_mat.set_shader_parameter("tint", tint)
	_floors(r)
	walls = Walls.new()
	add_child(walls)
	walls.begin(r, tint)
	for s in 4:
		var side := Node3D.new()
		add_child(side)
		sides.append(side)
		var length := size.x if s % 2 == 0 else size.y
		var cuts: Array = []
		for o in r.entries + [r.exit]:
			if o.side == s:
				cuts.append((o.at + 0.5) * Room.CELL)
		cuts.sort()
		var a := -0.2
		for c: float in cuts + [length + 0.2 + 0.8]:
			var b := c - 0.8
			if b > a:
				var o: float = [-0.1, size.x + 0.1, size.y + 0.1, -0.1][s]
				walls.stretch(side, Vector2(a, o) if s % 2 == 0 else Vector2(o, a), Vector2(b, o) if s % 2 == 0 else Vector2(o, b), 0.2)
			a = c + 0.8
	for e in r.entries + [r.exit]:
		var is_exit: bool = e.type == "exit"
		var node := Node3D.new()
		node.position = Vector3(e.pos.x, 0, e.pos.y) - Vector3(e.dir.x, 0, e.dir.y) * 0.1
		node.rotation.y = atan2(e.dir.x, e.dir.y)
		add_child(node)
		node.add_child(prop("exit_frame" if is_exit else e.type + "_frame"))
		var leaf := prop("door" if is_exit else e.type)
		node.add_child(leaf)
		var glass := panes(leaf) if e.type in ["door", "exit"] else []
		var l := OmniLight3D.new()
		l.light_color = Color(0.2, 1, 0.4) if is_exit else Color(1, 0.15, 0.08)
		l.light_energy = 1.4
		l.omni_range = 4.0
		l.position = Vector3(0, 2.2, 0.8)
		node.add_child(l)
		if is_exit:
			exit_light = l
			exit_light.light_energy = 0.1
			node.add_child(_square())
			var sign3d := Label3D.new()
			sign3d.text = L10n.text("sign.exit")
			sign3d.font_size = 96 if sign3d.text.length() < 5 else 70      # the plate is as wide as the door
			sign3d.outline_size = 12
			sign3d.pixel_size = 0.0021
			sign3d.modulate = Color(0.95, 1.0, 0.96)
			sign3d.outline_modulate = Color(0.01, 0.16, 0.06)
			sign3d.position = Vector3(0, 2.42, 0.165)
			node.add_child(sign3d)
		entry_nodes.append({"leaf": leaf, "light": l, "node": node, "glass": glass, "wear": 0.0, "open": false})
	_depot(r)
	for f in r.furn.values():
		add_furn(f)
	for i in r.rooms.size():
		var c := Vector2(r.rooms[i].position) * Room.CELL
		var s := Vector2(r.rooms[i].size) * Room.CELL
		for k in 2:                              # two ceiling lights along the longer side
			var l := OmniLight3D.new()
			var t := 0.27 + 0.46 * k
			l.position = Vector3(c.x + s.x * (t if s.x >= s.y else 0.5), 2.7, c.y + s.y * (0.5 if s.x >= s.y else t))
			l.light_color = DB.THEMES[r.themes[i]].light
			l.light_energy = 2.0
			l.omni_range = 6.5
			l.omni_attenuation = 1.2
			add_child(l)
			_flicker.append(l)
	_inner_walls()
	walls.finish()


## The ammunition cabinet, with its lamp and the seconds on its screen.
func _depot(r: Room) -> void:
	depot = null
	if r.depot.is_empty():
		return
	depot = prop("dispenser")
	depot.position = Vector3(r.depot.pos.x, 0, r.depot.pos.y)
	depot.rotation.y = atan2(r.depot.dir.x, r.depot.dir.y)
	add_child(depot)
	_lamp = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.055
	ball.height = 0.11
	_lamp.mesh = ball
	_lamp.position = Vector3(0, 1.87, -0.02)
	var m := StandardMaterial3D.new()
	m.emission_enabled = true
	_lamp.material_override = m
	_lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := OmniLight3D.new()
	l.omni_range = 2.6
	_lamp.add_child(l)
	depot.add_child(_lamp)
	_screen = Label3D.new()
	_screen.font = Ui.bold()
	_screen.font_size = 64
	_screen.outline_size = 0
	_screen.pixel_size = 0.0014
	_screen.position = Vector3(0.295, 1.235, 0.222)
	depot.add_child(_screen)
	cabinet(true, false)


## ready: a box is waiting. out: it has just come out.
func cabinet(ready: bool, out: bool) -> void:
	if depot == null:
		return
	var col := Color(0.25, 1.0, 0.45) if ready else Color(1.0, 0.55, 0.12)
	var m: StandardMaterial3D = _lamp.material_override
	m.albedo_color = col
	m.emission = col
	m.emission_energy_multiplier = 3.0 if ready else 1.2
	var l: OmniLight3D = _lamp.get_child(0)
	l.light_color = col
	l.light_energy = 1.3 if ready else 0.45
	_screen.modulate = col
	if out and not items.is_empty():                     # the box slides out of the mouth and lands on the floor
		var n: Node3D = items.values()[-1].get_node("M")
		var to := n.position
		n.position = Vector3(-room.depot.dir.x, 0, -room.depot.dir.y) * 0.62 + Vector3(0, 0.55, 0)
		var tw := n.create_tween()
		tw.tween_property(n, "position", to, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## What is written on the screen of the cabinet.
func cabinet_text(t: String) -> void:
	if depot and _screen.text != t:
		_screen.text = t


## Coverings, and a rug where people are meant to feel at home.
func _floors(r: Room) -> void:
	var cover := PackedInt32Array()
	for t in DB.THEMES:
		cover.append(t.cover)
	var rugs := PackedVector4Array()
	var cols := PackedVector3Array()
	for i in 8:
		var on: bool = i < r.rooms.size() and DB.THEMES[r.themes[i]].has("rug")
		var c := (Vector2(r.rooms[i].position) + Vector2(r.rooms[i].size) * 0.5) * Room.CELL if on else Vector2.ZERO
		var half := (Vector2(r.rooms[i].size) * Room.CELL * 0.27).min(Vector2(2.6, 2.6)) if on else Vector2.ZERO
		var k: Color = DB.THEMES[r.themes[i]].rug if on else Color.BLACK
		rugs.append(Vector4(c.x, c.y, half.x, half.y))
		cols.append(Vector3(k.r, k.g, k.b))
	floor_mat.set_shader_parameter("cover", cover)
	floor_mat.set_shader_parameter("rugs", rugs)
	floor_mat.set_shader_parameter("rug_colour", cols)


## Inner walls: one node per wall, tall or lowered depending on where the player is.
func _inner_walls() -> void:
	for wl in room.walls:
		var n := Node3D.new()
		add_child(n)
		inner.append({"node": n, "vert": wl.vert, "pos": (wl.at + 0.5) * Room.CELL, "a": wl.a * Room.CELL, "b": wl.b * Room.CELL, "g": 0.0})
		var ds: Array = wl.doors.duplicate()
		ds.sort()
		var a: int = wl.a
		for d: int in ds + [wl.b]:
			if d > a:
				var p: float = inner[-1].pos
				walls.stretch(n, Vector2(p, a * Room.CELL) if wl.vert else Vector2(a * Room.CELL, p), Vector2(p, d * Room.CELL) if wl.vert else Vector2(d * Room.CELL, p), 0.5)
			if d < wl.b:
				var f := prop("doorway")
				var t: float = (d + 1.5) * Room.CELL
				f.position = Vector3(inner[-1].pos, 0, t) if wl.vert else Vector3(t, 0, inner[-1].pos)
				f.rotation.y = PI / 2 if wl.vert else 0.0
				n.add_child(f)
			a = d + 3


## Walls between camera and room stay standing: only the upper part turns transparent, like glass.
func cutaway(cam_dir: Vector2, p: Vector2, dt: float) -> void:
	for i in inner:
		var side: float = (i.pos - p.x) * cam_dir.x if i.vert else (i.pos - p.y) * cam_dir.y
		_ghost(i.node, i, side > -0.2, dt)
	var inward := [Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0)]
	_side_g.resize(sides.size())
	for s in sides.size():
		if _side_g[s] == null:
			_side_g[s] = {"g": 0.0}
		_ghost(sides[s], _side_g[s], inward[s].dot(cam_dir) < -0.1, dt)
	var all: Array = room.entries + [room.exit]
	for i in entry_nodes.size():
		_ghost(entry_nodes[i].node, entry_nodes[i], all[i].dir.dot(cam_dir) < -0.1, dt)


func _ghost(n: Node3D, state: Dictionary, on: bool, dt: float) -> void:
	var old: float = state.get("g", 0.0)
	var g := move_toward(old, 1.0 if on else 0.0, dt * 4.0)
	if g == old and state.has("set"):
		return
	state["g"] = g
	state["set"] = true
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var part: float = m.get_meta("top") if m.has_meta("top") else (0.0 if m.get_parent() == n else 0.55)      # jambs and door leaves halfway
		m.transparency = g * part


var _side_g := []


func add_furn(f: Dictionary) -> void:
	var n := Node3D.new()
	var m := prop(f.type + "_b" if f.type in TWIN and f.id % 2 == 1 else f.type)
	m.name = "M"
	n.add_child(m)
	add_child(n)
	furn[f.id] = n
	place_furn(f, 0.0)


func place_furn(f: Dictionary, dur: float) -> void:
	var n: Node3D = furn[f.id]
	var r := room.rect_of(f)
	var mid := (Vector2(r.position) + Vector2(r.size) * 0.5) * Room.CELL
	var pos := Vector3(mid.x, 0, mid.y)
	var yaw: float = f.rot * PI / 2
	var m: Node3D = n.get_node("M")
	if n.has_meta("tw") and n.get_meta("tw").is_valid():      # the previous movement may still be ending: this one takes over
		n.get_meta("tw").kill()
	var mt := Transform3D.IDENTITY
	if f.toppled:
		var d: Dictionary = DB.FURN[f.type]
		mt = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.24, -d.tall / 2))
	if dur <= 0.0:
		n.position = pos
		n.rotation.y = yaw
		m.transform = mt
		return
	var tw := create_tween().set_parallel()
	n.set_meta("tw", tw)
	tw.tween_property(n, "position", pos, dur)
	tw.tween_property(n, "rotation:y", n.rotation.y + angle_difference(n.rotation.y, yaw), dur)
	tw.tween_property(m, "transform", mt, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


var _sway := {}           # id -> swing: damped spring, a = tilt (radians) in world direction
var _bars := {}           # id -> resistance bar, visible for a while after every hit

## Hit on furniture: it jolts, leans more and more as it gives way and shows how much is left.
func hurt_furn(id: int, left: float, dir := Vector2.ZERO) -> void:
	if not furn.has(id):
		return
	var f: Dictionary = room.furn[id]
	if not f.toppled:
		var s: Dictionary = _sway.get_or_add(id, {"a": Vector2.ZERO, "v": Vector2.ZERO, "rest": Vector2.ZERO})
		var push := (dir if dir != Vector2.ZERO else Vector2.from_angle(randf() * TAU)).rotated(randf_range(-0.35, 0.35))
		var tall: float = DB.FURN[f.type].tall                     # tall and light ones swing more
		s.v += push * clampf(0.55 + tall * 0.75, 0.8, 1.9) * (0.75 + 0.6 * (1.0 - left))
		s.rest = push * 0.05 * (1.0 - left)
	if not _bars.has(id) or not is_instance_valid(_bars[id].node):
		var n := Node3D.new()
		for k in 2:
			var q := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(0.8, 0.09)
			q.mesh = qm
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			mat.billboard_keep_scale = true
			mat.no_depth_test = true
			mat.render_priority = 5 + k
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color = Color(0, 0, 0, 0.6)
			q.material_override = mat
			q.name = "Q%d" % k
			n.add_child(q)
		n.position.y = (0.5 if f.toppled else box_of(f.type).size.y) + 0.35
		furn[id].add_child(n)
		_bars[id] = {"node": n, "t": 0.0}
	var b: Dictionary = _bars[id]
	b.t = 3.0
	b.node.visible = true
	var fill: MeshInstance3D = b.node.get_node("Q1")
	fill.scale = Vector3(maxf(left, 0.02) * 0.96, 0.6, 1)
	fill.material_override.albedo_color = Color(1.0, 0.25, 0.15).lerp(Color(0.45, 0.95, 0.5), left)


func remove_furn(id: int) -> void:
	if furn.has(id):
		_bars.erase(id)
		_sway.erase(id)
		furn[id].queue_free()
		furn.erase(id)


func highlight(id: int, on: bool) -> void:
	if not furn.has(id):
		return
	var m: StandardMaterial3D = null
	if on:
		m = StandardMaterial3D.new()
		m.albedo_color = Color(0.3, 0.9, 1.0, 0.16)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for mi: MeshInstance3D in furn[id].find_children("*", "MeshInstance3D", true, false):
		mi.material_overlay = m


## Glass in the openings of a door model.
static func panes(leaf: Node3D) -> Array:
	var out := []
	for s: float in [-1.0, 1.0]:
		var q := QuadMesh.new()
		q.size = PANE[0]
		var m := ShaderMaterial.new()
		m.shader = preload("res://src/glass.gdshader")
		m.set_shader_parameter("size", PANE[0])
		m.set_shader_parameter("seed", randf() * 20.0)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(s * PANE[1], PANE[2], 0)
		leaf.add_child(mi)
		out.append({"mat": m, "node": mi, "stage": 0, "late": randf_range(0.0, 0.25)})
	return out


## Blows on a closed door wear its glass out: 0 whole, 1 gone. Every computer does it on its own, it is only for show.
func batter(i: int, amount: float, fx: Fx = null) -> void:
	var e := entry_nodes[i]
	if e.open or e.wear >= 1.0:
		return
	e.wear = minf(1.0, e.wear + amount)
	for g: Dictionary in e.glass:                      # one leaf lasts a little longer than the other
		var k: float = 1.0 if e.wear >= 1.0 else maxf(0.0, e.wear - g.late * (1.0 - e.wear))
		var stage := int(k * (WEAR.size() - 1) + 0.0001)
		if stage <= g.stage:
			continue
		g.stage = stage
		g.mat.set_shader_parameter("wear", WEAR[stage])
		var p: Vector3 = g.node.global_position
		Sfx.at("glass_break" if stage >= 3 else "glass_crack", p)
		if fx and stage >= 3:
			fx.glass(p, room.entries[i].dir, PANE[0], 9)


## The door gives way: it falls into the room if there is space, otherwise it breaks against the furniture propping it.
func open_entry(i: int, fx: Fx = null) -> void:
	var e := entry_nodes[i]
	if e.open:
		return
	batter(i, 1.0, fx)
	e.open = true
	var leaf: Node3D = e.leaf
	var en: Dictionary = room.entries[i]
	if fx:
		fx.door_burst(Vector3(en.pos.x, 0, en.pos.y), en.dir)
	if room.gap(en.pos + en.dir * 0.05, en.dir, 2.3) < 2.2:
		leaf.visible = false
		return
	var tw := create_tween().set_parallel()
	tw.tween_property(leaf, "rotation:x", PI / 2 * 0.97, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(leaf, "position", Vector3(0, 0.06, 0.15), 0.35)
	tw.chain().tween_property(leaf, "position:y", -0.3, 1.0).set_delay(6.0)


## "Energy Saving" memo: what remains is a glimmer from the ceiling lights, the torches, the red entrances and the exit.
func lights_out() -> void:
	for l in _flicker:
		l.light_energy = 0.18
	_flicker.clear()


## The square on the floor and the green light: leaving is allowed.
func light_exit(on: bool) -> void:
	exit_light.light_energy = 3.5 if on else 0.1
	exit_square.visible = on


## The team walks out: only now does the door open.
func open_exit() -> void:
	var leaf: Node3D = entry_nodes[-1].leaf
	create_tween().tween_property(leaf, "position:y", -2.2, 0.8)


func add_trap(id: int, type: int, c: Vector2i, rot: int) -> void:
	var n := prop(DB.TRAPS[type].id)
	var s := World.trap_size(type, rot)
	n.position = Vector3(c.x + s.x * 0.5, 0, c.y + s.y * 0.5) * Room.CELL
	n.rotation.y = rot * PI / 2
	add_child(n)
	traps[id] = n


func burn_trap(id: int) -> void:
	if traps.has(id):
		var f := Fx.fire(0.7)
		traps[id].add_child(f)
		var l := OmniLight3D.new()
		l.light_color = Color(1, 0.5, 0.15)
		l.light_energy = 4.0
		l.omni_range = 5.0
		l.position.y = 0.8
		traps[id].add_child(l)


func fall_trap(id: int) -> void:
	var n: Node3D = traps[id]
	traps.erase(id)
	var fwd := n.basis.z * 0.4
	var tw := create_tween()
	tw.tween_property(n, "transform", Transform3D(n.basis * Basis(Vector3.RIGHT, PI / 2), n.position + fwd + Vector3(0, 0.4, 0)), 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(n, "position:y", -1.0, 1.5).set_delay(5.0)
	tw.tween_callback(n.queue_free)


func add_item(id: int, k: String, type: int, p: Vector2) -> void:
	var n := Node3D.new()
	n.position = Vector3(p.x, 0, p.y)
	var m := prop("ammo" if k == "ammo" else Backpack.data([k, type]).id)
	m.name = "M"
	m.scale = Vector3.ONE * (1.7 if k == "weapon" else 1.3 if k == "ammo" else 1.6 if k == "bomb" else 1.5 if k == "med" else (1.4 if DB.TRAPS[type].size.x == 1 else (0.5 if DB.TRAPS[type].size.x == 2 else 0.4)))
	m.position.y = 0.75
	n.add_child(m)
	var col := Color(1.0, 0.75, 0.2) if k == "weapon" else Color(0.35, 1.0, 0.45) if k == "ammo" else Color(1.0, 0.35, 0.2) if k == "bomb" else Color(0.95, 1.0, 1.0) if k == "med" else Color(0.3, 0.85, 1.0)
	var d := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.30
	tm.outer_radius = 0.36
	d.mesh = tm
	d.scale.y = 0.15
	d.position.y = 0.03
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.5
	d.material_override = mat
	n.add_child(d)
	add_child(n)
	items[id] = n


func add_turret(id: int, p: Vector2) -> void:
	var n := prop("turret")
	n.position = Vector3(p.x, 0, p.y)
	add_child(n)
	turrets[id] = n


func aim_turret(id: int, d: Vector2) -> void:
	turrets[id].rotation.y = atan2(d.x, d.y)


func remove_turret(id: int) -> void:
	if turrets.has(id):
		turrets[id].queue_free()
		turrets.erase(id)


func remove_item(id: int) -> void:
	if items.has(id):
		items[id].queue_free()
		items.erase(id)


func remove_trap(id: int) -> void:
	if traps.has(id):
		traps[id].queue_free()
		traps.erase(id)


## Wobbles: tilts around the base edge opposite the hit, comes back and thumps on the floor.
func _rock(dt: float) -> void:
	for id in _sway.keys():
		var s: Dictionary = _sway[id]
		var f: Dictionary = room.furn.get(id, {})
		if f.is_empty() or f.toppled or not furn.has(id):
			_sway.erase(id)
			continue
		var h := minf(dt, 0.033)
		s.v += ((s.rest - s.a) * 170.0 - s.v * 6.5) * h
		s.a = (s.a + s.v * h).limit_length(0.17)
		var n: Node3D = furn[id]
		var m: Node3D = n.get_node("M")
		var still: bool = s.v.length() < 0.01 and (s.a - s.rest).length() < 0.002
		var ax := Vector3(s.a.y, 0, -s.a.x)                          # horizontal axis perpendicular to the push
		var ang: float = s.a.length()
		if ang < 0.0005:
			m.transform = Transform3D.IDENTITY
		else:
			var d := Vector2(s.a) / ang
			var half: float = skin(f).face(d)                         # pivot on the edge, so it does not sink into the floor
			var piv := Vector3(d.x, 0, d.y) * half
			var b := Basis(ax.normalized(), ang)
			var w := Transform3D(b, piv - b * piv)
			var r := Transform3D(Basis(Vector3.UP, n.rotation.y), Vector3.ZERO)
			m.transform = r.affine_inverse() * w * r
		if still:
			_sway.erase(id)


func _process(dt: float) -> void:
	_t += dt
	_rock(dt)
	for id in _bars.keys():
		_bars[id].t -= dt
		if _bars[id].t <= 0.0 and is_instance_valid(_bars[id].node):
			_bars[id].node.visible = false
	for n in items.values():
		var m: Node3D = n.get_node("M")
		m.rotation.y = _t * 1.6
		m.position.y = 0.75 + sin(_t * 2.5 + n.position.x) * 0.06
	if _flicker.size() > 2:
		_flicker[2].light_energy = 2.0 if Fx.calm or fmod(_t, 5.3) > 0.7 or fmod(_t * 13.0, 1.0) > 0.5 else 0.3
	for i in entry_nodes.size() - 1:
		var e := entry_nodes[i]
		if not e.open:                         # the door shakes: a warning of where they will come in
			var k := maxf(0.0, sin(_t * 9.0 + i * 2.1)) * (1.0 if fmod(_t + i * 0.7, 2.2) < 1.2 else 0.15)
			e.leaf.rotation.x = k * 0.05
			e.light.light_energy = 1.6 if Fx.calm else 0.6 + k * 2.4
