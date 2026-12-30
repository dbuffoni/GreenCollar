class_name Perks
## Reward cards: field promotions sent by the parent company. cat: index in CATS. rar: 0 common, 1 rare, 2 epic.
## mod: adds up copy by copy, together with character and benefits (Player.stat). active: used with Space, one at a time.
const CATS: Array[Dictionary] = [
	{"name": "Selection", "desc": "Hit harder", "color": Color(1.0, 0.45, 0.35)},
	{"name": "Training", "desc": "Furniture and traps", "color": Color(1.0, 0.75, 0.3)},
	{"name": "Welfare", "desc": "Endure and heal", "color": Color(0.45, 0.9, 0.55)},
	{"name": "Productivity", "desc": "Pace and risk", "color": Color(0.45, 0.75, 1.0)},
]
const LIST: Array[Dictionary] = [
	{"id": "dmg", "cat": 0, "name": "Keen Eye", "desc": "+15% damage", "rar": 0, "mod": {"dmg": 0.15},
		"note": "Spots an unsuitable candidate at once. Keep rejecting."},
	{"id": "mag", "cat": 0, "name": "Deep Pockets", "desc": "+30% magazine size", "rar": 0, "mod": {"mag": 0.3},
		"note": "We do not reimburse bags. Use your pockets."},
	{"id": "intern", "cat": 0, "name": "Intern's Revenge", "desc": "+30% revolver damage", "rar": 0, "mod": {"intern": 0.3},
		"note": "The starting equipment was temporary. We see you're managing."},
	{"id": "crit", "cat": 0, "name": "Office Shot", "desc": "20% critical chance, critical damage x2.5", "rar": 1, "mod": {"crit": 0.2},
		"note": "When you make a point, head office can hear it."},
	{"id": "pierce", "cat": 0, "name": "Tungsten Paperweight", "desc": "Shots pierce 1 more zombie", "rar": 1, "mod": {"pierce": 1.0},
		"note": "One measure, several employees reached."},
	{"id": "turret", "cat": 0, "name": "Armed Intern", "desc": "Automatic turret for 15 s. Cooldown 25 s", "rar": 2, "active": true, "cd": 25.0,
		"note": "We are assigning you a resource. It lasts fifteen seconds, as per contract."},
	{"id": "push", "cat": 1, "name": "Office Mover", "desc": "Move furniture 30% faster", "rar": 0, "mod": {"push": 0.3},
		"note": "Flexible workspaces are one of our values."},
	{"id": "tough", "cat": 1, "name": "Hardware Store", "desc": "Team furniture takes 12% less damage. Only the best player's bonus counts", "rar": 0, "mod": {"tough": 0.12},
		"note": "Furniture is expensive. Thank you for understanding."},
	{"id": "kb", "cat": 1, "name": "Motivational Push", "desc": "+40% knockback on zombies", "rar": 0, "mod": {"kb": 0.4},
		"note": "Colleagues leave your meetings visibly moved."},
	{"id": "trap", "cat": 1, "name": "Technical Manual", "desc": "Your traps deal +60% damage", "rar": 1, "mod": {"trap": 0.6},
		"note": "Finally, somebody read it."},
	{"id": "crush", "cat": 1, "name": "Role Reversal", "desc": "Furniture you topple deals x3 damage, x5 with two copies", "rar": 1, "mod": {"crush": 2.0},
		"note": "We value people who can turn a situation around. Or a filing cabinet."},
	{"id": "wall", "cat": 1, "name": "Instant Archive", "desc": "A filing cabinet appears in front of you. Cooldown 10 s", "rar": 2, "active": true, "cd": 10.0,
		"note": "Whenever a bureaucratic obstacle is needed, you are there."},
	{"id": "hp", "cat": 2, "name": "Health Insurance", "desc": "+25 maximum health, and heal 25 at once", "rar": 0, "mod": {"hp": 25.0},
		"note": "Covers everything except what is happening."},
	{"id": "speed", "cat": 2, "name": "Comfortable Shoes", "desc": "+8% speed", "rar": 0, "mod": {"speed": 0.08},
		"note": "The lift is reserved for executives."},
	{"id": "dash", "cat": 2, "name": "Cat Reflexes", "desc": "Quick dash. Cooldown 3 s", "rar": 0, "active": true, "cd": 3.0,
		"note": "Excellent response to deadlines. Even the ones with teeth."},
	{"id": "leech", "cat": 2, "name": "Coffee Break", "desc": "Heal 9 every 10 kills", "rar": 1, "mod": {"leech": 9.0},
		"note": "Ten cases closed, one break. Not one more."},
	{"id": "thorns", "cat": 2, "name": "Formal Complaint", "desc": "Anyone who hits you up close takes 50 damage and is pushed back", "rar": 1, "mod": {"thorns": 50.0},
		"note": "Whoever bites you will receive a reply within zero working days."},
	{"id": "heal", "cat": 2, "name": "Company First Aid Kit", "desc": "+60 health to you and everyone within 4 m. Cooldown 25 s", "rar": 2, "active": true, "cd": 25.0,
		"note": "Contains plasters and a branded pen. The pen must be returned."},
	{"id": "rate", "cat": 3, "name": "Itchy Finger", "desc": "+12% fire rate", "rar": 0, "mod": {"rate": 0.12},
		"note": "Replies before reading. That is the speed we are looking for."},
	{"id": "reload", "cat": 3, "name": "Touch Typing", "desc": "Reload 25% faster", "rar": 0, "mod": {"reload": 0.25},
		"note": "Sixty rounds a minute. We are talking about the keyboard."},
	{"id": "combo", "cat": 3, "name": "Multitasking", "desc": "0.4 s more to continue a kill streak. Only the best player's bonus counts", "rar": 0, "mod": {"combo": 0.4},
		"note": "So many open cases, and not one left alive."},
	{"id": "rage", "cat": 3, "name": "Unpaid Overtime", "desc": "+50% damage below 40 health", "rar": 1, "mod": {"rage": 0.5},
		"note": "We have noticed that you perform better under pressure."},
	{"id": "shock", "cat": 3, "name": "Urgent Meeting", "desc": "Shockwave within 3.4 m: 25 damage, pushes back and stuns. Cooldown 14 s", "rar": 1, "active": true, "cd": 14.0,
		"note": "You are hereby authorised to call meetings."},
	{"id": "adren", "cat": 3, "name": "Triple Espresso", "desc": "For 8 s, +25% speed and double fire rate. Cooldown 22 s", "rar": 2, "active": true, "cd": 22.0,
		"note": "It's regular coffee. We guarantee it."},
]
const RARITY: Array[Color] = [Color(0.75, 0.8, 0.85), Color(0.35, 0.7, 1.0), Color(1.0, 0.65, 0.2)]
const RARITY_NAME := ["Common", "Rare", "Epic"]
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
