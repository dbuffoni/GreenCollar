class_name Friendly
extends RefCounted
## What players do to each other. Every rule of friendly fire is here; it only takes health: no pushes, no stuns. Damage bonuses are not counted.
const SHARE := {"shot": [0.10, 15.0], "melee": [0.10, 15.0], "blast": [0.25, 35.0]}      # share of the damage, limit per hit
const BURN := 6.0            # per second: fire, pools, beams, vortices, electricity


static func of(kind: String, dmg: float) -> float:
	return minf(dmg * SHARE[kind][0], SHARE[kind][1])


## An explosion of a player: everyone standing inside, whoever set it off included.
static func blast(w: World, p: Vector2, r: float, dmg: float) -> void:
	for q: int in w.players.keys():
		var d: float = w.players[q].pos.distance_to(p)
		if d < r:
			w._hurt(q, of("blast", dmg * (1.0 - 0.5 * d / r)))
