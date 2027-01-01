class_name Shift
## Tonight's shift: the floor's memo (something unexpected), the optional objective and the kill streak.
## Memo and objective depend only on seed and floor: every computer works them out by itself.
const MEMOS: Array[Dictionary] = [
	{"id": ""},
	{"id": "blackout", "lvl": 2},
	{"id": "rush", "lvl": 2, "speed": 1.3, "hp": 0.65},
	{"id": "wet", "lvl": 2},
	{"id": "stock", "lvl": 2, "spawn": 1.3},
	{"id": "gas", "lvl": 3},
	{"id": "promo", "lvl": 3},
]
## Worth Balance.GOAL_BONUS more points. door: do not raise the 9 seconds, a propped first door lasts just under 11.
const GOALS: Array[Dictionary] = [
	{"id": "combo", "n": 30},
	{"id": "trap", "n": 12},
	{"id": "crush", "n": 5},
	{"id": "door", "n": 9},
	{"id": "safe", "n": 1},
]
## Kills of a streak that reward everyone: health, adrenaline, supplies, shockwave.
const STREAK: Array[int] = [10, 25, 50, 90]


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
	return L10n.text("goal.%s" % g.id, {"n": g.n})


## Seconds allowed until the next kill: the longer the streak, the faster you have to be.
static func window(n: int) -> float:
	return maxf(0.9, 2.8 - n * 0.035)
