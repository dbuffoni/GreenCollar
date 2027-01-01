class_name Medic
extends Node
## First aid kits: where they lie on a new floor, and treatments. The host measures the time and has the last word; a kit is used up only when the treatment is complete.
## Child of World, named "Medic".
var w: World
var on := {}                 # who is treating -> {to, t (seconds done), slot, number, from (position at the start)}. slot, number and from on the host only


func busy(q: int) -> bool:
	return on.has(q)


## Who is treating this player, 0 = nobody.
func by(q: int) -> int:
	for k: int in on:
		if on[k].to == q:
			return k
	return 0


static func part(t: float) -> float:
	return clampf(t / Balance.AID.secs, 0.0, 1.0)


static func well(w_: World, q: int) -> bool:
	return w_.players[q].hp >= 100.0 + w_.players[q].stat("hp") - 0.01


## Whom a kit would go to, aiming this way: the living colleague in reach and ahead, otherwise oneself.
func target(p: Player, d: Vector2) -> int:
	var best := p.peer
	var near: float = Balance.AID.reach
	for o: Player in w.players.values():
		var r := o.pos - p.pos
		if o != p and not o.down and r.length() <= near and (r.length() < 0.3 or absf(rad_to_deg(r.angle_to(d))) < Balance.AID.arc) and clear(p.pos, o.pos):
			near = r.length()
			best = o.peer
	return best


## A colleague in that direction, but too far: the hint says to move closer.
func beyond(p: Player, d: Vector2) -> Player:
	for o: Player in w.players.values():
		var r := o.pos - p.pos
		if o != p and not o.down and r.length() > Balance.AID.reach and r.length() < 4.0 and absf(rad_to_deg(r.angle_to(d))) < 20.0 and clear(p.pos, o.pos):
			return o
	return null


func clear(a: Vector2, b: Vector2) -> bool:
	var l := a.distance_to(b)
	return l < 0.05 or w.room.ray(a, (b - a) / l, l) >= l - 0.2


# ---------- host ----------
## One kit for every player who is there when the floor begins, each in a place of its own, one room after the other.
func stock(n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([w.seed_value, w.level, "first aid"])
	var r := w.room
	var way := r.way_to(r.start)
	var used: Array[Vector2] = [r.depot.out]
	for it: Dictionary in w.items.values():
		used.append(it.pos)
	var order := range(r.rooms.size())
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: int = order[i]
		order[i] = order[j]
		order[j] = t
	for k in clampi(n, 1, 4):
		var at := Vector2.INF
		for attempt in 60:
			var a: Rect2i = r.rooms[order[(k + attempt / 20) % order.size()]]
			var p := Room.center(Vector2i(rng.randi_range(a.position.x + 1, a.end.x - 2), rng.randi_range(a.position.y + 1, a.end.y - 2)))
			if not r.reserved[r.idx(Room.cell_of(p))] and reachable(r, way, p) and used.all(func(u: Vector2) -> bool: return u.distance_to(p) > 1.2):
				at = p
				break
		if at == Vector2.INF:                            # a crowded floor: near the entrance, all the same
			at = r.nearest_free(r.start + Vector2.from_angle(k * TAU / 4.0) * 1.6)
		used.append(at)
		w._new_item("med", 0, at, [])


## On foot from the start, without moving anything.
static func reachable(r: Room, way: PackedInt32Array, p: Vector2) -> bool:
	if r.kind_at(p) != Room.FREE:
		return false
	var c := r.idx(Room.cell_of(p))
	var goal := r.idx(Room.cell_of(r.start))
	while c != goal:
		c = way[c]
		if c < 0 or r.kind[c] != Room.FREE:
			return false
	return true


@rpc("any_peer", "call_local", "reliable")
func sv_treat(slot: int, number: int, to: int) -> void:
	var q := w._caller()
	if not w.players.has(q) or not w.players.has(to) or w.phase > World.P.SIEGE or on.has(q) or by(to) != 0:
		return
	if w._vit[q].down or w._vit[to].down or w.players[q].grab >= 0 or w.kick.busy(q) or not w.backpack.has(q, slot, number, "med"):
		return
	if w._vit[to].hp >= w._max_hp(to) - 0.01 or q != to and not _in_reach(q, to):
		return
	rpc("cl_treat", q, to, 0.0)
	on[q].merge({"slot": slot, "number": number, "from": w.players[q].pos}, true)


func _in_reach(q: int, to: int) -> bool:
	var a: Vector2 = w.players[q].pos
	var b: Vector2 = w.players[to].pos
	return a.distance_to(b) <= Balance.AID.reach + 0.15 and clear(a, b)      # a colleague who walks is seen here a moment late


@rpc("any_peer", "call_local", "reliable")
func sv_stop() -> void:
	stop(w._caller(), "stop")


func stop(q: int, why: String) -> void:
	if on.has(q):
		rpc("cl_treated", q, why)


## Somebody was hurt: whatever they were giving or receiving is over.
func hurt(q: int) -> void:
	stop(q, "hurt")
	stop(by(q), "hurt")


func forget(q: int) -> void:
	on.erase(by(q))
	on.erase(q)


func stop_all() -> void:
	for q: int in on.keys():
		stop(q, "stop")


func tick(dt: float) -> void:
	for q: int in on.keys():
		var j: Dictionary = on[q]
		if not w.players.has(q) or not w.players.has(j.to) or w._vit[q].down or w._vit[j.to].down:
			stop(q, "hurt")
		elif w._vit[j.to].hp >= w._max_hp(j.to) - 0.01:
			stop(q, "well")
		elif j.to != q and (not _in_reach(q, j.to) or w.players[q].pos.distance_to(j.from) > 0.5) or not w.backpack.has(q, j.slot, j.number, "med"):
			stop(q, "far")
		elif j.t + dt >= Balance.AID.secs:
			_complete.call_deferred(q, j)                  # after everything else of this step: a blow that lands now still counts


func _complete(q: int, j: Dictionary) -> void:
	if on.get(q) == j and w.players.has(j.to) and not w.backpack.take(q, j.slot, j.number, "med").is_empty():
		rpc("cl_treated", q, "done")
		w._heal(j.to, Balance.AID.hp)


# ---------- everyone ----------
## t: seconds already done, for whoever joins halfway.
@rpc("authority", "call_local", "reliable")
func cl_treat(q: int, to: int, t: float) -> void:
	if w.room == null or not w.players.has(q):
		return
	on[q] = {"to": to, "t": t}
	w.players[q].care(to != q)
	Sfx.at2("bandage", w.players[q].pos)


@rpc("authority", "call_local", "reliable")
func cl_treated(q: int, why: String) -> void:
	if not on.has(q):
		return
	var to: int = on[q].to
	on.erase(q)
	if w.room == null or not w.players.has(q):
		return
	w.players[q].care_over()
	var said: String = {"done": "Treatment complete", "well": "No treatment needed"}.get(why, "Treatment interrupted")
	for k: int in [q, to]:
		if w.players.has(k) and w.players[k].local:
			w.players[k].say(said)
	if why == "done" and w.players.has(to):
		var p: Player = w.players[to]
		Sfx.at2("treated", p.pos)
		w.fx.flash(Vector3(p.pos.x, 1.0, p.pos.y), Color(0.3, 1.0, 0.5), 3.0, 0.5)


func clear_all() -> void:
	for q: int in on:
		if w.players.has(q):
			w.players[q].care_over()
	on.clear()


func _physics_process(dt: float) -> void:
	for q: int in on:
		on[q].t += dt
