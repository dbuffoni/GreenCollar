extends Kit
## Crossbow: Exploding Pencils, Return to Sender, Paper Spike, Red Tape.
var _fuses: Array[Dictionary] = []      # {t, at, z}
var _back: Array[Dictionary] = []       # {t, at, dmg}
var _first := Vector2.INF               # where the first bolt of the pair is
var _first_t := 0.0


func clear() -> void:
	_fuses.clear()
	_back.clear()
	_first = Vector2.INF


func landed(wpn: Dictionary, o: Vector2, d: Vector2, r: Dictionary) -> void:
	var at: Vector2 = o + d * maxf(0.0, r.end - 0.12)
	var last: Horde.Z = r.who[-1][0] if not r.who.is_empty() and r.end - r.who[-1][2] < 0.2 else null
	if lv("pencils"):
		_fuses.append({"t": 1.0, "at": at, "z": last})
		show("fuse", [at])
	if lv("sender"):
		_back.append({"t": 0.35, "at": at, "dmg": wpn.dmg * num("sender", "share")})
	if lv("spike"):
		for e: Array in r.who:
			var z: Horde.Z = e[0]
			if e[1]:
				w.zones.add("skewer", z.pos, {"t": num("spike", "secs"), "by": q})
			elif not Horde.steady(z):
				z.pin = maxf(z.pin, num("spike", "secs"))
	if lv("tape"):
		if _first != Vector2.INF and _first_t > 0.0 and _first.distance_to(at) <= num("tape", "long") and _first.distance_to(at) > 0.8:
			w.zones.add("tape", _first, {"b": at, "t": num("tape", "secs"), "once": num("tape", "dmg"), "by": q})
			_first = Vector2.INF
		else:
			_first = at
			_first_t = 5.0


func tick(dt: float) -> void:
	_first_t -= dt
	for f: Dictionary in _fuses.duplicate():
		f.t -= dt
		if f.z and f.z.hp > 0.0:                       # stuck in somebody who is still walking
			f.at = f.z.pos
		if f.t <= 0.0:
			_fuses.erase(f)
			boom(f.at, num("pencils", "r"), num("pencils", "dmg"))
	for b: Dictionary in _back.duplicate():
		b.t -= dt
		if b.t > 0.0:
			continue
		_back.erase(b)
		var to := pl.pos
		var v: Vector2 = to - b.at
		show("bolt", [b.at, to])
		for z: Horde.Z in w.horde.list.duplicate():
			if Geometry2D.get_closest_point_to_segment(z.pos, b.at, to).distance_to(z.pos) < 0.4:
				hurt(z, b.dmg, v.normalized(), 2.0, 0.0, {"how": "heavy"})
		for p in Friendly.between(w, q, b.at, to):
			w._hurt(p, Friendly.of("shot", b.dmg))
		var a: Array = w.arsenal.kit[q].ammo
		if w.horde.rng.randf() < num("sender", "catch") and a[0] + a[1] < Arsenal.most(pl.main):
			w.arsenal.give(q, 0, 1)
			show("ding", [to])
