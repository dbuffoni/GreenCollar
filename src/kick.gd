class_name Kick
extends Node
## The boot: no damage, no cost, one target. It sends small zombies back two metres and topples what can be toppled.
## The player only asks; where the boot lands is decided by the host at the moment of impact. Child of World, named "Kick".
enum {MISS, SMALL, MEDIUM, HEAVY, TOPPLE, STUCK}      # what it found. STUCK: furniture that does not fall

var w: World
var run := {}                # server: peer -> {dir, t (seconds since it began), item (furniture held, or -1), done}
var _next := {}              # server: peer -> when the next one is allowed
var _last := {}              # server: peer -> number of the last request


# ---------- host ----------
func busy(q: int) -> bool:
	return run.has(q)


@rpc("any_peer", "call_local", "reliable")
func sv_kick(n: int, yaw: float, item: int) -> void:
	var q := w._caller()
	if n <= _last.get(q, 0) or not is_finite(yaw) or not w.players.has(q):
		return
	_last[q] = n
	if w.phase > World.P.SIEGE or w._vit[q].down or w.medic.busy(q) or run.has(q) or w.clock < _next.get(q, 0.0) - 0.1:      # a little early is the network, not a trick
		return
	if w.players[q].using and w.downed_near(w.players[q]):
		return
	_next[q] = maxf(_next.get(q, 0.0), w.clock - 0.1) + Balance.KICK.cool
	run[q] = {"dir": Vector2(sin(yaw), cos(yaw)), "t": 0.0, "item": item if w.room.furn.has(item) else -1, "done": false}
	rpc("cl_kick", q, yaw)


func tick(dt: float) -> void:
	for q: int in run.keys():
		var k: Dictionary = run[q]
		if not w.players.has(q) or w._vit[q].down:
			run.erase(q)
			continue
		k.t += dt
		if not k.done and k.t >= Balance.KICK.hit - 0.001:
			k.done = true
			_land(q, k)
		if k.t >= Balance.KICK.busy - 0.05:
			run.erase(q)


func _land(q: int, k: Dictionary) -> void:
	var p: Vector2 = w.players[q].pos
	if k.item >= 0 and w._may(k.item, q):
		var held: Dictionary = w.room.furn[k.item]
		rpc("cl_kicked", q, TOPPLE if w._topple(k.item, q) else STUCK, w.room.area_of(held).get_center(), k.dir)
		return
	var hit := find(p, k.dir)
	if hit.is_empty():
		rpc("cl_kicked", q, MISS, p + k.dir * 0.8, k.dir)
	elif hit.has("furn"):
		rpc("cl_kicked", q, TOPPLE if w._topple(hit.furn, q) else STUCK, hit.at, k.dir)
	else:
		var z: Horde.Z = hit.z
		var what: int = {"small": SMALL, "medium": MEDIUM}.get(DB.ZOMBIES[z.type].kick, HEAVY)
		if what == SMALL:
			w.horde.stop_act(z)
			w.horde.kick_back(z, k.dir, Balance.KICK.far, Balance.KICK.secs)
		elif what == MEDIUM:
			z.stun = maxf(z.stun, Balance.KICK.stagger)
		if what != HEAVY and not Gore.low(z.type, z.cut):
			var behind := Vector2(sin(z.yaw), cos(z.yaw)).dot(k.dir) > 0.4
			w.horde.hurt.emit(z.id, "hit_back" if behind else "hit_gut", 0, "", 0.45, k.dir)
		rpc("cl_kicked", q, what, z.pos, k.dir)


## The nearest thing a boot can reach from here: {z} or {furn, at}. At the same distance zombies come first, then the lower number.
func find(p: Vector2, d: Vector2) -> Dictionary:
	var best := {}
	var near: float = Balance.KICK.reach
	for z in w.horde.list:
		var r := z.pos - p
		var l := r.length()
		var edge := maxf(0.0, l - Horde.RADIUS * DB.ZOMBIES[z.type].scale)
		if z.entry >= 0 or w.horde.leaping(z) or edge > near or l > 0.05 and absf(rad_to_deg(r.angle_to(d))) > Balance.KICK.arc:
			continue
		if edge == near and best.has("z") and best.z.id < z.id or w.room.gap(p, r.normalized(), l) < l - 0.06:
			continue
		near = edge
		best = {"z": z}
	for id: int in w.room.furn:
		var at := meets(p, d, id)
		if at != Vector2.INF and (p.distance_to(at) < near or p.distance_to(at) == near and not best.has("z") and id < best.get("furn", 1 << 30)):
			near = p.distance_to(at)
			best = {"furn": id, "at": at}
	return best


## Where the boot would touch this furniture, INF if it cannot topple or is out of reach.
func meets(p: Vector2, d: Vector2, id: int) -> Vector2:
	var f: Dictionary = w.room.furn[id]
	if not DB.FURN[f.type].topple or f.toppled:
		return Vector2.INF
	var a := w.room.area_of(f)
	var at := Vector2.INF
	for turn: float in [0.0, -0.25, 0.25, -0.5, 0.5]:      # the cone: straight ahead first, then to the sides
		var e := d.rotated(turn)
		var l := w.room.gap(p, e, Balance.KICK.reach + 0.06)
		var q := p + e * (l + 0.08)
		if l < Balance.KICK.reach and a.grow(0.03).has_point(q) and w.room.inside(Room.cell_of(q)) and w.room.owner_id[w.room.idx(Room.cell_of(q))] == id:
			at = q
			break
	return at


## What a kick would find, as seen from this computer: for the hint only. {kick, pos} or {furn, pos}.
func seen(p: Player) -> Dictionary:
	var d := Vector2(sin(p.aim_yaw), cos(p.aim_yaw))
	var near: float = Balance.KICK.reach
	var out := {}
	for v: HordeView.V in w.hview.items.values():
		var r := v.pos - p.pos
		var edge: float = maxf(0.0, r.length() - Horde.RADIUS * DB.ZOMBIES[v.type].scale)
		if edge <= near and v.dead < 0.0 and w.room.inside(Room.cell_of(v.pos)) and absf(rad_to_deg(r.angle_to(d))) <= Balance.KICK.arc and w.room.gap(p.pos, r.normalized(), r.length()) >= r.length() - 0.06:
			near = edge
			out = {"kick": DB.ZOMBIES[v.type].kick, "pos": v.pos}
	if out.is_empty() and p.hover >= 0 and w.room.furn.has(p.hover):
		var at := meets(p.pos, d, p.hover)
		if at != Vector2.INF and not w.room.topple_result(p.hover, p.pos).is_empty():
			out = {"furn": p.hover, "pos": w.room.area_of(w.room.furn[p.hover]).get_center()}
	return out


func forget(q: int) -> void:
	for d: Dictionary in [run, _next, _last]:
		d.erase(q)


# ---------- everyone ----------
@rpc("authority", "call_local", "reliable")
func cl_kick(q: int, yaw: float) -> void:
	if w.room and w.players.has(q) and not w.players[q].local:
		w.players[q].boot(yaw)


@rpc("authority", "call_local", "reliable")
func cl_kicked(q: int, what: int, at: Vector2, d: Vector2) -> void:
	if w.room == null or not w.players.has(q):
		return
	var p: Player = w.players[q]
	p.landed(what)
	match what:
		SMALL, MEDIUM: Sfx.at2("kick_body", at)
		HEAVY: Sfx.at2("kick_body", at, -4.0, 0.7)
		TOPPLE, STUCK: Sfx.at2("kick_thud", at, 0.0 if what == TOPPLE else -4.0)
	if what != MISS:
		w.fx.puff("dust", Vector3(at.x, 0.7, at.y) - Vector3(d.x, 0, d.y) * 0.25, Vector3(d.x, 0.3, d.y), 0.5)
		if p.local:
			w.fx.shake = maxf(w.fx.shake, 0.08)
			Controls.rumble(0.3, 0.5, 0.12)
