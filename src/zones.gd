class_name Zones
extends Node3D
## Patches that last a while: boiling coffee, spilled soda, toner clouds, fire. The host applies the effects, everyone draws them. Child of World, named "Zones".
## With b it is a strip from pos to b. once: damage the first time a zombie touches it. charges: how many zombies it still takes. own: spares whoever made it (by).
## every: seconds between two bites, TICK if missing. dps: damage to zombies. hurts: burns players too. wet: slippery, conducts electricity. slow: seconds. burn: sets zombies on fire. fuel: what it becomes when lit. hot: lights fuel.
const TICK := 0.4
const KIND := {
	"coffee": {"r": 1.5, "t": 6.0, "dps": 25.0, "hurts": true, "tint": Color(0.16, 0.07, 0.025, 0.92), "puff": "smoke"},
	"soda": {"r": 1.8, "t": 10.0, "wet": true, "tint": Color(0.42, 0.24, 0.10, 0.45)},
	"toner": {"r": 2.0, "t": 8.0, "slow": 0.8, "fuel": "blaze", "tint": Color(0.02, 0.02, 0.03, 0.75), "cloud": true},
	"blaze": {"r": 2.0, "t": 2.0, "burn": 2.0, "hurts": true, "hot": true, "tint": Color(0.05, 0.03, 0.02, 0.8), "flame": true},
	"embers": {"r": 0.8, "t": 2.0, "burn": 0.6, "hurts": true, "hot": true, "tint": Color(0.05, 0.03, 0.02, 0.8), "flame": true},
	"puddle": {"r": 0.7, "t": 3.0, "dps": 10.0, "every": 0.5, "hurts": true, "hot": true, "tint": Color(0.14, 0.06, 0.02, 0.9), "flame": true},
	"mine": {"r": 0.35, "bell": true, "t": 15.0, "tint": Color(0.75, 0.05, 0.04, 0.9)},
	"skewer": {"r": 0.9, "t": 3.0, "slow": 0.6, "tint": Color(0.30, 0.02, 0.015, 0.7)},
	"tape": {"r": 0.3, "t": 8.0, "once": 60.0, "how": "tape", "hurts": true, "strip": Color(0.95, 0.06, 0.08), "tint": Color(0.5, 0.02, 0.03, 0.35)},
	"pins": {"r": 0.6, "t": 9999.0, "dps": 20.0, "every": 0.45, "slow": 0.9, "charges": 10, "hurts": true, "pins": true, "tint": Color(0.55, 0.57, 0.62, 0.55)},
	"beam": {"r": 0.35, "t": 3.0, "dps": 80.0, "every": 0.2, "hurts": true, "hot": true, "strip": Color(1.0, 0.1, 0.12), "glow": 5.0, "tint": Color(0.3, 0.02, 0.02, 0.3)},
	"orb": {"r": 1.2, "t": 3.0, "dps": 30.0, "every": 0.5, "hurts": true, "own": true, "ball": true, "tint": Color(0.10, 0.25, 0.5, 0.35)},
}

var w: World
var live := {}               # id -> {kind, pos, r, t, long, node}
var _next := 0
var _t := 0.0


func clear() -> void:
	for id: int in live.keys():
		cl_zone_gone(id)


# ---------- host ----------
func add(kind: String, p: Vector2, over := {}) -> int:
	_next += 1
	rpc("cl_zone", _next, kind, p, over.get("b", Vector2.INF), over.get("r", KIND[kind].r), over.get("t", KIND[kind].t))
	if live.has(_next):
		live[_next].merge(over, true)
	return _next


func touches(d: Dictionary, p: Vector2) -> bool:
	return p.distance_to(d.pos if d.b == Vector2.INF else Geometry2D.get_closest_point_to_segment(p, d.pos, d.b)) < d.r


func _inside(d: Dictionary) -> Array[Horde.Z]:
	return w.horde.in_radius(d.pos, d.r) if d.b == Vector2.INF else w.horde.list.filter(func(z: Horde.Z) -> bool: return touches(d, z.pos))


## Late joiners see what is on the floor.
func tell(q: int) -> void:
	for id: int in live:
		rpc_id(q, "cl_zone", id, live[id].kind, live[id].pos, live[id].b, live[id].r, live[id].t)


func tick(dt: float) -> void:
	for d: Dictionary in live.values():
		if KIND[d.kind].has("wet"):
			w.horde.slick.append(Vector3(d.pos.x, d.pos.y, d.r))
	for id: int in live.keys():
		if live.has(id):
			_work(id, live[id], dt)
	_t -= dt
	if _t > 0.0:
		return
	_t += TICK
	for q: int in w.players:                           # two patches do not burn twice
		if live.values().any(func(d: Dictionary) -> bool:
				return KIND[d.kind].has("hurts") and touches(d, w.players[q].pos) and not (KIND[d.kind].has("own") and d.get("by", 0) == q)):
			w._hurt(q, Friendly.BURN * TICK)


func _work(id: int, d: Dictionary, dt: float) -> void:
	var k: Dictionary = KIND[d.kind]
	if k.has("once"):
		for z in _inside(d):
			if not z.id in d.done and z.entry < 0:
				d.done.append(z.id)
				_bite(d, z, d.get("once", k.once), {"how": k.how})
	d.cd -= dt
	if d.cd > 0.0:
		return
	var every: float = k.get("every", TICK)
	d.cd += every
	if k.has("hot"):
		ignite(d.pos, d.r)
	if not (k.has("dps") or k.has("slow") or k.has("burn")):
		return
	for z in _inside(d):
		w.horde.effects(z, k)
		if k.has("dps"):
			_bite(d, z, d.get("dps", k.dps) * every)
		if d.has("charges"):
			d.charges -= 1
			if d.charges <= 0:
				rpc("cl_zone_gone", id)
				return


## What a gadget left on the floor counts as its owner's; bombs belong to nobody.
func _bite(d: Dictionary, z: Horde.Z, dmg: float, by := {}) -> void:
	if d.has("by") and w.players.has(d.by):
		w.gadgets.hurt(d.by, z, dmg, Vector2.ZERO, 0.0, 0.0, by)
	else:
		w.horde.damage(z, dmg, Vector2.ZERO, 0.0, 0.0, by)


## Fire or an explosion reaches this far: whatever can burn, burns.
func ignite(p: Vector2, r: float) -> void:
	for id: int in live.keys():
		var d: Dictionary = live[id]
		if KIND[d.kind].has("fuel") and d.pos.distance_to(p) < d.r + r:
			rpc("cl_zone_gone", id)
			add(KIND[d.kind].fuel, d.pos, {"r": d.r})


func wired(area: Rect2) -> Array[Horde.Z]:
	var out: Array[Horde.Z] = []
	for d: Dictionary in live.values():
		if KIND[d.kind].has("wet") and d.pos.distance_to(d.pos.clamp(area.position, area.end)) < d.r:
			out.append_array(w.horde.in_radius(d.pos, d.r))
	return out


# ---------- everyone ----------
func slippery(p: Vector2) -> bool:
	return live.values().any(func(d: Dictionary) -> bool: return KIND[d.kind].has("wet") and d.pos.distance_to(p) < d.r)


@rpc("authority", "call_local", "reliable")
func cl_zone(id: int, kind: String, p: Vector2, b: Vector2, r: float, t: float) -> void:
	if w.room == null:
		return
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * r * 2.3
	q.orientation = PlaneMesh.FACE_Y
	var m := ShaderMaterial.new()
	m.shader = load("res://src/pool.gdshader")
	m.set_shader_parameter("tint", KIND[kind].tint)
	m.set_shader_parameter("acid", 0.0)
	m.set_shader_parameter("seed", fmod(id * 0.618, 1.0) * 20.0)
	n.mesh = q
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = Vector3(p.x, 0.024 + 0.001 * (id % 7), p.y)
	if b != Vector2.INF:
		n.position += Vector3(b.x - p.x, 0, b.y - p.y) * 0.5
		n.scale = Vector3(0.7, 1, (p.distance_to(b) + 0.4) / (r * 2.3))
		n.rotation.y = atan2(b.x - p.x, b.y - p.y)
	add_child(n)
	if kind == "beam":
		Sfx.at2("beam", (p + b) * 0.5)
	if KIND[kind].has("strip"):
		_strip(n, p, b, KIND[kind])
	elif KIND[kind].has("ball"):
		_ball(n)
	elif KIND[kind].has("bell"):
		_bell(n)
	elif KIND[kind].has("pins"):
		_pins(n, r, id)
	live[id] = {"kind": kind, "pos": p, "b": b, "r": r, "t": t, "long": t, "node": n, "puff": 0.0, "cd": 0.0, "done": []}


## A tape or a beam, at belt height.
func _strip(n: Node3D, p: Vector2, b: Vector2, k: Dictionary) -> void:
	var s := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(0.012, 0.09, 1.0) if not k.has("glow") else Vector3(0.05, 0.05, 1.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = k.strip
	mat.emission_enabled = true
	mat.emission = k.strip
	mat.emission_energy_multiplier = k.get("glow", 0.7)
	m.material = mat
	s.mesh = m
	s.top_level = true
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(s)
	s.global_transform = Transform3D(Basis(Vector3.UP, atan2(b.x - p.x, b.y - p.y)).scaled_local(Vector3(1, 1, p.distance_to(b))), Vector3((p.x + b.x) * 0.5, 0.75 if not k.has("glow") else 1.1, (p.y + b.y) * 0.5))


## Nails standing on their heads.
func _pins(n: Node3D, r: float, id: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = id
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = 0.014
	m.height = 0.09
	m.radial_segments = 5
	m.rings = 0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.88, 0.95)
	mat.metallic = 0.6
	mat.roughness = 0.3
	mat.emission_enabled = true
	mat.emission = Color(0.25, 0.27, 0.32)
	m.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = 34
	for i in mm.instance_count:
		var at := Vector2.from_angle(rng.randf() * TAU) * r * sqrt(rng.randf())
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))), Vector3(at.x, 0.04, at.y)))
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(i)


## Out of Office: a reception bell with a red light.
func _bell(n: Node3D) -> void:
	for d: Array in [[0.15, 0.17, 0.04, 0.02, Color(0.1, 0.1, 0.12), 0.0], [0.05, 0.13, 0.09, 0.085, Color(0.85, 0.7, 0.3), 0.15], [0.025, 0.025, 0.05, 0.15, Color(1.0, 0.1, 0.08), 5.0]]:
		var m := CylinderMesh.new()
		m.top_radius = d[0]
		m.bottom_radius = d[1]
		m.height = d[2]
		m.radial_segments = 14
		m.rings = 0
		var mat := StandardMaterial3D.new()
		mat.albedo_color = d[4]
		mat.emission_enabled = d[5] > 0.0
		mat.emission = d[4]
		mat.emission_energy_multiplier = d[5]
		m.material = mat
		var i := MeshInstance3D.new()
		i.mesh = m
		i.position.y = d[3]
		n.add_child(i)


func _ball(n: Node3D) -> void:
	var s := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 0.16
	m.height = 0.32
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.4, 2.4, 4.0)
	m.material = mat
	s.mesh = m
	s.position.y = 0.9
	n.add_child(s)
	var l := OmniLight3D.new()
	l.light_color = Color(0.4, 0.7, 1.0)
	l.light_energy = 1.6
	l.omni_range = 2.6
	l.position.y = 0.9
	n.add_child(l)


@rpc("authority", "call_local", "reliable")
func cl_zone_gone(id: int) -> void:
	if live.has(id):
		live[id].node.queue_free()
		live.erase(id)


func _process(dt: float) -> void:
	for id: int in live.keys():
		var d: Dictionary = live[id]
		var k: Dictionary = KIND[d.kind]
		d.t -= dt
		if d.t <= 0.0:
			cl_zone_gone(id)
			continue
		var m: ShaderMaterial = d.node.material_override
		m.set_shader_parameter("grow", clampf((d.long - d.t) * 4.0, 0.0, 1.0))
		m.set_shader_parameter("fade", clampf(d.t, 0.0, 1.0))
		d.puff -= dt
		if d.puff > 0.0 or w.fx == null:
			continue
		if k.has("ball"):
			d.puff = 0.12
			var c := Vector3(d.pos.x, 0.9, d.pos.y)
			var out: Vector2 = Vector2.from_angle(randf() * TAU) * d.r * randf_range(0.5, 1.0)
			w.fx.arc(c, c + Vector3(out.x, randf_range(-0.8, 0.4), out.y))
			continue
		var at: Vector2 = Vector2.from_angle(randf() * TAU) * d.r * sqrt(randf()) * 0.85
		var p := Vector3(d.pos.x + at.x, 0.15, d.pos.y + at.y)
		if k.has("flame"):
			d.puff = 0.05
			w.fx.puff("flames", p, Vector3.UP, 1.0)
		elif k.has("cloud"):
			d.puff = 0.09
			w.fx.puff("toner", p + Vector3(0, randf() * 0.7, 0), Vector3.UP, 1.0)
		elif k.has("puff"):
			d.puff = 0.3
			w.fx.puff(k.puff, p, Vector3.UP, 0.4)
