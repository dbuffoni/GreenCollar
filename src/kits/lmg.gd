extends Kit
## Machine gun: Desk Mount, Overheat, Riot Clipboard, Overtime Machine.
const FULL := 14             # shots before the barrel spins at full speed (Player._shoot)
var _quiet := 9.0
var _row := 0                # shots in a row
var _n := 0
var _dir := Vector2(0, 1)
var _kill := 0.0             # seconds since the last kill, or since full speed was reached
var _used := 0.0             # seconds of overtime already claimed


func clear() -> void:
	_row = 0
	_n = 0
	_used = 0.0
	_quiet = 9.0


func fired(_wpn: Dictionary, o: Vector2, dirs: PackedVector2Array, all: Array[Dictionary]) -> void:
	_quiet = 0.0
	_dir = dirs[0].normalized()
	_row += 1
	if all[0].kills > 0 or _row == FULL:
		_kill = 0.0
	if lv("overtime") and _row >= FULL and _kill <= 2.0:
		w.arsenal.give(q, 1, 0)
	elif lv("mount") and w.gadgets.resting(o, _dir):
		_n += 1
		if _n % int(num("mount", "every")) != 0:
			w.arsenal.give(q, 1, 0)
	if lv("heat") and _row > num("heat", "after"):
		for e: Array in all[0].who:
			var z: Horde.Z = e[0]
			if z.hp > 0.0:
				if z.burn < 1.0:
					show("lit", [z.pos], z.id)
				z.burn = maxf(z.burn, 3.0)


func tick(dt: float) -> void:
	_quiet += dt
	_kill += dt
	if _quiet > 0.4:                                   # trigger released
		_row = 0
		_used = 0.0
	elif lv("overtime") and _row >= FULL and _kill <= 2.0:
		_used += dt
		if _used >= num("overtime", "secs"):
			_used = 0.0
			_row = 0
			w.gadgets.rpc_id(q, "cl_unwind")


func guard(dmg: float, from: Vector2) -> float:
	if not lv("riot") or _quiet > 0.4 or (from - pl.pos).normalized().dot(_dir) < 0.5:
		return dmg
	show("ding", [pl.pos + _dir * 0.5])
	return dmg * (1.0 - num("riot", "less"))


func bitten(z: Horde.Z) -> void:
	if num("riot", "kb") > 0.0 and _quiet <= 0.4 and (z.pos - pl.pos).normalized().dot(_dir) >= 0.5 and not Horde.steady(z):
		z.kb += (z.pos - pl.pos).normalized() * num("riot", "kb")
