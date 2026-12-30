class_name Debris
extends MultiMeshInstance3D
## Casings, splinters, planks and paper: pieces with gravity, bounces and friction, drawn in one go. Looks only.
const CAP := 520

class Bit:
	var p: Vector3
	var v: Vector3
	var q: Quaternion
	var w: Vector3
	var s: Vector3
	var c: Color
	var t := 10.0
	var air := 0.0            # air resistance: paper flutters
	var rest := false
	var flesh := false        # not in the non-violent mode

var room: Room
var bits: Array[Bit] = []
var _dirty := false


func _ready() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var b := BoxMesh.new()
	b.size = Vector3.ONE
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.6
	m.metallic = 0.15
	b.material = m
	mm.mesh = b
	mm.instance_count = CAP
	mm.visible_instance_count = 0
	multimesh = mm
	custom_aabb = AABB(Vector3(-10, -1, -10), Vector3(60, 8, 60))


func add(p: Vector3, v: Vector3, s: Vector3, c: Color, life := 10.0, air := 0.0) -> Bit:
	if bits.size() >= CAP:
		bits.pop_front()
	var b := Bit.new()
	b.p = p
	b.v = v
	b.s = s
	b.c = c
	b.t = life * randf_range(0.8, 1.2)
	b.air = air
	b.q = Quaternion.from_euler(Vector3(randf(), randf(), randf()) * TAU)
	b.w = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 14.0
	bits.append(b)
	return b


func clear() -> void:
	bits.clear()
	multimesh.visible_instance_count = 0


func _process(dt: float) -> void:
	if bits.is_empty():
		return
	dt = minf(dt, 0.05)
	var n := 0
	for i in range(bits.size() - 1, -1, -1):
		var b := bits[i]
		b.t -= dt
		if b.t <= 0.0 or b.flesh and Fx.gentle:
			bits.remove_at(i)
			continue
		if not b.rest:
			_fly(b, dt)
	for b in bits:
		var k := clampf(b.t / 1.2, 0.0, 1.0)              # at the end it shrinks and disappears
		multimesh.set_instance_transform(n, Transform3D(Basis(b.q).scaled_local(b.s * maxf(k, 0.02)), b.p))
		multimesh.set_instance_color(n, b.c)
		n += 1
	multimesh.visible_instance_count = n


func _fly(b: Bit, dt: float) -> void:
	b.v.y -= (9.8 if b.air == 0.0 else 3.0) * dt
	b.v *= 1.0 - minf(b.air * dt, 0.9)
	var np := b.p + b.v * dt
	if room:                                               # bounces off walls
		var c := Room.cell_of(Vector2(np.x, np.z))
		if not room.inside(c) or (room.kind[room.idx(c)] == Room.WALL and np.y < 2.6):
			b.v.x *= -0.35
			b.v.z *= -0.35
			np = Vector3(b.p.x, np.y, b.p.z)
	b.p = np
	b.q = (Quaternion(b.w.normalized(), b.w.length() * dt) * b.q).normalized() if b.w.length() > 0.01 else b.q
	var thin := minf(b.s.x, minf(b.s.y, b.s.z))
	if b.p.y < thin * 0.5 + 0.01 and b.v.y < 0.0:
		b.p.y = thin * 0.5 + 0.01
		if b.v.y > -0.9:
			b.rest = true                                  # settles flat on its widest face
			var up := Vector3.UP
			var ax := Vector3(1, 0, 0) if b.s.x == thin else (Vector3(0, 1, 0) if b.s.y == thin else Vector3(0, 0, 1))
			var g := b.q * ax
			b.q = Quaternion(g, up if g.y >= 0.0 else -up) * b.q
			b.p.y += randf() * 0.012
		else:
			b.v = Vector3(b.v.x * 0.55, -b.v.y * 0.32, b.v.z * 0.55)
			b.w *= 0.5
