extends Kit
## Shock gun: Extension Cord, Power Strip, Static Carpet, Blackout. Its own current never hurts whoever holds it.
const LIVE := ["cabinet", "rack", "fridge"]
var _wired := {}             # furniture id -> [seconds left, next shock]
var _orbs: Array[int] = []
var _charge := 0.0
var _was := Vector2.INF
var _shots := 0


func clear() -> void:
	_wired.clear()
	_orbs.clear()
	_charge = 0.0
	_was = Vector2.INF
	_shots = 0


func prepare(wpn: Dictionary, _o: Vector2, dirs: PackedVector2Array) -> PackedVector2Array:
	if _charge > 0.0:
		wpn.dmg *= 1.0 + _charge
		_charge = 0.0
	return dirs


func landed(wpn: Dictionary, o: Vector2, d: Vector2, r: Dictionary) -> void:
	if lv("cord") and r.who.is_empty():
		var id := w.furn_at(o + d * (w.room.ray(o, d, wpn.range) + 0.1))
		if id >= 0 and w.room.furn[id].type in LIVE:
			_wired[id] = [num("cord", "secs"), 0.0]
	if lv("strip"):
		for e: Array in r.who:
			if not e[1]:
				continue
			_orbs = _orbs.filter(func(i: int) -> bool: return w.zones.live.has(i))
			if _orbs.size() >= 3:
				w.zones.rpc("cl_zone_gone", _orbs.pop_front())
			_orbs.append(w.zones.add("orb", e[0].pos, {"t": num("strip", "secs"), "by": q}))
	_shots += 1
	if lv("blackout") and _shots % 10 == 0:
		var all := w.horde.in_radius(o, num("blackout", "r"))
		show("blackout", [o] + all.slice(0, 24).map(func(z: Horde.Z) -> Vector2: return z.pos), num("blackout", "r"))
		for z in all:
			hurt(z, num("blackout", "dmg"), Vector2.ZERO, 0.0, 0.0 if Horde.steady(z) else 1.0)
		for v: int in w.players:
			if v != q and w.players[v].pos.distance_to(o) < num("blackout", "r") and not w.room.walled(o, w.players[v].pos):
				w._hurt(v, Friendly.BURN * wpn.rate)


func tick(dt: float) -> void:
	if lv("carpet") and _was != Vector2.INF and pl.sprinting:
		_charge = minf(num("carpet", "most"), _charge + 0.1 * minf(_was.distance_to(pl.pos), 1.0))
	_was = pl.pos
	for id: int in _wired.keys():
		var t: Array = _wired[id]
		t[0] -= dt
		t[1] -= dt
		if t[0] <= 0.0 or not w.room.furn.has(id):
			_wired.erase(id)
			continue
		if t[1] > 0.0:
			continue
		t[1] += 0.8
		var a := w.room.area_of(w.room.furn[id])
		show("wired", [a.position, a.end])
		for z in w.horde.in_rect(a.grow(0.5)):
			hurt(z, 20.0, Vector2.ZERO, 0.0, 0.0 if Horde.steady(z) else 0.3)
		for v: int in w.players:
			if v != q and a.grow(0.5).has_point(w.players[v].pos):
				w._hurt(v, Friendly.BURN * 0.8)
