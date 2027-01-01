class_name Perks
## Reward cards: field promotions sent by the parent company. cat: index in CATS. rar: 0 common, 1 rare, 2 epic.
## mod: adds up copy by copy, together with character and benefits (Player.stat). active: used with Space, one at a time.
const CATS: Array[Dictionary] = [
	{"color": Color("f0897a")},
	{"color": Color("e7be63")},
	{"color": Color("76dea4")},
	{"color": Color("89bcd7")},
]
const LIST: Array[Dictionary] = [
	{"id": "dmg", "cat": 0, "rar": 0, "mod": {"dmg": 0.15}},
	{"id": "mag", "cat": 0, "rar": 0, "mod": {"mag": 0.3}},
	{"id": "intern", "cat": 0, "rar": 0, "mod": {"intern": 0.3}},
	{"id": "crit", "cat": 0, "rar": 1, "mod": {"crit": 0.2}},
	{"id": "pierce", "cat": 0, "rar": 1, "mod": {"pierce": 1.0}},
	{"id": "turret", "cat": 0, "rar": 2, "active": true, "cd": 25.0},
	{"id": "push", "cat": 1, "rar": 0, "mod": {"push": 0.3}},
	{"id": "tough", "cat": 1, "rar": 0, "mod": {"tough": 0.12}},
	{"id": "kb", "cat": 1, "rar": 0, "mod": {"kb": 0.4}},
	{"id": "trap", "cat": 1, "rar": 1, "mod": {"trap": 0.6}},
	{"id": "crush", "cat": 1, "rar": 1, "mod": {"crush": 2.0}},
	{"id": "wall", "cat": 1, "rar": 2, "active": true, "cd": 10.0},
	{"id": "hp", "cat": 2, "rar": 0, "mod": {"hp": 25.0}},
	{"id": "speed", "cat": 2, "rar": 0, "mod": {"speed": 0.08}},
	{"id": "dash", "cat": 2, "rar": 0, "active": true, "cd": 3.0},
	{"id": "leech", "cat": 2, "rar": 1, "mod": {"leech": 9.0}},
	{"id": "thorns", "cat": 2, "rar": 1, "mod": {"thorns": 50.0}},
	{"id": "heal", "cat": 2, "rar": 2, "active": true, "cd": 25.0},
	{"id": "rate", "cat": 3, "rar": 0, "mod": {"rate": 0.12}},
	{"id": "reload", "cat": 3, "rar": 0, "mod": {"reload": 0.25}},
	{"id": "combo", "cat": 3, "rar": 0, "mod": {"combo": 0.4}},
	{"id": "rage", "cat": 3, "rar": 1, "mod": {"rage": 0.5}},
	{"id": "shock", "cat": 3, "rar": 1, "active": true, "cd": 14.0},
	{"id": "adren", "cat": 3, "rar": 2, "active": true, "cd": 22.0},
]
const COPIES := [4, 2, 1]
const OFFER := 3


const NONE: Array[int] = []


static func index(id: String) -> int:
	return LIST.find_custom(func(d: Dictionary) -> bool: return d.id == id)


static func is_active(card: int) -> bool:
	return card >= 0 and LIST[card].get("active", false)


## A full deck, one entry for each copy.
static func deck() -> Array[int]:
	var out: Array[int] = []
	for i in LIST.size():
		for k in COPIES[LIST[i].rar]:
			out.append(i)
	return out


## Three different cards at random among all the copies left. The active card in hand is never drawn.
static func draw(rng: RandomNumberGenerator, cards: Array[int], active: int) -> Array[int]:
	var out: Array[int] = []
	while out.size() < OFFER:
		var pool := cards.filter(func(c: int) -> bool: return c != active and not out.has(c))
		if pool.is_empty():
			break
		out.append(pool[rng.randi_range(0, pool.size() - 1)])
	return out


## What a client may see of an offer: the first "up" cards, and only the category (-1 - cat) of the others.
static func masked(cards: Array[int], up: int) -> Array[int]:
	var out: Array[int] = []
	for i in cards.size():
		out.append(cards[i] if i < up else -1 - int(LIST[cards[i]].cat))
	return out
