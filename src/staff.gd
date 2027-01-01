class_name Staff
extends Node3D
## Zombie special actions: the server decides the effects (acted), the cl_* show them on every computer. Child of World, named "Staff".

const POOL := {"acid": [0.95, 6.0, Color(0.45, 0.62, 0.08, 0.82)], "wet": [1.35, 14.0, Color(0.30, 0.42, 0.50, 0.42)]}      # radius, length, colour
const ACID := 4.0            # damage of every acid bite (every 0.4 s)
const FLY := 0.55            # flight seconds of thrown furniture
const SLOPE := 0.10          # how slippery: inertia left after a tenth of a second

var w: World
var pools := {}              # id -> {kind, pos, r, t, node}
var lifts := {}              # zombie -> {node, f, t}
var _fly: Array[Dictionary] = []
var _land: Array[Dictionary] = []      # server only
var _next := 0
var _burn := 0.0
var _seen := {}              # types already introduced in this session
var shots := 0               # for the tests


func clear() -> void:
	for d: Dictionary in pools.values() + lifts.values() + _fly:
		if is_instance_valid(d.node):
			d.node.queue_free()
	pools.clear()
	lifts.clear()
	_fly.clear()
	_land.clear()
	for p: Player in w.players.values():
		p.held = 0


# ---------- server ----------
func acted(z: Horde.Z, what: String) -> void:
	var id: String = DB.ZOMBIES[z.type].id
	match [id, what]:
		["janitor", "begin"]: rpc("cl_lift", z.id, z.job)
		["janitor", "hit"], ["janitor", "cancel"]: _throw(z, what == "hit")
		["manager", "hit"]: _pool("acid", z.at)
		["cleaner", "hit"]: _pool("wet", z.at)
		["director", "hit"]:
			w.rpc("cl_scream", z.pos)
			for o in w.horde.in_radius(z.pos, 8.0):
				o.burst = 3.5
				o.pause = 0.0
				o.stun = 0.0
		["ceo", "hit"]:
			if w.horde.players.has(z.job):
				w.horde.focus = z.job
				w.horde.focus_t = 7.0
				w.horde.mark_dirty()
				for o in w.horde.list:
					o.burst = maxf(o.burst, 1.5)
				rpc("cl_fired", z.job, z.pos)
		["ceo", "rage"]:
			w.rpc("cl_scream", z.pos)
			for o in w.horde.list:
				o.burst = maxf(o.burst, 3.0)
		["developer", "hit"]:
			if w.traps.has(z.job):
				w.rpc("cl_trap_fire", z.job, true, Vector2.ZERO)
			elif w.turrets.has(z.job):
				w.rpc("cl_turret_gone", z.job)
			rpc("cl_cut", z.at)
		["guard", "shot"]: _shot(z)


func _pool(kind: String, p: Vector2) -> void:
	_next += 1
	rpc("cl_pool", _next, kind, p)


## The guard shoots where the arm points at that moment: it hits anyone there, zombies included.
func _shot(z: Horde.Z) -> void:
	var yaw := z.yaw + w.hview.arm_yaw(z.id) + w.horde.rng.randf_range(-0.12, 0.12)
	var d := Vector2(sin(yaw), cos(yaw))
	var reach := w.room.ray(z.pos, d, 14.0)
	var who: Variant = null
	for o in w.horde.list:
		var r := o.pos - z.pos
		if o != z and r.dot(d) > 0.3 and r.dot(d) < reach and absf(r.cross(d)) < 0.3:
			reach = r.dot(d)
			who = o
	for q: int in w.horde.players:
		var r: Vector2 = w.horde.players[q] - z.pos
		if r.dot(d) > 0.3 and r.dot(d) < reach and absf(r.cross(d)) < 0.28:
			reach = r.dot(d)
			who = q
	if who is Horde.Z:
		w.horde.damage(who, 40.0, d, 2.5, 0.25, {"how": "shot"})
	elif who is int:
		w._hurt(who, DB.ZOMBIES[z.type].dmg, z.pos)
	else:
		var fid := w.furn_at(z.pos + d * (reach + 0.1))
		if fid >= 0:
			w._hurt_furn(fid, 14.0)
	rpc("cl_guard_shot", z.id, z.pos, d, reach, who != null)


func _throw(z: Horde.Z, far: bool) -> void:
	var to := z.pos
	if far:
		var q := w.horde._seen(z, 0.5, 11.0)
		to = z.pos + ((w.horde.players[q] if q else z.at) - z.pos).limit_length(9.0)
	var f: Dictionary = lifts[z.id].f if lifts.has(z.id) else {}
	if f.is_empty():
		return
	rpc("cl_throw", z.id, z.pos, to, far)
	if far:
		_land.append({"t": FLY, "at": to, "by": z.id})


func tick(dt: float) -> void:
	for l: Dictionary in _land.duplicate():
		l.t -= dt
		if l.t <= 0.0:
			_land.erase(l)
			for q: int in w.horde.players:
				if w.horde.players[q].distance_to(l.at) < 0.95:
					w._hurt(q, 24.0)
			for z in w.horde.in_radius(l.at, 0.9):
				if z.id != l.by:
					w.horde.damage(z, 60.0, (z.pos - l.at).normalized(), 6.0, 0.8)
	w.horde.slick.clear()
	_burn -= dt
	for d: Dictionary in pools.values():
		if d.kind == "wet":
			w.horde.slick.append(Vector3(d.pos.x, d.pos.y, d.r))
		elif _burn <= 0.0:
			for q: int in w.horde.players:
				if q > 0 and w.horde.players[q].distance_to(d.pos) < d.r:
					w._hurt(q, ACID)
	if _burn <= 0.0:
		_burn = 0.4


## Zombies reached by the current through the wet floor.
func wired(area: Rect2) -> Array[Horde.Z]:
	var out: Array[Horde.Z] = []
	for d: Dictionary in pools.values():
		if d.kind == "wet" and d.pos.distance_to(d.pos.clamp(area.position, area.end)) < d.r:
			out.append_array(w.horde.in_radius(d.pos, d.r))
	out.append_array(w.zones.wired(area))
	return out


# ---------- everyone ----------
func slippery(p: Vector2) -> bool:
	for d: Dictionary in pools.values():
		if d.kind == "wet" and d.pos.distance_squared_to(p) < d.r * d.r:
			return true
	return w.zones.slippery(p)


@rpc("authority", "call_local", "reliable")
func cl_pool(id: int, kind: String, p: Vector2) -> void:
	if w.room == null:
		return
	var c: Array = POOL[kind]
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * c[0] * 2.3
	q.orientation = PlaneMesh.FACE_Y
	var m := ShaderMaterial.new()
	m.shader = load("res://src/pool.gdshader")
	m.set_shader_parameter("tint", c[2])
	m.set_shader_parameter("acid", 1.0 if kind == "acid" else 0.0)
	m.set_shader_parameter("seed", fmod(id * 0.618, 1.0) * 20.0)
	n.mesh = q
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = Vector3(p.x, 0.022 + 0.001 * (id % 7), p.y)
	add_child(n)
	pools[id] = {"kind": kind, "pos": p, "r": c[0], "t": c[1], "node": n}
	Sfx.at2("vomit" if kind == "acid" else "splash", p, 0.0 if kind == "acid" else 8.0)
	for i in 3:
		w.fx.puff("drops", Vector3(p.x, 0.3, p.y), Vector3(randf_range(-1, 1), 1.2, randf_range(-1, 1)), 1.0)


@rpc("authority", "call_local", "reliable")
func cl_lift(zid: int, fid: int) -> void:
	if w.room == null:
		return
	if not w.room.furn.has(fid):
		return
	var f: Dictionary = w.room.furn[fid].duplicate()
	var n := Node3D.new()
	var m := RoomView.prop(f.type)
	m.position.y = -RoomView.box_of(f.type).size.y * 0.5
	n.add_child(m)
	add_child(n)
	var a := w.room.area_of(f).get_center()
	n.position = Vector3(a.x, -m.position.y, a.y)
	n.rotation.y = f.rot * PI / 2
	lifts[zid] = {"node": n, "f": f, "t": 0.0, "from": n.position, "pos": a}
	w.cl_furn_gone(fid)
	if w.server:
		w.horde.mark_dirty()
	Sfx.at2("lift", a)


@rpc("authority", "call_local", "reliable")
func cl_throw(zid: int, from: Vector2, to: Vector2, far: bool) -> void:
	if w.room == null:
		return
	if not lifts.has(zid):
		return
	var l: Dictionary = lifts[zid]
	lifts.erase(zid)
	var a: Vector3 = l.node.position
	if a.distance_to(Vector3(from.x, a.y, from.y)) > 2.5:
		a = Vector3(from.x, 1.8, from.y)
	_fly.append({"node": l.node, "f": l.f, "a": a, "b": Vector3(to.x, 0.3, to.y), "t": 0.0, "len": FLY if far else 0.3, "h": 0.9 if far else 0.0})
	if far:
		Sfx.at2("swing", from, 4.0, 0.7)


@rpc("authority", "call_local", "reliable")
func cl_held(q: int, zid: int) -> void:
	if w.room == null:
		return
	if not w.players.has(q):
		return
	var p: Player = w.players[q]
	p.held = zid
	if zid != 0:
		Sfx.at2("grab", p.pos)
		if p.local:
			w.fx.shake = maxf(w.fx.shake, 0.2)
			p.say(L10n.text("say.grabbed"))
		else:
			w.me().say(L10n.text("say.mate_grabbed"))


@rpc("authority", "call_local", "reliable")
func cl_fired(q: int, at: Vector2) -> void:
	if w.room == null:
		return
	if not w.players.has(q) or w.me() == null:
		return
	var p: Player = w.players[q]
	p.sacked = 7.0
	Sfx.at2("boss", at)
	w.fx.flash(Vector3(p.pos.x, 2.0, p.pos.y), Color(1.0, 0.15, 0.1), 7.0, 0.8)
	w.me().say(L10n.text("say.sacked" if p.local else "say.mate_sacked"))


@rpc("authority", "call_local", "reliable")
func cl_cut(at: Vector2) -> void:
	if w.room == null:
		return
	w.fx.puff("sparks", Vector3(at.x, 0.2, at.y), Vector3.UP, 1.4)
	w.fx.flash(Vector3(at.x, 0.4, at.y), Color(0.5, 0.8, 1.0), 4.0, 0.2)
	Sfx.at2("cut", at)
	if w.me():
		w.me().say(L10n.text("say.disarmed"))


@rpc("authority", "call_local", "unreliable")
func cl_guard_shot(zid: int, o: Vector2, d: Vector2, dist: float, hit: bool) -> void:
	if w.room == null:
		return
	shots += 1
	var from := w.hview.muzzle(zid)
	if from == Vector3.INF or Vector2(from.x, from.z).distance_to(o) > 1.6:
		from = Vector3(o.x + d.x * 0.6, 1.3, o.y + d.y * 0.6)
	w.fx.shot("pistol", from, d)
	Sfx.at("pistol", from, -2.0, 0.92)
	w._bullet(from, o, d, dist, 1 if hit else 0, "", 1, "pistol")


# ---------- looks ----------
func _process(dt: float) -> void:
	for id: int in pools.keys():
		var d: Dictionary = pools[id]
		d.t -= dt
		(d.node.material_override as ShaderMaterial).set_shader_parameter("grow", clampf((POOL[d.kind][1] - d.t) * 4.0, 0.0, 1.0))
		(d.node.material_override as ShaderMaterial).set_shader_parameter("fade", clampf(d.t, 0.0, 1.0))
		if d.t <= 0.0:
			d.node.queue_free()
			pools.erase(id)
	for zid: int in lifts:
		var l: Dictionary = lifts[zid]
		l.t += dt
		var v: HordeView.V = w.hview.items.get(zid)
		if v:
			var s: float = DB.ZOMBIES[v.type].scale * v.size
			var up := Vector3(v.pos.x + sin(v.yaw) * 0.1, 2.25 * s, v.pos.y + cos(v.yaw) * 0.1)
			l.node.position = l.from.lerp(up, smoothstep(0.35, 1.1, l.t))
			l.node.rotation.y = lerp_angle(l.node.rotation.y, v.yaw, dt * 3.0)
	for l: Dictionary in _fly.duplicate():
		l.t += dt
		var u: float = minf(1.0, l.t / l.len)
		l.node.position = l.a.lerp(l.b, u) + Vector3(0, sin(u * PI) * l.h, 0)
		l.node.rotation += Vector3(6.0, 2.0, 0) * dt * (1.0 if l.h > 0.0 else 0.0)
		if u >= 1.0:
			_fly.erase(l)
			l.node.queue_free()
			w.fx.wreck(l.f, Rect2(l.b.x - 0.4, l.b.z - 0.4, 0.8, 0.8))
			Sfx.at2({"metal": "break_metal", "cloth": "break_wood"}.get(DB.FURN[l.f.type].mat, "break_plastic"), Vector2(l.b.x, l.b.z))
	if w.phase == World.P.SIEGE and w.me():
		for v: HordeView.V in w.hview.items.values():
			if not _seen.has(v.type):
				var z: Dictionary = DB.ZOMBIES[v.type]
				if L10n.has("zombie.%s.tip" % z.id) and v.pos.distance_to(w.me().pos) > 13.0:
					continue
				_seen[v.type] = true
				if L10n.has("zombie.%s.tip" % z.id):
					w.me().say(L10n.text("say.item", {"item": L10n.of("zombie", z.id), "tip": L10n.of("zombie", z.id, "tip")}))
					w.me().msg_t = 4.5
				break
