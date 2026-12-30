class_name Zones
extends Node3D
## Patches that last a while: boiling coffee, spilled soda, toner clouds, fire. The host applies the effects, everyone draws them. Child of World, named "Zones".
## dps: damage to zombies. hurts: burns players too. wet: slippery, conducts electricity. slow: seconds. burn: sets zombies on fire. fuel: what it becomes when lit. hot: lights fuel.
const TICK := 0.4
const KIND := {
	"coffee": {"r": 1.5, "t": 6.0, "dps": 25.0, "hurts": true, "tint": Color(0.16, 0.07, 0.025, 0.92), "puff": "smoke"},
	"soda": {"r": 1.8, "t": 10.0, "wet": true, "tint": Color(0.42, 0.24, 0.10, 0.45)},
	"toner": {"r": 2.0, "t": 8.0, "slow": 0.8, "fuel": "blaze", "tint": Color(0.02, 0.02, 0.03, 0.75), "cloud": true},
	"blaze": {"r": 2.0, "t": 2.0, "burn": 2.0, "hurts": true, "hot": true, "tint": Color(0.05, 0.03, 0.02, 0.8), "flame": true},
}

var w: World
var live := {}               # id -> {kind, pos, r, t, long, node}
var _next := 0
var _t := 0.0


func clear() -> void:
	for id: int in live.keys():
		cl_zone_gone(id)


# ---------- host ----------
func add(kind: String, p: Vector2, r := 0.0, t := 0.0) -> int:
	_next += 1
	rpc("cl_zone", _next, kind, p, r if r > 0.0 else KIND[kind].r, t if t > 0.0 else KIND[kind].t)
	return _next


## Late joiners see what is on the floor.
func tell(q: int) -> void:
	for id: int in live:
		rpc_id(q, "cl_zone", id, live[id].kind, live[id].pos, live[id].r, live[id].t)


func tick(dt: float) -> void:
	for d: Dictionary in live.values():
		if KIND[d.kind].has("wet"):
			w.horde.slick.append(Vector3(d.pos.x, d.pos.y, d.r))
	_t -= dt
	if _t > 0.0:
		return
	_t += TICK
	var burnt := {}
	for id: int in live.keys():
		if not live.has(id):
			continue
		var d: Dictionary = live[id]
		var k: Dictionary = KIND[d.kind]
		if k.has("hot"):
			ignite(d.pos, d.r)
		if k.has("hurts"):
			for q: int in w.players:
				if w.players[q].pos.distance_to(d.pos) < d.r:
					burnt[q] = true
		if k.has("dps") or k.has("slow") or k.has("burn"):
			for z in w.horde.in_radius(d.pos, d.r):
				w.horde.effects(z, k)
				if k.has("dps"):
					w.horde.damage(z, k.dps * TICK, Vector2.ZERO, 0.0)
	for q: int in burnt:                              # two patches do not burn twice
		w._hurt(q, Friendly.BURN * TICK)


## Fire or an explosion reaches this far: whatever can burn, burns.
func ignite(p: Vector2, r: float) -> void:
	for id: int in live.keys():
		var d: Dictionary = live[id]
		if KIND[d.kind].has("fuel") and d.pos.distance_to(p) < d.r + r:
			rpc("cl_zone_gone", id)
			add(KIND[d.kind].fuel, d.pos, d.r)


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
func cl_zone(id: int, kind: String, p: Vector2, r: float, t: float) -> void:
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
	add_child(n)
	live[id] = {"kind": kind, "pos": p, "r": r, "t": t, "long": t, "node": n, "puff": 0.0}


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
