class_name Backpack
extends Node
## Three fixed places for bombs, traps, melee weapons and first aid kits. The host keeps every bag; players predict theirs and are corrected by cl_bag.
## A place is [] or [kind, type, uses, number]: kind "bomb", "trap", "weapon" or "med"; uses only matters for what breaks; number tells two equal items apart.
## Nothing ever moves from one place to another. Child of World, named "Backpack".
const PLACES := 3
const SHY := 0.75            # seconds before whoever left an item can take it back
const REACH := 0.85          # how close one must be to pick something up

var w: World
var bags := {}               # server: peer -> places
var _last := {}              # server: peer -> number of the last exchange asked for
static var _n := 0


static func item(k: String, type: int, uses := 1) -> Array:
	_n += 1
	return [k, type, uses, _n]


static func fresh() -> Array:
	var out := []
	for i in DB.TRAPS.size():
		for k in DB.TRAPS[i].start:
			out.append(item("trap", i))
	out.resize(PLACES)
	return out.map(func(e: Variant) -> Array: return e if e is Array else [])


static func find(bag: Array, k: String, type := -1) -> int:
	return bag.find_custom(func(e: Array) -> bool: return not e.is_empty() and e[0] == k and (type < 0 or e[1] == type))


## The lowest empty place, -1 if there is none.
static func gap(bag: Array) -> int:
	return bag.find_custom(func(e: Array) -> bool: return e.is_empty())


static func count(bag: Array) -> int:
	return bag.reduce(func(n: int, e: Array) -> int: return n + int(not e.is_empty()), 0)


## The next full place after this one, going round; the same one if there is no other.
static func after(bag: Array, from: int) -> int:
	for i in range(1, PLACES + 1):
		if not bag[(from + i) % PLACES].is_empty():
			return (from + i) % PLACES
	return from


static func data(e: Array) -> Dictionary:
	match str(e[0]):
		"bomb": return DB.BOMBS[e[1]]
		"trap": return DB.TRAPS[e[1]]
		"med": return DB.MEDS[e[1]]
		"weapon": return DB.WEAPONS[e[1]]
	push_error("unknown kind of item: %s" % [e])
	return {}


static func title(e: Array) -> String:
	return L10n.of(str(e[0]), data(e).id)


## "12 hits left", "40% left"; "" for what is used once.
static func left(e: Array) -> String:
	if e[0] != "weapon":
		return ""
	var most: int = DB.WEAPONS[e[1]].mag
	return L10n.text("hud.item_part", {"percent": L10n.percent(float(e[2]) / most)}) if most > 60 else L10n.text("hud.item_hits", {"n": e[2]})


# ---------- host ----------
func begin(q: int) -> void:
	bags[q] = fresh()


func send(q: int) -> void:
	rpc_id(q, "cl_bag", bags[q])


## Is exactly this item in this place?
func has(q: int, slot: int, number: int, k := "") -> bool:
	return bags.has(q) and slot >= 0 and slot < PLACES and not bags[q][slot].is_empty() and bags[q][slot][3] == number and (k == "" or bags[q][slot][0] == k)


## Uses up exactly this item: [] if it is not there, and the player is told what the bag really holds.
func take(q: int, slot: int, number: int, k: String) -> Array:
	var e := []
	if has(q, slot, number, k):
		e = bags[q][slot]
		bags[q][slot] = []
	if bags.has(q):
		send(q)
	return e


## One more blow with this very melee weapon.
func wear(q: int, wpn: int, number: int) -> bool:
	if not bags.has(q):
		return false
	for i in PLACES:
		var e: Array = bags[q][i]
		if not e.is_empty() and e[0] == "weapon" and e[1] == wpn and e[3] == number:
			e[2] -= 1
			if e[2] <= 0:
				bags[q][i] = []
				send(q)
			return true
	return false


## Adds an item in the first empty place. False = no room.
func put(q: int, k: String, type: int, uses := 1) -> bool:
	if not bags.has(q) or gap(bags[q]) < 0:
		return false
	bags[q][gap(bags[q])] = item(k, type, uses)
	send(q)
	return true


## Exchanges what is in this place with what is on the ground, all or nothing. n: number of the request, to ignore repeats.
@rpc("any_peer", "call_local", "reliable")
func sv_exchange(id: int, slot: int, number: int, n: int) -> void:
	var q := w._caller()
	if n <= _last.get(q, 0) or not w.near_item(q, id):
		return
	_last[q] = n
	var it: Dictionary = w.items[id]
	if it.kind == "ammo" or not has(q, slot, number) or gap(bags[q]) >= 0 or w.medic.busy(q) or w.kicking(q) or w.players[q].grab >= 0 or it.from == q and w.clock < it.until:
		send(q)
		return
	var spot := w.drop_spot(it.pos)
	if spot == Vector2.INF:
		w.rpc_id(q, "cl_say", q, World.SAY.NO_DROP)
		return
	var old: Array = bags[q][slot]
	bags[q][slot] = item(it.kind, it.type, w.uses_of(q, it))
	w.rpc("cl_item_gone", id)
	w._new_item(old[0], old[1], spot, [old[2], 0] if old[0] == "weapon" else [], q)
	send(q)
	w.rpc_id(q, "cl_got", it.kind, it.type, it.ammo)


@rpc("any_peer", "call_local", "reliable")
func sv_throw(slot: int, number: int, to: Vector2) -> void:
	var q := w._caller()
	if not w.players.has(q) or w._vit[q].down or w.medic.busy(q) or not to.is_finite():
		return
	var e := take(q, slot, number, "bomb")
	if not e.is_empty():
		w.bombs.throw(q, e[1], to)


# ---------- everyone ----------
@rpc("authority", "call_local", "reliable")
func cl_bag(bag: Array) -> void:
	if w.me():
		w.me().set_bag(bag)
