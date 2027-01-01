class_name Balance
## Every formula and every pacing number of a run, in one place: phases, horde, exit, points, career and benefits.
## Cards live in perks.gd, weapons, traps, furniture and zombies in db.gd.
## The numbers in HORDE can be tried without editing this file: `-- solo tune=base:7,alive:2.5` (see README).

# ---------- floor phases ----------
const BARRICADE := 45.0          # seconds before the siege; ends early if everyone is ready
const QUIET := 10.0              # nobody enters in the last seconds of a shift
## Phases of the siege, in order. exit: leaving is allowed. points: worth of a kill. up: reward cards shown face up.
const STAGES: Array[Dictionary] = [
	{"id": "shift", "name": "REGULAR SHIFT", "secs": 90.0, "exit": false, "points": 1.0, "up": 0},
	{"id": "exit1", "name": "FIRST EXIT", "secs": 20.0, "exit": true, "points": 1.0, "up": 0},
	{"id": "over1", "name": "TIER-ONE OVERTIME", "secs": 60.0, "exit": false, "points": 1.5, "up": 1},
	{"id": "exit2", "name": "SECOND EXIT", "secs": 20.0, "exit": true, "points": 1.5, "up": 1},
	{"id": "over2", "name": "TIER-TWO OVERTIME", "secs": 45.0, "exit": false, "points": 2.0, "up": 2},
	{"id": "open", "name": "OPEN EXIT", "secs": INF, "exit": true, "points": 3.0, "up": 2},
]
const LEAVE_SECS := 3.0          # how long the whole team must stand in the square
const SQUARE := Vector2(1.7, 1.7)      # the lit square in front of the exit: width, depth in metres
const PICK_SECS := 30.0          # in a team, a card is drawn at random for whoever has not chosen by then; alone there is no limit

const ENDING_SECS := 12.0        # how long the final screen stays before a new run

# ---------- furniture ----------
const HAUL := 1.2                # how much faster furniture moves than the times in DB.FURN
const HAUL_MORE := 0.8           # speed left for every further piece shoved along

# ---------- kick, first aid, ammunition ----------
## reach: to the edge of the target. arc: degrees on each side. hit: when the boot lands. busy: until the foot is back down. far, secs: how far a small one goes, and how fast.
const KICK := {"reach": 1.2, "arc": 30.0, "cool": 1.0, "hit": 0.15, "busy": 0.55, "far": 2.0, "secs": 0.30, "stagger": 0.25, "walk": 0.35}
## hp: health given back. walk: pace while treating oneself; whoever treats a colleague stands still.
const AID := {"hp": 30.0, "secs": 2.5, "reach": 1.5, "arc": 35.0, "walk": 0.5}
const REFILL: Array[float] = [40.0, 25.0, 18.0, 15.0]      # seconds the ammunition cabinet needs for the next box, with one to four players at the start of the floor

# ---------- horde ----------
## A gentle first floor, and 19 arrivals at the start of floor 10. Bots alone clear floor 1 about one time in three; people should do better.
## Arrivals every 10 s = (base + per_floor * floor + s * per_sec) * team;  alive together = min(alive * arrivals, MAX_ALIVE).
const HORDE := {"base": 5.0, "per_floor": 1.4, "per_sec": 1.0 / 15.0, "team": 0.9, "alive": 3.0, "outside": 6.0, "hp": 0.12}
static var TUNE: Dictionary:      # HORDE, plus what tune= changed (kept in the engine: see Save._state)
	get:
		if not Engine.has_meta("tune"):
			Engine.set_meta("tune", HORDE.duplicate())
		return Engine.get_meta("tune")
const MAX_ALIVE := 220
const BOSS_TEAM := 0.6           # extra CEO health for each player after the first

# ---------- points and career ----------
const GOAL_BONUS := 0.2          # the floor objective adds this share of the floor's points
const RANKS: Array[Array] = [[0, "HR Intern"], [1200, "DR Assistant"], [4000, "DR Specialist"], [10000, "Dead Business Partner"],
	[20000, "Dead Line Manager"], [40000, "Dead Resources Director"], [80000, "Chief Dead Officer"]]
## One benefit for each promotion. A level needs the one before it in the same branch. mod: same keys as the cards.
const BENEFITS: Array[Dictionary] = [
	{"id": "selection", "name": "Selection", "levels": [["+2% damage", {"dmg": 0.02}], ["+2% critical chance", {"crit": 0.02}], ["+3% damage", {"dmg": 0.03}]]},
	{"id": "training", "name": "Training", "levels": [["Move furniture 5% faster", {"push": 0.05}], ["+5% trap damage", {"trap": 0.05}], ["Team furniture takes 3% less damage", {"tough": 0.03}]]},
	{"id": "welfare", "name": "Welfare", "levels": [["+5 maximum health", {"hp": 5.0}], ["+2% speed", {"speed": 0.02}], ["+10 maximum health", {"hp": 10.0}]]},
	{"id": "productivity", "name": "Productivity", "levels": [["+2% fire rate", {"rate": 0.02}], ["+5% magazine size", {"mag": 0.05}], ["+3% fire rate", {"rate": 0.03}]]},
]


## Phase of the siege at t seconds from its start (barricading and early "ready" excluded). Every computer gets the same answer.
static func stage_at(t: float) -> int:
	for i in STAGES.size():
		t -= STAGES[i].secs
		if t < 0.0:
			return i
	return STAGES.size() - 1


static func starts_at(i: int) -> float:
	var t := 0.0
	for k in i:
		t += STAGES[k].secs
	return t


## Seconds left in the current phase; INF once the exit is open for good.
static func left_in(t: float) -> float:
	var i := stage_at(t)
	return starts_at(i) + STAGES[i].secs - t


## "s" of the formulas: seconds of shift, without the two exit windows.
static func shift_secs(t: float) -> float:
	var s := 0.0
	for g in STAGES:
		if t <= 0.0:
			break
		if g.id == "open" or not g.exit:
			s += minf(t, g.secs)
		t -= g.secs
	return s


## No arrivals, no door damage, nobody walks in: the end of each shift and both exit windows.
static func quiet(t: float) -> bool:
	var g := STAGES[stage_at(t)]
	return g.id != "open" and (g.exit or left_in(t) <= QUIET)


static func team(players: int) -> float:
	return 1.0 + TUNE.team * (players - 1)


## Average arrivals every 10 seconds.
static func arrivals(floor_n: int, s: float, players: int) -> float:
	return (TUNE.base + TUNE.per_floor * floor_n + s * TUNE.per_sec) * team(players)


## arrivals_10: the value above, memo included.
static func alive_limit(arrivals_10: float) -> int:
	return mini(roundi(TUNE.alive * arrivals_10), MAX_ALIVE)


static func hp_scale(floor_n: int) -> float:
	return 1.0 + TUNE.hp * (floor_n - 1)


static func points(t: float) -> float:
	return STAGES[stage_at(t)].points


## Each player's share. Only the final share is rounded down (the small margin absorbs floating point noise).
static func share(total: float, goal: bool, players: int) -> int:
	return floori(total * (1.0 + (GOAL_BONUS if goal else 0.0)) / maxi(1, players) + 0.0001)


static func rank(total: int) -> int:
	var r := 0
	for i in RANKS.size():
		if total >= RANKS[i][0]:
			r = i
	return r


## taken: levels owned in each branch. Valid if there is one entry per branch, none above the top and no more than the promotions.
static func valid_benefits(taken: Array, total: int) -> bool:
	if taken.size() != BENEFITS.size():
		return false
	var n := 0
	for i in taken.size():
		if not taken[i] is int or taken[i] < 0 or taken[i] > BENEFITS[i].levels.size():
			return false
		n += taken[i]
	return n <= rank(total)


static func benefit(taken: Array, k: String) -> float:
	var v := 0.0
	for i in taken.size():
		for l in taken[i]:
			v += BENEFITS[i].levels[l][1].get(k, 0.0)
	return v


## "base:7,alive:2.5" from the command line.
static func tune(text: String) -> void:
	for pair in text.split(",", false):
		var k := pair.get_slice(":", 0)
		if TUNE.has(k) and pair.get_slice(":", 1).is_valid_float():
			TUNE[k] = float(pair.get_slice(":", 1))
		else:
			push_error("unknown tuning value: " + pair)


## 12345.5 -> "12,345.5"
static func num(n: float) -> String:
	var t := str(int(n))
	var out := ""
	while t.length() > 3:
		out = "," + t.right(3) + out
		t = t.left(-3)
	return t + out + (".5" if n - floorf(n) > 0.4 else "")
