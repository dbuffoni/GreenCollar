extends Kit
## Nail gun: Handyman, Loose Nails, Magnet, Human Barricade.
const PATCHES := 5
const STUCK := 8             # nails a zombie carries at most
const FIXED := 5             # nails that fix it to the floor
var nails := {}              # zombie -> nails stuck in it, for the Magnet
var _hold := {}              # zombie -> nails towards the Human Barricade
var _lost := 0
var _patches: Array[int] = []


func clear() -> void:
	nails.clear()
	_hold.clear()
	_patches.clear()
	_lost = 0


func prepare(wpn: Dictionary, _o: Vector2, dirs: PackedVector2Array) -> PackedVector2Array:
	if lv("handy"):
		wpn["gentle"] = true                           # copiers and servers are repaired, not blown up
	return dirs


func landed(_wpn: Dictionary, o: Vector2, d: Vector2, r: Dictionary) -> void:
	for e: Array in r.who:
		var z: Horde.Z = e[0]
		if z.hp <= 0.0:
			nails.erase(z)
			_hold.erase(z)
			continue
		if lv("magnet"):
			nails[z] = mini(STUCK, nails.get(z, 0) + 1)
		if lv("human") and z.pin <= 0.0 and not Horde.steady(z):
			_hold[z] = _hold.get(z, 0) + 1
			if _hold[z] >= FIXED and w.horde.list.filter(func(n: Horde.Z) -> bool: return n.pin > 0.0).size() < num("human", "most"):
				_hold.erase(z)
				z.pin = num("human", "secs")
				show("pinned", [z.pos], z.pin)
	if not r.who.is_empty():
		return
	var at: Vector2 = o + d * r.end
	if lv("handy"):
		var id := _in_the_way(o, d, r.end)
		if id >= 0:
			var f: Dictionary = w.room.furn[id]
			var full := float(DB.FURN[f.type].hp)
			if f.hp < full:
				f.hp = minf(full, f.hp + num("handy", "fix"))
				w.rpc("cl_furn_fixed", id, f.hp / full)
			return
	if lv("loose"):
		_lost += 1
		if _lost % 10 == 0:
			_patches = _patches.filter(func(i: int) -> bool: return w.zones.live.has(i))
			if _patches.size() >= PATCHES:
				w.zones.rpc("cl_zone_gone", _patches.pop_front())
			_patches.append(w.zones.add("pins", w.room.nearest_free(at - d * 0.3), {"charges": int(num("loose", "charges")), "by": q}))


## The furniture this nail ends in; low furniture too, although bullets pass over it.
func _in_the_way(o: Vector2, d: Vector2, reach: float) -> int:
	var t := 0.3
	while t < reach + 0.2:
		var id := w.furn_at(o + d * t)
		if id >= 0:
			return id
		t += 0.1
	return -1


func reloaded(_n: int) -> void:
	if not lv("magnet"):
		return
	for z: Horde.Z in nails:
		if z.hp <= 0.0:
			continue
		var dmg: float = nails[z] * num("magnet", "dmg")
		var from := z.pos
		show("nails", [from, pl.pos], nails[z])
		hurt(z, dmg, (pl.pos - from).normalized())
		for p in Friendly.between(w, q, from, pl.pos):
			w._hurt(p, Friendly.of("shot", dmg))
	nails.clear()
