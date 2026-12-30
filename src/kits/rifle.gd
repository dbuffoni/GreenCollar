extends Kit
## Assault rifle: Desk Launcher, Auto-Fill, Highlighter, Quarterly Results.
const PAUSE := 0.2           # a longer gap than this starts a new burst
var _quiet := 9.0
var _bursts := 0
var _good := 0               # bursts on target in a row
var _hit := false            # this burst has hit somebody
var _fell := Vector2.INF     # where the last one of this burst fell
var _free := 0.0
var _grenades: Array[Dictionary] = []


func clear() -> void:
	_grenades.clear()
	_good = 0
	_free = 0.0


func fired(wpn: Dictionary, o: Vector2, dirs: PackedVector2Array, all: Array[Dictionary]) -> void:
	var r: Dictionary = all[0]
	var fresh := _quiet > PAUSE
	_quiet = 0.0
	if fresh:
		_bursts += 1
		if not _hit:
			_good = 0
		_hit = false
		_fell = Vector2.INF
		if lv("desk") and _bursts % 5 == 0:
			var far: float = r.who[0][2] if not r.who.is_empty() else minf(r.end, 11.0)      # bullets go through, a grenade does not
			var at: Vector2 = o + dirs[0] * maxf(0.0, far - 0.15)
			_grenades.append({"t": World._flight(o.distance_to(at)), "at": at})
			show("grenade", [o, at])
	if _free > 0.0:
		w.arsenal.give(q, 1, 0)
	elif r.hits > 0 and not _hit:
		_good += 1
		if lv("results") and _good >= 4:
			_good = 0
			_free = num("results", "secs")
			w.gadgets.rpc_id(q, "cl_surge", _free)
	if r.hits > 0:
		_hit = true
	elif lv("fill") and _fell != Vector2.INF:
		var to := near(_fell, num("fill", "r"))
		if not to.is_empty():
			stray(_fell, to[0], wpn.dmg * num("fill", "times"), wpn.kb)
	for e: Array in r.who:
		if e[1]:
			_fell = e[0].pos
		elif lv("marker"):
			e[0].mark = maxf(e[0].mark if e[0].mark_t > 0.0 else 0.0, num("marker", "more"))
			e[0].mark_t = num("marker", "secs")
			show("mark", [e[0].pos])


func tick(dt: float) -> void:
	_quiet += dt
	_free -= dt
	for g: Dictionary in _grenades.duplicate():
		g.t -= dt
		if g.t <= 0.0:
			_grenades.erase(g)
			boom(g.at, num("desk", "r"), num("desk", "dmg"))
