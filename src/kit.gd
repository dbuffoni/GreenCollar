class_name Kit
extends RefCounted
## The gadgets of one player at work, on the host only. One subclass per main weapon, in src/kits; World.sv_fire calls prepare, landed and fired.
## House rules, true for every gadget: no chains (what a gadget does never triggers another), no ammo, the kills are the player's, damage cards count
## but there are no critical hits, furniture is left alone, colleagues and the player get hurt according to Friendly.
var w: World
var q := 0
var pl: Player:
	get:
		return w.players[q]


func lv(id: String) -> int:
	return w.gadgets.level(q, id)


func num(id: String, key: String) -> float:
	return w.gadgets.num(q, id, key)


# ---------- to override ----------
## Before the shot: may change the weapon (a copy) and returns the directions.
func prepare(_wpn: Dictionary, _o: Vector2, dirs: PackedVector2Array) -> PackedVector2Array:
	return dirs


## After each bullet. r: {end, hits, kills, who: [[zombie, killed, distance], ...]}.
func landed(_wpn: Dictionary, _o: Vector2, _d: Vector2, _r: Dictionary) -> void:
	pass


## After the whole shot, pellets included.
func fired(_wpn: Dictionary, _o: Vector2, _dirs: PackedVector2Array, _all: Array[Dictionary]) -> void:
	pass


func reloaded(_n: int) -> void:
	pass


func tick(_dt: float) -> void:
	pass


## A grenade gets where it was going. true: the kit takes care of the explosion.
func arrived(_wpn: Dictionary, _at: Vector2, _mul: float, _r: Dictionary) -> bool:
	return false


## Damage about to be taken from somebody standing there: returns how much gets through.
func guard(dmg: float, _from: Vector2) -> float:
	return dmg


func bitten(_z: Horde.Z) -> void:
	pass


## Somebody this player had set alight with green flames burnt to death.
func rise(_z: Horde.Z) -> void:
	pass


## New floor.
func clear() -> void:
	pass


# ---------- tools ----------
func hurt(z: Horde.Z, dmg: float, dir := Vector2.ZERO, kb := 0.0, stun := 0.0, by := {}) -> bool:
	return w.gadgets.hurt(q, z, dmg, dir, kb, stun, by)


## Explosion of a gadget. Lights toner and oil, but leaves furniture alone.
func boom(p: Vector2, r: float, dmg: float, kb := 5.0, size := 0.6) -> void:
	for z in w.horde.in_radius(p, r):
		var v := z.pos - p
		hurt(z, dmg * (1.0 - 0.5 * v.length() / r), v.normalized(), kb, 0.4, {"how": "blast"})
	w.zones.ignite(p, r * 0.5)
	Friendly.blast(w, p, r, dmg)
	show("boom", [p], size)


## A shot nobody fired: from a point to a zombie, through colleagues on the way.
func stray(from: Vector2, z: Horde.Z, dmg: float, kb := 0.0) -> void:
	var d := (z.pos - from).normalized()
	var to := z.pos
	show("shot", [from, to])
	hurt(z, dmg, d, kb, 0.0, {"how": "shot"})
	for v in Friendly.between(w, 0, from + d * 0.35, to):
		w._hurt(v, Friendly.of("shot", dmg))


## Zombies in sight of a point, nearest first.
func near(p: Vector2, r: float, skip: Array = []) -> Array[Horde.Z]:
	var out: Array[Horde.Z] = []
	for z in w.horde.in_radius(p, r):
		var v := z.pos - p
		var l := v.length()
		if z in skip or z.entry >= 0 or l > 0.3 and w.room.ray(p, v / l, l) < l - 0.2:
			continue
		out.append(z)
	out.sort_custom(func(a: Horde.Z, b: Horde.Z) -> bool: return a.pos.distance_squared_to(p) < b.pos.distance_squared_to(p))
	return out


## Something to see on every computer (GadgetFx).
func show(kind: String, pts: Array, v := 0.0) -> void:
	w.gadgets.rpc("cl_show", kind, q, PackedVector2Array(pts), v)
