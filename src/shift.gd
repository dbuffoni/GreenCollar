class_name Shift
## Tonight's shift: the floor's memo (something unexpected), the optional objective and the kill streak.
## Memo and objective depend only on seed and floor: every computer works them out by itself.
const MEMOS: Array[Dictionary] = [
	{"id": "", "name": "", "desc": "", "text": ""},
	{"id": "blackout", "name": "Energy Saving", "desc": "Lights off", "lvl": 2,
		"text": "From tonight the lights stay off. Anyone who no longer needs to see is asked to lead by example."},
	{"id": "rush", "name": "Short Friday", "desc": "Zombies are 30% faster but weaker", "lvl": 2, "speed": 1.3, "hp": 0.65,
		"text": "You may leave early today! Anyone who feels the urge is asked to have another coffee."},
	{"id": "wet", "name": "Freshly Mopped Floor", "desc": "Zombies keep slipping", "lvl": 2,
		"text": "Caution, slippery floor. Injuries after death are not covered."},
	{"id": "stock", "name": "Warehouse Clearance", "desc": "More bombs and traps lying around, but a denser horde", "lvl": 2, "spawn": 1.3,
		"text": "Everything must go. You too, if possible before midnight."},
	{"id": "gas", "name": "Spoiled Canteen", "desc": "One zombie in six explodes when it dies", "lvl": 3,
		"text": "The dish of the day has been withdrawn. Anyone who already ate it should stay away from colleagues."},
	{"id": "promo", "name": "Mass Promotions", "desc": "More giants, and each one drops something", "lvl": 3,
		"text": "Congratulations to all those promoted! New uniforms will come in larger sizes."},
]
## Worth Balance.GOAL_BONUS more points. door: do not raise the 9 seconds, a propped first door lasts just under 11.
const GOALS: Array[Dictionary] = [
	{"id": "combo", "desc": "Reach a streak of %d kills", "n": 30},
	{"id": "trap", "desc": "Kill %d zombies with traps", "n": 12},
	{"id": "crush", "desc": "Crush %d zombies by toppling furniture or vending machines", "n": 5},
	{"id": "door", "desc": "No door broken for the first %d seconds of the siege", "n": 9},
	{"id": "safe", "desc": "Nobody goes down until you leave", "n": 1},
]
## Streak rewards: [kills, title, what happens]
const STREAK := [[10, "Efficient!", "+10 health to everyone"], [25, "Synergy!", "Ability ready and 5 s of adrenaline"],
	[50, "Above and beyond!", "Supplies incoming, and the ammunition cabinet refills at once"], [90, "Employee of the month!", "Shockwave for the whole team"]]


static func memo(s: int, lvl: int) -> Dictionary:
	if lvl < 2 or lvl % DB.BOSS_EVERY == 0:            # the first floor teaches, the CEO's floors are enough by themselves
		return MEMOS[0]
	var pool := MEMOS.filter(func(m: Dictionary) -> bool: return lvl >= m.get("lvl", 99))
	return pool[absi(hash([s, lvl, "memo"])) % pool.size()]


## Who is on duty tonight: the clerks, always whoever debuts on this floor, and only some of the others already met.
## The higher the floor, the more they are: 1, 2, 2, 3, 3, 4, 4, 5, 5, 6. The crawler does not count: it is any colleague who cannot stand up.
static func roster(s: int, lvl: int) -> Array[int]:
	var out: Array[int] = [0]
	var old: Array[int] = []
	for i in range(1, DB.ZOMBIES.size()):
		var d: Dictionary = DB.ZOMBIES[i]
		if i == DB.BOSS or lvl < d.lvl:
			continue
		if d.lvl == lvl or d.id == "crawler" or d.id == "janitor" and memo(s, lvl).id == "promo":      # the memo promises giants
			out.append(i)
		else:
			old.append(i)
	old.sort_custom(func(a: int, b: int) -> bool: return hash([s, lvl, a]) < hash([s, lvl, b]))
	var n := 1 + lvl / 2 - out.filter(func(i: int) -> bool: return i != 0 and DB.ZOMBIES[i].id != "crawler").size()
	out.append_array(old.slice(0, maxi(0, n)))
	return out


static func goal(s: int, lvl: int) -> Dictionary:
	return GOALS[absi(hash([s, lvl, "goal"])) % GOALS.size()]


static func goal_text(g: Dictionary) -> String:
	return Fx.mild(g.desc % g.n if "%d" in g.desc else g.desc)


## Seconds allowed until the next kill: the longer the streak, the faster you have to be.
static func window(n: int) -> float:
	return maxf(0.9, 2.8 - n * 0.035)
