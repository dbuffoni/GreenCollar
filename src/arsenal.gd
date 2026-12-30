class_name Arsenal
extends Node
## Main weapons and their ammo. The host counts the rounds; each player predicts its own, so shooting never waits for the network.
## Child of World, named "Arsenal".
const LOW := 10.0            # seconds of fire left below which the counter turns red
const BOXES := 2             # ammo boxes in the rooms of every floor

var w: World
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


## A shot was asked for: is there a round for it? Counts it.
func spend(q: int, wpn: int) -> bool:
	if wpn == 0 or not kit.has(q):
		return wpn == 0 or w.god
	if wpn != kit[q].main:
		return w.backpack.wear(q, wpn) or w.god
	var a: Array = kit[q].ammo
	if a[0] <= 0:
		if not w.god:
			_refuse(q, "shot")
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
	if n < 0 or n > a[1] or a[0] + n > maxi(a[0], w.players[q].mag_of(kit[q].main)):
		_refuse(q, "reload of %d" % n)
		return
	a[0] += n
	a[1] -= n


func _refuse(q: int, what: String) -> void:
	if w.bot_mode:                                 # with honest players it never happens: the network tests look for this
		print("AMMO REFUSED %s, peer %d, %s" % [what, q, kit[q]])
	rpc_id(q, "cl_ammo", kit[q].ammo)


## How many rounds of a box fit: they go to the reserve.
func box(q: int) -> int:
	if not kit.has(q):
		return 0
	var a: Array = kit[q].ammo
	var n: int = clampi(most(kit[q].main) - a[0] - a[1], 0, DB.WEAPONS[kit[q].main].box)
	a[1] += n
	return n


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
