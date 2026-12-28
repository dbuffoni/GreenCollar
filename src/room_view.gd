class_name RoomView
extends Node3D
## Aspetto della stanza: pavimento, muri con spaccato verso la camera, mobili, ingressi, trappole.

const WALL_H := 2.6
var room: Room
var furn := {}        # id -> Node3D
var sides: Array[Node3D] = []
var entry_nodes: Array[Dictionary] = []
var traps := {}
var floor_mat: ShaderMaterial
var exit_light: OmniLight3D
var _t := 0.0
var _flicker: Array[OmniLight3D] = []

static func prop(n: String) -> Node3D:
	return load("res://assets/props/%s.glb" % n).instantiate()


func build(r: Room) -> void:
	room = r
	for c in get_children():
		c.queue_free()
	furn.clear(); sides.clear(); entry_nodes.clear(); traps.clear(); _flicker.clear()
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
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.30, 0.33, 0.35)
	wm.roughness = 0.9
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
				_wall(side, s, a, b, size, wm)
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
		var l := OmniLight3D.new()
		l.light_color = Color(0.2, 1, 0.4) if is_exit else Color(1, 0.15, 0.08)
		l.light_energy = 1.4
		l.omni_range = 4.0
		l.position = Vector3(0, 2.2, 0.8)
		node.add_child(l)
		if is_exit:
			exit_light = l
			exit_light.light_energy = 0.4
		entry_nodes.append({"leaf": leaf, "light": l, "node": node, "bang": 0.0, "open": false})
	for f in r.furn.values():
		add_furn(f)
	for p in [Vector2(0.25, 0.3), Vector2(0.75, 0.3), Vector2(0.25, 0.75), Vector2(0.75, 0.75)]:
		var l := OmniLight3D.new()
		l.position = Vector3(size.x * p.x, 2.7, size.y * p.y)
		l.light_color = Color(1.0, 0.86, 0.66)
		l.light_energy = 2.2
		l.omni_range = 7.5
		l.omni_attenuation = 1.2
		add_child(l)
		_flicker.append(l)


func _wall(side: Node3D, s: int, a: float, b: float, size: Vector2, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(b - a, WALL_H, 0.2)
	mi.mesh = bm
	mi.material_override = m
	var mid := (a + b) / 2
	mi.position = [Vector3(mid, 0, -0.1), Vector3(size.x + 0.1, 0, mid), Vector3(mid, 0, size.y + 0.1), Vector3(-0.1, 0, mid)][s]
	mi.position.y = WALL_H / 2
	if s % 2 == 1:
		mi.rotation.y = PI / 2
	side.add_child(mi)


## I muri tra camera e stanza si abbassano.
func cutaway(cam_dir: Vector2) -> void:
	var inward := [Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0)]
	for s in sides.size():
		sides[s].scale.y = 0.1 if inward[s].dot(cam_dir) < -0.1 else 1.0
	var all: Array = room.entries + [room.exit]
	for i in entry_nodes.size():
		entry_nodes[i].node.scale.y = 0.35 if all[i].dir.dot(cam_dir) < -0.1 else 1.0


func add_furn(f: Dictionary) -> void:
	var n := Node3D.new()
	var m := prop(f.type)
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
	tw.tween_property(n, "position", pos, dur)
	tw.tween_property(n, "rotation:y", n.rotation.y + angle_difference(n.rotation.y, yaw), dur)
	tw.tween_property(m, "transform", mt, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func shake_furn(id: int) -> void:
	if furn.has(id):
		var m: Node3D = furn[id].get_node("M")
		var tw := create_tween()
		tw.tween_property(m, "rotation:z", 0.05, 0.05)
		tw.tween_property(m, "rotation:z", 0.0, 0.12)


func remove_furn(id: int) -> void:
	if furn.has(id):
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


func open_entry(i: int) -> void:
	var e := entry_nodes[i]
	if e.open:
		return
	e.open = true
	var leaf: Node3D = e.leaf
	var tw := create_tween().set_parallel()
	tw.tween_property(leaf, "rotation:x", PI / 2 * 0.97, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(leaf, "position", Vector3(0, 0.06, 0.15), 0.35)
	tw.chain().tween_property(leaf, "position:y", -0.3, 1.0).set_delay(6.0)


func open_exit() -> void:
	exit_light.light_energy = 3.5
	var leaf: Node3D = entry_nodes[-1].leaf
	create_tween().tween_property(leaf, "position:y", -2.2, 0.8)


func add_trap(id: int, type: int, c: Vector2i) -> void:
	var n := prop(DB.TRAPS[type].id)
	var s: Vector2i = DB.TRAPS[type].size
	n.position = Vector3(c.x + s.x * 0.5, 0, c.y + s.y * 0.5) * Room.CELL
	add_child(n)
	traps[id] = n


func remove_trap(id: int) -> void:
	if traps.has(id):
		traps[id].queue_free()
		traps.erase(id)


func _process(dt: float) -> void:
	_t += dt
	if _flicker.size() > 2:
		_flicker[2].light_energy = 2.2 if fmod(_t, 5.3) > 0.7 or fmod(_t * 13.0, 1.0) > 0.5 else 0.3
	for i in entry_nodes.size() - 1:
		var e := entry_nodes[i]
		if not e.open:                         # la porta trema: preavviso di dove entreranno
			var k := maxf(0.0, sin(_t * 9.0 + i * 2.1)) * (1.0 if fmod(_t + i * 0.7, 2.2) < 1.2 else 0.15)
			e.leaf.rotation.x = k * 0.05
			e.light.light_energy = 0.6 + k * 2.4
