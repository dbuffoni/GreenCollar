extends Kit
## Pump shotgun: Slam the Door, Confetti, Hole Punch, Year-End Party.
const CLOSE := 3.0
var _shots := 0
var _thrown := {}            # zombie in flight -> those it has already run into


func clear() -> void:
	_thrown.clear()
	_shots = 0


func prepare(wpn: Dictionary, _o: Vector2, dirs: PackedVector2Array) -> PackedVector2Array:
	if lv("punch"):
		wpn["punch"] = num("punch", "r")
	if lv("party"):
		_shots += 1
		if _shots % 3 == 0:
			wpn.dmg *= num("party", "times")
			wpn.range = maxf(wpn.range, num("party", "r"))
			wpn.pierce = 99
			wpn.kb *= 1.6
	return dirs


func fired(_wpn: Dictionary, o: Vector2, dirs: PackedVector2Array, all: Array[Dictionary]) -> void:
	if lv("party") and _shots % 3 == 0:
		show("cannon", [o, o + dirs[0]])
	var seen := {}
	for r in all:
		for e: Array in r.who:
			var z: Horde.Z = e[0]
			if e[1] and lv("confetti"):
				show("confetti", [z.pos], num("confetti", "r"))
				for n in w.horde.in_radius(z.pos, num("confetti", "r")):
					if not Horde.steady(n):
						n.stun = maxf(n.stun, num("confetti", "stun"))
			elif lv("slam") and e[2] < CLOSE and z.hp > 0.0 and z.entry < 0 and not seen.has(z) and not Horde.steady(z):
				seen[z] = true
				z.kb = (z.pos - o).normalized() * sqrt(2.0 * Horde.DRAG * num("slam", "fly"))      # exactly as far as it says
				z.stun = maxf(z.stun, 0.8)
				_thrown[z] = [z]


func tick(_dt: float) -> void:
	for z: Horde.Z in _thrown.keys():
		if z.hp <= 0.0 or z.kb.length() < 1.0:
			_thrown.erase(z)
			continue
		for n in w.horde.in_radius(z.pos, 0.7):
			if n in _thrown[z] or n.entry >= 0 or Horde.steady(n):
				continue
			_thrown[z].append(n)
			n.stun = maxf(n.stun, 1.2)
			n.stun_as = Horde.S.FALLEN
			if num("slam", "dmg") > 0.0:
				hurt(n, num("slam", "dmg"), z.kb.normalized(), 2.0)
