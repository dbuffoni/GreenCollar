class_name Friendly
extends RefCounted
## What players do to each other. Every rule of friendly fire is here; it only takes health: no pushes, no stuns. Damage bonuses are not counted.
const SHARE := {"shot": [0.10, 15.0], "melee": [0.10, 15.0], "blast": [0.25, 35.0]}      # share of the damage, limit per hit
const HALF := 0.3            # half width of a player for a shot
const BURN := 6.0            # per second: fire, pools, beams, vortices, electricity


static func of(kind: String, dmg: float) -> float:
	return minf(dmg * SHARE[kind][0], SHARE[kind][1])


## Players standing on the segment a-b, but never skip: shots go through them and carry on.
static func between(w: World, skip: int, a: Vector2, b: Vector2, half := HALF) -> Array[int]:
	var out: Array[int] = []
	for q: int in w.players:
		var p: Player = w.players[q]
		if q != skip and not p.down and Geometry2D.get_closest_point_to_segment(p.pos, a, b).distance_to(p.pos) < half:
			out.append(q)
	return out


## Players reached by a blow or a jet.
static func ahead(w: World, skip: int, o: Vector2, d: Vector2, reach: float, arc: float) -> Array[int]:
	var out: Array[int] = []
	for q: int in w.players:
		var v: Vector2 = w.players[q].pos - o
		var l := v.length()
		if q == skip or w.players[q].down or l > reach or l > 0.7 and absf(rad_to_deg(v.angle_to(d))) > arc:
			continue
		if l < 0.3 or w.room.ray(o, v / l, l) >= l - 0.3:
			out.append(q)
	return out


## Whom this shot reaches, and how much each one loses (not yet limited). r: what the shot did (Horde.shoot, arc, chain).
static func shot(w: World, q: int, wpn: Dictionary, o: Vector2, d: Vector2, r: Dictionary, hurt: Dictionary) -> void:
	match wpn.get("mode", ""):
		"": for v in between(w, q, o, o + d * r.end): hurt[v] = hurt.get(v, 0.0) + wpn.base * SHARE.shot[0]
		"melee": for v in ahead(w, q, o, d, wpn.range, wpn.arc): hurt[v] = hurt.get(v, 0.0) + wpn.base * SHARE.melee[0]
		"cone":
			if wpn.has("burn"):
				for v in ahead(w, q, o, d, wpn.range, wpn.arc): hurt[v] = BURN * wpn.rate
		"chain":
			var a := o
			for b: Vector2 in r.pts:
				for v in between(w, q, a, b): hurt[v] = BURN * wpn.rate
				a = b


## The limit is per shot: all the pellets together.
static func settle(w: World, hurt: Dictionary) -> void:
	for q: int in hurt:
		w._hurt(q, minf(hurt[q], SHARE.shot[1]))


## An explosion of a player: everyone standing inside, whoever set it off included.
static func blast(w: World, p: Vector2, r: float, dmg: float) -> void:
	for q: int in w.players.keys():
		var d: float = w.players[q].pos.distance_to(p)
		if d < r:
			w._hurt(q, of("blast", dmg * (1.0 - 0.5 * d / r)))
