extends Kit
## Flamethrower: Toner Mix, Spilled Coffee, Compressed Air, Project Evergreen.
const PUDDLES := 6
const BITE := 45.0
var _on := 0.0               # seconds of non-stop fire
var _quiet := 9.0
var _o := Vector2.ZERO
var _d := Vector2(0, 1)
var _spill := 0.0
var _puddles: Array[int] = []
var _hops := {}              # burning zombie -> how many more times its fire is passed on
var _mix := 0.0
var _balls: Array[Dictionary] = []


func clear() -> void:
	_on = 0.0
	_puddles.clear()
	_hops.clear()
	_balls.clear()
	w.horde.allies = w.horde.allies.filter(func(a: Horde.Z) -> bool: return a.green != q)


func fired(wpn: Dictionary, o: Vector2, dirs: PackedVector2Array, all: Array[Dictionary]) -> void:
	_quiet = 0.0
	_o = o
	_d = dirs[0].normalized()
	for e: Array in all[0].who:
		var z: Horde.Z = e[0]
		if lv("evergreen") and not Horde.steady(z) and not DB.ZOMBIES[z.type].has("boom"):
			z.green = q
			if e[1]:
				rise(z)
		if lv("mix") and z.hp > 0.0:
			_hops[z] = int(num("mix", "hops"))
	if lv("spilled") and _spill <= 0.0 and all[0].end > 1.6:
		_spill = 0.5
		_puddles = _puddles.filter(func(i: int) -> bool: return w.zones.live.has(i))
		if _puddles.size() >= PUDDLES:
			w.zones.rpc("cl_zone_gone", _puddles.pop_front())
		_puddles.append(w.zones.add("puddle", o + _d * w.horde.rng.randf_range(1.5, all[0].end - 0.1), {"t": num("spilled", "secs"), "by": q}))


func tick(dt: float) -> void:
	_quiet += dt
	_spill -= dt
	if _quiet < 0.2:
		_on += dt
	else:
		if lv("air") and _on >= 2.0:
			_let_go()
		_on = 0.0
	for b: Dictionary in _balls.duplicate():
		b.t -= dt
		if b.t <= 0.0:
			_balls.erase(b)
			boom(b.at, num("air", "r"), num("air", "dmg"), 14.0)
	_mix -= dt
	if _mix <= 0.0:
		_mix = 0.2
		_pass_on()
	for a: Horde.Z in w.horde.allies.filter(func(n: Horde.Z) -> bool: return n.green == q):
		_fight(a, dt)


## The ball stops at the first one it meets, or after eight metres.
func _let_go() -> void:
	var far := w.room.ray(_o, _d, 8.0)
	for z in w.horde.list:
		var v := z.pos - _o
		if v.dot(_d) > 0.0 and v.dot(_d) < far and absf(v.cross(_d)) < 0.5:
			far = v.dot(_d)
	var at := _o + _d * maxf(0.0, far - 0.15)
	_balls.append({"t": far / 12.0, "at": at})
	show("ball", [_o, at])


func _pass_on() -> void:
	for z: Horde.Z in _hops.keys():
		if z.hp <= 0.0 or z.burn <= 0.0:
			_hops.erase(z)
			continue
		if _hops[z] <= 0:
			continue
		for n in w.horde.in_radius(z.pos, 0.8):
			if n == z or n.burn > 0.0:
				continue
			n.burn = DB.WEAPONS[pl.main].burn
			n.green = z.green if not Horde.steady(n) and not DB.ZOMBIES[n.type].has("boom") else 0
			_hops[n] = _hops[z] - 1
			show("lit", [n.pos], n.id)


## Burnt to death: back on its feet, on our side. It has already been counted as a kill, and will not be again.
func rise(z: Horde.Z) -> void:
	if not lv("evergreen") or w.horde.allies.filter(func(n: Horde.Z) -> bool: return n.green == q).size() >= num("evergreen", "most"):
		return
	var a := w.horde.ally(z, q)
	a.timer = num("evergreen", "secs")
	show("rise", [a.pos])


func _fight(a: Horde.Z, dt: float) -> void:
	a.timer -= dt
	a.act_cd -= dt
	a.look -= dt
	if a.timer <= 0.0:
		w.horde.allies.erase(a)
		show("wilt", [a.pos], a.id)
		return
	if a.look <= 0.0:
		a.look = 0.25
		var all := near(a.pos, 9.0)
		a.foe = all[0] if not all.is_empty() else null
	a.state = Horde.S.CHASE
	if a.foe == null or a.foe.hp <= 0.0:
		return
	var v := a.foe.pos - a.pos
	a.yaw = lerp_angle(a.yaw, atan2(v.x, v.y), minf(1.0, dt * 9.0))
	if v.length() > 0.8:
		a.pos = w.room.slide(a.pos, v.normalized() * 2.2 * dt)
		return
	a.state = Horde.S.ATTACK
	if a.act_cd <= 0.0:
		a.act_cd = 0.6
		hurt(a.foe, BITE, v.normalized(), 1.0)
