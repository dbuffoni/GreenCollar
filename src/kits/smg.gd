extends Kit
## Submachine gun: Explosive Post-its, Shredder, Auto-Feed, Paper Storm.
const NOTES := 10
const STEP := 0.25
var notes := {}              # zombie -> how many
var _on := 0.0               # seconds of non-stop fire
var _quiet := 9.0
var _t := 0.0


func clear() -> void:
	notes.clear()
	_on = 0.0


func prepare(wpn: Dictionary, _o: Vector2, dirs: PackedVector2Array) -> PackedVector2Array:
	if lv("shredder"):
		wpn["cut"] = num("shredder", "times")
	_quiet = 0.0
	return dirs


func landed(_wpn: Dictionary, _o: Vector2, _d: Vector2, r: Dictionary) -> void:
	for e: Array in r.who:
		if lv("postit"):
			notes[e[0]] = mini(NOTES, notes.get(e[0], 0) + 1)
			show("note", [e[0].pos])
		if e[1] and lv("feed"):
			var a: Array = w.arsenal.kit[q].ammo
			var n := mini(int(num("feed", "rounds")), pl.mag_of(pl.main) - a[0])
			if n > 0:
				w.arsenal.give(q, n, 0)


func tick(dt: float) -> void:
	for z: Horde.Z in notes.keys():
		if z.hp <= 0.0:                                # however it died, unless a gadget did it
			var n: int = notes[z]
			notes.erase(z)
			if not z.by_gadget:
				boom(z.pos, num("postit", "r"), num("postit", "dmg") * n, 2.0, 0.35)
				show("paper", [z.pos], n)
	_quiet += dt
	_on = _on + dt if _quiet < 0.2 else 0.0
	if _on < 1.0 or not lv("storm"):
		return
	_t -= dt
	if _t > 0.0:
		return
	_t = STEP
	show("storm", [pl.pos], num("storm", "r"))
	for z in w.horde.in_radius(pl.pos, num("storm", "r")):
		hurt(z, num("storm", "dps") * STEP)
	for v: int in w.players:
		if v != q and w.players[v].pos.distance_to(pl.pos) < num("storm", "r"):
			w._hurt(v, Friendly.BURN * STEP)
