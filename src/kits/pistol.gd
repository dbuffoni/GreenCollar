extends Kit
## Pistol: Laser Pointer, Rubber Bands, Read Receipt, Reply All.
const REACH := 4.0
const SHARE := 0.6


func prepare(wpn: Dictionary, o: Vector2, dirs: PackedVector2Array) -> PackedVector2Array:
	var most := deg_to_rad(num("laser", "deg"))
	if most == 0.0 or dirs.is_empty():
		return dirs
	var best := Vector2.ZERO
	for z in near(o, wpn.range):
		var a := absf((z.pos - o).angle_to(dirs[0]))
		if a < most:
			most = a
			best = (z.pos - o).normalized()
	return PackedVector2Array([best]) if best != Vector2.ZERO else dirs


func landed(wpn: Dictionary, o: Vector2, d: Vector2, r: Dictionary) -> void:
	var at: Vector2 = o + d * maxf(0.0, r.end - 0.1)
	var hit := []
	for e: Array in r.who:
		hit.append(e[0])
	var dmg: float = wpn.dmg
	for k in int(num("bands", "bounces")):
		var to := near(at, REACH, hit)
		if to.is_empty():
			break
		dmg *= SHARE
		stray(at, to[0], dmg)
		at = to[0].pos
		hit.append(to[0])


func fired(wpn: Dictionary, o: Vector2, _dirs: PackedVector2Array, all: Array[Dictionary]) -> void:
	var hit := []
	for r in all:
		for e: Array in r.who:
			hit.append(e[0])
	if lv("reply"):
		for z: Horde.Z in near(o, num("reply", "range"), hit).slice(0, 3):
			stray(o, z, wpn.dmg * num("reply", "share"))
	if lv("receipt") and all.any(func(r: Dictionary) -> bool: return r.kills > 0) and w.arsenal.kit[q].ammo[0] < num("receipt", "last"):
		var a: Array = w.arsenal.kit[q].ammo
		var n := mini(pl.mag_of(pl.main) - a[0], a[1])
		if n > 0:
			w.arsenal.give(q, n, -n)
			show("ding", [o])
