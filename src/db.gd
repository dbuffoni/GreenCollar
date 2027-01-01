class_name DB
## Game data: adding content = adding lines here.

enum H { LOW, HIGH }

## Playable characters: id = file name in assets/characters, mod = small advantage (same keys as the cards). Listed by intern number.
const HEROES: Array[Dictionary] = [
	{"code": "P01", "id": "marine", "name": "Intern 03", "desc": "Ex-special forces", "perk": "Reload 10% faster", "mod": {"reload": 0.1},
		"bio": "Wanted a quiet job. The ad said 'conflict management'."},
	{"code": "P02", "id": "p02_curling", "name": "Intern 04", "desc": "Former curling champion", "perk": "Move furniture 20% faster", "mod": {"push": 0.2},
		"bio": "Can slide twenty kilos of granite wherever she wants. A desk is not very different."},
	{"code": "P04", "id": "p04_runner", "name": "Intern 05", "desc": "Ex-warehouse runner", "perk": "+6% speed", "mod": {"speed": 0.06},
		"bio": "Used to race the clock between the shelves. Here, at least, it's clear what to run from."},
	{"code": "P03", "id": "p03_recovery", "name": "Intern 06", "desc": "Ex-convict, second-chance programme", "perk": "+15 maximum health", "mod": {"hp": 15.0},
		"bio": "The only one who read the whole contract, and the only one who thought it already sounded like a sentence."},
]

## size: cells of 0.5 m (width, depth). push: seconds to move it by one cell. tall: height in metres.
## light: gets trampled, does not block. mat: material of splinters and wreckage. Grip: d distance of the body from the furniture's face,
## hand height of the hands, w half the distance between the hands, anim family of push_/pull_ animations.
const FURN := {
	"desk": {"size": Vector2i(3, 2), "h": H.LOW, "tall": 0.75, "push": 0.22, "hp": 420, "topple": false, "mat": "wood", "d": 0.42, "hand": 0.74, "w": 0.30, "anim": "desk"},
	"chair": {"light": true, "size": Vector2i(1, 1), "h": H.LOW, "tall": 0.45, "push": 0.15, "hp": 45, "topple": false, "mat": "plastic", "d": 0.42, "hand": 0.98, "w": 0.17, "anim": "chair"},
	"cabinet": {"size": Vector2i(2, 1), "h": H.HIGH, "tall": 1.8, "push": 0.26, "hp": 620, "topple": true, "mat": "metal", "d": 0.40, "hand": 1.22, "w": 0.24, "anim": "cabinet"},
	"bookshelf": {"size": Vector2i(3, 1), "h": H.HIGH, "tall": 1.9, "push": 0.30, "hp": 520, "topple": true, "mat": "wood", "d": 0.40, "hand": 1.42, "w": 0.34, "anim": "bookshelf"},
	"copier": {"size": Vector2i(2, 2), "h": H.HIGH, "tall": 1.1, "push": 0.32, "hp": 760, "topple": false, "mat": "plastic", "d": 0.42, "hand": 1.02, "w": 0.24, "anim": "copier",
		"boom": {"fuse": 230.0, "r": 2.5, "dmg": 150.0, "hurt": 22.0, "size": 1.0}},
	"sofa": {"size": Vector2i(4, 2), "h": H.LOW, "tall": 0.5, "push": 0.30, "hp": 560, "topple": false, "mat": "cloth", "d": 0.46, "hand": 0.62, "w": 0.34, "anim": "sofa"},
	"plant": {"light": true, "size": Vector2i(1, 1), "h": H.LOW, "tall": 0.4, "push": 0.14, "hp": 30, "topple": false, "mat": "clay", "d": 0.42, "hand": 0.44, "w": 0.15, "anim": "plant"},
	"partition": {"size": Vector2i(3, 1), "h": H.HIGH, "tall": 1.5, "push": 0.18, "hp": 240, "topple": false, "mat": "cloth", "d": 0.36, "hand": 1.12, "w": 0.36, "anim": "partition"},
	"rack": {"size": Vector2i(2, 2), "h": H.HIGH, "tall": 1.9, "push": 0.34, "hp": 900, "topple": true, "mat": "metal", "d": 0.40, "hand": 1.30, "w": 0.30, "anim": "cabinet",
		"boom": {"fuse": 520.0, "r": 3.9, "dmg": 280.0, "hurt": 36.0, "size": 1.7}},
	"canister": {"light": true, "size": Vector2i(1, 1), "h": H.LOW, "tall": 0.4, "push": 0.15, "hp": 60, "topple": false, "mat": "metal", "d": 0.42, "hand": 0.62, "w": 0.13, "anim": "plant",
		"boom": {"fuse": 0.0, "r": 1.9, "dmg": 140.0, "hurt": 12.0, "size": 0.7}},
	"counter": {"size": Vector2i(4, 1), "h": H.LOW, "tall": 0.9, "push": 0.28, "hp": 640, "topple": false, "mat": "wood", "d": 0.42, "hand": 0.86, "w": 0.32, "anim": "desk"},
	"fridge": {"size": Vector2i(2, 2), "h": H.HIGH, "tall": 1.88, "push": 0.31, "hp": 820, "topple": true, "mat": "metal", "d": 0.40, "hand": 1.30, "w": 0.30, "anim": "bookshelf"},
	"table": {"size": Vector2i(5, 2), "h": H.LOW, "tall": 0.75, "push": 0.32, "hp": 600, "topple": false, "mat": "wood", "d": 0.42, "hand": 0.74, "w": 0.36, "anim": "desk"},
}
## boom: explodes under player fire. fuse: damage it can take (0 = one hit is enough), r radius, dmg to zombies, hurt to players.
## Extinguishers (canister) close together go off together: each extra one adds radius and damage.
const PILE := {"near": 1.15, "r": 0.5, "dmg": 55.0, "hurt": 4.0, "size": 0.22, "max": 7}
const FUSE_TIME := 0.7       # seconds of sparks before copiers and servers blow up
const BREAK_DMG := 0.75      # how much of a zombie's damage lands on the furniture blocking its way
const DOOR_TIME := 3.0       # seconds of assault before the doors give way: DOOR_TIME + i * DOOR_STEP
const DOOR_STEP := 7.0
const GLASS_TIME := 75.0      # seconds a single zombie takes to knock the glass out of a door, a third of it with three or more: for show only
const DOOR_HELD := 0.28      # a door propped by furniture gives way at this speed
const TOPPLED_LEN := 4      # cells taken by tall furniture once it is on the ground

## The first is always there: infinite reserve (-1). rank: main weapon, chosen before the run and unlocked by the career (Arsenal); box: rounds in a box from the ammunition cabinet.
## melee: temporary weapon found in the rooms, it breaks after mag uses. reserve does not include the magazine. walk: speed while shooting.
## lvl: from floor. mode: absent = bullet; cone = jet; melee = arc in front; blast = explosion; chain = chain lightning.
## Rhythm: burst + gap = a volley of n shots gap apart, then a pause of rate; spin = how many times slower it starts, before spinning up.
## homer: every n consecutive hits one counts double and sends everyone flying. burn / slow / stun: seconds of effect. Melee and extinguisher do not reload: the number is how long they last.
const WEAPONS: Array[Dictionary] = [
	{"id": "revolver", "name": "Revolver", "dmg": 52.0, "rate": 0.44, "auto": false, "mag": 6, "reload": 1.6, "reserve": -1,
		"pellets": 1, "spread": 1.0, "range": 16.0, "pierce": 0, "kb": 3.2, "muzzle": 0.28, "lvl": 1},
	{"id": "pistol", "name": "Pistol", "dmg": 23.0, "rate": 0.13, "auto": false, "mag": 17, "reload": 1.0, "reserve": 221,
		"pellets": 1, "spread": 1.6, "range": 16.0, "pierce": 0, "kb": 0.9, "muzzle": 0.2, "lvl": 1, "box": 50, "rank": 0,
		"note": "Precise and fast. Never the wrong choice"},
	{"id": "shotgun", "name": "Pump Shotgun", "dmg": 18.0, "rate": 0.9, "auto": false, "mag": 6, "reload": 2.2, "reserve": 30,
		"pellets": 9, "spread": 11.0, "range": 8.0, "pierce": 1, "kb": 4.0, "muzzle": 0.75, "lvl": 1, "box": 8, "rank": 0,
		"note": "Keeps the crowd away"},
	{"id": "rifle", "name": "Assault Rifle", "dmg": 35.0, "rate": 0.36, "auto": true, "mag": 30, "reload": 2.2, "reserve": 120,
		"pellets": 1, "spread": 1.6, "range": 18.0, "pierce": 2, "kb": 0.8, "muzzle": 0.68, "lvl": 2, "burst": 3, "gap": 0.065, "box": 35, "rank": 2,
		"note": "Bursts of three, and a small reserve"},
	{"id": "smg", "name": "Submachine Gun", "dmg": 10.0, "rate": 0.05, "auto": true, "mag": 45, "reload": 1.4, "reserve": 495,
		"pellets": 1, "spread": 6.5, "range": 11.0, "pierce": 0, "kb": 0.35, "muzzle": 0.32, "lvl": 1, "box": 120, "rank": 0,
		"note": "Many light rounds, best at short range"},
	{"id": "dbarrel", "name": "Double-Barrel Shotgun", "dmg": 17.0, "rate": 0.12, "auto": false, "mag": 2, "reload": 1.6, "reserve": 34,
		"pellets": 12, "spread": 16.0, "range": 6.0, "pierce": 2, "kb": 6.5, "muzzle": 0.56, "lvl": 1, "box": 8, "rank": 2,
		"note": "Two shots, close up only, where pellets find colleagues too"},
	{"id": "sniper", "name": "Sniper Rifle", "dmg": 280.0, "rate": 1.3, "auto": false, "mag": 5, "reload": 3.0, "reserve": 15,
		"pellets": 1, "spread": 0.2, "range": 30.0, "pierce": 8, "kb": 6.0, "muzzle": 0.86, "lvl": 2, "box": 4, "rank": 3,
		"note": "Goes through the whole line, colleagues included. Slow reload"},
	{"id": "lmg", "name": "Machine Gun", "dmg": 23.0, "rate": 0.075, "auto": true, "mag": 100, "reload": 5.0, "reserve": 200,
		"pellets": 1, "spread": 4.5, "range": 18.0, "pierce": 1, "kb": 1.8, "muzzle": 0.7, "lvl": 3, "spin": 2.8, "box": 55, "rank": 4, "walk": 0.7,
		"note": "Slow start, five seconds to reload, and you walk 30% slower while shooting"},
	{"id": "crossbow", "name": "Crossbow", "dmg": 175.0, "rate": 0.9, "auto": false, "mag": 1, "reload": 1.1, "reserve": 20,
		"pellets": 1, "spread": 0.4, "range": 20.0, "pierce": 8, "kb": 2.0, "muzzle": 0.48, "lvl": 1, "box": 5, "rank": 1,
		"note": "One bolt at a time: miss, and you are exposed"},
	{"id": "nailgun", "name": "Nail Gun", "dmg": 17.0, "rate": 0.105, "auto": true, "mag": 40, "reload": 1.8, "reserve": 240,
		"pellets": 1, "spread": 3.0, "range": 10.0, "pierce": 0, "kb": 0.2, "muzzle": 0.18, "lvl": 1, "slow": 1.6, "box": 60, "rank": 1,
		"note": "Short range, and a slightly slower reload"},
	{"id": "flamer", "name": "Flamethrower", "dmg": 4.0, "rate": 0.06, "auto": true, "mag": 120, "reload": 3.4, "reserve": 240,
		"pellets": 1, "spread": 1.0, "range": 4.8, "pierce": 0, "kb": 0.0, "muzzle": 0.52, "lvl": 3, "mode": "cone", "arc": 15.0, "burn": 3.5, "box": 75, "rank": 5,
		"note": "You have to get close, and fire burns the team too"},
	{"id": "launcher", "name": "Grenade Launcher", "dmg": 150.0, "rate": 0.8, "auto": false, "mag": 6, "reload": 4.0, "reserve": 12,
		"pellets": 1, "spread": 0.8, "range": 14.0, "pierce": 0, "kb": 8.0, "muzzle": 0.47, "lvl": 4, "mode": "blast", "radius": 2.6, "box": 4, "rank": 6,
		"note": "Eighteen grenades in all, and the blast hurts you too"},
	{"id": "tesla", "name": "Shock Gun", "dmg": 37.0, "rate": 0.45, "auto": false, "mag": 12, "reload": 2.6, "reserve": 36,
		"pellets": 1, "spread": 1.0, "range": 9.0, "pierce": 0, "kb": 0.0, "muzzle": 0.46, "lvl": 3, "mode": "chain", "jumps": 6, "as": 6, "stun": 0.7, "box": 12, "rank": 3,
		"note": "Discharges hurt whoever stands in between. Few shots"},
	{"id": "extinguisher", "name": "Fire Extinguisher", "dmg": 2.0, "rate": 0.07, "auto": true, "mag": 160, "reload": 1.0, "reserve": 0,
		"pellets": 1, "spread": 1.0, "range": 4.5, "pierce": 0, "kb": 1.6, "muzzle": 0.3, "lvl": 2, "mode": "cone", "arc": 20.0, "slow": 2.5, "melee": true},
	{"id": "bat", "name": "Spiked Bat", "dmg": 150.0, "rate": 0.42, "auto": false, "mag": 20, "reload": 0.5, "reserve": 0,
		"pellets": 1, "spread": 1.0, "range": 2.15, "pierce": 0, "kb": 11.0, "muzzle": 0.4, "lvl": 1, "mode": "melee", "arc": 85.0, "stun": 0.9, "homer": 3, "melee": true},
	{"id": "axe", "name": "Fire Axe", "dmg": 260.0, "rate": 0.8, "auto": false, "mag": 15, "reload": 0.5, "reserve": 0,
		"pellets": 1, "spread": 1.0, "range": 1.95, "pierce": 0, "kb": 4.0, "muzzle": 0.4, "lvl": 1, "mode": "melee", "arc": 50.0, "melee": true},
]

## Thrown from the backpack (Bombs). zone: the patch left where it lands (Zones); wait: seconds of ringing; pull: how far it is heard.
const BOMBS: Array[Dictionary] = [
	{"id": "phone", "name": "Ringing Phone", "lvl": 1, "radius": 3.0, "dmg": 160.0, "wait": 5.0, "pull": 6.0, "tip": "rings, draws them in, then explodes"},
	{"id": "coffee", "name": "Coffee Pot", "lvl": 1, "radius": 1.5, "zone": "coffee", "tip": "a boiling puddle"},
	{"id": "soda", "name": "Shaken Soda", "lvl": 2, "radius": 3.0, "dmg": 20.0, "zone": "soda", "tip": "pushes everyone away, and the wet floor conducts electricity"},
	{"id": "toner", "name": "Toner Bomb", "lvl": 3, "radius": 2.0, "zone": "toner", "tip": "a cloud that slows them down, and burns"},
]

## Carried in the backpack and used on oneself or on a colleague (Medic). Never part of the ordinary supplies: every floor has its own, one for each player.
const MEDS: Array[Dictionary] = [
	{"id": "firstaid", "name": "First Aid Kit", "tip": "hold to choose who, release to treat"},
]

## start: how many at the start of a game. charges: how many times it triggers (0 = always). kind decides the behaviour in world.gd.
const TRAPS: Array[Dictionary] = [
	{"id": "electric", "kind": "area", "as": 6, "name": "Electric Floor", "size": Vector2i(2, 2), "start": 0, "charges": 14, "period": 0.9, "dmg": 24.0, "stun": 0.8, "lvl": 1},
	{"id": "mine", "kind": "mine", "name": "Stapler Mine", "size": Vector2i(1, 1), "start": 1, "charges": 1, "radius": 2.4, "dmg": 150.0, "kb": 7.0, "lvl": 1},
	{"id": "water", "kind": "area", "name": "Water Puddle", "size": Vector2i(3, 3), "start": 0, "charges": 0, "period": 0.3, "dmg": 0.0, "slow": 0.6, "lvl": 1},
	{"id": "oil", "kind": "area", "as": 7, "name": "Printer Oil", "size": Vector2i(3, 3), "start": 0, "charges": 22, "period": 0.8, "dmg": 2.0, "stun": 0.9, "lvl": 1},
	{"id": "tacks", "kind": "area", "name": "Drawing Pins", "size": Vector2i(2, 2), "start": 0, "charges": 45, "period": 0.45, "dmg": 9.0, "slow": 0.9, "lvl": 1},
	{"id": "tripwire", "kind": "area", "as": 7, "name": "Tripwire", "size": Vector2i(3, 1), "start": 0, "charges": 8, "period": 1.2, "dmg": 12.0, "stun": 2.0, "lvl": 1},
	{"id": "copybomb", "kind": "mine", "name": "Exploding Copier", "size": Vector2i(2, 2), "start": 0, "charges": 1, "radius": 3.6, "dmg": 260.0, "kb": 10.0, "reach": 0.5, "lvl": 3},
	{"id": "vending", "kind": "fall", "name": "Teetering Vending Machine", "size": Vector2i(2, 2), "start": 0, "charges": 1, "dmg": 320.0, "stun": 1.5, "lvl": 2},
	{"id": "fan", "kind": "area", "name": "Bladed Fan", "size": Vector2i(2, 2), "start": 0, "charges": 45, "period": 0.3, "dmg": 16.0, "kb": 5.0, "reach": 0.25, "lvl": 2},
	{"id": "sentry", "kind": "sentry", "name": "Sentry Turret", "size": Vector2i(2, 2), "start": 0, "charges": 1, "time": 40.0, "dmg": 16.0, "lvl": 3},
	{"id": "decoy", "kind": "decoy", "name": "Noise Decoy", "size": Vector2i(1, 1), "start": 0, "charges": 0, "hp": 140.0, "lvl": 2, "dmg": 0.0},
	{"id": "laser", "kind": "laser", "name": "Laser", "size": Vector2i(1, 1), "start": 0, "charges": 60, "period": 0.35, "dmg": 18.0, "lvl": 3},
]


static func weapon(id: String) -> int:
	return WEAPONS.find_custom(func(d: Dictionary) -> bool: return d.id == id)


## Something useful to find on this floor: [kind, type].
static func secondary(rng: RandomNumberGenerator, level: int) -> Array:
	if rng.randf() < MELEE_SHARE:
		return ["weapon", random_of(WEAPONS, rng, level, "melee")]
	if rng.randf() < 0.5:
		return ["bomb", random_of(BOMBS, rng, level)]
	return ["trap", random_of(TRAPS, rng, level)]


## Draws an entry suited to the floor; key: only the ones that have it.
static func random_of(list: Array[Dictionary], rng: RandomNumberGenerator, level: int, key := "id") -> int:
	var pool: Array[int] = []
	for i in list.size():
		if level >= list[i].lvl and list[i].has(key):
			pool.append(i)
	return pool[rng.randi_range(0, pool.size() - 1)]


const DROP_CHANCE := 0.04   # chance of a zombie looking for something in its pockets: half the time it is a secondary item, otherwise nothing
const MELEE_SHARE := 0.10   # of the secondary items

## w: spawn weight; lvl: debut floor, one new type per floor (Shift.roster decides who is really in tonight); ramp: extra weight per minute of siege. brk: damage to furniture. kb: how far it is pushed back.
## kick: what a boot does (Kick): small = sent back two metres, medium = staggers, heavy = does not notice.
## body: model in assets/characters/staff. act: [length, wait between two actions, moment the action takes effect] (see Horde._special).
const ZOMBIES: Array[Dictionary] = [
	{"id": "clerk", "kick": "small", "body": "z07_clerk", "name": "Clerk", "line": "Works just like before. Nobody has noticed the difference.", "tip": "", "hp": 70.0, "speed": 1.25, "dmg": 9.0, "clip": "walk", "clip_speed": 0.75, "scale": 1.0, "w": 10.0, "lvl": 1, "ramp": 0.0},
	{"id": "junior", "kick": "small", "body": "z04_junior", "name": "Junior Developer", "line": "Running to a meeting from three weeks ago.", "tip": "Jumps over desks and low barricades", "act": [0.95, 2.0, 1.0],
		"hp": 45.0, "speed": 3.5, "dmg": 7.0, "clip": "sprint", "clip_speed": 5.0, "scale": 1.0, "w": 0.9, "lvl": 1, "ramp": 2.0},
	{"id": "crawler", "kick": "medium", "body": "", "name": "Crawler", "line": "", "tip": "", "hp": 40.0, "speed": 0.9, "dmg": 8.0, "clip": "walk", "clip_speed": 0.6, "scale": 0.97, "w": 1.0, "lvl": 2, "ramp": 0.0},
	{"id": "janitor", "kick": "heavy", "body": "z08_janitor", "name": "Janitor", "line": "They denied him a trolley for the furniture. Now he throws it.", "tip": "Lifts furniture and throws it at you", "act": [2.4, 8.0, 0.62],
		"hp": 420.0, "speed": 1.0, "dmg": 22.0, "clip": "walk", "clip_speed": 0.9, "scale": 1.16, "w": 0.35, "lvl": 3, "ramp": 0.35, "brk": 4.0, "kb": 0.25},
	{"id": "manager", "kick": "medium", "body": "z03_manager", "name": "Manager", "line": "Swallowed criticism for years. Now it's all coming out.", "tip": "Vomits acid and explodes: keep your distance", "act": [2.0, 7.0, 0.5],
		"hp": 110.0, "speed": 1.0, "dmg": 8.0, "clip": "walk", "clip_speed": 0.75, "scale": 1.06, "w": 0.7, "lvl": 5, "ramp": 0.4, "boom": 2.3},
	{"id": "director", "kick": "medium", "body": "z02_director", "name": "Director", "line": "Motivates her team by screaming.", "tip": "Calls and enrages everyone nearby", "act": [1.9, 8.0, 0.4],
		"hp": 70.0, "speed": 1.4, "dmg": 6.0, "clip": "walk", "clip_speed": 0.75, "scale": 1.0, "w": 0.4, "lvl": 8, "ramp": 0.2},
	{"id": "ceo", "kick": "heavy", "body": "z01_ceo", "name": "CEO", "line": "Fires people.", "tip": "Whoever is fired has the whole horde after them", "act": [2.0, 9.0, 0.4],
		"hp": 2600.0, "speed": 1.7, "dmg": 34.0, "clip": "walk", "clip_speed": 1.1, "scale": 1.42, "w": 0.0, "lvl": 99, "ramp": 0.0, "brk": 8.0, "kb": 0.05},
	{"id": "guard", "kick": "medium", "body": "z10_guard", "name": "Security Guard", "line": "Was supposed to stop strangers. No longer recognises anyone.", "tip": "Shoots at random, other zombies included", "act": [2.1, 3.0, 0.3],
		"hp": 85.0, "speed": 1.1, "dmg": 9.0, "clip": "walk", "clip_speed": 0.9, "scale": 1.0, "w": 0.7, "lvl": 4, "ramp": 0.15},
	{"id": "developer", "kick": "medium", "body": "z05_developer", "name": "Developer", "line": "To her, your traps are bugs to fix.", "tip": "Disarms traps: stop her first", "act": [2.8, 1.0, 1.0],
		"hp": 90.0, "speed": 1.5, "dmg": 7.0, "clip": "walk", "clip_speed": 0.9, "scale": 1.0, "w": 0.5, "lvl": 7, "ramp": 0.15},
	{"id": "accountant", "kick": "medium", "body": "z06_accountant", "name": "Accountant", "line": "Won't let anyone go until the numbers add up.", "tip": "Grabs you: shoot her to break free", "act": [0.8, 6.0, 0.6],
		"hp": 120.0, "speed": 1.35, "dmg": 9.0, "clip": "walk", "clip_speed": 0.75, "scale": 1.0, "w": 0.5, "lvl": 6, "ramp": 0.2, "kb": 0.7},
	{"id": "cleaner", "kick": "medium", "body": "z09_cleaner", "name": "Cleaner", "line": "Mops a floor that never gets clean.", "tip": "Wets the floor: it is slippery, and it conducts electricity", "act": [1.6, 9.0, 0.5],
		"hp": 105.0, "speed": 1.1, "dmg": 9.0, "clip": "walk", "clip_speed": 0.75, "scale": 1.0, "w": 0.5, "lvl": 2, "ramp": 0.1},
]
const BOSS := 6
const HOLD := {"secs": 4.0, "dps": 8.0, "grip": 55.0}      # the Accountant's grip: length, damage per second, damage that breaks it
const GUARD_AMMO := 8
const BOSS_EVERY := 5
const LAST_FLOOR := 10      # the roof

## Room themes: floor colour, light, furniture [type, count]. "desks" = desk islands.
## low, high: colours of the wall under and over the rail; finish: see wall.gdshader; cover: see floor.gdshader
const THEMES: Array[Dictionary] = [
	{"name": "Open-Plan Office", "low": Color(0.045, 0.075, 0.115), "high": Color(0.185, 0.185, 0.17), "finish": 0, "cover": 0, "floor": Color(0.10, 0.115, 0.14), "light": Color(1.0, 0.86, 0.66), "desks": true, "items": [["cabinet", 2], ["copier", 1], ["plant", 1]]},
	{"name": "Archive", "low": Color(0.06, 0.075, 0.045), "high": Color(0.18, 0.155, 0.105), "finish": 0, "cover": 2, "floor": Color(0.115, 0.10, 0.085), "light": Color(0.95, 0.8, 0.5), "desks": false, "items": [["cabinet", 5], ["bookshelf", 4], ["desk", 1], ["chair", 1]]},
	{"name": "Break Room", "low": Color(0.15, 0.062, 0.036), "high": Color(0.225, 0.17, 0.105), "finish": 0, "cover": 2, "rug": Color(0.035, 0.075, 0.105), "floor": Color(0.13, 0.09, 0.08), "light": Color(1.0, 0.72, 0.45), "desks": false, "items": [["sofa", 3], ["plant", 4], ["bookshelf", 1], ["desk", 1], ["chair", 3]]},
	{"name": "Copy Room", "low": Color(0.035, 0.092, 0.088), "high": Color(0.155, 0.185, 0.175), "finish": 0, "cover": 0, "floor": Color(0.085, 0.12, 0.115), "light": Color(0.75, 0.95, 1.0), "desks": false, "items": [["copier", 4], ["cabinet", 2], ["desk", 2], ["partition", 2]]},
	{"name": "Executive Office", "low": Color(0.115, 0.047, 0.02), "high": Color(0.06, 0.085, 0.066), "finish": 1, "cover": 1, "rug": Color(0.13, 0.022, 0.026), "floor": Color(0.12, 0.075, 0.07), "light": Color(1.0, 0.8, 0.55), "desks": false, "items": [["desk", 2], ["chair", 3], ["sofa", 1], ["bookshelf", 3], ["plant", 2]]},
	{"name": "Server Room", "low": Color(0.07, 0.08, 0.096), "high": Color(0.07, 0.08, 0.096), "finish": 3, "cover": 3, "floor": Color(0.07, 0.085, 0.10), "light": Color(0.55, 0.8, 1.0), "desks": false, "items": [["rack", 6], ["desk", 1], ["chair", 1]]},
	{"name": "Canteen", "low": Color(0.27, 0.28, 0.25), "high": Color(0.125, 0.18, 0.15), "finish": 2, "cover": 2, "floor": Color(0.13, 0.13, 0.12), "light": Color(1.0, 0.95, 0.8), "desks": false, "items": [["fridge", 1], ["counter", 2], ["desk", 2], ["chair", 4]]},
	{"name": "Meeting Room", "low": Color(0.052, 0.056, 0.095), "high": Color(0.19, 0.178, 0.165), "finish": 0, "cover": 0, "floor": Color(0.085, 0.09, 0.12), "light": Color(1.0, 0.9, 0.75), "desks": false, "items": [["table", 1], ["chair", 5], ["cabinet", 2], ["plant", 2], ["partition", 1]]},
]


## Index of a character from its id or code; the first one if there is none.
static func hero_of(who: String) -> int:
	return maxi(0, HEROES.find_custom(func(h: Dictionary) -> bool: return who.to_lower() in [h.id, h.code.to_lower()]))
