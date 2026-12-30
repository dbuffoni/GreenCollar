extends Kit
## Double-barrel shotgun: Early Exit, Toner Shells, Severance, Golden Handshake. The jump back and the four barrels are in Player and Gadgets.handling.
var _kills := 0
var _was := Vector2.INF
var _move := Vector2.ZERO


func clear() -> void:
	_kills = 0
	_was = Vector2.INF


func tick(dt: float) -> void:
	if _was != Vector2.INF:
		_move = _move.lerp((pl.pos - _was) / maxf(dt, 0.001), 0.3)
	_was = pl.pos


func fired(_wpn: Dictionary, o: Vector2, dirs: PackedVector2Array, all: Array[Dictionary]) -> void:
	var aim := Vector2.ZERO
	for d in dirs:
		aim += d
	aim = aim.normalized()
	for r in all:
		_kills += r.kills
	if num("exit", "kb") > 0.0 and _move.dot(aim) < -0.5:
		for z in near(o, 3.0):
			if absf((z.pos - o).angle_to(aim)) < 0.8 and not Horde.steady(z):
				z.kb += aim * num("exit", "kb")
	if lv("shells"):
		for k in 4:
			var at := o + aim * (1.3 + k * 0.9)
			if w.room.ray(o, aim, 1.3 + k * 0.9) < 1.2 + k * 0.9:
				break
			w.zones.add("embers", at, {"t": num("shells", "secs"), "by": q})
	var a: Array = w.arsenal.kit[q].ammo
	if a[0] > 0:
		return
	if lv("sever") and _kills >= num("sever", "kills") and a[1] > 0:
		var n := mini(pl.mag_of(pl.main), a[1])
		w.arsenal.give(q, n, -n)
		show("ding", [o])
	_kills = 0
