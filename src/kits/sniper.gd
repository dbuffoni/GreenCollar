extends Kit
## Sniper rifle: Domino, Open-Plan Shot, Performance Review, Laser Printer.
var _still := 0.0
var _was := Vector2.INF
var _beam := -1


func clear() -> void:
	_still = 0.0
	_was = Vector2.INF
	_beam = -1


func tick(dt: float) -> void:
	_still = _still + dt if _was.distance_to(pl.pos) < 0.02 else 0.0
	_was = pl.pos


func prepare(wpn: Dictionary, _o: Vector2, dirs: PackedVector2Array) -> PackedVector2Array:
	if lv("open"):
		wpn["open"] = 1 + int(num("open", "walls"))
	return dirs


func fired(_wpn: Dictionary, o: Vector2, dirs: PackedVector2Array, all: Array[Dictionary]) -> void:
	var r: Dictionary = all[0]
	var d := dirs[0].normalized()
	if lv("domino"):
		for e: Array in r.who:
			if not e[1]:
				continue
			var at: Vector2 = e[0].pos
			for z in w.horde.in_radius(at, num("domino", "r")):
				var v := z.pos - at
				if v.dot(d) < 0.1 or absf(v.cross(d)) > 0.9 or z.entry >= 0 or Horde.steady(z):
					continue
				z.stun = maxf(z.stun, 1.2)
				z.stun_as = Horde.S.FALLEN
				if num("domino", "dmg") > 0.0:
					hurt(z, num("domino", "dmg"), d, 1.0)
	if lv("review") and _still >= num("review", "still") and not r.who.is_empty():
		var at: Vector2 = r.who[0][0].pos
		show("stamp", [at], 2.5)
		for z in w.horde.in_radius(at, 2.5):
			if not Horde.steady(z):
				z.stun = maxf(z.stun, 1.5)
	_still = 0.0
	if lv("printer") and r.end > 1.2:
		if w.zones.live.has(_beam):
			w.zones.rpc("cl_zone_gone", _beam)
		_beam = w.zones.add("beam", o + d * 0.9, {"b": o + d * r.end, "t": num("printer", "secs"), "dps": num("printer", "dps"), "by": q})
