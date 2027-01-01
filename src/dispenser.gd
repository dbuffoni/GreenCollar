class_name Dispenser
extends Node
## The ammunition cabinet: the only source of ordinary ammunition. One box at a time, for whoever gets there first; the next one takes a while, and only during the siege.
## The host decides; everyone sees the lamp and the seconds. Child of World, named "Dispenser".
enum S {READY, REFILL, BLOCKED}

var w: World
var state := S.READY
var left := 0.0              # seconds to the next box
var span := 40.0             # seconds a whole refill takes on this floor
var box := -1                # server: the item waiting to be collected
var _try := 0.0


# ---------- host ----------
## A new floor, with this many players: who comes or goes later does not change it.
func begin(n: int) -> void:
	span = Balance.REFILL[clampi(n, 1, 4) - 1]
	box = -1
	_out()


func _out() -> void:
	w._new_item("ammo", 0, w.room.depot.out, [])
	box = w._item_id
	rpc("cl_cabinet", S.READY, 0.0, span)


func clear() -> bool:
	return w.room.kind_at(w.room.depot.out) == Room.FREE


## Nothing else is left where the box comes out.
func covers(p: Vector2) -> bool:
	return not w.room.depot.is_empty() and p.distance_to(w.room.depot.out) < 0.45


## The box was collected.
func taken(id: int) -> void:
	if id == box:
		box = -1
		rpc("cl_cabinet", S.REFILL, span, span)


## The kill streak: what is missing arrives at once. A box still waiting is not doubled.
func hurry() -> void:
	if state == S.REFILL:
		left = 0.0


func tick(dt: float) -> void:
	if w.room.depot.is_empty():
		return
	match state:
		S.READY:
			if not w.items.has(box):                       # gone without being collected: there is always exactly one
				_out()
		S.REFILL:
			if left <= 0.0:
				if clear():
					_out()
				else:
					rpc("cl_cabinet", S.BLOCKED, 0.0, span)
		S.BLOCKED:
			_try -= dt
			if _try <= 0.0:
				_try = 0.25
				if clear():
					_out()


func tell(q: int) -> void:
	rpc_id(q, "cl_cabinet", state, left, span)


# ---------- everyone ----------
@rpc("authority", "call_local", "reliable")
func cl_cabinet(s: int, secs: float, whole: float) -> void:
	if w.room == null:
		return
	var was := state
	state = s as S
	left = secs
	span = whole
	w.view.cabinet(state == S.READY, was != S.READY and state == S.READY)
	if was != S.READY and state == S.READY:
		Sfx.at2("dispense", w.room.depot.pos)


func _physics_process(dt: float) -> void:
	if state == S.REFILL and (w.phase == World.P.SIEGE or w.drill):
		left = maxf(0.0, left - dt)
	if w.room:
		w.view.cabinet_text("OK" if state == S.READY else "!" if state == S.BLOCKED else "%d" % ceili(left))


## What the label on the cabinet says.
func text() -> String:
	match state:
		S.READY: return L10n.text("cabinet.ready")
		S.BLOCKED: return L10n.text("cabinet.blocked")
	return L10n.text("cabinet.next", {"seconds": ceili(left)}) if w.phase == World.P.SIEGE or w.drill else L10n.text("cabinet.siege")
