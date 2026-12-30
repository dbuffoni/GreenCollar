extends Kit
## Grenade launcher: Sticky Notes, Subfolders, Out of Office, All-Hands Meeting.
const MINES := 3
const TOUCH := 0.8           # how close a zombie has to get to a mine
var _set: Array[Dictionary] = []        # going off soon: {t, at, z, dmg, base, kb, r, suck}
var _mines: Array[Dictionary] = []      # the same, plus zone
var _small: Array[Dictionary] = []      # {t, at}


func clear() -> void:
	_set.clear()
	_mines.clear()
	_small.clear()


func arrived(wpn: Dictionary, at: Vector2, mul: float, r: Dictionary) -> bool:
	var b := {"t": 0.0, "at": at, "z": null, "dmg": wpn.dmg * mul, "base": wpn.dmg, "kb": wpn.kb, "r": wpn.radius, "suck": lv("hands") > 0}
	if r.who.is_empty() and lv("office"):
		_mines = _mines.filter(func(m: Dictionary) -> bool: return w.zones.live.has(m.zone))
		if _mines.size() >= MINES:
			w.zones.rpc("cl_zone_gone", _mines.pop_front().zone)
		b["zone"] = w.zones.add("mine", at, {"t": num("office", "secs"), "by": q})
		_mines.append(b)
		return true
	if not r.who.is_empty() and lv("sticky"):
		b.t = 1.0
		b.z = r.who[0][0]
		b.dmg *= num("sticky", "times")
		show("fuse", [at])
	_set.append(b)
	return true


func tick(dt: float) -> void:
	for m: Dictionary in _mines.duplicate():
		if not w.zones.live.has(m.zone):
			_mines.erase(m)
		elif w.horde.in_radius(m.at, TOUCH).any(func(z: Horde.Z) -> bool: return z.entry < 0):
			_mines.erase(m)
			w.zones.rpc("cl_zone_gone", m.zone)
			_set.append(m)
	for b: Dictionary in _set.duplicate():
		b.t -= dt
		if b.z and b.z.hp > 0.0:                       # it goes where they go
			b.at = b.z.pos
		if b.t > 0.0:
			continue
		if b.suck:
			_suck(b)
			continue
		_set.erase(b)
		_go_off(b)
	for s: Dictionary in _small.duplicate():
		s.t -= dt
		if s.t <= 0.0:
			_small.erase(s)
			boom(s.at, 1.2, num("folders", "dmg"), 3.0, 0.4)


## Attendance is mandatory.
func _suck(b: Dictionary) -> void:
	b.suck = false
	b.t = 0.5
	b.dmg *= num("hands", "times")
	show("suck", [b.at], num("hands", "r"))
	for z in near(b.at, num("hands", "r")):
		if not Horde.steady(z):
			var v: Vector2 = b.at - z.pos
			z.kb = v.normalized() * sqrt(2.0 * Horde.DRAG * maxf(0.0, v.length() - 0.4))


func _go_off(b: Dictionary) -> void:
	w.credit(q, w._blast(b.at, b.r, b.dmg, b.kb))
	Friendly.blast(w, b.at, b.r, b.base)
	w.rpc("cl_boom", b.at)
	if lv("folders"):
		for k in 4:
			var d := Vector2.from_angle(TAU * (k + 0.5) / 4.0)
			_small.append({"t": 0.3, "at": b.at + d * minf(1.6, maxf(0.0, w.room.ray(b.at, d, 1.6) - 0.15))})
