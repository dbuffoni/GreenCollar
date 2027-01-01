class_name Arsenal
extends Node
## Main weapons and their ammo. The host counts the rounds; each player predicts its own, so shooting never waits for the network.
## Child of World, named "Arsenal".
const LOW := 10.0            # seconds of fire left below which the counter turns red

var w: World
var _gave := {}              # server: peer -> instant of the last gift
var kit := {}                # server: peer -> {main, ammo: [magazine, reserve]}


## Indices of the main weapons, in career order.
static func mains() -> Array[int]:
	var out: Array[int] = []
	for i in DB.WEAPONS.size():
		if DB.WEAPONS[i].has("rank"):
			out.append(i)
	out.sort_custom(func(a: int, b: int) -> bool: return DB.WEAPONS[a].rank * 100 + a < DB.WEAPONS[b].rank * 100 + b)
	return out


static func is_main(i: int) -> bool:
	return i > 0 and i < DB.WEAPONS.size() and DB.WEAPONS[i].has("rank")


static func allowed(i: int, points: int) -> bool:
	return is_main(i) and DB.WEAPONS[i].rank <= Balance.rank(points)


## The weapon with this id if the career allows it, the pistol otherwise.
static func pick(id: String, points: int) -> int:
	var i := DB.weapon(id)
	return i if allowed(i, points) else DB.weapon("pistol")


## Rounds that can be carried in all, magazine included.
static func most(i: int) -> int:
	return DB.WEAPONS[i].mag + DB.WEAPONS[i].reserve


## Average seconds taken by a round, reloads included.
static func pace(i: int) -> float:
	var d := DB.WEAPONS[i]
	var each: float = d.rate if not d.has("burst") else (d.rate + d.gap * (d.burst - 1)) / d.burst
	return each + d.reload / d.mag


static func low(i: int, rounds: int) -> bool:
	return rounds * pace(i) < LOW


static func full(i: int, mag: int) -> Array:
	var m := mini(mag, most(i))
	return [m, most(i) - m]


# ---------- host ----------
func begin(q: int) -> void:
	var p: Player = w.players[q]
	kit[q] = {"main": p.main, "ammo": full(p.main, p.mag_of(p.main))}


## A shot was asked for: is there a round for it? Counts it. number: which melee weapon of the backpack is in hand.
func spend(q: int, wpn: int, number := 0) -> bool:
	if wpn == 0 or not kit.has(q):
		return wpn == 0 or w.god
	if wpn != kit[q].main:
		return w.backpack.wear(q, wpn, number) or w.god
	var a: Array = kit[q].ammo
	if a[0] <= 0:
		if not w.god:
			refuse(q, "shot")
		return w.god
	a[0] -= 1
	return true


## The player finished reloading n rounds.
@rpc("any_peer", "call_local", "reliable")
func sv_reloaded(n: int) -> void:
	var q := w._caller()
	if not kit.has(q) or not w.players.has(q):
		return
	var a: Array = kit[q].ammo
	var room := maxi(0, w.players[q].mag_of(kit[q].main) - a[0])
	if w.clock - _gave.get(q, -9.0) < 1.5 and n >= 0 and (n > a[1] or n > room):      # a gift crossed the reload on the way: take what fits
		var fits := mini(room, a[1])
		a[0] += fits
		a[1] -= fits
		rpc_id(q, "cl_give", fits - n, n - fits)      # a difference here too: shots fired since then are on their way
		return
	if n < 0 or n > a[1] or n > room or q != 1 and n > 0 and not w.ref.reloaded(q, kit[q].main):
		refuse(q, "reload of %d" % n)
		return
	a[0] += n
	a[1] -= n
	var k := w.gadgets.kit(q, kit[q].main)
	if k:
		k.reloaded(n)


func refuse(q: int, what: String) -> void:
	if w.bot_mode:                                 # with honest players it never happens: the network tests look for this
		if not w.paper or w.bot_mode: print("AMMO REFUSED %s, peer %d, %s" % [what, q, kit[q]])
	rpc_id(q, "cl_ammo", kit[q].ammo)


## How many rounds of a box fit: they go to the reserve.
func box(q: int) -> int:
	if not kit.has(q):
		return 0
	var a: Array = kit[q].ammo
	var n: int = clampi(most(kit[q].main) - a[0] - a[1], 0, DB.WEAPONS[kit[q].main].box)
	a[1] += n
	return n


## Rounds given or moved by a gadget. Sent as a difference: shots still on their way are not lost or counted twice.
func give(q: int, mag: int, reserve: int) -> void:
	var a: Array = kit[q].ammo
	a[0] += mag
	a[1] += reserve
	_gave[q] = w.clock
	rpc_id(q, "cl_give", mag, reserve)


@rpc("authority", "call_local", "reliable")
func cl_give(mag: int, reserve: int) -> void:
	var p := w.me()
	if p and p.ammo.has(p.main):
		p.ammo[p.main][0] += mag
		p.ammo[p.main][1] += reserve
		if p.weapon == p.main and p.ammo[p.main][0] >= p.mag_of(p.main):      # full already: no need to go on reloading
			p.reloading = 0.0


## Bought with a voucher: everything back to the maximum.
func fill(q: int) -> void:
	kit[q].ammo = full(kit[q].main, w.players[q].mag_of(kit[q].main))
	rpc_id(q, "cl_ammo", kit[q].ammo)


## A gadget has been mounted: some change the magazine.
func mounted(_q: int) -> void:
	pass


## The host disagrees: its count wins.
@rpc("authority", "call_local", "reliable")
func cl_ammo(a: Array) -> void:
	if w.me():
		w.me().ammo[w.me().main] = a.duplicate()
