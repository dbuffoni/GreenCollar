class_name Gadgets
extends Node
## What vouchers buy: three gadgets and a final form for each main weapon. The host keeps vouchers and gadgets, everyone sees what the others have mounted.
## LIST: lv = how many levels, n = the numbers, [level I, level II]; the last of each four is the final form (one level). Words: localization/strings.csv, gadget.ID.
## The effects are in src/kits, one file per group of weapons. Child of World, named "Gadgets".
const SECS := 30.0           # to spend; what is not spent stays for the next floor
const COST := {"gadget": 1, "level": 1, "final": 2, "refill": 1}
const LIST := {
	"pistol": [
		{"id": "laser", "lv": 2, "n": {"deg": [15.0, 25.0]}},
		{"id": "bands", "lv": 2, "n": {"bounces": [1, 2]}},
		{"id": "receipt", "lv": 2, "n": {"last": [2, 4]}},
		{"id": "reply", "lv": 1, "n": {"share": [0.4], "range": [8.0]}}],
	"smg": [
		{"id": "postit", "lv": 2, "n": {"dmg": [6.0, 9.0], "r": [1.5, 2.0]}},
		{"id": "shredder", "lv": 2, "n": {"times": [2.0, 3.0]}},
		{"id": "feed", "lv": 2, "n": {"rounds": [3, 5]}},
		{"id": "storm", "lv": 1, "n": {"dps": [40.0], "r": [1.8]}}],
	"shotgun": [
		{"id": "slam", "lv": 2, "n": {"fly": [3.0, 4.5], "dmg": [0.0, 40.0]}},
		{"id": "confetti", "lv": 2, "n": {"stun": [0.8, 1.2], "r": [1.5, 2.2]}},
		{"id": "punch", "lv": 2, "n": {"r": [3.0, 5.0]}},
		{"id": "party", "lv": 1, "n": {"times": [2.0], "r": [10.0]}}],
	"crossbow": [
		{"id": "pencils", "lv": 2, "n": {"dmg": [80.0, 120.0], "r": [1.8, 2.4]}},
		{"id": "sender", "lv": 2, "n": {"share": [0.5, 1.0], "catch": [0.5, 0.75]}},
		{"id": "spike", "lv": 2, "n": {"secs": [3.0, 5.0]}},
		{"id": "tape", "lv": 1, "n": {"dmg": [60.0], "secs": [8.0], "long": [8.0]}}],
	"nailgun": [
		{"id": "handy", "lv": 2, "n": {"fix": [3.0, 5.0]}},
		{"id": "loose", "lv": 2, "n": {"charges": [10, 20]}},
		{"id": "magnet", "lv": 2, "n": {"dmg": [5.0, 8.0]}},
		{"id": "human", "lv": 1, "n": {"secs": [5.0], "most": [4]}}],
	"dbarrel": [
		{"id": "exit", "lv": 2, "n": {"far": [2.0, 3.5], "kb": [0.0, 9.0]}},
		{"id": "shells", "lv": 2, "n": {"secs": [2.0, 4.0]}},
		{"id": "sever", "lv": 2, "n": {"kills": [2, 1]}},
		{"id": "golden", "lv": 1, "n": {"mag": [4]}}],
	"rifle": [
		{"id": "desk", "lv": 2, "n": {"dmg": [80.0, 120.0], "r": [1.8, 2.2]}},
		{"id": "fill", "lv": 2, "n": {"r": [4.0, 7.0], "times": [1.0, 1.25]}},
		{"id": "marker", "lv": 2, "n": {"more": [0.15, 0.25], "secs": [3.0, 4.0]}},
		{"id": "results", "lv": 1, "n": {"secs": [4.0]}}],
	"sniper": [
		{"id": "domino", "lv": 2, "n": {"r": [2.0, 3.0], "dmg": [0.0, 60.0]}},
		{"id": "open", "lv": 2, "n": {"walls": [0, 1]}},
		{"id": "review", "lv": 2, "n": {"still": [2.0, 1.2]}},
		{"id": "printer", "lv": 1, "n": {"dps": [80.0], "secs": [3.0]}}],
	"tesla": [
		{"id": "cord", "lv": 2, "n": {"secs": [4.0, 7.0]}},
		{"id": "strip", "lv": 2, "n": {"secs": [3.0, 5.0]}},
		{"id": "carpet", "lv": 2, "n": {"most": [1.0, 2.0]}},
		{"id": "blackout", "lv": 1, "n": {"dmg": [60.0], "r": [8.0]}}],
	"lmg": [
		{"id": "mount", "lv": 2, "n": {"every": [2, 3]}},
		{"id": "heat", "lv": 2, "n": {"after": [50, 30]}},
		{"id": "riot", "lv": 2, "n": {"less": [0.6, 0.9], "kb": [0.0, 8.0]}},
		{"id": "overtime", "lv": 1, "n": {"secs": [10.0]}}],
	"flamer": [
		{"id": "mix", "lv": 2, "n": {"hops": [1, 2]}},
		{"id": "spilled", "lv": 2, "n": {"secs": [3.0, 6.0]}},
		{"id": "air", "lv": 2, "n": {"dmg": [60.0, 100.0], "r": [2.0, 2.6]}},
		{"id": "evergreen", "lv": 1, "n": {"secs": [5.0], "most": [4]}}],
	"launcher": [
		{"id": "sticky", "lv": 2, "n": {"times": [1.3, 1.6]}},
		{"id": "folders", "lv": 2, "n": {"dmg": [30.0, 45.0]}},
		{"id": "office", "lv": 2, "n": {"secs": [15.0, 9999.0]}},
		{"id": "hands", "lv": 1, "n": {"times": [1.25], "r": [4.0]}}],
}

var w: World
var vouchers := {}           # peer -> how many
var owned := {}              # peer -> {gadget id: level}
var open := {}               # server: peer -> has finished spending
var late := []               # server: secondary items that did not fit in the backpack: [peer, kind, type], left by the lift on the next floor
var secs := 0.0              # left to spend, on every computer
var kits := {}               # server: peer -> Kit, once something is mounted
var fx := GadgetFx.new()
var shown := false           # the voucher screen is on, on this computer


func _ready() -> void:
	fx.w = w
	add_child(fx)


## New floor.
func clear() -> void:
	fx.clear()
	for k: Kit in kits.values():
		k.clear()


## The gadgets at work when this weapon shoots; null without any.
func kit(q: int, wpn: int) -> Kit:
	return kits.get(q) if w.players.has(q) and wpn == w.players[q].main else null


func _mount(q: int) -> void:
	kits.erase(q)
	if owned[q].is_empty():
		return
	var k: Kit = load("res://src/kits/%s.gd" % DB.WEAPONS[w.players[q].main].id).new()
	k.w = w
	k.q = q
	kits[q] = k


func tick(dt: float) -> void:
	for q: int in kits.keys():
		if w.players.has(q):
			kits[q].tick(dt)
		else:
			kits[q].clear()
			kits.erase(q)


## Damage of a gadget: with the damage cards, credited to the player, marked so that it sets off nothing else.
func hurt(q: int, z: Horde.Z, dmg: float, dir: Vector2, kb: float, stun: float, by := {}) -> bool:
	if z.hp <= 0.0:
		return false
	z.by_gadget = true
	var dead := w.horde.damage(z, dmg * w.bonus(q), dir, kb, stun, by)
	z.by_gadget = dead
	if dead:
		w.credit(q, 1)
	return dead


## The weapon as this player handles it: gadgets that change the trigger, on the shooter's computer.
func handling(p: Player) -> Dictionary:
	var d: Dictionary = DB.WEAPONS[p.weapon]
	if p.weapon != p.main or owned.get(p.peer, {}).is_empty():
		return d
	if level(p.peer, "golden"):                       # a tap fires one barrel, holding fires all the others
		d = d.duplicate()
		d.auto = true
		d["burst"] = maxi(1, p.ammo[p.weapon][0]) if p.cooldown > -0.05 else 1
		d["gap"] = 0.02
	elif level(p.peer, "mount") and resting(p.pos, Vector2(sin(p.aim_yaw), cos(p.aim_yaw))):
		d = d.duplicate()
		d.spread *= 0.2
	elif p.surge > 0.0:
		d = d.duplicate()
		d.rate = d.get("gap", d.rate)
	return d


## Desk Mount: is there low furniture right ahead to lean on? Same answer for the shooter and for the host.
func resting(p: Vector2, d: Vector2) -> bool:
	for t: float in [0.45, 0.65, 0.85]:
		if w.room and w.room.kind_at(p + d * t) == Room.LOW:
			return true
	return false


## Overtime is over: the barrel starts spinning from scratch.
@rpc("authority", "call_local", "reliable")
func cl_unwind() -> void:
	if w.me():
		w.me()._spin = 0.0
		w.me().say(L10n.text("say.unwind"))


## Four bursts on target: no pauses for a while.
@rpc("authority", "call_local", "reliable")
func cl_surge(t: float) -> void:
	if w.me():
		w.me().surge = t
		w.me().say(L10n.text("say.surge"))


@rpc("authority", "call_local", "unreliable")
func cl_show(kind: String, q: int, pts: PackedVector2Array, v: float) -> void:
	if w.room and not pts.is_empty():
		fx.show_it(kind, q, pts, v)


static func of(weapon: int) -> Array:
	return LIST.get(DB.WEAPONS[weapon].id, [])


## Where the icon of a gadget is in assets/gadgets.png (tools/make_icons.py): one row per weapon, in the order of LIST.
static func icon(weapon: int, i: int) -> Rect2:
	return Rect2(i * 96, LIST.keys().find(DB.WEAPONS[weapon].id) * 96, 96, 96)


static func final(weapon: int) -> Dictionary:
	return of(weapon)[3]


func level(q: int, id: String) -> int:
	return owned.get(q, {}).get(id, 0)


## A number of the gadget at the level this player has, 0 if it is not mounted.
func num(q: int, id: String, key: String) -> float:
	var l := level(q, id)
	if l == 0:
		return 0.0
	for g: Dictionary in of(w.players[q].main):
		if g.id == id:
			return float(g.n[key][mini(l, g.n[key].size()) - 1])
	return 0.0


## Why this cannot be bought (a key of the texts, shop.no...), "" if it can. what: a gadget id or "refill".
func why_not(q: int, what: String) -> String:
	if not w.players.has(q):
		return "shop.no.away"
	var have: int = vouchers.get(q, 0)
	if what == "refill":
		return "" if have >= COST.refill else "shop.no.money"
	var all := of(w.players[q].main)
	var i := all.find_custom(func(g: Dictionary) -> bool: return g.id == what)
	if i < 0:
		return "shop.no.weapon"
	if level(q, what) >= all[i].lv:
		return "shop.no.mounted" if i == 3 else "shop.no.top"
	if i == 3 and range(3).any(func(k: int) -> bool: return level(q, all[k].id) == 0):
		return "shop.no.three"
	return "" if have >= price(q, what) else ("shop.no.two" if i == 3 else "shop.no.money")


func price(q: int, what: String) -> int:
	if what == "refill":
		return COST.refill
	return COST.final if final(w.players[q].main).id == what else (COST.gadget if level(q, what) == 0 else COST.level)


# ---------- host ----------
func begin(q: int, cleared := 0) -> void:
	owned[q] = {}
	vouchers[q] = cleared
	kits.erase(q)
	if w.bot_mode:                                 # a bot that starts higher up has already been shopping
		var what := for_bot(q)
		while what != "" and what != "refill":
			vouchers[q] -= price(q, what)
			owned[q][what] = level(q, what) + 1
			what = for_bot(q)
		if not owned[q].is_empty():
			_mount(q)
			w.arsenal.mounted(q)
	tell(q)


func tell(q: int) -> void:
	rpc("cl_gear", q, owned[q], vouchers[q])


## A floor is cleared: one voucher each, before the cards.
func reward() -> void:
	open.clear()
	for q: int in w.players:
		vouchers[q] = vouchers.get(q, 0) + 1
		if not owned.has(q):
			owned[q] = {}
		tell(q)


## The card is chosen: this player can start spending.
func welcome(q: int) -> void:
	open[q] = false
	rpc_id(q, "cl_shop", true, SECS)


## Back after losing the connection: the counter is still open for whoever had not finished.
func again(q: int) -> void:
	if open.has(q) and not open[q]:
		rpc_id(q, "cl_shop", true, SECS)


func start_clock() -> void:
	for q: int in open:
		if not open[q]:
			rpc_id(q, "cl_shop", true, SECS)


func all_done() -> bool:
	return open.values().all(func(d: bool) -> bool: return d)


func close() -> void:
	open.clear()
	rpc("cl_shop", false, 0.0)


@rpc("any_peer", "call_local", "reliable")
func sv_buy(what: String) -> void:
	buy(w._caller(), what)


func buy(q: int, what: String) -> bool:
	if w.phase != World.P.CLEAR or not open.has(q) or open[q] or why_not(q, what) != "":
		if owned.has(q):
			tell(q)
		return false
	vouchers[q] -= price(q, what)
	if what == "refill":
		w.arsenal.fill(q)
		var s := DB.secondary(w.horde.rng, w.level + 1)
		var uses: int = w.players[q].mag_of(s[1]) if s[0] == "weapon" else 1
		if not w.backpack.put(q, s[0], s[1], uses):
			late.append([q, s[0], s[1]])
			w.rpc("cl_say", q, World.SAY.LATE, s[0], s[1])
	else:
		owned[q][what] = level(q, what) + 1
		_mount(q)
		w.arsenal.mounted(q)
	tell(q)
	return true


@rpc("any_peer", "call_local", "reliable")
func sv_done() -> void:
	var q := w._caller()
	if open.has(q):
		open[q] = true
		rpc_id(q, "cl_shop", false, 0.0)


## The new floor is ready: what did not fit is next to its owner.
func deliver() -> void:
	for e: Array in late:
		if w.players.has(e[0]):
			w._new_item(e[1], e[2], w.room.nearest_free(w.players[e[0]].pos + Vector2(0.9, 0.4)), [])
	late.clear()


# ---------- everyone ----------
@rpc("authority", "call_local", "reliable")
func cl_gear(q: int, have: Dictionary, n: int) -> void:
	if w.players.has(q) and w.players[q].local and n < vouchers.get(q, 0) and not w.server:
		Sfx.ui("card")
	owned[q] = have.duplicate()
	vouchers[q] = n


@rpc("authority", "call_local", "reliable")
func cl_shop(on: bool, t: float) -> void:
	shown = on
	secs = t


func _process(dt: float) -> void:
	secs = maxf(0.0, secs - dt)


## Bots: gadgets in the order of the table, then the final form as soon as they can afford it, then the second levels.
func for_bot(q: int) -> String:
	var all := of(w.players[q].main)
	for g: Dictionary in all.slice(0, 3):
		if level(q, g.id) == 0:
			return g.id if why_not(q, g.id) == "" else ""
	if level(q, all[3].id) == 0:
		return all[3].id if why_not(q, all[3].id) == "" else ""
	for g: Dictionary in all.slice(0, 3):
		if why_not(q, g.id) == "":
			return g.id
	return "refill" if why_not(q, "refill") == "" else ""


## "Laser Pointer II, Rubber Bands I": what a player has mounted.
func summary(q: int) -> String:
	var out := PackedStringArray()
	for g: Dictionary in of(w.players[q].main):
		var l := level(q, g.id)
		if l > 0:
			out.append(L10n.of("gadget", g.id) + ("" if g.lv == 1 else [" I", " II"][l - 1]))
	return ", ".join(out)
