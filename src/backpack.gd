class_name Backpack
extends Node
## Three places for bombs, traps and melee weapons. The host keeps every bag; players predict theirs and are corrected by cl_bag.
## An entry is [kind, type, uses]: kind "bomb", "trap" or "weapon"; uses only matters for what breaks. Child of World, named "Backpack".
const PLACES := 3

var w: World
var bags := {}               # server: peer -> entries


static func fresh() -> Array:
	var out := []
	for i in DB.TRAPS.size():
		for k in DB.TRAPS[i].start:
			out.append(["trap", i, 1])
	return out


static func find(bag: Array, k: String, type: int) -> int:
	return bag.find_custom(func(e: Array) -> bool: return e[0] == k and e[1] == type)


static func data(e: Array) -> Dictionary:
	return (DB.BOMBS if e[0] == "bomb" else DB.TRAPS if e[0] == "trap" else DB.WEAPONS)[e[1]]


# ---------- host ----------
func begin(q: int) -> void:
	bags[q] = fresh()


func send(q: int) -> void:
	rpc_id(q, "cl_bag", bags[q])


## Uses one up. False if there is none: the player is told what the bag really holds.
func take(q: int, k: String, type: int) -> bool:
	if not bags.has(q):
		return false
	var i := find(bags[q], k, type)
	if i >= 0:
		bags[q].remove_at(i)
	send(q)
	return i >= 0


## One more blow with a melee weapon.
func wear(q: int, wpn: int) -> bool:
	if not bags.has(q):
		return false
	var i := find(bags[q], "weapon", wpn)
	if i < 0:
		return false
	bags[q][i][2] -= 1
	if bags[q][i][2] <= 0:
		bags[q].remove_at(i)
		send(q)
	return true


## Adds an item; with a full bag it takes the place of drop ([kind, type]), which comes back to be left on the ground. null = no room.
func put(q: int, k: String, type: int, uses: int, drop: Array) -> Variant:
	if not bags.has(q):
		return null
	var bag: Array = bags[q]
	var e := [k, type, uses]
	if bag.size() < PLACES:
		bag.append(e)
		send(q)
		return []
	var i := find(bag, str(drop[0]), int(drop[1])) if drop.size() == 2 else -1
	if i < 0:
		return null
	var old: Array = bag[i]
	bag[i] = e
	send(q)
	return old


@rpc("any_peer", "call_local", "reliable")
func sv_throw(type: int, to: Vector2) -> void:
	var q := w._caller()
	if not w.players.has(q) or w._vit[q].down or not to.is_finite() or type < 0 or type >= DB.BOMBS.size():
		return
	if take(q, "bomb", type):
		w.bombs.throw(q, type, to)


# ---------- everyone ----------
@rpc("authority", "call_local", "reliable")
func cl_bag(bag: Array) -> void:
	if w.me():
		w.me().set_bag(bag)
