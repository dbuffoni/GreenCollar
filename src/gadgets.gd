class_name Gadgets
extends Node
## What vouchers buy: three gadgets and a final form for each main weapon. The host keeps vouchers and gadgets, everyone sees what the others have mounted.
## LIST: what = the effect, lv = the text of each level, n = its numbers, [level I, level II]; the last of each four is the final form (one level).
## The effects are in src/kits, one file per group of weapons. Child of World, named "Gadgets".
const SECS := 30.0           # to spend; what is not spent stays for the next floor
const COST := {"gadget": 1, "level": 1, "final": 2, "refill": 1}
const LIST := {
	"pistol": [
		{"id": "laser", "name": "Laser Pointer", "what": "Shots bend towards the zombie you point at", "lv": ["up to 15 degrees", "up to 25 degrees"], "n": {"deg": [15.0, 25.0]}},
		{"id": "bands", "name": "Rubber Bands", "what": "Shots bounce off walls and zombies, within 4 m, at 60% damage", "lv": ["1 bounce", "2 bounces"], "n": {"bounces": [1, 2]}},
		{"id": "receipt", "name": "Read Receipt", "what": "A kill with the last shots refills the magazine from the reserve", "lv": ["last 2 shots", "last 4 shots"], "n": {"last": [2, 4]}},
		{"id": "reply", "name": "Reply All", "what": "Every shot also leaves for the three nearest zombies, within 8 m", "lv": ["40% damage"], "n": {"share": [0.4], "range": [8.0]}}],
	"smg": [
		{"id": "postit", "name": "Explosive Post-its", "what": "Every shot sticks a note, 10 at most. When the zombie dies they all go off", "lv": ["6 damage each, 1.5 m", "9 damage each, 2 m"], "n": {"dmg": [6.0, 9.0], "r": [1.5, 2.0]}},
		{"id": "shredder", "name": "Shredder", "what": "Takes arms and legs off more often", "lv": ["twice as often", "three times as often"], "n": {"times": [2.0, 3.0]}},
		{"id": "feed", "name": "Auto-Feed", "what": "Every kill puts free rounds in the magazine", "lv": ["3 rounds", "5 rounds"], "n": {"rounds": [3, 5]}},
		{"id": "storm", "name": "Paper Storm", "what": "After a second of non-stop fire, a whirl of paper surrounds you while you shoot", "lv": ["40 damage a second within 1.8 m"], "n": {"dps": [40.0], "r": [1.8]}}],
	"shotgun": [
		{"id": "slam", "name": "Slam the Door", "what": "Within 3 m zombies fly back and knock down whoever they hit", "lv": ["they fly 3 m", "they fly 4.5 m, 40 damage to whoever is hit"], "n": {"fly": [3.0, 4.5], "dmg": [0.0, 40.0]}},
		{"id": "confetti", "name": "Confetti", "what": "The dead burst into confetti that stuns the ones nearby", "lv": ["0.8 s within 1.5 m", "1.2 s within 2.2 m"], "n": {"stun": [0.8, 1.2], "r": [1.5, 2.2]}},
		{"id": "punch", "name": "Hole Punch", "what": "Pellets go through every zombie that is close", "lv": ["up to 3 m", "up to 5 m"], "n": {"r": [3.0, 5.0]}},
		{"id": "party", "name": "Year-End Party", "what": "Every third shot is a confetti cannon that throws everyone back", "lv": ["double damage, up to 10 m"], "n": {"times": [2.0], "r": [10.0]}}],
	"crossbow": [
		{"id": "pencils", "name": "Exploding Pencils", "what": "The bolt explodes where it stops, after a second", "lv": ["80 damage, 1.8 m", "120 damage, 2.4 m"], "n": {"dmg": [80.0, 120.0], "r": [1.8, 2.4]}},
		{"id": "sender", "name": "Return to Sender", "what": "The bolt comes back and hits again. Sometimes you catch it", "lv": ["half damage, 1 bolt in 2 is caught", "full damage, 3 bolts in 4 are caught"], "n": {"share": [0.5, 1.0], "catch": [0.5, 0.75]}},
		{"id": "spike", "name": "Paper Spike", "what": "The dead stay skewered and slow down whoever passes. Survivors are held still", "lv": ["3 s", "5 s"], "n": {"secs": [3.0, 5.0]}},
		{"id": "tape", "name": "Red Tape", "what": "Two bolts in a row stretch a tape between them that cuts legs", "lv": ["60 damage to whoever crosses it, 8 s, up to 8 m"], "n": {"dmg": [60.0], "secs": [8.0], "long": [8.0]}}],
	"nailgun": [
		{"id": "handy", "name": "Handyman", "what": "Nails shot into furniture repair it", "lv": ["3 a nail", "5 a nail"], "n": {"fix": [3.0, 5.0]}},
		{"id": "loose", "name": "Loose Nails", "what": "Every 10 missed nails leave a patch of pins on the floor, 5 at most", "lv": ["10 steps", "20 steps"], "n": {"charges": [10, 20]}},
		{"id": "magnet", "name": "Magnet", "what": "Reloading calls the nails back to you, and they hurt again. 8 per zombie at most", "lv": ["5 damage a nail", "8 damage a nail"], "n": {"dmg": [5.0, 8.0]}},
		{"id": "human", "name": "Human Barricade", "what": "Whoever takes 5 nails is fixed to the floor and blocks the others", "lv": ["5 s, 4 zombies at most"], "n": {"secs": [5.0], "most": [4]}}],
	"dbarrel": [
		{"id": "exit", "name": "Early Exit", "what": "Shoot while stepping back, and the recoil throws you away", "lv": ["2 m", "3.5 m, and it pushes back whoever is in front"], "n": {"far": [2.0, 3.5], "kb": [0.0, 9.0]}},
		{"id": "shells", "name": "Toner Shells", "what": "Shots set fire to a cloud of toner 4 m long", "lv": ["burns for 2 s", "burns for 4 s"], "n": {"secs": [2.0, 4.0]}},
		{"id": "sever", "name": "Severance", "what": "Kill enough zombies with the two barrels and you reload at once", "lv": ["2 zombies", "1 zombie"], "n": {"kills": [2, 1]}},
		{"id": "golden", "name": "Golden Handshake", "what": "Four barrels instead of two: hold the trigger and they all go off together", "lv": ["4 shots a reload"], "n": {"mag": [4]}}],
	"rifle": [
		{"id": "desk", "name": "Desk Launcher", "what": "Every fifth burst launches a grenade", "lv": ["80 damage, 1.8 m", "120 damage, 2.2 m"], "n": {"dmg": [80.0, 120.0], "r": [1.8, 2.2]}},
		{"id": "fill", "name": "Auto-Fill", "what": "The shots left over from a burst jump to the next zombie", "lv": ["within 4 m", "within 7 m, 25% more damage"], "n": {"r": [4.0, 7.0], "times": [1.0, 1.25]}},
		{"id": "marker", "name": "Highlighter", "what": "Whoever you hit takes more damage from the team and from traps. It does not add up", "lv": ["15% more for 3 s", "25% more for 4 s"], "n": {"more": [0.15, 0.25], "secs": [3.0, 4.0]}},
		{"id": "results", "name": "Quarterly Results", "what": "After four bursts in a row on target, you shoot without pauses and without using ammo", "lv": ["4 s"], "n": {"secs": [4.0]}}],
	"sniper": [
		{"id": "domino", "name": "Domino", "what": "The dead fall on whoever is behind them and floor them for 1.2 s", "lv": ["within 2 m", "within 3 m, and 60 damage"], "n": {"r": [2.0, 3.0], "dmg": [0.0, 60.0]}},
		{"id": "open", "name": "Open-Plan Shot", "what": "Shots go through obstacles", "lv": ["furniture", "furniture and inner walls"], "n": {"walls": [0, 1]}},
		{"id": "review", "name": "Performance Review", "what": "Stand still, and the next shot stuns everyone within 2.5 m of the target for 1.5 s", "lv": ["after 2 s", "after 1.2 s"], "n": {"still": [2.0, 1.2]}},
		{"id": "printer", "name": "Laser Printer", "what": "The shot stays on as a beam. One at a time", "lv": ["80 damage a second for 3 s"], "n": {"dps": [80.0], "secs": [3.0]}}],
	"tesla": [
		{"id": "cord", "name": "Extension Cord", "what": "Cabinets, servers and fridges you hit give a shock to whoever touches them, 20 damage every 0.8 s", "lv": ["4 s", "7 s"], "n": {"secs": [4.0, 7.0]}},
		{"id": "strip", "name": "Power Strip", "what": "The dead leave an electric ball, 15 damage every half second within 1.2 m. 3 at most", "lv": ["3 s", "5 s"], "n": {"secs": [3.0, 5.0]}},
		{"id": "carpet", "name": "Static Carpet", "what": "Every metre you run charges the next shot by 10%", "lv": ["up to +100%", "up to +200%"], "n": {"most": [1.0, 2.0]}},
		{"id": "blackout", "name": "Blackout", "what": "Every tenth shot strikes every zombie within 8 m, and the lights flicker", "lv": ["60 damage, stunned for 1 s"], "n": {"dmg": [60.0], "r": [8.0]}}],
	"lmg": [
		{"id": "mount", "name": "Desk Mount", "what": "Resting on low furniture it is far more precise and uses less ammo", "lv": ["half the ammo", "a third of the ammo"], "n": {"every": [2, 3]}},
		{"id": "heat", "name": "Overheat", "what": "After many shots in a row, bullets set fire for 3 s", "lv": ["after 50 shots", "after 30 shots"], "n": {"after": [50, 30]}},
		{"id": "riot", "name": "Riot Clipboard", "what": "While you shoot, a shield takes most of the damage coming from the front", "lv": ["60% less", "90% less, and it pushes back whoever bites"], "n": {"less": [0.6, 0.9], "kb": [0.0, 8.0]}},
		{"id": "overtime", "name": "Overtime Machine", "what": "At full speed it uses no ammo, as long as you kill a zombie every 2 s", "lv": ["10 s at most, then the spin starts over"], "n": {"secs": [10.0]}}],
	"flamer": [
		{"id": "mix", "name": "Toner Mix", "what": "Whoever burns sets fire to whoever they touch", "lv": ["passed on once", "passed on twice"], "n": {"hops": [1, 2]}},
		{"id": "spilled", "name": "Spilled Coffee", "what": "Burning puddles stay on the floor, 10 damage a second. 6 at most", "lv": ["3 s", "6 s"], "n": {"secs": [3.0, 6.0]}},
		{"id": "air", "name": "Compressed Air", "what": "Let go of the trigger after 2 s of fire, and a ball that pushes back leaves", "lv": ["60 damage, 2 m", "100 damage, 2.6 m"], "n": {"dmg": [60.0, 100.0], "r": [2.0, 2.6]}},
		{"id": "evergreen", "name": "Project Evergreen", "what": "Green flames of modified coffee: whoever burns to death gets up again and fights for you", "lv": ["5 s, 4 at a time"], "n": {"secs": [5.0], "most": [4]}}],
	"launcher": [
		{"id": "sticky", "name": "Sticky Notes", "what": "The grenade sticks to the zombie and explodes after a second", "lv": ["30% more damage", "60% more damage"], "n": {"times": [1.3, 1.6]}},
		{"id": "folders", "name": "Subfolders", "what": "Every grenade splits into four, 1.2 m each", "lv": ["30 damage each", "45 damage each"], "n": {"dmg": [30.0, 45.0]}},
		{"id": "office", "name": "Out of Office", "what": "A grenade that touches nobody stays on the floor as a mine. 3 at most", "lv": ["15 s", "until the end of the floor"], "n": {"secs": [15.0, 9999.0]}},
		{"id": "hands", "name": "All-Hands Meeting", "what": "The grenade sucks in everyone within 4 m, then explodes", "lv": ["25% more damage"], "n": {"times": [1.25], "r": [4.0]}}],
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
		w.me().say("Overtime: ten seconds, as per contract")


## Four bursts on target: no pauses for a while.
@rpc("authority", "call_local", "reliable")
func cl_surge(t: float) -> void:
	if w.me():
		w.me().surge = t
		w.me().say("Quarterly results: no pauses, no ammo used")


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


## Why this cannot be bought, "" if it can. what: a gadget id or "refill".
func why_not(q: int, what: String) -> String:
	if not w.players.has(q):
		return "Not on duty"
	var have: int = vouchers.get(q, 0)
	if what == "refill":
		return "" if have >= COST.refill else "No vouchers left"
	var all := of(w.players[q].main)
	var i := all.find_custom(func(g: Dictionary) -> bool: return g.id == what)
	if i < 0:
		return "Not for this weapon"
	if level(q, what) >= all[i].lv.size():
		return "Mounted" if i == 3 else "Already at level II"
	if i == 3 and range(3).any(func(k: int) -> bool: return level(q, all[k].id) == 0):
		return "Mount all three gadgets first"
	return "" if have >= price(q, what) else ("Needs 2 vouchers" if i == 3 else "No vouchers left")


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
			w.rpc("cl_say", q, "No room for the %s: it will be waiting for you upstairs" % Backpack.data(s).name)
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
			out.append(g.name + ("" if g.lv.size() == 1 else [" I", " II"][l - 1]))
	return ", ".join(out)
